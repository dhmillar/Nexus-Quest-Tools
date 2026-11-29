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
 [2482]={2482,1,3,1414,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},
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
 {"hyjal-19741-anchor-out",2482,4358.20895522388,-2559.2039800995026,1117.3494873046875,2482,4374.129353233831,-2559.2039800995026,"Alliance","routed",17.842,2},
 {"hyjal-19741-anchor-out",2482,4358.20895522388,-2559.2039800995026,1117.3494873046875,2482,4374.129353233831,-2559.2039800995026,"Horde","routed",17.842,2},
 {"hyjal-19741-anchor-back",2482,4374.129353233831,-2559.2039800995026,1107.23193359375,2482,4358.20895522388,-2559.2039800995026,"Alliance","routed",17.842,2},
 {"hyjal-19741-anchor-back",2482,4374.129353233831,-2559.2039800995026,1107.23193359375,2482,4358.20895522388,-2559.2039800995026,"Horde","routed",17.842,2},
 {"hyjal-19741-archive1-out",2482,4273.1,-2585.5,1128.969970703125,2482,4374.129353233831,-2559.2039800995026,"Alliance","routed",115.295,2},
 {"hyjal-19741-archive1-out",2482,4273.1,-2585.5,1128.969970703125,2482,4374.129353233831,-2559.2039800995026,"Horde","routed",115.295,2},
 {"hyjal-19741-archive1-back",2482,4374.129353233831,-2559.2039800995026,1107.23193359375,2482,4273.1,-2585.5,"Alliance","routed",115.295,2},
 {"hyjal-19741-archive1-back",2482,4374.129353233831,-2559.2039800995026,1107.23193359375,2482,4273.1,-2585.5,"Horde","routed",115.295,2},
 {"hyjal-19741-archive2-out",2482,4409,-2637.8,1116.306884765625,2482,4374.129353233831,-2559.2039800995026,"Alliance","routed",121.89,2},
 {"hyjal-19741-archive2-out",2482,4409,-2637.8,1116.306884765625,2482,4374.129353233831,-2559.2039800995026,"Horde","routed",121.89,2},
 {"hyjal-19741-archive2-back",2482,4374.129353233831,-2559.2039800995026,1107.23193359375,2482,4409,-2637.8,"Alliance","routed",121.89,2},
 {"hyjal-19741-archive2-back",2482,4374.129353233831,-2559.2039800995026,1107.23193359375,2482,4409,-2637.8,"Horde","routed",121.89,2},
 {"hyjal-19741-archive3-out",2482,4516,-2635.6,1122.30419921875,2482,4374.129353233831,-2559.2039800995026,"Alliance","routed",239.927,2},
 {"hyjal-19741-archive3-out",2482,4516,-2635.6,1122.30419921875,2482,4374.129353233831,-2559.2039800995026,"Horde","routed",239.927,2},
 {"hyjal-19741-archive3-back",2482,4374.129353233831,-2559.2039800995026,1107.23193359375,2482,4516,-2635.6,"Alliance","routed",239.927,2},
 {"hyjal-19741-archive3-back",2482,4374.129353233831,-2559.2039800995026,1107.23193359375,2482,4516,-2635.6,"Horde","routed",239.927,2},
 {"hyjal-19741-neighbor-out",2482,4358.20895522388,-2559.2039800995026,1117.3494873046875,2482,4382.089552238806,-2567.1641791044776,"Alliance","routed",29.099,2},
 {"hyjal-19741-neighbor-out",2482,4358.20895522388,-2559.2039800995026,1117.3494873046875,2482,4382.089552238806,-2567.1641791044776,"Horde","routed",29.099,2},
 {"hyjal-19741-neighbor-back",2482,4382.089552238806,-2567.1641791044776,1101.7796630859375,2482,4358.20895522388,-2559.2039800995026,"Alliance","routed",29.099,2},
 {"hyjal-19741-neighbor-back",2482,4382.089552238806,-2567.1641791044776,1101.7796630859375,2482,4358.20895522388,-2559.2039800995026,"Horde","routed",29.099,2},
 {"hyjal-20277-anchor-out",2482,4803.980099502488,-3172.139303482587,1131.2744140625,2482,4803.980099502488,-3188.0597014925374,"Alliance","routed",18.543,2},
 {"hyjal-20277-anchor-out",2482,4803.980099502488,-3172.139303482587,1131.2744140625,2482,4803.980099502488,-3188.0597014925374,"Horde","routed",18.543,2},
 {"hyjal-20277-anchor-back",2482,4803.980099502488,-3188.0597014925374,1141.6820068359375,2482,4803.980099502488,-3172.139303482587,"Alliance","routed",18.543,2},
 {"hyjal-20277-anchor-back",2482,4803.980099502488,-3188.0597014925374,1141.6820068359375,2482,4803.980099502488,-3172.139303482587,"Horde","routed",18.543,2},
 {"hyjal-20277-archive1-out",2482,4690.9,-3172.9,1052.08447265625,2482,4803.980099502488,-3188.0597014925374,"Alliance","routed",220.045,3},
 {"hyjal-20277-archive1-out",2482,4690.9,-3172.9,1052.08447265625,2482,4803.980099502488,-3188.0597014925374,"Horde","routed",220.045,3},
 {"hyjal-20277-archive1-back",2482,4803.980099502488,-3188.0597014925374,1141.6820068359375,2482,4690.9,-3172.9,"Alliance","routed",220.045,2},
 {"hyjal-20277-archive1-back",2482,4803.980099502488,-3188.0597014925374,1141.6820068359375,2482,4690.9,-3172.9,"Horde","routed",220.045,2},
 {"hyjal-20277-archive2-out",2482,4691,-3126,1055.1888427734375,2482,4803.980099502488,-3188.0597014925374,"Alliance","routed",195.599,2},
 {"hyjal-20277-archive2-out",2482,4691,-3126,1055.1888427734375,2482,4803.980099502488,-3188.0597014925374,"Horde","routed",195.599,2},
 {"hyjal-20277-archive2-back",2482,4803.980099502488,-3188.0597014925374,1141.6820068359375,2482,4691,-3126,"Alliance","routed",195.599,2},
 {"hyjal-20277-archive2-back",2482,4803.980099502488,-3188.0597014925374,1141.6820068359375,2482,4691,-3126,"Horde","routed",195.599,2},
 {"hyjal-20277-archive3-out",2482,4692.8,-3277,1040.713134765625,2482,4803.980099502488,-3188.0597014925374,"Alliance","routed",323.528,4},
 {"hyjal-20277-archive3-out",2482,4692.8,-3277,1040.713134765625,2482,4803.980099502488,-3188.0597014925374,"Horde","routed",323.528,4},
 {"hyjal-20277-archive3-back",2482,4803.980099502488,-3188.0597014925374,1141.6820068359375,2482,4692.8,-3277,"Alliance","routed",323.528,2},
 {"hyjal-20277-archive3-back",2482,4803.980099502488,-3188.0597014925374,1141.6820068359375,2482,4692.8,-3277,"Horde","routed",323.528,2},
 {"hyjal-20277-neighbor-out",2482,4803.980099502488,-3172.139303482587,1131.2744140625,2482,4819.900497512438,-3203.9800995024875,"Alliance","routed",45.721,2},
 {"hyjal-20277-neighbor-out",2482,4803.980099502488,-3172.139303482587,1131.2744140625,2482,4819.900497512438,-3203.9800995024875,"Horde","routed",45.721,2},
 {"hyjal-20277-neighbor-back",2482,4819.900497512438,-3203.9800995024875,1150.6060791015625,2482,4803.980099502488,-3172.139303482587,"Alliance","routed",45.721,2},
 {"hyjal-20277-neighbor-back",2482,4819.900497512438,-3203.9800995024875,1150.6060791015625,2482,4803.980099502488,-3172.139303482587,"Horde","routed",45.721,2},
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
  if q[1]=="hyjal-20277-anchor-out" and q[9]=="Horde" then target=q end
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
local cliff={"unproved 285-yard ridge",2482,4720.5,-2517.9,1156.5084228515625,2482,4925.1,-2493.3}
local cliffReverse={"unproved 285-yard ridge reverse",2482,4925.1,-2493.3,1441.71728515625,2482,4720.5,-2517.9}
for _,side in ipairs({"Alliance","Horde"})do
 blank(cliff,"unreachable","outdoors",side)
 blank(cliffReverse,"unreachable","outdoors",side)
end
local data=AT.NQTDB.MapPinDryLinks[1]
local chosen
for _,row in ipairs(data.rows)do
 if row[7][1]==19468 and row[7][2]==20277 then chosen=row;break end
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
print("PASS 40 recovered lower Mount Hyjal native pin routes on both actual maps, preserved four upper-ridge terrain negatives, exact pins and faction safeguards")
