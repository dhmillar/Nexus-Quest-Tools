-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(root.."/"..f..".lua"))("NQT",AT)end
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
local chart={
 [1450]={1450,1,3,1414,6952.0830078125,-3689.5832519531,8491.666015625,-1381.25},
 [1445]={1445,1,3,1414,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484},
 [1447]={1447,1,3,1414,1960.41662597656,-8347.916015625,5341.6665039062,-3277.0832519531},
 [1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828},
 [1433]={1433,0,3,1415,-10022.916015625,-3852.083984375,-8575.0,-1681.25},
 [1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},
 [1435]={1435,0,3,1415,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062},
 [1436]={1436,0,3,1415,-11733.333007812,-483.33331298828,-9400.0,3016.6665039062},
 [1440]={1440,1,3,1414,829.16662597656,-4066.6665039062,4672.9165039062,1699.9998779297},
 [2652]={2652,1,3,1414,-3266.666015625,-25.0,-1900.0,2025.0},
 [1442]={1442,1,3,1414,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531},
 [1443]={1443,1,3,1414,-2545.8332519531,-262.5,452.08331298828,4233.3330078125},
 [1418]={1418,0,3,1415,-7547.9165039062,-4566.6665039062,-5889.5830078125,-2079.1665039062},
 [1432]={1432,0,3,1415,-6327.0830078125,-4752.0830078125,-4487.5,-1993.7498779297},
 [1437]={1437,0,3,1415,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828},
 [1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766},
 [1412]={1412.0,1.0,3.0,1414.0,-3835.416015625,-3675.0,266.666015625,2479.1669921875},
 [1413]={1413.0,1.0,3.0,1414.0,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},
 [1414]={1414.0,1.0,2.0,947.0,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1415]={1415.0,0.0,2.0,947.0,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1416]={1416.0,0.0,3.0,1415.0,-366.66665649414,-2016.6666259766,1500.0,783.33331298828},
 [1417]={1417.0,0.0,3.0,1415.0,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1420]={1420.0,0.0,3.0,1415.0,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},
 [1421]={1421.0,0.0,3.0,1415.0,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},
 [1425]={1425.0,0.0,3.0,1415.0,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1438]={1438.0,1.0,3.0,1414.0,8437.5,-1277.0832519531,11831.25,3814.5832519531},
 [1439]={1439.0,1.0,3.0,1414.0,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062},
 [1441]={1441.0,1.0,3.0,1414.0,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},
 [1444]={1444.0,1.0,3.0,1414.0,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},
 [1448]={1448.0,1.0,3.0,1414.0,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766},
 [1452]={1452.0,1.0,3.0,1414.0,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},
 [1456]={1456.0,1.0,3.0,1414.0,-1545.8332519531,-527.08331298828,-849.99993896484,516.66662597656},
 [1457]={1457.0,1.0,3.0,1414.0,9532.5869140625,1880.0295410156,10238.31640625,2938.3627929688},
 [2482]={2482.0,1.0,3.0,1414.0,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},
}
local hostMap=1414
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return hostMap end,GetCanvas=function()return worldCanvas end}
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
 HasUserWaypoint=function()return true end,
 GetUserWaypoint=function()return {uiMapID=tm,position=onMap(tm,tx,ty)}end,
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
function AT.GetQuestNavigationID()return 2605 end -- pin override must win
for _,f in ipairs({"Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end
local function run(r,flag,faction,project)
 N,m,x,y,z,tm,tx,ty=r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8]
 world=chart[m][2];hostMap=chart[m][4];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
 AT.CancelQuestWalking();t=t+40
 local nav,d=AT.GetWalkingNavigationID();assert(nav==-1 and d=="waypoint")
 local prev=called
 local n=update()
 local status,path=AT.worldStatus,AT.snapshot and AT.snapshot.path
 local miniLines,worldLines=0,0
 for _,a in ipairs(widgetList) do
  if a.isLine and a.shown and a.parent.shown then
   if a.parent.parent==worldCanvas then worldLines=worldLines+1 else miniLines=miniLines+1 end
  end
 end
 local cs={}
 if path then
  local goal=AT.snapshot.selected;assert(goal and goal.map==tm,"cross-zone selected pin replaced or lost")
  assert(path.cumulativeYards[#path.waypoints]==path.yards,"path and measured distance must agree")
  for i,p in ipairs(path.waypoints) do
   cs[p.map]=true
   if i>1 then
    assert(path.cumulativeYards[i]>path.cumulativeYards[i-1],"strict progress")
    assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],p),"verified path cannot cross blocked settlements")
   end
  end
 elseif indoors or instance then assert(called==prev and status=="interior","open dry or cave guard bypassed") end
 return status,path,miniLines,worldLines,n
end
AT.InitQuestRoute()

local cases={
 {"shelf14361-out",1425,-75.62189054726369,-4469.651741293533,141.43780517578125,1425,-19.900497512437813,-4461.691542288558},
 {"shelf14361-back",1425,-19.900497512437813,-4461.691542288558,153.71661376953125,1425,-75.62189054726369,-4469.651741293533},
 {"shelf14915-out",1425,338.30845771144277,-4581.094527363184,124.00057220458984,1425,250.7462686567164,-4589.054726368159},
 {"shelf14915-back",1425,250.7462686567164,-4589.054726368159,101.9023208618164,1425,338.30845771144277,-4581.094527363184},
}
local stage
for _,r in ipairs(AT.NQTDB.MapPinDryLinks[0].rows)do
 if r[9]=="exact-pair" and r[7][1]==14361 and r[7][2]==10661 then stage=true end
end
for _,r in ipairs(cases)do
 for _,faction in ipairs({"Alliance","Horde"})do
  local s,p,a,b=run(r,"outdoors",faction)
  print(r[1],faction,s,p and p.yards or "none",a,b)
  if stage then
   assert(s=="routed" and p and a>0 and b>0 and not p.nearbyApproach)
   local selected=AT.snapshot.selected
   local u,v=norm(1425,r[7],r[8])
   assert(selected and selected.x==u and selected.y==v)
  else assert(s=="unreachable" and not p and a==0 and b==0) end
 end
end
if stage then
 local r=cases[1]
 for _,q in ipairs(cases)do
  local shift={unpack(q)};shift[7]=shift[7]+8
  local st,path,a,b=run(shift,"outdoors","Alliance")
  assert(not path and a==0 and b==0,"unsigned off-witness cell leaked: "..q[1])
 end
 clientBuild="71037"
 local st,path,a,b=run(r,"outdoors","Alliance")
 assert(not path and a==0 and b==0,"other build got proof")
 clientBuild="71139"
 local wrongFloor={unpack(r)};wrongFloor[5]=wrongFloor[5]+13
 local st,path,a,b=run(wrongFloor,"outdoors","Alliance")
 assert(not path and a==0 and b==0,"other floor got proof")
 for _,flag in ipairs({"indoors","instance"})do
  local s,p,a,b=run(r,flag,"Horde")
  assert(s=="interior" and not p and a==0 and b==0)
 end
 local orig=AT.NQTDB.FactionSettlementHazards
 local factions,h={},{}
 for k,v in pairs(orig)do factions[k]=v end
 for i,v in ipairs(orig[0])do h[i]=v end
 h[#h+1]={2,-49,-4471,-46,-4467} -- intersects only the signed walking ridge
 factions[0]=h;AT.NQTDB.FactionSettlementHazards=factions
 local st,path,a,b=run(r,"outdoors","Alliance")
 assert(not path and a==0 and b==0,"hostile guarded link leaked")
 local st,path,a,b=run(r,"outdoors","Horde")
 assert(st=="routed" and path and a>0 and b>0,"friendly rider lost terrain proof")
 AT.NQTDB.FactionSettlementHazards=orig
end
print("PASS both actual map surfaces, strictly scoped separate Hinterlands shelf native pin proof "..(stage and "candidate" or "baseline"))
-- The archived Arathi origin and each Hinterlands goal are independently bound to actual outdoor area IDs.
local exactSeams={{{"arathi-hinterlands-14435-out",1425,-43.78109452736319,-2392.039800995025,153.59864807128906,1417,-943.6,-3112.8},{"arathi-hinterlands-14435-back",1417,-943.6,-3112.8,49.15826416015625,1425,-43.78109452736319,-2392.039800995025},{-38.54166666666788,-2409.375},3043.4911854614},{{"arathi-hinterlands-14630-out",1425,99.50248756218906,-1882.587064676617,190.69046020507812,1417,-943.6,-3112.8},{"arathi-hinterlands-14630-back",1417,-943.6,-3112.8,49.15826416015625,1425,99.50248756218906,-1882.587064676617},{136.45833333333212,-1901.0416666666679},2606.4823007893},{{"arathi-hinterlands-14838-out",1425,258.70646766169153,-2471.6417910447763,171.720703125,1417,-943.6,-3112.8},{"arathi-hinterlands-14838-back",1417,-943.6,-3112.8,49.15826416015625,1425,258.70646766169153,-2471.6417910447763},{255.20833333333212,-2488.541666666668},3116.5488935224},{{"arathi-pocket-13135-out",1417,-1126.3681592039802,-3888.5572139303486,225.6597442626953,1417,-1150.2487562189056,-3848.756218905473},{"arathi-pocket-13135-back",1417,-1150.2487562189056,-3848.756218905473,191.08982849121094,1417,-1126.3681592039802,-3888.5572139303486},{-1132.2916666666679,-3861.458333333332},65.728460596164}}
exactSeams[#exactSeams+1]={{"south-arathi-13351-out",1417,-855.7213930348258,-3793.0348258706467,172.4636688232422,1417,-839.8009950248756,-3769.1542288557216},{"south-arathi-13351-back",1417,-839.8009950248756,-3769.1542288557216,189.60462951660156,1417,-855.7213930348258,-3793.0348258706467},{-848.9583333333321,-3780.208333333332},39.149917236949}
exactSeams[#exactSeams+1]={{"arathi-foothills-13374-out",1417,-823.8805970149253,-2495.5223880597014,111.56338500976562,1417,-823.8805970149253,-2511.442786069652},{"arathi-foothills-13374-back",1417,-823.8805970149253,-2511.442786069652,120.3409194946289,1417,-823.8805970149253,-2495.5223880597014},{-832.2916666666679,-2503.125},34.147453804416}
local localStock=os.getenv("NQT_608_ARATHI_LOCAL_BEFORE")=="1"
local stock=os.getenv("NQT_606_ARATHI_HINTERLANDS_BEFORE")=="1"
local restored=0
for i,pair in ipairs(exactSeams)do
 for _,r in ipairs({pair[1],pair[2]})do
  for _,f in ipairs({"Alliance","Horde"})do
   local s,p,mini,canvas,n=run(r,"outdoors",f)
   print(("seam %s %s %s %.9f %d %d %d"):format(r[1],f,tostring(s),p and p.yards or -1,mini,canvas,n))
   if stock or localStock and i>4 then assert(s=="unreachable" and not p and mini==0 and canvas==0,r[1].." unpatched result changed")
   else
    assert(s=="routed" and p and not p.nearbyApproach and mini>0 and canvas>0 and n<=112,r[1])
    assert(math.abs(p.yards-pair[4])<.001,r[1].." did not follow the measured path")
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==u and selected.y==v,"the selected pin moved")
    local host=WorldMapFrame.GetMapID
    WorldMapFrame.GetMapID=function()return r[2] end
    local active,localPath,localMini,zone=run(r,"outdoors",f)
    assert(active=="routed" and localPath and localMini>0 and zone>0,r[1].." must draw on the player zone")
    WorldMapFrame.GetMapID=host
    local function blank(x,where)
     local _,p,m,w=run(x,where or "outdoors",f)
     assert(not p and m==0 and w==0,x[1].." unverified route rendered")
    end
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    if r[2]==1425 and r[6]==1417 then
     local wrongMap={unpack(r)};wrongMap[6]=1425;blank(wrongMap)
    end
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[0] or {})do rows[k]=v end
    local bx,by=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,bx-.2,by-.2,bx+.2,by+.2}
    guards[0]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    restored=restored+1
   end
  end
 end
