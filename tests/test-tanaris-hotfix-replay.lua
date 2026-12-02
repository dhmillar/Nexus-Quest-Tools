-- Tanaris Field Sampling: witnessed hyena and scorpid credit while the right kit and module are held.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local addon=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(addon.."/"..f..".lua"))("NQT",AT)end
local function nop()end
local widgetList, subscribers={},{}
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
 f.RegisterEvent=function(self,e) subscribers[e]=subscribers[e] or {}; subscribers[e][self]=true end
 f.UnregisterEvent=function(self,e) if subscribers[e] then subscribers[e][self]=nil end end
 f.SetScript=function(self,s,fn) self[s]=fn end
 f.CreateLine=function()local line=widget();line.isLine=true;line.parent=f;widgetList[#widgetList+1]=line;return line end
 f.CreateFontString=function()local str=widget();str.isText=true;str.parent=f;widgetList[#widgetList+1]=str;return str end
 f.CreateTexture=widget;return f
end
Minimap={GetWidth=function()return 170 end,GetHeight=function()return 170 end,GetFrameLevel=function()return 1 end}
C_Minimap={GetViewRadius=function()return 150 end}
function GetMinimapShape()return "SQUARE" end
-- Published chart rectangles for WoW Forever build 71139. Test points
-- independently sampled from dry terrain; not a claim about a live pin.
local mapShown=1446
local chart={[1446]={1446,1,3,1414,-10475,-7118.7495117188,-5875,-218.74998474121}}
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
local failed,bags
C_Item={GetItemCount=function(item,bank,uses) assert(bank==false and uses==false);return bags[item] end}
local queryFailed=function(q) if q==654 then return failed end end
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
local nx,ny
C_QuestLog={
 IsFailed=queryFailed,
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


local cases={
 {slot=1,item=9440,record=380421,module=9437,label="Acceptable Basilisk Sample",u=0.3969,v=0.492,origins={{-8091.542288557214,-2957.2139303482586,42},{-8187.064676616916,-2957.2139303482586,22}}},
 {slot=2,item=9441,record=380422,module=9439,label="Acceptable Hyena Sample",u=0.4289,v=0.5117,origins={{-8179.104477611941,-3180.0995024875624,24},{-8290.547263681592,-3180.0995024875624,20},{-8226.865671641792,-3132.3383084577117,14},{-8226.865671641792,-3227.860696517413,22}}},
 {slot=3,item=9438,record=380423,module=9442,label="Acceptable Scorpid Sample",u=0.3986,v=0.4911,origins={{-8083.582089552239,-2965.174129353234,42},{-8179.104477611941,-2965.174129353234,24},{-8131.3432835820895,-2917.412935323383,36},{-8131.3432835820895,-3020.89552238806,34}}}
}
local before=os.getenv("NQT_OTHER_SAMPLES_BEFORE")=="1"
local function setup(active)
 id,m,tm,world=654,1446,1446,1
 nx,ny=active.u,active.v
 held,ready,instance,indoors,failed=true,false,false,false,false
 C_QuestLog.IsFailed=queryFailed
 bags={[active.module]=1,[8523]=1}
 objectives={}
 for i,c in ipairs(cases)do
  local done=c~=active
  objectives[i]={type="item",itemID=c.item,objectiveID=c.record,numRequired=8,numFulfilled=done and 8 or 3,finished=done,text=c.label..(done and ": 8/8" or ": 3/8")}
 end
 objectives[4]={type="item",itemID=8523,objectiveID=380424,numRequired=1,numFulfilled=1,finished=true,text="Field Testing Kit: 1/1"}
end
local function scene()
 AT.CancelQuestWalking();t=t+40;local work=update()
 local a,b=layers();local r=AT.snapshot
 return AT.worldStatus,r and r.path,a,b,r and r.selected,work
end
local function expectPath(c)
 local s,p,a,b,k,work=scene()
 assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0 and k.map==1446 and k.x==c.u and k.y==c.v,
  ("wrong sample path: %s [%s,%s] slot %d from %.1f %.1f"):format(tostring(s),a,b,c.slot,x,y))
 return p,work
end
local function blank(expected)
 local s,p,a,b=scene()
 assert(not p and a==0 and b==0 and (not expected or s==expected),"incorrect sample route: "..tostring(s))
end
local function checkPhase(c)
 setup(c);native=false;x,y,z=unpack(c.origins[1]);mapShown=1446
 objectives[c.slot].finished=true;objectives[c.slot].numFulfilled=8;ready=true
 local s,p,a,b,marker=scene()
 local q,pts=AT.GetFocusedQuestRouteTargets(m)
 local k=pts and pts[1]
 assert(q==654 and k and k.map==1446 and k.x==.5243 and k.y==.2848,
    "ready must still use Chief Engineer Bilgewhizzle, not a sample spot")
 assert(s=="routed" and p and a>0 and b>0,"existing dry route to the named hand-in changed")
 assert(not marker or marker.map~=1446 or marker.x~=c.u or marker.y~=c.v,
    "the held marker must not be retained in the ready phase")
 return s,k
end
local n,prior,low,high,maxwork=0,0,math.huge,0,0
for _,faction in ipairs({"Horde","Alliance"})do
 side=faction
 for _,c in ipairs(cases)do
  for _,o in ipairs(c.origins)do
   x,y,z=unpack(o)
   for _,host in ipairs({1446,1414})do
    setup(c);mapShown=host;native=true
    local base=expectPath(c)
    native=false
    if before and c.slot~=1 then blank("objective_missing")
    else
     local p,work=expectPath(c)
     assert(p.yards==base.yards and #p.waypoints==#base.waypoints)
     for i,v in ipairs(p.waypoints)do
      local same=base.waypoints[i]
      assert(v.map==same.map and v.x==same.x and v.y==same.y and p.cumulativeYards[i]==base.cumulativeYards[i])
      if i>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],v))end
     end
     if c.slot~=1 then low,high,maxwork=math.min(low,p.yards),math.max(high,p.yards),math.max(maxwork,work) end
    end
    if c.slot==1 then prior=prior+1 else n=n+1 end
   end
  end
 end
