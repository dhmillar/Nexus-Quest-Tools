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



id,m,world,tm,mapShown=213,1434,0,1434,1434
local rows={{1,4,5,-12036.8,-737.1,13.30870532989502,-12022.3,-779.2,213,4106,379996,8},{-1,5,4,-12022.3,-779.2,16.59807777404785,-12036.8,-737.1,213,4106,379996,8},{2,1,2,-12160.4,-645.5,13.892717361450195,-12159.5,-518.1,213,4106,379996,8},{-2,2,1,-12159.5,-518.1,34.932823181152344,-12160.4,-645.5,213,4106,379996,8},{4,1,4,-12160.4,-645.5,13.892717361450195,-12036.8,-737.1,213,4106,379996,8},{-4,4,1,-12036.8,-737.1,13.30870532989502,-12160.4,-645.5,213,4106,379996,8},{5,1,5,-12160.4,-645.5,13.892717361450195,-12022.3,-779.2,213,4106,379996,8},{-5,5,1,-12022.3,-779.2,16.59807777404785,-12160.4,-645.5,213,4106,379996,8},{6,2,4,-12159.5,-518.1,34.932823181152344,-12036.8,-737.1,213,4106,379996,8},{-6,4,2,-12036.8,-737.1,13.30870532989502,-12159.5,-518.1,213,4106,379996,8},{8,2,5,-12159.5,-518.1,34.932823181152344,-12022.3,-779.2,213,4106,379996,8},{-8,5,2,-12022.3,-779.2,16.59807777404785,-12159.5,-518.1,213,4106,379996,8},{10,9,10,-14651.4,333.6,3.128406286239624,-14616.4,330.5,587,3910,381086,15},{-10,10,9,-14616.4,330.5,3.2141847610473633,-14651.4,333.6,587,3910,381086,15},{11,11,12,-14608.4,275.8,1.867845892906189,-14599.1,319.3,587,3910,381086,15},{-11,12,11,-14599.1,319.3,2.5058865547180176,-14608.4,275.8,587,3910,381086,15},{12,3,6,-14721.1,507.6,3.4317052364349365,-14687.3,465.4,587,3910,381086,15},{-12,6,3,-14687.3,465.4,3.3060789108276367,-14721.1,507.6,587,3910,381086,15},{13,1,6,-14742.1,507.7,3.411879062652588,-14687.3,465.4,587,3910,381086,15},{-13,6,1,-14687.3,465.4,3.3060789108276367,-14742.1,507.7,587,3910,381086,15},{14,7,9,-14677.7,450.4,3.339947462081909,-14651.4,333.6,587,3910,381086,15},{-14,9,7,-14651.4,333.6,3.128406286239624,-14677.7,450.4,587,3910,381086,15},{15,4,9,-14701.1,478.6,2.993387222290039,-14651.4,333.6,587,3910,381086,15},{-15,9,4,-14651.4,333.6,3.128406286239624,-14701.1,478.6,587,3910,381086,15},{16,3,9,-14721.1,507.6,3.4317052364349365,-14651.4,333.6,587,3910,381086,15},{-16,9,3,-14651.4,333.6,3.128406286239624,-14721.1,507.6,587,3910,381086,15},{17,6,11,-14687.3,465.4,3.3060789108276367,-14608.4,275.8,587,3910,381086,15},{-17,11,6,-14608.4,275.8,1.867845892906189,-14687.3,465.4,587,3910,381086,15},{18,4,11,-14701.1,478.6,2.993387222290039,-14608.4,275.8,587,3910,381086,15},{-18,11,4,-14608.4,275.8,1.867845892906189,-14701.1,478.6,587,3910,381086,15},{19,1,11,-14742.1,507.7,3.411879062652588,-14608.4,275.8,587,3910,381086,15},{-19,11,1,-14608.4,275.8,1.867845892906189,-14742.1,507.7,587,3910,381086,15},{20,2,4,-12883.1,-83.7,6.128278732299805,-12848.3,-45.3,605,3918,380217,10},{-20,4,2,-12848.3,-45.3,10.402359008789062,-12883.1,-83.7,605,3918,380217,10},{21,2,3,-12883.1,-83.7,6.128278732299805,-12881.4,-142.3,605,3918,380217,10},{-21,3,2,-12881.4,-142.3,9.550827980041504,-12883.1,-83.7,605,3918,380217,10},{22,3,4,-12881.4,-142.3,9.550827980041504,-12848.3,-45.3,605,3918,380217,10},{-22,4,3,-12848.3,-45.3,10.402359008789062,-12881.4,-142.3,605,3918,380217,10},{23,1,2,-12980.6,-48.4,9.682805061340332,-12883.1,-83.7,605,3918,380217,10},{-23,2,1,-12883.1,-83.7,6.128278732299805,-12980.6,-48.4,605,3918,380217,10},{24,1,4,-12980.6,-48.4,9.682805061340332,-12848.3,-45.3,605,3918,380217,10},{-24,4,1,-12848.3,-45.3,10.402359008789062,-12980.6,-48.4,605,3918,380217,10},{25,1,3,-12980.6,-48.4,9.682805061340332,-12881.4,-142.3,605,3918,380217,10},{-25,3,1,-12881.4,-142.3,9.550827980041504,-12980.6,-48.4,605,3918,380217,10},{26,1,4,-14024.1,180.3,13.652766227722168,-13981.8,160.9,606,3919,380331,5},{-26,4,1,-13981.8,160.9,14.61579704284668,-14024.1,180.3,606,3919,380331,5},{27,2,4,-14023.4,87,10.533831596374512,-13981.8,160.9,606,3919,380331,5},{-27,4,2,-13981.8,160.9,14.61579704284668,-14023.4,87,606,3919,380331,5},{28,1,2,-14024.1,180.3,13.652766227722168,-14023.4,87,606,3919,380331,5},{-28,2,1,-14023.4,87,10.533831596374512,-14024.1,180.3,606,3919,380331,5},{29,3,4,-14021.2,72.4,10.218751907348633,-13981.8,160.9,606,3919,380331,5},{-29,4,3,-13981.8,160.9,14.61579704284668,-14021.2,72.4,606,3919,380331,5},{30,1,3,-14024.1,180.3,13.652766227722168,-14021.2,72.4,606,3919,380331,5},{-30,3,1,-14021.2,72.4,10.218751907348633,-14024.1,180.3,606,3919,380331,5},{35,6,7,-13822.8,556.8,46.45185852050781,-13780,551.3,617,4029,381126,10},{-35,7,6,-13780,551.3,48.26763153076172,-13822.8,556.8,617,4029,381126,10},{36,7,10,-13780,551.3,48.26763153076172,-13714.5,495.4,617,4029,381126,10},{-36,10,7,-13714.5,495.4,50.43083190917969,-13780,551.3,617,4029,381126,10},{40,2,9,-13872.4,641,17.910430908203125,-13733,630.9,617,4029,381126,10},{-40,9,2,-13733,630.9,12.593221664428711,-13872.4,641,617,4029,381126,10},{45,1,4,-13714.7,-366.1,7.81119441986084,-13684.4,-388.9,621,4016,381248,12},{-45,4,1,-13684.4,-388.9,0.6499419808387756,-13714.7,-366.1,621,4016,381248,12},{46,3,4,-13701.3,-341,1.2008684873580933,-13684.4,-388.9,621,4016,381248,12},{-46,4,3,-13684.4,-388.9,0.6499419808387756,-13701.3,-341,621,4016,381248,12},{47,2,5,-13707.5,-252.4,0.4748454689979553,-13645.6,-245.3,621,4016,381248,12},{-47,5,2,-13645.6,-245.3,10.502325057983398,-13707.5,-252.4,621,4016,381248,12},{48,2,3,-13707.5,-252.4,0.4748454689979553,-13701.3,-341,621,4016,381248,12},{-48,3,2,-13701.3,-341,1.2008684873580933,-13707.5,-252.4,621,4016,381248,12},{49,3,5,-13701.3,-341,1.2008684873580933,-13645.6,-245.3,621,4016,381248,12},{-49,5,3,-13645.6,-245.3,10.502325057983398,-13701.3,-341,621,4016,381248,12},{50,1,2,-13714.7,-366.1,7.81119441986084,-13707.5,-252.4,621,4016,381248,12},{-50,2,1,-13707.5,-252.4,0.4748454689979553,-13714.7,-366.1,621,4016,381248,12},{51,2,4,-13707.5,-252.4,0.4748454689979553,-13684.4,-388.9,621,4016,381248,12},{-51,4,2,-13684.4,-388.9,0.6499419808387756,-13707.5,-252.4,621,4016,381248,12},{52,1,5,-13714.7,-366.1,7.81119441986084,-13645.6,-245.3,621,4016,381248,12},{-52,5,1,-13645.6,-245.3,10.502325057983398,-13714.7,-366.1,621,4016,381248,12},{53,4,5,-13684.4,-388.9,0.6499419808387756,-13645.6,-245.3,621,4016,381248,12},{-53,5,4,-13645.6,-245.3,10.502325057983398,-13684.4,-388.9,621,4016,381248,12},{55,4,6,-11683.2,679.9,50.61573791503906,-11667.7,737.4,97328,277953,475815,8},{-55,6,4,-11667.7,737.4,50.72182083129883,-11683.2,679.9,97328,277953,475815,8},{56,2,6,-11711.1,667.3,50.74424362182617,-11667.7,737.4,97328,277953,475815,8},{-56,6,2,-11667.7,737.4,50.72182083129883,-11711.1,667.3,97328,277953,475815,8},{57,2,3,-11711.1,667.3,50.74424362182617,-11708.8,577.8,97328,277953,475815,8},{-57,3,2,-11708.8,577.8,50.176368713378906,-11711.1,667.3,97328,277953,475815,8},{58,3,7,-11708.8,577.8,50.176368713378906,-11594.2,573.6,97328,277953,475815,8},{-58,7,3,-11594.2,573.6,50.74422836303711,-11708.8,577.8,97328,277953,475815,8},{59,1,6,-11711.8,622,50.71352005004883,-11667.7,737.4,97328,277953,475815,8},{-59,6,1,-11667.7,737.4,50.72182083129883,-11711.8,622,97328,277953,475815,8},{61,4,7,-11683.2,679.9,50.61573791503906,-11594.2,573.6,97328,277953,475815,8},{-61,7,4,-11594.2,573.6,50.74422836303711,-11683.2,679.9,97328,277953,475815,8},{63,6,7,-11667.7,737.4,50.72182083129883,-11594.2,573.6,97328,277953,475815,8},{-63,7,6,-11594.2,573.6,50.74422836303711,-11667.7,737.4,97328,277953,475815,8}}
local old={
["1:Alliance:false"]={"no_quest",-1,0,0,false},
["1:Alliance:true"]={"routed",46.395446766169,11,10,true},
["1:Horde:false"]={"routed",46.395446766169,11,10,true},
["1:Horde:true"]={"routed",46.395446766169,11,10,true},
["-1:Alliance:false"]={"no_quest",-1,0,0,false},
["-1:Alliance:true"]={"routed",46.395446766169,11,10,true},
["-1:Horde:false"]={"routed",46.395446766169,11,10,true},
["-1:Horde:true"]={"routed",46.395446766169,11,10,true},
["2:Alliance:false"]={"no_quest",-1,0,0,false},
["2:Alliance:true"]={"routed",140.55208756219,33,32,true},
["2:Horde:false"]={"routed",140.55208756219,33,32,true},
["2:Horde:true"]={"routed",140.55208756219,33,32,true},
["-2:Alliance:false"]={"no_quest",-1,0,0,false},
["-2:Alliance:true"]={"routed",140.55208756219,33,32,true},
["-2:Horde:false"]={"routed",140.55208756219,33,32,true},
["-2:Horde:true"]={"routed",140.55208756219,33,32,true},
["4:Alliance:false"]={"no_quest",-1,0,0,false},
["4:Alliance:true"]={"routed",155.67246965174,31,30,true},
["4:Horde:false"]={"routed",155.67246965174,31,30,true},
["4:Horde:true"]={"routed",155.67246965174,31,30,true},
["-4:Alliance:false"]={"no_quest",-1,0,0,false},
["-4:Alliance:true"]={"routed",155.67246965174,31,30,true},
["-4:Horde:false"]={"routed",155.67246965174,31,30,true},
["-4:Horde:true"]={"routed",155.67246965174,31,30,true},
["5:Alliance:false"]={"no_quest",-1,0,0,false},
["5:Alliance:true"]={"routed",188.07899701493,35,34,true},
["5:Horde:false"]={"routed",188.07899701493,35,34,true},
["5:Horde:true"]={"routed",188.07899701493,35,34,true},
["-5:Alliance:false"]={"no_quest",-1,0,0,false},
["-5:Alliance:true"]={"routed",188.07899701493,35,34,true},
["-5:Horde:false"]={"routed",188.07899701493,35,34,true},
["-5:Horde:true"]={"routed",188.07899701493,35,34,true},
["6:Alliance:false"]={"no_quest",-1,0,0,false},
["6:Alliance:true"]={"routed",277.57266467662,39,54,true},
["6:Horde:false"]={"routed",277.57266467662,39,54,true},
["6:Horde:true"]={"routed",277.57266467662,39,54,true},
["-6:Alliance:false"]={"no_quest",-1,0,0,false},
["-6:Alliance:true"]={"routed",277.57266467662,39,54,true},
["-6:Horde:false"]={"routed",277.57266467662,39,54,true},
["-6:Horde:true"]={"routed",277.57266467662,39,54,true},
["8:Alliance:false"]={"no_quest",-1,0,0,false},
["8:Alliance:true"]={"routed",323.96811144279,39,64,true},
["8:Horde:false"]={"routed",323.96811144279,39,64,true},
["8:Horde:true"]={"routed",323.96811144279,39,64,true},
["-8:Alliance:false"]={"no_quest",-1,0,0,false},
["-8:Alliance:true"]={"routed",323.96811144279,39,64,true},
["-8:Horde:false"]={"routed",323.96811144279,39,64,true},
["-8:Horde:true"]={"routed",323.96811144279,39,64,true},
["10:Alliance:false"]={"arrival",-1,0,0,false},
["10:Alliance:true"]={"routed",23.880597014925,7,6,true},
["10:Horde:false"]={"arrival",-1,0,0,false},
["10:Horde:true"]={"routed",23.880597014925,7,6,true},
["-10:Alliance:false"]={"provider_missing",-1,0,0,false},
["-10:Alliance:true"]={"provider_missing",-1,0,0,false},
["-10:Horde:false"]={"provider_missing",-1,0,0,false},
["-10:Horde:true"]={"provider_missing",-1,0,0,false},
["11:Alliance:false"]={"routed",51.058419900498,13,12,true},
["11:Alliance:true"]={"routed",51.058419900498,13,12,true},
["11:Horde:false"]={"routed",51.058419900498,13,12,true},
["11:Horde:true"]={"routed",51.058419900498,13,12,true},
["-11:Alliance:false"]={"routed",51.058419900498,13,12,true},
["-11:Alliance:true"]={"routed",51.058419900498,13,12,true},
["-11:Horde:false"]={"routed",51.058419900498,13,12,true},
["-11:Horde:true"]={"routed",51.058419900498,13,12,true},
["12:Alliance:false"]={"routed",52.989898507463,11,10,true},
["12:Alliance:true"]={"routed",52.989898507463,11,10,true},
["12:Horde:false"]={"routed",52.989898507463,11,10,true},
["12:Horde:true"]={"routed",52.989898507463,11,10,true},
["-12:Alliance:false"]={"routed",52.989898507463,11,10,true},
["-12:Alliance:true"]={"routed",52.989898507463,11,10,true},
["-12:Horde:false"]={"routed",52.989898507463,11,10,true},
["-12:Horde:true"]={"routed",52.989898507463,11,10,true},
["13:Alliance:false"]={"routed",64.247323383085,13,12,true},
["13:Alliance:true"]={"routed",64.247323383085,13,12,true},
["13:Horde:false"]={"routed",64.247323383085,13,12,true},
["13:Horde:true"]={"routed",64.247323383085,13,12,true},
["-13:Alliance:false"]={"routed",64.247323383085,13,12,true},
["-13:Alliance:true"]={"routed",64.247323383085,13,12,true},
["-13:Horde:false"]={"routed",64.247323383085,13,12,true},
["-13:Horde:true"]={"routed",64.247323383085,13,12,true},
["14:Alliance:false"]={"routed",129.29466268657,31,30,true},
["14:Alliance:true"]={"routed",129.29466268657,31,30,true},
["14:Horde:false"]={"routed",129.29466268657,31,30,true},
["14:Horde:true"]={"routed",129.29466268657,31,30,true},
["-14:Alliance:false"]={"routed",129.29466268657,31,30,true},
["-14:Alliance:true"]={"routed",129.29466268657,31,30,true},
["-14:Horde:false"]={"routed",129.29466268657,31,30,true},
["-14:Horde:true"]={"routed",129.29466268657,31,30,true},
["15:Alliance:false"]={"routed",171.02713631841,39,38,true},
["15:Alliance:true"]={"routed",171.02713631841,39,38,true},
["15:Horde:false"]={"routed",171.02713631841,39,38,true},
["15:Horde:true"]={"routed",171.02713631841,39,38,true},
["-15:Alliance:false"]={"routed",171.02713631841,39,38,true},
["-15:Alliance:true"]={"routed",171.02713631841,39,38,true},
["-15:Horde:false"]={"routed",171.02713631841,39,38,true},
["-15:Horde:true"]={"routed",171.02713631841,39,38,true},
["16:Alliance:false"]={"routed",204.79941094527,39,44,true},
["16:Alliance:true"]={"routed",204.79941094527,39,44,true},
["16:Horde:false"]={"routed",204.79941094527,39,44,true},
["16:Horde:true"]={"routed",204.79941094527,39,44,true},
["-16:Alliance:false"]={"routed",204.79941094527,41,44,true},
["-16:Alliance:true"]={"routed",204.79941094527,41,44,true},
["-16:Horde:false"]={"routed",204.79941094527,41,44,true},
["-16:Horde:true"]={"routed",204.79941094527,41,44,true},
["17:Alliance:false"]={"routed",224.01703482587,39,48,true},
["17:Alliance:true"]={"routed",224.01703482587,39,48,true},
["17:Horde:false"]={"routed",224.01703482587,39,48,true},
["17:Horde:true"]={"routed",224.01703482587,39,48,true},
["-17:Alliance:false"]={"routed",224.01703482587,39,48,true},
["-17:Alliance:true"]={"routed",224.01703482587,39,48,true},
["-17:Horde:false"]={"routed",224.01703482587,39,48,true},
["-17:Horde:true"]={"routed",224.01703482587,39,48,true},
["18:Alliance:false"]={"routed",243.23465870647,39,52,true},
["18:Alliance:true"]={"routed",243.23465870647,39,52,true},
["18:Horde:false"]={"routed",243.23465870647,39,52,true},
["18:Horde:true"]={"routed",243.23465870647,39,52,true},
["-18:Alliance:false"]={"routed",243.23465870647,39,52,true},
["-18:Alliance:true"]={"routed",243.23465870647,39,52,true},
["-18:Horde:false"]={"routed",243.23465870647,39,52,true},
["-18:Horde:true"]={"routed",243.23465870647,39,52,true},
["19:Alliance:false"]={"routed",283.60138507463,39,58,true},
["19:Alliance:true"]={"routed",283.60138507463,39,58,true},
["19:Horde:false"]={"routed",283.60138507463,39,58,true},
["19:Horde:true"]={"routed",283.60138507463,39,58,true},
["-19:Alliance:false"]={"routed",283.60138507463,39,58,true},
["-19:Alliance:true"]={"routed",283.60138507463,39,58,true},
["-19:Horde:false"]={"routed",283.60138507463,39,58,true},
["-19:Horde:true"]={"routed",283.60138507463,39,58,true},
["20:Alliance:false"]={"no_quest",-1,0,0,false},
["20:Alliance:true"]={"routed",57.652871641791,13,12,true},
["20:Horde:false"]={"routed",57.652871641791,13,12,true},
["20:Horde:true"]={"routed",57.652871641791,13,12,true},
["-20:Alliance:false"]={"no_quest",-1,0,0,false},
["-20:Alliance:true"]={"routed",57.652871641791,13,12,true},
["-20:Horde:false"]={"routed",57.652871641791,13,12,true},
["-20:Horde:true"]={"routed",57.652871641791,13,12,true},
["21:Alliance:false"]={"no_quest",-1,0,0,false},
["21:Alliance:true"]={"routed",55.721393034826,15,14,true},
["21:Horde:false"]={"routed",55.721393034826,15,14,true},
["21:Horde:true"]={"routed",55.721393034826,15,14,true},
["-21:Alliance:false"]={"no_quest",-1,0,0,false},
["-21:Alliance:true"]={"routed",55.721393034826,15,14,true},
["-21:Horde:false"]={"routed",55.721393034826,15,14,true},
["-21:Horde:true"]={"routed",55.721393034826,15,14,true},
["22:Alliance:false"]={"no_quest",-1,0,0,false},
["22:Alliance:true"]={"routed",108.71129154229,25,24,true},
["22:Horde:false"]={"routed",108.71129154229,25,24,true},
["22:Horde:true"]={"routed",108.71129154229,25,24,true},
["-22:Alliance:false"]={"no_quest",-1,0,0,false},
["-22:Alliance:true"]={"routed",108.71129154229,25,24,true},
["-22:Horde:false"]={"routed",108.71129154229,25,24,true},
["-22:Horde:true"]={"routed",108.71129154229,25,24,true},
["23:Alliance:false"]={"no_quest",-1,0,0,false},
["23:Alliance:true"]={"routed",108.71129154229,25,24,true},
["23:Horde:false"]={"routed",108.71129154229,25,24,true},
["23:Horde:true"]={"routed",108.71129154229,25,24,true},
["-23:Alliance:false"]={"no_quest",-1,0,0,false},
["-23:Alliance:true"]={"routed",108.71129154229,25,24,true},
["-23:Horde:false"]={"routed",108.71129154229,25,24,true},
["-23:Horde:true"]={"routed",108.71129154229,25,24,true},
["24:Alliance:false"]={"no_quest",-1,0,0,false},
["24:Alliance:true"]={"routed",130.66040995025,33,32,true},
["24:Horde:false"]={"routed",130.66040995025,33,32,true},
["24:Horde:true"]={"routed",130.66040995025,33,32,true},
["-24:Alliance:false"]={"no_quest",-1,0,0,false},
["-24:Alliance:true"]={"routed",130.66040995025,33,32,true},
["-24:Horde:false"]={"routed",130.66040995025,33,32,true},
["-24:Horde:true"]={"routed",130.66040995025,33,32,true},
["25:Alliance:false"]={"no_quest",-1,0,0,false},
["25:Alliance:true"]={"routed",136.45484577114,27,26,true},
["25:Horde:false"]={"routed",136.45484577114,27,26,true},
["25:Horde:true"]={"routed",136.45484577114,27,26,true},
["-25:Alliance:false"]={"no_quest",-1,0,0,false},
["-25:Alliance:true"]={"routed",136.45484577114,27,26,true},
["-25:Horde:false"]={"routed",136.45484577114,27,26,true},
["-25:Horde:true"]={"routed",136.45484577114,27,26,true},
["26:Alliance:false"]={"no_quest",-1,0,0,false},
["26:Alliance:true"]={"routed",46.395446766169,11,10,true},
["26:Horde:false"]={"routed",46.395446766169,11,10,true},
["26:Horde:true"]={"routed",46.395446766169,11,10,true},
["-26:Alliance:false"]={"no_quest",-1,0,0,false},
["-26:Alliance:true"]={"routed",46.395446766169,11,10,true},
["-26:Horde:false"]={"routed",46.395446766169,11,10,true},
["-26:Horde:true"]={"routed",46.395446766169,11,10,true},
["27:Alliance:false"]={"no_quest",-1,0,0,false},
["27:Alliance:true"]={"routed",96.088119402985,21,20,true},
["27:Horde:false"]={"routed",96.088119402985,21,20,true},
["27:Horde:true"]={"routed",96.088119402985,21,20,true},
["-27:Alliance:false"]={"no_quest",-1,0,0,false},
["-27:Alliance:true"]={"routed",96.088119402985,21,20,true},
["-27:Horde:false"]={"routed",96.088119402985,21,20,true},
["-27:Horde:true"]={"routed",96.088119402985,21,20,true},
["28:Alliance:false"]={"no_quest",-1,0,0,false},
["28:Alliance:true"]={"routed",95.522388059701,25,24,true},
["28:Horde:false"]={"routed",95.522388059701,25,24,true},
["28:Horde:true"]={"routed",95.522388059701,25,24,true},
["-28:Alliance:false"]={"no_quest",-1,0,0,false},
["-28:Alliance:true"]={"routed",95.522388059701,25,24,true},
["-28:Horde:false"]={"routed",95.522388059701,25,24,true},
["-28:Horde:true"]={"routed",95.522388059701,25,24,true},
["29:Alliance:false"]={"no_quest",-1,0,0,false},
["29:Alliance:true"]={"routed",104.04831840796,23,22,true},
["29:Horde:false"]={"routed",104.04831840796,23,22,true},
["29:Horde:true"]={"routed",104.04831840796,23,22,true},
["-29:Alliance:false"]={"no_quest",-1,0,0,false},
["-29:Alliance:true"]={"routed",104.04831840796,23,22,true},
["-29:Horde:false"]={"routed",104.04831840796,23,22,true},
["-29:Horde:true"]={"routed",104.04831840796,23,22,true},
["30:Alliance:false"]={"no_quest",-1,0,0,false},
["30:Alliance:true"]={"routed",103.48258706468,27,26,true},
["30:Horde:false"]={"routed",103.48258706468,27,26,true},
["30:Horde:true"]={"routed",103.48258706468,27,26,true},
["-30:Alliance:false"]={"no_quest",-1,0,0,false},
["-30:Alliance:true"]={"routed",103.48258706468,27,26,true},
["-30:Horde:false"]={"routed",103.48258706468,27,26,true},
["-30:Horde:true"]={"routed",103.48258706468,27,26,true},
["35:Alliance:false"]={"no_quest",-1,0,0,false},
["35:Alliance:true"]={"routed",39.800995024876,11,10,true},
["35:Horde:false"]={"routed",39.800995024876,11,10,true},
["35:Horde:true"]={"routed",39.800995024876,11,10,true},
["-35:Alliance:false"]={"no_quest",-1,0,0,false},
["-35:Alliance:true"]={"routed",39.800995024876,11,10,true},
["-35:Horde:false"]={"routed",39.800995024876,11,10,true},
["-35:Horde:true"]={"routed",39.800995024876,11,10,true},
["36:Alliance:false"]={"no_quest",-1,0,0,false},
["36:Alliance:true"]={"routed",153.74099104478,33,32,true},
["36:Horde:false"]={"routed",153.74099104478,33,32,true},
["36:Horde:true"]={"routed",153.74099104478,33,32,true},
["-36:Alliance:false"]={"no_quest",-1,0,0,false},
["-36:Alliance:true"]={"routed",153.74099104478,33,32,true},
["-36:Horde:false"]={"routed",153.74099104478,33,32,true},
["-36:Horde:true"]={"routed",153.74099104478,33,32,true},
["40:Alliance:false"]={"no_quest",-1,0,0,false},
["40:Alliance:true"]={"routed",145.21506069652,35,34,true},
["40:Horde:false"]={"routed",145.21506069652,35,34,true},
["40:Horde:true"]={"routed",145.21506069652,35,34,true},
["-40:Alliance:false"]={"no_quest",-1,0,0,false},
["-40:Alliance:true"]={"routed",145.21506069652,35,34,true},
["-40:Horde:false"]={"routed",145.21506069652,35,34,true},
["-40:Horde:true"]={"routed",145.21506069652,35,34,true},
["45:Alliance:false"]={"no_quest",-1,0,0,false},
["45:Alliance:true"]={"routed",33.772274626866,7,6,true},
["45:Horde:false"]={"routed",33.772274626866,7,6,true},
["45:Horde:true"]={"routed",33.772274626866,7,6,true},
["-45:Alliance:false"]={"no_quest",-1,0,0,false},
["-45:Alliance:true"]={"routed",33.772274626866,7,6,true},
["-45:Horde:false"]={"routed",33.772274626866,7,6,true},
["-45:Horde:true"]={"routed",33.772274626866,7,6,true},
["46:Alliance:false"]={"no_quest",-1,0,0,false},
["46:Alliance:true"]={"routed",54.355645771144,13,12,true},
["46:Horde:false"]={"routed",54.355645771144,13,12,true},
["46:Horde:true"]={"routed",54.355645771144,13,12,true},
["-46:Alliance:false"]={"no_quest",-1,0,0,false},
["-46:Alliance:true"]={"routed",54.355645771144,13,12,true},
["-46:Horde:false"]={"routed",54.355645771144,13,12,true},
["-46:Horde:true"]={"routed",54.355645771144,13,12,true},
["47:Alliance:false"]={"no_quest",-1,0,0,false},
["47:Alliance:true"]={"routed",66.978817910448,17,16,true},
["47:Horde:false"]={"routed",66.978817910448,17,16,true},
["47:Horde:true"]={"routed",66.978817910448,17,16,true},
["-47:Alliance:false"]={"no_quest",-1,0,0,false},
["-47:Alliance:true"]={"routed",66.978817910448,17,16,true},
["-47:Horde:false"]={"routed",66.978817910448,17,16,true},
["-47:Horde:true"]={"routed",66.978817910448,17,16,true},
["48:Alliance:false"]={"no_quest",-1,0,0,false},
["48:Alliance:true"]={"routed",90.859414925373,23,22,true},
["48:Horde:false"]={"routed",90.859414925373,23,22,true},
["48:Horde:true"]={"routed",90.859414925373,23,22,true},
["-48:Alliance:false"]={"no_quest",-1,0,0,false},
["-48:Alliance:true"]={"routed",90.859414925373,23,22,true},
["-48:Horde:false"]={"routed",90.859414925373,23,22,true},
["-48:Horde:true"]={"routed",90.859414925373,23,22,true},
["49:Alliance:false"]={"no_quest",-1,0,0,false},
["49:Alliance:true"]={"routed",123.26594228856,27,26,true},
["49:Horde:false"]={"routed",123.26594228856,27,26,true},
["49:Horde:true"]={"routed",123.26594228856,27,26,true},
["-49:Alliance:false"]={"no_quest",-1,0,0,false},
["-49:Alliance:true"]={"routed",123.26594228856,27,26,true},
["-49:Horde:false"]={"routed",123.26594228856,27,26,true},
["-49:Horde:true"]={"routed",123.26594228856,27,26,true},
["50:Alliance:false"]={"no_quest",-1,0,0,false},
["50:Alliance:true"]={"routed",118.03723781095,29,28,true},
["50:Horde:false"]={"routed",118.03723781095,29,28,true},
["50:Horde:true"]={"routed",118.03723781095,29,28,true},
["-50:Alliance:false"]={"no_quest",-1,0,0,false},
["-50:Alliance:true"]={"routed",118.03723781095,29,28,true},
["-50:Horde:false"]={"routed",118.03723781095,29,28,true},
["-50:Horde:true"]={"routed",118.03723781095,29,28,true},
["51:Alliance:false"]={"no_quest",-1,0,0,false},
["51:Alliance:true"]={"routed",145.21506069652,35,34,true},
["51:Horde:false"]={"routed",145.21506069652,35,34,true},
["51:Horde:true"]={"routed",145.21506069652,35,34,true},
["-51:Alliance:false"]={"no_quest",-1,0,0,false},
["-51:Alliance:true"]={"routed",145.21506069652,35,34,true},
["-51:Horde:false"]={"routed",145.21506069652,35,34,true},
["-51:Horde:true"]={"routed",145.21506069652,35,34,true},
["52:Alliance:false"]={"no_quest",-1,0,0,false},
["52:Alliance:true"]={"routed",150.44376517413,33,32,true},
["52:Horde:false"]={"routed",150.44376517413,33,32,true},
["52:Horde:true"]={"routed",150.44376517413,33,32,true},
["-52:Alliance:false"]={"no_quest",-1,0,0,false},
["-52:Alliance:true"]={"routed",150.44376517413,33,32,true},
["-52:Horde:false"]={"routed",150.44376517413,33,32,true},
["-52:Horde:true"]={"routed",150.44376517413,33,32,true},
["53:Alliance:false"]={"no_quest",-1,0,0,false},
["53:Alliance:true"]={"routed",171.02713631841,39,38,true},
["53:Horde:false"]={"routed",171.02713631841,39,38,true},
["53:Horde:true"]={"routed",171.02713631841,39,38,true},
["-53:Alliance:false"]={"no_quest",-1,0,0,false},
["-53:Alliance:true"]={"routed",171.02713631841,39,38,true},
["-53:Horde:false"]={"routed",171.02713631841,39,38,true},
["-53:Horde:true"]={"routed",171.02713631841,39,38,true},
["55:Alliance:false"]={"routed",158.4039641791,35,34,false},
["55:Alliance:true"]={"routed",64.191556693144,58,58,true},
["55:Horde:false"]={"routed",158.4039641791,35,34,false},
["55:Horde:true"]={"routed",64.191556693144,58,58,true},
["-55:Alliance:false"]={"provider_missing",-1,0,0,false},
["-55:Alliance:true"]={"routed",64.191556693144,58,58,true},
["-55:Horde:false"]={"provider_missing",-1,0,0,false},
["-55:Horde:true"]={"routed",64.191556693144,58,58,true},
["56:Alliance:false"]={"provider_missing",-1,0,0,false},
["56:Alliance:true"]={"routed",179.51797899519,160,160,true},
["56:Horde:false"]={"provider_missing",-1,0,0,false},
["56:Horde:true"]={"routed",179.51797899519,160,160,true},
["-56:Alliance:false"]={"provider_missing",-1,0,0,false},
["-56:Alliance:true"]={"routed",179.51797899519,160,160,true},
["-56:Horde:false"]={"provider_missing",-1,0,0,false},
["-56:Horde:true"]={"routed",179.51797899519,160,160,true},
["57:Alliance:false"]={"provider_missing",-1,0,0,false},
["57:Alliance:true"]={"routed",121.19955024621,96,96,true},
["57:Horde:false"]={"provider_missing",-1,0,0,false},
["57:Horde:true"]={"routed",121.19955024621,96,96,true},
["-57:Alliance:false"]={"provider_missing",-1,0,0,false},
["-57:Alliance:true"]={"routed",121.19955024621,96,96,true},
["-57:Horde:false"]={"provider_missing",-1,0,0,false},
["-57:Horde:true"]={"routed",121.19955024621,96,96,true},
["58:Alliance:false"]={"routed",122.33360621954,18,18,true},
["58:Alliance:true"]={"routed",122.33360621954,18,18,true},
["58:Horde:false"]={"routed",122.33360621954,18,18,true},
["58:Horde:true"]={"routed",122.33360621954,18,18,true},
["-58:Alliance:false"]={"routed",55.721393034826,15,14,false},
["-58:Alliance:true"]={"routed",114.7400119403,29,28,true},
["-58:Horde:false"]={"routed",55.721393034826,15,14,false},
["-58:Horde:true"]={"routed",114.7400119403,29,28,true},
["59:Alliance:false"]={"routed",151.68837045153,38,38,true},
["59:Alliance:true"]={"routed",151.68837045153,38,38,true},
["59:Horde:false"]={"routed",151.68837045153,38,38,true},
["59:Horde:true"]={"routed",151.68837045153,38,38,true},
["-59:Alliance:false"]={"routed",151.68837045153,30,30,true},
["-59:Alliance:true"]={"routed",151.68837045153,30,30,true},
["-59:Horde:false"]={"routed",151.68837045153,30,30,true},
["-59:Horde:true"]={"routed",151.68837045153,30,30,true},
["61:Alliance:false"]={"routed",144.41504477612,29,28,true},
["61:Alliance:true"]={"routed",144.41504477612,29,28,true},
["61:Horde:false"]={"routed",144.41504477612,29,28,true},
["61:Horde:true"]={"routed",144.41504477612,29,28,true},
["-61:Alliance:false"]={"routed",144.41504477612,29,28,true},
["-61:Alliance:true"]={"routed",144.41504477612,29,28,true},
["-61:Horde:false"]={"routed",144.41504477612,29,28,true},
["-61:Horde:true"]={"routed",144.41504477612,29,28,true},
["63:Alliance:false"]={"routed",196.77727310392,30,36,true},
["63:Alliance:true"]={"routed",196.77727310392,30,36,true},
["63:Horde:false"]={"routed",196.77727310392,30,36,true},
["63:Horde:true"]={"routed",196.77727310392,30,36,true},
["-63:Alliance:false"]={"routed",55.721393034826,15,14,false},
["-63:Alliance:true"]={"routed",196.77726948457,148,164,true},
["-63:Horde:false"]={"routed",55.721393034826,15,14,false},
["-63:Horde:true"]={"routed",196.77726948457,148,164,true}
}
local gains={["-57:Alliance:false"]=121.19955024621284,["-56:Alliance:false"]=179.51797899519408,["-55:Alliance:false"]=64.19155669314372,["-10:Alliance:false"]=38.82445443565923,["-10:Alliance:true"]=38.82445443565923,["56:Alliance:false"]=179.51797899519408,["57:Alliance:false"]=121.19955024621284,["-57:Horde:false"]=121.19955024621284,["-56:Horde:false"]=179.51797899519408,["-55:Horde:false"]=64.19155669314372,["-10:Horde:false"]=38.82445443565923,["-10:Horde:true"]=38.82445443565923,["56:Horde:false"]=179.51797899519408,["57:Horde:false"]=121.19955024621284}
local passes=0
local mode=false
C_Map.HasUserWaypoint=function() return mode end
C_Map.GetUserWaypoint=function()if mode then return {uiMapID=1434,position=onMap(1434,tx,ty)} end end
objective={{type="item",itemID=9592,objectiveID=382283,numFulfilled=1,numRequired=40,finished=false,text="Metallic Fragments: 1/40"}}
for _,r in ipairs(rows) do
 local routeIndex,fromIndex,toIndex
 routeIndex,fromIndex,toIndex,x,y,z,tx,ty,id=unpack(r)
 objective={{type="item",itemID=r[10],objectiveID=r[11],numFulfilled=1,numRequired=r[12],finished=false,text="Items collected: 1/"..r[12]}}
 for _,s in ipairs({"Alliance","Horde"})do
  side=s
  for _,pin in ipairs({false,true})do
   mode=pin;native=not pin;ready=false;onQuest=s=="Horde" or id==587 or id==97328
   AT.CancelQuestWalking();t=t+40;update()
   local M,W=painted()
   local path=AT.snapshot and AT.snapshot.path
   local selected=AT.snapshot and AT.snapshot.selected
   local txExpected,tyExpected=norm(1434,tx,ty)
   local exact=selected and selected.map==1434 and math.abs(selected.x-txExpected)<1e-7 and math.abs(selected.y-tyExpected)<1e-7
   local k=routeIndex..":"..s..":"..tostring(mode)
   local baseline=assert(old[k]);local expected=gains[k]
   if expected then
    assert(AT.worldStatus=="routed" and path and exact and M>0 and W>0 and math.abs(path.yards-expected)<.02,"missing verified route "..k..":"..tostring(AT.worldStatus).."/"..tostring(path and path.yards))
    for i=2,#path.waypoints do assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]),"crossed opposing faction settlement") end
    assert(mode and AT.GetWalkingNavigationID()==-1 or not mode and path.questSurveyPhase=="exact-item-survey" and path.questSurveyItemQuest==id and AT.IsQuestSurveyPhaseCurrent(path))
    passes=passes+1
   else
    assert(AT.worldStatus==baseline[1] and M==baseline[3] and W==baseline[4] and (not not exact)==baseline[5] and math.abs((path and path.yards or -1)-baseline[2])<.001,"unexpected change for "..k..":"..tostring(AT.worldStatus))
   end
  end
 end
