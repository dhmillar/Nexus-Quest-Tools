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
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1416]={1416,0,3,1415,-366.66665649414,-2016.6666259766,1500.0,783.33331298828},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1421]={1421,0,3,1415,-1133.3332519531,-750.0,1666.6666259766,3449.9997558594},
 [1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},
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
 {"silverpine-15805-anchor-out",1421,815.9203980099503,218.90547263681592,34.065147399902344,1421,855.7213930348258,195.02487562189054,"Alliance",86.914},
 {"silverpine-15805-anchor-out",1421,815.9203980099503,218.90547263681592,34.065147399902344,1421,855.7213930348258,195.02487562189054,"Horde",86.914},
 {"silverpine-15805-anchor-back",1421,855.7213930348258,195.02487562189054,35.81612014770508,1421,815.9203980099503,218.90547263681592,"Alliance",86.914},
 {"silverpine-15805-anchor-back",1421,855.7213930348258,195.02487562189054,35.81612014770508,1421,815.9203980099503,218.90547263681592,"Horde",86.914},
 {"silverpine-15805-archive1-out",1421,702.8,457.8,34.871177673339844,1421,855.7213930348258,195.02487562189054,"Alliance",403.722},
 {"silverpine-15805-archive1-out",1421,702.8,457.8,34.871177673339844,1421,855.7213930348258,195.02487562189054,"Horde",403.722},
 {"silverpine-15805-archive1-back",1421,855.7213930348258,195.02487562189054,35.81612014770508,1421,702.8,457.8,"Alliance",403.722},
 {"silverpine-15805-archive1-back",1421,855.7213930348258,195.02487562189054,35.81612014770508,1421,702.8,457.8,"Horde",403.722},
 {"silverpine-16194-anchor-out",1421,815.9203980099503,218.90547263681592,34.065147399902344,1421,1046.766169154229,218.90547263681592,"Alliance",316.41},
 {"silverpine-16194-anchor-out",1421,815.9203980099503,218.90547263681592,34.065147399902344,1421,1046.766169154229,218.90547263681592,"Horde",316.41},
 {"silverpine-16194-anchor-back",1421,1046.766169154229,218.90547263681592,35.299537658691406,1421,815.9203980099503,218.90547263681592,"Alliance",316.41},
 {"silverpine-16194-anchor-back",1421,1046.766169154229,218.90547263681592,35.299537658691406,1421,815.9203980099503,218.90547263681592,"Horde",316.41},
 {"silverpine-16194-archive1-out",1421,702.8,457.8,34.871177673339844,1421,1046.766169154229,218.90547263681592,"Alliance",633.218},
 {"silverpine-16194-archive1-out",1421,702.8,457.8,34.871177673339844,1421,1046.766169154229,218.90547263681592,"Horde",633.218},
 {"silverpine-16194-archive1-back",1421,1046.766169154229,218.90547263681592,35.299537658691406,1421,702.8,457.8,"Alliance",633.218},
 {"silverpine-16194-archive1-back",1421,1046.766169154229,218.90547263681592,35.299537658691406,1421,702.8,457.8,"Horde",633.218},
 {"feralas-8053-anchor-out",1444,-3928.3582089552237,-19.900497512437813,137.35906982421875,1444,-3944.2786069651743,-83.58208955223881,"Alliance",82.452},
 {"feralas-8053-anchor-out",1444,-3928.3582089552237,-19.900497512437813,137.35906982421875,1444,-3944.2786069651743,-83.58208955223881,"Horde",82.452},
 {"feralas-8053-anchor-back",1444,-3944.2786069651743,-83.58208955223881,150.5693359375,1444,-3928.3582089552237,-19.900497512437813,"Alliance",82.452},
 {"feralas-8053-anchor-back",1444,-3944.2786069651743,-83.58208955223881,150.5693359375,1444,-3928.3582089552237,-19.900497512437813,"Horde",82.452},
 {"feralas-8053-archive1-out",1444,-3967.7,172.1,102.53587341308594,1444,-3944.2786069651743,-83.58208955223881,"Alliance",323.755},
 {"feralas-8053-archive1-out",1444,-3967.7,172.1,102.53587341308594,1444,-3944.2786069651743,-83.58208955223881,"Horde",323.755},
 {"feralas-8053-archive1-back",1444,-3944.2786069651743,-83.58208955223881,150.5693359375,1444,-3967.7,172.1,"Alliance",323.755},
 {"feralas-8053-archive1-back",1444,-3944.2786069651743,-83.58208955223881,150.5693359375,1444,-3967.7,172.1,"Horde",323.755},
 {"feralas-8053-archive2-out",1444,-3672.3,211.1,131.03248596191406,1444,-3944.2786069651743,-83.58208955223881,"Alliance",633.968},
 {"feralas-8053-archive2-out",1444,-3672.3,211.1,131.03248596191406,1444,-3944.2786069651743,-83.58208955223881,"Horde",633.968},
 {"feralas-8053-archive2-back",1444,-3944.2786069651743,-83.58208955223881,150.5693359375,1444,-3672.3,211.1,"Alliance",633.968},
 {"feralas-8053-archive2-back",1444,-3944.2786069651743,-83.58208955223881,150.5693359375,1444,-3672.3,211.1,"Horde",633.968},
 {"feralas-8263-anchor-out",1444,-3912.4378109452737,147.2636815920398,118.38629913330078,1444,-3904.4776119402986,123.38308457711443,"Alliance",35.317},
 {"feralas-8263-anchor-out",1444,-3912.4378109452737,147.2636815920398,118.38629913330078,1444,-3904.4776119402986,123.38308457711443,"Horde",35.317},
 {"feralas-8263-anchor-back",1444,-3904.4776119402986,123.38308457711443,132.648681640625,1444,-3912.4378109452737,147.2636815920398,"Alliance",35.317},
 {"feralas-8263-anchor-back",1444,-3904.4776119402986,123.38308457711443,132.648681640625,1444,-3912.4378109452737,147.2636815920398,"Horde",35.317},
 {"feralas-8263-archive1-out",1444,-3967.7,172.1,102.53587341308594,1444,-3904.4776119402986,123.38308457711443,"Alliance",105.593},
 {"feralas-8263-archive1-out",1444,-3967.7,172.1,102.53587341308594,1444,-3904.4776119402986,123.38308457711443,"Horde",105.593},
 {"feralas-8263-archive1-back",1444,-3904.4776119402986,123.38308457711443,132.648681640625,1444,-3967.7,172.1,"Alliance",105.593},
 {"feralas-8263-archive1-back",1444,-3904.4776119402986,123.38308457711443,132.648681640625,1444,-3967.7,172.1,"Horde",105.593},
 {"feralas-8263-archive2-out",1444,-3672.3,211.1,131.03248596191406,1444,-3904.4776119402986,123.38308457711443,"Alliance",318.353},
 {"feralas-8263-archive2-out",1444,-3672.3,211.1,131.03248596191406,1444,-3904.4776119402986,123.38308457711443,"Horde",318.353},
 {"feralas-8263-archive2-back",1444,-3904.4776119402986,123.38308457711443,132.648681640625,1444,-3672.3,211.1,"Alliance",318.353},
 {"feralas-8263-archive2-back",1444,-3904.4776119402986,123.38308457711443,132.648681640625,1444,-3672.3,211.1,"Horde",318.353},
}