end
assert(restored==(stock and 0 or localStock and 16 or 24))
print("PASS exact Arathi and Hinterlands two-chart/nearby dry pin recoveries="..restored)

local northernDryCases={
 {{"hinterlands-13830-13839-out",1425,-465.6716417910448,-3164.179104477612,343.436767578125,1425,-457.71144278606965,-3211.9402985074626},{"hinterlands-13830-13839-back",1425,-457.71144278606965,-3211.9402985074626,317.0924987792969,1425,-465.6716417910448,-3164.179104477612},{-471.875,-3192.708333333332},70.028283879},
 {{"hinterlands-14014-13986-out",1425,-338.30845771144277,-3713.4328358208954,315.25433349609375,1425,-346.2686567164179,-3697.5124378109454},{"hinterlands-14014-13986-back",1425,-346.2686567164179,-3697.5124378109454,328.5343322753906,1425,-338.30845771144277,-3713.4328358208954},{-346.875,-3709.375},26.137113849},
 {{"hinterlands-14192-14226-out",1424,-210.9452736318408,-1930.3482587064677,275.7259521484375,1425,-195.02487562189054,-1914.4278606965174},{"hinterlands-14192-14226-back",1425,-195.02487562189054,-1914.4278606965174,262.53839111328125,1424,-210.9452736318408,-1930.3482587064677},{-203.125,-1921.875},34.781497368},
 {{"hinterlands-14293-14380-out",1425,-123.38308457711443,-1946.268656716418,306.67608642578125,1425,-83.58208955223881,-1970.1492537313434},{"hinterlands-14293-14380-back",1425,-83.58208955223881,-1970.1492537313434,298.8633117675781,1425,-123.38308457711443,-1946.268656716418},{-98.95833333333212,-1953.125},64.205614476},
 {{"hinterlands-14486-14462-out",1425,3.9800995024875623,-2216.9154228855723,140.00372314453125,1425,-19.900497512437813,-2240.7960199004974},{"hinterlands-14486-14462-back",1425,-19.900497512437813,-2240.7960199004974,160.82383728027344,1425,3.9800995024875623,-2216.9154228855723},{-9.375,-2228.125},47.202193271},
 {{"hinterlands-15066-15153-out",1425,401.9900497512438,-2694.5273631840796,162.97303771972656,1425,441.7910447761194,-2702.4875621890546},{"hinterlands-15066-15153-back",1425,441.7910447761194,-2702.4875621890546,185.24794006347656,1425,401.9900497512438,-2694.5273631840796},{423.9583333333321,-2701.041666666668},60.43488216},
 {{"hinterlands-15230-15185-out",1425,473.6318407960199,-2216.9154228855723,288.7881164550781,1425,465.6716417910448,-2248.756218905473},{"hinterlands-15230-15185-back",1425,465.6716417910448,-2248.756218905473,277.4943542480469,1425,473.6318407960199,-2216.9154228855723},{473.9583333333321,-2238.541666666668},40.648258596},
 {{"hinterlands-15230-15155-out",1425,473.6318407960199,-2208.9552238805973,284.2975158691406,1425,457.71144278606965,-2161.194029850746},{"hinterlands-15230-15155-back",1425,457.71144278606965,-2161.194029850746,268.53643798828125,1425,473.6318407960199,-2208.9552238805973},{465.625,-2184.375},65.611184312},
 {{"hinterlands-15302-15196-out",1425,537.3134328358209,-3092.537313432836,207.79046630859375,1425,521.3930348258707,-3116.417910447761},{"hinterlands-15302-15196-back",1425,521.3930348258707,-3116.417910447761,199.8079071044922,1425,537.3134328358209,-3092.537313432836},{530.2083333333321,-3105.208333333332},39.29993327},
 {{"hinterlands-15563-15476-out",1425,640.7960199004975,-4421.890547263682,289.674560546875,1425,656.7164179104478,-4445.771144278607},{"hinterlands-15563-15476-back",1425,656.7164179104478,-4445.771144278607,310.7164001464844,1425,640.7960199004975,-4421.890547263682},{648.9583333333321,-4434.375},40.890966711},
 {{"hinterlands-15802-15751-out",1425,768.1592039800995,-3339.3034825870645,258.8028869628906,1425,792.0398009950248,-3283.582089552239},{"hinterlands-15802-15751-back",1425,792.0398009950248,-3283.582089552239,280.598388671875,1425,768.1592039800995,-3339.3034825870645},{776.0416666666661,-3307.291666666668},81.089037371},
}

local north611Before=os.getenv("NQT_611_NORTH_HINTERLANDS_BEFORE")=="1"
local north611Restored=0
for _,pair in ipairs(northernDryCases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,f in ipairs({"Alliance","Horde"}) do
   local function blank(case,where)
    local why,path,mini,canvas=run(case,where or "outdoors",f)
    assert(not path and mini==0 and canvas==0,case[1].." unverified route rendered")
    return why
   end
   if north611Before then assert(blank(r)=="unreachable",r[1].." unpatched result changed")
   else
    local why,path,mini,canvas,work=run(r,"outdoors",f)
    assert(why=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0 and work<=3,r[1])
    assert(math.abs(path.yards-pair[4])<.001,r[1].." did not follow measured path")
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==u and selected.y==v,"selected pin moved")
    local host=WorldMapFrame.GetMapID;WorldMapFrame.GetMapID=function()return r[2] end
    local status,localPath,localMini,zone=run(r,"outdoors",f)
    assert(status=="routed" and localPath and localMini>0 and zone>0,"must draw on active zone")
    WorldMapFrame.GetMapID=host
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    if r[2]~=r[6] then
     local alias={unpack(r)};alias[6]=r[2];blank(alias)
    end
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[0] or {})do rows[k]=v end
    local x,y=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    guards[0]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    north611Restored=north611Restored+1
   end
  end
 end
end
assert(north611Restored==(north611Before and 0 or 44))
print("PASS Hillsbrad-Hinterlands seam and Hinterlands pockets="..north611Restored)

local easternDryCases={
 {{"eastern-10497-10360-out",1437,-4517.412935323383,-3108.457711442786,313.2316589355469,1437,-4549.253731343284,-3116.417910447761},{"eastern-10497-10360-back",1437,-4549.253731343284,-3116.417910447761,323.8637390136719,1437,-4517.412935323383,-3108.457711442786},{-4530.208333333332,-3115.625},39.309827863},
 {{"eastern-11117-11091-out",1437,-4087.5621890547263,-4358.20895522388,373.33966064453125,1437,-4079.6019900497513,-4374.129353233831},{"eastern-11117-11091-back",1437,-4079.6019900497513,-4374.129353233831,389.0389709472656,1437,-4087.5621890547263,-4358.20895522388},{-4084.375,-4365.625},26.971936904},
 {{"eastern-11117-9047-out",1437,-4087.5621890547263,-4350.248756218905,368.37335205078125,1437,-4063.681592039801,-4326.36815920398},{"eastern-11117-9047-back",1437,-4063.681592039801,-4326.36815920398,336.11639404296875,1437,-4087.5621890547263,-4350.248756218905},{-4073.958333333332,-4340.625},51.615405097},
 {{"eastern-11345-9047-out",1437,-3824.8756218905473,-4334.328358208955,261.6304626464844,1437,-3848.756218905473,-4334.328358208955},{"eastern-11345-9047-back",1437,-3848.756218905473,-4334.328358208955,282.6692810058594,1437,-3824.8756218905473,-4334.328358208955},{-3836.458333333332,-4334.375},26.125899969},
 {{"eastern-11478-11411-out",1437,-3578.1094527363184,-4350.248756218905,130.9945068359375,1437,-3633.830845771144,-4350.248756218905},{"eastern-11478-11411-back",1437,-3633.830845771144,-4350.248756218905,171.68331909179688,1437,-3578.1094527363184,-4350.248756218905},{-3607.291666666668,-4348.958333333332},62.171400365},
 {{"eastern-7675-23-out",1418,-6618.905472636816,-3498.507462686567,287.34051513671875,1418,-6634.825870646766,-3474.626865671642},{"eastern-7675-23-back",1418,-6634.825870646766,-3474.626865671642,271.8175964355469,1418,-6618.905472636816,-3498.507462686567},{-6630.208333333332,-3488.541666666668},41.383991258},
 {{"eastern-7737-7803-out",1418,-6579.104477611941,-2654.726368159204,306.2080993652344,1418,-6555.2238805970155,-2686.5671641791046},{"eastern-7737-7803-back",1418,-6555.2238805970155,-2686.5671641791046,342.3233947753906,1418,-6579.104477611941,-2654.726368159204},{-6553.125,-2655.208333333332},67.868237351},
 {{"eastern-8610-8368-out",1432,-5942.28855721393,-3482.587064676617,351.66802978515625,1432,-5950.248756218905,-3458.7064676616915},{"eastern-8610-8368-back",1432,-5950.248756218905,-3458.7064676616915,363.73236083984375,1432,-5942.28855721393,-3482.587064676617},{-5953.125,-3473.958333333332},36.967093725},
 {{"eastern-8111-8096-out",1418,-6268.6567164179105,-3275.621890547264,344.7599182128906,1418,-6220.89552238806,-3283.582089552239},{"eastern-8111-8096-back",1418,-6220.89552238806,-3283.582089552239,343.2222595214844,1418,-6268.6567164179105,-3275.621890547264},{-6248.958333333332,-3280.208333333332},64.797323645},
 {{"eastern-8162-7773-out",1432,-6228.855721393035,-2376.119402985075,453.41583251953125,1418,-6244.776119402985,-2392.039800995025},{"eastern-8162-7773-back",1418,-6244.776119402985,-2392.039800995025,434.0725402832031,1432,-6228.855721393035,-2376.119402985075},{-6236.458333333332,-2384.375},34.736891099},
 {{"eastern-7676-23-out",1418,-6626.865671641791,-2821.8905472636816,253.7222900390625,1418,-6642.786069651742,-2821.8905472636816},{"eastern-7676-23-back",1418,-6642.786069651742,-2821.8905472636816,245.1530303955078,1418,-6626.865671641791,-2821.8905472636816},{-6634.375,-2821.875},17.570094101},
 {{"eastern-8419-8463-out",1432,-6053.731343283583,-3601.990049751244,399.95880126953125,1432,-6037.810945273632,-3617.910447761194},{"eastern-8419-8463-back",1432,-6037.810945273632,-3617.910447761194,410.2660827636719,1432,-6053.731343283583,-3601.990049751244},{-6040.625,-3605.208333333332},33.133805951},
 {{"eastern-8558-8474-out",1432,-5950.248756218905,-3936.3184079601992,384.4374694824219,1432,-5958.20895522388,-3920.3980099502487},{"eastern-8558-8474-back",1432,-5958.20895522388,-3920.3980099502487,397.3174133300781,1432,-5950.248756218905,-3936.3184079601992},{-5953.125,-3926.041666666668},24.821406223},
}

