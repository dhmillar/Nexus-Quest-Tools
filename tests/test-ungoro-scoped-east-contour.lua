-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local addon=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(addon.."/"..f..".lua"))("NQT",AT)end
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
local mapShown=1449
local chart={
 [1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return mapShown end,GetCanvas=function()return worldCanvas end}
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
 HasUserWaypoint=function()return false end,
 GetUserWaypoint=function()return nil end,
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
local id,objective,native=0,nil,false
local onQuest,ready=true,false
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
C_QuestLog={
 IsOnQuest=function(q)return q==id and onQuest end, ReadyForTurnIn=function(q)return q==id and ready end,
 GetQuestObjectives=function(q)return q==id and objective or {} end,
 GetNextWaypointForMap=function(q,map) if q==id and native and map==tm then return norm(map,tx,ty) end end,
 GetNextWaypoint=function(q) if q==id and native then return tm,norm(tm,tx,ty) end end,
 GetQuestsOnMap=function(map) if ready and native and map==tm then local a,b=norm(tm,tx,ty);return {{questID=id,uiMapID=tm,inProgress=false,isQuestStart=false,x=a,y=b}} end return {} end,
}
function GetLocale()return "enUS"end
for _,f in ipairs({"Quests","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end

AT.InitQuestRoute()


local function painted()
 local a,b=0,0
 for _,l in ipairs(widgetList)do if l.isLine and l.shown and l.parent.shown then
  if l.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return a,b
end

-- Terrain-cell center matching the long circuit's eastern floor. The
-- southern destination is the archived Torwa Pathfinder (9619) position,
-- not a guess at the exact quest marker or position from a screen capture.
m,tm,mapShown,world=1449,1449,1449,1
local north={-6682.5870646766,-2097.5124378109,-272}
local south={-7843.5,-2114.4,-258}
local pin=false
C_Map.HasUserWaypoint=function()return pin end
C_Map.GetUserWaypoint=function() if pin then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end
local function run(src,goal,pinned)
 x,y,z=unpack(src); tx,ty=goal[1],goal[2]
 id,ready,onQuest,native,pin=4290,true,true,true,pinned
 AT.CancelQuestWalking();t=t+40;update()
 local mini,big=painted()
 local path=AT.snapshot and AT.snapshot.path
 local leastEast=1
 for _,p in ipairs(path and path.waypoints or {}) do
  if p.map==1449 then leastEast=math.min(leastEast,p.x) end
 end
 if path then
  local a,b=norm(tm,tx,ty)
  local selected=AT.snapshot.selected
  assert(selected and selected.map==tm and math.abs(selected.x-a)<1e-6 and math.abs(selected.y-b)<1e-6,
   "scoped contour must keep the exact native request target")
  assert(path.cumulativeYards[#path.waypoints]==path.yards)
  for i=2,#path.waypoints do
   assert(path.cumulativeYards[i]>path.cumulativeYards[i-1])
   assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],path.waypoints[i]))
  end
 end
 return AT.worldStatus,path and path.yards or 0,leastEast,mini,big
end
local diagnostic=os.getenv("NQT_EXPECT_BASELINE")=="1"
for _,faction in ipairs({"Alliance","Horde"}) do
 side=faction
 for _,case in ipairs({{north,south,false},{north,south,true},{south,north,true}}) do
  local st,yards,west,mini,big=run(unpack(case))
  assert(st=="routed" and mini>0 and big>0,"dry walk must paint on both maps: "..tostring(st))
  print(string.format("%s (%s) %.6f yd, west edge %.6f, minimap/world %d/%d",side,tostring(case[3]),yards,west,mini,big))
  if diagnostic then
   assert(yards>3700 and west<.32,"public build should reproduce the westward circuit")
  else
   assert(yards<1950 and west>.66,"verified east contour should replace the westward circuit")
  end
 end
end

side="Alliance"
clientBuild="71140"
local st,yards,west=run(north,south,false)
assert(st=="provider_missing" and yards==0,"off-build must not use current-build proof: "..st)
clientBuild="71139"
local hazards=AT.NQTDB.FactionSettlementHazards
AT.NQTDB.FactionSettlementHazards={[0]=hazards[0],[1]={{2,-7510,-2188,-7501,-2179}}}
for _,r in ipairs(hazards[1]) do
 table.insert(AT.NQTDB.FactionSettlementHazards[1],r)
end
local fenced,far=run(north,south,false)
assert(fenced=="routed" and far>3700,"a new opposing faction cut must refuse the scoped contour")
AT.NQTDB.FactionSettlementHazards=hazards
side="Unknown"
local unknown,len=run(north,south,false)
assert(unknown=="routed" and len>3700,"unknown faction cannot widen admission of this contour")
side="Alliance"
indoors=true
local state,distance,_,mini,big=run(north,south,false)
assert(state=="interior" and distance==0 and mini==0 and big==0,"indoor state must never use the outdoor contour")
indoors=false
local wrongFloor={north[1],north[2],north[3]+45}
local _,wrongDistance=run(wrongFloor,south,false)
assert(wrongDistance==0,"known contradictory origin height must never use the outdoor contour")
print("PASS exact Un'Goro east contour, both factions, ready quest and reciprocal pin routing, guards")
