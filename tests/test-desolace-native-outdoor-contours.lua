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


local cases={{5,1,1443,-1703.8,3107.6,32.93190383911133,1443,-1873.6,3024.6},{6,1,1443,-1873.6,3024.6,19.52877426147461,1443,-1703.8,3107.6},{7,1,1443,-2151.4,2144.7,66.8567123413086,1443,-1914.6,2280.9},{8,1,1443,-1914.6,2280.9,59.57482147216797,1443,-2151.4,2144.7},{13,1,1443,-1914.6,2280.9,59.57482147216797,1443,-2114.7,2608.5},{14,1,1443,-2114.7,2608.5,60.95696258544922,1443,-1914.6,2280.9},{19,1,1443,-2151.4,2144.7,66.8567123413086,1443,-2114.7,2608.5},{20,1,1443,-2114.7,2608.5,60.95696258544922,1443,-2151.4,2144.7},{21,1,1443,-1877.3,3020.7,20.466157913208008,1443,-2114.7,2608.5},{22,1,1443,-2114.7,2608.5,60.95696258544922,1443,-1877.3,3020.7},{23,1,1443,-1914.6,2280.9,59.57482147216797,1443,-2264.6,1601.7},{24,1,1443,-2264.6,1601.7,73.62169647216797,1443,-1914.6,2280.9},{25,1,1443,-1153.9,2711.9,111.27555084228516,1443,-1873.6,3024.6},{26,1,1443,-1873.6,3024.6,19.52877426147461,1443,-1153.9,2711.9},{29,1,1443,-1703.8,3107.6,32.93190383911133,1443,-1914.6,2280.9},{30,1,1443,-1914.6,2280.9,59.57482147216797,1443,-1703.8,3107.6},{31,1,1443,-1153.9,2711.9,111.27555084228516,1443,-1914.6,2280.9},{32,1,1443,-1914.6,2280.9,59.57482147216797,1443,-1153.9,2711.9}}


