-- Raene's Cleansing: signed dry walk to the Glowing Gem's genuine progress locus.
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
local chart={[1440]={1440,1,3,1414,829.16662597656,-4066.6665039062,4672.9165039062,1699.9998779297}}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return mapShown end,GetCanvas=function()return worldCanvas end}
chart[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375}
chart[1415]={1415,0,2,947,-16000,-19199.900390625,7466.6000976562,16000}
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
local id,objectives,native,ready,held=0,nil,false,false,true
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
local nx,ny
C_QuestLog={
 IsOnQuest=function(q)return held and q==id end, ReadyForTurnIn=function(q)return ready and q==id end,
 GetQuestObjectives=function(q)return q==id and objectives or {} end,
 GetNextWaypointForMap=function(q,map) if q==id and native and map==tm then return nx,ny end end,
 GetNextWaypoint=function(q) if q==id and native then return tm,nx,ny end end,
 GetQuestsOnMap=function(map)if native and map==tm then local u,v=nx,ny; return {{questID=id,x=u,y=v,isQuestStart=false,inProgress=true}} end return {}end,
}
function GetLocale()return "enUS"end
for _,f in ipairs({"Quests","QuestMobData","QuestMobs","QuestHUD","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end

AT.InitQuestRoute()

local function layers()
 local a,b=0,0
 for _,line in ipairs(widgetList)do if line.isLine and line.shown and line.parent.shown then
  if line.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return a,b
end


local origins={{2997.0149253731342,561.1940298507462,6},{2973.134328358209,513.4328358208955,6},{2957.2139303482586,505.4726368159204,6},{2949.2537313432836,505.4726368159204,6},{3004.9751243781097,577.1144278606965,6},{2973.134328358209,608.955223880597,26},{2981.094527363184,608.955223880597,24}}

local before=os.getenv("NQT_RAENE_GEM_BEFORE")=="1"
local function setup()
 id,m,tm,world,side=1023,1440,1440,1,"Alliance";nx,ny=.1987,.4469
 objectives={{type="item",itemID=5463,objectiveID=381301,numRequired=1,numFulfilled=0,finished=false,text="Glowing Gem: 0/1"}}
end
local function scene()
 AT.CancelQuestWalking();t=t+40;local work=update()
 local a,b=layers();local r=AT.snapshot
 return AT.worldStatus,r and r.path,a,b,r and r.selected,work
end
setup()
local n=0
for _,o in ipairs(origins)do
 x,y,z=unpack(o)
 for _,host in ipairs({1440,1414})do
  mapShown=host;native=true
  local s,p,a,b,mark,work=scene()
  assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and mark.map==1440 and mark.x==nx and mark.y==ny)
  local stock=p
  if host==1440 then print(("DIST %.8f %d"):format(p.yards,work))end
  native=false
  s,p,a,b,mark,work=scene()
  if before then
   assert(s=="objective_missing" and not p and a==0 and b==0)
  else
   assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and mark.map==1440 and mark.x==nx and mark.y==ny and work<=2)
   assert(p.yards==stock.yards and #p.waypoints==#stock.waypoints)
   for i,v in ipairs(p.waypoints)do
    local same=stock.waypoints[i]
    assert(v.map==same.map and v.x==same.x and v.y==same.y and p.cumulativeYards[i]==stock.cumulativeYards[i])
    if i>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],v))end
   end
  end
  n=n+1
 end
end
if before then print("PASS stock Raene gem route blanks "..n);return end

setup();native=false;mapShown=1440;x,y,z=unpack(origins[1])
local function route()
 local s,p,a,b,mark=scene()
 assert(s=="routed" and p and a>0 and b>0 and mark.map==1440 and mark.x==nx and mark.y==ny,"valid route identity denied")
end
local function blank(reason)
 local s,p,a,b=scene()
 assert(not p and a==0 and b==0 and (not reason or s==reason),"invalid objective state emitted route "..tostring(s))
end
local row=objectives[1]
row.itemID=nil;route() -- exact native objective record
row.objectiveID=nil;route() -- normal game-style legacy objective, genuine QuestHUD item resolution
row.text="Another item: 0/1";blank("objective_missing")
row.text=nil;row.itemID=5463;route() -- native typed ID only
row.objectiveID=381302;blank("objective_missing")
row.itemID=9999;row.objectiveID=381301;blank("objective_missing")
setup();objectives[1].finished=true;blank("objective_missing")
setup();side="Horde";blank("objective_missing");side=nil;blank("objective_missing");side="Alliance"
held=false;blank();held=true
instance=true;blank();instance=false
ready=true
local s,p,a,b,mark=scene()
assert(not mark or mark.map~=1440 or mark.x~=nx or mark.y~=ny,"completed quest still points to an objective instead of hand-in")
ready=false

local guards=AT.NQTDB.FactionSettlementHazards
local copy={};for k,v in pairs(guards)do copy[k]=v end
local mapped={};for k,v in ipairs(guards[1] or {})do mapped[k]=v end
mapped[#mapped+1]={2,2948,547,2962,561}
copy[1]=mapped;AT.NQTDB.FactionSettlementHazards=copy
blank("hostile_settlement")
AT.NQTDB.FactionSettlementHazards=guards

local pu,pv=norm(1440,origins[2][1],origins[2][2])
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=1440,position=vec(pu,pv)}end
local s,p,a,b,mark=scene()
assert(s=="routed" and p and a>0 and b>0 and mark.map==1440 and mark.x==pu and mark.y==pv)
print("PASS exact both-map Glowing Gem quest geometry "..n)
