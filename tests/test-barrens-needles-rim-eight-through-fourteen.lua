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
 {"rim-out",1413,-4756.218905472637,-2352.2388059701493,87.5963134765625,1441,-4811.940298507463,-2352.2388059701493},
 {"rim-back",1441,-4811.940298507463,-2352.2388059701493,112.66717529296875,1413,-4756.218905472637,-2352.2388059701493},
}
local stage
for _,r in ipairs(AT.NQTDB.MapPinDryLinks[1].rows)do
 if r[9]=="exact-pair" and r[7][1]==6759 and r[7][2]==6976 then stage=r end
end
for _,r in ipairs(cases)do
 for _,faction in ipairs({"Alliance","Horde"})do
  local s,p,a,b=run(r,"outdoors",faction)
  print(r[1],faction,s,p and p.yards or "none",a,b)
  if stage then
   assert(s=="routed" and p and a>0 and b>0 and not p.nearbyApproach and math.abs(p.yards-60.329)<.001)
   local selected=AT.snapshot.selected
   local u,v=norm(r[6],r[7],r[8])
   assert(selected and selected.x==u and selected.y==v and selected.map==r[6])
  else assert(s=="unreachable" and not p and a==0 and b==0) end
 end
end
local function closed(r,side,mode)
 local s,p,a,b=run(r,mode or "outdoors",side)
 assert(not p and a==0 and b==0,"unsigned path was rendered")
 return s
