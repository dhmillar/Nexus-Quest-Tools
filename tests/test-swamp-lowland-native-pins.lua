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
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [1433]={1433,0,3,1415,-10022.916015625,-3852.083984375,-8575.0,-1681.25},
 [1435]={1435,0,3,1415,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062},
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
function IsSwimming()return mode=="swimming" end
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
 {"swamp-3026-anchor-out",1435,-10121.393034825871,-3124.378109452736,21.5123291015625,1435,-10153.233830845771,-3124.378109452736,"Alliance",40.656,2},
 {"swamp-3026-anchor-out",1435,-10121.393034825871,-3124.378109452736,21.5123291015625,1435,-10153.233830845771,-3124.378109452736,"Horde",40.656,2},
 {"swamp-3026-anchor-back",1435,-10153.233830845771,-3124.378109452736,20.389352798461914,1435,-10121.393034825871,-3124.378109452736,"Alliance",40.656,2},
 {"swamp-3026-anchor-back",1435,-10153.233830845771,-3124.378109452736,20.389352798461914,1435,-10121.393034825871,-3124.378109452736,"Horde",40.656,2},
 {"swamp-3026-observed-out",1435,-10123.7,-2835.7,22.211666107177734,1435,-10153.233830845771,-3124.378109452736,"Alliance",347.007,2},
 {"swamp-3026-observed-out",1435,-10123.7,-2835.7,22.211666107177734,1435,-10153.233830845771,-3124.378109452736,"Horde",347.007,2},
 {"swamp-3026-observed-back",1435,-10153.233830845771,-3124.378109452736,20.389352798461914,1435,-10123.7,-2835.7,"Alliance",347.007,2},
 {"swamp-3026-observed-back",1435,-10153.233830845771,-3124.378109452736,20.389352798461914,1435,-10123.7,-2835.7,"Horde",347.007,2},
 {"swamp-3018-anchor-out",1435,-10431.8407960199,-2805.9701492537315,20.89755630493164,1435,-10407.960199004976,-2813.9303482587065,"Alliance",34.992,2},
 {"swamp-3018-anchor-out",1435,-10431.8407960199,-2805.9701492537315,20.89755630493164,1435,-10407.960199004976,-2813.9303482587065,"Horde",34.992,2},
 {"swamp-3018-anchor-back",1435,-10407.960199004976,-2813.9303482587065,20.8745059967041,1435,-10431.8407960199,-2805.9701492537315,"Alliance",34.992,2},
 {"swamp-3018-anchor-back",1435,-10407.960199004976,-2813.9303482587065,20.8745059967041,1435,-10431.8407960199,-2805.9701492537315,"Horde",34.992,2},
 {"swamp-3018-observed-out",1435,-10449,-2800.8,23.294538497924805,1435,-10407.960199004976,-2813.9303482587065,"Alliance",54.21,2},
 {"swamp-3018-observed-out",1435,-10449,-2800.8,23.294538497924805,1435,-10407.960199004976,-2813.9303482587065,"Horde",54.21,2},
 {"swamp-3018-observed-back",1435,-10407.960199004976,-2813.9303482587065,20.8745059967041,1435,-10449,-2800.8,"Alliance",54.21,2},
 {"swamp-3018-observed-back",1435,-10407.960199004976,-2813.9303482587065,20.8745059967041,1435,-10449,-2800.8,"Horde",54.21,2},
 {"swamp-3068-anchor-out",1435,-10336.3184079602,-3418.905472636816,20.501510620117188,1435,-10336.3184079602,-3450.7462686567164,"Alliance",32.474,2},
 {"swamp-3068-anchor-out",1435,-10336.3184079602,-3418.905472636816,20.501510620117188,1435,-10336.3184079602,-3450.7462686567164,"Horde",32.474,2},
 {"swamp-3068-anchor-back",1435,-10336.3184079602,-3450.7462686567164,21.697269439697266,1435,-10336.3184079602,-3418.905472636816,"Alliance",32.474,2},
 {"swamp-3068-anchor-back",1435,-10336.3184079602,-3450.7462686567164,21.697269439697266,1435,-10336.3184079602,-3418.905472636816,"Horde",32.474,2},
 {"swamp-3068-observed-out",1435,-10102.6,-3512.3,20.77777862548828,1435,-10336.3184079602,-3450.7462686567164,"Alliance",1834.971,28},
 {"swamp-3068-observed-out",1435,-10102.6,-3512.3,20.77777862548828,1435,-10336.3184079602,-3450.7462686567164,"Horde",1834.971,28},
 {"swamp-3068-observed-back",1435,-10336.3184079602,-3450.7462686567164,21.697269439697266,1435,-10102.6,-3512.3,"Alliance",1834.971,22},
 {"swamp-3068-observed-back",1435,-10336.3184079602,-3450.7462686567164,21.697269439697266,1435,-10102.6,-3512.3,"Horde",1834.971,34},
 {"swamp-3103-anchor-out",1435,-10360.199004975124,-3609.950248756219,20.835966110229492,1435,-10304.4776119403,-3601.990049751244,"Alliance",77.202,2},
 {"swamp-3103-anchor-out",1435,-10360.199004975124,-3609.950248756219,20.835966110229492,1435,-10304.4776119403,-3601.990049751244,"Horde",77.202,2},
 {"swamp-3103-anchor-back",1435,-10304.4776119403,-3601.990049751244,21.006017684936523,1435,-10360.199004975124,-3609.950248756219,"Alliance",77.202,2},
 {"swamp-3103-anchor-back",1435,-10304.4776119403,-3601.990049751244,21.006017684936523,1435,-10360.199004975124,-3609.950248756219,"Horde",77.202,2},
 {"swamp-3103-observed-out",1435,-10102.6,-3512.3,20.77777862548828,1435,-10304.4776119403,-3601.990049751244,"Alliance",2825.888,74},
 {"swamp-3103-observed-out",1435,-10102.6,-3512.3,20.77777862548828,1435,-10304.4776119403,-3601.990049751244,"Horde",2183.552,46},
 {"swamp-3103-observed-back",1435,-10304.4776119403,-3601.990049751244,21.006017684936523,1435,-10102.6,-3512.3,"Alliance",2825.888,44},
 {"swamp-3103-observed-back",1435,-10304.4776119403,-3601.990049751244,21.006017684936523,1435,-10102.6,-3512.3,"Horde",2183.552,44},
 {"swamp-3143-anchor-out",1435,-10304.4776119403,-3307.4626865671644,21.1479549407959,1435,-10280.597014925374,-3315.4228855721394,"Alliance",34.522,2},
 {"swamp-3143-anchor-out",1435,-10304.4776119403,-3307.4626865671644,21.1479549407959,1435,-10280.597014925374,-3315.4228855721394,"Horde",34.522,2},
 {"swamp-3143-anchor-back",1435,-10280.597014925374,-3315.4228855721394,20.033517837524414,1435,-10304.4776119403,-3307.4626865671644,"Alliance",34.522,2},
 {"swamp-3143-anchor-back",1435,-10280.597014925374,-3315.4228855721394,20.033517837524414,1435,-10304.4776119403,-3307.4626865671644,"Horde",34.522,2},
 {"swamp-3143-observed-out",1435,-10102.6,-3512.3,20.77777862548828,1435,-10280.597014925374,-3315.4228855721394,"Alliance",1748.09,26},
 {"swamp-3143-observed-out",1435,-10102.6,-3512.3,20.77777862548828,1435,-10280.597014925374,-3315.4228855721394,"Horde",1748.09,26},
 {"swamp-3143-observed-back",1435,-10280.597014925374,-3315.4228855721394,20.033517837524414,1435,-10102.6,-3512.3,"Alliance",1748.09,20},
 {"swamp-3143-observed-back",1435,-10280.597014925374,-3315.4228855721394,20.033517837524414,1435,-10102.6,-3512.3,"Horde",1748.09,30},
 {"swamp-3238-anchor-out",1435,-10009.950248756219,-3745.273631840796,19.586172103881836,1435,-10017.910447761195,-3769.1542288557216,"Alliance",38.919,2},
 {"swamp-3238-anchor-out",1435,-10009.950248756219,-3745.273631840796,19.586172103881836,1435,-10017.910447761195,-3769.1542288557216,"Horde",38.919,2},
 {"swamp-3238-anchor-back",1435,-10017.910447761195,-3769.1542288557216,20.65020751953125,1435,-10009.950248756219,-3745.273631840796,"Alliance",38.919,2},
 {"swamp-3238-anchor-back",1435,-10017.910447761195,-3769.1542288557216,20.65020751953125,1435,-10009.950248756219,-3745.273631840796,"Horde",38.919,2},
 {"swamp-3238-adjacent-chart-out",1433,-9641.6,-3227.7,49.452857971191406,1435,-10017.910447761195,-3769.1542288557216,"Alliance",4270.368,114},
 {"swamp-3238-adjacent-chart-out",1433,-9641.6,-3227.7,49.452857971191406,1435,-10017.910447761195,-3769.1542288557216,"Horde",4270.368,113},
 {"swamp-3238-adjacent-chart-back",1435,-10017.910447761195,-3769.1542288557216,20.65020751953125,1433,-9641.6,-3227.7,"Alliance",4270.368,181},
 {"swamp-3238-adjacent-chart-back",1435,-10017.910447761195,-3769.1542288557216,20.65020751953125,1433,-9641.6,-3227.7,"Horde",4270.368,172},
 {"swamp-3238-observed-out",1435,-10102.6,-3512.3,20.77777862548828,1435,-10017.910447761195,-3769.1542288557216,"Alliance",343.904,2},
 {"swamp-3238-observed-out",1435,-10102.6,-3512.3,20.77777862548828,1435,-10017.910447761195,-3769.1542288557216,"Horde",343.904,2},
 {"swamp-3238-observed-back",1435,-10017.910447761195,-3769.1542288557216,20.65020751953125,1435,-10102.6,-3512.3,"Alliance",343.904,2},
 {"swamp-3238-observed-back",1435,-10017.910447761195,-3769.1542288557216,20.65020751953125,1435,-10102.6,-3512.3,"Horde",343.904,2},
 {"swamp-3271-anchor-out",1435,-9906.467661691542,-4079.6019900497513,19.743104934692383,1435,-9954.228855721392,-4071.6417910447763,"Alliance",58.28,2},
 {"swamp-3271-anchor-out",1435,-9906.467661691542,-4079.6019900497513,19.743104934692383,1435,-9954.228855721392,-4071.6417910447763,"Horde",58.28,2},
 {"swamp-3271-anchor-back",1435,-9954.228855721392,-4071.6417910447763,22.31292152404785,1435,-9906.467661691542,-4079.6019900497513,"Alliance",58.28,2},
 {"swamp-3271-anchor-back",1435,-9954.228855721392,-4071.6417910447763,22.31292152404785,1435,-9906.467661691542,-4079.6019900497513,"Horde",58.28,2},
}

