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




m,world,tm,mapShown=2548,0,2548,2548
local pinned=false
C_Map.HasUserWaypoint=function()return pinned end
C_Map.GetUserWaypoint=function()if pinned then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local cases={
 {1,94614,468989,258574,8,1,-9112.4,-4158.3,24.93851661682129,-9031,-4356.4},
 {2,94614,468990,258573,8,1,-9102.6,-4577.9,9.962410926818848,-9034.2,-4371.6},
 {3,94615,469543,267223,1,0,-9013.6,-4281,10.952691078186035,-8986.1,-4521.5},
 {8,94842,469225,266156,4,0,-9030.9,-4379.5,12.057991981506348,-9102.6,-4577.9},
 {9,94842,469578,267266,8,0,-9027.1,-4341.3,12.717008590698242,-9112.4,-4158.3},
 {14,94889,469303,256795,8,1,-7870.9,-3425.6,161.74664306640625,-8035.6,-3295.9},
 {15,94889,469573,256799,8,1,-7870.9,-3425.6,161.74664306640625,-8010.4,-3275.6},
 {17,94923,469335,266884,1,0,-9106.5,-4091.1,24.442882537841797,-9013.6,-4281},
 {18,94925,469337,266888,8,0,-8344.6,-4919.7,22.880096435546875,-8294.9,-4721.3},
 {20,95119,469850,257901,10,1,-7850.5,-6100.3,0.9705413579940796,-7992.1,-5916.4},
 {21,95119,469851,257910,10,1,-7992.1,-5916.4,2.549260139465332,-7756.5,-6099.8},
 {23,95156,470087,268536,3,0,-8940.3,-4376.8,12.523453712463379,-8942.2,-4600},
 {24,95261,470197,268632,15,0,-8344.6,-4919.7,22.880096435546875,-8502.8,-5048},
 {30,95986,471755,281052,1,0,-8344.6,-4919.7,22.880096435546875,-8190.6,-4791.1},
 {31,95988,471769,271650,3,0,-7627.8,-6142.2,1.2298709154129028,-7850.5,-6100.3},
 {38,96081,472118,4338,20,0,-8456,-4901.6,24.194406509399414,-8417.4,-4700.1},
 {41,94614,468989,258574,8,1,-9048.5,-4127.7,24.420061111450195,-9031,-4356.4},
 {42,94614,468990,258573,8,1,-9112.4,-4158.3,24.93851661682129,-9034.2,-4371.6},
 {48,94842,469225,266156,4,0,-9034.2,-4371.6,11.851386070251465,-9102.6,-4577.9},
 {49,94842,469578,267266,8,0,-9025.8,-4349.3,12.900161743164062,-9112.4,-4158.3},
 {53,94889,469302,256797,8,1,-7870.9,-3425.6,161.74664306640625,-7973.9,-3236.2},
 {54,94889,469303,256795,8,1,-7830.1,-3233.9,179.3162078857422,-8035.6,-3295.9},
 {58,94925,469337,266888,8,0,-8358,-4951.4,24.54845428466797,-8294.9,-4721.3},
 {61,95119,469851,257910,10,1,-7992.1,-5916.4,2.549260139465332,-7734.1,-6127.4},
 {63,95156,470087,268536,3,0,-8956,-4371.1,12.658267974853516,-8942.2,-4600},
 {64,95261,470197,268632,15,0,-8340.3,-4890.6,24.767070770263672,-8502.8,-5048},
 {66,95561,471659,271431,6,0,-9102.6,-4577.9,9.962410926818848,-9177.2,-4940.5},
 {70,95986,471755,281052,1,0,-8358,-4951.4,24.54845428466797,-8190.6,-4791.1},
 {71,95988,471769,271650,3,0,-7624.8,-6139.9,1.3368490934371948,-7850.5,-6100.3},
 {78,96081,472118,4338,20,0,-8340.3,-4890.6,24.767070770263672,-8417.4,-4700.1},
 {80,94614,468989,258574,8,1,-9102.6,-4577.9,9.962410926818848,-9031,-4356.4},
 {81,94614,468990,258573,8,1,-8875.6,-4552.5,27.261960983276367,-9034.2,-4371.6},
 {82,94615,469543,267223,1,0,-9112.4,-4158.3,24.93851661682129,-8986.1,-4521.5},
 {85,94678,469075,255772,8,1,-8369.6,-3303.8,168.00057983398438,-8539.4,-3418.5},
 {87,94842,469225,266156,4,0,-9022,-4371.6,13.084328651428223,-9102.6,-4577.9},
 {88,94842,469578,267266,8,0,-9026.1,-4354.2,12.25221061706543,-9112.4,-4158.3},
 {92,94889,469302,256797,8,1,-7758.6,-3267.9,178.75233459472656,-7973.9,-3236.2},
 {93,94889,469303,256795,8,1,-7819.9,-3252.1,179.14871215820312,-8035.6,-3295.9},
 {94,94889,469573,256799,8,1,-7826.2,-3438.4,161.182861328125,-8010.4,-3275.6},
 {96,94923,469335,266884,1,0,-8986.1,-4521.5,26.786035537719727,-9013.6,-4281},
 {97,94925,469337,266888,8,0,-8456,-4901.6,24.194406509399414,-8294.9,-4721.3},
 {99,95119,469850,257901,10,1,-7786,-6121.3,1.6406625509262085,-7992.1,-5916.4},
 {100,95119,469851,257910,10,1,-7992.1,-5916.4,2.549260139465332,-7692.1,-6117.8},
 {102,95156,470087,268536,3,0,-9030.9,-4379.5,12.057991981506348,-8942.2,-4600},
 {105,95561,471659,271431,6,0,-9102.6,-4577.9,9.962410926818848,-9170.4,-4953},
 {108,95975,471782,271823,20,0,-8417.4,-4700.1,28.37543487548828,-8493,-4973.2},
 {109,95986,471755,281052,1,0,-8404,-4681.8,28.85525131225586,-8190.6,-4791.1},
 {110,95988,471769,271650,3,0,-7992.1,-5916.4,2.549260139465332,-7850.5,-6100.3},
 {118,94614,468990,258573,8,1,-9048.5,-4127.7,24.420061111450195,-9034.2,-4371.6},
 {119,94615,469543,267223,1,0,-9048.5,-4127.7,24.420061111450195,-8986.1,-4521.5},
 {124,94842,469225,266156,4,0,-8875.6,-4552.5,27.261960983276367,-9102.6,-4577.9},
 {125,94842,469578,267266,8,0,-9031,-4356.4,11.938097953796387,-9112.4,-4158.3},
 {129,94889,469302,256797,8,1,-7774.9,-3135.5,183.71498107910156,-7973.9,-3236.2},
 {130,94889,469303,256795,8,1,-7829.4,-3195.6,182.0005645751953,-8035.6,-3295.9},
}