end
checkPhase(cases[2])
if before then print(("PASS stock Tanaris samples: %d genuine misses and %d working basilisk controls"):format(n,prior));return end
for j=2,3 do
 local c=cases[j]
 setup(c);native=false;x,y,z=unpack(c.origins[2]);mapShown=1446
 local row=objectives[j]
 row.itemID=nil;expectPath(c) -- exact Forever objective record
 row.objectiveID=nil;expectPath(c) -- actual client-style text without IDs
 row.text="Another sample: 3/8";blank("objective_missing")
 row.text=nil;row.itemID=c.item;expectPath(c)
 row.objectiveID=cases[5-j].record;blank("objective_missing")
 row.objectiveID=c.record;row.itemID=cases[5-j].item;blank("objective_missing")
 setup(c)
 bags[c.module]=nil;bags[cases[5-j].module]=10;blank("objective_missing")
 bags[c.module]=1;bags[8523]=0;blank("objective_missing")
 bags[8523]=nil;blank("objective_missing")
 bags[8523]=1;expectPath(c)
 -- Remove an already displayed line on a live expiration. No provider
 -- override, quest cancellation or reset from this test before refreshing.
 failed=true
 -- The separate renderer has an ordinary two-second transient-target hold.
 -- Allow bounded refreshes, not a forced reset or stale cancellation.
 for _=1,3 do update() end
 local a,b=layers()
 assert(AT.worldStatus=="objective_missing" and a==0 and b==0,"old route survived authoritative failure")
 failed=nil;expectPath(c) -- APIs returning no failure proof keep the kit and identity gates
 C_QuestLog.IsFailed=nil;expectPath(c)
 setup(c);held=false;blank();held=true
 instance=true;blank();instance=false
 indoors=true;blank();indoors=false
 objectives[j].finished=true;objectives[j].numFulfilled=8;blank("objective_missing")
 checkPhase(c)
 setup(c)
 local u,v=norm(m,c.origins[3][1],c.origins[3][2])
 C_Map.HasUserWaypoint=function()return true end
 C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(u,v)}end
 local s,p,a,b,k=scene()
 assert(s=="routed" and p and a>0 and b>0 and k.x==u and k.y==v,"manual waypoint must retain priority")
 C_Map.HasUserWaypoint=function()return false end
 C_Map.GetUserWaypoint=function()return nil end
