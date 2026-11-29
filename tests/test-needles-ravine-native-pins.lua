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
 [1441]={1441,1,3,1414,-6899.9995117188,-4833.3330078125,-3966.6665039062,-433.33331298828},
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
 {"needles-6341-anchor-out",1441,-5122.388059701492,-1030.8457711442786,-5.265703201293945,1441,-5130.348258706468,-1102.4875621890546,"Alliance","routed",157.721,3},
 {"needles-6341-anchor-out",1441,-5122.388059701492,-1030.8457711442786,-5.265703201293945,1441,-5130.348258706468,-1102.4875621890546,"Horde","routed",157.721,3},
 {"needles-6341-anchor-back",1441,-5130.348258706468,-1102.4875621890546,48.726226806640625,1441,-5122.388059701492,-1030.8457711442786,"Alliance","routed",157.721,3},
 {"needles-6341-anchor-back",1441,-5130.348258706468,-1102.4875621890546,48.726226806640625,1441,-5122.388059701492,-1030.8457711442786,"Horde","routed",157.721,3},
 {"needles-6341-archive1-out",1441,-5059.7,-984.6,-5.09454870223999,1441,-5130.348258706468,-1102.4875621890546,"Alliance","routed",241.186,3},
 {"needles-6341-archive1-out",1441,-5059.7,-984.6,-5.09454870223999,1441,-5130.348258706468,-1102.4875621890546,"Horde","routed",241.186,3},
 {"needles-6341-archive1-back",1441,-5130.348258706468,-1102.4875621890546,48.726226806640625,1441,-5059.7,-984.6,"Alliance","routed",241.186,3},
 {"needles-6341-archive1-back",1441,-5130.348258706468,-1102.4875621890546,48.726226806640625,1441,-5059.7,-984.6,"Horde","routed",241.186,3},
 {"needles-6341-archive2-out",1441,-5130.1,-1356.2,-50.64422607421875,1441,-5130.348258706468,-1102.4875621890546,"Alliance","routed",885.259,11},
 {"needles-6341-archive2-out",1441,-5130.1,-1356.2,-50.64422607421875,1441,-5130.348258706468,-1102.4875621890546,"Horde","routed",885.259,11},
 {"needles-6341-archive2-back",1441,-5130.348258706468,-1102.4875621890546,48.726226806640625,1441,-5130.1,-1356.2,"Alliance","routed",885.259,7},
 {"needles-6341-archive2-back",1441,-5130.348258706468,-1102.4875621890546,48.726226806640625,1441,-5130.1,-1356.2,"Horde","routed",885.259,7},
 {"needles-6341-archive3-out",1441,-4898.4,-1360.7,-50.852691650390625,1441,-5130.348258706468,-1102.4875621890546,"Alliance","routed",875.367,12},
 {"needles-6341-archive3-out",1441,-4898.4,-1360.7,-50.852691650390625,1441,-5130.348258706468,-1102.4875621890546,"Horde","routed",875.367,12},
 {"needles-6341-archive3-back",1441,-5130.348258706468,-1102.4875621890546,48.726226806640625,1441,-4898.4,-1360.7,"Alliance","routed",875.367,8},
 {"needles-6341-archive3-back",1441,-5130.348258706468,-1102.4875621890546,48.726226806640625,1441,-4898.4,-1360.7,"Horde","routed",875.367,8},
 {"needles-6341-neighbor-out",1441,-5122.388059701492,-1030.8457711442786,-5.265703201293945,1441,-5146.268656716418,-1126.3681592039802,"Alliance","routed",188.196,3},
 {"needles-6341-neighbor-out",1441,-5122.388059701492,-1030.8457711442786,-5.265703201293945,1441,-5146.268656716418,-1126.3681592039802,"Horde","routed",188.196,3},
 {"needles-6341-neighbor-back",1441,-5146.268656716418,-1126.3681592039802,47.38846969604492,1441,-5122.388059701492,-1030.8457711442786,"Alliance","routed",188.196,3},
 {"needles-6341-neighbor-back",1441,-5146.268656716418,-1126.3681592039802,47.38846969604492,1441,-5122.388059701492,-1030.8457711442786,"Horde","routed",188.196,3},
}

local function blank(q,reason,kind,faction,project)
 local status,p,m,w=run(q,kind or "outdoors",faction or "Alliance",project)
 assert(status==reason and not p and m==0 and w==0,q[1].." "..tostring(status)..", wanted "..reason..", "..tostring(kind or "outdoors")..", "..clientBuild..", "..tostring(q.control))
end
local function yes(q,faction)
 local s,path,m,w,work=run(q,"outdoors",faction or q[9])
 assert(s=="routed" and path and math.abs(path.yards-q[11])<.001 and work<=q[12]+1,
  q[1].." "..q[9]..": expected witnessed route, got "..tostring(s).." / "..tostring(path and path.yards).." / "..work)
 assert(m>0 and w>0, "must draw verified geometry on both actual Lua map renderers")
 local pin=AT.snapshot.selected;local x,y=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-x)+math.abs(pin.y-y)<1e-10)
 local g=C_Map.GetUserWaypoint()
 local u,v=g.position:GetXY();assert(g.uiMapID==q[6] and u==x and v==y)
end
local target
for _,q in ipairs(cases) do
 if q[10]=="routed" then
  yes(q)
  if q[1]=="needles-6341-anchor-out" and q[9]=="Horde" then target=q end
 else blank(q,q[10],"outdoors",q[9]) end
end
assert(target,"local positive control must be present")
blank(target,"interior","indoors")
blank(target,"interior","instance")
blank(target,"not_walking","swimming")
blank(target,"projection","outdoors","Horde","not-ready")
yes(target,"Horde")
local x={};for i,k in ipairs(target)do x[i]=k end;x[5]=x[5]+37
blank(x,"provider_missing")
clientBuild="71037";blank(target,"unreachable");clientBuild="71139"
local cliff={"unproved northern plateau descent",1441,-4757.2,-2109.4,83.2058334350586,1441,-5104,-2336.2}
local cliffReverse={"unproved northern plateau ascent",1441,-5104,-2336.2,-54.54721450805664,1441,-4757.2,-2109.4}
for _,side in ipairs({"Alliance","Horde"})do
 blank(cliff,"unreachable","outdoors",side)
 blank(cliffReverse,"unreachable","outdoors",side)
end
local data=AT.NQTDB.MapPinDryLinks[1]
local chosen
for _,row in ipairs(data.rows)do
 if row[7][1]==979 and row[7][2]==6341 then chosen=row;break end
end
assert(chosen)
local original=chosen[8][2];chosen[8][2]={1,1,1,1};target.control="scope";blank(target,"unreachable");chosen[8][2]=original
local gate=chosen[5]
local mid=math.max(1,math.floor(#gate/2));local a,b=gate[mid],gate[mid+1]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[1])do r[i]=v end;temp[1]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
target.control="hostile"
blank(target,"unreachable")
yes(target,"Horde")
AT.NQTDB.FactionSettlementHazards=hs
yes(target,"Alliance")
print("PASS 20 recovered Thousand Needles ravine native pin routes on both actual maps; four lift/plateau exclusions, exact pins and faction safeguards")
