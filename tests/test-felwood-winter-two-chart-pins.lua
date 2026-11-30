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
 {"winters gate out",1448,6403.980099502488,-2606.9651741293533,582.1384887695312,1452,6427.860696517413,-2599.0049751243782},
 {"winters gate back",1452,6427.860696517413,-2599.0049751243782,572.5698852539062,1448,6403.980099502488,-2606.9651741293533},
 {"from Donova",1452,6381.4,-2529.6,0,1448,6403.980099502488,-2606.9651741293533},
}
local domain=AT.NQTDB.MapPinDryLinks[1]
assert(not domain.charts[1448],"Felwood must not be globally registered")
local proof
for _,r in ipairs(domain.rows)do
 if r[9]=="exact-pair" and r[7][1]==22201 and r[7][2]==19875 and r[11] then proof=r;break end
end
local function closed(r,side,mode)
 local s,p,a,b=run(r,mode or "outdoors",side)
 assert(not p and a==0 and b==0,"unsigned path was rendered: "..r[1])
 return s
end
for i,r in ipairs(cases)do
 for _,faction in ipairs({"Alliance","Horde"})do
  if not proof or i==3 then
   assert(closed(r,faction)=="unreachable")
  else
   local s,p,a,b=run(r,"outdoors",faction)
   assert(s=="routed" and p and a>0 and b>0 and math.abs(p.yards-29.635)<.001)
   local pin=AT.snapshot.selected
   local u,v=norm(r[6],r[7],r[8])
   assert(pin and pin.map==r[6] and pin.x==u and pin.y==v)
  end
 end
end
local old={"old 1448 to 1452 cliff",1448,6816.7,-2081.9,624.0742797851562,1452,6898,-2287.7}
for _,faction in ipairs({"Alliance","Horde"})do assert(closed(old,faction)=="unreachable") end
if proof then
 for _,r in ipairs({cases[1],cases[2]})do
  local shifted={unpack(r)};shifted[7]=shifted[7]+1;closed(shifted,"Alliance");closed(shifted,"Horde")
  local sameChart={unpack(r)};sameChart[6]=sameChart[2];closed(sameChart,"Alliance")
  local exchanged={unpack(r)};exchanged[2],exchanged[6]=exchanged[6],exchanged[2];closed(exchanged,"Alliance")
  local floor={unpack(r)};floor[5]=floor[5]-15;closed(floor,"Alliance")
  assert(closed(r,"Horde","instance")=="interior")
 end
 clientBuild="71037";closed(cases[1],"Alliance");clientBuild="71139"
 local runCase=cases[1]
 local orig=AT.NQTDB.FactionSettlementHazards
 local tmp,h={},{}
 for k,v in pairs(orig)do tmp[k]=v end
 for i,v in ipairs(orig[1])do h[i]=v end
 local a,b=proof[5][7],proof[5][8]
 local px,py=(a[1]+b[1])*.5,(a[2]+b[2])*.5
 h[#h+1]={2,px-.5,py-.5,px+.5,py+.5}
 tmp[1]=h;AT.NQTDB.FactionSettlementHazards=tmp
 closed(runCase,"Alliance")
 local s,p,a,b=run(runCase,"outdoors","Horde")
 assert(s=="routed" and p and a>0 and b>0)
 AT.NQTDB.FactionSettlementHazards=orig
end
print("PASS exact reciprocal two-chart shelf, old gaps, unlisted and swapped-chart restrictions, exact pin and factions ("..(proof and "candidate" or "baseline")..")")