assert(not AT.NQTDB.MapPinDryLinks[0].charts[1418],"an exact Badlands witness must not enable the entire chart")

local east612Before=os.getenv("NQT_612_EASTERN_BORDER_BEFORE")=="1"
local east612Restored=0
for _,pair in ipairs(easternDryCases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,f in ipairs({"Alliance","Horde"}) do
   local function blank(case,where)
    local why,path,mini,canvas=run(case,where or "outdoors",f)
    assert(not path and mini==0 and canvas==0,case[1].." unverified route rendered")
    return why
   end
   if east612Before then assert(blank(r)=="unreachable",r[1].." unpatched result changed")
   else
    local why,path,mini,canvas,work=run(r,"outdoors",f)
    assert(why=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0 and work<=3,r[1])
    assert(math.abs(path.yards-pair[4])<.001,r[1].." did not follow measured path")
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==u and selected.y==v,"selected pin moved")
    local host=WorldMapFrame.GetMapID;WorldMapFrame.GetMapID=function()return r[2] end
    local status,localPath,localMini,zone=run(r,"outdoors",f)
    assert(status=="routed" and localPath and localMini>0 and zone>0,"must draw on active zone")
    WorldMapFrame.GetMapID=host
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    if r[2]~=r[6] then
     local alias={unpack(r)};alias[6]=r[2];blank(alias)
    end
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[0] or {})do rows[k]=v end
    local x,y=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    guards[0]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    east612Restored=east612Restored+1
   end
  end
 end
end
assert(east612Restored==(east612Before and 0 or 52))
print("PASS Loch Modan-Badlands seam and outdoor Eastern Kingdoms pin recoveries="..east612Restored)

local inlandDryCases={
 {{"inland-10424-5422-out",1443,-2216.9154228855723,2535.323383084577,40.605621337890625,1443,-2224.8756218905473,2559.2039800995026},{"inland-10424-5422-back",1443,-2224.8756218905473,2559.2039800995026,20.564693450927734,1443,-2216.9154228855723,2535.323383084577},{-2215.625,2551.041666666666},37.585940141},
 {{"inland-9124-8946-out",1444,-3275.621890547264,1516.4179104477612,241.21514892578125,1444,-3299.5024875621893,1516.4179104477612},{"inland-9124-8946-back",1444,-3299.5024875621893,1516.4179104477612,257.0794982910156,1444,-3275.621890547264,1516.4179104477612},{-3288.541666666668,1515.625},24.77551027},
 {{"inland-9972-9986-out",2652,-2551.2437810945275,744.2786069651742,125.6608657836914,2652,-2551.2437810945275,720.3980099502488},{"inland-9972-9986-back",2652,-2551.2437810945275,720.3980099502488,134.4403076171875,2652,-2551.2437810945275,744.2786069651742},{-2548.958333333332,732.2916666666661},30.357243553},
 {{"inland-10480-9817-out",1443,-2169.1542288557216,2941.2935323383085,206.42764282226562,1443,-2193.0348258706467,2933.3333333333335},{"inland-10480-9817-back",1443,-2193.0348258706467,2933.3333333333335,215.3477783203125,1443,-2169.1542288557216,2941.2935323383085},{-2178.125,2932.291666666666},33.265356993},
 {{"inland-10516-10418-out",1443,-2121.3930348258705,1229.8507462686568,141.8443145751953,2652,-2137.313432835821,1198.0099502487562},{"inland-10516-10418-back",2652,-2137.313432835821,1198.0099502487562,159.4858856201172,1443,-2121.3930348258705,1229.8507462686568},{-2128.125,1213.541666666666},47.710425294},
 {{"inland-10516-10437-out",1443,-2121.3930348258705,1229.8507462686568,141.8443145751953,2652,-2185.0746268656717,1150.2487562189056},{"inland-10516-10437-back",2652,-2185.0746268656717,1150.2487562189056,163.25369262695312,1443,-2121.3930348258705,1229.8507462686568},{-2148.958333333332,1186.458333333334},143.324241642},
 {{"inland-10564-10577-out",1443,-2073.63184079602,2240.7960199004974,100.281005859375,1443,-2073.63184079602,2216.9154228855723},{"inland-10564-10577-back",1443,-2073.63184079602,2216.9154228855723,118.43446350097656,1443,-2073.63184079602,2240.7960199004974},{-2073.958333333332,2228.125},24.142737377},
 {{"inland-10763-5422-out",1443,-1763.18407960199,2017.910447761194,76.8458251953125,1443,-1771.1442786069651,2009.950248756219},{"inland-10763-5422-back",1443,-1771.1442786069651,2009.950248756219,70.57210540771484,1443,-1763.18407960199,2017.910447761194},{-1765.625,2011.458333333334},18.007401669},
 {{"inland-10794-5422-out",1443,-1707.4626865671642,2702.4875621890546,129.3015594482422,1443,-1723.3830845771145,2654.726368159204},{"inland-10794-5422-back",1443,-1723.3830845771145,2654.726368159204,114.818359375,1443,-1707.4626865671642,2702.4875621890546},{-1717.7083333333321,2678.125},70.160448447},
 {{"inland-9868-5422-out",2652,-2606.9651741293533,664.6766169154229,127.96873474121094,2652,-2630.845771144279,672.636815920398},{"inland-9868-5422-back",2652,-2630.845771144279,672.636815920398,113.54695892333984,2652,-2606.9651741293533,664.6766169154229},{-2619.791666666668,667.7083333333321},31.162999002},
 {{"inland-10409-9817-out",1443,-2208.9552238805973,2790.049751243781,161.73635864257812,1443,-2137.313432835821,2798.0099502487565},{"inland-10409-9817-back",1443,-2137.313432835821,2798.0099502487565,158.94235229492188,1443,-2208.9552238805973,2790.049751243781},{-2171.875,2786.458333333334},99.905751972},
 {{"inland-10553-10565-out",1443,-2065.6716417910447,2734.3283582089553,107.08091735839844,1443,-2073.63184079602,2758.208955223881},{"inland-10553-10565-back",1443,-2073.63184079602,2758.208955223881,114.40512084960938,1443,-2065.6716417910447,2734.3283582089553},{-2073.958333333332,2742.708333333334},32.289622418},
 {{"inland-10553-5422-out",1443,-2065.6716417910447,2734.3283582089553,107.08091735839844,1443,-2105.4726368159204,2694.5273631840796},{"inland-10553-5422-back",1443,-2105.4726368159204,2694.5273631840796,62.293338775634766,1443,-2065.6716417910447,2734.3283582089553},{-2084.375,2713.541666666666},79.60640969},
 {{"inland-10654-5422-out",1443,-1938.3084577114428,2137.313432835821,102.26782989501953,1443,-1922.3880597014927,2169.1542288557216},{"inland-10654-5422-back",1443,-1922.3880597014927,2169.1542288557216,71.3141098022461,1443,-1938.3084577114428,2137.313432835821},{-1934.375,2157.291666666666},51.704595162},
 {{"inland-10196-9817-out",1443,-2400,2750.2487562189053,168.97207641601562,1443,-2320.3980099502487,2821.8905472636816},{"inland-10196-9817-back",1443,-2320.3980099502487,2821.8905472636816,144.33070373535156,1443,-2400,2750.2487562189053},{-2361.458333333332,2788.541666666666},153.998988746},
 {{"inland-10367-10368-out",2652,-2248.756218905473,1158.2089552238806,139.40406799316406,2652,-2248.756218905473,1174.129353233831},{"inland-10367-10368-back",2652,-2248.756218905473,1174.129353233831,151.33201599121094,2652,-2248.756218905473,1158.2089552238806},{-2248.958333333332,1165.625},17.870718535},
 {{"inland-13411-13471-out",1442,680.5970149253732,696.5174129353234,208.34474182128906,1442,744.2786069651742,720.3980099502488},{"inland-13411-13471-back",1442,744.2786069651742,720.3980099502488,195.93333435058594,1442,680.5970149253732,696.5174129353234},{703.125,717.7083333333339},88.822430576},
 {{"inland-14187-14206-out",1442,1365.1741293532339,1237.810945273632,327.6719055175781,1442,1373.134328358209,1213.9303482587065},{"inland-14187-14206-back",1442,1373.134328358209,1213.9303482587065,317.17266845703125,1442,1365.1741293532339,1237.810945273632},{1367.708333333334,1223.958333333334},35.103033992},
 {{"inland-14272-14202-out",1440,1404.9751243781095,-1516.4179104477612,292.97491455078125,1440,1428.8557213930349,-1516.4179104477612},{"inland-14272-14202-back",1440,1428.8557213930349,-1516.4179104477612,310.96185302734375,1440,1404.9751243781095,-1516.4179104477612},{1417.708333333334,-1515.625},24.821428778},
 {{"inland-14408-14277-out",1442,1476.6169154228855,1651.7412935323384,246.9217071533203,1442,1476.6169154228855,1627.8606965174129},{"inland-14408-14277-back",1442,1476.6169154228855,1627.8606965174129,262.0201416015625,1442,1476.6169154228855,1651.7412935323384},{1476.041666666666,1638.541666666666},24.455481853},
 {{"inland-15363-14628-out",1442,1922.3880597014927,1436.81592039801,166.14480590820312,1442,1906.4676616915424,1452.7363184079602},{"inland-15363-14628-back",1442,1906.4676616915424,1452.7363184079602,148.28134155273438,1442,1922.3880597014927,1436.81592039801},{1917.708333333334,1448.958333333334},32.786453856},
 {{"inland-16863-16833-out",1440,2606.9651741293533,-776.1194029850747,156.97955322265625,1440,2591.044776119403,-736.318407960199},{"inland-16863-16833-back",1440,2591.044776119403,-736.318407960199,168.7004852294922,1440,2606.9651741293533,-776.1194029850747},{2590.625,-763.5416666666679},57.028102179},
 {{"inland-16863-16942-out",1440,2606.9651741293533,-776.1194029850747,156.97955322265625,1440,2630.845771144279,-760.1990049751244},{"inland-16863-16942-back",1440,2630.845771144279,-760.1990049751244,157.90744018554688,1440,2606.9651741293533,-776.1194029850747},{2596.875,-744.7916666666679},99.294068648},
 {{"inland-16942-16833-out",1440,2630.845771144279,-760.1990049751244,157.90744018554688,1440,2622.8855721393033,-752.2388059701493},{"inland-16942-16833-back",1440,2622.8855721393033,-752.2388059701493,166.32711791992188,1440,2630.845771144279,-760.1990049751244},{2626.041666666666,-755.2083333333321},16.969212706},
 {{"inland-8329-8339-out",1444,-3864.676616915423,-51.74129353233831,213.0225372314453,1444,-3840.7960199004974,-91.54228855721394},{"inland-8329-8339-back",1444,-3840.7960199004974,-91.54228855721394,195.33364868164062,1444,-3864.676616915423,-51.74129353233831},{-3844.791666666668,-63.54166666666788},75.028281079},
 {{"inland-7935-7616-out",1441,-4167.164179104478,-1086.5671641791046,117.61519622802734,1441,-4230.845771144279,-1078.6069651741293},{"inland-7935-7616-back",1441,-4230.845771144279,-1078.6069651741293,88.81538391113281,1441,-4167.164179104478,-1086.5671641791046},{-4196.875,-1080.2083333333321},72.187399342},
 {{"inland-7318-979-out",1444,-4581.094527363184,-107.46268656716418,121.14103698730469,1444,-4565.174129353234,-115.42288557213931},{"inland-7318-979-back",1444,-4565.174129353234,-115.42288557213931,110.56813049316406,1444,-4581.094527363184,-107.46268656716418},{-4573.958333333332,-113.54166666666788},24.31331154},
 {{"inland-6941-6332-out",1444,-4811.940298507463,-35.820895522388064,193.131591796875,1444,-4851.741293532338,-51.74129353233831},{"inland-6941-6332-back",1444,-4851.741293532338,-51.74129353233831,177.34967041015625,1444,-4811.940298507463,-35.820895522388064},{-4834.375,-40.625},55.955223872},
}

