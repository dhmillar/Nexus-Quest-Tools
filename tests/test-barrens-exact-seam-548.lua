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
 [1413]={1413.0,1.0,3.0,1414.0,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},
 [1414]={1414.0,1.0,2.0,947.0,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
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

local fixtures={
 {"ash11491-0-out",1413,-879.6019900497513,-1516.4179104477612,142,1413,-847.7611940298508,-1516.4179104477612},
 {"ash11491-0-back",1413,-847.7611940298508,-1516.4179104477612,160,1413,-879.6019900497513,-1516.4179104477612},
 {"ash11491-1-out",1413,-879.6019900497513,-1516.4179104477612,142,1413,-847.7611940298508,-1508.4577114427861},
 {"ash11491-1-back",1413,-847.7611940298508,-1508.4577114427861,164,1413,-879.6019900497513,-1516.4179104477612},
 {"ash11491-2-out",1413,-887.5621890547263,-1516.4179104477612,138,1413,-855.7213930348258,-1508.4577114427861},
 {"ash11491-2-back",1413,-855.7213930348258,-1508.4577114427861,162,1413,-887.5621890547263,-1516.4179104477612},
 {"ash11491-3-out",1413,-879.6019900497513,-1524.3781094527365,136,1413,-847.7611940298508,-1516.4179104477612},
 {"ash11491-3-back",1413,-847.7611940298508,-1516.4179104477612,160,1413,-879.6019900497513,-1524.3781094527365},
}
local expected={["ash11491-0"]=637.97630566124,["ash11491-3"]=631.8230427028}
local active=0
for _,r in ipairs(fixtures) do
 for _,faction in ipairs({"Alliance","Horde"})do
  local status,path,a,b=run(r,"outdoors",faction)
  local prefix=r[1]:match("^(ash11491%-%d)")
  local yards=expected[prefix]
  if yards then
   assert(status=="routed" and path and not path.nearbyApproach and a>0 and b>0 and math.abs(path.yards-yards)<.001,r[1])
   local u,v=norm(r[6],r[7],r[8]); local sel=AT.snapshot.selected
   assert(sel.map==r[6] and sel.x==u and sel.y==v)
   local shift={unpack(r)};shift[8]=r[8]+1
   local _,p,ma,wo=run(shift,"outdoors",faction);assert(not p and ma==0 and wo==0,"off witness pin was routed")
   local floor={unpack(r)};floor[5]=floor[5]+12
   _,p,ma,wo=run(floor,"outdoors",faction);assert(not p and ma==0 and wo==0,"wrong floor pin was routed")
   assert(run(r,"instance",faction)=="interior")
   clientBuild="71037"; _,p,ma,wo=run(r,"outdoors",faction); assert(not p and ma==0 and wo==0,"wrong build allowed"); clientBuild="71139"
   local old=AT.NQTDB.FactionSettlementHazards; local hazards,layer={},{}
   for k,v in pairs(old)do hazards[k]=v end
   for k,v in ipairs(old[1])do layer[k]=v end
   local coords; for _,c in ipairs(AT.NQTDB.MapPinDryLinks[1].rows) do if c[11] and c[11][1]==1413 and c[7][1]==11491 then local n=c[11][2][1]; if n[1]==r[3] and n[3]==r[7] and n[4]==r[8] or n[1]==r[7] and n[3]==r[3] and n[4]==r[4] then coords=c[5];break end end end; local waypoint=assert(coords)[math.floor(#coords/2)]
   local bx,by=waypoint[1],waypoint[2]
   local blocked=faction=="Alliance" and 2 or 1
   layer[#layer+1]={blocked,bx-.4,by-.4,bx+.4,by+.4};hazards[1]=layer;AT.NQTDB.FactionSettlementHazards=hazards
   _,p,ma,wo=run(r,"outdoors",faction);assert(not p and ma==0 and wo==0,"opposing settlement crossed")
   AT.NQTDB.FactionSettlementHazards=old
   active=active+1
  else
   assert(not path and a==0 and b==0,r[1].." controls must remain blank")
  end
 end
end
assert(active==8,"all two pairs, both directions/factions must pass")
print("PASS exact Barrens reciprocal 11491 pin matrix, successes="..active)
