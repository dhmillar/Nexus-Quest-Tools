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
 [1412]={1412,1,3,1414,-3835.416015625,-3675.0,266.666015625,2479.1669921875},
 [1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1420]={1420,0,3,1415,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531},
 [1421]={1421,0,3,1415,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},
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
local function qJobs()return q end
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

local pairsKnown={
 {"Tirisfal to Silverpine",1420,1772.3,1338,89.8929214477539,1421,1292.7,1256.9},
 {"Silverpine to Tirisfal",1421,1292.7,1256.9,53.383636474609375,1420,1772.3,1338},
}
local function worldXY(pt)
 local w,v=C_Map.GetWorldPosFromMapPos(pt.map,vec(pt.x,pt.y))
 assert(w==0 and v)
 return v:GetXY()
end

local mode=os.getenv("NQT_TIRISFAL_STOCK")=="1"
local filePath=os.getenv("NQT_TIRISFAL_VERTICES")
local raw=filePath and assert(io.open(filePath,"wb"))
if raw then raw:write("case\tfaction\tidx\tmap\tx\ty\tyards\twork\tminiLines\tworldLines\n") end
local function write(q,who,path,work,mini,world)
 if not raw then return end
 for i,p in ipairs(path.waypoints)do
  local x,y=worldXY(p)
  raw:write(("%s\t%s\t%d\t%d\t%.8f\t%.8f\t%.8f\t%d\t%d\t%d\n"):format(q[1],who,i,p.map,x,y,path.cumulativeYards[i],work,mini,world))
 end
end
if mode then
 for _,q in ipairs(pairsKnown)do
  local s,p,m,w,n=run(q,"outdoors","Alliance")
  assert(s=="budget" and not p and m==0 and w==0 and n==501)
  s,p,m,w,n=run(q,"outdoors","Horde")
  assert(s=="routed" and p and m>3 and w>3);write(q,"Horde",p,n,m,w)
 end
 if raw then raw:close() end
 print("PASS exact unstamped production baseline: Alliance budget 501 both directions; friendly Horde route unchanged")
 return
end
local function dryOrder(q,leg)

 local a,b=leg.waypoints[1],leg.waypoints[#leg.waypoints]
 local x,y=worldXY(a)
 local u,v=worldXY(b)
 assert(math.abs(x-q[3])+math.abs(y-q[4])<6 and math.abs(u-q[7])+math.abs(v-q[8])<6,"waypoints must still face the original destination")
 assert(leg.cumulativeYards[1]==0 and leg.cumulativeYards[#leg.waypoints]==leg.yards)
 local c=0
 for _,r in ipairs(leg.waypoints) do
  local x,y=worldXY(r)
  if math.abs(x-752.23880597)+math.abs(y+1452.73631841)<.001 then c=c+1 end
 end
 assert(c==1,"exact and deduplicated signed dry relay required")
 assert(leg.yards>8780 and leg.yards<8820 and #leg.waypoints<250, "signed route cost and compact geometry")
end
for _,q in ipairs(pairsKnown) do
 local state,path,mini,worldLines,work=run(q,"outdoors","Alliance")
 assert(state=="routed" and path and work<385,q[1].." "..tostring(state).." "..work)
 assert(mini>3 and worldLines>3,"must draw real route on both map renderers")
 local u,v=norm(q[6],q[7],q[8])
 local pin=AT.snapshot.selected
 assert(pin.map==q[6] and math.abs(pin.x-u)+math.abs(pin.y-v)<1e-10,"selected native pin must be unchanged")
 local gamePin=C_Map.GetUserWaypoint()
 local U,V=gamePin.position:GetXY()
 assert(gamePin.uiMapID==q[6] and U==u and V==v)
 dryOrder(q,path)
 write(q,"Alliance",path,work,mini,worldLines)
 local state,path,mini,worldLines,work=run(q,"outdoors","Horde")
 assert(state=="routed" and path and math.abs(path.yards-2129.293)<.01 and mini>3 and worldLines>3,
  "do not redirect Horde away from a friendly settlement")
 write(q,"Horde",path,work,mini,worldLines)
end
local function blank(q,reason,faction,mode,projection)
 local state,path,mini,worldLines=run(q,mode or "outdoors",faction or "Alliance",projection)
 assert(state==reason and not path and mini==0 and worldLines==0,"expected "..reason..", got "..tostring(state))
end
local q=pairsKnown[1]
local oldCut=AT.NQTDB.SouthernWatchDryCut
local packed=AT.NQTDB.RouteWorlds[0]
assert(oldCut and (oldCut.proof==packed.topologyProof or oldCut.proof=="e4b6778b4deaed30575a8d05c24e5b9b9cea38113f7ab1512725bd845b2adca2"))
blank({"Brill opposing goal",1420,q[3],q[4],q[5],1420,2277,299.9},"hostile_settlement")
blank({"Undercity opposing goal",1420,q[3],q[4],q[5],1420,1875,681},"hostile_settlement")
blank({"Undercity opposing source",1420,1875,681,37.5765266418457,1420,q[3],q[4]},"hostile_settlement")
blank({"Sepulcher opposing goal",1421,1292.7,1256.9,53.383636474609375,1421,547.3,1593.1},"hostile_settlement")
if raw then raw:close() end
blank(q,"interior","Alliance","indoors")
blank(q,"interior","Alliance","instance")
blank(q,"projection","Alliance","outdoors","not-ready")
assert(run(q,"outdoors","Alliance")=="routed","recover a real path when a chart is readable")

local rule=AT.NQTDB.MapPinGuardRelay
AT.NQTDB.MapPinGuardRelay=nil
blank(q,"budget")
AT.NQTDB.MapPinGuardRelay=rule
local packed=AT.NQTDB.RouteWorlds[0]
local digest=packed.topologyProof
packed.topologyProof="stale topology"
blank(q,"budget")
packed.topologyProof=digest
local old=AT.NQTDB.FactionSettlementHazards
local function cloneGuards(drop)
 local other={};for k,v in pairs(old) do other[k]=v end
 local a={};for _,r in ipairs(other[0]) do if not drop or r[2]~=1207 then a[#a+1]=r end end;other[0]=a
 return other,a
end
local plus,cuts=cloneGuards()
cuts[#cuts+1]={2,749,-1456,756,-1450}
AT.NQTDB.FactionSettlementHazards=plus
blank(q,"hostile_settlement")
local noUnderCity=cloneGuards(true)
AT.NQTDB.FactionSettlementHazards=noUnderCity
local state,path=run(q,"outdoors","Alliance")
assert(state=="routed" and path.yards<2500,"without the exact active blocker do not force a long detour")
AT.NQTDB.FactionSettlementHazards=old

-- A mismatched starting height must not be passed through the relay.
local wrong={};for i,v in ipairs(q) do wrong[i]=v end;wrong[5]=q[5]+35
blank(wrong,"provider_missing")

-- Cancel mid-search, then make sure no already queued relay leg/trace draws.
m,x,y,z,tm,tx,ty=q[2],q[3],q[4],q[5],q[6],q[7],q[8]
t=t+40
AT.CancelQuestWalking()
AT.RefreshQuestRoute()
assert(#qJobs()>0)
for n=1,80 do if #qJobs()>0 then table.remove(qJobs(),1)() end end
AT.CancelQuestWalking()
drain()
assert(not AT.GetFocusedQuestWalkingPath())
assert(run(q,"outdoors","Alliance")=="routed")
print("PASS exact Alliance detour and unchanged Horde both directions; two real renderers, unchanged pin, projection, cancellation, stacked origin, stale data and live guard controls.")