assert(not AT.NQTDB.MapPinDryLinks[1].charts[1440] and not AT.NQTDB.MapPinDryLinks[1].charts[2652],"a scoped native witness must not enroll a whole chart")
local inland613Before=os.getenv("NQT_613_INLAND_KALIMDOR_BEFORE")=="1"
local inland613Restored=0
for _,pair in ipairs(inlandDryCases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,f in ipairs({"Alliance","Horde"}) do
   local function blank(case,where)
    local why,path,mini,canvas=run(case,where or "outdoors",f)
    assert(not path and mini==0 and canvas==0,case[1].." unverified route rendered")
    return why
   end
   if inland613Before then assert(blank(r)=="unreachable",r[1].." unpatched result changed")
   else
    local why,path,mini,canvas,work=run(r,"outdoors",f)
    assert(why=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0 and work<=3,r[1])
    assert(math.abs(path.yards-pair[4])<.001,r[1].." did not follow measured path")
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==u and selected.y==v,"selected pin moved")
    local host=WorldMapFrame.GetMapID;WorldMapFrame.GetMapID=function()return r[2] end
    local status,localPath,localMini,zone=run(r,"outdoors",f)
    assert(status=="routed" and localPath and localMini>0 and zone>0,"must draw on active zone")
    WorldMapFrame.GetMapID=host
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    if r[2]~=r[6] then
     local alias={unpack(r)};alias[6]=r[2];blank(alias)
    end
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[1] or {})do rows[k]=v end
    local x,y=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    guards[1]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    inland613Restored=inland613Restored+1
   end
  end
 end
end
assert(inland613Restored==(inland613Before and 0 or 112))
print("PASS inland Kalimdor signed dry pin recoveries="..inland613Restored)

