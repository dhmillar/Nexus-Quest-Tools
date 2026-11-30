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
 [1418]={1418,0,3,1415,-7547.9165039062,-4566.6665039062,-5889.5830078125,-2079.1665039062},
 [1440]={1440,1,3,1414,829.16662597656,-4066.6665039062,4672.9165039062,1699.9998779297,718,0.3057299610852244},
 [1445]={1445,1,3,1414,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484,246,0.28330640894539805},
 [1442]={1442,1,3,1414,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531,727,0.2689499887855783},
 [1445]={1445,1,3,1414,-5533.3330078125,-6225.0,-2033.3332519531,-974.99993896484,246,0.28330640894539805},
 [1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121,1639,0.3718568312733518},
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828,254,0.20980271784970964},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656,975,0.20829408287375095},
 [1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766,1055,0.1857263344630187},
 [1429]={1429,0,3,1415,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766,1304,0.201169361076995},
 [1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828,737,0.163304284595139},
 [1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531,3203,0.34466993840724724},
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
{"ash6736-0-out",1418,-7184.07960199005,-3140.2985074626868,280,1418,-7176.119402985075,-3108.457711442786},
{"ash6736-0-back",1418,-7176.119402985075,-3108.457711442786,276,1418,-7184.07960199005,-3140.2985074626868},
{"ash6736-1-out",1418,-7184.07960199005,-3140.2985074626868,280,1418,-7168.1592039801,-3116.417910447761},
{"ash6736-1-back",1418,-7168.1592039801,-3116.417910447761,270,1418,-7184.07960199005,-3140.2985074626868},
{"ash6736-2-out",1418,-7184.07960199005,-3140.2985074626868,280,1418,-7168.1592039801,-3108.457711442786},
{"ash6736-2-back",1418,-7168.1592039801,-3108.457711442786,270,1418,-7184.07960199005,-3140.2985074626868},
{"ash6774-0-out",1418,-7255.721393034826,-2304.4776119402986,258,1418,-7231.840796019901,-2304.4776119402986},
{"ash6774-0-back",1418,-7231.840796019901,-2304.4776119402986,246,1418,-7255.721393034826,-2304.4776119402986},
{"ash6774-1-out",1418,-7263.681592039801,-2312.4378109452737,260,1418,-7247.761194029851,-2328.3582089552237},
{"ash6774-1-back",1418,-7247.761194029851,-2328.3582089552237,246,1418,-7263.681592039801,-2312.4378109452737},
{"ash6774-2-out",1418,-7263.681592039801,-2320.3980099502487,262,1418,-7247.761194029851,-2336.3184079601992},
{"ash6774-2-back",1418,-7247.761194029851,-2336.3184079601992,248,1418,-7263.681592039801,-2320.3980099502487},
{"ash7112-0-out",1418,-7112.437810945274,-3617.910447761194,258,1418,-7104.477611940299,-3601.990049751244},
{"ash7112-0-back",1418,-7104.477611940299,-3601.990049751244,248,1418,-7112.437810945274,-3617.910447761194},
{"ash7112-1-out",1418,-7112.437810945274,-3617.910447761194,258,1418,-7096.517412935324,-3609.950248756219},
{"ash7112-1-back",1418,-7096.517412935324,-3609.950248756219,246,1418,-7112.437810945274,-3617.910447761194},
{"ash7112-2-out",1418,-7112.437810945274,-3617.910447761194,258,1418,-7096.517412935324,-3601.990049751244},
{"ash7112-2-back",1418,-7096.517412935324,-3601.990049751244,246,1418,-7112.437810945274,-3617.910447761194},
{"ash7237-0-out",1418,-6969.154228855721,-3896.5174129353236,274,1418,-6961.194029850746,-3904.4776119402986},
{"ash7237-0-back",1418,-6961.194029850746,-3904.4776119402986,268,1418,-6969.154228855721,-3896.5174129353236},
{"ash7237-1-out",1418,-6961.194029850746,-3896.5174129353236,274,1418,-6969.154228855721,-3904.4776119402986},
{"ash7237-1-back",1418,-6969.154228855721,-3904.4776119402986,268,1418,-6961.194029850746,-3896.5174129353236},
{"ash7237-2-out",1418,-6961.194029850746,-3896.5174129353236,274,1418,-6953.233830845771,-3904.4776119402986},
{"ash7237-2-back",1418,-6953.233830845771,-3904.4776119402986,268,1418,-6961.194029850746,-3896.5174129353236},
{"ash7368-0-out",1418,-6881.592039800995,-4135.3233830845775,280,1418,-6857.71144278607,-4135.3233830845775},
{"ash7368-0-back",1418,-6857.71144278607,-4135.3233830845775,268,1418,-6881.592039800995,-4135.3233830845775},
{"ash7368-1-out",1418,-6881.592039800995,-4119.402985074627,282,1418,-6865.671641791045,-4103.482587064676},
{"ash7368-1-back",1418,-6865.671641791045,-4103.482587064676,268,1418,-6881.592039800995,-4119.402985074627},
{"ash7368-2-out",1418,-6881.592039800995,-4135.3233830845775,280,1418,-6857.71144278607,-4127.363184079602},
{"ash7368-2-back",1418,-6857.71144278607,-4127.363184079602,268,1418,-6881.592039800995,-4135.3233830845775}
}
local expected={["ash6736-0"]=37.283037032943,["ash6736-1"]=34.476375724586,["ash6736-2"]=40.836347103886,["ash6774-0"]=98.028984477093,["ash6774-1"]=58.303845541288,["ash7112-0"]=69.012078173596,["ash7112-1"]=56.707057639039,["ash7112-2"]=65.376615819838,["ash7237-0"]=13.29305196721,["ash7237-1"]=13.199456362601,["ash7237-2"]=12.968556998475,["ash7368-0"]=28.941541194899,["ash7368-1"]=64.671963336825,["ash7368-2"]=31.363057592201}
local active=0
for _,r in ipairs(fixtures) do
 for _,faction in ipairs({"Alliance","Horde"})do
  local status,path,a,b=run(r,"outdoors",faction)
  local prefix=r[1]:match("^(ash%d+%-%d)")
  local yards=expected[prefix]
  local installed=false
  for _,c in ipairs(AT.NQTDB.MapPinDryLinks[0].rows)do
    if c[11] and c[11][1]==1418 and c[7] and c[7][1]==tonumber(prefix:match('ash(%d+)')) and c[7][2]==23 then installed=true end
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
   for k,v in ipairs(old[0])do layer[k]=v end
   local coords; for _,c in ipairs(AT.NQTDB.MapPinDryLinks[0].rows) do if c[11] and c[11][1]==1418 and c[7][1]==tonumber(prefix:match('ash(%d+)')) then local n=c[11][2][1]; if n[1]==r[3] and n[2]==r[4] and n[3]==r[7] and n[4]==r[8] or n[1]==r[7] and n[2]==r[8] and n[3]==r[3] and n[4]==r[4] then coords=c[5];break end end end; local waypoint=assert(coords)[math.floor(#coords/2)]
   local bx,by=waypoint[1],waypoint[2]
   local blocked=faction=="Alliance" and 2 or 1
   layer[#layer+1]={blocked,bx-.4,by-.4,bx+.4,by+.4};hazards[0]=layer;AT.NQTDB.FactionSettlementHazards=hazards
   _,p,ma,wo=run(r,"outdoors",faction);assert(not p and ma==0 and wo==0,"opposing settlement crossed")
   AT.NQTDB.FactionSettlementHazards=old
   local wc={unpack(r)};wc[6]=1415
   _,p,ma,wo=run(wc,"outdoors",faction); assert(not p and ma==0 and wo==0,"cross-surface pin unexpectedly admitted")
   wc={unpack(r)};wc[2]=1415
   _,p,ma,wo=run(wc,"outdoors",faction); assert(not p and ma==0 and wo==0,"cross-surface origin unexpectedly admitted")
   local domain=AT.NQTDB.MapPinDryLinks[0]
   assert(not domain.charts[1418],"broad unlisted chart enabled")
   local scope
   for _,c in ipairs(domain.rows)do
    if c[11] and c[11][1]==1418 and c[5]==coords then scope=c[11];break end
   end
   assert(scope and scope[3]=="same-chart-witness")
   scope[3]=nil
   _,p,ma,wo=run(r,"outdoors",faction);assert(not p and ma==0 and wo==0,"unscoped row admitted")
   scope[3]="same-chart-witness"
   active=active+1
  else
   assert(not path and a==0 and b==0,r[1].." controls must remain blank")
  end
 end
end
assert(active==(os.getenv("NQT_586_BEFORE")=="1" and 0 or 56))
print("PASS exact Badlands reciprocal pin matrix, successes="..active)