local target,wrongChart
for _,q in ipairs(cases) do
 local status,path,m,w,work=run(q,"outdoors",q[9])
 assert(status=="routed" and path and math.abs(path.yards-q[10])<.001 and work<=q[11]+1,
  q[1].." "..q[9]..": expected witnessed route, got "..tostring(status).." / "..tostring(path and path.yards).." / "..work)
 assert(m>0 and w>0, "must draw verified geometry on both actual Lua map renderers")
 local pin=AT.snapshot.selected;local x,y=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-x)+math.abs(pin.y-y)<1e-10)
 local g=C_Map.GetUserWaypoint()
 local u,v=g.position:GetXY();assert(g.uiMapID==q[6] and u==x and v==y)
 if q[1]=="swamp-3026-anchor-out" and q[9]=="Horde" then target=q end
 if q[1]=="swamp-3238-adjacent-chart-out" and q[9]=="Horde" then wrongChart=q end
end
assert(target and wrongChart,"local and cross-chart requests must be present")
local function blank(q,reason,kind,faction,project)
 local status,p,m,w=run(q,kind or "outdoors",faction or "Alliance",project)
 assert(status==reason and not p and m==0 and w==0,q[1].." "..tostring(status)..", wanted "..reason..", control "..tostring(kind or "outdoors")..", build "..clientBuild..", label "..tostring(q.control))