local southDryCases={
 {{"south-1412-964-out",1434,-11769.154228855721,-210.9452736318408,31.682777404785156,1434,-11793.034825870647,-210.9452736318408},{"south-1412-964-back",1434,-11793.034825870647,-210.9452736318408,17.552175521850586,1434,-11769.154228855721,-210.9452736318408},{-11782.291666666668,-213.54166666666788},28.509732648},
 {{"south-1905-1893-out",1434,-11347.26368159204,-792.0398009950248,154.42935180664062,1434,-11347.26368159204,-823.8805970149253},{"south-1905-1893-back",1434,-11347.26368159204,-823.8805970149253,158.7688751220703,1434,-11347.26368159204,-792.0398009950248},{-11351.041666666668,-809.375},40.753022669},
 {{"south-1905-1628-out",1434,-11347.26368159204,-792.0398009950248,154.42935180664062,1431,-11323.383084577115,-823.8805970149253},{"south-1905-1628-back",1431,-11323.383084577115,-823.8805970149253,139.66490173339844,1434,-11347.26368159204,-792.0398009950248},{-11351.041666666668,-823.9583333333321},72.187121112},
 {{"south-2653-1968-out",1431,-10718.407960199005,-1572.1393034825871,157.7298126220703,1431,-10758.208955223881,-1572.1393034825871},{"south-2653-1968-back",1431,-10758.208955223881,-1572.1393034825871,177.68600463867188,1431,-10718.407960199005,-1572.1393034825871},{-10732.291666666668,-1563.5416666666679},70.452493464},
 {{"south-1705-1767-out",1434,-11450.746268656716,-171.14427860696517,85.26901245117188,1434,-11410.945273631842,-139.30348258706468},{"south-1705-1767-back",1434,-11410.945273631842,-139.30348258706468,92.91014099121094,1434,-11450.746268656716,-171.14427860696517},{-11430.208333333336,-155.20833333333212},74.623311402},
 {{"south-1791-1640-out",1436,-11418.905472636816,999.0049751243781,133.755859375,1434,-11450.746268656716,991.044776119403},{"south-1791-1640-back",1434,-11450.746268656716,991.044776119403,106.08409118652344,1436,-11418.905472636816,999.0049751243781},{-11436.458333333336,994.7916666666661},40.984049142},
 {{"south-1791-1789-out",1436,-11410.945273631842,999.0049751243781,139.80819702148438,1436,-11347.26368159204,983.0845771144279},{"south-1791-1789-back",1436,-11347.26368159204,983.0845771144279,161.7780303955078,1436,-11410.945273631842,999.0049751243781},{-11373.958333333336,994.7916666666661},82.648227149},
 {{"south-1893-1628-out",1434,-11347.26368159204,-823.8805970149253,158.7688751220703,1431,-11323.383084577115,-823.8805970149253},{"south-1893-1628-back",1431,-11323.383084577115,-823.8805970149253,139.66490173339844,1434,-11347.26368159204,-823.8805970149253},{-11336.458333333336,-826.0416666666679},32.226856452},
 {{"south-1551-1557-out",1434,-11578.109452736318,895.5223880597015,39.726806640625,1434,-11570.149253731344,911.4427860696518},{"south-1551-1557-back",1434,-11570.149253731344,911.4427860696518,50.03105545043945,1434,-11578.109452736318,895.5223880597015},{-11573.958333333336,903.125},26.088811658},
 {{"south-1551-964-out",1434,-11586.069651741294,895.5223880597015,41.24428939819336,1434,-11625.870646766169,919.4029850746269},{"south-1551-964-back",1434,-11625.870646766169,919.4029850746269,7.911650657653809,1434,-11586.069651741294,895.5223880597015},{-11601.041666666668,913.5416666666661},74.168972748},
 {{"south-2382-2442-out",1431,-11028.855721393034,-1444.7761194029852,117.38236999511719,1431,-11004.97512437811,-1444.7761194029852},{"south-2382-2442-back",1431,-11004.97512437811,-1444.7761194029852,120.22773742675781,1431,-11028.855721393034,-1444.7761194029852},{-11015.625,-1448.9583333333321},32.214613392},
 {{"south-1698-1708-out",1434,-11466.666666666666,417.91044776119406,103.0991439819336,1434,-11466.666666666666,449.75124378109456},{"south-1698-1708-back",1434,-11466.666666666666,449.75124378109456,113.49791717529297,1434,-11466.666666666666,417.91044776119406},{-11469.791666666668,434.375},37.786873133},
 {{"south-2442-1968-out",1431,-10989.05472636816,-1452.7363184079602,128.10580444335938,1431,-10989.05472636816,-1484.5771144278608},{"south-2442-1968-back",1431,-10989.05472636816,-1484.5771144278608,148.84400939941406,1431,-10989.05472636816,-1452.7363184079602},{-10992.708333333336,-1469.7916666666679},40.778432504},
 {{"south-1982-23-out",1434,-11275.621890547263,386.06965174129357,87.04370880126953,1436,-11259.701492537313,378.1094527363184},{"south-1982-23-back",1436,-11259.701492537313,378.1094527363184,72.59326171875,1434,-11275.621890547263,386.06965174129357},{-11267.708333333336,380.2083333333321},30.06561777},
 {{"south-1557-964-out",1434,-11570.149253731344,919.4029850746269,48.10377883911133,1434,-11625.870646766169,919.4029850746269},{"south-1557-964-back",1434,-11625.870646766169,919.4029850746269,7.911650657653809,1434,-11570.149253731344,919.4029850746269},{-11598.958333333336,913.5416666666661},78.036125249},
 {{"south-3204-23-out",1431,-10169.154228855721,-656.7164179104478,63.093223571777344,1431,-10121.393034825871,-656.7164179104478},{"south-3204-23-back",1431,-10121.393034825871,-656.7164179104478,49.645076751708984,1431,-10169.154228855721,-656.7164179104478},{-10144.791666666668,-653.125},57.859093264},
 {{"south-2845-23-out",1431,-10551.243781094528,-131.34328358208955,63.1906623840332,1431,-10519.402985074626,-131.34328358208955},{"south-2845-23-back",1431,-10519.402985074626,-131.34328358208955,64.18517303466797,1431,-10551.243781094528,-131.34328358208955},{-10534.375,-134.375},37.411288299},
 {{"south-2626-2702-out",1431,-10726.368159203981,-338.30845771144277,124.27824401855469,1431,-10686.567164179105,-338.30845771144277},{"south-2626-2702-back",1431,-10686.567164179105,-338.30845771144277,152.8419952392578,1431,-10726.368159203981,-338.30845771144277},{-10709.375,-340.625},52.741914198},
 {{"south-3376-3431-out",1435,-9970.149253731344,-3363.18407960199,101.67437744140625,1433,-9898.507462686568,-3363.18407960199},{"south-3376-3431-back",1433,-9898.507462686568,-3363.18407960199,160.49668884277344,1435,-9970.149253731344,-3363.18407960199},{-9936.458333333336,-3363.541666666668},76.081163295},
 {{"south-3376-3441-out",1435,-9970.149253731344,-3363.18407960199,101.67437744140625,1433,-9874.626865671642,-3379.10447761194},{"south-3376-3441-back",1433,-9874.626865671642,-3379.10447761194,186.84048461914062,1435,-9970.149253731344,-3363.18407960199},{-9923.958333333336,-3371.875},116.274918025},
 {{"south-3376-3433-out",1435,-9970.149253731344,-3363.18407960199,101.67437744140625,1433,-9874.626865671642,-3315.4228855721394},{"south-3376-3433-back",1433,-9874.626865671642,-3315.4228855721394,197.05091857910156,1435,-9970.149253731344,-3363.18407960199},{-9905.208333333336,-3357.291666666668},149.120787733},
 {{"south-3431-3399-out",1433,-9898.507462686568,-3371.144278606965,163.2950439453125,1435,-9922.388059701492,-3371.144278606965},{"south-3431-3399-back",1435,-9922.388059701492,-3371.144278606965,143.68995666503906,1433,-9898.507462686568,-3371.144278606965},{-9911.458333333336,-3371.875},24.668143986},
 {{"south-3431-3441-out",1433,-9898.507462686568,-3371.144278606965,163.2950439453125,1433,-9874.626865671642,-3379.10447761194},{"south-3431-3441-back",1433,-9874.626865671642,-3379.10447761194,186.84048461914062,1433,-9898.507462686568,-3371.144278606965},{-9886.458333333336,-3376.041666666668},33.294505914},
 {{"south-3431-3433-out",1433,-9898.507462686568,-3363.18407960199,160.49668884277344,1433,-9874.626865671642,-3315.4228855721394},{"south-3431-3433-back",1433,-9874.626865671642,-3315.4228855721394,197.05091857910156,1433,-9898.507462686568,-3363.18407960199},{-9882.291666666668,-3342.708333333332},74.190542071},
 {{"south-3432-3441-out",1435,-9906.467661691542,-3371.144278606965,156.03024291992188,1433,-9874.626865671642,-3379.10447761194},{"south-3432-3441-back",1433,-9874.626865671642,-3379.10447761194,186.84048461914062,1435,-9906.467661691542,-3371.144278606965},{-9890.625,-3376.041666666668},41.870548171},
 {{"south-3432-3433-out",1435,-9906.467661691542,-3371.144278606965,156.03024291992188,1433,-9874.626865671642,-3315.4228855721394},{"south-3432-3433-back",1433,-9874.626865671642,-3315.4228855721394,197.05091857910156,1435,-9906.467661691542,-3371.144278606965},{-9886.458333333336,-3346.875},91.383084545},
 {{"south-3628-3647-out",1433,-9580.099502487563,-3681.5920398009953,236.35081481933594,1433,-9540.298507462687,-3689.5522388059703},{"south-3628-3647-back",1433,-9540.298507462687,-3689.5522388059703,226.56661987304688,1433,-9580.099502487563,-3681.5920398009953},{-9557.291666666668,-3673.958333333332},64.27004533},
 {{"south-3905-23-out",1433,-9293.532338308458,-2710.44776119403,97.16729736328125,1433,-9269.651741293532,-2718.407960199005},{"south-3905-23-back",1433,-9269.651741293532,-2718.407960199005,89.29315948486328,1433,-9293.532338308458,-2710.44776119403},{-9282.291666666668,-2715.625},31.184081483},
 {{"south-3442-3426-out",1433,-9890.547263681592,-2463.681592039801,206.02859497070312,1433,-9866.666666666666,-2479.6019900497513},{"south-3442-3426-back",1433,-9866.666666666666,-2479.6019900497513,191.36936950683594,1433,-9890.547263681592,-2463.681592039801},{-9878.125,-2471.875},40.948691229},
 {{"south-3548-3525-out",1433,-9763.18407960199,-3379.10447761194,231.63905334472656,1433,-9787.064676616916,-3410.945273631841},{"south-3548-3525-back",1433,-9787.064676616916,-3410.945273631841,250.3709716796875,1433,-9763.18407960199,-3379.10447761194},{-9763.541666666668,-3407.291666666668},58.086991443},
 {{"south-3056-23-out",1435,-10368.1592039801,-2495.5223880597014,53.15130615234375,1435,-10384.07960199005,-2471.6417910447763},{"south-3056-23-back",1435,-10384.07960199005,-2471.6417910447763,40.53623580932617,1435,-10368.1592039801,-2495.5223880597014},{-10367.708333333336,-2473.958333333332},40.818318439},
 {{"south-2723-23-out",1435,-10630.845771144279,-2766.169154228856,50.18316650390625,1435,-10606.965174129353,-2750.2487562189053},{"south-2723-23-back",1435,-10606.965174129353,-2750.2487562189053,28.3987979888916,1435,-10630.845771144279,-2766.169154228856},{-10623.958333333336,-2751.041666666668},43.362277004},
 {{"south-3313-3365-out",1435,-9994.029850746268,-2893.532338308458,100.17133331298828,1435,-9954.228855721392,-2877.6119402985073},{"south-3313-3365-back",1435,-9954.228855721392,-2877.6119402985073,108.99444580078125,1435,-9994.029850746268,-2893.532338308458},{-9978.125,-2882.291666666668},56.394588733},
 {{"south-3399-3441-out",1435,-9922.388059701492,-3371.144278606965,143.68995666503906,1433,-9874.626865671642,-3379.10447761194},{"south-3399-3441-back",1433,-9874.626865671642,-3379.10447761194,186.84048461914062,1435,-9922.388059701492,-3371.144278606965},{-9898.958333333336,-3376.041666666668},56.245398498},
 {{"south-3399-3433-out",1435,-9922.388059701492,-3363.18407960199,140.50584411621094,1433,-9874.626865671642,-3315.4228855721394},{"south-3399-3433-back",1433,-9874.626865671642,-3315.4228855721394,197.05091857910156,1435,-9922.388059701492,-3363.18407960199},{-9888.541666666668,-3348.958333333332},97.15712882},
 {{"south-2959-2838-out",1435,-10463.681592039802,-4031.8407960199006,21.571990966796875,1435,-10495.522388059702,-4047.7611940298507},{"south-2959-2838-back",1435,-10495.522388059702,-4047.7611940298507,22.710968017578125,1435,-10463.681592039802,-4031.8407960199006},{-10476.041666666668,-4042.708333333332},47.454022561},
 {{"south-3182-3018-out",1435,-10200.995024875621,-2925.3731343283584,21.173290252685547,1435,-10208.955223880597,-2901.492537313433},{"south-3182-3018-back",1435,-10208.955223880597,-2901.492537313433,21.83361053466797,1435,-10200.995024875621,-2925.3731343283584},{-10205.208333333336,-2915.625},38.786190139},
 {{"south-3404-23-out",1435,-9890.547263681592,-3785.0746268656717,19.50109100341797,1435,-9890.547263681592,-3753.233830845771},{"south-3404-23-back",1435,-9890.547263681592,-3753.233830845771,19.70720863342285,1435,-9890.547263681592,-3785.0746268656717},{-9892.708333333336,-3767.708333333332},36.254341588},
}

local south614Before=os.getenv("NQT_614_SOUTHERN_EK_BEFORE")=="1"
local south614Restored=0
for _,pair in ipairs(southDryCases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,f in ipairs({"Alliance","Horde"}) do
   local function blank(case,where)
    local why,path,mini,canvas=run(case,where or "outdoors",f)
    assert(not path and mini==0 and canvas==0,case[1].." unverified route rendered")
    return why
   end
   if south614Before then assert(blank(r)=="unreachable",r[1].." unpatched result changed")
   else
    local why,path,mini,canvas,work=run(r,"outdoors",f)
    assert(why=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0 and work<=3,r[1])
    assert(math.abs(path.yards-pair[4])<.001,r[1].." did not follow measured path")
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==u and selected.y==v,"selected pin moved")
    local host=WorldMapFrame.GetMapID;WorldMapFrame.GetMapID=function()return r[2] end
    local status,localPath,localMini,zone=run(r,"outdoors",f)
    assert(status=="routed" and localPath and localMini>0 and zone>0,"must draw on active zone")
    WorldMapFrame.GetMapID=host
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    if r[2]~=r[6] then
     local alias={unpack(r)};alias[6]=r[2];blank(alias)
    end
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[0] or {})do rows[k]=v end
    local x,y=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    guards[0]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    south614Restored=south614Restored+1
   end
  end
 end
end
assert(south614Restored==(south614Before and 0 or 152))
print("PASS southern Eastern Kingdoms signed dry pin recoveries="..south614Restored)

