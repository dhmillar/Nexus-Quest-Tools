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

local examples={{1,587,1,1,1434,-14742.1,507.7,3.411879062652588,-14608.4,275.8,1.867845892906189,{{3910,381086,15,0}}},{2,587,1,1,1434,-14608.4,275.8,1.867845892906189,-14742.1,507.7,3.411879062652588,{{3910,381086,15,0}}},{3,587,1,1,1434,-14695.8,520,1.3192508220672607,-14608.4,275.8,1.867845892906189,{{3910,381086,15,0}}},{4,587,1,1,1434,-14608.4,275.8,1.867845892906189,-14695.8,520,1.3192508220672607,{{3910,381086,15,0}}},{5,587,1,1,1434,-14742.1,507.7,3.411879062652588,-14599.1,319.3,2.5058865547180176,{{3910,381086,15,0}}},{6,587,1,1,1434,-14599.1,319.3,2.5058865547180176,-14742.1,507.7,3.411879062652588,{{3910,381086,15,0}}},{7,587,1,1,1434,-14723.3,472.9,2.467163562774658,-14608.4,275.8,1.867845892906189,{{3910,381086,15,0}}},{8,587,1,1,1434,-14608.4,275.8,1.867845892906189,-14723.3,472.9,2.467163562774658,{{3910,381086,15,0}}},{9,587,1,1,1434,-14701.1,478.6,2.993387222290039,-14608.4,275.8,1.867845892906189,{{3910,381086,15,0}}},{10,587,1,1,1434,-14608.4,275.8,1.867845892906189,-14701.1,478.6,2.993387222290039,{{3910,381086,15,0}}},{11,587,1,1,1434,-14695.8,520,1.3192508220672607,-14599.1,319.3,2.5058865547180176,{{3910,381086,15,0}}},{12,587,1,1,1434,-14599.1,319.3,2.5058865547180176,-14695.8,520,1.3192508220672607,{{3910,381086,15,0}}},{13,587,1,1,1434,-14742.1,507.7,3.411879062652588,-14616.4,330.5,3.2141847610473633,{{3910,381086,15,0}}},{14,587,1,1,1434,-14616.4,330.5,3.2141847610473633,-14742.1,507.7,3.411879062652588,{{3910,381086,15,0}}},{15,587,1,1,1434,-14670.9,473.2,4.901759147644043,-14608.4,275.8,1.867845892906189,{{3910,381086,15,0}}},{16,587,1,1,1434,-14608.4,275.8,1.867845892906189,-14670.9,473.2,4.901759147644043,{{3910,381086,15,0}}},{17,587,1,1,1434,-14695.8,520,1.3192508220672607,-14616.4,330.5,3.2141847610473633,{{3910,381086,15,0}}},{18,587,1,1,1434,-14616.4,330.5,3.2141847610473633,-14695.8,520,1.3192508220672607,{{3910,381086,15,0}}},{19,587,1,1,1434,-14723.3,472.9,2.467163562774658,-14599.1,319.3,2.5058865547180176,{{3910,381086,15,0}}},{20,587,1,1,1434,-14599.1,319.3,2.5058865547180176,-14723.3,472.9,2.467163562774658,{{3910,381086,15,0}}},{21,587,1,1,1434,-14742.1,507.7,3.411879062652588,-14651.4,333.6,3.128406286239624,{{3910,381086,15,0}}},{22,587,1,1,1434,-14651.4,333.6,3.128406286239624,-14742.1,507.7,3.411879062652588,{{3910,381086,15,0}}},{23,587,1,1,1434,-14695.8,520,1.3192508220672607,-14651.4,333.6,3.128406286239624,{{3910,381086,15,0}}},{24,587,1,1,1434,-14651.4,333.6,3.128406286239624,-14695.8,520,1.3192508220672607,{{3910,381086,15,0}}},{25,587,1,1,1434,-14701.1,478.6,2.993387222290039,-14599.1,319.3,2.5058865547180176,{{3910,381086,15,0}}},{26,587,1,1,1434,-14599.1,319.3,2.5058865547180176,-14701.1,478.6,2.993387222290039,{{3910,381086,15,0}}},{27,587,1,1,1434,-14723.3,472.9,2.467163562774658,-14616.4,330.5,3.2141847610473633,{{3910,381086,15,0}}},{28,587,1,1,1434,-14616.4,330.5,3.2141847610473633,-14723.3,472.9,2.467163562774658,{{3910,381086,15,0}}},{29,587,1,1,1434,-14701.1,478.6,2.993387222290039,-14616.4,330.5,3.2141847610473633,{{3910,381086,15,0}}},{30,587,1,1,1434,-14616.4,330.5,3.2141847610473633,-14701.1,478.6,2.993387222290039,{{3910,381086,15,0}}},{31,587,1,1,1434,-14670.9,473.2,4.901759147644043,-14599.1,319.3,2.5058865547180176,{{3910,381086,15,0}}},{32,587,1,1,1434,-14599.1,319.3,2.5058865547180176,-14670.9,473.2,4.901759147644043,{{3910,381086,15,0}}},{33,587,1,1,1434,-14723.3,472.9,2.467163562774658,-14651.4,333.6,3.128406286239624,{{3910,381086,15,0}}},{34,587,1,1,1434,-14651.4,333.6,3.128406286239624,-14723.3,472.9,2.467163562774658,{{3910,381086,15,0}}},{35,587,1,1,1434,-14701.1,478.6,2.993387222290039,-14651.4,333.6,3.128406286239624,{{3910,381086,15,0}}},{36,587,1,1,1434,-14651.4,333.6,3.128406286239624,-14701.1,478.6,2.993387222290039,{{3910,381086,15,0}}},{59,617,1,1,1434,-13872.4,641,17.910430908203125,-13733,630.9,12.593221664428711,{{4029,381126,10,0}}},{60,617,1,1,1434,-13733,630.9,12.593221664428711,-13872.4,641,17.910430908203125,{{4029,381126,10,0}}},{67,617,1,1,1434,-13822.8,556.8,46.45185852050781,-13714.5,495.4,50.43083190917969,{{4029,381126,10,0}}},{68,617,1,1,1434,-13714.5,495.4,50.43083190917969,-13822.8,556.8,46.45185852050781,{{4029,381126,10,0}}},{73,97328,1,1,1434,-11667.7,737.4,50.72182083129883,-11594.2,573.6,50.74422836303711,{{277953,475815,8,0}}},{74,97328,1,1,1434,-11594.2,573.6,50.74422836303711,-11667.7,737.4,50.72182083129883,{{277953,475815,8,0}}},{75,97328,1,1,1434,-11682.2,561.7,50.112815856933594,-11667.7,737.4,50.72182083129883,{{277953,475815,8,0}}},{76,97328,1,1,1434,-11667.7,737.4,50.72182083129883,-11682.2,561.7,50.112815856933594,{{277953,475815,8,0}}},{77,97328,1,1,1434,-11667.7,737.4,50.72182083129883,-11574.8,610.5,50.42210006713867,{{277953,475815,8,0}}},{78,97328,1,1,1434,-11574.8,610.5,50.42210006713867,-11667.7,737.4,50.72182083129883,{{277953,475815,8,0}}},{79,97328,1,1,1434,-11711.1,667.3,50.74424362182617,-11594.2,573.6,50.74422836303711,{{277953,475815,8,0}}},{80,97328,1,1,1434,-11594.2,573.6,50.74422836303711,-11711.1,667.3,50.74424362182617,{{277953,475815,8,0}}},{81,97328,1,1,1434,-11711.1,667.3,50.74424362182617,-11574.8,610.5,50.42210006713867,{{277953,475815,8,0}}},{82,97328,1,1,1434,-11574.8,610.5,50.42210006713867,-11711.1,667.3,50.74424362182617,{{277953,475815,8,0}}},{83,97328,1,1,1434,-11708.8,577.8,50.176368713378906,-11574.8,610.5,50.42210006713867,{{277953,475815,8,0}}},{84,97328,1,1,1434,-11574.8,610.5,50.42210006713867,-11708.8,577.8,50.176368713378906,{{277953,475815,8,0}}},{85,97328,1,1,1434,-11711.8,622,50.71352005004883,-11574.8,610.5,50.42210006713867,{{277953,475815,8,0}}},{86,97328,1,1,1434,-11574.8,610.5,50.42210006713867,-11711.8,622,50.71352005004883,{{277953,475815,8,0}}},{87,97328,1,1,1434,-11711.8,622,50.71352005004883,-11594.2,573.6,50.74422836303711,{{277953,475815,8,0}}},{88,97328,1,1,1434,-11594.2,573.6,50.74422836303711,-11711.8,622,50.71352005004883,{{277953,475815,8,0}}},{89,97328,1,1,1434,-11711.8,622,50.71352005004883,-11667.7,737.4,50.72182083129883,{{277953,475815,8,0}}},{90,97328,1,1,1434,-11667.7,737.4,50.72182083129883,-11711.8,622,50.71352005004883,{{277953,475815,8,0}}},{91,97328,1,1,1434,-11683.2,679.9,50.61573791503906,-11682.2,561.7,50.112815856933594,{{277953,475815,8,0}}},{92,97328,1,1,1434,-11682.2,561.7,50.112815856933594,-11683.2,679.9,50.61573791503906,{{277953,475815,8,0}}},{93,97328,1,1,1434,-11708.8,577.8,50.176368713378906,-11594.2,573.6,50.74422836303711,{{277953,475815,8,0}}},{94,97328,1,1,1434,-11594.2,573.6,50.74422836303711,-11708.8,577.8,50.176368713378906,{{277953,475815,8,0}}},{99,213,1,1,1434,-12160.4,-645.5,13.892717361450195,-12022.3,-779.2,16.59807777404785,{{4106,379996,8,0}}},{100,213,1,1,1434,-12022.3,-779.2,16.59807777404785,-12160.4,-645.5,13.892717361450195,{{4106,379996,8,0}}},{101,213,1,1,1434,-12160.4,-645.5,13.892717361450195,-12036.8,-737.1,13.30870532989502,{{4106,379996,8,0}}},{102,213,1,1,1434,-12036.8,-737.1,13.30870532989502,-12160.4,-645.5,13.892717361450195,{{4106,379996,8,0}}},{105,604,1,1,1434,-14698.1,489.3,3.0158302783966064,-14652.9,337,3.048388957977295,{{1563,381235,10,1},{3920,381236,1,0},{3921,381237,1,0}}},{106,604,1,1,1434,-14652.9,337,3.048388957977295,-14698.1,489.3,3.0158302783966064,{{1563,381235,10,1},{3920,381236,1,0},{3921,381237,1,0}}},{107,604,1,1,1434,-14704,479.6,3.0277538299560547,-14652.9,337,3.048388957977295,{{1563,381235,10,1},{3920,381236,1,0},{3921,381237,1,0}}},{108,604,1,1,1434,-14652.9,337,3.048388957977295,-14704,479.6,3.0277538299560547,{{1563,381235,10,1},{3920,381236,1,0},{3921,381237,1,0}}}}

