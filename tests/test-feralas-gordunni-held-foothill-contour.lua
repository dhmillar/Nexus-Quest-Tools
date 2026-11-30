-- Horde Feralas foothill mid-leg: two exact same-count kill objectives use qualified terrain.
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



local before=os.getenv("NQT_FERALAS_OGRES_BEFORE")=="1"
local origins={{-4000,234.82587064676616,66},{-4031.8407960199006,171.14427860696517,62}}
local function live(actor,record,amount,done)
 return {type="monster",npcID=actor,objectiveID=record,numRequired=amount,finished=done,numFulfilled=done and amount or 0}
end
local function focus(slot,finish)
 id,m,tm,world,side=2975,1444,1444,1,"Horde";nx,ny=.7586,.3386
 -- Deliberately reorder the same-count native objective rows.
 objectives={live(5232,382053,5,true),live(5237,382052,10,finish or slot~=2),live(5229,382051,10,finish or slot~=1)}
end
local function scene()
 AT.CancelQuestWalking();t=t+40;local work=update()
 local a,b=layers();local r=AT.snapshot
 return AT.worldStatus,r and r.path,a,b,r and r.selected,work
end
local n=0
for _,origin in ipairs(origins)do
 x,y,z=unpack(origin)
 for slot=1,2 do
  focus(slot)
  for _,v in ipairs({false,true})do
   native=v
   for _,host in ipairs({1444,1414})do
    mapShown=host
    local s,p,a,b,pick,work=scene()
    if before then assert(s=="unreachable" and not p and a==0 and b==0)
    else
     assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and pick.map==1444)
     local _,go=AT.GetFocusedQuestRouteTargets(m)
     local matched=false
     for _,target in ipairs(go)do if target.map==pick.map and target.x==pick.x and target.y==pick.y then matched=true end end
     assert(matched and work<=3,"did not select an actual remaining objective")
     assert(pick.x==(native and .7586 or slot==1 and .758 or .7581) and pick.y==(native and .3386 or slot==1 and .3378 or .3376),"selected the other same-count kill spot")
     assert(p.yards>=128.96 and p.yards<=223.13)
     for i=2,#p.waypoints do
      assert(p.cumulativeYards[i]>p.cumulativeYards[i-1] and AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],p.waypoints[i]))
     end
    end
    n=n+1
   end
  end
 end
end

focus(1);mapShown=1444
local function hold(specific)
 local s,p,a,b=scene()
 assert(not p and a==0 and b==0 and (not specific or s==specific),"blocked or unrelated route changed: "..tostring(s))
end
-- A nearby unsigned link from the high shelf must never piggyback.
x,y,z=-3880.597014925373,115.42288557213931,144
for _,n in ipairs({false,true})do native=n;hold("unreachable")end
x,y,z=unpack(origins[1])
native=false
side="Alliance";hold();side=nil;hold();side="Horde"
clientBuild="71037";hold();clientBuild="71139"
z=z+72;hold();z=origins[1][3]
indoors=true;hold();indoors=false
instance=true;hold();instance=false
held=false;hold();held=true
ready=true;hold();ready=false
focus(1,true);hold("objective_missing")
focus(1)
objectives[3].npcID=5237;hold("objective_missing")
focus(1)
objectives[3].objectiveID=382052;hold("objective_missing")
focus(1)

-- The faction obstacle runs across the added foot corridor, not the two compact endpoints.
local old=AT.NQTDB.FactionSettlementHazards
local copy={};for k,v in pairs(old)do copy[k]=v end
local guards={};for k,v in ipairs(old[1] or {})do guards[k]=v end
guards[#guards+1]={1,-3980,150,-3957,258}
copy[1]=guards;AT.NQTDB.FactionSettlementHazards=copy
hold()
AT.NQTDB.FactionSettlementHazards=old

-- An exact map pin on the existing same-side route still owns the selected point.
local u,v=norm(1444,origins[2][1],origins[2][2])
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(u,v)}end
local s,p,a,b,pick=scene()
assert(s=="routed" and p and a>0 and b>0 and pick.map==m and pick.x==u and pick.y==v)
print("PASS scoped Feralas held ogre routes "..n)

