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
 [1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},
 [2548]={2548,0,3,1415,-9700.0,-6741.666015625,-6466.666015625,-1891.666015625},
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
 {"rank-1-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7924.4,-4779.1,"Alliance","hostile_settlement"},
 {"rank-1-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7924.4,-4779.1,"Horde","routed"},
 {"rank-1-back",2548,-7924.4,-4779.1,21.653528213500977,2548,-7795.7,-4740.2,"Alliance","hostile_settlement"},
 {"rank-1-back",2548,-7924.4,-4779.1,21.653528213500977,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-origin-2-out",2548,-7945.0,-4480.3,31.801088333129883,2548,-7944.2,-4767.6,"Alliance","hostile_settlement"},
 {"diverse-origin-2-out",2548,-7945.0,-4480.3,31.801088333129883,2548,-7944.2,-4767.6,"Horde","routed"},
 {"diverse-origin-2-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7945.0,-4480.3,"Alliance","hostile_settlement"},
 {"diverse-origin-2-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7945.0,-4480.3,"Horde","routed"},
 {"diverse-origin-3-out",2548,-7955.1,-4399.6,32.03914260864258,2548,-7944.2,-4767.6,"Alliance","hostile_settlement"},
 {"diverse-origin-3-out",2548,-7955.1,-4399.6,32.03914260864258,2548,-7944.2,-4767.6,"Horde","routed"},
 {"diverse-origin-3-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7955.1,-4399.6,"Alliance","hostile_settlement"},
 {"diverse-origin-3-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7955.1,-4399.6,"Horde","routed"},
 {"diverse-origin-4-out",2548,-7942.6,-4390.1,32.18247985839844,2548,-7944.2,-4767.6,"Alliance","hostile_settlement"},
 {"diverse-origin-4-out",2548,-7942.6,-4390.1,32.18247985839844,2548,-7944.2,-4767.6,"Horde","routed"},
 {"diverse-origin-4-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7942.6,-4390.1,"Alliance","hostile_settlement"},
 {"diverse-origin-4-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7942.6,-4390.1,"Horde","routed"},
 {"diverse-origin-5-out",2548,-8025.9,-4100.0,24.01551628112793,2548,-8137.5,-4747.8,"Alliance","routed"},
 {"diverse-origin-5-out",2548,-8025.9,-4100.0,24.01551628112793,2548,-8137.5,-4747.8,"Horde","routed"},
 {"diverse-origin-5-back",2548,-8137.5,-4747.8,33.6120491027832,2548,-8025.9,-4100.0,"Alliance","routed"},
 {"diverse-origin-5-back",2548,-8137.5,-4747.8,33.6120491027832,2548,-8025.9,-4100.0,"Horde","routed"},
 {"diverse-destination-6-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7939.1,-4773.3,"Alliance","hostile_settlement"},
 {"diverse-destination-6-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7939.1,-4773.3,"Horde","routed"},
 {"diverse-destination-6-back",2548,-7939.1,-4773.3,21.934947967529297,2548,-7795.7,-4740.2,"Alliance","hostile_settlement"},
 {"diverse-destination-6-back",2548,-7939.1,-4773.3,21.934947967529297,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-7-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7940.2,-4774.8,"Alliance","hostile_settlement"},
 {"diverse-destination-7-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7940.2,-4774.8,"Horde","routed"},
 {"diverse-destination-7-back",2548,-7940.2,-4774.8,22.101224899291992,2548,-7795.7,-4740.2,"Alliance","hostile_settlement"},
 {"diverse-destination-7-back",2548,-7940.2,-4774.8,22.101224899291992,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-8-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7952.1,-4783.1,"Alliance","hostile_settlement"},
 {"diverse-destination-8-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7952.1,-4783.1,"Horde","routed"},
 {"diverse-destination-8-back",2548,-7952.1,-4783.1,23.492197036743164,2548,-7795.7,-4740.2,"Alliance","hostile_settlement"},
 {"diverse-destination-8-back",2548,-7952.1,-4783.1,23.492197036743164,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-9-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7649.3,-4914.8,"Alliance","routed"},
 {"diverse-destination-9-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7649.3,-4914.8,"Horde","routed"},
 {"diverse-destination-9-back",2548,-7649.3,-4914.8,17.45134735107422,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-9-back",2548,-7649.3,-4914.8,17.45134735107422,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-10-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8133.0,-4769.5,"Alliance","routed"},
 {"diverse-destination-10-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8133.0,-4769.5,"Horde","routed"},
 {"diverse-destination-10-back",2548,-8133.0,-4769.5,29.607864379882812,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-10-back",2548,-8133.0,-4769.5,29.607864379882812,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-11-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7946.8,-5086.8,"Alliance","routed"},
 {"diverse-destination-11-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7946.8,-5086.8,"Horde","routed"},
 {"diverse-destination-11-back",2548,-7946.8,-5086.8,41.13108444213867,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-11-back",2548,-7946.8,-5086.8,41.13108444213867,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-12-out",2548,-7945.0,-4480.3,31.801088333129883,2548,-8190.6,-4791.1,"Alliance","routed"},
 {"diverse-destination-12-out",2548,-7945.0,-4480.3,31.801088333129883,2548,-8190.6,-4791.1,"Horde","routed"},
 {"diverse-destination-12-back",2548,-8190.6,-4791.1,46.491825103759766,2548,-7945.0,-4480.3,"Alliance","routed"},
 {"diverse-destination-12-back",2548,-8190.6,-4791.1,46.491825103759766,2548,-7945.0,-4480.3,"Horde","routed"},
 {"diverse-destination-13-out",2548,-7945.0,-4480.3,31.801088333129883,2548,-8208.1,-4778.7,"Alliance","routed"},
 {"diverse-destination-13-out",2548,-7945.0,-4480.3,31.801088333129883,2548,-8208.1,-4778.7,"Horde","routed"},
 {"diverse-destination-13-back",2548,-8208.1,-4778.7,46.779762268066406,2548,-7945.0,-4480.3,"Alliance","routed"},
 {"diverse-destination-13-back",2548,-8208.1,-4778.7,46.779762268066406,2548,-7945.0,-4480.3,"Horde","routed"},
 {"diverse-destination-14-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8222.6,-4816.3,"Alliance","routed"},
 {"diverse-destination-14-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8222.6,-4816.3,"Horde","routed"},
 {"diverse-destination-14-back",2548,-8222.6,-4816.3,34.374874114990234,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-14-back",2548,-8222.6,-4816.3,34.374874114990234,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-15-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8223.2,-4830.6,"Alliance","routed"},
 {"diverse-destination-15-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8223.2,-4830.6,"Horde","routed"},
 {"diverse-destination-15-back",2548,-8223.2,-4830.6,29.73824691772461,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-15-back",2548,-8223.2,-4830.6,29.73824691772461,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-16-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8232.8,-4822.6,"Alliance","routed"},
 {"diverse-destination-16-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8232.8,-4822.6,"Horde","routed"},
 {"diverse-destination-16-back",2548,-8232.8,-4822.6,30.523067474365234,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-16-back",2548,-8232.8,-4822.6,30.523067474365234,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-17-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7453.9,-5097.5,"Alliance","routed"},
 {"diverse-destination-17-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7453.9,-5097.5,"Horde","routed"},
 {"diverse-destination-17-back",2548,-7453.9,-5097.5,65.85137176513672,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-17-back",2548,-7453.9,-5097.5,65.85137176513672,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-18-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7631.7,-5214.3,"Alliance","routed"},
 {"diverse-destination-18-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7631.7,-5214.3,"Horde","routed"},
 {"diverse-destination-18-back",2548,-7631.7,-5214.3,56.307090759277344,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-18-back",2548,-7631.7,-5214.3,56.307090759277344,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-19-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8241.6,-4981.3,"Alliance","routed"},
 {"diverse-destination-19-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8241.6,-4981.3,"Horde","routed"},
 {"diverse-destination-19-back",2548,-8241.6,-4981.3,23.83677864074707,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-19-back",2548,-8241.6,-4981.3,23.83677864074707,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-20-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8042.3,-5196.9,"Alliance","routed"},
 {"diverse-destination-20-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8042.3,-5196.9,"Horde","routed"},
 {"diverse-destination-20-back",2548,-8042.3,-5196.9,40.94994354248047,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-20-back",2548,-8042.3,-5196.9,40.94994354248047,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-21-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8036.4,-5200.3,"Alliance","routed"},
 {"diverse-destination-21-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8036.4,-5200.3,"Horde","routed"},
 {"diverse-destination-21-back",2548,-8036.4,-5200.3,41.339046478271484,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-21-back",2548,-8036.4,-5200.3,41.339046478271484,2548,-7795.7,-4740.2,"Horde","routed"},
 {"diverse-destination-22-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8229.8,-5050.1,"Alliance","routed"},
 {"diverse-destination-22-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8229.8,-5050.1,"Horde","routed"},
 {"diverse-destination-22-back",2548,-8229.8,-5050.1,33.00027847290039,2548,-7795.7,-4740.2,"Alliance","routed"},
 {"diverse-destination-22-back",2548,-8229.8,-5050.1,33.00027847290039,2548,-7795.7,-4740.2,"Horde","routed"},
 {"span-23-out",2548,-8025.9,-4100.0,24.01551628112793,2548,-7382.2,-5556.5,"Alliance","routed"},
 {"span-23-out",2548,-8025.9,-4100.0,24.01551628112793,2548,-7382.2,-5556.5,"Horde","routed"},
 {"span-23-back",2548,-7382.2,-5556.5,77.17535400390625,2548,-8025.9,-4100.0,"Alliance","routed"},
 {"span-23-back",2548,-7382.2,-5556.5,77.17535400390625,2548,-8025.9,-4100.0,"Horde","routed"},
}
local function point(m,x,y)
 local u,v=norm(m,x,y);return {map=m,x=u,y=v}
end
local function onContour(path,gate)
 local rows={}
 for _,p in ipairs(path.waypoints)do
  local a,b=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y));assert(a==0)
  local u,v=b:GetXY(); rows[#rows+1]={u,v}
 end
 local limit=0
 for _,g in ipairs(gate)do
  for _,p in ipairs(rows)do
   if (g[1]-p[1])^2+(g[2]-p[2])^2<.005^2 then limit=limit+1;break end
  end
 end
 assert(limit>=#gate-1,"ordinary route must use the signed dry hillside shape")
end
local function ticket(q,faction)
 N,m,x,y,z,tm,tx,ty=q[1],q[2],q[3],q[4],q[5],q[6],q[7],q[8]
 world=0;t=t+40;mode="outdoors";indoors=false;instance=false;side=faction or q[9];crossProject="available"
 local from,to=point(m,x,y),point(tm,tx,ty)
 return from,to,assert(AT.GetBundledWalkingAPI(from),"stock world-0 ground provider")
end

local function quest(q,gate,accept,faction)
 local from,to,api=ticket(q,faction)
 local E,errorR
 local ework,pwork
 local c,ewhy=api.EstimateWalks("ordinary quest estimates",from,{to},function(r,w)E,errorR=r,w end)
 if c then ework=drain() end
 if not accept then
  assert(E and E[1]==false or not c and ewhy=="hostile_settlement",
   q[1].." "..tostring(faction or q[9]).." must not estimate through a prohibited corridor: "..tostring(E and E[1]).."/"..tostring(ewhy))
  local abort,why=api.WalkPath("ordinary quest objective",from,to,function()error("forbidden route produced")end)
  assert(not abort and (why=="unreachable" or why=="hostile_settlement"))
  drain();return
 end
 assert(E and type(E[1])=="number" and E[1]>490 and not errorR and ework<300,
  q[1].." estimate unavailable "..tostring(E and E[1]).."/"..tostring(errorR or ewhy))
 local path,fail
 assert(api.WalkPath("ordinary quest objective",from,to,function(r,w)path,fail=r,w end))
 pwork=drain()
 assert(path and not fail and pwork<300 and math.abs(path.yards-E[1])<.001,
  q[1].." estimated distance mismatch "..tostring(path and path.yards).."/"..tostring(E[1]).."/"..tostring(fail))
 onContour(path,gate)
 for i=2,#path.waypoints do
  assert(path.cumulativeYards[i]>path.cumulativeYards[i-1])
  assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]))
 end
 assert(path.cumulativeYards[#path.waypoints]==path.yards)
 return ework,pwork,path.yards
end
if os.getenv("NQT_EXPECT_STOCK")=="1" then
 for _,q in ipairs(cases)do quest(q,nil,false) end
 print("PASS stock ordinary Riverglades cohorts do not claim a path without the signed bypass")
 return
end
local r=AT.NQTDB.LocalDryContours[0]
local direct
for _,e in ipairs(r.rows)do if e[7] and e[7][1]==23 and e[7][2]==4171 then direct=e;break end end
assert(direct and #direct[5]==98,"signed bank bypass must be present for ordinary quest paths")
local target,span,gate=nil,nil,direct[5]
local found,guarded,maxE,maxP,maxDist=0,0,0,0,0
for _,q in ipairs(cases) do
 if q[10]=="routed" then
  local e,p,d=quest(q,gate,true)
  found=found+1;maxE=math.max(maxE,e);maxP=math.max(maxP,p);maxDist=math.max(maxDist,d)
  if q[1]=="rank-1-out" and q[9]=="Horde" then target=q end
  if q[1]=="span-23-out" and q[9]=="Horde" then span=q end
 else quest(q,gate,false);guarded=guarded+1 end
end
assert(target and span and found==78 and guarded==14)
clientBuild="71037";quest(target,gate,false,"Horde");clientBuild="71139"
local rect=direct[8][1];direct[8][1]={1,1,1,1};quest(target,gate,false,"Horde");direct[8][1]=rect
local mid=math.max(1,math.floor(#gate/2));local a,b=gate[mid],gate[mid+1]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[0])do r[i]=v end;temp[0]=r
r[#r+1]={1,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
quest(span,gate,false,"Horde")
quest(span,gate,true,"Alliance")
AT.NQTDB.FactionSettlementHazards=hs
quest(span,gate,true,"Horde")
print(("PASS %d ordinary Riverglades EstimateWalks/WalkPath cases and %d hostile exclusions, peak %d/%d callbacks and %.3f yards"):format(found,guarded,maxE,maxP,maxDist))
