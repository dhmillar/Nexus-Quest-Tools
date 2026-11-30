-- Separation Anxiety: two same-count items on distinct Hinterlands terrain floors.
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

local function layers()
 local a,b=0,0
 for _,line in ipairs(widgetList)do if line.isLine and line.shown and line.parent.shown then
  if line.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return a,b
end


local cases={
 {slot=1,item=19069,record=383844,u=0.5865,v=0.647,origins={{-226.86567164179104,-3800.9950248756218,240},{-226.86567164179104,-3793.0348258706467,240},{-290.547263681592,-3808.9552238805973,238}},otherFloor={{-195.02487562189054,-3880.597014925373,216},{-123.38308457711443,-3840.7960199004974,210},{-195.02487562189054,-3904.4776119402986,216},{-195.02487562189054,-3737.313432835821,268},{-250.7462686567164,-3737.313432835821,282}}},
 {slot=2,item=19070,record=383845,u=0.6213,v=0.7526,origins={{-433.8308457711443,-3928.3582089552237,216},{-425.87064676616916,-3936.3184079601992,216},{-489.55223880597015,-4039.8009950248756,216},{-314.4278606965174,-3936.3184079601992,216}},otherFloor={{-401.9900497512438,-4000,196},{-545.273631840796,-3936.3184079601992,238},{-417.91044776119406,-3856.716417910448,238},{-362.18905472636817,-4031.8407960199006,174}}}}

local before=os.getenv("NQT_SEPARATION_BEFORE")=="1"
local function step()
 AT.CancelQuestWalking();t=t+40
 local callbacks=update()
 local a,b=layers()
 local snap=AT.snapshot
 return AT.worldStatus,snap and snap.path,a,b,snap and snap.selected,callbacks
end
local function entry(c,done)
 return {type="item",itemID=c.item,objectiveID=c.record,numRequired=1,numFulfilled=done and 1 or 0,finished=done}
end
local function setup(c)
 id,m,tm,world,side=7849,1425,1425,0,"Horde"
 nx,ny=c.u,c.v
 -- Deliberately reordered relative to the native quest record storage indexes.
 objectives={entry(cases[2],c.slot~=2),entry(cases[1],c.slot~=1)}
end
local shown,heldCliffs=0,0
for _,c in ipairs(cases)do
 setup(c)
 for _,origin in ipairs(c.origins)do
  x,y,z=unpack(origin)
  for _,host in ipairs({1425,1415})do
   mapShown=host
   native=true
   local s,p,a,b,pick,work=step()
   assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and pick.map==1425 and pick.x==nx and pick.y==ny and work<=3)
   local prev=p
   native=false
   s,p,a,b,pick,work=step()
   if before then
    assert(s=="objective_missing" and not p and a==0 and b==0)
   else
    assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and pick.map==1425 and pick.x==nx and pick.y==ny and work<=3)
    assert(#p.waypoints==#prev.waypoints and p.yards==prev.yards)
    for i,w in ipairs(p.waypoints)do
     local other=prev.waypoints[i]
     assert(w.map==other.map and w.x==other.x and w.y==other.y and p.cumulativeYards[i]==prev.cumulativeYards[i])
     if i>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],w))end
    end
    print(("MEASURE %d %d %.9f %d"):format(c.slot,host,p.yards,work))
   end
   shown=shown+1
  end
 end
 for _,origin in ipairs(c.otherFloor)do
  x,y,z=unpack(origin)
  for _,host in ipairs({1425,1415})do
   mapShown=host
   native=true
   local s,p,a,b=step()
   assert(s=="unreachable" and not p and a==0 and b==0,"unproved native other-floor clip")
   native=false
   s,p,a,b=step()
   assert(s==(before and "objective_missing" or "unreachable") and not p and a==0 and b==0,"unproved standalone other-floor clip")
   heldCliffs=heldCliffs+1
  end
 end
end
if before then print(("PASS baseline Separation Anxiety: %d missing, %d other floor"):format(shown,heldCliffs));return end

for _,c in ipairs(cases)do
 native=false;mapShown=1425
 setup(c);x,y,z=unpack(c.origins[1])
 local row=objectives[3-c.slot]
 local alien=cases[3-c.slot]
 local function hold(expected)
  local s,p,a,b=step()
  assert(s==(expected or "objective_missing") and not p and a==0 and b==0,"unqualified record/faction has a route: "..tostring(s))
 end
 local function route()
  local s,p,a,b,pick=step()
  assert(s=="routed" and p and a>0 and b>0 and pick.map==1425 and pick.x==nx and pick.y==ny)
 end
 row.itemID=nil;route()
 row.itemID=c.item;row.objectiveID=nil;route()
 row.objectiveID=alien.record;hold()
 row.itemID=alien.item;row.objectiveID=c.record;hold()
 row.itemID=nil;row.objectiveID=nil;hold()
 setup(c);objectives[3-c.slot].finished=true;hold()
 setup(c);side="Alliance";hold();side=nil;hold();side="Horde"
 held=false;hold("no_quest");held=true
 instance=true
 local _,p,a,b=step();assert(not p and a==0 and b==0);instance=false

 -- Both item records may be active; the solver must pick the one on the player's valid floor.
 setup(c);objectives[c.slot].finished=false;objectives[c.slot].numFulfilled=0;route()
 local original=AT.NQTDB.FactionSettlementHazards
 local copy={};for k,v in pairs(original)do copy[k]=v end
 local hazards={};for j,v in ipairs(copy[world] or {})do hazards[j]=v end
 local _,pnt=C_Map.GetWorldPosFromMapPos(m,vec(nx,ny))
 local xx,yy=pnt:GetXY()
 hazards[#hazards+1]={1,xx-8,yy-8,xx+8,yy+8}
 copy[world]=hazards;AT.NQTDB.FactionSettlementHazards=copy
 setup(c);hold("hostile_settlement")
 AT.NQTDB.FactionSettlementHazards=original

 local dest=c.origins[#c.origins]
 local pu,pv=norm(m,dest[1],dest[2])
 C_Map.HasUserWaypoint=function()return true end
 C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(pu,pv)}end
 local s,p,a,b,pick=step()
 assert(s=="routed" and p and a>0 and b>0 and pick.map==m and pick.x==pu and pick.y==pv,"manual map pin lost control")
 C_Map.HasUserWaypoint=function()return false end
 C_Map.GetUserWaypoint=function()return nil end
end
print(("PASS Separation Anxiety %d exact paths, %d unsafe neighboring floor replays held"):format(shown,heldCliffs))