local expected={["5:Alliance:1443"]={"hostile_settlement",0,0,0,false},
["5:Alliance:1414"]={"hostile_settlement",0,0,0,false},
["6:Alliance:1443"]={"offmesh",0,0,0,false},
["6:Alliance:1414"]={"offmesh",0,0,0,false},
["7:Alliance:1443"]={"routed",381.05525174129,39,80,true},
["7:Alliance:1414"]={"routed",381.05525174129,39,80,true},
["8:Alliance:1443"]={"routed",381.05525174129,51,80,true},
["8:Alliance:1414"]={"routed",381.05525174129,51,80,true},
["13:Alliance:1443"]={"routed",476.00818831076,42,94,true},
["13:Alliance:1414"]={"routed",476.00818831076,42,94,true},
["14:Alliance:1443"]={"routed",476.00818831076,34,72,true},
["14:Alliance:1414"]={"routed",476.00818831076,34,72,true},
["19:Alliance:1443"]={"routed",616.59880204944,26,82,true},
["19:Alliance:1414"]={"routed",616.59880204944,26,82,true},
["20:Alliance:1443"]={"routed",616.59879912051,52,90,true},
["20:Alliance:1414"]={"routed",616.59879912051,52,90,true},
["21:Alliance:1443"]={"routed",527.15777485443,26,56,true},
["21:Alliance:1414"]={"routed",527.15777485443,26,56,true},
["22:Alliance:1443"]={"routed",527.15778949909,34,56,true},
["22:Alliance:1414"]={"routed",527.15778949909,34,56,true},
["23:Alliance:1443"]={"routed",907.89129552239,47,190,true},
["23:Alliance:1414"]={"routed",907.89129552239,47,190,true},
["24:Alliance:1443"]={"routed",907.89129552239,39,190,true},
["24:Alliance:1414"]={"routed",907.89129552239,39,190,true},
["25:Alliance:1443"]={"routed",1096.7703084577,47,230,true},
["25:Alliance:1414"]={"routed",1096.7703084577,47,230,true},
["26:Alliance:1443"]={"routed",1096.7703084577,43,230,true},
["26:Alliance:1414"]={"routed",1096.7703084577,43,230,true},
["29:Alliance:1443"]={"hostile_settlement",0,0,0,false},
["29:Alliance:1414"]={"hostile_settlement",0,0,0,false},
["30:Alliance:1443"]={"offmesh",0,0,0,false},
["30:Alliance:1414"]={"offmesh",0,0,0,false},
["31:Alliance:1443"]={"routed",988.85903283582,41,212,true},
["31:Alliance:1414"]={"routed",988.85903283582,41,212,true},
["32:Alliance:1443"]={"routed",988.85903283582,39,212,true},
["32:Alliance:1414"]={"routed",988.85903283582,39,212,true},
["5:Horde:1443"]={"routed",262.30194620508,68,76,true},
["5:Horde:1414"]={"routed",262.30194620508,68,76,true},
["6:Horde:1443"]={"routed",204.79941094527,41,44,true},
["6:Horde:1414"]={"routed",204.79941094527,41,44,true},
["7:Horde:1443"]={"routed",381.05525174129,39,80,true},
["7:Horde:1414"]={"routed",381.05525174129,39,80,true},
["8:Horde:1443"]={"routed",381.05525174129,51,80,true},
["8:Horde:1414"]={"routed",381.05525174129,51,80,true},
["13:Horde:1443"]={"routed",476.00818831076,42,94,true},
["13:Horde:1414"]={"routed",476.00818831076,42,94,true},
["14:Horde:1443"]={"routed",476.00818831076,34,72,true},
["14:Horde:1414"]={"routed",476.00818831076,34,72,true},
["19:Horde:1443"]={"routed",616.59880204944,26,82,true},
["19:Horde:1414"]={"routed",616.59880204944,26,82,true},
["20:Horde:1443"]={"routed",616.59879912051,52,90,true},
["20:Horde:1414"]={"routed",616.59879912051,52,90,true},
["21:Horde:1443"]={"routed",527.15777485443,26,56,true},
["21:Horde:1414"]={"routed",527.15777485443,26,56,true},
["22:Horde:1443"]={"routed",527.15778949909,34,56,true},
["22:Horde:1414"]={"routed",527.15778949909,34,56,true},
["23:Horde:1443"]={"routed",907.89129552239,47,190,true},
["23:Horde:1414"]={"routed",907.89129552239,47,190,true},
["24:Horde:1443"]={"routed",907.89129552239,39,190,true},
["24:Horde:1414"]={"routed",907.89129552239,39,190,true},
["25:Horde:1443"]={"routed",1096.7703084577,47,230,true},
["25:Horde:1414"]={"routed",1096.7703084577,47,230,true},
["26:Horde:1443"]={"routed",1096.7703084577,43,230,true},
["26:Horde:1414"]={"routed",1096.7703084577,43,230,true},
["29:Horde:1443"]={"routed",946.16229395886,52,98,true},
["29:Horde:1414"]={"routed",946.16229395886,52,98,true},
["30:Horde:1443"]={"routed",928.9432358209,39,216,true},
["30:Horde:1414"]={"routed",928.9432358209,39,216,true},
["31:Horde:1443"]={"routed",988.85903283582,41,212,true},
["31:Horde:1414"]={"routed",988.85903283582,41,212,true},
["32:Horde:1443"]={"routed",988.85903283582,39,212,true},
["32:Horde:1414"]={"routed",988.85903283582,39,212,true}}
local changed={[5]={19.52877426147461,3128},[13]={60.95696258544922,3128},[14]={59.57482147216797,3128},[19]={60.95696258544922,3128},[20]={66.8567123413086,3128},[21]={60.95696258544922,3128},[22]={20.466157913208008,3128},[29]={59.57482147216797,3128}}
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
 assert(r,"scoped Desolace runtime record disappeared")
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
   if changed[i] and (s=="Horde" or (i~=5 and i~=29)) and region==m then
    local db=AT.NQTDB;local q=assert((s=="Horde" and db.HordeNativeSurveyLegs or db.NativeSurveyLegs)[m]);assert(q.side==(s=="Horde" and 2 or 1))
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
    for _,v in ipairs(old[world]) do table.insert(check[world],v) end;table.insert(check[world],{s=="Horde" and 1 or 2,x-2,y-2,x+2,y+2});db.FactionSettlementHazards=check
    local blocked,yards,mini,wm=sample()
    assert(blocked~="routed" and yards==0 and mini==0 and wm==0,"native-only path ignored an actual opposing guard rectangle")
    db.FactionSettlementHazards=old
   end
  end
 end
end
local a,b=norm(1443,-1703.8,3107.6); local tukk={map=1443,x=a,y=b}; side="Alliance";assert(AT.IsFactionWalkSegmentSafe(tukk,tukk)==false,"actual Shadowprey guard must reject Alliance Tukk arrival"); side="Horde"; assert(AT.IsFactionWalkSegmentSafe(tukk,tukk)==true,"Horde Tukk is a same-faction destination");
print("Desolace outdoor access: eight native-only signed directions, 44 unaffected map-view outcomes and 140 signed-scope controls")

