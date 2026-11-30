-- Lost for Words: verified ground connector to the existing Namida Grimtotem objective shelf.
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



local before=os.getenv("NQT_LOST_WORDS_BEFORE")=="1"
local origins={{-4199.004975124378,680.5970149253732,78},{-4199.004975124378,664.6766169154229,74},{-4206.965174129354,672.636815920398,74}}
local function setup()
 id,m,tm,world,side=92878,1444,1444,1,"Horde";nx,ny=.6675,.3872
 objectives={{type="item",itemID=254877,objectiveID=465743,numRequired=1,finished=false,numFulfilled=0}}
end
local function scene()
 AT.CancelQuestWalking();t=t+40;local work=update()
 local a,b=layers();local r=AT.snapshot
 return AT.worldStatus,r and r.path,a,b,r and r.selected,work
end
setup()
local n=0
for i,o in ipairs(origins)do
 x,y,z=unpack(o)
 for _,host in ipairs({1444,1414})do
  mapShown=host
  local nativeYards,original
  for _,v in ipairs({true,false})do
   native=v
   local s,p,a,b,pick,work=scene()
   if before then assert(s=="unreachable" and not p and a==0 and b==0)
   else
    assert(s=="routed" and p and not p.nearbyApproach and not p.verifiedTurnInApproach and a>0 and b>0 and pick.map==1444 and pick.x==nx and pick.y==ny)
    assert(work<5)
    if native then nativeYards=p.yards;original=p else
     assert(p.yards==nativeYards and #p.waypoints==#original.waypoints)
     for j,w in ipairs(p.waypoints)do
      local same=original.waypoints[j]
      assert(w.map==same.map and w.x==same.x and w.y==same.y and p.cumulativeYards[j]==original.cumulativeYards[j])
      if j>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[j-1],w))end
     end
    end
   end
   n=n+1
  end
 end
end

setup();native=true;mapShown=1444
local function blank(expected)
 local s,p,a,b=scene()
 assert(not p and a==0 and b==0 and (not expected or s==expected),"unexpected wrong-scope result: "..tostring(s))
end
-- These distinct, signed neighbor shelves are not connected by this trail.
local denied={{-4159.203980099503,919.4029850746269,186},{-4079.6019900497513,887.5621890547263,226},{-4214.925373134329,855.7213930348258,172},{-4119.402985074627,640.7960199004975,94}}
for _,o in ipairs(denied)do
 x,y,z=unpack(o)
 for _,v in ipairs({true,false})do native=v;blank("unreachable")end
end
x,y,z=unpack(origins[1]);native=false
side="Alliance";blank();side=nil;blank();side="Horde"
clientBuild="71037";blank();clientBuild="71139"
z=z+70;blank();z=origins[1][3]
indoors=true;blank();indoors=false
instance=true;blank();instance=false
held=false;blank();held=true
ready=true
local stage,p0,a0,b0,pick0=scene()
assert(not pick0 or pick0.x~=nx or pick0.y~=ny or pick0.map~=1444,"ready hand-in kept stale objective marker")
assert(not p0 or stage=="routed" and a0>0 and b0>0)
ready=false
objectives[1].finished=true;blank("objective_missing")
setup();objectives[1].itemID=254878;blank("objective_missing")
if not before then setup();objectives[1].objectiveID=465744;blank("objective_missing")end
setup()

local old=AT.NQTDB.FactionSettlementHazards
local copy={};for k,v in pairs(old)do copy[k]=v end
local guards={};for k,v in ipairs(old[1] or {})do guards[k]=v end
guards[#guards+1]={1,-4235,735,-4120,755}
copy[1]=guards;AT.NQTDB.FactionSettlementHazards=copy
blank()
AT.NQTDB.FactionSettlementHazards=old

local u,v=norm(1444,-4159.203980099503,640.7960199004975)
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(u,v)}end
local s,p,a,b,pick=scene()
assert(s=="routed" and p and a>0 and b>0 and pick.map==1444 and pick.x==u and pick.y==v)
print("PASS Lost for Words exact dry held quest leg "..n)

