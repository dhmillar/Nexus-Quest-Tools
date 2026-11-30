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
