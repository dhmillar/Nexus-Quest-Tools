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
 {"10661-10661-1-out",1425,337.3,-2878,116.67811584472656,1425,298.8,-2818.6,"Alliance","routed",72.208,1},
 {"10661-10661-1-out",1425,337.3,-2878,116.67811584472656,1425,298.8,-2818.6,"Horde","routed",72.208,1},
 {"10661-10661-1-back",1425,298.8,-2818.6,113.6352310180664,1425,337.3,-2878,"Alliance","routed",72.208,1},
 {"10661-10661-1-back",1425,298.8,-2818.6,113.6352310180664,1425,337.3,-2878,"Horde","routed",72.208,1},
 {"10661-10661-2-out",1425,223.1,-2601.9,159.9705352783203,1425,342.9,-4103.3,"Alliance","routed",2179.357,26},
 {"10661-10661-2-out",1425,223.1,-2601.9,159.9705352783203,1425,342.9,-4103.3,"Horde","routed",2179.357,26},
 {"10661-10661-2-back",1425,342.9,-4103.3,120.41357421875,1425,223.1,-2601.9,"Alliance","routed",2179.357,134},
 {"10661-10661-2-back",1425,342.9,-4103.3,120.41357421875,1425,223.1,-2601.9,"Horde","routed",2179.357,134},
 {"10661-10661-3-out",1425,-358.5,-2829.8,77.22871398925781,1425,342.9,-4103.3,"Alliance","routed",1599.726,7},
 {"10661-10661-3-out",1425,-358.5,-2829.8,77.22871398925781,1425,342.9,-4103.3,"Horde","routed",1599.726,7},
 {"10661-10661-3-back",1425,342.9,-4103.3,120.41357421875,1425,-358.5,-2829.8,"Alliance","routed",1599.726,29},
 {"10661-10661-3-back",1425,342.9,-4103.3,120.41357421875,1425,-358.5,-2829.8,"Horde","routed",1599.726,29},
 {"10661-10661-4-out",1425,8.1,-3031.1,129.9488525390625,1425,95.2,-3038.7,"Alliance","routed",82.899,1},
 {"10661-10661-4-out",1425,8.1,-3031.1,129.9488525390625,1425,95.2,-3038.7,"Horde","routed",82.899,1},
 {"10661-10661-4-back",1425,95.2,-3038.7,131.31637573242188,1425,8.1,-3031.1,"Alliance","routed",82.899,1},
 {"10661-10661-4-back",1425,95.2,-3038.7,131.31637573242188,1425,8.1,-3031.1,"Horde","routed",82.899,1},
 {"10661-10661-5-out",1425,197,-2798.6,118.37980651855469,1425,298.8,-2818.6,"Alliance","routed",113.374,1},
 {"10661-10661-5-out",1425,197,-2798.6,118.37980651855469,1425,298.8,-2818.6,"Horde","routed",113.374,1},
 {"10661-10661-5-back",1425,298.8,-2818.6,113.6352310180664,1425,197,-2798.6,"Alliance","routed",113.374,1},
 {"10661-10661-5-back",1425,298.8,-2818.6,113.6352310180664,1425,197,-2798.6,"Horde","routed",113.374,1},
 {"10661-10661-6-out",1425,223.1,-2601.9,159.9705352783203,1425,202.6,-3987.2,"Alliance","routed",2040.171,26},
 {"10661-10661-6-out",1425,223.1,-2601.9,159.9705352783203,1425,202.6,-3987.2,"Horde","routed",2040.171,26},
 {"10661-10661-6-back",1425,202.6,-3987.2,121.7549819946289,1425,223.1,-2601.9,"Alliance","routed",2040.171,122},
 {"10661-10661-6-back",1425,202.6,-3987.2,121.7549819946289,1425,223.1,-2601.9,"Horde","routed",2040.171,122},
 {"10661-10661-7-out",1425,197,-2798.6,118.37980651855469,1425,342.9,-4103.3,"Alliance","routed",1381.309,14},
 {"10661-10661-7-out",1425,197,-2798.6,118.37980651855469,1425,342.9,-4103.3,"Horde","routed",1381.309,14},
 {"10661-10661-7-back",1425,342.9,-4103.3,120.41357421875,1425,197,-2798.6,"Alliance","routed",1381.309,10},
 {"10661-10661-7-back",1425,342.9,-4103.3,120.41357421875,1425,197,-2798.6,"Horde","routed",1381.309,10},
 {"10661-10661-8-out",1425,-96.6,-3073.4,118.74723052978516,1425,8.1,-3031.1,"Alliance","routed",131.226,1},
 {"10661-10661-8-out",1425,-96.6,-3073.4,118.74723052978516,1425,8.1,-3031.1,"Horde","routed",131.226,1},
 {"10661-10661-8-back",1425,8.1,-3031.1,129.9488525390625,1425,-96.6,-3073.4,"Alliance","routed",131.226,1},
 {"10661-10661-8-back",1425,8.1,-3031.1,129.9488525390625,1425,-96.6,-3073.4,"Horde","routed",131.226,1},
 {"10661-13565-1-out",1425,188.6,-3844.8,135.12400817871094,1425,-544.3,-3859.1,"Alliance","unreachable",0,1},
 {"10661-13565-1-out",1425,188.6,-3844.8,135.12400817871094,1425,-544.3,-3859.1,"Horde","unreachable",0,1},
 {"10661-13565-1-back",1425,-544.3,-3859.1,230.564697265625,1425,188.6,-3844.8,"Alliance","unreachable",0,1},
 {"10661-13565-1-back",1425,-544.3,-3859.1,230.564697265625,1425,188.6,-3844.8,"Horde","unreachable",0,1},
 {"10661-13565-2-out",1425,202.6,-3987.2,121.7549819946289,1425,-544.3,-3859.1,"Alliance","unreachable",0,1},
 {"10661-13565-2-out",1425,202.6,-3987.2,121.7549819946289,1425,-544.3,-3859.1,"Horde","unreachable",0,1},
 {"10661-13565-2-back",1425,-544.3,-3859.1,230.564697265625,1425,202.6,-3987.2,"Alliance","unreachable",0,1},
 {"10661-13565-2-back",1425,-544.3,-3859.1,230.564697265625,1425,202.6,-3987.2,"Horde","unreachable",0,1},
 {"10661-13732-1-out",1425,188.6,-3844.8,135.12400817871094,1425,-188.1,-3879.6,"Alliance","unreachable",0,1},
 {"10661-13732-1-out",1425,188.6,-3844.8,135.12400817871094,1425,-188.1,-3879.6,"Horde","unreachable",0,1},
 {"10661-13732-1-back",1425,-188.1,-3879.6,216.10797119140625,1425,188.6,-3844.8,"Alliance","unreachable",0,1},
 {"10661-13732-1-back",1425,-188.1,-3879.6,216.10797119140625,1425,188.6,-3844.8,"Horde","unreachable",0,1},
 {"10661-13732-2-out",1425,202.6,-3987.2,121.7549819946289,1425,-188.1,-3879.6,"Alliance","unreachable",0,1},
 {"10661-13732-2-out",1425,202.6,-3987.2,121.7549819946289,1425,-188.1,-3879.6,"Horde","unreachable",0,1},
 {"10661-13732-2-back",1425,-188.1,-3879.6,216.10797119140625,1425,202.6,-3987.2,"Alliance","unreachable",0,1},
 {"10661-13732-2-back",1425,-188.1,-3879.6,216.10797119140625,1425,202.6,-3987.2,"Horde","unreachable",0,1},
 {"10661-13194-1-out",1425,342.9,-4103.3,120.41357421875,1425,130.9,-4716.8,"Alliance","routed",1279.316,26},
 {"10661-13194-1-out",1425,342.9,-4103.3,120.41357421875,1425,130.9,-4716.8,"Horde","routed",1279.316,26},
 {"10661-13194-1-back",1425,130.9,-4716.8,12.983413696289062,1425,342.9,-4103.3,"Alliance","routed",1279.316,10},
 {"10661-13194-1-back",1425,130.9,-4716.8,12.983413696289062,1425,342.9,-4103.3,"Horde","routed",1279.316,10},
 {"10661-13194-2-out",1425,342.9,-4103.3,120.41357421875,1425,-47.6,-4638.3,"Alliance","routed",1099.197,26},
 {"10661-13194-2-out",1425,342.9,-4103.3,120.41357421875,1425,-47.6,-4638.3,"Horde","routed",1099.197,26},
 {"10661-13194-2-back",1425,-47.6,-4638.3,11.046865463256836,1425,342.9,-4103.3,"Alliance","routed",1099.197,10},
 {"10661-13194-2-back",1425,-47.6,-4638.3,11.046865463256836,1425,342.9,-4103.3,"Horde","routed",1099.197,10},
 {"13194-13194-1-out",1425,-47.6,-4638.3,11.046865463256836,1425,-132.3,-4580.6,"Alliance","routed",110.643,1},
 {"13194-13194-1-out",1425,-47.6,-4638.3,11.046865463256836,1425,-132.3,-4580.6,"Horde","routed",110.643,1},
 {"13194-13194-1-back",1425,-132.3,-4580.6,13.351895332336426,1425,-47.6,-4638.3,"Alliance","routed",110.643,1},
 {"13194-13194-1-back",1425,-132.3,-4580.6,13.351895332336426,1425,-47.6,-4638.3,"Horde","routed",110.643,1},
 {"13194-13194-2-out",1425,-47.6,-4638.3,11.046865463256836,1425,130.9,-4716.8,"Alliance","routed",208.097,1},
 {"13194-13194-2-out",1425,-47.6,-4638.3,11.046865463256836,1425,130.9,-4716.8,"Horde","routed",208.097,1},
 {"13194-13194-2-back",1425,130.9,-4716.8,12.983413696289062,1425,-47.6,-4638.3,"Alliance","routed",208.097,1},
 {"13194-13194-2-back",1425,130.9,-4716.8,12.983413696289062,1425,-47.6,-4638.3,"Horde","routed",208.097,1},
 {"13194-13565-1-out",1425,-346.2,-4612.1,9.620877265930176,1425,-614,-4132.8,"Alliance","unreachable",0,1},
 {"13194-13565-1-out",1425,-346.2,-4612.1,9.620877265930176,1425,-614,-4132.8,"Horde","unreachable",0,1},
 {"13194-13565-1-back",1425,-614,-4132.8,238.4165496826172,1425,-346.2,-4612.1,"Alliance","unreachable",0,1},
 {"13194-13565-1-back",1425,-614,-4132.8,238.4165496826172,1425,-346.2,-4612.1,"Horde","unreachable",0,1},
 {"13194-13565-2-out",1425,-132.3,-4580.6,13.351895332336426,1425,-614,-4132.8,"Alliance","unreachable",0,1},
 {"13194-13565-2-out",1425,-132.3,-4580.6,13.351895332336426,1425,-614,-4132.8,"Horde","unreachable",0,1},
 {"13194-13565-2-back",1425,-614,-4132.8,238.4165496826172,1425,-132.3,-4580.6,"Alliance","unreachable",0,1},
 {"13194-13565-2-back",1425,-614,-4132.8,238.4165496826172,1425,-132.3,-4580.6,"Horde","unreachable",0,1},
 {"13194-13732-1-out",1425,-346.2,-4612.1,9.620877265930176,1425,-465,-3967,"Alliance","unreachable",0,1},
 {"13194-13732-1-out",1425,-346.2,-4612.1,9.620877265930176,1425,-465,-3967,"Horde","unreachable",0,1},
 {"13194-13732-1-back",1425,-465,-3967,203.2122802734375,1425,-346.2,-4612.1,"Alliance","unreachable",0,1},
 {"13194-13732-1-back",1425,-465,-3967,203.2122802734375,1425,-346.2,-4612.1,"Horde","unreachable",0,1},
 {"13194-13732-2-out",1425,-132.3,-4580.6,13.351895332336426,1425,-465,-3967,"Alliance","unreachable",0,1},
 {"13194-13732-2-out",1425,-132.3,-4580.6,13.351895332336426,1425,-465,-3967,"Horde","unreachable",0,1},
 {"13194-13732-2-back",1425,-465,-3967,203.2122802734375,1425,-132.3,-4580.6,"Alliance","unreachable",0,1},
 {"13194-13732-2-back",1425,-465,-3967,203.2122802734375,1425,-132.3,-4580.6,"Horde","unreachable",0,1},
 {"13565-13565-1-out",1425,-614,-4132.8,238.4165496826172,1425,-544.3,-3859.1,"Alliance","routed",314.876,1},
 {"13565-13565-1-out",1425,-614,-4132.8,238.4165496826172,1425,-544.3,-3859.1,"Horde","routed",314.876,1},
 {"13565-13565-1-back",1425,-544.3,-3859.1,230.564697265625,1425,-614,-4132.8,"Alliance","routed",314.876,1},
 {"13565-13565-1-back",1425,-544.3,-3859.1,230.564697265625,1425,-614,-4132.8,"Horde","routed",314.876,1},
 {"13565-13732-1-out",1425,-544.3,-3859.1,230.564697265625,1425,-465,-3967,"Alliance","unreachable",0,1},
 {"13565-13732-1-out",1425,-544.3,-3859.1,230.564697265625,1425,-465,-3967,"Horde","unreachable",0,1},
 {"13565-13732-1-back",1425,-465,-3967,203.2122802734375,1425,-544.3,-3859.1,"Alliance","unreachable",0,1},
 {"13565-13732-1-back",1425,-465,-3967,203.2122802734375,1425,-544.3,-3859.1,"Horde","unreachable",0,1},
 {"13565-13732-2-out",1425,-614,-4132.8,238.4165496826172,1425,-465,-3967,"Alliance","unreachable",0,1},
 {"13565-13732-2-out",1425,-614,-4132.8,238.4165496826172,1425,-465,-3967,"Horde","unreachable",0,1},
 {"13565-13732-2-back",1425,-465,-3967,203.2122802734375,1425,-614,-4132.8,"Alliance","unreachable",0,1},
 {"13565-13732-2-back",1425,-465,-3967,203.2122802734375,1425,-614,-4132.8,"Horde","unreachable",0,1},
 {"13732-13732-1-out",1425,-188.1,-3879.6,216.10797119140625,1425,-465,-3967,"Alliance","routed",410.399,3},
 {"13732-13732-1-out",1425,-188.1,-3879.6,216.10797119140625,1425,-465,-3967,"Horde","routed",410.399,3},
 {"13732-13732-1-back",1425,-465,-3967,203.2122802734375,1425,-188.1,-3879.6,"Alliance","routed",410.399,2},
 {"13732-13732-1-back",1425,-465,-3967,203.2122802734375,1425,-188.1,-3879.6,"Horde","routed",410.399,2},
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
 local blocker=point(1425,-544.3,-3859.1)
 local E,errorR
 assert(api.EstimateWalks("ordinary quest estimates",from,{to,blocker},function(r,w)E,errorR=r,w end))
 local ework=drain()
 assert(E and not errorR and E[2]==false,q[1].." must not estimate a false route to isolated southern cliff")
 if not accept then
  assert(E[1]==false,"opposing faction or old build must reject this contour estimate")
  local abort,why=api.WalkPath("ordinary quest objective",from,to,function()error("forbidden route produced")end)
  assert(not abort and (why=="unreachable" or why=="hostile_settlement"))
  drain();return
 end
 assert(type(E[1])=="number" and E[1]>1000 and ework<300)
 local path,fail
 assert(api.WalkPath("ordinary quest objective",from,to,function(r,w)path,fail=r,w end))
 local pwork=drain()
 assert(path and not fail and pwork<300 and math.abs(path.yards-E[1])<.001,
  q[1].." estimated distance mismatch "..tostring(path and path.yards).."/"..tostring(E[1]).."/"..tostring(fail))
 onContour(path,gate)
 for i=2,#path.waypoints do
  assert(path.cumulativeYards[i]>path.cumulativeYards[i-1])
  assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]))
 end
 assert(path.cumulativeYards[#path.waypoints]==path.yards)
end
local r=AT.NQTDB.MapPinDryLinks[0]
local direct
for _,e in ipairs(r.rows)do if e[7][1]==13194 and e[7][2]==10661 then direct=e;break end end
assert(direct and #direct[5]==13,"signed Hinterlands connector must be present for native pins")
local target
for _,q in ipairs(cases) do
 if q[10]=="routed" then
  yes(q)
  if q[1]:match("^10661%-13194%-") then quest(q,direct[5],true) end
  if q[1]=="10661-13194-1-out" and q[9]=="Horde" then target=q end
 else blank(q,q[10],"outdoors",q[9]) end
end
assert(target,"mainland/coast test coverage")
blank(target,"interior","indoors")
blank(target,"interior","instance")
blank(target,"not_walking","swimming")
blank(target,"projection","outdoors","Horde","not-ready")
yes(target,"Horde")
local shifted={};for i,k in ipairs(target)do shifted[i]=k end;shifted[5]=shifted[5]+37
blank(shifted,"provider_missing")
clientBuild="71037";blank(target,"unreachable");quest(target,direct[5],false,"Horde");clientBuild="71139"
local gate=direct[5]
local mid=math.max(1,math.floor(#gate/2));local a,b=gate[mid],gate[mid+1]
local p={(a[1]+b[1])*.5,(a[2]+b[2])*.5}
local hs=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(hs)do temp[k]=v end
local r={};for i,v in ipairs(hs[0])do r[i]=v end;temp[0]=r
r[#r+1]={2,p[1]-.5,p[2]-.5,p[1]+.5,p[2]+.5}
AT.NQTDB.FactionSettlementHazards=temp
target.control="hostile"
blank(target,"unreachable")
quest(target,gate,false,"Alliance")
yes(target,"Horde")
quest(target,gate,true,"Horde")
AT.NQTDB.FactionSettlementHazards=hs
yes(target,"Alliance")
print("PASS Hinterlands native pin coverage, both actual map renderers, EstimateWalks+WalkPath using the verified coast contour, and terrain/hostility/projection negatives")
