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
 [1435]={1435,0,3,1415,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062,256,0.1490375314811721},
 [1437]={1437,0,3,1415,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828,172,0.23318278913134166},
 [1435]={1435,0,3,1415,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062,256,0.1490375314811721},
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
 {"ash3026-0-out",1435,-10169.154228855721,-3076.6169154228855,20,1435,-10153.233830845771,-3060.6965174129355},
 {"ash3026-0-back",1435,-10153.233830845771,-3060.6965174129355,20,1435,-10169.154228855721,-3076.6169154228855},
 {"ash3026-1-out",1435,-10161.194029850747,-3164.179104477612,20,1435,-10161.194029850747,-3188.0597014925374},
 {"ash3026-1-back",1435,-10161.194029850747,-3188.0597014925374,20,1435,-10161.194029850747,-3164.179104477612},
 {"ash3026-2-out",1435,-10169.154228855721,-3076.6169154228855,20,1435,-10145.273631840797,-3068.6567164179105},
 {"ash3026-2-back",1435,-10145.273631840797,-3068.6567164179105,20,1435,-10169.154228855721,-3076.6169154228855},
 {"ash3026-3-out",1435,-10169.154228855721,-3164.179104477612,20,1435,-10161.194029850747,-3188.0597014925374},
 {"ash3026-3-back",1435,-10161.194029850747,-3188.0597014925374,20,1435,-10169.154228855721,-3164.179104477612},
 {"ash3068-0-out",1435,-10304.4776119403,-3442.7860696517414,20,1435,-10304.4776119403,-3418.905472636816},
 {"ash3068-0-back",1435,-10304.4776119403,-3418.905472636816,20,1435,-10304.4776119403,-3442.7860696517414},
 {"ash3068-1-out",1435,-10344.278606965174,-3442.7860696517414,20,1435,-10336.3184079602,-3418.905472636816},
 {"ash3068-1-back",1435,-10336.3184079602,-3418.905472636816,20,1435,-10344.278606965174,-3442.7860696517414},
 {"ash3068-2-out",1435,-10304.4776119403,-3442.7860696517414,20,1435,-10312.437810945274,-3418.905472636816},
 {"ash3068-2-back",1435,-10312.437810945274,-3418.905472636816,20,1435,-10304.4776119403,-3442.7860696517414},
 {"ash3068-3-out",1435,-10360.199004975124,-3538.3084577114428,20,1435,-10376.119402985074,-3562.1890547263683},
 {"ash3068-3-back",1435,-10376.119402985074,-3562.1890547263683,20,1435,-10360.199004975124,-3538.3084577114428},
 {"ash3143-0-out",1435,-10280.597014925374,-3315.4228855721394,20,1435,-10304.4776119403,-3315.4228855721394},
 {"ash3143-0-back",1435,-10304.4776119403,-3315.4228855721394,20,1435,-10280.597014925374,-3315.4228855721394},
 {"ash3143-1-out",1435,-10280.597014925374,-3307.4626865671644,20,1435,-10304.4776119403,-3307.4626865671644},
 {"ash3143-1-back",1435,-10304.4776119403,-3307.4626865671644,20,1435,-10280.597014925374,-3307.4626865671644},
 {"ash3143-2-out",1435,-10280.597014925374,-3315.4228855721394,20,1435,-10304.4776119403,-3323.3830845771145},
 {"ash3143-2-back",1435,-10304.4776119403,-3323.3830845771145,20,1435,-10280.597014925374,-3315.4228855721394},
 {"ash3143-3-out",1435,-10280.597014925374,-3315.4228855721394,20,1435,-10304.4776119403,-3307.4626865671644},
 {"ash3143-3-back",1435,-10304.4776119403,-3307.4626865671644,20,1435,-10280.597014925374,-3315.4228855721394},
 {"ash3211-0-out",1435,-10097.512437810945,-3546.268656716418,20,1435,-10097.512437810945,-3522.3880597014927},
 {"ash3211-0-back",1435,-10097.512437810945,-3522.3880597014927,20,1435,-10097.512437810945,-3546.268656716418},
 {"ash3211-1-out",1435,-10073.63184079602,-3578.1094527363184,20,1435,-10049.751243781095,-3570.1492537313434},
 {"ash3211-1-back",1435,-10049.751243781095,-3570.1492537313434,20,1435,-10073.63184079602,-3578.1094527363184},
 {"ash3211-2-out",1435,-10105.47263681592,-3546.268656716418,22,1435,-10097.512437810945,-3522.3880597014927},
 {"ash3211-2-back",1435,-10097.512437810945,-3522.3880597014927,20,1435,-10105.47263681592,-3546.268656716418},
 {"ash3211-3-out",1435,-10121.393034825871,-3538.3084577114428,20,1435,-10105.47263681592,-3514.4278606965177},
 {"ash3211-3-back",1435,-10105.47263681592,-3514.4278606965177,20,1435,-10121.393034825871,-3538.3084577114428},
}
local expected={["ash3026-2"]=62.992675459725,["ash3068-3"]=31.411441316279,["ash3211-0"]=32.590582114992,["ash3211-2"]=40.705598864933,["ash3211-3"]=56.428474281227}
local stock={
 ["ash3026-0"]=171.8822709716,["ash3026-1"]=272.63336350891,["ash3026-2"]=160.62484609598,["ash3026-3"]=275.93058937956,
 ["ash3068-0"]=99.4528531756,["ash3068-1"]=43.731460140775,["ash3068-2"]=91.492654170625,
 ["ash3068-3"]={Alliance=4637.2121367577,Horde=721.8112850164},
 ["ash3143-0"]=42.482090782394,["ash3143-1"]=42.482090782394,["ash3143-2"]=50.442289787369,["ash3143-3"]=34.521891777419}

