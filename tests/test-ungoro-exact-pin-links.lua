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
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828,254,0.20980271784970964},
 [1442]={1442,1,3,1414,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531,727,0.2689499887855783},
 [1445]={1445,1,3,1414,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484,246,0.28330640894539805},
 [1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121,1639,0.3718568312733518},
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828,254,0.20980271784970964},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656,975,0.20829408287375095},
 [1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766,1055,0.1857263344630187},
 [1429]={1429,0,3,1415,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766,1304,0.201169361076995},
 [1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828,737,0.163304284595139},
 [1434]={1434,0,3,1415,-12211.916015625,-4160.4165039062,-11168.75,2220.8332519531,3203,0.34466993840724724},
 [1443]={1443,1,3,1414,-2545.8332519531,-262.5,452.08331298828,4233.3330078125,386,0.25351075803812434},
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

local fixtures={
 {"ash2977-0-out",1449,-7629.850746268657,-2248.756218905473,-254,1449,-7637.810945273632,-2240.7960199004974},
 {"ash2977-0-back",1449,-7637.810945273632,-2240.7960199004974,-262,1449,-7629.850746268657,-2248.756218905473},
 {"ash2977-1-out",1449,-7637.810945273632,-2248.756218905473,-256,1449,-7637.810945273632,-2232.8358208955224},
 {"ash2977-1-back",1449,-7637.810945273632,-2232.8358208955224,-264,1449,-7637.810945273632,-2248.756218905473},
 {"ash2977-2-out",1449,-7621.890547263682,-2248.756218905473,-254,1449,-7637.810945273632,-2240.7960199004974},
 {"ash2977-2-back",1449,-7637.810945273632,-2240.7960199004974,-262,1449,-7621.890547263682,-2248.756218905473},
 {"ash2977-3-out",1449,-7629.850746268657,-2248.756218905473,-254,1449,-7637.810945273632,-2232.8358208955224},
 {"ash2977-3-back",1449,-7637.810945273632,-2232.8358208955224,-264,1449,-7629.850746268657,-2248.756218905473},
}
local expected={["ash2977-0"]=14.166722873756,["ash2977-2"]=22.292013843726}
local active=0
for _,r in ipairs(fixtures) do
 for _,faction in ipairs({"Alliance","Horde"})do
  local status,path,a,b=run(r,"outdoors",faction)
  local prefix=r[1]:match("^(ash2977%-%d)")
  local yards=expected[prefix]
  local installed=false
  for _,c in ipairs(AT.NQTDB.MapPinDryLinks[1].rows)do
    if c[11] and c[11][1]==1449 and c[7] and c[7][1]==2977 and c[7][2]==2211 then installed=true end
  end
  if yards and installed then
   assert(status=="routed" and path and not path.nearbyApproach and a>0 and b>0 and math.abs(path.yards-yards)<.001,r[1])
   local u,v=norm(r[6],r[7],r[8]); local sel=AT.snapshot.selected
   assert(sel.map==r[6] and sel.x==u and sel.y==v)
   local shift={unpack(r)};shift[8]=r[8]+1
   local _,p,ma,wo=run(shift,"outdoors",faction);assert(not p and ma==0 and wo==0,"off witness pin was routed")
   local floor={unpack(r)};floor[5]=floor[5]+12
   _,p,ma,wo=run(floor,"outdoors",faction);assert(not p and ma==0 and wo==0,"wrong floor pin was routed")
   assert(run(r,"instance",faction)=="interior")
   clientBuild="71037"; _,p,ma,wo=run(r,"outdoors",faction); assert(not p and ma==0 and wo==0,"wrong build allowed"); clientBuild="71139"
   local old=AT.NQTDB.FactionSettlementHazards; local hazards,layer={},{}
   for k,v in pairs(old)do hazards[k]=v end
   for k,v in ipairs(old[1])do layer[k]=v end
   local coords; for _,c in ipairs(AT.NQTDB.MapPinDryLinks[1].rows) do if c[11] and c[11][1]==1449 and c[7][1]==2977 then local n=c[11][2][1]; if n[1]==r[3] and n[3]==r[7] and n[4]==r[8] or n[1]==r[7] and n[3]==r[3] and n[4]==r[4] then coords=c[5];break end end end; local waypoint=assert(coords)[math.floor(#coords/2)]
   local bx,by=waypoint[1],waypoint[2]
   local blocked=faction=="Alliance" and 2 or 1
   layer[#layer+1]={blocked,bx-.4,by-.4,bx+.4,by+.4};hazards[1]=layer;AT.NQTDB.FactionSettlementHazards=hazards
   _,p,ma,wo=run(r,"outdoors",faction);assert(not p and ma==0 and wo==0,"opposing settlement crossed")
   AT.NQTDB.FactionSettlementHazards=old
   active=active+1
  else
   assert(not path and a==0 and b==0,r[1].." controls must remain blank")
  end
 end
end
assert(active==(os.getenv("NQT_562_BEFORE")=="1" and 0 or 8))
print("PASS exact UnGoro reciprocal 2977 pin matrix, successes="..active)

local cases={
 {{"2895-2897",1449,-7693.532338308458,-330.3482587064677,-188,1449,-7725.373134328358,-354.228855721393},{"2897-2895",1449,-7725.373134328358,-354.228855721393,-176,1449,-7693.532338308458,-330.3482587064677},58.333333333333336,{-7707.291666666668,-344.7916666666679}},
 {{"3611-3829",1449,-6738.308457711443,-2360.1990049751244,-182,1449,-6738.308457711443,-2376.119402985075},{"3829-3611",1449,-6738.308457711443,-2376.119402985075,-170,1449,-6738.308457711443,-2360.1990049751244},20.833333333333336,{-6736.458333333332,-2367.708333333332}},
 {{"3611-3922",1449,-6706.467661691542,-2336.3184079601992,-188,1449,-6674.626865671642,-2312.4378109452737},{"3922-3611",1449,-6674.626865671642,-2312.4378109452737,-176,1449,-6706.467661691542,-2336.3184079601992},62.50000000000001,{-6690.625,-2321.875}},
}
local expectations=os.getenv("NQT_596_UNGORO_BEFORE")=="1" and "stock" or "passes"
local restored=0
for _,c in ipairs(cases) do
 for _,r in ipairs({c[1],c[2]}) do
  for _,faction in ipairs({"Alliance","Horde"})do
   local status,path,a,b,cycles=run(r,"outdoors",faction)
   print(("pair=%s faction=%s outcome=%s distance=%s lines=%d/%d work=%d"):format(r[1],faction,status or "nil",path and ("%.8f"):format(path.yards) or "-",a,b,cycles))
   if expectations=="passes" then
    assert(status=="routed" and path and not path.nearbyApproach and a>0 and b>0 and math.abs(path.yards-c[3])<=4.6,r[1])
    local u,v=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected and selected.map==r[6] and selected.x==u and selected.y==v)
    local shift={unpack(r)};shift[8]=r[8]+.10 -- same coarse cell, outside exact point scope
    local _,p,mi,wm=run(shift,"outdoors",faction);assert(not p and mi==0 and wm==0,"adjacent unwitnessed pin was routed")
    local badFloor={unpack(r)};badFloor[5]=r[5]+12
    _,p,mi,wm=run(badFloor,"outdoors",faction);assert(not p and mi==0 and wm==0,"wrong height was routed")
    assert(run(r,"instance",faction)=="interior" and run(r,"indoors",faction)=="interior")
    clientBuild="71037"
    _,p,mi,wm=run(r,"outdoors",faction);assert(not p and mi==0 and wm==0,"wrong build was routed")
    clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local hazard,rows={},{}
    for k,v in pairs(old)do hazard[k]=v end
    for k,v in ipairs(old[1])do rows[k]=v end
    local x,y=unpack(c[4])
    rows[#rows+1]={faction=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    hazard[1]=rows;AT.NQTDB.FactionSettlementHazards=hazard
    _,p,mi,wm=run(r,"outdoors",faction);assert(not p and mi==0 and wm==0,"hostile segment was routed")
    AT.NQTDB.FactionSettlementHazards=old
    restored=restored+1
   elseif expectations=="stock" then
    assert(not path and a==0 and b==0,"stock already had exact route")
   end
  end
 end
end
if expectations=="passes" then assert(restored==12) end
print("PASS Un'Goro reciprocal native-pin crossings and negatives="..restored)

local extraPairs={{{"1348-1031-out",1446,-9357.213930348258,-2025.870646766169,145.34666442871094,1446,-9317.412935323384,-2025.870646766169},{"1348-1031-back",1446,-9317.412935323384,-2025.870646766169,130.9329376220703,1446,-9357.213930348258,-2025.870646766169},90.11252401,{-9334.375,-2048.958333333332},{1348,1031}},{{"1497-979-out",1446,-9213.930348258707,-4286.567164179105,55.619773864746094,1446,-9237.810945273632,-4246.766169154229},{"1497-979-back",1446,-9237.810945273632,-4246.766169154229,29.00815200805664,1446,-9213.930348258707,-4286.567164179105},65.725745141,{-9221.875,-4261.458333333332},{1497,979}},{{"1700-979-out",1446,-8959.203980099503,-2025.870646766169,32.29900360107422,1446,-8959.203980099503,-2057.7114427860697},{"1700-979-back",1446,-8959.203980099503,-2057.7114427860697,21.00403594970703,1446,-8959.203980099503,-2025.870646766169},56.945135396,{-8946.875,-2042.7083333333321},{1700,979}},{{"2891-2893-out",1449,-7725.373134328358,-2312.4378109452737,-174.95425415039062,1449,-7677.611940298508,-2352.2388059701493},{"2891-2893-back",1449,-7677.611940298508,-2352.2388059701493,-186.72415161132812,1449,-7725.373134328358,-2312.4378109452737},91.793210674,{-7701.041666666668,-2332.291666666668},{2891,2893}}}
local stock=os.getenv("NQT_602_PIN_POCKETS_BEFORE")=="1"
local changes=0
for _,case in ipairs(extraPairs)do
 for _,r in ipairs({case[1],case[2]})do
  for _,f in ipairs({"Alliance","Horde"})do
   local status,path,mini,map,calls=run(r,"outdoors",f)
   print(("extra-pin %s %s %s %.9f %d %d %d"):format(r[1],f,tostring(status),path and path.yards or -1,mini,map,calls))
   if stock then assert(status=="unreachable" and not path and mini==0 and map==0,r[1].." had a route on the baseline")
   else
    assert(status=="routed" and path and not path.nearbyApproach and mini>0 and map>0 and calls<=3,r[1])
    assert(math.abs(path.yards-case[3])<.001,r[1].." walked outside the witnessed contour")
    local xu,yu=norm(r[6],r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==r[6] and selected.x==xu and selected.y==yu,"the requested pin did not remain exact")
    changes=changes+1
    local function blank(q,where)
     local s,p,m,w=run(q,where or "outdoors",f)
     assert(not p and m==0 and w==0,r[1].." incorrectly drew "..tostring(where or s))
     return s
    end
    local adjacent={unpack(r)};adjacent[8]=r[8]+.1
    blank(adjacent)
    local floor={unpack(r)};floor[5]=floor[5]+12
    blank(floor)
    assert(blank(r,"instance")=="interior" and blank(r,"indoors")=="interior")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local hazard,layer={},{}
    for k,v in pairs(old)do hazard[k]=v end
    for k,v in ipairs(old[1])do layer[k]=v end
    local px,py=unpack(case[4]);layer[#layer+1]={f=="Alliance" and 2 or 1,px-.25,py-.25,px+.25,py+.25}
    hazard[1]=layer;AT.NQTDB.FactionSettlementHazards=hazard
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
   end
  end
 end
end
assert(changes==(stock and 0 or 16))
print("PASS four exact dry pin pockets; both directions and factions, recovered="..changes)

-- Raw AreaIDs and archived positions independently bind the north Tanaris/Needles charts.
local northBorderCases={{{"tanaris-needles-3663-3715-out",1446,-6833.830845771145,-3538.3084577114428,127.51065063476562,1441,-6801.9900497512435,-3546.268656716418},{"tanaris-needles-3663-3715-back",1441,-6801.9900497512435,-3546.268656716418,99.03012084960938,1446,-6833.830845771145,-3538.3084577114428},{-6821.875,-3546.875},43.384336488128},{{"tanaris-needles-3650-979-out",1446,-6841.79104477612,-4143.2835820895525,47.04763412475586,1441,-6529.1,-3546},{"tanaris-needles-3650-979-back",1441,-6529.1,-3546,-58.74993896484375,1446,-6841.79104477612,-4143.2835820895525},{-6844.791666666668,-4157.291666666668},1216.5527845289},{{"tanaris-frontier-3663-3600-out",1446,-6849.751243781095,-3538.3084577114428,132.9158935546875,1446,-6881.592039800995,-3538.3084577114428},{"tanaris-frontier-3663-3600-back",1446,-6881.592039800995,-3538.3084577114428,136.55421447753906,1446,-6849.751243781095,-3538.3084577114428},{-6865.625,-3536.458333333332},39.063966115125},{{"needles-slope-3766-3715-out",1441,-6778.109452736318,-3466.666666666667,98.70291137695312,1441,-6770.149253731343,-3466.666666666667},{"needles-slope-3766-3715-back",1441,-6770.149253731343,-3466.666666666667,93.36338806152344,1441,-6778.109452736318,-3466.666666666667},{-6773.958333333332,-3467.708333333332},10.476450640463}}
local stock=os.getenv("NQT_608_NORTH_TANARIS_BEFORE")=="1"
local restored=0
for _,pair in ipairs(northBorderCases)do
 for _,r in ipairs({pair[1],pair[2]})do
  for _,f in ipairs({"Alliance","Horde"})do
   local s,p,mini,canvas,n=run(r,"outdoors",f)
   print(("seam %s %s %s %.9f %d %d %d"):format(r[1],f,tostring(s),p and p.yards or -1,mini,canvas,n))
   if stock then assert(s=="unreachable" and not p and mini==0 and canvas==0,r[1].." unpatched result changed")
   else
    assert(s=="routed" and p and not p.nearbyApproach and mini>0 and canvas>0 and n<=38,r[1])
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
    if r[2]==1446 and r[6]==1441 then
     local wrongMap={unpack(r)};wrongMap[6]=1446;blank(wrongMap)
    end
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[1] or {})do rows[k]=v end
    local bx,by=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,bx-.2,by-.2,bx+.2,by+.2}
    guards[1]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    restored=restored+1
   end
  end
 end
end
assert(restored==(stock and 0 or 16))
print("PASS exact Tanaris and Thousand Needles north-border/nearby dry pin recoveries="..restored)

-- The chart is independently bound to signed raw ADT areas 537, 540 and 1942.
local ungoroDryCases={
 {{"ungoro-2336-2274-out",1449,-8171.144278606966,-1389.0547263681592,-190.2578887939453,1449,-8202.985074626866,-1389.0547263681592},{"ungoro-2336-2274-back",1449,-8202.985074626866,-1389.0547263681592,-172.09915161132812,1449,-8171.144278606966,-1389.0547263681592},{-8188.541666666668,-1396.875},49.341316523},
 {{"ungoro-3582-2211-out",1449,-6921.393034825871,-1420.8955223880598,-272.1279296875,1449,-6929.353233830846,-1381.0945273631842},{"ungoro-3582-2211-back",1449,-6929.353233830846,-1381.0945273631842,-272.3324279785156,1449,-6921.393034825871,-1420.8955223880598},{-6921.875,-1396.875},60.656445025},
 {{"ungoro-2338-2275-out",1449,-8171.144278606966,-1190.0497512437812,-190.17153930664062,1449,-8202.985074626866,-1190.0497512437812},{"ungoro-2338-2275-back",1449,-8202.985074626866,-1190.0497512437812,-172.09922790527344,1449,-8171.144278606966,-1190.0497512437812},{-8188.541666666668,-1196.875},45.272003284},
 {{"ungoro-3443-2211-out",1449,-7112.437810945274,-1174.129353233831,-236.77914428710938,1449,-7080.5970149253735,-1182.089552238806},{"ungoro-3443-2211-back",1449,-7080.5970149253735,-1182.089552238806,-252.48367309570312,1449,-7112.437810945274,-1174.129353233831},{-7098.958333333332,-1182.2916666666679},41.015720049},
 {{"ungoro-2977-2211-out",1449,-7637.810945273632,-2248.756218905473,-255.2628936767578,1449,-7637.810945273632,-2240.7960199004974},{"ungoro-2977-2211-back",1449,-7637.810945273632,-2240.7960199004974,-261.2859191894531,1449,-7637.810945273632,-2248.756218905473},{-7638.541666666668,-2244.791666666668},9.841959187},
 {{"ungoro-3498-2211-out",1449,-7048.756218905472,-1333.3333333333333,-250.60609436035156,1449,-7048.756218905472,-1404.9751243781095},{"ungoro-3498-2211-back",1449,-7048.756218905472,-1404.9751243781095,-265.4474792480469,1449,-7048.756218905472,-1333.3333333333333},{-7040.625,-1365.625},97.203031333},
 {{"ungoro-2247-2211-out",1449,-8131.3432835820895,-1333.3333333333333,-229.15179443359375,1449,-8083.582089552239,-1341.2935323383085},{"ungoro-2247-2211-back",1449,-8083.582089552239,-1341.2935323383085,-268.95416259765625,1449,-8131.3432835820895,-1333.3333333333333},{-8111.458333333332,-1348.9583333333321},73.279187976},
}
local ungoroBefore=os.getenv("NQT_610_UNGORO_DRY_BEFORE")=="1"
local ungoroRestored=0
for _,pair in ipairs(ungoroDryCases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,f in ipairs({"Alliance","Horde"}) do
   local function blank(case,where)
    local why,path,mini,canvas=run(case,where or "outdoors",f)
    assert(not path and mini==0 and canvas==0,case[1].." unverified route rendered")
    return why
   end
   if ungoroBefore then assert(blank(r)=="unreachable",r[1].." unpatched result changed")
   else
    local why,path,mini,canvas,work=run(r,"outdoors",f)
    assert(why=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0 and work<=3,r[1])
    assert(math.abs(path.yards-pair[4])<.001,r[1].." did not follow measured path")
    local u,v=norm(1449,r[7],r[8]);local selected=AT.snapshot.selected
    assert(selected.map==1449 and selected.x==u and selected.y==v,"selected pin moved")
    local host=WorldMapFrame.GetMapID;WorldMapFrame.GetMapID=function()return 1449 end
    local status,localPath,localMini,zone=run(r,"outdoors",f)
    assert(status=="routed" and localPath and localMini>0 and zone>0,"must draw on active zone")
    WorldMapFrame.GetMapID=host
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1;blank(shifted)
    local raised={unpack(r)};raised[5]=raised[5]+12;blank(raised)
    local alias={unpack(r)};alias[2]=1446;alias[6]=1446;blank(alias)
    blank(r,"indoors");blank(r,"instance")
    clientBuild="71037";blank(r);clientBuild="71139"
    local old=AT.NQTDB.FactionSettlementHazards;local guards,rows={},{}
    for k,v in pairs(old)do guards[k]=v end
    for k,v in ipairs(old[1] or {})do rows[k]=v end
    local x,y=unpack(pair[3]);rows[#rows+1]={f=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
    guards[1]=rows;AT.NQTDB.FactionSettlementHazards=guards
    blank(r)
    AT.NQTDB.FactionSettlementHazards=old
    ungoroRestored=ungoroRestored+1
   end
  end
 end
end
assert(ungoroRestored==(ungoroBefore and 0 or 28))
print("PASS exact Un'Goro additional signed dry pins="..ungoroRestored)