end
local old={"charted cliff separation",1413,-4572.5,-2313.6,94.07472229003906,1441,-5104,-2336.2}
assert(closed(old,"Alliance")=="unreachable" and closed(old,"Horde")=="unreachable")
if stage then
 for _,r in ipairs(cases)do
  local shifted={unpack(r)};shifted[8]=shifted[8]+8
  closed(shifted,"Alliance");closed(shifted,"Horde")
  local wrongFloor={unpack(r)};wrongFloor[5]=wrongFloor[5]+12
  closed(wrongFloor,"Alliance")
  assert(closed(r,"Horde","indoors")=="interior" and closed(r,"Horde","instance")=="interior")
 end
 clientBuild="71037";closed(cases[1],"Horde");clientBuild="71139"
 local old=AT.NQTDB.FactionSettlementHazards
 local tmp,h={},{}
 for k,v in pairs(old)do tmp[k]=v end
 for i,v in ipairs(old[1])do h[i]=v end
 local p,q=stage[5][12],stage[5][13]
 local x,y=(p[1]+q[1])*.5,(p[2]+q[2])*.5
 h[#h+1]={2,x-.5,y-.5,x+.5,y+.5}
 tmp[1]=h;AT.NQTDB.FactionSettlementHazards=tmp
 closed(cases[1],"Alliance");closed(cases[2],"Alliance")
 local s,p,a,b=run(cases[1],"outdoors","Horde")
 assert(s=="routed" and p and a>0 and b>0 and math.abs(p.yards-60.329)<.001)
 AT.NQTDB.FactionSettlementHazards=old
end
print("PASS dry signed Barrens / Needles rim both maps ("..(stage and "candidate" or "baseline")..")")
local vw; WorldMapFrame.GetMapID=function()return vw or hostMap end
local trials={
{'marsh-rim-out-0',1413,-4755.208333333332,-2353.125,87.5963134765625,1441,-4811.940298507463,-2352.2388059701493},
{'marsh-rim-out-1',1413,-4757.291666666668,-2353.125,87.01478576660156,1441,-4811.940298507463,-2352.2388059701493},
{'marsh-rim-out-2',1413,-4759.375,-2353.125,86.43338775634766,1441,-4811.940298507463,-2352.2388059701493},
{'marsh-rim-back-0',1441,-4811.458333333332,-2353.125,112.66717529296875,1413,-4756.218905472637,-2352.2388059701493},
{'marsh-rim-back-1',1441,-4809.375,-2353.125,112.99860382080078,1413,-4756.218905472637,-2352.2388059701493},
{'marsh-rim-back-2',1441,-4807.291666666668,-2353.125,113.19869995117188,1413,-4756.218905472637,-2352.2388059701493},
}
for _,f in ipairs({"Alliance","Horde"}) do
 for _,r in ipairs(trials) do
  for _,v in ipairs({r[2],r[6],1414}) do
   vw=v
   local st,p,a,b=run(r,"outdoors",f)
   local suffix=r[1]=="marsh-rim-back-2"
   assert(st=="routed" and p and a>0 and b>0 and not p.nearbyApproach)
   assert(math.abs(p.yards-(suffix and 55.153319865 or 60.328763161))<.001)
   if suffix then
    local wrong={unpack(r)};wrong[5]=wrong[5]+12;closed(wrong,f)
    wrong={unpack(r)};wrong[8]=wrong[8]+1;closed(wrong,f)
    assert(closed(r,f,"indoors")=="interior")
    clientBuild="71037";closed(r,f);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards
    local tmp,h={},{}
    for k,v in pairs(old)do tmp[k]=v end
    for k,v in ipairs(old[1])do h[k]=v end
    h[#h+1]={f=="Alliance" and 2 or 1,-4800.5,-2353.5,-4799.5,-2352.5}
    tmp[1]=h;AT.NQTDB.FactionSettlementHazards=tmp
    closed(r,f); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("PASS exact signed northbound rim suffix, three views, both factions")

-- Same signed dry native mesh, additional exact origin centers only.
local nextMeasured={
{"measured northbound center 4",1441,-4805.208333333332,-2353.125,113.21663665771484,1413,-4756.218905472637,-2352.2388059701493},
{"measured northbound center 5",1441,-4803.125,-2353.125,113.21663665771484,1413,-4756.218905472637,-2352.2388059701493},
{"measured northbound center 6",1441,-4801.041666666668,-2353.125,112.94241333007812,1413,-4756.218905472637,-2352.2388059701493}
}
local expectedYards={53.06998653143839,50.98665319810627,48.90331986477415}
local red=os.getenv("NQT_RIM_PREPATCH")=="1"
for k,r in ipairs(nextMeasured) do
 for _,f in ipairs({"Alliance","Horde"}) do
  for _,v in ipairs({r[2],r[6],1414}) do
   vw=v
   local st,p,a,b=run(r,"outdoors",f)
   if red then
    assert((st=="provider_missing" or st=="unreachable") and not p and a==0 and b==0)
   else
    assert(st=="routed" and p and a==52-k*2 and b==52-k*2 and not p.nearbyApproach, "unexpected draw counts "..a.."/"..b)
    assert(math.abs(p.yards-expectedYards[k])<.001,"expected signed suffix yards "..p.yards.."/"..expectedYards[k])
    local selected=AT.snapshot.selected
    local u,w=norm(r[6],r[7],r[8])
    assert(selected and selected.x==u and selected.y==w and selected.map==r[6])
    local wrong={unpack(r)};wrong[5]=wrong[5]+12;closed(wrong,f)
    wrong={unpack(r)};wrong[8]=wrong[8]+1;closed(wrong,f)
    wrong={unpack(r)};wrong[4]=wrong[4]+.5;closed(wrong,f)
    assert(closed(r,f,"indoors")=="interior" and closed(r,f,"instance")=="interior")
    clientBuild="71037";closed(r,f);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards
    local tmp,h={},{}
    for a,b in pairs(old)do tmp[a]=b end
    for a,b in ipairs(old[1])do h[a]=b end
    h[#h+1]={f=="Alliance" and 2 or 1,-4790.9,-2355.5,-4789.9,-2354.9}
    tmp[1]=h;AT.NQTDB.FactionSettlementHazards=tmp
    closed(r,f); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("PASS three additional exact northbound rim starts on both renderers, six chart/faction combinations each")

local measuredSouth={
{"measured southbound center 4",1413,-4761.458333333332,-2353.125,86.28697204589844,1441,-4811.940298507463,-2352.2388059701493},
{"measured southbound center 5",1413,-4763.541666666668,-2353.125,86.21267700195312,1441,-4811.940298507463,-2352.2388059701493},
{"measured southbound center 6",1413,-4765.625,-2353.125,86.3807373046875,1441,-4811.940298507463,-2352.2388059701493}
}
local southYards={52.734666472419185,50.65133313908343,48.567999805751306}
local redSouth=os.getenv("NQT_RIM_SOUTH_PREPATCH")=="1"
for k,r in ipairs(measuredSouth) do
 for _,f in ipairs({"Alliance","Horde"}) do
  for _,v in ipairs({r[2],r[6],1414}) do
   vw=v
   local st,p,a,b=run(r,"outdoors",f)
   if redSouth then
    assert((st=="provider_missing" or st=="unreachable") and not p and a==0 and b==0)
   else
    assert(st=="routed" and p and a==52-k*2 and b==52-k*2 and not p.nearbyApproach,"unexpected southbound "..st.." draw counts "..a.."/"..b)
    assert(math.abs(p.yards-southYards[k])<.001,"expected independent signed southbound yards "..p.yards.."/"..southYards[k])
    local selected=AT.snapshot.selected
    local u,w=norm(r[6],r[7],r[8])
    assert(selected and selected.x==u and selected.y==w and selected.map==r[6])
    local wrong={unpack(r)};wrong[5]=wrong[5]+12;closed(wrong,f)
    wrong={unpack(r)};wrong[8]=wrong[8]+1;closed(wrong,f)
    wrong={unpack(r)};wrong[4]=wrong[4]+.5;closed(wrong,f)
    assert(closed(r,f,"indoors")=="interior" and closed(r,f,"instance")=="interior")
    clientBuild="71037";closed(r,f);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards
    local tmp,h={},{}
    for a,b in pairs(old)do tmp[a]=b end
    for a,b in ipairs(old[1])do h[a]=b end
    local k1,k2=-4778.125,-2353.125
    h[#h+1]={f=="Alliance" and 2 or 1,k1-.5,k2-.5,k1+.5,k2+.5}
    tmp[1]=h;AT.NQTDB.FactionSettlementHazards=tmp
    closed(r,f); AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print("PASS three additional exact southbound rim starts on both renderers, six chart/faction combinations each")

local nextGaps={
{"northbound center 7",1441,-4798.958333333332,-2353.125,111.87553405761719,1413,-4756.218905472637,-2352.2388059701493},
{"southbound center 7",1413,-4767.708333333332,-2353.125,86.89198303222656,1441,-4811.940298507463,-2352.2388059701493}
}
for _,r in ipairs(nextGaps) do
 for _,f in ipairs({"Alliance","Horde"}) do
  for _,v in ipairs({r[2],r[6],1414}) do
   vw=v
   local st,p,a,b=run(r,"outdoors",f)
   assert(st=="routed" and p and a==44 and b==44 and not p.nearbyApproach,r[1]..": "..st.." "..a.."/"..b)
   local u,w=norm(r[6],r[7],r[8])
   assert(AT.snapshot.selected.x==u and AT.snapshot.selected.y==w and AT.snapshot.selected.map==r[6])
   local wrong={unpack(r)};wrong[5]=wrong[5]+12;closed(wrong,f)
   wrong={unpack(r)};wrong[8]=wrong[8]+1;closed(wrong,f)
   wrong={unpack(r)};wrong[4]=wrong[4]+.5;closed(wrong,f)
   assert(closed(r,f,"indoors")=="interior" and closed(r,f,"instance")=="interior")
   clientBuild="71037";closed(r,f);clientBuild="71139"
   local old=AT.NQTDB.FactionSettlementHazards
   local tmp,blocked={},{}
   for k,v in pairs(old)do tmp[k]=v end
   for k,v in ipairs(old[1])do blocked[k]=v end
   blocked[#blocked+1]={f=="Alliance" and 2 or 1,-4790.9,-2355.5,-4789.9,-2354.9}
   tmp[1]=blocked;AT.NQTDB.FactionSettlementHazards=tmp
   closed(r,f);AT.NQTDB.FactionSettlementHazards=old
  end
 end
end
print("PASS twelve restored center-7 replays on both maps, exact pins and safety controls")

local corridor={
{"north center 8",1441,-4796.875,-2353.125,110.48234558105469,1413,-4756.218905472637,-2352.2388059701493,44.73665319810627,-4792.708333333332,-2353.125},
{"north center 9",1441,-4794.791666666668,-2353.125,108.9404296875,1413,-4756.218905472637,-2352.2388059701493,42.65331986477415,-4790.625,-2355.208333333332},
{"north center 10",1441,-4792.708333333332,-2353.125,106.89431762695312,1413,-4756.218905472637,-2352.2388059701493,40.56998653143839,-4788.541666666668,-2355.208333333332},
{"north center 11",1441,-4790.625,-2355.208333333332,103.7782974243164,1413,-4756.218905472637,-2352.2388059701493,37.62370827649616,-4786.458333333332,-2355.208333333332},
{"north center 12",1441,-4788.541666666668,-2355.208333333332,101.6330795288086,1413,-4756.218905472637,-2352.2388059701493,35.54037494316404,-4784.375,-2355.208333333332},
{"north center 13",1441,-4786.458333333332,-2355.208333333332,99.59554290771484,1413,-4756.218905472637,-2352.2388059701493,33.45704160982828,-4782.291666666668,-2355.208333333332},
{"north center 14",1441,-4784.375,-2355.208333333332,97.81877899169922,1413,-4756.218905472637,-2352.2388059701493,31.373708276496156,-4780.208333333332,-2355.208333333332},
{"south center 8",1413,-4769.791666666668,-2353.125,87.5586929321289,1441,-4811.940298507463,-2352.2388059701493,44.40133313908343,-4773.958333333332,-2353.125},
{"south center 9",1413,-4771.875,-2353.125,88.90406036376953,1441,-4811.940298507463,-2352.2388059701493,42.317999805751306,-4776.041666666668,-2353.125},
{"south center 10",1413,-4773.958333333332,-2353.125,90.67789459228516,1441,-4811.940298507463,-2352.2388059701493,40.234666472419185,-4778.125,-2353.125},
{"south center 11",1413,-4776.041666666668,-2353.125,92.36624908447266,1441,-4811.940298507463,-2352.2388059701493,38.15133313908343,-4780.208333333332,-2353.125},
{"south center 12",1413,-4778.125,-2353.125,94.24807739257812,1441,-4811.940298507463,-2352.2388059701493,36.067999805751306,-4782.291666666668,-2353.125},
{"south center 13",1413,-4780.208333333332,-2353.125,95.58981323242188,1441,-4811.940298507463,-2352.2388059701493,33.984666472419185,-4784.375,-2353.125},
{"south center 14",1413,-4782.291666666668,-2353.125,97.0919418334961,1441,-4811.940298507463,-2352.2388059701493,31.901333139083427,-4786.458333333332,-2355.208333333332}
}

local redContinuation=os.getenv("NQT_RIM_CONTINUATION_BASE")=="1"
for _,r in ipairs(corridor) do
 for _,f in ipairs({"Alliance","Horde"}) do
  for _,v in ipairs({r[2],r[6],1414}) do
   vw=v
   local st,p,a,b=run(r,"outdoors",f)
   if redContinuation then
    assert((st=="unreachable" or st=="provider_missing") and not p and a==0 and b==0,r[1].." unexpectedly draws "..st)
   else
    assert(st=="routed" and p and a>0 and b>0 and not p.nearbyApproach,r[1].." candidate "..st.." "..a.."/"..b)
    assert(math.abs(p.yards-r[9])<.002,r[1].." route not equal to exact remaining dry path "..p.yards.."/"..r[9])
    local u,w=norm(r[6],r[7],r[8])
    assert(AT.snapshot.selected.x==u and AT.snapshot.selected.y==w and AT.snapshot.selected.map==r[6])
    local wrong={unpack(r)};wrong[5]=wrong[5]+12;closed(wrong,f)
    wrong={unpack(r)};wrong[8]=wrong[8]+1;closed(wrong,f)
    wrong={unpack(r)};wrong[4]=wrong[4]+.5;closed(wrong,f)
    assert(closed(r,f,"indoors")=="interior" and closed(r,f,"instance")=="interior")
    clientBuild="71037";closed(r,f);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards
    local tmp,blocked={},{}
    for k,v in pairs(old)do tmp[k]=v end
    for k,v in ipairs(old[1])do blocked[k]=v end
    blocked[#blocked+1]={f=="Alliance" and 2 or 1,r[10]-.5,r[11]-.5,r[10]+.5,r[11]+.5}
    tmp[1]=blocked;AT.NQTDB.FactionSettlementHazards=tmp
    closed(r,f);AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
print(redContinuation and "PASS exact staged 1.5.908 reproduces all 84 gaps" or "PASS fourteen dry starts through 84 replays per renderer, exact lengths and waypoint/floor/build/faction guards")