end

io.flush()

assert(passes==14)
print("Stranglethorn: 2 missing pins and 12 exact active cases restored; 354 previous outcomes retained")

local r
for _,v in ipairs(rows) do if v[1]==-10 then r=v;break end end
assert(r)
x,y,z,tx,ty,id=r[4],r[5],r[6],r[7],r[8],r[9]
side="Alliance";mode=false;native=true;onQuest=true;ready=false
objective={{type="item",itemID=3910,objectiveID=381086,numFulfilled=1,numRequired=15,finished=false}}
local function reset()
 AT.CancelQuestWalking();t=t+40;update()
 return AT.snapshot and AT.snapshot.path
end
local first=assert(reset())
objective[1].numFulfilled=15
assert(not AT.IsQuestSurveyPhaseCurrent(first));t=t+.75;AT.RefreshQuestRoute()
assert(not (AT.snapshot and AT.snapshot.path and AT.snapshot.path.questSurveyPhase=="exact-item-survey"))
objective[1].numFulfilled=1
local function noSpecial(label)
 local p=reset();assert(not(p and p.questSurveyPhase=="exact-item-survey"),label)
end
objective[1].objectiveID=475815;noSpecial("another quest's objective");objective[1].objectiveID=381086
objective[1].itemID=277953;noSpecial("another quest's item");objective[1].itemID=3910
native=false;noSpecial("no live marker");native=true
onQuest=false;noSpecial("not held");onQuest=true
ready=true;noSpecial("turn-in phase");ready=false
indoors=true;noSpecial("indoors");indoors=false
instance=true;noSpecial("inside instance");instance=false
clientBuild="71140";noSpecial("unsupported build");clientBuild="71139"
z=z+35;noSpecial("different floor")
print("STV: exact-item, active phase, UI withdrawal, floor and context guards")
