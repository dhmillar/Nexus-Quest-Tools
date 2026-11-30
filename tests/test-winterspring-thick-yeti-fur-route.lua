-- Winterspring Thick Yeti Fur: independently witnessed held objective, without changing the hand-in.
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
local mapShown=1452
local chart={[1452]={1452,1,3,1414,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414}}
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


local objectiveX,objectiveY=.5806,.3308
local origins={{7064.676616915423,-4437.810945273632,678},{6921.393034825871,-4437.810945273632,722},{6969.154228855721,-4485.572139303483,712},{7000.995024875622,-4405.9701492537315,738},{6921.393034825871,-4390.049751243781,728},{6937.313432835821,-4469.651741293533,718}}
local before=os.getenv("NQT_THICK_YETI_FUR_BEFORE")=="1"
local function setup()
 id,m,tm,world=3783,1452,1452,1
 nx,ny=objectiveX,objectiveY
 held,ready,instance=true,false,false
 objectives={{type="item",itemID=12366,objectiveID=380368,numRequired=10,numFulfilled=4,finished=false,text="Thick Yeti Fur: 4/10"}}
end
local function scene()
 AT.CancelQuestWalking();t=t+40;local work=update()
 local a,b=layers();local r=AT.snapshot
 return AT.worldStatus,r and r.path,a,b,r and r.selected,work
end
local function expectPath()
 local s,p,a,b,k,work=scene()
 assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and k.map==1452 and k.x==objectiveX and k.y==objectiveY,
 ("wrong objective path: %s [%s,%s] from %.1f %.1f on %s"):format(tostring(s),a,b,x,y,side))
 return p,work
end
local n,low,high,workmax=0,math.huge,0,0
for _,faction in ipairs({"Horde","Alliance"})do
 side=faction
 for _,o in ipairs(origins)do
  x,y,z=unpack(o)
  for _,host in ipairs({1452,1414})do
   setup();mapShown=host;native=true
   local baseline=expectPath()
   native=false
   if before then
    local s,p,a,b=scene()
    assert(s=="objective_missing" and not p and a==0 and b==0,"fixture did not isolate bundled objective gap: "..tostring(s))
   else
    local p,work=expectPath()
    assert(p.yards==baseline.yards and #p.waypoints==#baseline.waypoints)
    for i,v in ipairs(p.waypoints)do
     local same=baseline.waypoints[i]
     assert(v.map==same.map and v.x==same.x and v.y==same.y and p.cumulativeYards[i]==baseline.cumulativeYards[i])
     if i>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],v))end
    end
    low,high,workmax=math.min(low,p.yards),math.max(high,p.yards),math.max(workmax,work)
   end
   n=n+1
  end
 end
end
local function checkReady()
 setup();native=false;objectives[1].finished=true;objectives[1].numFulfilled=10;ready=true
 for _,host in ipairs({1452,1414})do
  mapShown=host
  local s,_,_,_,marker=scene()
  local q,pts=AT.GetFocusedQuestRouteTargets(m)
  local k=pts and pts[1]
  assert(q==3783 and k and k.map==1452 and math.abs(k.x-.6088)<.002 and math.abs(k.y-.3762)<.002,
    "ready must still target Umi Rumplesnicker, not the fur")
  assert(not marker or marker.map~=1452 or marker.x~=objectiveX or marker.y~=objectiveY,
    "the held marker must not be retained in the ready phase")
  assert(s=="offmesh","the existing masked hand-in status must remain unchanged: "..tostring(s))
 end
end
x,y,z=unpack(origins[2]);checkReady()
if before then print(("PASS stock Thick Yeti Fur: %d genuine bundle misses and working native controls"):format(n));return end
local function blank(expected)
 local s,p,a,b=scene()
 assert(not p and a==0 and b==0 and (not expected or s==expected),"wrong target unexpectedly routed: "..tostring(s))
end
x,y,z=unpack(origins[2]);mapShown=1452
setup();native=false
local row=objectives[1]
row.itemID=nil;expectPath() -- exact objective record
row.objectiveID=nil;expectPath() -- live QuestHUD text fallback, progress already 4/10
row.text="Something Else: 4/10";blank("objective_missing")
row.text=nil;row.itemID=12366;expectPath()
row.objectiveID=380367;blank("objective_missing")
row.itemID=258323;row.objectiveID=380368;blank("objective_missing")
setup()
id=977;blank("objective_missing") -- next same-title quest is a separate ID
id=5163;blank("objective_missing") -- third same-title quest is also separate
id=93406;blank("objective_missing") -- common actor is not common quest/item evidence
setup();held=false;blank();held=true
instance=true;blank();instance=false
objectives[1].finished=true;objectives[1].numFulfilled=10;blank("objective_missing")
setup();mapShown=1452
local u,v=norm(m,origins[4][1],origins[4][2])
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(u,v)}end
local s,p,a,b,k=scene()
assert(s=="routed" and p and a>0 and b>0 and k.x==u and k.y==v,"manual pin must retain navigation ownership, got "..tostring(s))
assert(workmax<=16,"unexpected callback growth")
print(("PASS Thick Yeti Fur: %d routes, %.3f–%.3f yd, up to %d callbacks; ready, same-title, other actor/item and manual controls"):format(n,low,high,workmax))