for _,case in ipairs({24,54,129}) do
 local binding
 for _,r in ipairs(cases) do if r[1]==case then binding=r;break end end
 local key,oid,credit,need,monster
 key,id,oid,credit,need,monster,x,y,z,tx,ty=unpack(assert(binding))
 for _,faction in ipairs({"Alliance","Horde"}) do
  side,pinned,native,onQuest,clientBuild=faction,false,true,true,"71139"
  objective={{type=monster==1 and "monster" or "item",npcID=monster==1 and credit or nil,itemID=monster==0 and credit or nil,objectiveID=oid,numRequired=need,numFulfilled=1,finished=false}}
  if case==24 then objective[2]={type="item",itemID=268664,objectiveID=470208,numRequired=8,numFulfilled=8,finished=true}
  else
   local other=case==54 and {256797,469302} or {256795,469303}
   objective[2]={type="monster",npcID=other[1],objectiveID=other[2],numRequired=8,numFulfilled=8,finished=true}
   objective[3]={type="monster",npcID=256799,objectiveID=469573,numRequired=8,numFulfilled=8,finished=true}
  end
  local function hits()
   AT.CancelQuestWalking();t=t+40;update()
   local route=AT.snapshot
   local selected=route and route.selected
   local u,v=norm(tm,tx,ty)
   local a,b=painted()
   return AT.worldStatus=="routed" and a>0 and b>0 and selected and selected.map==tm and math.abs(selected.x-u)<1.e-7 and math.abs(selected.y-v)<1.e-7
  end
  if case==24 or faction=="Alliance" then
   assert(hits(),"missing exact route for "..faction..":"..case)
   objective[1].objectiveID=oid+1000000;assert(not hits(),"accepted wrong objective")
   objective[1].objectiveID=oid;objective[1].numFulfilled=need;objective[1].finished=true;assert(not hits(),"accepted completed objective")
   objective[1].numFulfilled=1;objective[1].finished=false;onQuest=false;assert(not hits(),"accepted inactive quest")
   onQuest=true;clientBuild="99999";assert(not hits(),"accepted wrong client build")
  else assert(not hits(),"Alliance quest-only edge leaked to Horde") end
 end
end
print("PASS exact Riverglades quest routes for correct objective, faction, phase and build")
