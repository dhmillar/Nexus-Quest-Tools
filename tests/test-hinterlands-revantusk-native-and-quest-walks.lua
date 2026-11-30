-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(root.."/"..f..".lua"))("NQT",AT)end
local function nop()end
local widgetList={}
local function widget()
 local f={shown=false,SetPoint=nop,ClearAllPoints=nop,SetAllPoints=nop,SetSize=nop,SetFrameLevel=nop, EnableMouse=nop,
  SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetStartPoint=function(f,_,_,x,y)f.sx,f.sy=x,y end,SetEndPoint=function(f,_,_,x,y)f.ex,f.ey=x,y end,SetScript=nop,RegisterEvent=nop,UnregisterEvent=nop, SetTexture=nop,Hide=function(f)f.shown=false end,Show=function(f)f.shown=true end}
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


-- Replay parent-only encoding from the exact signed native solver. The
-- world map zone surface must match the minimap while its inverse loads.
local plotted=0
local before=os.getenv("NQT_PARENT_VERTEX_BEFORE")=="1"
local originalInverse=C_Map.GetMapPosFromWorldPos
local originalMeta=C_Map.GetMapInfo
local originalForward=C_Map.GetWorldPosFromMapPos
local function visibleWorld()
 local lines={}
 for _,f in ipairs(widgetList)do
  if f.isLine and f.shown and f.parent.shown and f.parent.parent==worldCanvas then lines[#lines+1]=f end
 end
 return lines
end
local function coordinates()
 local out={}
 for _,f in ipairs(visibleWorld()) do
  out[#out+1]={f.sx,f.sy,f.ex,f.ey}
 end
 return out
end
local function sameCoords(reference)
 local new=coordinates()
 assert(#new==#reference)
 for i,a in ipairs(reference)do
  for j=1,4 do assert(math.abs(a[j]-new[i][j])<.000001,"same resolved point rendered elsewhere") end
 end
end
-- These are independent immutable host definitions from the packaged
-- pin census. The neighboring zone is geographically outside this leg.
chart[1423]={1423,0,3,1415,825,-6558.333984375,3691.6669921875,-2256.25}
chart[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375}
C_Map.ClearUserWaypoint=function()error("world-route overlay cannot clear the pin")end
C_Map.SetUserWaypoint=function()error("world-route overlay cannot change the pin")end
for _,r in ipairs(cases) do
 if r[1]=="10661-10661-4-out" or r[1]=="10661-10661-4-back" then
  local side=r[9]
  local state,full,mini,world=run(r,"outdoors",side)
  assert(state=="routed" and full and mini>0 and world>0)
  local normal=AT.snapshot
  hostMap=1425;assert(update()==0 and AT.snapshot.path==full and AT.snapshot.selected==normal.selected)
  local reference=coordinates()
  assert(#reference==world)
  local ref=full.yards
  C_Map.GetMapPosFromWorldPos=function(w,p,i)
   if i==1425 then return end -- the hinted local inverse is not ready
   return originalInverse(w,p,i)
  end
  state,full,mini,world=run(r,"outdoors",side)
  assert(state=="routed" and full and mini>0 and world>0)
  local parent=0
  for _,p in ipairs(full.waypoints)do if p.map==1415 then parent=parent+1 end end
  assert(parent==#full.waypoints and parent>2 and math.abs(ref-full.yards)<.00001)
  local old=AT.snapshot
  hostMap=1425;assert(update()==0)
  assert(AT.snapshot.path==full and AT.snapshot.selected==old.selected)
  local seen=#visibleWorld()
  assert((before and seen==0 or not before and seen==world),"local zone expected route parity, got "..seen.." vs "..world.." parent lines")
  if not before then sameCoords(reference) end

  -- The same published route stays selected when changing the host. No
  -- inverse and no valid chart fallback means silence, never a line to a
  -- fabricated destination. Re-open the parent between projection cases.
  local function redraw(map)
   hostMap=map;worldRender("routed",-1,old)
   assert(AT.snapshot.path==full and AT.snapshot.selected==old.selected and #q==0)
   return #visibleWorld()
  end
  assert(redraw(1423)==0,"adjacent chart must not reinterpret an off-chart parent vertex")
  assert(redraw(1414)==0,"a different continent cannot display this geometry")
  assert(redraw(1415)==world,"parent route untouched while changing hosts")
  C_Map.GetMapInfo=function(i)
   if i==1425 then return {mapType=3,parentMapID=1414} end
   return originalMeta(i)
  end
  assert(redraw(1425)==0,"unrelated parent must not project into zone")
  C_Map.GetMapInfo=function(i)
   if i==1425 then return {mapType=3} end
   return originalMeta(i)
  end
  redraw(1415);assert(redraw(1425)==0,"unknown ancestry must not enable parent projection")
  C_Map.GetMapInfo=originalMeta
  C_Map.GetWorldPosFromMapPos=function(i,p)
   if i==1425 then return end
   return originalForward(i,p)
  end
  assert(redraw(1415)==world)
  assert(redraw(1425)==0,"missing both local transforms cannot render parent geometry")
  C_Map.GetWorldPosFromMapPos=originalForward

  C_Map.GetMapPosFromWorldPos=function(w,p,i)
   if i==1425 then
    local _,answer=originalInverse(w,p,i)
    if answer then local a,b=answer:GetXY();return i,vec(a+.02,b) end
   end
   return originalInverse(w,p,i)
  end
  assert(redraw(1415)==world)
  assert(redraw(1425)==0,"broken native round trip must not draw shifted local geometry")
  C_Map.GetMapPosFromWorldPos=originalInverse
  assert(redraw(1415)==world)
  assert(redraw(1425)==(before and 0 or world),"readable local inverse recovers without another solve")
  if not before then
   sameCoords(reference)
   local a,b=reference[1][1],reference[1][1]
   for _,s in ipairs(reference)do a=math.min(a,s[1],s[3]);b=math.max(b,s[1],s[3]) end
   local left=(a+b)*.5
   worldCanvas.GetRect=function()return 0,0,1200,800 end
   worldCanvas.GetEffectiveScale=function()return 1 end
   WorldMapFrame.ScrollContainer={
    GetWidth=function()return 1200-left end,GetHeight=function()return 800 end,
    GetRect=function()return left,0,1200-left,800 end,GetEffectiveScale=function()return 1 end,
   }
   local visible=redraw(1425)
   assert(visible>0 and visible<world,"active zone viewport must clip the verified route")
   for _,s in ipairs(coordinates())do
    assert(math.min(s[1],s[3])+0.000001>=left,"offscreen geometry leaked")
   end
   WorldMapFrame.ScrollContainer=nil
   assert(redraw(1425)==world)
   sameCoords(reference)
  end
  local now=AT.GetSelectedUserWaypoint()
  local u,v=norm(tm,tx,ty)
  assert(now.map==tm and now.x==u and now.y==v and AT.GetWalkingNavigationID()==-1)
  IsIndoors=function()return true end
  assert(update()==0 and AT.worldStatus=="interior" and not AT.snapshot and #visibleWorld()==0)
  IsIndoors=function()return indoors end
  assert(AT.GetSelectedUserWaypoint().x==u,"closing outdoor overlay must leave the original pin alone")
  plotted=plotted+1
 end
end
assert(plotted==4)
print("PASS Hinterlands parent-encoded pin replay "..(before and "stock zone blank" or "zone parity"))

-- Also exercise the archived Dustwallow detour with the normal native map
-- inverse. Much of the solved path naturally uses Kalimdor coordinates.
chart[1445]={1445,1,3,1414,-5533.3330078125,-6225,-2033.3332519531,-974.99993896484}
local dusty={
 {"dust-dry-out",1445,-2964.4,-3009.1,35.664546966552734,1445,-2578.0,-3817.9},
 {"dust-dry-back",1445,-2578.0,-3817.9,2.6757583618164062,1445,-2964.4,-3009.1},
}
-- Ground truth is the already solved edge list converted through the
-- pinned chart, not a count of pooled line widgets. Compute the expected
-- visible adjacent edges independently and discard off-chart portions.
local function expectedOn(snapshot,id)
 local out={}
 local pts=snapshot.path.waypoints
 local function at(i)
  local p=pts[i]
  local w,xy=originalForward(p.map,vec(p.x,p.y))
  assert(w==chart[id][2])
  return norm(id,xy:GetXY())
 end
 for i=snapshot.segment,#pts-1 do
  local a,b=at(i)
  local c,d=at(i+1)
  if i==snapshot.segment then
   a=a+(c-a)*snapshot.fraction
   b=b+(d-b)*snapshot.fraction
  end
  local dx,dy=c-a,d-b
  local low,high=0,1
  for j=1,2 do
   local x,change=j==1 and a or b,j==1 and dx or dy
   if change==0 then if x<0 or x>1 then low,high=1,0 end
   else
    local s,t=-x/change,(1-x)/change
    low,high=math.max(low,math.min(s,t)),math.min(high,math.max(s,t))
   end
  end
  if high>low and (math.abs(dx)+math.abs(dy))*(high-low)>=.00001 then
   out[#out+1]={(a+low*dx)*1200,-(b+low*dy)*800,(a+high*dx)*1200,-(b+high*dy)*800}
  end
 end
 return out
end
local function assertPlotted(expected)
 local got=coordinates()
 -- Every painted segment owns a pair of line regions, glow and stroke.
 assert(#got==2*#expected,("rendered %d versus %d verified clipped segments"):format(#got/2,#expected))
 for i,segment in ipairs(expected)do
  for j=1,4 do
   local x,y=got[2*i-1][j],got[2*i][j]
   assert(math.abs(x-segment[j])<.000001 and math.abs(y-segment[j])<.000001,"line did not match adjacent graph edge")
  end
 end
end
local known={
 {Alliance={5346.500,158,206},Horde={4703.558,592,740}},
 {Alliance={5346.500,40,242},Horde={4703.558,144,740}},
}
for i,r in ipairs(dusty)do
 for _,f in ipairs({"Alliance","Horde"})do
  local state,walk,mini,paint=run(r,"outdoors",f)
  local k=known[i][f]
  assert(state=="routed" and walk and math.abs(walk.yards-k[1])<.001 and mini>0 and paint>0)
  local snap=AT.snapshot
  local parent,offchart=0,0
  for _,p in ipairs(walk.waypoints)do
   if p.map==1414 then
    parent=parent+1
    local _,xy=originalForward(p.map,vec(p.x,p.y))
    local u,v=norm(1445,xy:GetXY())
    if u<0 or u>1 or v<0 or v>1 then offchart=offchart+1 end
   end
  end
  assert(parent>0 and offchart>0,"test must include hard view boundary")
  assertPlotted(expectedOn(snap,1414))
  hostMap=1445;worldRender("routed",-1,snap)
  assert(#visibleWorld()==(before and k[2] or k[3]),"ordinary dry local-map replay segment count changed")
  for _,s in ipairs(coordinates())do
   assert(s[1]>=-.000001 and s[1]<=1200.000001 and s[3]>=-.000001 and s[3]<=1200.000001
      and s[2]>=-800.000001 and s[2]<=.000001 and s[4]>=-800.000001 and s[4]<=.000001,
     "geometry escaped current local map")
  end
  if not before then assertPlotted(expectedOn(snap,1445)) end
  hostMap=1414;worldRender("routed",-1,snap)
  assert(#visibleWorld()==paint and AT.snapshot==snap and #q==0)
  assertPlotted(expectedOn(snap,1414))
 end
end
print("PASS archived ordinary Dustwallow long pin paths, clipped local geometry and unchanged parent")
