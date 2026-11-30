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
 [1437]={1437,0,3,1415,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828,172,0.23318278913134166},
 [1415]={1415.0,0.0,2.0,947.0,-16000.0,-19199.900390625,7466.6000976562,16000.0},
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
 {"ash11084-0-out",1437,-4079.6019900497513,-3092.537313432836,8,1437,-4055.721393034826,-3116.417910447761},
 {"ash11084-0-back",1437,-4055.721393034826,-3116.417910447761,10,1437,-4079.6019900497513,-3092.537313432836},
 {"ash11084-1-out",1437,-4079.6019900497513,-3092.537313432836,8,1437,-4063.681592039801,-3124.378109452736},
 {"ash11084-1-back",1437,-4063.681592039801,-3124.378109452736,10,1437,-4079.6019900497513,-3092.537313432836},
 {"ash11084-2-out",1437,-4079.6019900497513,-3092.537313432836,8,1437,-4047.7611940298507,-3108.457711442786},
 {"ash11084-2-back",1437,-4047.7611940298507,-3108.457711442786,10,1437,-4079.6019900497513,-3092.537313432836},
 {"ash11084-3-out",1437,-4087.5621890547263,-3092.537313432836,10,1437,-4063.681592039801,-3124.378109452736},
 {"ash11084-3-back",1437,-4063.681592039801,-3124.378109452736,10,1437,-4087.5621890547263,-3092.537313432836},
}
local expected={609.50056915423,620.75799402985,598.24314427861,612.79779502488}
local function matching(f)
 for _,r in ipairs(AT.NQTDB.MapPinDryLinks[0].rows) do
  if r[11] and r[11][1]==1437 and r[7] and r[7][1]==11084 and r[7][2]==10661 then
   local c=r[11][2][1]
   if c[1]==f[3] and c[2]==f[4] and c[3]==f[7] and c[4]==f[8]
      or c[1]==f[7] and c[2]==f[8] and c[3]==f[3] and c[4]==f[4] then return r end
  end
 end
end

local function assertPrevious(resultGeometry, oldLen)
 assert(not resultGeometry or resultGeometry.yards>oldLen*.8,"unlisted pin used the scoped shortcut")
end
local nPass=0
for k,r in ipairs(fixtures) do
 for _,faction in ipairs({"Alliance","Horde"}) do
  local s,p,a,b,n=run(r,"outdoors",faction)
  local oldLen=expected[math.floor((k-1)/2)+1]
  local row=matching(r); local isNew=row~=nil
  local sizes={71.126041589642,60.564877006025,72.023890637513,52.595839516323}; local len=isNew and sizes[math.floor((k-1)/2)+1] or oldLen
  assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and math.abs(p.yards-len)<.001,r[1])
  assert(not isNew or n<=3,"unexpected callback growth")
  local u,v=norm(r[6],r[7],r[8]);local goal=AT.snapshot.selected
  assert(goal.map==r[6] and goal.x==u and goal.y==v)
  if isNew then
   local shifted={unpack(r)};shifted[8]=r[8]+1
   local _,p2=run(shifted,"outdoors",faction); assertPrevious(p2,oldLen)
   local h={unpack(r)};h[5]=h[5]+12
   _,p2=run(h,"outdoors",faction); assertPrevious(p2,oldLen)
   clientBuild="71037"; _,p2=run(r,"outdoors",faction);assertPrevious(p2,oldLen);clientBuild="71139"
   assert(run(r,"instance",faction)=="interior")
   local old=AT.NQTDB.FactionSettlementHazards;local hazards,layer={},{}
   for key,data in pairs(old)do hazards[key]=data end
   for i,value in ipairs(old[0])do layer[i]=value end
   local xy=row[5][math.floor(#row[5]/2)]; local x,y=xy[1],xy[2]
   local opposing=faction=="Alliance" and 2 or 1
   layer[#layer+1]={opposing,x-.4,y-.4,x+.4,y+.4};hazards[0]=layer;AT.NQTDB.FactionSettlementHazards=hazards
   _,p2=run(r,"outdoors",faction);assertPrevious(p2,oldLen)
   AT.NQTDB.FactionSettlementHazards=old
   nPass=nPass+1
  end
 end
end
assert(nPass==16,"all four Wetlands pairs must take the right shortcut")
print("PASS exact Wetlands shortest reciprocal shortcut, improved routes="..nPass)