end
blank(target,"interior","indoors")
blank(target,"interior","instance")
blank(wrongChart,"projection","outdoors","Horde","not-ready")
assert(run(wrongChart,"outdoors","Horde")=="routed")
local x={};for i,k in ipairs(target)do x[i]=k end;x[5]=x[5]+37
blank(x,"provider_missing")
clientBuild="71037";blank(target,"unreachable");clientBuild="71139"
local wet={"witnessed swim-only floor",1435,target[3],target[4],target[5],1435,-10350,-3766}
blank(wet,"offmesh")
local cliff={"Arathi-Hinterlands cliff",1417,-1011.4,-3671.6,82.85478210449219,1425,-544.3,-3859.1}
for _,side in ipairs({"Alliance","Horde"})do blank(cliff,"unreachable","outdoors",side) end
local data=AT.NQTDB.MapPinDryLinks[0]
local chosen
for _,row in ipairs(data.rows)do
 if row[7][1]==23 and row[7][2]==3026 then chosen=row;break end
end
assert(chosen)
local original=chosen[8][2];chosen[8][2]={1,1,1,1};target.control="scope";blank(target,"unreachable");chosen[8][2]=original
local gate=chosen[5]
local mid=math.max(1,math.floor(#gate/2));local a,b=gate[mid],gate[mid+1]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[0])do r[i]=v end;temp[0]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
target.control="hostile"
blank(target,"unreachable")
assert(run(target,"outdoors","Horde")=="routed")
AT.NQTDB.FactionSettlementHazards=hs
assert(run(target,"outdoors","Alliance")=="routed")
print("PASS "..#cases.." Swamp of Sorrows native pin routes through both actual maps; preserved the exact pin, terrain-qualified line, and hostile, wet-floor, version, chart and instance safeguards")
