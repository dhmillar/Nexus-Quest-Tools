-- Exact observed Unwelcome Visitors Talon credit, Forever 71139. No assumed NPC spawn.
-- Real Lua renderers, simulated APIs; parent projection tested supplied vs unavailable.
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
local mapShown, parentReady=2521,false
local chart={[1425]={1425,0,3,1415,-1100,-5425,1466.6666259766,-1575},[1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062}}
chart[947]={947,0,1,0} -- world overview; child inset projection is API-supplied only
chart[2521]={2521,2991,3,947,1247.9169921875,-1331.25,4956.25,4231.25}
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
   -- Test a parent projection supplied by the client; no claim about its live inset.
   if i==947 and w==2991 and parentReady then
    local u,v=norm(2521,X,Y);return 947,vec(.58+.12*u,.13+.09*v)
   end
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


local function step()
 AT.CancelQuestWalking();t=t+40
 local work=update()
 local a,b=layers();local p=AT.snapshot and AT.snapshot.path
 local q,main,backups=AT.GetFocusedQuestRouteTargets(m)
 return AT.worldStatus,p,a,b,q,main,backups,work
end

id,m,tm,world,side=92741,2521,2521,2991,"Alliance"
nx,ny=.5616,.4011
local function objective(item,record,count,done)
 return {type="item",itemID=item,objectiveID=record,finished=done,numFulfilled=done and count or 0,numRequired=count,text="Shriekling Talons: 0/8"}
end
objectives={objective(254378,465531,8,false)}
local cases={{3371.144278606965,1110.44776119403,822},{3546.268656716418,1110.44776119403,812},{3466.666666666667,1190.0497512437812,812},{3410.945273631841,1166.1691542288559,810}}
local function exact(p,goal)
 return p and goal and #goal==1 and goal[1].map==2521 and goal[1].x==nx and goal[1].y==ny
end
local stock=os.getenv("NQT_EXPECT_STOCK")=="1"
local function check()
 local done=0
 for i,o in ipairs(cases)do
  x,y,z=unpack(o)
  for _,host in ipairs({2521,947})do
   mapShown=host;parentReady=host==947;native=true
   local st,p,mini,full,q,goals=step()
   assert(st=="routed" and mini>0 and full>0 and q==id and exact(p,goals),"native positive "..i.."/"..host.."/"..tostring(st).."/"..full)
   local nativePath=p
   native=false
   st,p,mini,full,q,goals=step()
   if stock then
    assert(st=="objective_missing" and not p and mini==0 and full==0,"stock reclaimed without evidence")
   else
    assert(st=="routed" and mini>0 and full>0 and q==id and exact(p,goals) and p.yards==nativePath.yards,"standalone did not reproduce native route")
    for j,w in ipairs(p.waypoints)do
     local v=nativePath.waypoints[j]
     assert(v and w.map==v.map and w.x==v.x and w.y==v.y,"not identical geometry")
     if j>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[j-1],w))end
    end
    assert(#p.waypoints==#nativePath.waypoints)
   end
   done=done+1
  end
 end
 if stock then print("PASS stock native paths with standalone blank: "..done);return end
 -- Never infer another quest's or faction's pickup; only the current held, open item counts.
 mapShown=2521; parentReady=false; x,y,z=unpack(cases[1]);native=false
 local function noNewPath(label)
  local _,p,mi,wo=step()
  assert(not p and mi==0 and wo==0,label)
 end
 objectives[1]=objective(254379,465532,8,false);noNewPath("wrong exact item/record")
 objectives[1]=objective(254378,465531,7,false);noNewPath("wrong quantity")
 objectives[1]=objective(254378,465531,8,true);noNewPath("already complete")
 objectives[1]=objective(254378,465531,8,false)
 held=false;noNewPath("not held");held=true
 side="Horde";noNewPath("other faction");side=nil;noNewPath("undisclosed faction");side="Alliance"
 instance=true;noNewPath("instance");instance=false
 mapShown=947
 local st,p,mi,wo=step()
 assert(st=="routed" and p and mi>0 and wo==0,"unavailable parent projection must not fabricate parent lines")
 print("PASS standalone exact geometry on zone, projected parent and minimap ("..done.." matched), plus seven guards and projection-unavailable")
end
check()