for _,q in ipairs(cases) do
 local status,path,m,w,work=run(q,"outdoors",q[9])
 assert(status=="routed" and path and math.abs(path.yards-q[10])<.001 and work<150,
  q[1].." "..q[9]..": expected witnessed route, got "..tostring(status))
 assert(m>0 and w>0, "must draw verified route on both the Minimap and WorldMap")
 local pin=AT.snapshot.selected;local x,y=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-x)+math.abs(pin.y-y)<1e-10)
end
local a=cases[1]
local function blank(q,reason,kind,faction,project)
 local status,p,m,w=run(q,kind or "outdoors",faction or "Alliance",project)
 assert(status==reason and not p and m==0 and w==0,q[1].." "..tostring(status)..", wanted "..reason)
end
blank(a,"interior","indoors")
blank(a,"projection","outdoors","Horde","not-ready")
assert(run(a,"outdoors","Horde")=="routed")
local x={};for i,k in ipairs(a)do x[i]=k end;x[5]=x[5]+37
blank(x,"provider_missing")
clientBuild="71037"
blank(a,"unreachable")
clientBuild="71139"
local gap={
 {"Mulgore mainland gap",1412,-3428.7,-137.1,103.1875228881836,1444,-3672.3,211.1},
 {"Alterac mainland gap",1416,484.3,204.8,44.18817901611328,1421,702.8,457.8},
 {"Hinterlands north cliff",1417,-1011.4,-3671.6,82.85478210449219,1425,-544.3,-3859.1},
}
for _,q in ipairs(gap)do for _,faction in ipairs({"Alliance","Horde"})do
 blank(q,"unreachable","outdoors",faction)
end end
local data=AT.NQTDB.MapPinDryLinks[0]
local chosen
for _,row in ipairs(data.rows)do
 if row[7][1]==15494 and row[7][2]==15805 then chosen=row;break end
end
local p=assert(chosen)[5][2]
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[0])do r[i]=v end;temp[0]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
blank(a,"unreachable")
assert(run(a,"outdoors","Horde")=="routed")
AT.NQTDB.FactionSettlementHazards=hs
assert(run(a,"outdoors","Alliance")=="routed")
print("PASS 40 Feralas and Silverpine dry native pins on actual two maps, unchanged pins, verified inner walls, guards, invalid height, true map unavailable, and blocked cross-zone routes")
