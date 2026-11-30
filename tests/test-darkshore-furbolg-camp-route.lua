-- How Big a Threat? First-step camp discovery, not a target to attack.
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
local mapShown=1439
local chart={[1439]={1439,1,3,1414,3966.6665039062,-3608.3332519531,8333.3330078125,2941.6665039062}}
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
local locale="enUS"
function GetLocale()return locale end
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


local u,v=.4036,.5345
local origins={{5958.20895522388,298.5074626865672,26},{5998.0099502487565,401.9900497512438,24},{5998.0099502487565,250.7462686567164,22},{6053.731343283583,354.228855721393,24},{5966.169154228855,330.3482587064677,22},{6029.850746268657,266.6666666666667,24},{5966.169154228855,266.6666666666667,28}}
local before=os.getenv("NQT_DARKSHORE_CAMP_BEFORE")=="1"
local concept="Find a corrupt furbolg camp"
local function setup()
 id,m,tm,world,side=984,1439,1439,1,"Alliance"
 nx,ny=u,v
 held,ready,instance,indoors=true,false,false,false
 objectives={{type="monster",numRequired=1,numFulfilled=0,finished=false,text=concept}}
end
local function scene()
 AT.CancelQuestWalking();t=t+40;local work=update()
 local a,b=layers();local r=AT.snapshot
 return AT.worldStatus,r and r.path,a,b,r and r.selected,work
end
local function expectPath()
 local s,p,a,b,k,work=scene()
 assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and k.map==1439 and k.x==u and k.y==v,
 ("wrong discovery route: %s [%s,%s] from %.1f %.1f on %s"):format(tostring(s),a,b,x,y,side))
 return p,work
end
local function blank(expected)
 local s,p,a,b=scene()
 assert(not p and a==0 and b==0 and (not expected or s==expected),"unexpected discovery line: "..tostring(s))
end
local n,low,high,maxwork=0,math.huge,0,0
for _,o in ipairs(origins)do
 x,y,z=unpack(o)
 for _,host in ipairs({1439,1414})do
  setup();mapShown=host;native=true
  local base=expectPath()
  native=false
  if before then blank("objective_missing")
  else
   local p,work=expectPath()
   assert(p.yards==base.yards and #p.waypoints==#base.waypoints)
   for i,pt in ipairs(p.waypoints)do
    local q=base.waypoints[i]
    assert(pt.map==q.map and pt.x==q.x and pt.y==q.y and p.cumulativeYards[i]==base.cumulativeYards[i])
    if i>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],pt))end
   end
   low,high,maxwork=math.min(low,p.yards),math.max(high,p.yards),math.max(maxwork,work)
  end
  n=n+1
 end
end
local function readyCheck()
 setup();native=false;x,y,z=unpack(origins[1]);mapShown=1439
 objectives[1].finished=true;objectives[1].numFulfilled=1;ready=true
 for _,host in ipairs({1439,1414})do
  mapShown=host
  local s,p,a,b,k=scene()
  local q,points=AT.GetFocusedQuestRouteTargets(m)
  local hand=points and points[1]
  assert(q==984 and hand and hand.map==1439 and hand.x==.3933 and hand.y==.4348,"ready must still point to Terenthis")
  assert(not k or k.map~=1439 or k.x~=u or k.y~=v)
  assert(s=="offmesh" and not p and a==0 and b==0,"unrelated masked ready approach changed")
 end
end
readyCheck()
if before then print(("PASS stock Darkshore camp: %d genuine bundle misses and working native controls"):format(n));return end
setup();native=false;x,y,z=unpack(origins[1]);mapShown=1439
local row=objectives[1]
local function notAttack()
 assert(not AT.GetQuestKillMobName(id,row,row.text) and not AT.GetQuestObjectiveNPC(id,row,row.text),
  "a discovery row should not expose an attack or actor macro")
end
notAttack()
row.npcID=277995;row.objectiveID=385490;expectPath();notAttack()
row.npcID=nil;row.text=nil;expectPath()
row.text=concept;row.objectiveID=nil;row.npcID=277995;expectPath();notAttack()
row.npcID=2055;blank("objective_missing") -- an explicit wrong identity beats the exact label
row.npcID=nil;row.objectiveID=385491;blank("objective_missing")
row.objectiveID=nil;row.text=concept..": 0/1";expectPath()
row.text="Find a different furbolg camp";blank("objective_missing")
row.text=nil;blank("objective_missing")
row.text=concept;row.numRequired=2;blank("objective_missing");row.numRequired=1
objectives[2]={type="monster",numRequired=1,finished=false,text=concept};blank("objective_missing");objectives[2]=nil
locale="frFR";blank("objective_missing");locale="enUS"
setup();side="Horde";blank();side=nil;blank();side="Alliance"
held=false;blank();held=true
instance=true;blank();instance=false
indoors=true;blank();indoors=false
objectives[1].finished=true;objectives[1].numFulfilled=1;blank("objective_missing")
setup();id=985;blank() -- same title is a different quest with a different task
setup()
local wx,wy=norm(m,origins[2][1],origins[2][2])
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(wx,wy)}end
local s,p,a,b,k=scene()
assert(s=="routed" and p and a>0 and b>0 and k.x==wx and k.y==wy,"manual player pin must remain the route")
assert(maxwork<=7,"unexpected extra callbacks")
print(("PASS Darkshore camp: %d routes, %.3f–%.3f yd, %d max callbacks; passive exact caption, typed identity, hand-in and player pins"):format(n,low,high,maxwork))
