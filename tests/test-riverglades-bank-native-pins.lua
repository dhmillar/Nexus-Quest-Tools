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
 {"rank-1-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7924.4,-4779.1,"Alliance","hostile_settlement",0,0},
 {"rank-1-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7924.4,-4779.1,"Horde","routed",148.965,6},
 {"rank-1-back",2548,-7924.4,-4779.1,21.653528213500977,2548,-7795.7,-4740.2,"Alliance","hostile_settlement",0,0},
 {"rank-1-back",2548,-7924.4,-4779.1,21.653528213500977,2548,-7795.7,-4740.2,"Horde","routed",148.965,6},
 {"diverse-origin-2-out",2548,-7945,-4480.3,31.801088333129883,2548,-7944.2,-4767.6,"Alliance","hostile_settlement",0,0},
 {"diverse-origin-2-out",2548,-7945,-4480.3,31.801088333129883,2548,-7944.2,-4767.6,"Horde","routed",1149.233,6},
 {"diverse-origin-2-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7945,-4480.3,"Alliance","hostile_settlement",0,0},
 {"diverse-origin-2-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7945,-4480.3,"Horde","routed",1149.233,7},
 {"diverse-origin-3-out",2548,-7955.1,-4399.6,32.03914260864258,2548,-7944.2,-4767.6,"Alliance","hostile_settlement",0,0},
 {"diverse-origin-3-out",2548,-7955.1,-4399.6,32.03914260864258,2548,-7944.2,-4767.6,"Horde","routed",1208.818,6},
 {"diverse-origin-3-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7955.1,-4399.6,"Alliance","hostile_settlement",0,0},
 {"diverse-origin-3-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7955.1,-4399.6,"Horde","routed",1208.818,6},
 {"diverse-origin-4-out",2548,-7942.6,-4390.1,32.18247985839844,2548,-7944.2,-4767.6,"Alliance","hostile_settlement",0,0},
 {"diverse-origin-4-out",2548,-7942.6,-4390.1,32.18247985839844,2548,-7944.2,-4767.6,"Horde","routed",1210.183,6},
 {"diverse-origin-4-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7942.6,-4390.1,"Alliance","hostile_settlement",0,0},
 {"diverse-origin-4-back",2548,-7944.2,-4767.6,22.07145881652832,2548,-7942.6,-4390.1,"Horde","routed",1210.183,6},
 {"diverse-origin-5-out",2548,-8025.9,-4100,24.01551628112793,2548,-8137.5,-4747.8,"Alliance","routed",1731.556,9},
 {"diverse-origin-5-out",2548,-8025.9,-4100,24.01551628112793,2548,-8137.5,-4747.8,"Horde","routed",1731.556,9},
 {"diverse-origin-5-back",2548,-8137.5,-4747.8,33.6120491027832,2548,-8025.9,-4100,"Alliance","routed",1731.556,11},
 {"diverse-origin-5-back",2548,-8137.5,-4747.8,33.6120491027832,2548,-8025.9,-4100,"Horde","routed",1731.556,12},
 {"diverse-destination-6-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7939.1,-4773.3,"Alliance","hostile_settlement",0,0},
 {"diverse-destination-6-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7939.1,-4773.3,"Horde","routed",885.084,6},
 {"diverse-destination-6-back",2548,-7939.1,-4773.3,21.934947967529297,2548,-7795.7,-4740.2,"Alliance","hostile_settlement",0,0},
 {"diverse-destination-6-back",2548,-7939.1,-4773.3,21.934947967529297,2548,-7795.7,-4740.2,"Horde","routed",885.084,6},
 {"diverse-destination-7-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7940.2,-4774.8,"Alliance","hostile_settlement",0,0},
 {"diverse-destination-7-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7940.2,-4774.8,"Horde","routed",885.084,6},
 {"diverse-destination-7-back",2548,-7940.2,-4774.8,22.101224899291992,2548,-7795.7,-4740.2,"Alliance","hostile_settlement",0,0},
 {"diverse-destination-7-back",2548,-7940.2,-4774.8,22.101224899291992,2548,-7795.7,-4740.2,"Horde","routed",885.084,6},
 {"diverse-destination-8-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7952.1,-4783.1,"Alliance","hostile_settlement",0,0},
 {"diverse-destination-8-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7952.1,-4783.1,"Horde","routed",896.341,6},
 {"diverse-destination-8-back",2548,-7952.1,-4783.1,23.492197036743164,2548,-7795.7,-4740.2,"Alliance","hostile_settlement",0,0},
 {"diverse-destination-8-back",2548,-7952.1,-4783.1,23.492197036743164,2548,-7795.7,-4740.2,"Horde","routed",896.341,6},
 {"diverse-destination-9-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7649.3,-4914.8,"Alliance","routed",1181.874,12},
 {"diverse-destination-9-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7649.3,-4914.8,"Horde","routed",1181.874,13},
 {"diverse-destination-9-back",2548,-7649.3,-4914.8,17.45134735107422,2548,-7795.7,-4740.2,"Alliance","routed",1181.874,10},
 {"diverse-destination-9-back",2548,-7649.3,-4914.8,17.45134735107422,2548,-7795.7,-4740.2,"Horde","routed",1181.874,10},
 {"diverse-destination-10-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8133,-4769.5,"Alliance","routed",1062.471,6},
 {"diverse-destination-10-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8133,-4769.5,"Horde","routed",1062.471,6},
 {"diverse-destination-10-back",2548,-8133,-4769.5,29.607864379882812,2548,-7795.7,-4740.2,"Alliance","routed",1062.471,9},
 {"diverse-destination-10-back",2548,-8133,-4769.5,29.607864379882812,2548,-7795.7,-4740.2,"Horde","routed",1062.471,10},
 {"diverse-destination-11-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7946.8,-5086.8,"Alliance","routed",865.066,6},
 {"diverse-destination-11-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7946.8,-5086.8,"Horde","routed",865.066,6},
 {"diverse-destination-11-back",2548,-7946.8,-5086.8,41.13108444213867,2548,-7795.7,-4740.2,"Alliance","routed",865.066,6},
 {"diverse-destination-11-back",2548,-7946.8,-5086.8,41.13108444213867,2548,-7795.7,-4740.2,"Horde","routed",865.066,6},
 {"diverse-destination-12-out",2548,-7945,-4480.3,31.801088333129883,2548,-8190.6,-4791.1,"Alliance","routed",1383.708,9},
 {"diverse-destination-12-out",2548,-7945,-4480.3,31.801088333129883,2548,-8190.6,-4791.1,"Horde","routed",1383.708,9},
 {"diverse-destination-12-back",2548,-8190.6,-4791.1,46.491825103759766,2548,-7945,-4480.3,"Alliance","routed",1383.708,13},
 {"diverse-destination-12-back",2548,-8190.6,-4791.1,46.491825103759766,2548,-7945,-4480.3,"Horde","routed",1383.708,13},
 {"diverse-destination-13-out",2548,-7945,-4480.3,31.801088333129883,2548,-8208.1,-4778.7,"Alliance","routed",1406.223,7},
 {"diverse-destination-13-out",2548,-7945,-4480.3,31.801088333129883,2548,-8208.1,-4778.7,"Horde","routed",1406.223,8},
 {"diverse-destination-13-back",2548,-8208.1,-4778.7,46.779762268066406,2548,-7945,-4480.3,"Alliance","routed",1406.223,13},
 {"diverse-destination-13-back",2548,-8208.1,-4778.7,46.779762268066406,2548,-7945,-4480.3,"Horde","routed",1406.223,14},
 {"diverse-destination-14-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8222.6,-4816.3,"Alliance","routed",1130.25,7},
 {"diverse-destination-14-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8222.6,-4816.3,"Horde","routed",1130.25,7},
 {"diverse-destination-14-back",2548,-8222.6,-4816.3,34.374874114990234,2548,-7795.7,-4740.2,"Alliance","routed",1130.25,12},
 {"diverse-destination-14-back",2548,-8222.6,-4816.3,34.374874114990234,2548,-7795.7,-4740.2,"Horde","routed",1130.25,12},
 {"diverse-destination-15-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8223.2,-4830.6,"Alliance","routed",1134.913,8},
 {"diverse-destination-15-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8223.2,-4830.6,"Horde","routed",1134.913,8},
 {"diverse-destination-15-back",2548,-8223.2,-4830.6,29.73824691772461,2548,-7795.7,-4740.2,"Alliance","routed",1134.913,12},
 {"diverse-destination-15-back",2548,-8223.2,-4830.6,29.73824691772461,2548,-7795.7,-4740.2,"Horde","routed",1134.913,12},
 {"diverse-destination-16-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8232.8,-4822.6,"Alliance","routed",1146.17,7},
 {"diverse-destination-16-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8232.8,-4822.6,"Horde","routed",1146.17,7},
 {"diverse-destination-16-back",2548,-8232.8,-4822.6,30.523067474365234,2548,-7795.7,-4740.2,"Alliance","routed",1146.17,12},
 {"diverse-destination-16-back",2548,-8232.8,-4822.6,30.523067474365234,2548,-7795.7,-4740.2,"Horde","routed",1146.17,13},
 {"diverse-destination-17-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7453.9,-5097.5,"Alliance","routed",1083.854,8},
 {"diverse-destination-17-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7453.9,-5097.5,"Horde","routed",1083.854,8},
 {"diverse-destination-17-back",2548,-7453.9,-5097.5,65.85137176513672,2548,-7795.7,-4740.2,"Alliance","routed",1083.854,8},
 {"diverse-destination-17-back",2548,-7453.9,-5097.5,65.85137176513672,2548,-7795.7,-4740.2,"Horde","routed",1083.854,8},
 {"diverse-destination-18-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7631.7,-5214.3,"Alliance","routed",1012.213,6},
 {"diverse-destination-18-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-7631.7,-5214.3,"Horde","routed",1012.213,6},
 {"diverse-destination-18-back",2548,-7631.7,-5214.3,56.307090759277344,2548,-7795.7,-4740.2,"Alliance","routed",1012.213,6},
 {"diverse-destination-18-back",2548,-7631.7,-5214.3,56.307090759277344,2548,-7795.7,-4740.2,"Horde","routed",1012.213,6},
 {"diverse-destination-19-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8241.6,-4981.3,"Alliance","routed",1094.78,7},
 {"diverse-destination-19-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8241.6,-4981.3,"Horde","routed",1094.78,7},
 {"diverse-destination-19-back",2548,-8241.6,-4981.3,23.83677864074707,2548,-7795.7,-4740.2,"Alliance","routed",1094.78,9},
 {"diverse-destination-19-back",2548,-8241.6,-4981.3,23.83677864074707,2548,-7795.7,-4740.2,"Horde","routed",1094.78,9},
 {"diverse-destination-20-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8042.3,-5196.9,"Alliance","routed",1008.115,6},
 {"diverse-destination-20-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8042.3,-5196.9,"Horde","routed",1008.115,6},
 {"diverse-destination-20-back",2548,-8042.3,-5196.9,40.94994354248047,2548,-7795.7,-4740.2,"Alliance","routed",1008.115,6},
 {"diverse-destination-20-back",2548,-8042.3,-5196.9,40.94994354248047,2548,-7795.7,-4740.2,"Horde","routed",1008.115,6},
 {"diverse-destination-21-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8036.4,-5200.3,"Alliance","routed",1012.778,6},
 {"diverse-destination-21-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8036.4,-5200.3,"Horde","routed",1012.778,6},
 {"diverse-destination-21-back",2548,-8036.4,-5200.3,41.339046478271484,2548,-7795.7,-4740.2,"Alliance","routed",1012.778,6},
 {"diverse-destination-21-back",2548,-8036.4,-5200.3,41.339046478271484,2548,-7795.7,-4740.2,"Horde","routed",1012.778,6},
 {"diverse-destination-22-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8229.8,-5050.1,"Alliance","routed",1108.535,8},
 {"diverse-destination-22-out",2548,-7795.7,-4740.2,12.428214073181152,2548,-8229.8,-5050.1,"Horde","routed",1108.535,8},
 {"diverse-destination-22-back",2548,-8229.8,-5050.1,33.00027847290039,2548,-7795.7,-4740.2,"Alliance","routed",1108.535,10},
 {"diverse-destination-22-back",2548,-8229.8,-5050.1,33.00027847290039,2548,-7795.7,-4740.2,"Horde","routed",1108.535,10},
 {"span-23-out",2548,-8025.9,-4100,24.01551628112793,2548,-7382.2,-5556.5,"Alliance","routed",2165.836,21},
 {"span-23-out",2548,-8025.9,-4100,24.01551628112793,2548,-7382.2,-5556.5,"Horde","routed",2165.836,21},
 {"span-23-back",2548,-7382.2,-5556.5,77.17535400390625,2548,-8025.9,-4100,"Alliance","routed",2165.836,12},
 {"span-23-back",2548,-7382.2,-5556.5,77.17535400390625,2548,-8025.9,-4100,"Horde","routed",2165.836,12},
}

local function blank(q,reason,kind,faction,project)
 local status,p,m,w=run(q,kind or "outdoors",faction or "Alliance",project)
 assert(status==reason and not p and m==0 and w==0,q[1].." "..tostring(status)..", wanted "..reason..", "..tostring(kind or "outdoors")..", "..clientBuild..", "..tostring(q.control))
end
local function yes(q,faction)
 local s,path,m,w,work=run(q,"outdoors",faction or q[9])
 assert(s=="routed" and path and math.abs(path.yards-q[11])<.001 and work<=q[12]+2,
  q[1].." "..q[9]..": expected witnessed route, got "..tostring(s).." / "..tostring(path and path.yards).." / "..work)
 assert(m>0 and w>0,"must draw verified geometry on both actual Lua map renderers")
 local pin=AT.snapshot.selected;local x,y=norm(q[6],q[7],q[8])
 assert(pin.map==q[6] and math.abs(pin.x-x)+math.abs(pin.y-y)<1e-10)
 local g=C_Map.GetUserWaypoint()
 local u,v=g.position:GetXY();assert(g.uiMapID==q[6] and u==x and v==y)
end
local target,span
for _,q in ipairs(cases) do
 if q[10]=="routed" then
  yes(q)
  if q[1]=="rank-1-out" and q[9]=="Horde" then target=q end
  if q[1]=="span-23-out" and q[9]=="Horde" then span=q end
 else blank(q,q[10],"outdoors",q[9]) end
end
assert(target and span,"highest-ranked signed control and neutral guard sample must be present")
blank(target,"interior","indoors")
blank(target,"interior","instance")
blank(target,"not_walking","swimming")
blank(target,"projection","outdoors","Horde","not-ready")
yes(target,"Horde")
local x={};for i,k in ipairs(target)do x[i]=k end;x[5]=x[5]+37
blank(x,"provider_missing")
clientBuild="71037";blank(target,"unreachable","outdoors","Horde");clientBuild="71139"
local data=AT.NQTDB.MapPinDryLinks[0]
local chosen,shortcut
for _,row in ipairs(data.rows)do
 if row[7] and row[7][1]==23 and row[7][2]==4171 then
  if #row[5]==98 then chosen=row
  elseif row[6]==2 and row[9]=="exact-pair" and row[11] and row[11][1]==2548 then shortcut=row end
 end
end
assert(chosen and shortcut,"expected both the 98-vertex Riverglades bank connector and the exact Horde shortcut")
-- Exercise the previous connector/provider and guard controls in isolation.
local savedShortcutFaction=shortcut[6]
shortcut[6]=0
local gate=chosen[5]
local ordinary
local ordinaryData=AT.NQTDB.LocalDryContours and AT.NQTDB.LocalDryContours[0]
if ordinaryData then
 for _,row in ipairs(ordinaryData.rows)do
  if row[7] and row[7][1]==23 and row[7][2]==4171 then ordinary=row;break end
 end
end
local original=chosen[8][2]
local ordinaryScope=ordinary and ordinary[8][2]
chosen[8][2]={1,1,1,1};target.control="scope"
if ordinary then
 assert(data.build==ordinaryData.build and ordinary[1]==chosen[1] and ordinary[2]==chosen[2]
  and ordinary[3]==chosen[3] and ordinary[4]==chosen[4] and #ordinary[5]==#gate)
 for i=1,#gate do assert(gate[i][1]==ordinary[5][i][1] and gate[i][2]==ordinary[5][i][2])end
 for k=1,4 do assert(chosen[8][1][k]==ordinary[8][1][k] and original[k]==ordinaryScope[k])end
 local s,path,m,w,work=run(target,"outdoors","Horde")
 assert(s=="routed" and path and m>0 and w>0 and work<300,"authorized ordinary fallback after provider-specific exclusion")
 local v=AT.snapshot.selected;local a,b=norm(target[6],target[7],target[8])
 assert(v.map==target[6] and math.abs(v.x-a)+math.abs(v.y-b)<1e-10)
 local hits=0
 for _,g in ipairs(gate)do
  for _,p in ipairs(path.waypoints)do
   local _,pos=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y))
   local x,y=pos:GetXY()
   if (x-g[1])^2+(y-g[2])^2<.005^2 then hits=hits+1;break end
  end
 end
 assert(hits>=#gate-1,"the alternate provider must use the same signed terrain")
 ordinary[8][2]={1,1,1,1}
end
blank(target,"unreachable","outdoors","Horde")
chosen[8][2]=original
if ordinary then ordinary[8][2]=ordinaryScope end
local mid=math.floor(#gate/2);local a,b=gate[mid],gate[mid+1]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[0])do r[i]=v end;temp[0]=r
r[#r+1]={1,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
span.control="hostile"
blank(span,"unreachable","outdoors","Horde")
yes(span,"Alliance")
AT.NQTDB.FactionSettlementHazards=hs
yes(span,"Horde")
shortcut[6]=savedShortcutFaction
yes(target,"Horde")
print("PASS Riverglades signed bank bypass: 78 restored, 14 hostile exclusions preserved; actual minimap and world map renderers, exact pin, travel and projection safeguards")
