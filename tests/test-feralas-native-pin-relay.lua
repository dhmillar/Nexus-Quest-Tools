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
 [1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},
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

local good={
 {"Thousand Needles to Feralas",1441,-4630,-1168.1,-47.579673767089844,1444,-3967.7,172.1},
 {"Feralas to Thousand Needles",1444,-3967.7,172.1,102.53587341308594,1441,-4630,-1168.1},
}
local localPins={
 {"Feralas east",1444,-4349.5,161.3,34.49576187133789,1444,-3967.7,172.1},
 {"Feralas west",1444,-3967.7,172.1,102.53587341308594,1444,-4349.5,161.3},
}
local function blank(q,why,side,flag,projection)
 local status,path,m,w=run(q,flag or "outdoors",side or "Alliance",projection)
 assert(status==why and not path and m==0 and w==0,q[1]..": expected "..why..", got "..tostring(status))
end
local function route(q,side,length)
 local status,path,m,w,batches=run(q,"outdoors",side)
 assert(status=="routed" and path and math.abs(path.yards-length)<.001 and batches<50,q[1].." "..tostring(status))
 assert(m>3 and w>3,"draw native pins on actual minimap and expanded world route")
 local u,v=norm(q[6],q[7],q[8])
 local selected=AT.snapshot.selected
 assert(selected.map==q[6] and math.abs(selected.x-u)+math.abs(selected.y-v)<1e-10)
 local native=C_Map.GetUserWaypoint()
 local x,y=native.position:GetXY()
 assert(native.uiMapID==q[6] and x==u and y==v,"never move the user's pin")
end
for _,q in ipairs(good) do
 route(q,"Alliance",1873.721)
 route(q,"Horde",1873.721)
end
for _,q in ipairs(localPins)do
 route(q,"Horde",os.getenv("NQT_599_FERALAS_ALT_BEFORE")=="1" and 885.662 or 720.892)
 blank(q,"hostile_settlement","Alliance")
end
blank(good[1],"interior","Horde","indoors")
blank(good[1],"projection","Horde","outdoors","not-ready")
route(good[1],"Alliance",1873.721)
local noPlate={"Unsupported Mulgore crossing",1412,-3428.7,-137.1,103.1875228881836,1444,-3672.3,211.1}
blank(noPlate,"unreachable","Horde")
local data=AT.NQTDB.MapPinDryLinks[1]
local n
for i,t in ipairs(data.rows) do
 if t[1]==-511 and t[2]==4 and t[3]==-505 and t[4]==5 and t[7][1]==979 and t[7][2]==8123 then n=i;break end
end
local gate=table.remove(data.rows,assert(n))
blank(good[1],"unreachable","Horde")
table.insert(data.rows,n,gate)
clientBuild="71037"
blank(good[1],"unreachable","Horde")
clientBuild="71139"
local h=AT.NQTDB.FactionSettlementHazards
local add={};for k,v in pairs(h) do add[k]=v end
local a={};for i,v in ipairs(add[1])do a[i]=v end;add[1]=a
local p=gate[5][13];a[#a+1]={2,p[1]-2,p[2]-2,p[1]+2,p[2]+2}
AT.NQTDB.FactionSettlementHazards=add
blank(good[1],"unreachable","Alliance")
route(good[1],"Horde",1873.721)
AT.NQTDB.FactionSettlementHazards=h
route(good[1],"Alliance",1873.721)
print("PASS Feralas same-zone and Thousand Needles cross-chart native pins on both real renderers; Camp Mojache, cliff, unsupported Mulgore, projection, terrain version and linked proofs.")

local alternates={{{"1-east-west",1444,-3967.7,172.1,102.53587341308594,1444,-4349.5,161.3},{"1-west-east",1444,-4349.5,161.3,34.49576187133789,1444,-3967.7,172.1}},{{"2-east-west",1444,-3967.7,172.1,102.53587341308594,1444,-4335.7,232.6},{"2-west-east",1444,-4335.7,232.6,26.274091720581055,1444,-3967.7,172.1}},{{"3-east-west",1444,-3967.7,172.1,102.53587341308594,1444,-4182.1,336.2},{"3-west-east",1444,-4182.1,336.2,59.354000091552734,1444,-3967.7,172.1}}}
local shelfMode=os.getenv("NQT_599_FERALAS_ALT_BEFORE")=="1" and "old" or "short"
local oldLengths={885.662166224,1002.333656772,1384.754655777}
local newLengths={720.892268676,837.563759224}
local gateMid={-3980.208333333332,219.79166666666788}
local active=0
local function rendered(r,f,expected)
 local status,path,mini,canvas,calls=run(r,"outdoors",f)
 assert(status=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0)
 local u,v=norm(r[6],r[7],r[8])
 assert(AT.snapshot.selected.map==r[6] and AT.snapshot.selected.x==u and AT.snapshot.selected.y==v)
 assert(math.abs(path.yards-expected)<.001,r[1].." unexpectedly used "..path.yards)
 return calls
end
for i,pair in ipairs(alternates)do
 for j,r in ipairs(pair)do
  local short=shelfMode=="short" and newLengths[i]
  rendered(r,"Horde",short or oldLengths[i])
  if i==3 then rendered(r,"Alliance",1978.2574997621)
  else
   local why,path,mini,canvas=run(r,"outdoors","Alliance")
   assert(not path and mini==0 and canvas==0 and why=="hostile_settlement")
  end
  if short then
   local shift={unpack(r)};shift[8]=r[8]+.10
   rendered(shift,"Horde",oldLengths[i])
   local old=AT.NQTDB.FactionSettlementHazards;local changed,layer={},{}
   for k,v in pairs(old)do changed[k]=v end
   for k,v in ipairs(old[1])do layer[k]=v end
   local x,y=unpack(gateMid);layer[#layer+1]={1,x-.2,y-.2,x+.2,y+.2}
   changed[1]=layer;AT.NQTDB.FactionSettlementHazards=changed
   rendered(r,"Horde",oldLengths[i])
   AT.NQTDB.FactionSettlementHazards=old
   local level={unpack(r)};level[5]=r[5]+12
   _,path,mini,canvas=run(level,"outdoors","Horde")
   assert(not path and mini==0 and canvas==0)
   assert(run(r,"indoors","Horde")=="interior" and run(r,"instance","Horde")=="interior")
   active=active+1
  end
 end
end
assert(active==(shelfMode=="short" and 4 or 0))
print("PASS exact Feralas Horde reciprocal alternate entrance, controls preserved="..active)
