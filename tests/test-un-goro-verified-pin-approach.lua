-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local function mod(f)assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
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
 [1412]={1412,1,3,1414,-3835.416015625,-3675.0,266.666015625,2479.1669921875},
 [1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828},
 [1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},
 [1436]={1436,0,3,1415,-11733.333007812,-483.33331298828,-9400.0,3016.6665039062},
 [1441]={1441,1,3,1414,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},
 [1442]={1442,1,3,1414,-339.58331298828,-1637.4998779297,2916.6665039062,3245.8332519531},
 [1443]={1443,1,3,1414,-2545.8332519531,-262.5,452.08331298828,4233.3330078125},
 [1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121},
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},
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

local selected={
 {"odd-target-1-1",1446,-7670.38,-4685.119678553804,10.658,1449,-7199.506422558568,-2321.5865457275004},
 {"odd-target-2-2",1446,-8359.92,-3129.1697852203574,8.629,1449,-6402.279808496052,-1194.9366014831317},
 {"odd-target-3-0",1446,-7022.24,-3497.6297599609607,8.822,1449,-6157.339824658157,-1067.6566077819612},
 {"odd-target-3-1",1446,-7022.24,-3497.6297599609607,8.822,1449,-6143.526492236282,-1080.9766071227818},
 {"odd-target-3-2",1446,-7022.24,-3497.6297599609607,8.822,1449,-6145.253158789016,-1083.5666069946078},
}
local negative={
 {"odd-target-1-0",1446,-7670.38,-4685.119678553804,10.658,1449,-7409.666408691385,-2181.7265526488895},
 {"odd-target-1-2",1446,-7670.38,-4685.119678553804,10.658,1449,-7673.106391308578,-1799.8865715453794},
 {"odd-target-2-0",1446,-8359.92,-3129.1697852203574,8.629,1449,-7665.95305844725,-628.0966295348973},
 {"odd-target-2-1",1446,-8359.92,-3129.1697852203574,8.629,1449,-7707.393055712876,-585.9166316223001},
}
AT.InitQuestRoute()
for _,side in ipairs({"Alliance","Horde"})do
 for _,q in ipairs(selected)do
  local beforePin={q[6],q[7],q[8]}
  local state,path,mini,worldLines,work=run(q,"outdoors",side)
  assert(state=="routed" and path and path.nearbyApproach and work<300,q[1].." "..tostring(state))
  assert(mini>3 and worldLines>3,"draw verified standing approach on both actual map renderers")
  local u,v=norm(q[6],q[7],q[8])
  local pin=AT.snapshot.selected
  assert(pin.map==beforePin[1] and math.abs(pin.x-u)+math.abs(pin.y-v)<1e-10,"must preserve exact originally clicked pin")
  local gamePin=C_Map.GetUserWaypoint()
  assert(gamePin.uiMapID==beforePin[1]);local X,Y=gamePin.position:GetXY()
  assert(X==u and Y==v)
  local p=path.waypoints[#path.waypoints]
  local _,line=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y));local A,B=line:GetXY()
  local d=math.sqrt((A-q[7])^2+(B-q[8])^2)
  assert(d>2 and d<=16,"end on distinct verified ordinary dry stand within the existing arrival range")
  assert(not AT.WaypointArrivalReached(pin,16),"do not clear the selected pin just because the route has an approach")
 end
 for _,q in ipairs(negative)do
  local state,path,mini,worldLines=run(q,"outdoors",side)
  assert((state=="offmesh" or state=="unreachable") and not path and mini==0 and worldLines==0,
   "no geometry for unproven, stacked, or wet destinations")
 end
end
local tableSaved=AT.NQTDB.MapPinApproachWitnesses
AT.NQTDB.MapPinApproachWitnesses=nil
local state,path,mini,worldLines=run(selected[1],"outdoors","Alliance")
assert(state=="offmesh" and not path and mini==0 and worldLines==0)
AT.NQTDB.MapPinApproachWitnesses=tableSaved
local state,path,mini,worldLines=run(selected[1],"outdoors","Alliance","not-ready")
assert(state=="projection" and not path and mini==0 and worldLines==0)
assert(run(selected[1],"outdoors","Alliance")=="routed")
local old=AT.NQTDB.FactionSettlementHazards
local all={};for k,v in pairs(old)do all[k]=v end
local region={};for i,v in ipairs(all[1])do region[i]=v end;all[1]=region
local w=selected[1]
region[#region+1]={1,w[7]-1,w[8]-1,w[7]+1,w[8]+1}
AT.NQTDB.FactionSettlementHazards=all
local state,path,mini,worldLines=run(selected[1],"outdoors","Horde")
assert(state=="hostile_settlement" and not path and mini==0 and worldLines==0,"do not cross hostile final approach bounds")
assert(run(selected[1],"outdoors","Alliance")=="routed")
AT.NQTDB.FactionSettlementHazards=old
print("PASS 10 witnessed Un'Goro approaches, exact native pin unchanged on both surfaces, wet/stacked and no-proof controls, arrival, faction and projection")
