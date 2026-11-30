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
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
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


local cases={
 {"tanaris-south-946-anchor-out",1446,-9635.820895522389,-4334.328358208955,1.5633658170700073,1446,-9667.66169154229,-4302.487562189055,"Alliance",76.278},
 {"tanaris-south-946-anchor-out",1446,-9635.820895522389,-4334.328358208955,1.5633658170700073,1446,-9667.66169154229,-4302.487562189055,"Horde",76.278},
 {"tanaris-south-946-anchor-back",1446,-9667.66169154229,-4302.487562189055,40.755577087402344,1446,-9635.820895522389,-4334.328358208955,"Alliance",76.278},
 {"tanaris-south-946-anchor-back",1446,-9667.66169154229,-4302.487562189055,40.755577087402344,1446,-9635.820895522389,-4334.328358208955,"Horde",76.278},
 {"tanaris-south-946-coast-observation-out",1446,-10268.92,-4033.7597232071194,0.569,1446,-9667.66169154229,-4302.487562189055,"Alliance",851.578},
 {"tanaris-south-946-coast-observation-out",1446,-10268.92,-4033.7597232071194,0.569,1446,-9667.66169154229,-4302.487562189055,"Horde",851.578},
 {"tanaris-south-946-coast-observation-back",1446,-9667.66169154229,-4302.487562189055,40.755577087402344,1446,-10268.92,-4033.7597232071194,"Alliance",851.578},
 {"tanaris-south-946-coast-observation-back",1446,-9667.66169154229,-4302.487562189055,40.755577087402344,1446,-10268.92,-4033.7597232071194,"Horde",851.578},
 {"tanaris-south-978-anchor-out",1446,-9635.820895522389,-4334.328358208955,1.5633658170700073,1446,-9643.781094527363,-4294.52736318408,"Alliance",49.6},
 {"tanaris-south-978-anchor-out",1446,-9635.820895522389,-4334.328358208955,1.5633658170700073,1446,-9643.781094527363,-4294.52736318408,"Horde",49.6},
 {"tanaris-south-978-anchor-back",1446,-9643.781094527363,-4294.52736318408,27.491361618041992,1446,-9635.820895522389,-4334.328358208955,"Alliance",49.6},
 {"tanaris-south-978-anchor-back",1446,-9643.781094527363,-4294.52736318408,27.491361618041992,1446,-9635.820895522389,-4334.328358208955,"Horde",49.6},
 {"tanaris-south-978-coast-observation-out",1446,-10268.92,-4033.7597232071194,0.569,1446,-9643.781094527363,-4294.52736318408,"Alliance",824.9},
 {"tanaris-south-978-coast-observation-out",1446,-10268.92,-4033.7597232071194,0.569,1446,-9643.781094527363,-4294.52736318408,"Horde",824.9},
 {"tanaris-south-978-coast-observation-back",1446,-9643.781094527363,-4294.52736318408,27.491361618041992,1446,-10268.92,-4033.7597232071194,"Alliance",824.9},
 {"tanaris-south-978-coast-observation-back",1446,-9643.781094527363,-4294.52736318408,27.491361618041992,1446,-10268.92,-4033.7597232071194,"Horde",824.9},
 {"tanaris-outdoor-valley-1750-anchor-out",1446,-8943.283582089553,-4565.174129353234,14.913524627685547,1446,-8895.522388059702,-4541.293532338309,"Alliance",87.138},
 {"tanaris-outdoor-valley-1750-anchor-out",1446,-8943.283582089553,-4565.174129353234,14.913524627685547,1446,-8895.522388059702,-4541.293532338309,"Horde",87.138},
 {"tanaris-outdoor-valley-1750-anchor-back",1446,-8895.522388059702,-4541.293532338309,30.584938049316406,1446,-8943.283582089553,-4565.174129353234,"Alliance",87.138},
 {"tanaris-outdoor-valley-1750-anchor-back",1446,-8895.522388059702,-4541.293532338309,30.584938049316406,1446,-8943.283582089553,-4565.174129353234,"Horde",87.138},
 {"tanaris-outdoor-rim-1096-anchor-out",1446,-9564.179104477613,-4127.363184079602,128.09141540527344,1446,-9524.378109452737,-4127.363184079602,"Alliance",45.613},
 {"tanaris-outdoor-rim-1096-anchor-out",1446,-9564.179104477613,-4127.363184079602,128.09141540527344,1446,-9524.378109452737,-4127.363184079602,"Horde",45.613},
 {"tanaris-outdoor-rim-1096-anchor-back",1446,-9524.378109452737,-4127.363184079602,158.7398681640625,1446,-9564.179104477613,-4127.363184079602,"Alliance",45.613},
 {"tanaris-outdoor-rim-1096-anchor-back",1446,-9524.378109452737,-4127.363184079602,158.7398681640625,1446,-9564.179104477613,-4127.363184079602,"Horde",45.613},
 {"tanaris-outdoor-rim-1301-anchor-out",1446,-9412.935323383084,-4326.36815920398,124.51622772216797,1446,-9397.014925373134,-4286.567164179105,"Alliance",57.116},
 {"tanaris-outdoor-rim-1301-anchor-out",1446,-9412.935323383084,-4326.36815920398,124.51622772216797,1446,-9397.014925373134,-4286.567164179105,"Horde",57.116},
 {"tanaris-outdoor-rim-1301-anchor-back",1446,-9397.014925373134,-4286.567164179105,105.1907730102539,1446,-9412.935323383084,-4326.36815920398,"Alliance",57.116},
 {"tanaris-outdoor-rim-1301-anchor-back",1446,-9397.014925373134,-4286.567164179105,105.1907730102539,1446,-9412.935323383084,-4326.36815920398,"Horde",57.116},
 {"un-goro-south-rim-979-anchor-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8330.348258706468,-2073.63184079602,"Alliance",32.162},
 {"un-goro-south-rim-979-anchor-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8330.348258706468,-2073.63184079602,"Horde",32.162},
 {"un-goro-south-rim-979-anchor-back",1446,-8330.348258706468,-2073.63184079602,-57.702388763427734,1449,-8298.507462686568,-2073.63184079602,"Alliance",32.162},
 {"un-goro-south-rim-979-anchor-back",1446,-8330.348258706468,-2073.63184079602,-57.702388763427734,1449,-8298.507462686568,-2073.63184079602,"Horde",32.162},
 {"un-goro-south-rim-979-archive1-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8754.3,-2268.8,"Alliance",536.483},
 {"un-goro-south-rim-979-archive1-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8754.3,-2268.8,"Horde",536.483},
 {"un-goro-south-rim-979-archive1-back",1446,-8754.3,-2268.8,9.28282642364502,1449,-8298.507462686568,-2073.63184079602,"Alliance",536.483},
 {"un-goro-south-rim-979-archive1-back",1446,-8754.3,-2268.8,9.28282642364502,1449,-8298.507462686568,-2073.63184079602,"Horde",536.483},
 {"un-goro-south-rim-979-archive2-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8815,-2330,"Alliance",623.245},
 {"un-goro-south-rim-979-archive2-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8815,-2330,"Horde",623.245},
 {"un-goro-south-rim-979-archive2-back",1446,-8815,-2330,14.601855278015137,1449,-8298.507462686568,-2073.63184079602,"Alliance",623.245},
 {"un-goro-south-rim-979-archive2-back",1446,-8815,-2330,14.601855278015137,1449,-8298.507462686568,-2073.63184079602,"Horde",623.245},
 {"un-goro-south-rim-979-archive3-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8410.9,-2852.8,"Alliance",1014.895},
 {"un-goro-south-rim-979-archive3-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8410.9,-2852.8,"Horde",1014.895},
 {"un-goro-south-rim-979-archive3-back",1446,-8410.9,-2852.8,8.652872085571289,1449,-8298.507462686568,-2073.63184079602,"Alliance",1014.895},
 {"un-goro-south-rim-979-archive3-back",1446,-8410.9,-2852.8,8.652872085571289,1449,-8298.507462686568,-2073.63184079602,"Horde",1014.895},
 {"un-goro-south-rim-979-archive4-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8189.9,-2964,"Alliance",1218.66},
 {"un-goro-south-rim-979-archive4-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8189.9,-2964,"Horde",1218.66},
 {"un-goro-south-rim-979-archive4-back",1446,-8189.9,-2964,19.85338592529297,1449,-8298.507462686568,-2073.63184079602,"Alliance",1218.66},
 {"un-goro-south-rim-979-archive4-back",1446,-8189.9,-2964,19.85338592529297,1449,-8298.507462686568,-2073.63184079602,"Horde",1218.66},
 {"un-goro-south-rim-979-archive5-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8134.2,-2969.1,"Alliance",1241.741},
 {"un-goro-south-rim-979-archive5-out",1449,-8298.507462686568,-2073.63184079602,-69.73552703857422,1446,-8134.2,-2969.1,"Horde",1241.741},
 {"un-goro-south-rim-979-archive5-back",1446,-8134.2,-2969.1,37.27111053466797,1449,-8298.507462686568,-2073.63184079602,"Alliance",1241.741},
 {"un-goro-south-rim-979-archive5-back",1446,-8134.2,-2969.1,37.27111053466797,1449,-8298.507462686568,-2073.63184079602,"Horde",1241.741},
}

local target
for _,q in ipairs(cases) do
 local status,path,m,w,work=run(q,"outdoors",q[9])
 assert(status=="routed" and path and math.abs(path.yards-q[10])<.001 and work<325,
  q[1].." "..q[9]..": expected witnessed route, got "..tostring(status))
 assert(m>0 and w>0, "must draw verified geometry on both actual Lua map renderers")
 local pin=AT.snapshot.selected;local x,y=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-x)+math.abs(pin.y-y)<1e-10)
 local g=C_Map.GetUserWaypoint()
 local u,v=g.position:GetXY();assert(g.uiMapID==q[6] and u==x and v==y)
 if q[1]=="un-goro-south-rim-979-archive1-back" and q[9]=="Horde" then target=q end
end
assert(target,"cross-chart archive request must be present")
local function blank(q,reason,kind,faction,project)
 local status,p,m,w=run(q,kind or "outdoors",faction or "Alliance",project)
 assert(status==reason and not p and m==0 and w==0,q[1].." "..tostring(status)..", wanted "..reason)
end
blank(target,"interior","indoors")
blank(target,"interior","instance")
blank(target,"projection","outdoors","Horde","not-ready")
assert(run(target,"outdoors","Horde")=="routed")
local x={};for i,k in ipairs(target)do x[i]=k end;x[5]=x[5]+37
blank(x,"provider_missing")
clientBuild="71037"
blank(target,"unreachable")
clientBuild="71139"
local gap={
 {"far-south sea/cliff",1446,-10268.92,-4033.7597232071194,.569,1449,-7843.553046728503,-2114.38655598141},
 {"ambiguous Tanaris cave floor",1446,-8754.3,-2268.8,9.277667,1446,-9152.04,-4079.989735668},
 {"model-wall at exact clicked pin",1446,-8359.92,-3129.1697852203574,8.629,1449,-7707.393055712876,-585.9166316223001},
 {"known isolated last feet",1446,-7670.38,-4685.119678553804,10.658,1449,-7409.666408691385,-2181.7265526488895},
}
for _,side in ipairs({"Alliance","Horde"})do
 blank(gap[1],"unreachable","outdoors",side)
 for j=2,4 do blank(gap[j],"offmesh","outdoors",side) end
end
local data=AT.NQTDB.MapPinDryLinks[1]
local chosen
for _,row in ipairs(data.rows)do
 if row[7][1]==2175 and row[7][2]==979 then chosen=row;break end
end
local gate=assert(chosen)[5]
local a,b=gate[1],gate[#gate]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[1])do r[i]=v end;temp[1]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
blank(target,"unreachable")
assert(run(target,"outdoors","Horde")=="routed")
AT.NQTDB.FactionSettlementHazards=hs
assert(run(target,"outdoors","Alliance")=="routed")
print("PASS 52 Tanaris exterior and Un'Goro rim pin routes on real two maps, exact native pins, factions, cave/wet cliff/floor safety, projection recoveries")

local fixtures={{"946-978",1446,-9667.66169154229,-4302.487562189055,42,1446,-9643.781094527363,-4294.52736318408},{"978-946",1446,-9643.781094527363,-4294.52736318408,26,1446,-9667.66169154229,-4302.487562189055}}

local wanted=os.getenv("NQT_598_TANARIS_SHELF_BEFORE")=="1" and "relay" or "short"
local expected=wanted=="short" and 32.933705187677 or 125.87865573505
local midpoint={-9659.375,-4294.791666666668}
local done=0
for _,r in ipairs(fixtures)do
 for _,faction in ipairs({"Alliance","Horde"})do
  local status,path,mini,canvas,deferred=run(r,"outdoors",faction)
  assert(status=="routed" and path and not path.nearbyApproach and mini>0 and canvas>0)
  assert(math.abs(path.yards-expected)<1e-7,r[1].." wrong route distance "..path.yards)
  local u,v=norm(r[6],r[7],r[8])
  assert(AT.snapshot.selected.map==r[6] and AT.snapshot.selected.x==u and AT.snapshot.selected.y==v)
  if wanted=="short" then
   assert(deferred==2)
   -- A slightly different native waypoint still takes the unchanged safe
   -- relay; do not apply a shortcut across the rest of either group.
   local shift={unpack(r)};shift[8]=r[8]+.10
   local why,p,a,b=run(shift,"outdoors",faction)
   assert(why=="routed" and p and a>0 and b>0 and math.abs(p.yards-125.87865573505)<1e-7)
   -- An opposing guard on the new direct route must not suppress the old relay.
   local old=AT.NQTDB.FactionSettlementHazards;local new,rows={},{}
   for k,v in pairs(old)do new[k]=v end
   for k,v in ipairs(old[1])do rows[k]=v end
   local x,y=unpack(midpoint)
   rows[#rows+1]={faction=="Alliance" and 2 or 1,x-.2,y-.2,x+.2,y+.2}
   new[1]=rows;AT.NQTDB.FactionSettlementHazards=new
   why,p,a,b=run(r,"outdoors",faction)
   assert(why=="routed" and p and a>0 and b>0 and math.abs(p.yards-125.87865573505)<1e-7)
   AT.NQTDB.FactionSettlementHazards=old
   local floor={unpack(r)};floor[5]=r[5]+12
   why,p,a,b=run(floor,"outdoors",faction)
   assert(not p and a==0 and b==0)
   assert(run(r,"indoors",faction)=="interior" and run(r,"instance",faction)=="interior")
   clientBuild="71037";why,p,a,b=run(r,"outdoors",faction)
   assert(not p and a==0 and b==0)
   clientBuild="71139"
  end
  done=done+1
 end
end
assert(done==4)
print("PASS Tanaris 946/978 exact named dry overlap, mode="..wanted)
