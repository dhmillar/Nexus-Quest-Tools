-- Two exact remaining objectives that native POIs could reach but NQT could not route standalone.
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
local chart={[1425]={1425,0,3,1415,-1100,-5425,1466.6666259766,-1575},[1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062}}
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
for _,f in ipairs({"Quests","QuestMobData","QuestMobs","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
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


local cases={
 {id=81924,map=1444,world=1,faction="both",actor=221935,record=449002,title="Guardian of Feralas",nx=0.5864,ny=0.5209,origins={{-4716.417910447762,1365.1741293532339,88},{-4843.781094527363,1365.1741293532339,80},{-4780.099502487562,1428.8557213930349,94},{-4780.099502487562,1317.4129353233832,88},{-4732.338308457712,1412.9353233830846,88},{-4827.860696517413,1412.9353233830846,82},{-4748.258706467662,1333.3333333333333,90},{-4811.940298507463,1333.3333333333333,90}}},
 {id=7861,map=1425,world=0,faction="Horde",actor=7995,record=384272,title="Vile Priestess Hexx",nx=0.5935,ny=0.7837,origins={{-465.6716417910448,-3856.716417910448,238},{-545.273631840796,-3904.4776119402986,230},{-473.6318407960199,-3793.0348258706467,238},{-513.4328358208955,-3896.5174129353236,230},{-593.0348258706467,-3904.4776119402986,238}}}}

local before=os.getenv("NQT_618_OBJECTIVES_BEFORE")=="1"
local beforeBlank,paths=0,0
local function step()
 AT.CancelQuestWalking();t=t+40
 local work=update()
 local a,b=layers();local p=AT.snapshot and AT.snapshot.path
 local q,main,backups=AT.GetFocusedQuestRouteTargets(m)
 return AT.worldStatus,p,a,b,q,main,backups,work
end
local function live(actor,record,finished,text,count)
 return {type="monster",npcID=actor,objectiveID=record,finished=finished,numFulfilled=finished and (count or 1) or 0,numRequired=count or 1,text=text}
end
local function setup(c)
 id,m,tm,world=c.id,c.map,c.map,c.world
 nx,ny=c.nx,c.ny
 objectives={
  live(c.actor,c.record,false,c.title..": 0/1"),
  c.id==81924 and live(221933,449003,true,"Guardian of the Hinterlands: 1/1") or live(2648,nil,true,"Vilebranch Minions: 20/20",20),
 }
 if c.id==81924 then objectives[3]=live(221928,449004,true,"Guardian of Azshara: 1/1")end
end
local function hasOurSpot(c)
 local active=AT.GetObservedQuestObjectiveSpots(id,m)
 for _,pt in ipairs(active or {})do if pt[1]==c.map and pt[2]==c.nx and pt[3]==c.ny then return true end end
 return false
end
for _,c in ipairs(cases)do
 setup(c)
 for _,f in ipairs(c.faction=="both" and {"Alliance","Horde"} or {c.faction})do
  side=f
  for i,origin in ipairs(c.origins)do
   x,y,z=unpack(origin)
   for _,host in ipairs({c.map,chart[c.map][4]})do
    mapShown=host;native=true
    local s,p,a,b,q,main,_,work=step()
    assert(s=="routed" and p and a>0 and b>0 and q==c.id and main[1].x==nx and main[1].y==ny,"stock native positive: "..c.id.."/"..i.."/"..tostring(s))
    assert(work<30 and AT.IsFactionWalkSegmentSafe(p.waypoints[#p.waypoints],p.waypoints[#p.waypoints]))
    local nativeYards,nativeFirst,nativeLast=p.yards,p.waypoints[1],p.waypoints[#p.waypoints]
    native=false
    s,p,a,b,q,main,_,work=step()
    if before then
     assert(s=="objective_missing" and not p and a==0 and b==0 and #main==0,"expected missing only without the native waypoint: "..c.id)
     beforeBlank=beforeBlank+1
    else
     assert(s=="routed" and p and a>0 and b>0 and q==c.id and #main==1 and main[1].map==c.map and main[1].x==nx and main[1].y==ny,"standalone route missing: "..c.id.."/"..i.."/"..tostring(s))
     local a1,b1=p.waypoints[1],p.waypoints[#p.waypoints]
     assert(p.yards==nativeYards and a1.map==nativeFirst.map and a1.x==nativeFirst.x and a1.y==nativeFirst.y and b1.map==nativeLast.map and b1.x==nativeLast.x and b1.y==nativeLast.y,
      "standalone should preserve the proven native path, not paint a bearing")
     assert(work<30 and not p.verifiedTurnInApproach and hasOurSpot(c))
     for k=2,#p.waypoints do assert(p.cumulativeYards[k]>p.cumulativeYards[k-1] and AT.IsFactionWalkSegmentSafe(p.waypoints[k-1],p.waypoints[k]))end
     paths=paths+1
     print(("MEASURE %d %s %d %d %.9f %d"):format(c.id,side,i,host,p.yards,work))
    end
   end
  end
 end
end
if before then print("PASS stock standalone blanks "..beforeBlank);return end

for _,c in ipairs(cases)do
 setup(c);side=c.faction=="both" and "Alliance" or c.faction;native=false;mapShown=c.map
 x,y,z=unpack(c.origins[1])
 local function hold()
  local _,p=step()
  assert(not hasOurSpot(c) and not p,"unverified identity or inactive stage produced the objective route")
 end
 objectives[1]=live(c.actor+100,c.record,false,"Unknown creature: 0/1");hold()
 objectives[1]=live(nil,nil,false,"");hold()
 objectives[1]=live(c.actor,c.record,true,c.title..": 1/1");hold()
 setup(c);held=false;hold();held=true
 if c.record then
  objectives[1]=live(c.actor,c.record+100,false,c.title..": 0/1");hold()
 end
 setup(c);instance=true;local s,p,a,b=step()
 assert(not p and a==0 and b==0 and not hasOurSpot(c),"instances must not draw outdoor objective paths");instance=false
 setup(c);side=c.faction=="both" and "Alliance" or c.faction
 -- Actual English labels and live-record path, not an invented marker.
 objectives[1]=live(nil,c.record,false,c.title..": 0/1")
 local s,p,a,b=step();assert(s=="routed" and p and a>0 and b>0 and hasOurSpot(c),"cold text/record interface did not recognize exact objective "..c.id)
 if c.record then
  objectives[1]=live(nil,c.record,false,nil)
  local status,path,mini,full=step()
  assert(status=="routed" and path and mini>0 and full>0 and hasOurSpot(c),"exact record-only live interface did not recognize objective "..c.id)
 end

 if c.faction~="both" then
  setup(c);side="Alliance";hold()
  side=nil;hold()
 end
 setup(c);side=c.faction=="both" and "Alliance" or c.faction
 local original=AT.NQTDB.FactionSettlementHazards
 local copied={}; for k,v in pairs(original)do copied[k]=v end
 local hazards={};for i,v in ipairs(copied[world] or {})do hazards[i]=v end
 local worldid,point=C_Map.GetWorldPosFromMapPos(m,vec(nx,ny));assert(worldid==world)
 local gx,gy=point:GetXY()
 hazards[#hazards+1]={side=="Alliance" and 2 or 1,gx-4,gy-4,gx+4,gy+4}
 copied[world]=hazards;AT.NQTDB.FactionSettlementHazards=copied
 local s,p,a,b=step();assert(s=="hostile_settlement" and not p and a==0 and b==0)
 AT.NQTDB.FactionSettlementHazards=original

 -- An independent player pin stays authoritative, and does not inherit quest objectives.
 local pu,pv=norm(m,c.origins[2][1],c.origins[2][2])
 C_Map.HasUserWaypoint=function()return true end
 C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(pu,pv)}end
 local s,p,a,b=step()
 local picked=AT.snapshot and AT.snapshot.selected
 assert(s=="routed" and p and a>0 and b>0 and picked and picked.map==m and picked.x==pu and picked.y==pv,"independent player pin lost")
 C_Map.HasUserWaypoint=function()return false end
 C_Map.GetUserWaypoint=function()return nil end
end
print("PASS exact remaining Treant Avatar and Vile Priestess Hexx both-map paths "..paths)
