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

local examples={{1,-2956.5,-3885.4,33.2481803894043,-2828.8,-2792.6,34.12546920776367,false},{2,-2956.5,-3885.4,33.2481803894043,-2828.3,-2801.4,34.56159591674805,false},{4,-2956.5,-3885.4,33.2481803894043,-2822.9,-2800,34.41706848144531,false},{6,-2956.5,-3885.4,33.2481803894043,-2818.7,-2811.5,35.75415802001953,false},{9,-2956.5,-3885.4,33.2481803894043,-2802.7,-2812.2,36.39216613769531,false},{10,-2956.5,-3885.4,33.2481803894043,-2801.3,-2798.4,33.930511474609375,false},{11,-2956.5,-3885.4,33.2481803894043,-2797.2,-2825.4,35.69595718383789,false},{12,-2956.5,-3885.4,33.2481803894043,-2789.7,-2808.1,35.57183074951172,false},{13,-2956.5,-3885.4,33.2481803894043,-2785.5,-2829.2,35.50318145751953,false},{14,-2956.5,-3885.4,33.2481803894043,-2782.6,-2726.1,39.399085998535156,false},{15,-2956.5,-3885.4,33.2481803894043,-2781.9,-2794.9,33.85984802246094,false},{16,-2956.5,-3885.4,33.2481803894043,-2777.1,-2820.6,35.90003204345703,false},{17,-2956.5,-3885.4,33.2481803894043,-2770.5,-2854.8,36.46955871582031,false},{18,-2956.5,-3885.4,33.2481803894043,-2770.2,-2837.9,35.531551361083984,false},{19,-2956.5,-3885.4,33.2481803894043,-2757.4,-2825.6,34.24784851074219,false},{20,-2828.8,-2792.6,34.12546920776367,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{21,-2828.3,-2801.4,34.56159591674805,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{23,-2822.9,-2800,34.41706848144531,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{25,-2818.7,-2811.5,35.75415802001953,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{28,-2802.7,-2812.2,36.39216613769531,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{29,-2801.3,-2798.4,33.930511474609375,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{30,-2797.2,-2825.4,35.69595718383789,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{31,-2789.7,-2808.1,35.57183074951172,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{32,-2785.5,-2829.2,35.50318145751953,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{33,-2782.6,-2726.1,39.399085998535156,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{34,-2781.9,-2794.9,33.85984802246094,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{35,-2777.1,-2820.6,35.90003204345703,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{36,-2770.5,-2854.8,36.46955871582031,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{37,-2770.2,-2837.9,35.531551361083984,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true},{38,-2757.4,-2825.6,34.24784851074219,-2956.6331875488095,-3885.5999728027327,33.67350387573242,true}}

id,m,world,tm,mapShown=1206,1445,1,1445,1445
local db=AT.NQTDB
local expected={["Alliance:1:true"]={1259.3159812709,32,134},["Alliance:2:true"]={1250.697780602,32,134},["Alliance:4:true"]={1254.349233544,36,150},["Alliance:6:true"]={1245.1896118167,34,140},["Alliance:9:true"]={1251.0924864201,46,156},["Alliance:10:true"]={1264.2158198629,36,152},["Alliance:11:true"]={1238.96246157,24,136},["Alliance:12:true"]={1260.8104349687,26,128},["Alliance:13:true"]={1241.0027208401,34,136},["Alliance:14:true"]={1344.5975894953,30,136},["Alliance:15:true"]={1275.9401627903,30,128},["Alliance:16:true"]={1253.5650667887,24,130},["Alliance:17:true"]={1232.0958927387,30,134},["Alliance:18:true"]={1241.3831970229,26,130},["Alliance:19:true"]={1257.0291865683,24,102},["Alliance:20:true"]={6111.6729631841,9,270},["Alliance:20:false"]={6111.6729631841,9,270},["Alliance:21:true"]={6108.3757373134,5,266},["Alliance:21:false"]={6108.3757373134,5,266},["Alliance:23:true"]={6100.4155383085,11,270},["Alliance:23:false"]={6100.4155383085,11,270},["Alliance:25:true"]={6093.8210865672,13,270},["Alliance:25:false"]={6093.8210865672,13,270},["Alliance:28:true"]={6077.9006885572,17,270},["Alliance:28:false"]={6077.9006885572,17,270},["Alliance:29:true"]={6085.8608875622,15,268},["Alliance:29:false"]={6085.8608875622,15,268},["Alliance:30:true"]={6066.6432636816,21,268},["Alliance:30:false"]={6066.6432636816,21,268},["Alliance:31:true"]={6074.6034626866,15,268},["Alliance:31:false"]={6074.6034626866,15,268},["Alliance:32:true"]={6047.425639801,17,266},["Alliance:32:false"]={6047.425639801,17,266},["Alliance:33:true"]={6146.2452537313,13,280},["Alliance:33:false"]={6146.2452537313,13,280},["Alliance:34:true"]={6079.2664358209,15,268},["Alliance:34:false"]={6079.2664358209,15,268},["Alliance:35:true"]={6052.0886129353,19,268},["Alliance:35:false"]={6052.0886129353,19,268},["Alliance:36:true"]={6029.5737631841,17,266},["Alliance:36:false"]={6029.5737631841,17,266},["Alliance:37:true"]={1243.2532432808,22,130},["Alliance:37:false"]={1243.2532432808,22,130},["Alliance:38:true"]={1258.8992211106,26,140},["Alliance:38:false"]={1258.8992211106,26,140},["Horde:1:true"]={1259.3159812709,32,134},["Horde:2:true"]={1250.697780602,32,134},["Horde:4:true"]={1254.349233544,36,150},["Horde:6:true"]={1245.1896118167,34,140},["Horde:9:true"]={1251.0924864201,46,156},["Horde:10:true"]={1264.2158198629,36,152},["Horde:11:true"]={1238.96246157,24,136},["Horde:12:true"]={1260.8104349687,26,128},["Horde:13:true"]={1241.0027208401,34,136},["Horde:14:true"]={1344.5975894953,30,136},["Horde:15:true"]={1275.9401627903,30,128},["Horde:16:true"]={1253.5650667887,24,130},["Horde:17:true"]={1232.0958927387,30,134},["Horde:18:true"]={1241.3831970229,26,130},["Horde:19:true"]={1257.0291865683,24,102},["Horde:20:true"]={5300.3383562189,17,232},["Horde:20:false"]={5300.3383562189,17,232},["Horde:21:true"]={5297.0411303483,15,230},["Horde:21:false"]={5297.0411303483,15,230},["Horde:23:true"]={5305.0013293532,15,230},["Horde:23:false"]={5305.0013293532,15,230},["Horde:25:true"]={5311.5957810945,13,228},["Horde:25:false"]={5311.5957810945,13,228},["Horde:28:true"]={5327.5161791045,11,228},["Horde:28:false"]={5327.5161791045,11,228},["Horde:29:true"]={5328.8819263682,11,230},["Horde:29:false"]={5328.8819263682,11,230},["Horde:30:true"]={5332.1791522388,9,226},["Horde:30:false"]={5332.1791522388,9,226},["Horde:31:true"]={5340.1393512438,15,234},["Horde:31:false"]={5340.1393512438,15,234},["Horde:32:true"]={5351.3967761194,11,230},["Horde:32:false"]={5351.3967761194,11,230},["Horde:33:true"]={5361.2884537313,13,232},["Horde:33:false"]={5361.2884537313,13,232},["Horde:34:true"]={5344.8023243781,11,230},["Horde:34:false"]={5344.8023243781,11,230},["Horde:35:true"]={5356.0597492537,7,226},["Horde:35:false"]={5356.0597492537,7,226},["Horde:36:true"]={5369.2486527363,5,222},["Horde:36:false"]={5369.2486527363,5,222},["Horde:37:true"]={1243.2532432808,22,130},["Horde:37:false"]={1243.2532432808,22,130},["Horde:38:true"]={1258.8992211106,26,140},["Horde:38:false"]={1258.8992211106,26,140}}
for _,s in ipairs({"Alliance","Horde"}) do side=s
for _,row in ipairs(examples) do
 local num,a,b,c,d,e,f,turn=unpack(row)
 x,y,z,tx,ty=a,b,c,d,e
 ready=turn
 for _,poi in ipairs(turn and {true,false} or {true}) do
   native=poi
   objective={{type="item",itemID=5884,numRequired=40,finished=turn}}
   local function reset() AT.CancelQuestWalking();t=t+40;update();local p=AT.snapshot and AT.snapshot.path;local m,w=painted();return p and p.yards,m,w,AT.worldStatus end
   reset()
   local p=AT.snapshot and AT.snapshot.path;local M,W=painted();local goal=AT.snapshot and AT.snapshot.selected
   local nx,ny=norm(1445,d,e)
   local hit=goal and goal.map==1445 and math.abs(goal.x-nx)<1e-7 and math.abs(goal.y-ny)<1e-7
   local E=assert(expected[s..":"..num..":"..tostring(poi)])
   if E[1]==0 then assert(not p and M==0 and W==0 and AT.worldStatus=="provider_missing","unverified terrain must stay held")
   else assert(p and hit and M==E[2] and W==E[3] and M>0 and W>0 and AT.worldStatus=="routed" and math.abs(p.yards-E[1])<.01,"Jarl Needs Eyes exact plan uses both actual renderers") end
   if poi and E[1]>0 then
    local a,h=db.NativeSurveyLegs[1445],db.HordeNativeSurveyLegs[1445]
    local function compare(label)
     local A,H={},{}
     for k=1,17 do A[k]=table.remove(a.legs);H[k]=table.remove(h.legs) end
     local by,bm,bw,bs=reset()
     for k=17,1,-1 do table.insert(a.legs,A[k]);table.insert(h.legs,H[k]) end
     local ay,am,aw,as=reset()
     assert(by==ay and bm==am and bw==aw and bs==as,label)
    end
    for n=1,5 do
     side=n==1 and "Unknown" or s;clientBuild=n==2 and "71140" or "71139";indoors=n==3;instance=n==4;z=c+(n==5 and 25 or 0)
     compare("new survey changes guarded context")
    end
    side=s;clientBuild="71139";indoors=false;instance=false;z=c
    C_Map.HasUserWaypoint=function()return true end
    C_Map.GetUserWaypoint=function()return {uiMapID=1445,position=onMap(1445,tx,ty)} end
    assert(AT.GetWalkingNavigationID()==-1)
    compare("new quest-only survey changes native pin")
    C_Map.HasUserWaypoint,C_Map.GetUserWaypoint=nil,nil;reset()
   end
 end
end
end