local marshDryCases={
 {{"marsh-6936-6849-out",1445,-4843.781094527363,-4167.164179104478,250.88490295410156,1445,-4827.860696517413,-4159.203980099503},{"marsh-6936-6849-back",1445,-4827.860696517413,-4159.203980099503,237.52291870117188,1445,-4843.781094527363,-4167.164179104478},{-4842.708333333332,-4148.958333333332},51.462571083},
 {{"marsh-8318-7973-out",1445,-3880.597014925373,-2638.805970149254,181.65133666992188,1445,-3888.5572139303486,-2614.9253731343283},{"marsh-8318-7973-back",1445,-3888.5572139303486,-2614.9253731343283,189.42645263671875,1445,-3880.597014925373,-2638.805970149254},{-3888.541666666668,-2630.208333333332},32.419831199},
 {{"marsh-8318-8150-out",1445,-3880.597014925373,-2638.805970149254,181.65133666992188,1445,-3960.1990049751244,-2638.805970149254},{"marsh-8318-8150-back",1445,-3960.1990049751244,-2638.805970149254,172.4423370361328,1445,-3880.597014925373,-2638.805970149254},{-3905.208333333332,-2628.125},130.502053998},
 {{"marsh-8318-8191-out",1445,-3880.597014925373,-2638.805970149254,181.65133666992188,1445,-3968.1592039800994,-2583.0845771144277},{"marsh-8318-8191-back",1445,-3968.1592039800994,-2583.0845771144277,229.48939514160156,1445,-3880.597014925373,-2638.805970149254},{-3930.208333333332,-2613.541666666668},149.298833855},
 {{"marsh-9518-9504-out",1413,-2957.2139303482586,-1699.5024875621891,187.4469757080078,1413,-2901.492537313433,-1707.4626865671642},{"marsh-9518-9504-back",1413,-2901.492537313433,-1707.4626865671642,210.7057342529297,1413,-2957.2139303482586,-1699.5024875621891},{-2926.041666666668,-1701.0416666666679},65.615227984},
 {{"marsh-9518-9482-out",1413,-2957.2139303482586,-1699.5024875621891,187.4469757080078,1413,-2909.452736318408,-1659.7014925373135},{"marsh-9518-9482-back",1413,-2909.452736318408,-1659.7014925373135,184.28138732910156,1413,-2957.2139303482586,-1699.5024875621891},{-2903.125,-1688.5416666666679},130.051964742},
 {{"marsh-9713-5422-out",1413,-2774.129353233831,-2025.870646766169,116.54908752441406,1413,-2805.9701492537315,-2017.910447761194},{"marsh-9713-5422-back",1413,-2805.9701492537315,-2017.910447761194,92.94014739990234,1413,-2774.129353233831,-2025.870646766169},{-2794.791666666668,-2026.0416666666679},40.613363133},
 {{"marsh-9741-9758-out",1413,-2742.2885572139303,-2360.1990049751244,137.57040405273438,1413,-2726.36815920398,-2392.039800995025},{"marsh-9741-9758-back",1413,-2726.36815920398,-2392.039800995025,136.37237548828125,1413,-2742.2885572139303,-2360.1990049751244},{-2726.041666666668,-2371.875},60.002099407},
 {{"marsh-9759-5422-out",1413,-2726.36815920398,-2025.870646766169,113.51419067382812,1413,-2702.4875621890546,-2025.870646766169},{"marsh-9759-5422-back",1413,-2702.4875621890546,-2025.870646766169,98.54143524169922,1413,-2726.36815920398,-2025.870646766169},{-2713.541666666668,-2026.0416666666679},23.945219368},
 {{"marsh-9776-9504-out",1413,-2702.4875621890546,-1771.1442786069651,136.63632202148438,1413,-2718.407960199005,-1739.3034825870648},{"marsh-9776-9504-back",1413,-2718.407960199005,-1739.3034825870648,166.4405059814453,1413,-2702.4875621890546,-1771.1442786069651},{-2705.208333333332,-1755.2083333333321},62.4206787},
 {{"marsh-6308-6320-out",1445,-5241.79104477612,-3617.910447761194,210.04843139648438,1445,-5233.830845771145,-3586.0696517412935},{"marsh-6308-6320-back",1445,-5233.830845771145,-3586.0696517412935,184.69390869140625,1445,-5241.79104477612,-3617.910447761194},{-5238.541666666668,-3601.041666666668},41.191337938},
 {{"marsh-8399-8357-out",1445,-3808.9552238805973,-2654.726368159204,128.58905029296875,1445,-3808.9552238805973,-2630.845771144279},{"marsh-8399-8357-back",1445,-3808.9552238805973,-2630.845771144279,148.0545654296875,1445,-3808.9552238805973,-2654.726368159204},{-3809.375,-2642.708333333332},26.402384335},
 {{"marsh-9349-9350-out",1413,-3052.7363184079604,-1524.3781094527365,162.36753845214844,1413,-3068.6567164179105,-1508.4577114427861},{"marsh-9349-9350-back",1413,-3068.6567164179105,-1508.4577114427861,179.235107421875,1413,-3052.7363184079604,-1524.3781094527365},{-3067.708333333332,-1523.9583333333321},31.058167553},
 {{"marsh-9427-9426-out",1413,-3028.855721393035,-2431.8407960199006,166.55165100097656,1413,-3012.935323383085,-2455.7213930348257},{"marsh-9427-9426-back",1413,-3012.935323383085,-2455.7213930348257,181.8442840576172,1413,-3028.855721393035,-2431.8407960199006},{-3023.958333333332,-2446.875},39.152906781},
 {{"marsh-6306-6350-out",1445,-5225.87064676617,-3721.393034825871,205.9172821044922,1445,-5201.9900497512435,-3737.313432835821},{"marsh-6306-6350-back",1445,-5201.9900497512435,-3737.313432835821,216.3534393310547,1445,-5225.87064676617,-3721.393034825871},{-5217.708333333332,-3734.375},41.371700951},
 {{"marsh-6306-6319-out",1445,-5233.830845771145,-3721.393034825871,200.2681427001953,1445,-5233.830845771145,-3769.1542288557216},{"marsh-6306-6319-back",1445,-5233.830845771145,-3769.1542288557216,195.58363342285156,1445,-5233.830845771145,-3721.393034825871},{-5236.458333333332,-3746.875},53.648352096},
 {{"marsh-16426-16175-out",1447,2400,-4119.402985074627,315.75018310546875,1447,2392.039800995025,-4151.243781094528},{"marsh-16426-16175-back",1447,2392.039800995025,-4151.243781094528,304.7696838378906,1447,2400,-4119.402985074627},{2392.708333333334,-4134.375},43.476902854},
 {{"marsh-16756-16597-out",1447,2527.363184079602,-4445.771144278607,236.62721252441406,1447,2527.363184079602,-4421.890547263682},{"marsh-16756-16597-back",1447,2527.363184079602,-4421.890547263682,224.87588500976562,1447,2527.363184079602,-4445.771144278607},{2521.875,-4432.291666666668},37.419503775},
 {{"marsh-16757-16574-out",1447,2527.363184079602,-4087.5621890547263,236.62721252441406,1447,2527.363184079602,-4111.442786069651},{"marsh-16757-16574-back",1447,2527.363184079602,-4111.442786069651,224.87588500976562,1447,2527.363184079602,-4087.5621890547263},{2521.875,-4101.041666666668},37.419503774},
 {{"marsh-18234-5422-out",1447,3211.9402985074626,-4565.174129353234,123.62167358398438,1447,3243.781094527363,-4565.174129353234},{"marsh-18234-5422-back",1447,3243.781094527363,-4565.174129353234,100.82825469970703,1447,3211.9402985074626,-4565.174129353234},{3226.041666666666,-4567.708333333332},43.433237084},
 {{"marsh-17390-17283-out",1447,2853.731343283582,-4390.049751243781,145.6083526611328,1447,2877.6119402985073,-4390.049751243781},{"marsh-17390-17283-back",1447,2877.6119402985073,-4390.049751243781,150.67657470703125,1447,2853.731343283582,-4390.049751243781},{2865.625,-4388.541666666668},30.77327334},
 {{"marsh-20230-20307-out",2482,4788.059701492537,-3530.3482587064677,1108.3199462890625,2482,4835.820895522388,-3562.1890547263683},{"marsh-20230-20307-back",2482,4835.820895522388,-3562.1890547263683,1154.8980712890625,2482,4788.059701492537,-3530.3482587064677},{4826.041666666668,-3534.375},84.804880121},
 {{"marsh-20796-20852-out",2482,5138.308457711443,-2734.3283582089553,1599.5029296875,2482,5178.109452736318,-2758.208955223881},{"marsh-20796-20852-back",2482,5178.109452736318,-2758.208955223881,1562.81494140625,2482,5138.308457711443,-2734.3283582089553},{5153.125,-2753.125},76.155247707},
 {{"marsh-20999-21028-out",2482,5297.512437810946,-3785.0746268656717,1650.4365234375,2482,5313.432835820896,-3800.9950248756218},{"marsh-20999-21028-back",2482,5313.432835820896,-3800.9950248756218,1662.3177490234375,2482,5297.512437810946,-3785.0746268656717},{5305.208333333334,-3792.708333333332},34.398207372},
 {{"marsh-21428-21441-out",2482,5687.562189054726,-2861.6915422885572,1563.572021484375,2482,5703.482587064676,-2885.572139303483},{"marsh-21428-21441-back",2482,5703.482587064676,-2885.572139303483,1586.9425048828125,2482,5687.562189054726,-2861.6915422885572},{5698.958333333334,-2871.875},41.545810586},
 {{"marsh-21699-5422-out",1448,5950.248756218905,-1086.5671641791046,433.43463134765625,1448,5918.407960199005,-1150.2487562189056},{"marsh-21699-5422-back",1448,5918.407960199005,-1150.2487562189056,408.7723083496094,1448,5950.248756218905,-1086.5671641791046},{5948.958333333334,-1134.375},99.774453594},
 {{"marsh-8191-7973-out",1445,-3968.1592039800994,-2583.0845771144277,229.48939514160156,1445,-3944.2786069651743,-2559.2039800995026},{"marsh-8191-7973-back",1445,-3944.2786069651743,-2559.2039800995026,212.55198669433594,1445,-3968.1592039800994,-2583.0845771144277},{-3948.958333333332,-2578.125},47.286281325},
 {{"marsh-8191-8134-out",1445,-3968.1592039800994,-2583.0845771144277,229.48939514160156,1413,-3944.2786069651743,-2527.363184079602},{"marsh-8191-8134-back",1413,-3944.2786069651743,-2527.363184079602,186.0041961669922,1445,-3968.1592039800994,-2583.0845771144277},{-3965.625,-2557.291666666668},120.580609182},
 {{"marsh-8150-7973-out",1445,-3960.1990049751244,-2638.805970149254,172.4423370361328,1445,-3936.3184079601992,-2638.805970149254},{"marsh-8150-7973-back",1445,-3936.3184079601992,-2638.805970149254,181.33384704589844,1445,-3960.1990049751244,-2638.805970149254},{-3946.875,-2638.541666666668},24.081079979},
 {{"marsh-8150-8119-out",1445,-3960.1990049751244,-2638.805970149254,172.4423370361328,1445,-3976.119402985075,-2614.9253731343283},{"marsh-8150-8119-back",1445,-3976.119402985075,-2614.9253731343283,195.99578857421875,1445,-3960.1990049751244,-2638.805970149254},{-3973.958333333332,-2632.291666666668},41.152621361},
 {{"marsh-7945-5422-out",1445,-4119.402985074627,-2790.049751243781,32.412601470947266,1445,-4079.6019900497513,-2782.089552238806},{"marsh-7945-5422-back",1445,-4079.6019900497513,-2782.089552238806,34.58776092529297,1445,-4119.402985074627,-2790.049751243781},{-4103.125,-2782.291666666668},49.250059651},
 {{"marsh-18222-17949-out",1440,3188.0597014925374,-3084.5771144278606,295.5278015136719,1440,3188.0597014925374,-3068.6567164179105},{"marsh-18222-17949-back",1440,3188.0597014925374,-3068.6567164179105,305.6197814941406,1440,3188.0597014925374,-3084.5771144278606},{3188.541666666666,-3076.041666666668},18.253119003},
 {{"marsh-18927-18890-out",1440,3761.1940298507466,-3586.0696517412935,304.0199279785156,1440,3769.1542288557216,-3625.870646766169},{"marsh-18927-18890-back",1440,3769.1542288557216,-3625.870646766169,273.39202880859375,1440,3761.1940298507466,-3586.0696517412935},{3771.875,-3605.208333333332},57.380012492},
 {{"marsh-18601-18203-out",1440,3434.8258706467664,-3450.7462686567164,269.5534973144531,1440,3410.945273631841,-3410.945273631841},{"marsh-18601-18203-back",1440,3410.945273631841,-3410.945273631841,289.405517578125,1440,3434.8258706467664,-3450.7462686567164},{3409.375,-3438.541666666668},76.264597625},
 {{"marsh-18806-18890-out",1440,3649.7512437810947,-3586.0696517412935,278.73223876953125,1440,3665.6716417910447,-3625.870646766169},{"marsh-18806-18890-back",1440,3665.6716417910447,-3625.870646766169,273.55328369140625,1440,3649.7512437810947,-3586.0696517412935},{3657.291666666666,-3611.458333333332},65.643651145},
 {{"marsh-18486-18203-out",1440,3347.26368159204,-3267.6616915422887,313.5289611816406,1440,3315.4228855721394,-3259.7014925373137},{"marsh-18486-18203-back",1440,3315.4228855721394,-3259.7014925373137,291.24920654296875,1440,3347.26368159204,-3267.6616915422887},{3326.041666666666,-3267.708333333332},40.358792517},
}

