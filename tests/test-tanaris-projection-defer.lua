-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local function mod(f)assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..f..".lua"))("NQT",AT)end
local function nop()end
local button,controlCreates
controlCreates=0
local widgetList={}
local function widget()
 local f={shown=false,SetPoint=nop,ClearAllPoints=nop,SetAllPoints=nop,SetSize=nop,SetFrameLevel=nop, EnableMouse=nop,
  SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetStartPoint=nop,SetEndPoint=nop,SetScript=nop,RegisterEvent=nop,UnregisterEvent=nop, SetTexture=nop,Hide=function(f)f.shown=false end,Show=function(f)f.shown=true end}
 function f:IsShown()return self.shown end
 function f:SetText(v)self.text=v end
 return f
end
function CreateFrame(kind,_,parent)
 local f=widget()
 f.parent=parent
 f.SetParent=function(self,p)self.parent=p end
 f.SetFrameStrata=nop
 if kind=="Button" then button=f;controlCreates=controlCreates+1 end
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
 [1446]={1446,1,3,1414,-10475,-7118.7495117188,-5875,-218.74998474121},
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},
}
local canvasWidth,portWidth=1200,1200
local worldCanvas={GetWidth=function()return canvasWidth end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end,
 GetRect=function()return 0,0,1200,800 end,GetEffectiveScale=function()return 1 end}
local nativePort={GetRect=function()return 0,0,portWidth,800 end,GetEffectiveScale=function()return 1 end,
 GetWidth=function()return 1200 end,GetHeight=function()return 800 end}
local visible,view,usableCanvas=true,1414,true
local function validCanvas() if usableCanvas then return worldCanvas end end
WorldMapFrame={IsVisible=function()return visible end,GetMapID=function()return view end,GetCanvas=validCanvas,ScrollContainer=nativePort,
 GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 4 end}
UIParent=widget()
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=1446,0,0,0,1449,0,0,0,1,"outdoors","Alliance",false,false,1
local crossProject="available"
local pin,clears=nil,0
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
 HasUserWaypoint=function()return pin~=nil end,
 GetUserWaypoint=function()return pin end,
 ClearUserWaypoint=function()clears=clears+1;pin=nil;return true end,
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

local linked={1446,-8755.98,-2266.6698443481587,9.442,1449,-6275.98648349605,-1557.9065835204801}
local disconnected={1446,-10268.92,-4033.7597232071194,.569,1449,-7843.553046728503,-2114.38655598141}
local function set(r,reverse)
 if reverse then m,x,y,z,tm,tx,ty=r[5],r[6],r[7],-230.812,r[1],r[2],r[3]
 else m,x,y,z,tm,tx,ty=unpack(r) end
 pin={uiMapID=tm,position=assert(onMap(tm,tx,ty))}
 local ok,why=AT.GetWalkingNavigationID()
 assert(ok==-1 and why=="waypoint")
 return pin
end
local function lines()
 local a,b=0,0
 for _,p in ipairs(widgetList) do
  if p.isLine and p.shown and p.parent.shown then
   if p.parent.parent==worldCanvas then b=b+1 else a=a+1 end
  end
 end
 return a,b
end
local function expect(status,mini,worldMap,witness)
 local work=update()
 local got,_,detail=AT.GetQuestRouteStatus()
 assert(not detail:find("rendering error:",1,true),detail)
 assert(status==got, status.." expected, got "..tostring(got).." after "..work.." work ticks")
 assert(pin==witness and clears==0,"pin was replaced or cleared")
 local a,b=lines()
 assert((a>0)==mini and (b>0)==worldMap,"unexpected map surface lines: "..a.."/"..b)
 for _,p in ipairs(widgetList) do
  if p.isText and p.shown and p.parent.shown and type(p.text)=="string" then
   assert(not p.text:find("NO WALKING",1,true) and not p.text:find("DIRECT BEARING",1,true))
  end
 end
 if status=="routed" then
  local q=assert(AT.snapshot.selected);local u,v=pin.position:GetXY()
  assert(q.map==tm and math.abs(q.x-u)<1e-9 and math.abs(q.y-v)<1e-9)
  assert(AT.snapshot.path.yards>2579 and AT.snapshot.path.yards<4700)
 else assert(not AT.snapshot or not AT.snapshot.path,"stale route") end
end

-- Calculate a real route, then replay its first corner. Model a short
-- client chart reload by putting the unchanged near vertices on a child
-- alias of the original chart. The exact world positions do not change.
local witness=set(linked,false)
visible=true;view=1446;crossProject="available"
AT.InitQuestRoute()
expect("routed",true,true,witness)
local actual=assert(AT.snapshot and AT.snapshot.path)
local alias=42420
chart[alias]=chart[m]
local projectionMissing=true
local worldCoordinates=C_Map.GetWorldPosFromMapPos
C_Map.GetWorldPosFromMapPos=function(mp,p)
 if mp==alias and projectionMissing then return end
 return worldCoordinates(mp,p)
end
local way={}; local adjacentCount=0
local originChart=m
for i,pt in ipairs(actual.waypoints)do
 local fromWorld,wp=worldCoordinates(pt.map,vec(pt.x,pt.y))
 assert(fromWorld==1 and wp)
 local wx,wy=wp:GetXY()
 local dx,dy=wx-x,wy-y
 -- Use a physical gap that leaves at least one valid native edge
 -- inside the renderer's wider 48-edge off-route search.
 local closeFirst=adjacentCount==i-1 and dx*dx+dy*dy<3600
 way[i]=closeFirst and {map=alias,x=pt.x,y=pt.y} or pt
 if closeFirst then
  assert(pt.map==originChart)
  adjacentCount=adjacentCount+1
 end
end
assert(adjacentCount>=2 and adjacentCount<46)
local previous=actual
local path={waypoints=way,yards=actual.yards,cumulativeYards=actual.cumulativeYards}
local target=assert(AT.snapshot.selected)
local launched=0
AT.GetFocusedQuestWalkingPath=function()return path,target,"routed" end
AT.ReplanQuestWalking=function(p)assert(p==path);launched=launched+1 end
local function refresh()
 t=t+.3
 AT.RefreshQuestRoute()
 local _,_,detail=AT.GetQuestRouteStatus()
 assert(not detail:find("rendering error:",1,true),detail)
 assert(pin==witness and clears==0)
end
refresh()
local ml,wl=lines()
assert(launched==0 and not AT.snapshot and ml==0 and wl==0,
 "temporary projection gap must not replan or paint guessed lines on either surface")
projectionMissing=false
refresh()
ml,wl=lines()
assert(launched==0 and AT.snapshot.path==path and ml>0 and wl>0,
 "same measured real route returns to both surfaces after the chart recovers")
assert(path.yards==previous.yards and #path.waypoints==#previous.waypoints)
print("PASS actual packaged Tanaris route, unchanged world geometry, no false replan, both displays regain route and pin remains selected")
