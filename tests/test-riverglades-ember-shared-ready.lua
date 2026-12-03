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


local pin
C_Map.HasUserWaypoint=function() return pin~=nil end
C_Map.GetUserWaypoint=function() return pin end
local function noWrite() error("must not mutate native waypoint") end
C_Map.SetUserWaypoint,C_Map.ClearUserWaypoint=noWrite,noWrite
id,m,world,tm,mapShown=95156,2548,0,2548,2548
x,y,z=-8942.2,-4600,26.1783981323242
tx,ty=-9041.9,-5101.1
side,ready,native="Alliance",true,true
objective={{type="item",itemID=268536,objectiveID=470087,numRequired=3,numFulfilled=3,finished=true}}
local function sample()
 AT.CancelQuestWalking();t=t+40;update()
 local m,w=0,0
 for _,l in ipairs(widgetList) do
  if l.isLine and l.shown and l.parent.shown then
   if l.parent.parent==worldCanvas then w=w+1 else m=m+1 end
  end
 end
 local s=AT.snapshot
 return AT.worldStatus,s and s.path and s.path.yards,m,w,s and s.selected
end
local case={[95156]={470087,268536,3},[95184]={470145,7964,8},[95912]={471652,271425,1}}

local points={{-8942.2,-4600,26.1783981323242},{-8871.8,-4575.6,27.46083068847656}}
local baseline=[=[
1	95156	Alliance	typed	routed	625.850726	30	108	true
1	95156	Alliance	fallback	unreachable	0.000000	0	0	false
1	95156	Alliance	pin	routed	625.850726	30	108	true
1	95156	Alliance	active	arrival	0.000000	0	0	false
1	95156	Horde	typed	hostile_settlement	0.000000	0	0	false
1	95156	Horde	fallback	turnin_missing	0.000000	0	0	false
1	95156	Horde	pin	hostile_settlement	0.000000	0	0	false
1	95156	Horde	active	arrival	0.000000	0	0	false
1	95184	Alliance	typed	unreachable	0.000000	0	0	false
1	95184	Alliance	fallback	turnin_missing	0.000000	0	0	false
1	95184	Alliance	pin	routed	625.850726	30	108	true
1	95184	Alliance	active	unreachable	0.000000	0	0	false
1	95184	Horde	typed	hostile_settlement	0.000000	0	0	false
1	95184	Horde	fallback	turnin_missing	0.000000	0	0	false
1	95184	Horde	pin	hostile_settlement	0.000000	0	0	false
1	95184	Horde	active	hostile_settlement	0.000000	0	0	false
1	95912	Alliance	typed	unreachable	0.000000	0	0	false
1	95912	Alliance	fallback	unreachable	0.000000	0	0	false
1	95912	Alliance	pin	routed	625.850726	30	108	true
1	95912	Alliance	active	unreachable	0.000000	0	0	false
1	95912	Horde	typed	hostile_settlement	0.000000	0	0	false
1	95912	Horde	fallback	turnin_missing	0.000000	0	0	false
1	95912	Horde	pin	hostile_settlement	0.000000	0	0	false
1	95912	Horde	active	hostile_settlement	0.000000	0	0	false
1	95157	Alliance	typed	unreachable	0.000000	0	0	false
1	95157	Alliance	fallback	turnin_missing	0.000000	0	0	false
1	95157	Alliance	pin	routed	625.850726	30	108	true
1	95157	Alliance	active	unreachable	0.000000	0	0	false
1	95157	Horde	typed	hostile_settlement	0.000000	0	0	false
1	95157	Horde	fallback	turnin_missing	0.000000	0	0	false
1	95157	Horde	pin	hostile_settlement	0.000000	0	0	false
1	95157	Horde	active	hostile_settlement	0.000000	0	0	false
2	95156	Alliance	typed	routed	661.505979	30	118	true
2	95156	Alliance	fallback	unreachable	0.000000	0	0	false
2	95156	Alliance	pin	routed	661.505979	30	118	true
2	95156	Alliance	active	arrival	0.000000	0	0	false
2	95156	Horde	typed	hostile_settlement	0.000000	0	0	false
2	95156	Horde	fallback	turnin_missing	0.000000	0	0	false
2	95156	Horde	pin	hostile_settlement	0.000000	0	0	false
2	95156	Horde	active	arrival	0.000000	0	0	false
2	95184	Alliance	typed	unreachable	0.000000	0	0	false
2	95184	Alliance	fallback	turnin_missing	0.000000	0	0	false
2	95184	Alliance	pin	routed	661.505979	30	118	true
2	95184	Alliance	active	unreachable	0.000000	0	0	false
2	95184	Horde	typed	hostile_settlement	0.000000	0	0	false
2	95184	Horde	fallback	turnin_missing	0.000000	0	0	false
2	95184	Horde	pin	hostile_settlement	0.000000	0	0	false
2	95184	Horde	active	hostile_settlement	0.000000	0	0	false
2	95912	Alliance	typed	unreachable	0.000000	0	0	false
2	95912	Alliance	fallback	unreachable	0.000000	0	0	false
2	95912	Alliance	pin	routed	661.505979	30	118	true
2	95912	Alliance	active	unreachable	0.000000	0	0	false
2	95912	Horde	typed	hostile_settlement	0.000000	0	0	false
2	95912	Horde	fallback	turnin_missing	0.000000	0	0	false
2	95912	Horde	pin	hostile_settlement	0.000000	0	0	false
2	95912	Horde	active	hostile_settlement	0.000000	0	0	false
2	95157	Alliance	typed	unreachable	0.000000	0	0	false
2	95157	Alliance	fallback	turnin_missing	0.000000	0	0	false
2	95157	Alliance	pin	routed	661.505979	30	118	true
2	95157	Alliance	active	unreachable	0.000000	0	0	false
2	95157	Horde	typed	hostile_settlement	0.000000	0	0	false
2	95157	Horde	fallback	turnin_missing	0.000000	0	0	false
2	95157	Horde	pin	hostile_settlement	0.000000	0	0	false
2	95157	Horde	active	hostile_settlement	0.000000	0	0	false
]=]
local controls,checks,recovered={},0,0
for line in baseline:gmatch("[^\n]+")do controls[#controls+1]=line end
for k,coords in ipairs(points)do
 for _,q in ipairs({95156,95184,95912,95157})do id=q
  for _,f in ipairs({"Alliance","Horde"})do side=f
   for _,mode in ipairs({"typed","fallback","pin","active"})do
    x,y,z=unpack(coords);tx,ty=-9041.9,-5101.1
    ready=mode~="active";native=mode=="typed" or mode=="active"
    pin=mode=="pin" and {uiMapID=2548,position=onMap(2548,tx,ty)} or nil
    local c=case[q]
    objective=c and {{type="item",itemID=c[2],objectiveID=c[1],numRequired=c[3],numFulfilled=ready and c[3] or 0,finished=ready}} or {}
    local state,yards,mini,big,point=sample()
    local a,b=norm(2548,tx,ty)
    local exact=point and point.map==2548 and math.abs(point.x-a)<1e-7 and math.abs(point.y-b)<1e-7
    checks=checks+1
    if (q==95184 or q==95912) and f=="Alliance" and mode=="typed" then
     local target=k==1 and 625.85072584247 or 661.505979
     assert(state=="routed" and math.abs(yards-target)<.01 and mini>0 and big>0 and exact,
        "missing scoped Ember return: "..q.."/"..k.."/"..tostring(state))
     recovered=recovered+1
    else
     local row=table.concat({k,q,f,mode,tostring(state),("%.6f"):format(yards or 0),mini,big,tostring(not not exact)},"\t")
     assert(row==controls[checks],"unrelated Ember route changed at "..checks..": "..row)
    end
   end
  end
 end
end

assert(checks==64 and recovered==4)
print("PASS four exact Ember ready routes, both overlays and 60 unchanged controls")