assert(not AT.NQTDB.MapPinDryLinks[1].charts[1440] and not AT.NQTDB.MapPinDryLinks[1].charts[1445] and not AT.NQTDB.MapPinDryLinks[1].charts[1448],"exact witnesses must not enroll the whole chart")
local marsh615Before=os.getenv("NQT_615_MARSH_HIGHLANDS_BEFORE")=="1"
local marsh615Restored=0
for _,pair in ipairs(marshDryCases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,f in ipairs({"Alliance","Horde"}) do
   local function blank(case,where)
    local why,path,mini,canvas=run(case,where or "outdoors",f)
    assert(not path and mini==0 and canvas==0,case[1].." unverified route rendered")
    return why
   end
   if marsh615Before then assert(blank(r)=="unreachable",r[1].." unpatched result changed")
   else
    local why,path,mini,canvas,work=run(r,"outdoors",f)
    assert(why=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0 and work<=3,r[1])
    assert(math.abs(path.yards-pair[4])<.001,r[1].." did not follow measured path")
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==u and selected.y==v,"selected pin moved")
    local host=WorldMapFrame.GetMapID;WorldMapFrame.GetMapID=function()return r[2] end
    local status,localPath,localMini,zone=run(r,"outdoors",f)
    assert(status=="routed" and localPath and localMini>0 and zone>0,"must draw on active zone")
    WorldMapFrame.GetMapID=host
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    if r[2]~=r[6] then
     local alias={unpack(r)};alias[6]=r[2];blank(alias)
    end
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[1] or {})do rows[k]=v end
    local x,y=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    guards[1]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    marsh615Restored=marsh615Restored+1
   end
  end
 end
end
assert(marsh615Restored==(marsh615Before and 0 or 144))
print("PASS Kalimdor marsh and highlands dry pin recoveries="..marsh615Restored)