-- Official 71139 observation pairs: player item-credit poses, not claimed creature spawns.
local expected={["1:Alliance:false"]={"routed",283.60138507463,39,58,587,true},
["1:Alliance:true"]={"routed",283.60138507463,39,58,-1,true},
["2:Alliance:false"]={"routed",283.60138507463,39,58,587,true},
["2:Alliance:true"]={"routed",283.60138507463,39,58,-1,true},
["3:Alliance:false"]={"routed",283.03565373134,39,62,587,true},
["3:Alliance:true"]={"routed",283.03565373134,39,62,-1,true},
["4:Alliance:false"]={"routed",283.03565373134,39,62,587,true},
["4:Alliance:true"]={"routed",283.03565373134,39,62,-1,true},
["5:Alliance:false"]={"routed",239.13741691542,39,46,587,true},
["5:Alliance:true"]={"routed",239.13741691542,39,46,-1,true},
["6:Alliance:false"]={"routed",239.13741691542,39,46,587,true},
["6:Alliance:true"]={"routed",239.13741691542,39,46,-1,true},
["7:Alliance:false"]={"routed",245.16613731343,39,50,587,true},
["7:Alliance:true"]={"routed",245.16613731343,39,50,-1,true},
["8:Alliance:false"]={"routed",245.16613731343,39,50,587,true},
["8:Alliance:true"]={"routed",245.16613731343,39,50,-1,true},
["9:Alliance:false"]={"routed",243.23465870647,39,52,587,true},
["9:Alliance:true"]={"routed",243.23465870647,39,52,-1,true},
["10:Alliance:false"]={"routed",243.23465870647,39,52,587,true},
["10:Alliance:true"]={"routed",243.23465870647,39,52,-1,true},
["11:Alliance:false"]={"routed",238.57168557214,39,50,587,true},
["11:Alliance:true"]={"routed",238.57168557214,39,50,-1,true},
["12:Alliance:false"]={"routed",238.57168557214,39,50,587,true},
["12:Alliance:true"]={"routed",238.57168557214,39,50,-1,true},
["13:Alliance:false"]={"arrival",0,0,0,587,false},
["13:Alliance:true"]={"routed",221.28554029851,39,44,-1,true},
["14:Alliance:false"]={"routed",232.50409869084,20,24,587,true},
["14:Alliance:true"]={"routed",232.50409869084,20,24,-1,true},
["15:Alliance:false"]={"routed",225.38278208955,39,50,587,true},
["15:Alliance:true"]={"routed",225.38278208955,39,50,-1,true},
["16:Alliance:false"]={"routed",225.38278208955,39,50,587,true},
["16:Alliance:true"]={"routed",225.38278208955,39,50,-1,true},
["17:Alliance:false"]={"routed",46.395446766169,11,10,587,false},
["17:Alliance:true"]={"routed",220.71980895522,39,48,-1,true},
["18:Alliance:false"]={"routed",225.45333217832,22,28,587,true},
["18:Alliance:true"]={"routed",225.45333217832,22,28,-1,true},
["19:Alliance:false"]={"routed",200.70216915423,39,38,587,true},
["19:Alliance:true"]={"routed",200.70216915423,39,38,-1,true},
["20:Alliance:false"]={"routed",200.70216915423,39,38,587,true},
["20:Alliance:true"]={"routed",200.70216915423,39,38,-1,true},
["21:Alliance:false"]={"routed",211.39386268657,39,44,587,true},
["21:Alliance:true"]={"routed",211.39386268657,39,44,-1,true},
["22:Alliance:false"]={"routed",211.39386268657,41,44,587,true},
["22:Alliance:true"]={"routed",211.39386268657,41,44,-1,true},
["23:Alliance:false"]={"routed",210.82813134328,39,48,587,true},
["23:Alliance:true"]={"routed",210.82813134328,39,48,-1,true},
["24:Alliance:false"]={"routed",210.82813134328,41,48,587,true},
["24:Alliance:true"]={"routed",210.82813134328,41,48,-1,true},
["25:Alliance:false"]={"routed",198.77069054726,39,40,587,true},
["25:Alliance:true"]={"routed",198.77069054726,39,40,-1,true},
["26:Alliance:false"]={"routed",198.77069054726,39,40,587,true},
["26:Alliance:true"]={"routed",198.77069054726,39,40,-1,true},
["27:Alliance:false"]={"routed",38.435247761194,9,8,587,false},
["27:Alliance:true"]={"routed",182.85029253731,37,36,-1,true},
["28:Alliance:false"]={"routed",189.8064667824,22,22,587,true},
["28:Alliance:true"]={"routed",189.8064667824,22,22,-1,true},
["29:Alliance:false"]={"routed",49.692672636816,11,10,587,false},
["29:Alliance:true"]={"routed",180.91881393035,39,38,-1,true},
["30:Alliance:false"]={"routed",185.8244384806,28,28,587,true},
["30:Alliance:true"]={"routed",185.8244384806,28,28,-1,true},
["31:Alliance:false"]={"routed",180.91881393035,39,38,587,true},
["31:Alliance:true"]={"routed",180.91881393035,39,38,-1,true},
["32:Alliance:false"]={"routed",180.91881393035,39,38,587,true},
["32:Alliance:true"]={"routed",180.91881393035,39,38,-1,true},
["33:Alliance:false"]={"routed",172.95861492537,37,36,587,true},
["33:Alliance:true"]={"routed",172.95861492537,37,36,-1,true},
["34:Alliance:false"]={"routed",172.95861492537,37,36,587,true},
["34:Alliance:true"]={"routed",172.95861492537,37,36,-1,true},
["35:Alliance:false"]={"routed",171.02713631841,39,38,587,true},
["35:Alliance:true"]={"routed",171.02713631841,39,38,-1,true},
["36:Alliance:false"]={"routed",171.02713631841,39,38,587,true},
["36:Alliance:true"]={"routed",171.02713631841,39,38,-1,true},
["59:Alliance:false"]={"routed",145.21506069652,35,34,617,true},
["59:Alliance:true"]={"routed",145.21506069652,35,34,-1,true},
["60:Alliance:false"]={"routed",145.21506069652,35,34,617,true},
["60:Alliance:true"]={"routed",145.21506069652,35,34,-1,true},
["67:Alliance:false"]={"routed",193.54198606965,43,42,617,true},
["67:Alliance:true"]={"routed",193.54198606965,43,42,-1,true},
["68:Alliance:false"]={"routed",193.54198606965,43,42,617,true},
["68:Alliance:true"]={"routed",193.54198606965,43,42,-1,true},
["73:Alliance:false"]={"routed",196.77727310392,30,36,97328,true},
["73:Alliance:true"]={"routed",196.77727310392,30,36,-1,true},
["74:Alliance:false"]={"routed",55.721393034826,15,14,97328,false},
["74:Alliance:true"]={"routed",196.77726948457,148,164,-1,true},
["75:Alliance:false"]={"routed",199.57070646766,47,46,97328,false},
["75:Alliance:true"]={"routed",220.12363191419,160,186,-1,true},
["76:Alliance:false"]={"routed",220.12363187377,18,30,97328,true},
["76:Alliance:true"]={"routed",220.12363187377,18,30,-1,true},
["77:Alliance:false"]={"provider_missing",0,0,0,97328,false},
["77:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["78:Alliance:false"]={"provider_missing",0,0,0,97328,false},
["78:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["79:Alliance:false"]={"routed",160.3953268608,38,38,97328,true},
["79:Alliance:true"]={"routed",160.3953268608,38,38,-1,true},
["80:Alliance:false"]={"routed",55.721393034826,15,14,97328,false},
["80:Alliance:true"]={"routed",144.41504477612,29,28,-1,true},
["81:Alliance:false"]={"provider_missing",0,0,0,97328,false},
["81:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["82:Alliance:false"]={"provider_missing",0,0,0,97328,false},
["82:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["83:Alliance:false"]={"provider_missing",0,0,0,97328,false},
["83:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["84:Alliance:false"]={"provider_missing",0,0,0,97328,false},
["84:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["85:Alliance:false"]={"provider_missing",0,0,0,97328,false},
["85:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["86:Alliance:false"]={"provider_missing",0,0,0,97328,false},
["86:Alliance:true"]={"provider_missing",0,0,0,-1,false},
["87:Alliance:false"]={"routed",137.56993329306,16,16,97328,true},
["87:Alliance:true"]={"routed",137.56993329306,16,16,-1,true},
["88:Alliance:false"]={"routed",55.721393034826,15,14,97328,false},
["88:Alliance:true"]={"routed",127.92891542289,29,28,-1,true},
["89:Alliance:false"]={"routed",151.68837045153,38,38,97328,true},
["89:Alliance:true"]={"routed",151.68837045153,38,38,-1,true},
["90:Alliance:false"]={"routed",151.68837045153,30,30,97328,true},
["90:Alliance:true"]={"routed",151.68837045153,30,30,-1,true},
["91:Alliance:false"]={"routed",158.4039641791,35,34,97328,false},
["91:Alliance:true"]={"routed",159.76971144279,37,36,-1,true},
["92:Alliance:false"]={"routed",171.02713631841,38,38,97328,true},
["92:Alliance:true"]={"routed",171.02713631841,38,38,-1,true},
["93:Alliance:false"]={"routed",122.33360621954,18,18,97328,true},
["93:Alliance:true"]={"routed",122.33360621954,18,18,-1,true},
["94:Alliance:false"]={"routed",55.721393034826,15,14,97328,false},
["94:Alliance:true"]={"routed",114.7400119403,29,28,-1,true},
["99:Alliance:false"]={"routed",188.07899701493,35,34,213,true},
["99:Alliance:true"]={"routed",188.07899701493,35,34,-1,true},
["100:Alliance:false"]={"routed",188.07899701493,35,34,213,true},
["100:Alliance:true"]={"routed",188.07899701493,35,34,-1,true},
["101:Alliance:false"]={"routed",155.67246965174,31,30,213,true},
["101:Alliance:true"]={"routed",155.67246965174,31,30,-1,true},
["102:Alliance:false"]={"routed",155.67246965174,31,30,213,true},
["102:Alliance:true"]={"routed",155.67246965174,31,30,-1,true},
["105:Alliance:false"]={"routed",171.02713631841,39,38,604,true},
["105:Alliance:true"]={"routed",171.02713631841,39,38,-1,true},
["106:Alliance:false"]={"routed",171.02713631841,39,38,604,true},
["106:Alliance:true"]={"routed",171.02713631841,39,38,-1,true},
["107:Alliance:false"]={"routed",166.36416318408,37,36,604,true},
["107:Alliance:true"]={"routed",166.36416318408,37,36,-1,true},
["108:Alliance:false"]={"routed",166.36416318408,37,36,604,true},
["108:Alliance:true"]={"routed",166.36416318408,37,36,-1,true},
["1:Horde:false"]={"routed",283.60138507463,39,58,587,true},
["1:Horde:true"]={"routed",283.60138507463,39,58,-1,true},
["2:Horde:false"]={"routed",283.60138507463,39,58,587,true},
["2:Horde:true"]={"routed",283.60138507463,39,58,-1,true},
["3:Horde:false"]={"routed",283.03565373134,39,62,587,true},
["3:Horde:true"]={"routed",283.03565373134,39,62,-1,true},
["4:Horde:false"]={"routed",283.03565373134,39,62,587,true},
["4:Horde:true"]={"routed",283.03565373134,39,62,-1,true},
["5:Horde:false"]={"routed",239.13741691542,39,46,587,true},
["5:Horde:true"]={"routed",239.13741691542,39,46,-1,true},
["6:Horde:false"]={"routed",239.13741691542,39,46,587,true},
["6:Horde:true"]={"routed",239.13741691542,39,46,-1,true},
["7:Horde:false"]={"routed",245.16613731343,39,50,587,true},
["7:Horde:true"]={"routed",245.16613731343,39,50,-1,true},
["8:Horde:false"]={"routed",245.16613731343,39,50,587,true},
["8:Horde:true"]={"routed",245.16613731343,39,50,-1,true},
["9:Horde:false"]={"routed",243.23465870647,39,52,587,true},
["9:Horde:true"]={"routed",243.23465870647,39,52,-1,true},
["10:Horde:false"]={"routed",243.23465870647,39,52,587,true},
["10:Horde:true"]={"routed",243.23465870647,39,52,-1,true},
["11:Horde:false"]={"routed",238.57168557214,39,50,587,true},
["11:Horde:true"]={"routed",238.57168557214,39,50,-1,true},
["12:Horde:false"]={"routed",238.57168557214,39,50,587,true},
["12:Horde:true"]={"routed",238.57168557214,39,50,-1,true},
["13:Horde:false"]={"arrival",0,0,0,587,false},
["13:Horde:true"]={"routed",221.28554029851,39,44,-1,true},
["14:Horde:false"]={"routed",232.50409869084,20,24,587,true},
["14:Horde:true"]={"routed",232.50409869084,20,24,-1,true},
["15:Horde:false"]={"routed",225.38278208955,39,50,587,true},
["15:Horde:true"]={"routed",225.38278208955,39,50,-1,true},
["16:Horde:false"]={"routed",225.38278208955,39,50,587,true},
["16:Horde:true"]={"routed",225.38278208955,39,50,-1,true},
["17:Horde:false"]={"routed",46.395446766169,11,10,587,false},
["17:Horde:true"]={"routed",220.71980895522,39,48,-1,true},
["18:Horde:false"]={"routed",225.45333217832,22,28,587,true},
["18:Horde:true"]={"routed",225.45333217832,22,28,-1,true},
["19:Horde:false"]={"routed",200.70216915423,39,38,587,true},
["19:Horde:true"]={"routed",200.70216915423,39,38,-1,true},
["20:Horde:false"]={"routed",200.70216915423,39,38,587,true},
["20:Horde:true"]={"routed",200.70216915423,39,38,-1,true},
["21:Horde:false"]={"routed",211.39386268657,39,44,587,true},
["21:Horde:true"]={"routed",211.39386268657,39,44,-1,true},
["22:Horde:false"]={"routed",211.39386268657,41,44,587,true},
["22:Horde:true"]={"routed",211.39386268657,41,44,-1,true},
["23:Horde:false"]={"routed",210.82813134328,39,48,587,true},
["23:Horde:true"]={"routed",210.82813134328,39,48,-1,true},
["24:Horde:false"]={"routed",210.82813134328,41,48,587,true},
["24:Horde:true"]={"routed",210.82813134328,41,48,-1,true},
["25:Horde:false"]={"routed",198.77069054726,39,40,587,true},
["25:Horde:true"]={"routed",198.77069054726,39,40,-1,true},
["26:Horde:false"]={"routed",198.77069054726,39,40,587,true},
["26:Horde:true"]={"routed",198.77069054726,39,40,-1,true},
["27:Horde:false"]={"routed",38.435247761194,9,8,587,false},
["27:Horde:true"]={"routed",182.85029253731,37,36,-1,true},
["28:Horde:false"]={"routed",189.8064667824,22,22,587,true},
["28:Horde:true"]={"routed",189.8064667824,22,22,-1,true},
["29:Horde:false"]={"routed",49.692672636816,11,10,587,false},
["29:Horde:true"]={"routed",180.91881393035,39,38,-1,true},
["30:Horde:false"]={"routed",185.8244384806,28,28,587,true},
["30:Horde:true"]={"routed",185.8244384806,28,28,-1,true},
["31:Horde:false"]={"routed",180.91881393035,39,38,587,true},
["31:Horde:true"]={"routed",180.91881393035,39,38,-1,true},
["32:Horde:false"]={"routed",180.91881393035,39,38,587,true},
["32:Horde:true"]={"routed",180.91881393035,39,38,-1,true},
["33:Horde:false"]={"routed",172.95861492537,37,36,587,true},
["33:Horde:true"]={"routed",172.95861492537,37,36,-1,true},
["34:Horde:false"]={"routed",172.95861492537,37,36,587,true},
["34:Horde:true"]={"routed",172.95861492537,37,36,-1,true},
["35:Horde:false"]={"routed",171.02713631841,39,38,587,true},
["35:Horde:true"]={"routed",171.02713631841,39,38,-1,true},
["36:Horde:false"]={"routed",171.02713631841,39,38,587,true},
["36:Horde:true"]={"routed",171.02713631841,39,38,-1,true},
["59:Horde:false"]={"routed",145.21506069652,35,34,617,true},
["59:Horde:true"]={"routed",145.21506069652,35,34,-1,true},
["60:Horde:false"]={"routed",145.21506069652,35,34,617,true},
["60:Horde:true"]={"routed",145.21506069652,35,34,-1,true},
["67:Horde:false"]={"routed",193.54198606965,43,42,617,true},
["67:Horde:true"]={"routed",193.54198606965,43,42,-1,true},
["68:Horde:false"]={"routed",193.54198606965,43,42,617,true},
["68:Horde:true"]={"routed",193.54198606965,43,42,-1,true},
["73:Horde:false"]={"routed",196.77727310392,30,36,97328,true},
["73:Horde:true"]={"routed",196.77727310392,30,36,-1,true},
["74:Horde:false"]={"routed",55.721393034826,15,14,97328,false},
["74:Horde:true"]={"routed",196.77726948457,148,164,-1,true},
["75:Horde:false"]={"routed",199.57070646766,47,46,97328,false},
["75:Horde:true"]={"routed",220.12363191419,160,186,-1,true},
["76:Horde:false"]={"routed",220.12363187377,18,30,97328,true},
["76:Horde:true"]={"routed",220.12363187377,18,30,-1,true},
["77:Horde:false"]={"provider_missing",0,0,0,97328,false},
["77:Horde:true"]={"provider_missing",0,0,0,-1,false},
["78:Horde:false"]={"provider_missing",0,0,0,97328,false},
["78:Horde:true"]={"provider_missing",0,0,0,-1,false},
["79:Horde:false"]={"routed",160.3953268608,38,38,97328,true},
["79:Horde:true"]={"routed",160.3953268608,38,38,-1,true},
["80:Horde:false"]={"routed",55.721393034826,15,14,97328,false},
["80:Horde:true"]={"routed",144.41504477612,29,28,-1,true},
["81:Horde:false"]={"provider_missing",0,0,0,97328,false},
["81:Horde:true"]={"provider_missing",0,0,0,-1,false},
["82:Horde:false"]={"provider_missing",0,0,0,97328,false},
["82:Horde:true"]={"provider_missing",0,0,0,-1,false},
["83:Horde:false"]={"provider_missing",0,0,0,97328,false},
["83:Horde:true"]={"provider_missing",0,0,0,-1,false},
["84:Horde:false"]={"provider_missing",0,0,0,97328,false},
["84:Horde:true"]={"provider_missing",0,0,0,-1,false},
["85:Horde:false"]={"provider_missing",0,0,0,97328,false},
["85:Horde:true"]={"provider_missing",0,0,0,-1,false},
["86:Horde:false"]={"provider_missing",0,0,0,97328,false},
["86:Horde:true"]={"provider_missing",0,0,0,-1,false},
["87:Horde:false"]={"routed",137.56993329306,16,16,97328,true},
["87:Horde:true"]={"routed",137.56993329306,16,16,-1,true},
["88:Horde:false"]={"routed",55.721393034826,15,14,97328,false},
["88:Horde:true"]={"routed",127.92891542289,29,28,-1,true},
["89:Horde:false"]={"routed",151.68837045153,38,38,97328,true},
["89:Horde:true"]={"routed",151.68837045153,38,38,-1,true},
["90:Horde:false"]={"routed",151.68837045153,30,30,97328,true},
["90:Horde:true"]={"routed",151.68837045153,30,30,-1,true},
["91:Horde:false"]={"routed",158.4039641791,35,34,97328,false},
["91:Horde:true"]={"routed",159.76971144279,37,36,-1,true},
["92:Horde:false"]={"routed",171.02713631841,38,38,97328,true},
["92:Horde:true"]={"routed",171.02713631841,38,38,-1,true},
["93:Horde:false"]={"routed",122.33360621954,18,18,97328,true},
["93:Horde:true"]={"routed",122.33360621954,18,18,-1,true},
["94:Horde:false"]={"routed",55.721393034826,15,14,97328,false},
["94:Horde:true"]={"routed",114.7400119403,29,28,-1,true},
["99:Horde:false"]={"routed",188.07899701493,35,34,213,true},
["99:Horde:true"]={"routed",188.07899701493,35,34,-1,true},
["100:Horde:false"]={"routed",188.07899701493,35,34,213,true},
["100:Horde:true"]={"routed",188.07899701493,35,34,-1,true},
["101:Horde:false"]={"routed",155.67246965174,31,30,213,true},
["101:Horde:true"]={"routed",155.67246965174,31,30,-1,true},
["102:Horde:false"]={"routed",155.67246965174,31,30,213,true},
["102:Horde:true"]={"routed",155.67246965174,31,30,-1,true},
["105:Horde:false"]={"routed",171.02713631841,39,38,604,true},
["105:Horde:true"]={"routed",171.02713631841,39,38,-1,true},
["106:Horde:false"]={"routed",171.02713631841,39,38,604,true},
["106:Horde:true"]={"routed",171.02713631841,39,38,-1,true},
["107:Horde:false"]={"routed",166.36416318408,37,36,604,true},
["107:Horde:true"]={"routed",166.36416318408,37,36,-1,true},
["108:Horde:false"]={"routed",166.36416318408,37,36,604,true},
["108:Horde:true"]={"routed",166.36416318408,37,36,-1,true}}
local changed={[14]=true,[18]=true,[28]=true,[30]=true,[73]=true,[76]=true,[79]=true,[87]=true,[89]=true,[90]=true,[93]=true}

m,tm,mapShown,world=1434,1434,1434,0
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
 assert(found,"exact Stranglethorn coastal guard record missing")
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
   assert(st==E[1] and math.abs(Y-E[2])<.01 and M==E[3] and W==E[4] and nav==E[5] and hit==E[6],"exact missing or existing Stranglethorn coastal objective changed: "..key)
   if changed[i] and pin then
    local q=assert((s=="Horde" and AT.NQTDB.HordeNativeSurveyLegs or AT.NQTDB.NativeSurveyLegs)[chartMap])
    local srcX,srcY,srcZ,targetX,targetY=x,y,z,tx,ty
    for k=1,7 do
     clientBuild=k==1 and "71140" or "71139"; indoors=k==2;instance=k==3;z=srcZ+(k==4 and 26 or 0);m=k==5 and 2548 or chartMap;ty=targetY+(k==6 and .4 or 0);side=k==7 and "Unknown" or s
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
print("Stranglethorn coastal objective hops: 11 independently surveyed same-objective directions; 236 other outputs unchanged")