end
-- Real same-count objective rows remain distinguishable when both are live.
local first,second=cases[2],cases[3]
setup(first)
x,y,z=unpack(first.origins[1]);mapShown=1446
bags[second.module]=1
objectives[3].finished=false;objectives[3].numFulfilled=4;objectives[3].text=second.label..": 4/8"
objectives[2],objectives[3]=objectives[3],objectives[2] -- API order need not be catalog order
local spots=AT.GetObservedQuestObjectiveSpots(654,1446)
assert(spots and #spots==2,"the two same-count steps collapsed")
for _,c in ipairs({first,second})do
 local found
 for _,p in ipairs(spots)do if p[1]==1446 and p[2]==c.u and p[3]==c.v then found=true end end
 assert(found,"a live same-count target was lost")
end
expectPath(first)
objectives[3].finished=true;objectives[3].numFulfilled=8
expectPath(second)
assert(maxwork<=4,"unexpected extra callbacks")
print(("PASS Tanaris samples: %d recovered, %d original basilisk; %.3f–%.3f yd, %d max callbacks"):format(n,prior,low,high,maxwork))

-- Dec 1 cleanup targeting the exact #8524 power source. Simulate both
-- possible orders without resetting NQT between events.
AT.InitQuests()
local function send(event,id)
 for frame in pairs(subscribers[event] or {}) do
  if frame.OnEvent then frame:OnEvent(event,id) end
 end
 update()
end
for _,bagFirst in ipairs({true,false}) do
 for _,pin in ipairs({false,true}) do
  local c=cases[3]
  setup(c); bags[8524]=1; native=false;x,y,z=unpack(c.origins[1]);mapShown=1446
  expectPath(c)
  local u,v=norm(m,c.origins[3][1],c.origins[3][2])
  C_Map.HasUserWaypoint=function()return pin end
  C_Map.GetUserWaypoint=function() if pin then return {uiMapID=m,position=vec(u,v)} end end
  if pin then send("USER_WAYPOINT_UPDATED") end
  objectives[3].finished=true;objectives[3].numFulfilled=8;ready=true
  send("QUEST_LOG_UPDATE")
  send("QUEST_COMPLETE")
  local k=AT.snapshot and AT.snapshot.selected
  assert(k and k.x==(pin and u or .5243) and k.y==(pin and v or .2848),"pre-turn-in destination")
  local function removeBag() bags[8524]=nil;send("BAG_UPDATE_DELAYED") end
  local function removeQuest() held,ready=false,false;send("QUEST_TURNED_IN",654);send("QUEST_REMOVED",654);send("QUEST_LOG_UPDATE") end
  if bagFirst then removeBag();removeQuest() else removeQuest();removeBag() end
  for _=1,5 do update() end
  local a,b=layers()
  if pin then
   k=AT.snapshot and AT.snapshot.selected
   assert(k and k.x==u and k.y==v and a>0 and b>0 and C_Map.HasUserWaypoint(),"quest cleanup must preserve unrelated player pin and visible route")
  else
   assert(a==0 and b==0 and not (AT.snapshot and AT.snapshot.path),"old route remains after confirmed turn-in")
   for _,w in ipairs(widgetList) do
    assert(not(w.isText and w.shown and w.parent.shown and type(w.text)=="string" and w.text:match("%d+ yd")),"stale yardage")
   end
  end
  C_Map.HasUserWaypoint=function()return false end
  C_Map.GetUserWaypoint=function()end
  send("USER_WAYPOINT_UPDATED")
 end
end
print("PASS December 1 power module cleanup: both event orders, with and without deliberate manual pin")