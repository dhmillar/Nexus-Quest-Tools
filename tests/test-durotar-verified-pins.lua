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
 [1411]={1411,1,3,1414,-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297},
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
{"ash10947-0-out",1411,-1428.8557213930349,-3188.0597014925374,132,1411,-1397.0149253731342,-3172.139303482587},
{"ash10947-0-back",1411,-1397.0149253731342,-3172.139303482587,108,1411,-1428.8557213930349,-3188.0597014925374},
{"ash10947-1-out",1411,-1436.81592039801,-3164.179104477612,134,1411,-1397.0149253731342,-3172.139303482587},
{"ash10947-1-back",1411,-1397.0149253731342,-3172.139303482587,108,1411,-1436.81592039801,-3164.179104477612},
{"ash10947-2-out",1411,-1333.3333333333333,-3203.9800995024875,140,1411,-1301.4925373134329,-3180.0995024875624},
{"ash10947-2-back",1411,-1301.4925373134329,-3180.0995024875624,112,1411,-1333.3333333333333,-3203.9800995024875},
{"ash11025-0-out",1411,-1309.452736318408,-3259.7014925373137,104,1411,-1301.4925373134329,-3251.741293532338},
{"ash11025-0-back",1411,-1301.4925373134329,-3251.741293532338,98,1411,-1309.452736318408,-3259.7014925373137},
{"ash11025-1-out",1411,-1309.452736318408,-3267.6616915422887,106,1411,-1301.4925373134329,-3259.7014925373137},
{"ash11025-1-back",1411,-1301.4925373134329,-3259.7014925373137,98,1411,-1309.452736318408,-3267.6616915422887},
{"ash11025-2-out",1411,-1309.452736318408,-3259.7014925373137,104,1411,-1293.5323383084578,-3251.741293532338},
{"ash11025-2-back",1411,-1293.5323383084578,-3251.741293532338,96,1411,-1309.452736318408,-3259.7014925373137},
{"ash11796-0-out",1411,-545.273631840796,-3291.542288557214,138,1411,-497.5124378109453,-3307.4626865671644},
{"ash11796-0-back",1411,-497.5124378109453,-3307.4626865671644,122,1411,-545.273631840796,-3291.542288557214},
{"ash11796-1-out",1411,-585.0746268656717,-3227.860696517413,130,1411,-577.1144278606965,-3267.6616915422887},
{"ash11796-1-back",1411,-577.1144278606965,-3267.6616915422887,104,1411,-585.0746268656717,-3227.860696517413},
{"ash11796-2-out",1411,-585.0746268656717,-3227.860696517413,130,1411,-585.0746268656717,-3267.6616915422887},
{"ash11796-2-back",1411,-585.0746268656717,-3267.6616915422887,102,1411,-585.0746268656717,-3227.860696517413},
{"ash11938-0-out",1411,-457.71144278606965,-3657.7114427860697,68,1411,-449.75124378109456,-3689.5522388059703},
{"ash11938-0-back",1411,-449.75124378109456,-3689.5522388059703,48,1411,-457.71144278606965,-3657.7114427860697},
{"ash11938-1-out",1411,-457.71144278606965,-3657.7114427860697,68,1411,-457.71144278606965,-3689.5522388059703},
{"ash11938-1-back",1411,-457.71144278606965,-3689.5522388059703,46,1411,-457.71144278606965,-3657.7114427860697},
{"ash11938-2-out",1411,-433.8308457711443,-3665.6716417910447,74,1411,-441.7910447761194,-3633.830845771144},
{"ash11938-2-back",1411,-441.7910447761194,-3633.830845771144,98,1411,-433.8308457711443,-3665.6716417910447},
{"ash12131-0-out",1411,-274.6268656716418,-3609.950248756219,48,1411,-258.70646766169153,-3625.870646766169},
{"ash12131-0-back",1411,-258.70646766169153,-3625.870646766169,34,1411,-274.6268656716418,-3609.950248756219},
{"ash12131-1-out",1411,-306.4676616915423,-3625.870646766169,52,1411,-290.547263681592,-3641.7910447761196},
{"ash12131-1-back",1411,-290.547263681592,-3641.7910447761196,38,1411,-306.4676616915423,-3625.870646766169},
{"ash12131-2-out",1411,-282.58706467661693,-3617.910447761194,50,1411,-290.547263681592,-3641.7910447761196},
{"ash12131-2-back",1411,-290.547263681592,-3641.7910447761196,38,1411,-282.58706467661693,-3617.910447761194},
{"ash12932-0-out",1411,274.6268656716418,-3395.0248756218907,48,1411,266.6666666666667,-3402.9850746268658},
{"ash12932-0-back",1411,266.6666666666667,-3402.9850746268658,42,1411,274.6268656716418,-3395.0248756218907},
{"ash12932-1-out",1411,274.6268656716418,-3402.9850746268658,48,1411,266.6666666666667,-3395.0248756218907},
{"ash12932-1-back",1411,266.6666666666667,-3395.0248756218907,42,1411,274.6268656716418,-3402.9850746268658},
{"ash12932-2-out",1411,274.6268656716418,-3395.0248756218907,48,1411,266.6666666666667,-3379.10447761194},
{"ash12932-2-back",1411,266.6666666666667,-3379.10447761194,44,1411,274.6268656716418,-3395.0248756218907},
{"ash13179-0-out",1411,497.5124378109453,-3283.582089552239,136,1411,457.71144278606965,-3259.7014925373137},
{"ash13179-0-back",1411,457.71144278606965,-3259.7014925373137,104,1411,497.5124378109453,-3283.582089552239},
{"ash13179-1-out",1411,513.4328358208955,-3275.621890547264,134,1411,497.5124378109453,-3227.860696517413},
{"ash13179-1-back",1411,497.5124378109453,-3227.860696517413,102,1411,513.4328358208955,-3275.621890547264},
{"ash13179-2-out",1411,497.5124378109453,-3283.582089552239,136,1411,449.75124378109456,-3275.621890547264},
{"ash13179-2-back",1411,449.75124378109456,-3275.621890547264,100,1411,497.5124378109453,-3283.582089552239},
{"ash13262-0-out",1411,688.5572139303483,-3466.666666666667,130,1411,712.4378109452737,-3474.626865671642},
{"ash13262-0-back",1411,712.4378109452737,-3474.626865671642,112,1411,688.5572139303483,-3466.666666666667},
{"ash13262-1-out",1411,696.5174129353234,-3458.7064676616915,130,1411,720.3980099502488,-3482.587064676617},
{"ash13262-1-back",1411,720.3980099502488,-3482.587064676617,110,1411,696.5174129353234,-3458.7064676616915},
{"ash13262-2-out",1411,688.5572139303483,-3466.666666666667,130,1411,720.3980099502488,-3482.587064676617},
{"ash13262-2-back",1411,720.3980099502488,-3482.587064676617,110,1411,688.5572139303483,-3466.666666666667}
}
local expected={["ash10947-0"]=46.650301179388,["ash10947-1"]=70.076060241607,["ash11025-1"]=12.432438570398,["ash11796-1"]=245.83105293712,["ash11796-2"]=242.93175012523,["ash11938-1"]=121.95444620284,["ash12131-0"]=79.96246856588,["ash12932-2"]=24.339661770108,["ash13179-0"]=213.65579604718,["ash13179-2"]=195.12311263016,["ash13262-0"]=39.012775916728,["ash13262-1"]=39.943632920556,["ash13262-2"]=50.286480488542}
local active=0
for _,r in ipairs(fixtures) do
 for _,faction in ipairs({"Alliance","Horde"})do
  local status,path,a,b=run(r,"outdoors",faction)
  local prefix=r[1]:match("^(ash%d+%-%d)")
  local yards=expected[prefix]
  local installed=false
  for _,c in ipairs(AT.NQTDB.MapPinDryLinks[1].rows)do
    if c[11] and c[11][1]==1411 and c[7] and c[7][1]==tonumber(prefix:match('ash(%d+)')) and c[7][2]==5422 then installed=true end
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
   local coords; for _,c in ipairs(AT.NQTDB.MapPinDryLinks[1].rows) do if c[11] and c[11][1]==1411 and c[7][1]==tonumber(prefix:match('ash(%d+)')) then local n=c[11][2][1]; if n[1]==r[3] and n[2]==r[4] and n[3]==r[7] and n[4]==r[8] or n[1]==r[7] and n[2]==r[8] and n[3]==r[3] and n[4]==r[4] then coords=c[5];break end end end; local waypoint=assert(coords)[math.floor(#coords/2)]
   local bx,by=waypoint[1],waypoint[2]
   local blocked=faction=="Alliance" and 2 or 1
   layer[#layer+1]={blocked,bx-.4,by-.4,bx+.4,by+.4};hazards[1]=layer;AT.NQTDB.FactionSettlementHazards=hazards
   _,p,ma,wo=run(r,"outdoors",faction);assert(not p and ma==0 and wo==0,"opposing settlement crossed")
   AT.NQTDB.FactionSettlementHazards=old
   local wc={unpack(r)};wc[6]=1414
   _,p,ma,wo=run(wc,"outdoors",faction); assert(not p and ma==0 and wo==0,"cross-surface pin unexpectedly admitted")
   wc={unpack(r)};wc[2]=1414
   _,p,ma,wo=run(wc,"outdoors",faction); assert(not p and ma==0 and wo==0,"cross-surface origin unexpectedly admitted")
   local domain=AT.NQTDB.MapPinDryLinks[1]
   assert(domain.charts[1411],"existing chart membership changed")
   local scope
   for _,c in ipairs(domain.rows)do
    if c[11] and c[11][1]==1411 and c[5]==coords then scope=c[11];break end
   end
   assert(scope and scope[3]=="same-chart-witness")
   local saved=scope[2]; scope[2]={}
   _,p,ma,wo=run(r,"outdoors",faction);assert(not p and ma==0 and wo==0,"unscoped row admitted")
   scope[2]=saved
   active=active+1
  else
   assert(not path and a==0 and b==0,r[1].." controls must remain blank")
  end
 end
end
assert(active==52 or active==0)
print("PASS exact Durotar reciprocal pin matrix, successes="..active)









