-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(root.."/"..f..".lua"))("NQT",AT)end
local function nop()end
local widgetList={}
local function widget()
 local f={shown=false,SetPoint=nop,ClearAllPoints=nop,SetAllPoints=nop,SetSize=nop,SetFrameLevel=nop, EnableMouse=nop,
  SetShadowOffset=nop,SetTextColor=nop,SetColorTexture=nop,SetThickness=nop,SetStartPoint=nop,SetEndPoint=function(self,_,_,u,v)self.endX,self.endY=u,v end,SetScript=nop,RegisterEvent=nop,UnregisterEvent=nop, SetTexture=nop,Hide=function(f)f.shown=false end,Show=function(f)f.shown=true end}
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
local chart={
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1421]={1421,0,3,1415,-1133.3332519531,-750,1666.6666259766,3449.9997558594},
}
local hostMap=1414
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return hostMap end,GetCanvas=function()return worldCanvas end}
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
 HasUserWaypoint=function()return true end,
 GetUserWaypoint=function()return {uiMapID=tm,position=onMap(tm,tx,ty)}end,
}
local secret, inaccessible, reads={},false,0
function issecretvalue(n)return n==secret end
function UnitPosition() reads=reads+1;if inaccessible then error("protected access") end;return x,y,z,world end
local clientBuild="71139"
function GetBuildInfo()return "1.60.1",clientBuild end
function UnitFactionGroup()return side end
function IsIndoors()return indoors end
function IsSwimming()return mode=="swimming" end
function IsInInstance()return instance end
function GetTime()return t end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
local function drain()
 local callbacks=0
 while #q>0 do callbacks=callbacks+1;assert(callbacks<2500,"cooperative callback cap");table.remove(q,1)()end
 return callbacks
end
local native,complete=false,false
local holding,selectedQuest=true,423
local node1={type="item",itemID=3156,numRequired=6,finished=false}
local node2={type="item",itemID=3157,numRequired=3,finished=false}
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()end
C_QuestLog={IsOnQuest=function(id)return holding and id==selectedQuest end,
    ReadyForTurnIn=function(id)return holding and complete and id==selectedQuest end,
    GetQuestObjectives=function(id)if id==selectedQuest then return {node1,node2} end end,
    GetQuestsOnMap=function(i) if native and i==tm then local U,V=norm(tm,tx,ty);return {{questID=selectedQuest,x=U,y=V,isQuestStart=false,inProgress=not complete}} end return {} end}
C_SuperTrack={GetSuperTrackedQuestID=function()return selectedQuest end}
for _,f in ipairs({"Quests","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end

AT.InitQuestRoute()
local function run()
 AT.CancelQuestWalking();t=t+40
 local count=update()
 local minis,worlds=0,0
 for _,w in ipairs(widgetList)do if w.isLine and w.shown and w.parent.shown then
    if w.parent.parent==worldCanvas then worlds=worlds+1 else minis=minis+1 end
 end end
 return AT.worldStatus,AT.snapshot,minis,worlds,count
end

m,tm,hostMap,world,side=1421,1421,1421,0,"Horde"
local activeX,activeY=885.74666002201,1539.8398668945
local bas=os.getenv("NQT_EXPECT_ARUGAL_BASELINE")=="1"
if not bas then assert(AT.NQTDB.ExactCompletedNativeObjectivePins[423]) end
local function start()
 x,y,z,tx,ty=549.5,1592.6,0,780.4,1589.8
 AT.CancelQuestWalking();t=t+40
end
local function want(wx,wy,yards)
 update()
 local a,b=0,0
 for _,w in ipairs(widgetList)do if w.isLine and w.shown and w.parent.shown then
  if w.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 local p=AT.snapshot and AT.snapshot.selected
 assert(AT.worldStatus=="routed" and p and a>0 and b>0,"missing path on both maps")
 local _,v=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y));local px,py=v:GetXY()
 assert((px-wx)^2+(py-wy)^2<.10^2,debug.traceback("incorrect original or alternate quest pin "..px..","..py))
 assert(math.abs(AT.snapshot.path.yards-yards)<.03,"incorrect length")
end
-- Production route state on the existing independently verified #423 paths.
-- Credit changes within a route sample's lifetime; normal position stays valid.
local originalPoint=vec(norm(tm,780.4,1589.8))
local rawTargets=AT.GetFocusedQuestRouteTargets
local queries=0
AT.GetFocusedQuestRouteTargets=function(...)
 queries=queries+1;return rawTargets(...)
end
local function current()
 local a,b=0,0
 for _,w in ipairs(widgetList)do if w.isLine and w.shown and w.parent.shown then
  if w.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return AT.worldStatus,AT.snapshot,a,b
end
local function tick(dt)
 t=t+dt;AT.RefreshQuestRoute()
end
local function oldPath()
 local st,p,a,b=current()
 assert(st=="routed" and p and p.path and math.abs(p.path.yards-909.26)<.03 and a==41 and b==192)
 return p.path
end
native=true
start();want(780.4,1589.8,909.26)
local p=oldPath()
local stable=queries
tick(.12);assert(oldPath()==p and queries==stable,"stable target triggered an extra solve")
node2.finished=true;node2.numRequired=4
tick(.12);assert(oldPath()==p and queries==stable,"uncertain objective identity dropped old verified route")
node2.numRequired=3;node2.finished=secret
tick(.10);assert(oldPath()==p and queries==stable,"protected completion changed Plan")
node2.finished=true
local u,v=originalPoint:GetXY()
assert(AT.IsCompletedNativeQuestObjectivePoint(423,tm,u,v))
tick(.12)
local st,snapshot,a,b=current()
assert(st~="routed" and not snapshot and a==0 and b==0,"already completed route remained visible before cache expiry")
drain();tick(.10)
local status,s,A,B=current()
assert(status=="routed" and s and math.abs(s.selected.x-.4548)<1e-7 and math.abs(s.selected.y-.2789)<1e-7 and A==41 and B==170,"did not immediately reroute to verified remaining target")
local new=s.path
tick(.12)
assert(AT.snapshot.path==new,"fresh replacement recomputed on paint")

-- Simulate a temporary empty candidate read after positively confirmed credit.
-- The historic nonempty-list fallback may not resurrect that completed point.
node2.finished=false;start();want(780.4,1589.8,909.26)
node2.finished=true
AT.GetFocusedQuestRouteTargets=function()return 423,{},{}end
for _=1,3 do tick(.13);drain();local q,s,A,B=current();assert(q~="routed" and not s and A==0 and B==0)end
AT.GetFocusedQuestRouteTargets=rawTargets
tick(1);drain();tick(.1);assert(AT.snapshot.path and math.abs(AT.snapshot.path.yards-795.32)<.03)

-- A real manual pin is not a tracked item objective even at the same spot.
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=tm,position=originalPoint} end
start();want(780.4,1589.8,909.26)
assert(AT.GetWalkingNavigationID()==-1)
local ordinary=AT.snapshot.path
tick(.12);assert(AT.snapshot.path==ordinary)
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()end
-- Native canonical ready route is likewise independent of earlier item flags.
complete=true;node1.finished=true
start();x,y,tx,ty=780.4,1589.8,551.8,1590;want(551.8,1590,901.30)
local r=AT.snapshot.path
tick(.12);assert(AT.snapshot.path==r and AT.IsQuestTurnInNavigation(423))
print("PASS live completed objective drops cached geometry immediately; stable/pending/manual/ready behavior retained")