local domain=AT.NQTDB.MapPinDryLinks[0]
local all,previous=domain.rows,{}
local function ours(r)
 return r[11] and r[11][1]==1435 and r[7] and r[7][2]==23
    and (r[7][1]==3026 or r[7][1]==3068 or r[7][1]==3211)
end
for _,r in ipairs(all)do if not ours(r) then previous[#previous+1]=r end end
local function lookup(f)
 for _,r in ipairs(all) do if ours(r) then
   local c=r[11][2][1]
   if c[1]==f[3] and c[2]==f[4] and c[3]==f[7] and c[4]==f[8]
      or c[1]==f[7] and c[2]==f[8] and c[3]==f[3] and c[4]==f[4] then return r end
 end end
end
local function signature(r,side)
 local s,p,a,b=run(r,"outdoors",side)
 local x={s,tostring(a),tostring(b),p and ("%0.10f"):format(p.yards) or "-"}
 if p then for _,q in ipairs(p.waypoints)do x[#x+1]=("%d:%0.13f:%0.13f"):format(q.map,q.x,q.y) end end
 return table.concat(x,":")
end
local function unchanged(r,side)
 local sig=signature(r,side);domain.rows=previous
 local old=signature(r,side);domain.rows=all
 assert(sig==old,r[1].." changed fallback geometry")
end
local active=0
for _,r in ipairs(fixtures) do for _,side in ipairs({"Alliance","Horde"})do
 local id=r[1]:match("^(ash%d+%-%d)");local row=lookup(r)
 local s,p,a,b=run(r,"outdoors",side)
 local old=stock[id]; if type(old)=="table" then old=old[side] end; local length=row and expected[id] or old
 if length then
  assert(s=="routed" and p and a>0 and b>0 and not p.nearbyApproach and math.abs(length-p.yards)<.001,r[1])
  local pin=AT.snapshot.selected;local u,v=norm(r[6],r[7],r[8])
  assert(pin.map==r[6] and pin.x==u and pin.y==v)
 else assert(not p and a==0 and b==0,r[1]) end
 if row and expected[id] then
  local shift={unpack(r)};shift[8]=shift[8]+1;unchanged(shift,side)
  local floor={unpack(r)};floor[5]=floor[5]+12;unchanged(floor,side)
  clientBuild="71037";unchanged(r,side);clientBuild="71139"
  assert(run(r,"instance",side)=="interior")
  local old=AT.NQTDB.FactionSettlementHazards;local hazards,layer={},{}
  for k,v in pairs(old)do hazards[k]=v end
  for k,v in ipairs(old[0])do layer[k]=v end
  local xy=row[5][math.floor(#row[5]/2)];local x,y=xy[1],xy[2]
  layer[#layer+1]={side=="Alliance" and 2 or 1,x-.4,y-.4,x+.4,y+.4};hazards[0]=layer;AT.NQTDB.FactionSettlementHazards=hazards
  unchanged(r,side);AT.NQTDB.FactionSettlementHazards=old
  active=active+1
 else unchanged(r,side) end
end end
assert(active==(os.getenv("NQT_572_BEFORE")=="1" and 0 or 20))
print("PASS exact Swamp separated pins: 12 new / 8 shorter when active; cases="..active)
