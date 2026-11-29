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
 {"rank-mainland-out",1444,-5224.9,390.6,59.16002655029297,1444,-5258.8,1224.5,"Alliance","routed",1799.793,18},
 {"rank-mainland-out",1444,-5224.9,390.6,59.16002655029297,1444,-5258.8,1224.5,"Horde","routed",1799.793,18},
 {"rank-mainland-back",1444,-5258.8,1224.5,65.28487396240234,1444,-5224.9,390.6,"Alliance","routed",1799.793,19},
 {"rank-mainland-back",1444,-5258.8,1224.5,65.28487396240234,1444,-5224.9,390.6,"Horde","routed",1799.793,21},
 {"rank-relay-out",1444,-3967.7,172.1,102.53587341308594,1444,-4780.4,1366.0,"Alliance","unreachable",0.0,1},
 {"rank-relay-out",1444,-3967.7,172.1,102.53587341308594,1444,-4780.4,1366.0,"Horde","routed",2442.22,21},
 {"rank-relay-back",1444,-4780.4,1366.0,105.56842803955078,1444,-3967.7,172.1,"Alliance","unreachable",0.0,1},
 {"rank-relay-back",1444,-4780.4,1366.0,105.56842803955078,1444,-3967.7,172.1,"Horde","routed",2442.22,35},
 {"ridge-source2-out",1444,-4559.4,552.9,63.3575325012207,1444,-4780.4,1366.0,"Alliance","routed",1133.205,8},
 {"ridge-source2-out",1444,-4559.4,552.9,63.3575325012207,1444,-4780.4,1366.0,"Horde","routed",1133.205,7},
 {"ridge-source2-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4559.4,552.9,"Alliance","routed",1133.205,9},
 {"ridge-source2-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4559.4,552.9,"Horde","routed",1133.205,8},
 {"ridge-source3-out",1444,-4941.0,327.0,22.563825607299805,1444,-5258.8,1224.5,"Alliance","routed",1582.37,12},
 {"ridge-source3-out",1444,-4941.0,327.0,22.563825607299805,1444,-5258.8,1224.5,"Horde","routed",1582.37,11},
 {"ridge-source3-back",1444,-5258.8,1224.5,65.28487396240234,1444,-4941.0,327.0,"Alliance","routed",1582.37,9},
 {"ridge-source3-back",1444,-5258.8,1224.5,65.28487396240234,1444,-4941.0,327.0,"Horde","routed",1582.37,12},
 {"ridge-source4-out",1444,-4178.6,590.1,70.70952606201172,1444,-4780.4,1366.0,"Alliance","routed",1475.493,16},
 {"ridge-source4-out",1444,-4178.6,590.1,70.70952606201172,1444,-4780.4,1366.0,"Horde","routed",1475.493,15},
 {"ridge-source4-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4178.6,590.1,"Alliance","routed",1475.493,12},
 {"ridge-source4-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4178.6,590.1,"Horde","routed",1475.493,10},
 {"ridge-source5-out",1444,-4905.5,298.3,35.390663146972656,1444,-5258.8,1224.5,"Alliance","routed",1601.022,13},
 {"ridge-source5-out",1444,-4905.5,298.3,35.390663146972656,1444,-5258.8,1224.5,"Horde","routed",1601.022,11},
 {"ridge-source5-back",1444,-5258.8,1224.5,65.28487396240234,1444,-4905.5,298.3,"Alliance","routed",1601.022,10},
 {"ridge-source5-back",1444,-5258.8,1224.5,65.28487396240234,1444,-4905.5,298.3,"Horde","routed",1601.022,14},
 {"ridge-source6-out",1444,-5094.6,236.2,46.417327880859375,1444,-5258.8,1224.5,"Alliance","routed",1748.5,14},
 {"ridge-source6-out",1444,-5094.6,236.2,46.417327880859375,1444,-5258.8,1224.5,"Horde","routed",1748.5,13},
 {"ridge-source6-back",1444,-5258.8,1224.5,65.28487396240234,1444,-5094.6,236.2,"Alliance","routed",1748.5,11},
 {"ridge-source6-back",1444,-5258.8,1224.5,65.28487396240234,1444,-5094.6,236.2,"Horde","routed",1748.5,14},
 {"ridge-source7-out",1444,-4449.6,291.7,34.984439849853516,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source7-out",1444,-4449.6,291.7,34.984439849853516,1444,-4780.4,1366.0,"Horde","routed",1402.817,11},
 {"ridge-source7-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4449.6,291.7,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source7-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4449.6,291.7,"Horde","routed",1402.817,9},
 {"ridge-source8-out",1444,-4168.2,397.7,59.87117004394531,1444,-4780.4,1366.0,"Alliance","routed",1565.884,21},
 {"ridge-source8-out",1444,-4168.2,397.7,59.87117004394531,1444,-4780.4,1366.0,"Horde","routed",1565.884,19},
 {"ridge-source8-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4168.2,397.7,"Alliance","routed",1565.884,12},
 {"ridge-source8-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4168.2,397.7,"Horde","routed",1565.884,10},
 {"ridge-source9-out",1444,-4404.8,236.3,27.07054328918457,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source9-out",1444,-4404.8,236.3,27.07054328918457,1444,-4780.4,1366.0,"Horde","routed",1479.687,11},
 {"ridge-source9-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4404.8,236.3,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source9-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4404.8,236.3,"Horde","routed",1479.687,11},
 {"ridge-source10-out",1444,-4182.1,336.2,59.354000091552734,1444,-4780.4,1366.0,"Alliance","routed",1573.044,20},
 {"ridge-source10-out",1444,-4182.1,336.2,59.354000091552734,1444,-4780.4,1366.0,"Horde","routed",1573.044,18},
 {"ridge-source10-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4182.1,336.2,"Alliance","routed",1573.044,12},
 {"ridge-source10-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4182.1,336.2,"Horde","routed",1573.044,10},
 {"ridge-source11-out",1444,-4404.6,235.5,27.07054328918457,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source11-out",1444,-4404.6,235.5,27.07054328918457,1444,-4780.4,1366.0,"Horde","routed",1479.687,11},
 {"ridge-source11-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4404.6,235.5,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source11-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4404.6,235.5,"Horde","routed",1479.687,11},
 {"ridge-source12-out",1444,-4402.9,235.8,26.675811767578125,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source12-out",1444,-4402.9,235.8,26.675811767578125,1444,-4780.4,1366.0,"Horde","routed",1479.687,11},
 {"ridge-source12-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4402.9,235.8,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source12-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4402.9,235.8,"Horde","routed",1479.687,11},
 {"ridge-source13-out",1444,-4402.0,235.0,25.913463592529297,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source13-out",1444,-4402.0,235.0,25.913463592529297,1444,-4780.4,1366.0,"Horde","routed",1479.687,11},
 {"ridge-source13-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4402.0,235.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source13-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4402.0,235.0,"Horde","routed",1479.687,11},
 {"ridge-source14-out",1444,-4340.2,236.7,26.154966354370117,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source14-out",1444,-4340.2,236.7,26.154966354370117,1444,-4780.4,1366.0,"Horde","routed",1529.38,11},
 {"ridge-source14-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4340.2,236.7,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source14-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4340.2,236.7,"Horde","routed",1529.38,12},
 {"ridge-source15-out",1444,-4340.2,236.1,26.154966354370117,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source15-out",1444,-4340.2,236.1,26.154966354370117,1444,-4780.4,1366.0,"Horde","routed",1529.38,11},
 {"ridge-source15-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4340.2,236.1,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source15-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4340.2,236.1,"Horde","routed",1529.38,12},
 {"ridge-source16-out",1444,-4335.7,232.6,26.274091720581055,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source16-out",1444,-4335.7,232.6,26.274091720581055,1444,-4780.4,1366.0,"Horde","routed",1537.34,11},
 {"ridge-source16-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4335.7,232.6,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source16-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4335.7,232.6,"Horde","routed",1537.34,12},
 {"ridge-source17-out",1444,-4072.7,363.0,56.42905807495117,1444,-4780.4,1366.0,"Alliance","routed",1674.595,23},
 {"ridge-source17-out",1444,-4072.7,363.0,56.42905807495117,1444,-4780.4,1366.0,"Horde","routed",1674.595,22},
 {"ridge-source17-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4072.7,363.0,"Alliance","routed",1674.595,12},
 {"ridge-source17-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4072.7,363.0,"Horde","routed",1674.595,11},
 {"ridge-source18-out",1444,-4349.5,161.3,34.49576187133789,1444,-4780.4,1366.0,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source18-out",1444,-4349.5,161.3,34.49576187133789,1444,-4780.4,1366.0,"Horde","routed",1633.428,11},
 {"ridge-source18-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4349.5,161.3,"Alliance","hostile_settlement",0.0,0},
 {"ridge-source18-back",1444,-4780.4,1366.0,105.56842803955078,1444,-4349.5,161.3,"Horde","routed",1633.428,17},
 {"ridge-dest19-out",1444,-5224.9,390.6,59.16002655029297,1444,-5513.1,1295.1,"Alliance","routed",2115.235,26},
 {"ridge-dest19-out",1444,-5224.9,390.6,59.16002655029297,1444,-5513.1,1295.1,"Horde","routed",2115.235,23},
 {"ridge-dest19-back",1444,-5513.1,1295.1,22.076570510864258,1444,-5224.9,390.6,"Alliance","routed",2115.235,28},
 {"ridge-dest19-back",1444,-5513.1,1295.1,22.076570510864258,1444,-5224.9,390.6,"Horde","routed",2115.235,27},
 {"ridge-dest20-out",1444,-5224.9,390.6,59.16002655029297,1444,-5290.2,1348.7,"Alliance","routed",1884.389,18},
 {"ridge-dest20-out",1444,-5224.9,390.6,59.16002655029297,1444,-5290.2,1348.7,"Horde","routed",1884.389,17},
 {"ridge-dest20-back",1444,-5290.2,1348.7,43.6536865234375,1444,-5224.9,390.6,"Alliance","routed",1884.389,22},
 {"ridge-dest20-back",1444,-5290.2,1348.7,43.6536865234375,1444,-5224.9,390.6,"Horde","routed",1884.389,23},
 {"ridge-dest21-out",1444,-4559.4,552.9,63.3575325012207,1444,-4554.2,1620.7,"Alliance","routed",1475.59,9},
 {"ridge-dest21-out",1444,-4559.4,552.9,63.3575325012207,1444,-4554.2,1620.7,"Horde","routed",1475.59,9},
 {"ridge-dest21-back",1444,-4554.2,1620.7,98.39091491699219,1444,-4559.4,552.9,"Alliance","routed",1475.59,16},
 {"ridge-dest21-back",1444,-4554.2,1620.7,98.39091491699219,1444,-4559.4,552.9,"Horde","routed",1475.59,14},
 {"ridge-dest22-out",1444,-4559.4,552.9,63.3575325012207,1444,-4999.5,1557.1,"Alliance","routed",1420.903,14},
 {"ridge-dest22-out",1444,-4559.4,552.9,63.3575325012207,1444,-4999.5,1557.1,"Horde","routed",1420.903,13},
 {"ridge-dest22-back",1444,-4999.5,1557.1,61.03184127807617,1444,-4559.4,552.9,"Alliance","routed",1420.903,14},
 {"ridge-dest22-back",1444,-4999.5,1557.1,61.03184127807617,1444,-4559.4,552.9,"Horde","routed",1420.903,13},
 {"ridge-dest23-out",1444,-4559.4,552.9,63.3575325012207,1444,-5076.6,1552.9,"Alliance","routed",1493.676,18},
 {"ridge-dest23-out",1444,-4559.4,552.9,63.3575325012207,1444,-5076.6,1552.9,"Horde","routed",1493.676,15},
 {"ridge-dest23-back",1444,-5076.6,1552.9,54.4454231262207,1444,-4559.4,552.9,"Alliance","routed",1493.676,18},
 {"ridge-dest23-back",1444,-5076.6,1552.9,54.4454231262207,1444,-4559.4,552.9,"Horde","routed",1493.676,16},
 {"ridge-span-out",1444,-4072.7,363.0,56.42905807495117,1444,-5513.1,1295.1,"Alliance","routed",2184.945,31},
 {"ridge-span-out",1444,-4072.7,363.0,56.42905807495117,1444,-5513.1,1295.1,"Horde","routed",2184.945,30},
 {"ridge-span-back",1444,-5513.1,1295.1,22.076570510864258,1444,-4072.7,363.0,"Alliance","routed",2184.945,22},
 {"ridge-span-back",1444,-5513.1,1295.1,22.076570510864258,1444,-4072.7,363.0,"Horde","routed",2184.945,20},
 {"relay-source25-out",1444,-3672.3,211.1,131.03248596191406,1444,-4780.4,1366.0,"Alliance","unreachable",0.0,1},
 {"relay-source25-out",1444,-3672.3,211.1,131.03248596191406,1444,-4780.4,1366.0,"Horde","routed",2752.434,24},
 {"relay-source25-back",1444,-4780.4,1366.0,105.56842803955078,1444,-3672.3,211.1,"Alliance","unreachable",0.0,1},
 {"relay-source25-back",1444,-4780.4,1366.0,105.56842803955078,1444,-3672.3,211.1,"Horde","routed",2752.434,37},
 {"relay-dest26-out",1444,-3967.7,172.1,102.53587341308594,1444,-4554.2,1620.7,"Alliance","unreachable",0.0,1},
 {"relay-dest26-out",1444,-3967.7,172.1,102.53587341308594,1444,-4554.2,1620.7,"Horde","routed",2784.606,23},
 {"relay-dest26-back",1444,-4554.2,1620.7,98.39091491699219,1444,-3967.7,172.1,"Alliance","unreachable",0.0,1},
 {"relay-dest26-back",1444,-4554.2,1620.7,98.39091491699219,1444,-3967.7,172.1,"Horde","routed",2784.606,41},
 {"relay-dest27-out",1444,-3967.7,172.1,102.53587341308594,1444,-5258.8,1224.5,"Alliance","unreachable",0.0,1},
 {"relay-dest27-out",1444,-3967.7,172.1,102.53587341308594,1444,-5258.8,1224.5,"Horde","routed",2637.128,24},
 {"relay-dest27-back",1444,-5258.8,1224.5,65.28487396240234,1444,-3967.7,172.1,"Alliance","unreachable",0.0,1},
 {"relay-dest27-back",1444,-5258.8,1224.5,65.28487396240234,1444,-3967.7,172.1,"Horde","routed",2637.128,38},
 {"relay-dest28-out",1444,-3967.7,172.1,102.53587341308594,1444,-4999.5,1557.1,"Alliance","unreachable",0.0,1},
 {"relay-dest28-out",1444,-3967.7,172.1,102.53587341308594,1444,-4999.5,1557.1,"Horde","routed",2729.919,27},
 {"relay-dest28-back",1444,-4999.5,1557.1,61.03184127807617,1444,-3967.7,172.1,"Alliance","unreachable",0.0,1},
 {"relay-dest28-back",1444,-4999.5,1557.1,61.03184127807617,1444,-3967.7,172.1,"Horde","routed",2729.919,40},
 {"relay-dest29-out",1444,-3967.7,172.1,102.53587341308594,1444,-5290.2,1348.7,"Alliance","unreachable",0.0,1},
 {"relay-dest29-out",1444,-3967.7,172.1,102.53587341308594,1444,-5290.2,1348.7,"Horde","routed",2721.724,23},
 {"relay-dest29-back",1444,-5290.2,1348.7,43.6536865234375,1444,-3967.7,172.1,"Alliance","unreachable",0.0,1},
 {"relay-dest29-back",1444,-5290.2,1348.7,43.6536865234375,1444,-3967.7,172.1,"Horde","routed",2721.724,40},
 {"relay-dest30-out",1444,-3967.7,172.1,102.53587341308594,1444,-5076.6,1552.9,"Alliance","unreachable",0.0,1},
 {"relay-dest30-out",1444,-3967.7,172.1,102.53587341308594,1444,-5076.6,1552.9,"Horde","routed",2802.692,29},
 {"relay-dest30-back",1444,-5076.6,1552.9,54.4454231262207,1444,-3967.7,172.1,"Alliance","unreachable",0.0,1},
 {"relay-dest30-back",1444,-5076.6,1552.9,54.4454231262207,1444,-3967.7,172.1,"Horde","routed",2802.692,43},
 {"relay-dest31-out",1444,-3967.7,172.1,102.53587341308594,1444,-5513.1,1295.1,"Alliance","unreachable",0.0,1},
 {"relay-dest31-out",1444,-3967.7,172.1,102.53587341308594,1444,-5513.1,1295.1,"Horde","routed",2952.57,29},
 {"relay-dest31-back",1444,-5513.1,1295.1,22.076570510864258,1444,-3967.7,172.1,"Alliance","unreachable",0.0,1},
 {"relay-dest31-back",1444,-5513.1,1295.1,22.076570510864258,1444,-3967.7,172.1,"Horde","routed",2952.57,44},
 {"relay-span-out",1444,-3672.3,211.1,131.03248596191406,1444,-5513.1,1295.1,"Alliance","unreachable",0.0,1},
 {"relay-span-out",1444,-3672.3,211.1,131.03248596191406,1444,-5513.1,1295.1,"Horde","routed",3262.784,32},
 {"relay-span-back",1444,-5513.1,1295.1,22.076570510864258,1444,-3672.3,211.1,"Alliance","unreachable",0.0,1},
 {"relay-span-back",1444,-5513.1,1295.1,22.076570510864258,1444,-3672.3,211.1,"Horde","routed",3262.784,46},
 {"main-stock-control-out",1444,-4182.1,336.2,59.354000091552734,1444,-5094.6,236.2,"Alliance","routed",1025.031,8},
 {"main-stock-control-out",1444,-4182.1,336.2,59.354000091552734,1444,-5094.6,236.2,"Horde","routed",1025.031,8},
 {"main-stock-control-back",1444,-5094.6,236.2,46.417327880859375,1444,-4182.1,336.2,"Alliance","routed",1025.031,10},
 {"main-stock-control-back",1444,-5094.6,236.2,46.417327880859375,1444,-4182.1,336.2,"Horde","routed",1025.031,11},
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
  local a,b=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y));assert(a==1)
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
 world=1;t=t+40;mode="outdoors";indoors=false;instance=false;side=faction or q[9];crossProject="available"
 local from,to=point(m,x,y),point(tm,tx,ty)
 return from,to,assert(AT.GetBundledWalkingAPI(from),"stock world-1 ground provider")
end

local function quest(q,gate,accept)
 local from,to,api=ticket(q,"Alliance")
 local E,why
 assert(api.EstimateWalks("ordinary quest route",from,{to},function(a,b)E,why=a,b end))
 assert(drain()<300 and E and not why)
 if not accept then
  assert(E[1]==false,"should not estimate an out-of-scope or hostile route")
  local h,r=api.WalkPath("ordinary quest route",from,to,function()error("out-of-scope route returned")end)
  assert(not h and (r=="unreachable" or r=="hostile_settlement"))
  return
 end
 assert(type(E[1])=="number" and math.abs(E[1]-q[11])<.005)
 local path,reason
 assert(api.WalkPath("ordinary quest route",from,to,function(a,b)path,reason=a,b end))
 assert(drain()<300 and path and not reason and math.abs(path.yards-E[1])<.001)
 onContour(path,gate)
end
local A,H,opposed,mainAlliance,mainHorde
local base=AT.NQTDB.MapPinDryLinks[1]
local generic=AT.NQTDB.LocalDryContours[1]
for _,r in ipairs(base.rows)do if r[7] and r[7][1]==979 and r[7][2]==5422 then H=r end end
for _,r in ipairs(generic.rows)do if r[7] and r[7][1]==979 and r[7][2]==5422 then A=r end end
assert(A and H and A[6]==1 and H[6]==2 and #H[5]==81 and #A[5]==81)
for i,p in ipairs(H[5])do assert(p[1]==A[5][i][1] and p[2]==A[5][i][2])end
for _,q in ipairs(cases)do
 if q[10]=="routed" then yes(q) else blank(q,q[10],"outdoors",q[9]) end
 if q[1]=="rank-mainland-out" then
  if q[9]=="Alliance" then mainAlliance=q else mainHorde=q end
 end
 if q[1]=="rank-relay-out" and q[9]=="Alliance" then opposed=q end
end
assert(mainAlliance and mainHorde and opposed)
blank(opposed,"unreachable","outdoors","Alliance")
quest(mainAlliance,A[5],true)
for _,q in ipairs(cases)do
 if q[1]=="rank-mainland-back" and q[9]=="Alliance" then quest(q,A[5],true);break end
end
blank(mainHorde,"interior","indoors","Horde")
blank(mainHorde,"interior","instance","Horde")
blank(mainHorde,"not_walking","swimming","Horde")
blank(mainHorde,"projection","outdoors","Horde","not-ready")
yes(mainHorde)
clientBuild="71037";blank(mainHorde,"unreachable","outdoors","Horde");quest(mainAlliance,A[5],false);clientBuild="71139"
local aScope,hScope=A[8][2],H[8][2]
A[8][2]={1,1,1,1};H[8][2]={1,1,1,1}
blank(mainAlliance,"unreachable","outdoors","Alliance")
blank(mainHorde,"unreachable","outdoors","Horde")
A[8][2]=aScope;H[8][2]=hScope
local gate=A[5];local n=math.floor(#gate/2);local u,v=gate[n],gate[n+1]
local x,y=(u[1]+v[1])*.5,(u[2]+v[2])*.5
local source=AT.NQTDB.FactionSettlementHazards
local temp={};for k,v in pairs(source)do temp[k]=v end
local r={};for i,v in ipairs(source[1])do r[i]=v end;temp[1]=r
r[#r+1]={2,x-.5,y-.5,x+.5,y+.5}
AT.NQTDB.FactionSettlementHazards=temp
blank(mainAlliance,"unreachable","outdoors","Alliance")
quest(mainAlliance,gate,false)
yes(mainHorde)
AT.NQTDB.FactionSettlementHazards=source
yes(mainAlliance)
print("PASS 96 Feralas inner ridge native pin recoveries, both maps, unfriendly relay remains absent without extra work, ordinary adjacent Alliance provider and all exact safety gates")