local northDryCases={
 {{"north-22536-5422-out",1448,6722.388059701492,-1285.5721393034826,493.0345153808594,1448,6706.467661691542,-1293.5323383084578},{"north-22536-5422-back",1448,6706.467661691542,-1293.5323383084578,481.4301452636719,1448,6722.388059701492,-1285.5721393034826},{6717.708333333334,-1292.7083333333321},23.022649471},
 {{"north-22547-19875-out",1452,6778.109452736318,-3243.781094527363,621.211181640625,1452,6786.0696517412935,-3211.9402985074626},{"north-22547-19875-back",1452,6786.0696517412935,-3211.9402985074626,601.9884033203125,1452,6778.109452736318,-3243.781094527363},{6778.125,-3226.041666666668},47.463188858},
 {{"north-22547-22634-out",1452,6778.109452736318,-3243.781094527363,621.211181640625,1452,6833.830845771145,-3180.0995024875624},{"north-22547-22634-back",1452,6833.830845771145,-3180.0995024875624,616.7764892578125,1452,6778.109452736318,-3243.781094527363},{6792.708333333334,-3201.041666666668},126.565622333},
 {{"north-22564-19875-out",1452,6770.149253731343,-3235.820895522388,610.5244140625,1452,6786.0696517412935,-3211.9402985074626},{"north-22564-19875-back",1452,6786.0696517412935,-3211.9402985074626,601.9884033203125,1452,6770.149253731343,-3235.820895522388},{6780.208333333334,-3226.041666666668},43.016717235},
 {{"north-22564-22634-out",1452,6770.149253731343,-3235.820895522388,610.5244140625,1452,6833.830845771145,-3180.0995024875624},{"north-22564-22634-back",1452,6833.830845771145,-3180.0995024875624,616.7764892578125,1452,6770.149253731343,-3235.820895522388},{6794.791666666668,-3201.041666666668},122.119150709},
 {{"north-22591-22638-out",1448,6809.9502487562195,-1205.9701492537313,414.8382263183594,1448,6841.79104477612,-1213.9303482587065},{"north-22591-22638-back",1448,6841.79104477612,-1213.9303482587065,396.947021484375,1448,6809.9502487562195,-1205.9701492537313},{6826.041666666668,-1209.375},43.617512486},
 {{"north-22987-22953-out",1450,7096.517412935324,-2224.8756218905473,716.9716796875,1452,7064.676616915423,-2256.716417910448},{"north-22987-22953-back",1452,7064.676616915423,-2256.716417910448,688.984375,1450,7096.517412935324,-2224.8756218905473},{7082.291666666668,-2244.791666666668},70.843731293},
 {{"north-23010-23053-out",1450,7112.437810945274,-2113.4328358208954,668.89794921875,1450,7128.358208955224,-2097.5124378109454},{"north-23010-23053-back",1450,7128.358208955224,-2097.5124378109454,681.5100708007812,1450,7112.437810945274,-2113.4328358208954},{7123.958333333334,-2109.375},34.997597263},
 {{"north-23044-23029-out",1450,7104.477611940299,-2193.0348258706467,727.2141723632812,1450,7104.477611940299,-2185.0746268656717},{"north-23044-23029-back",1450,7104.477611940299,-2185.0746268656717,723.130126953125,1450,7104.477611940299,-2193.0348258706467},{7105.208333333334,-2188.541666666668},10.145325631},
 {{"north-23094-23084-out",1450,7160.199004975125,-2535.323383084577,637.6510009765625,1450,7144.278606965175,-2591.044776119403},{"north-23094-23084-back",1450,7144.278606965175,-2591.044776119403,643.0714721679688,1450,7160.199004975125,-2535.323383084577},{7153.125,-2563.541666666668},72.752587478},
 {{"north-23190-23189-out",1450,7231.840796019901,-2017.910447761194,614.2854614257812,1450,7231.840796019901,-2041.7910447761194},{"north-23190-23189-back",1450,7231.840796019901,-2041.7910447761194,610.3621215820312,1450,7231.840796019901,-2017.910447761194},{7234.375,-2030.2083333333321},30.682873395},
 {{"north-23347-23384-out",1450,7367.164179104478,-1986.0696517412937,590.169677734375,1450,7399.004975124379,-1978.1094527363184},{"north-23347-23384-back",1450,7399.004975124379,-1978.1094527363184,578.3313598632812,1450,7367.164179104478,-1986.0696517412937},{7382.291666666668,-1980.2083333333321},40.301211193},
 {{"north-23972-23311-out",1450,8011.940298507463,-3012.935323383085,626.855712890625,1450,8035.820895522388,-3004.9751243781097},{"north-23972-23311-back",1450,8035.820895522388,-3004.9751243781097,613.4521484375,1450,8011.940298507463,-3012.935323383085},{8019.791666666668,-3003.125},38.953318326},
 {{"north-24112-23311-out",1450,8107.462686567164,-3068.6567164179105,640.3954467773438,1450,8115.422885572139,-3092.537313432836},{"north-24112-23311-back",1450,8115.422885572139,-3092.537313432836,629.156494140625,1450,8107.462686567164,-3068.6567164179105},{8113.541666666668,-3078.125},34.561773247},
 {{"north-24209-24208-out",1450,8187.064676616916,-2805.9701492537315,621.7256469726562,1450,8195.024875621892,-2813.9303482587065},{"north-24209-24208-back",1450,8195.024875621892,-2813.9303482587065,625.5357666015625,1450,8187.064676616916,-2805.9701492537315},{8186.458333333334,-2813.541666666668},18.093604366},
 {{"north-22486-5422-out",1448,6698.507462686567,-1826.865671641791,577.9207153320312,1448,6706.467661691542,-1866.6666666666667},{"north-22486-5422-back",1448,6706.467661691542,-1866.6666666666667,552.8654174804688,1448,6698.507462686567,-1826.865671641791},{6698.958333333334,-1851.0416666666679},52.26746832},
 {{"north-22692-19875-out",1452,6913.432835820896,-3657.7114427860697,772.2753295898438,1452,6913.432835820896,-3713.4328358208954},{"north-22692-19875-back",1452,6913.432835820896,-3713.4328358208954,759.1635131835938,1452,6913.432835820896,-3657.7114427860697},{6946.875,-3686.458333333332},123.50423113},
 {{"north-24712-24726-out",1438,8943.283582089553,2606.9651741293533,9.73068904876709,1438,8975.124378109453,2606.9651741293533},{"north-24712-24726-back",1438,8975.124378109453,2606.9651741293533,45.27680206298828,1438,8943.283582089553,2606.9651741293533},{8959.375,2605.208333333334},39.135105227},
 {{"north-24717-24726-out",1438,8951.243781094528,2606.9651741293533,18.58356475830078,1438,8975.124378109453,2606.9651741293533},{"north-24717-24726-back",1438,8975.124378109453,2606.9651741293533,45.27680206298828,1438,8951.243781094528,2606.9651741293533},{8963.541666666668,2605.208333333334},30.52431672},
 {{"north-24870-24854-out",1438,9325.373134328358,226.86567164179104,229.9858856201172,1438,9325.373134328358,202.98507462686567},{"north-24870-24854-back",1438,9325.373134328358,202.98507462686567,207.15780639648438,1438,9325.373134328358,226.86567164179104},{9326.041666666668,213.54166666666788},24.660779034},
 {{"north-24883-24888-out",1438,9365.174129353234,1795.0248756218905,1349.509521484375,1438,9381.094527363184,1810.9452736318408},{"north-24883-24888-back",1438,9381.094527363184,1810.9452736318408,1364.92724609375,1438,9365.174129353234,1795.0248756218905},{9376.041666666668,1801.041666666666},32.781609928},
 {{"north-25146-25147-out",1438,9810.945273631842,-298.5074626865672,21.04694175720215,1438,9826.865671641792,-282.58706467661693},{"north-25146-25147-back",1438,9826.865671641792,-282.58706467661693,40.77510070800781,1438,9810.945273631842,-298.5074626865672},{9813.541666666668,-284.375},32.808372485},
 {{"north-25181-25186-out",1438,9874.626865671642,-163.18407960199005,135.19851684570312,1438,9874.626865671642,-123.38308457711443},{"north-25181-25186-back",1438,9874.626865671642,-123.38308457711443,173.48092651367188,1438,9874.626865671642,-163.18407960199005},{9867.708333333334,-142.70833333333212},53.723447759},
 {{"north-25186-25147-out",1438,9874.626865671642,-123.38308457711443,173.48092651367188,1438,9874.626865671642,-171.14427860696517},{"north-25186-25147-back",1438,9874.626865671642,-171.14427860696517,127.54813385009766,1438,9874.626865671642,-123.38308457711443},{9867.708333333334,-148.95833333333212},62.289021326},
 {{"north-25454-25300-out",1438,10264.676616915423,-83.58208955223881,193.67791748046875,1438,10264.676616915423,-179.1044776119403},{"north-25454-25300-back",1438,10264.676616915423,-179.1044776119403,113.35183715820312,1438,10264.676616915423,-83.58208955223881},{10265.625,-132.29166666666788},96.349559244},
 {{"north-25666-25690-out",1438,10678.606965174129,577.1144278606965,1389.4195556640625,1438,10710.44776119403,616.9154228855722},{"north-25666-25690-back",1438,10710.44776119403,616.9154228855722,1399.620361328125,1438,10678.606965174129,577.1144278606965},{10692.708333333334,601.0416666666679},75.32079443},
 {{"north-25814-25811-out",1438,11339.303482587065,839.8009950248756,15.58433723449707,1438,11339.303482587065,815.9203980099503},{"north-25814-25811-back",1438,11339.303482587065,815.9203980099503,42.92588806152344,1438,11339.303482587065,839.8009950248756},{11338.541666666668,828.125},26.939288916},
 {{"north-25814-25817-out",1438,11339.303482587065,839.8009950248756,15.58433723449707,1438,11339.303482587065,760.1990049751244},{"north-25814-25817-back",1438,11339.303482587065,760.1990049751244,32.16362762451172,1438,11339.303482587065,839.8009950248756},{11338.541666666668,798.9583333333339},83.494413237},
 {{"north-25814-25813-out",1438,11339.303482587065,839.8009950248756,15.58433723449707,1438,11339.303482587065,736.318407960199},{"north-25814-25813-back",1438,11339.303482587065,736.318407960199,6.7832536697387695,1438,11339.303482587065,839.8009950248756},{11338.541666666668,788.5416666666661},106.063432906},
 {{"north-25814-25816-out",1438,11339.303482587065,839.8009950248756,15.58433723449707,1438,11379.10447761194,744.2786069651742},{"north-25814-25816-back",1438,11379.10447761194,744.2786069651742,7.89404821395874,1438,11339.303482587065,839.8009950248756},{11338.541666666668,771.875},137.644588732},
 {{"north-25525-25487-out",1438,10392.039800995026,1110.44776119403,1437.429931640625,1438,10352.23880597015,1142.2885572139303},{"north-25525-25487-back",1438,10352.23880597015,1142.2885572139303,1433.3560791015625,1438,10392.039800995026,1110.44776119403},{10371.875,1128.125},77.19227704},
 {{"north-25586-24752-out",1438,10503.482587064676,537.3134328358209,1367.3477783203125,1438,10527.363184079602,569.1542288557214},{"north-25586-24752-back",1438,10527.363184079602,569.1542288557214,1342.834716796875,1438,10503.482587064676,537.3134328358209},{10519.791666666668,548.9583333333321},60.253513148},
 {{"north-25737-25412-out",1438,10869.651741293532,935.3233830845771,1439.214599609375,1438,10909.452736318408,943.2835820895523},{"north-25737-25412-back",1438,10909.452736318408,943.2835820895523,1471.6573486328125,1438,10869.651741293532,935.3233830845771},{10886.458333333334,946.875},57.789127324},
 {{"north-25813-25817-out",1438,11339.303482587065,736.318407960199,6.7832536697387695,1438,11339.303482587065,760.1990049751244},{"north-25813-25817-back",1438,11339.303482587065,760.1990049751244,32.16362762451172,1438,11339.303482587065,736.318407960199},{11338.541666666668,748.9583333333339},24.813432906},
 {{"north-25813-25811-out",1438,11339.303482587065,736.318407960199,6.7832536697387695,1438,11339.303482587065,768.1592039800995},{"north-25813-25811-back",1438,11339.303482587065,768.1592039800995,40.991363525390625,1438,11339.303482587065,736.318407960199},{11338.541666666668,753.125},32.909798479},
 {{"north-25813-25816-out",1438,11347.26368159204,736.318407960199,5.632462024688721,1438,11379.10447761194,744.2786069651742},{"north-25813-25816-back",1438,11379.10447761194,744.2786069651742,7.89404821395874,1438,11347.26368159204,736.318407960199},{11359.375,744.7916666666661},41.102149846},
 {{"north-23099-23031-out",1439,7160.199004975125,-1134.3283582089553,132.7843780517578,1439,7128.358208955224,-1110.44776119403},{"north-23099-23031-back",1439,7128.358208955224,-1110.44776119403,126.63446807861328,1439,7160.199004975125,-1134.3283582089553},{7146.875,-1119.7916666666679},56.029122483},
 {{"north-23247-23242-out",1439,7279.601990049751,-1134.3283582089553,140.1610107421875,1439,7287.562189054726,-1150.2487562189056},{"north-23247-23242-back",1439,7287.562189054726,-1150.2487562189056,149.3603057861328,1439,7279.601990049751,-1134.3283582089553},{7288.541666666668,-1138.5416666666679},26.868326353},
 {{"north-23862-23831-out",1439,7900.497512437812,-1699.5024875621891,256.5079040527344,1439,7892.537313432836,-1675.6218905472638},{"north-23862-23831-back",1439,7892.537313432836,-1675.6218905472638,275.2704162597656,1439,7900.497512437812,-1699.5024875621891},{7898.958333333334,-1684.375},32.472827024},
 {{"north-23930-23206-out",1450,7972.139303482587,-2105.4726368159204,517.6728515625,1450,7956.218905472637,-2137.313432835821},{"north-23930-23206-back",1450,7956.218905472637,-2137.313432835821,505.72296142578125,1450,7972.139303482587,-2105.4726368159204},{7959.375,-2117.708333333332},49.614250038},
 {{"north-22578-5422-out",1448,6778.109452736318,-1771.1442786069651,603.7192993164062,1448,6786.0696517412935,-1795.0248756218905},{"north-22578-5422-back",1448,6786.0696517412935,-1795.0248756218905,587.775390625,1448,6778.109452736318,-1771.1442786069651},{6778.125,-1788.5416666666679},32.434163503},
 {{"north-23832-23781-out",1439,7892.537313432836,-1404.9751243781095,243.63978576660156,1439,7916.417910447762,-1436.81592039801},{"north-23832-23781-back",1439,7916.417910447762,-1436.81592039801,235.9829559326172,1439,7892.537313432836,-1404.9751243781095},{7898.958333333334,-1426.0416666666679},55.325675966},
 {{"north-22537-22552-out",1448,6738.308457711443,-1182.089552238806,531.755615234375,1448,6738.308457711443,-1150.2487562189056},{"north-22537-22552-back",1448,6738.308457711443,-1150.2487562189056,537.5599975585938,1448,6738.308457711443,-1182.089552238806},{6742.708333333334,-1165.625},40.718432348},
 {{"north-22537-22521-out",1448,6738.308457711443,-1182.089552238806,531.755615234375,1448,6722.388059701492,-1110.44776119403},{"north-22537-22521-back",1448,6722.388059701492,-1110.44776119403,554.5087890625,1448,6738.308457711443,-1182.089552238806},{6740.625,-1138.5416666666679},101.441956173},
 {{"north-22552-22521-out",1448,6746.268656716418,-1134.3283582089553,535.0646362304688,1448,6722.388059701492,-1110.44776119403},{"north-22552-22521-back",1448,6722.388059701492,-1110.44776119403,554.5087890625,1448,6746.268656716418,-1134.3283582089553},{6730.208333333334,-1126.0416666666679},49.658153021},
}

assert(not AT.NQTDB.MapPinDryLinks[1].charts[1438] and not AT.NQTDB.MapPinDryLinks[1].charts[1439] and not AT.NQTDB.MapPinDryLinks[1].charts[1448] and not AT.NQTDB.MapPinDryLinks[1].charts[1450],"exact witnesses must not enroll the whole chart")
local north616Before=os.getenv("NQT_616_NORTHERN_KALIMDOR_BEFORE")=="1"
local north616Restored=0
for _,pair in ipairs(northDryCases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,f in ipairs({"Alliance","Horde"}) do
   local function blank(case,where)
    local why,path,mini,canvas=run(case,where or "outdoors",f)
    assert(not path and mini==0 and canvas==0,case[1].." unverified route rendered")
    return why
   end
   if north616Before then assert(blank(r)=="unreachable",r[1].." unpatched result changed")
   else
    local why,path,mini,canvas,work=run(r,"outdoors",f)
    assert(why=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0 and work<=3,r[1])
    assert(math.abs(path.yards-pair[4])<.001,r[1].." did not follow measured path")
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==u and selected.y==v,"selected pin moved")
    local host=WorldMapFrame.GetMapID;WorldMapFrame.GetMapID=function()return r[2] end
    local status,localPath,localMini,zone=run(r,"outdoors",f)
    assert(status=="routed" and localPath and localMini>0 and zone>0,"must draw on active zone")
    WorldMapFrame.GetMapID=host
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    if r[2]~=r[6] then
     local alias={unpack(r)};alias[6]=r[2];blank(alias)
    end
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[1] or {})do rows[k]=v end
    local x,y=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    guards[1]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    north616Restored=north616Restored+1
   end
  end
 end
end
assert(north616Restored==(north616Before and 0 or 180))
print("PASS northern Kalimdor dry pin recoveries="..north616Restored)
