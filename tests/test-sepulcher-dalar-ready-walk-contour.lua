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
 [1421]={1421,0,3,1415,-1133.3332519531,-750,1666.6666259766,3449.9997558594},
 [1415]={1415,0,2,947,-16000,-19199.900390625,7466.6000976562,16000}}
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
local id,objective,native,ready,held=0,nil,false,true,true
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
C_QuestLog={
 IsOnQuest=function(q)return held and q==id end, ReadyForTurnIn=function(q)return ready and q==id end,
 GetQuestObjectives=function(q)return q==id and {objective} or {} end,
 GetNextWaypointForMap=function(q,map) if q==id and native and map==tm then return norm(map,tx,ty) end end,
 GetNextWaypoint=function(q) if q==id and native then return tm,norm(tm,tx,ty) end end,
 GetQuestsOnMap=function(map)if native and map==tm then local u,v=norm(map,tx,ty); return {{questID=id,x=u,y=v,isQuestStart=false,inProgress=false}} end return {}end,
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



local before=os.getenv("NQT_SEPULCHER_BEFORE")=="1"
local ids={99,421,422,423,424,481,1014,98298,98299}
local sx,sy,sz=616.9154228855722,1596.0199004975125,132
local gx,gy=549.1,1595.5
m,tm,world,tx,ty,side=1421,1421,0,gx,gy,"Horde"
local function scene()
 AT.CancelQuestWalking();t=t+40;local work=update()
 local a,b=layers();local route=AT.snapshot
 return AT.worldStatus,route and route.path,a,b,route and route.selected,work
end
local count=0
for _,q in ipairs(ids)do
 id=q;x,y,z=sx,sy,sz
 for _,n in ipairs({true,false})do
  native=n
  for _,host in ipairs({1421,1415})do
   mapShown=host
   local s,p,a,b,selected,work=scene()
   if before then assert(s=="unreachable" and not p and a==0 and b==0)
   else
    assert(s=="routed" and p and a>0 and b>0,"candidate did not reach the actual ready target")
    assert(selected.map==1421 and not p.roadAware and not p.nearbyApproach and work<=3)
    local _,goal=AT.GetFocusedQuestRouteTargets(m)
    assert(goal[1] and selected.x==goal[1].x and selected.y==goal[1].y,"connector moved the real quest target")
    assert(p.yards>=74.94 and p.yards<=82.91)
    for i=2,#p.waypoints do
     assert(p.cumulativeYards[i]>p.cumulativeYards[i-1] and AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],p.waypoints[i]))
    end
   end
   count=count+1
  end
 end
end

id=423;m,tm,world=1421,1421,0;mapShown=m;native=true
local function none()
 local s,p,a,b=scene()
 assert(not p and a==0 and b==0,"unrelated/layered scene unexpectedly used dry link: "..tostring(s))
 return s
end
-- Physically separate higher shelf. Do not connect it through the new short walk.
x,y,z=608.955223880597,1651.7412935323384,152
for _,mode in ipairs({true,false})do native=mode;assert(none()=="unreachable")end
native=true
x,y,z=sx,sy,sz
side="Alliance";none();side=nil;none();side="Horde"
clientBuild="71091";none();clientBuild="71139"
z=sz+44;none();z=sz
indoors=true;none();indoors=false
instance=true;none();instance=false
held=false
native=false;none();held=true
ready=false;none();ready=true
native=true

-- Block the physical corridor but neither surveyed compact endpoint.
local old=AT.NQTDB.FactionSettlementHazards
local copy={};for k,v in pairs(old)do copy[k]=v end
local region={};for k,v in ipairs(old[0] or {})do region[k]=v end
region[#region+1]={1,580,1591,591,1594.5}
copy[0]=region;AT.NQTDB.FactionSettlementHazards=copy
assert(none()=="unreachable")
AT.NQTDB.FactionSettlementHazards=old

-- Existing same-component route remains direct on the safe side. An independently
-- chosen map pin keeps priority rather than the recovered ready quest taking over.
x,y,z=497.5124378109453,1596.0199004975125,126
local s,p,a,b,pick,work=scene()
assert(s=="routed" and p and a>0 and b>0 and math.abs(p.yards-47.76119403)<.0001)
local u,v=norm(m,521.3930348258707,1611.9402985074628)
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(u,v)}end
s,p,a,b,pick=scene()
assert(s=="routed" and p and a>0 and b>0 and pick.map==m and pick.x==u and pick.y==v)
print("PASS scoped Sepulcher ready turn-in dry connector "..count)

