-- The Legacy Heart: exact held progress point for Mogh the Undying, not his spawning mechanic.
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
local chart={[1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531}}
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


local origins={{-13018.905472636816,-800,72},{-13002.985074626866,-831.8407960199005,70},{-13010.945273631842,-807.9601990049752,72},{-13002.985074626866,-839.8009950248756,72},{-13050.746268656716,-784.0796019900498,74},{-13058.706467661692,-776.1194029850747,78},{-12987.064676616916,-871.6417910447761,84}}

local before=os.getenv("NQT_LEGACY_HEART_BEFORE")=="1"
local function setup()
 id,m,tm,world,side=736,1434,1434,0,"Horde";nx,ny=.4788,.442
 objectives={{type="item",itemID=4644,objectiveID=380653,numRequired=1,numFulfilled=0,finished=false,text="The Legacy Heart: 0/1"},
  {type="item",itemID=4646,objectiveID=380651,numRequired=1,numFulfilled=1,finished=true,text="Star of Xil'yeh: 1/1"},
  {type="item",itemID=4641,objectiveID=380652,numRequired=1,numFulfilled=1,finished=true,text="Hand of Dagun: 1/1"}}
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
 for _,host in ipairs({1434,1415})do
  mapShown=host;native=true
  local s,p,a,b,mark,work=scene()
  assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and mark.map==1434 and mark.x==nx and mark.y==ny)
  local stock=p
  if host==1434 then print(("DIST %.8f %d"):format(p.yards,work))end
  native=false
  s,p,a,b,mark,work=scene()
  if before then
   assert(s=="objective_missing" and not p and a==0 and b==0)
  else
   assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and mark.map==1434 and mark.x==nx and mark.y==ny and work<=2)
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
-- Nearby higher signed component: still no unproven connection in either provider.
for _,o in ipairs({{-13098.507462686568,-831.8407960199005,104},{-13050.746268656716,-879.6019900497513,114}})do
 x,y,z=unpack(o)
 for _,host in ipairs({1434,1415})do
  mapShown=host
  for _,haveNative in ipairs({true,false})do
   native=haveNative
   local s,p,a,b=scene()
   assert(s==((before and not native) and "objective_missing" or "unreachable") and not p and a==0 and b==0,"higher tier got an unverified path: "..tostring(s))
  end
 end
end
if before then print("PASS stock Legacy Heart goal blanks "..n);return end

setup();native=false;mapShown=1434;x,y,z=unpack(origins[1])
local function route()
 local s,p,a,b,mark=scene()
 assert(s=="routed" and p and a>0 and b>0 and mark.map==1434 and mark.x==nx and mark.y==ny,"valid route identity denied")
end
local function blank(reason)
 local s,p,a,b=scene()
 assert(not p and a==0 and b==0 and (not reason or s==reason),"invalid objective state emitted route "..tostring(s))
end
local row=objectives[1]
row.itemID=nil;route() -- exact native objective record
row.objectiveID=nil;route() -- normal game-style legacy objective, genuine QuestHUD item resolution
row.text="Another item: 0/1";blank("objective_missing")
row.text=nil;row.itemID=4644;route() -- native typed ID only
row.objectiveID=380651;blank("objective_missing")
row.itemID=9999;row.objectiveID=380653;blank("objective_missing")
setup();objectives[1].finished=true
objectives[2].finished=false;objectives[2].numFulfilled=0;blank("objective_missing")
objectives[3].finished=false;objectives[3].numFulfilled=0;blank("objective_missing")
setup();objectives[2].finished=false;objectives[2].numFulfilled=0;route()
setup();side="Alliance";blank("objective_missing");side=nil;blank("objective_missing");side="Horde"
held=false;blank();held=true
instance=true;blank();instance=false
ready=true
local s,p,a,b,mark=scene()
assert(not mark or mark.map~=1434 or mark.x~=nx or mark.y~=ny,"completed quest still points to an objective instead of hand-in")
ready=false

local guards=AT.NQTDB.FactionSettlementHazards
local copy={};for k,v in pairs(guards)do copy[k]=v end
local mapped={};for k,v in ipairs(guards[0] or {})do mapped[k]=v end
mapped[#mapped+1]={1,-13055,-842,-13043,-828}
copy[0]=mapped;AT.NQTDB.FactionSettlementHazards=copy
blank("hostile_settlement")
AT.NQTDB.FactionSettlementHazards=guards

local pu,pv=norm(1434,origins[#origins][1],origins[#origins][2])
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=1434,position=vec(pu,pv)}end
local s,p,a,b,mark=scene()
assert(s=="routed" and p and a>0 and b>0 and mark.map==1434 and mark.x==pu and mark.y==pv)
print("PASS exact both-map Legacy Heart quest geometry "..n)
