-- Two Nat Pagle quest objectives with signed, honestly labeled dry approach paths.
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
 [1444]={1444,1,3,1414,-6999.9995117188,-1508.3332519531,-2366.6665039062,5441.6665039062},
 [1443]={1443,1,3,1414,-2545.8332519531,-262.5,452.08331298828,4233.3330078125},
 [1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},
 [1435]={1435,0,3,1415,-11150.0,-4516.6665039062,-9620.8330078125,-2222.9165039062}}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return mapShown end,GetCanvas=function()return worldCanvas end}
chart[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375}
chart[1415]={1415,0,2,947,-16000,-19199.900390625,7466.6000976562,16000}
local m,x,y,z,tm,t,side,indoors,instance,world=1444,0,0,0,1444,1,"Alliance",false,false,1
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
 {map=1444,world=1,item=16967,record=382544,nx=0.6239,ny=0.5253,x=-4800.6,y=1105.5,origins={{-4772.139303482587,1134.3283582089553,100},{-4835.820895522388,1134.3283582089553,90},{-4716.417910447762,1022.8855721393035,112},{-4851.741293532338,1054.726368159204,94}},dry=true,approach={{-4811.9402985075,1110.447761194},{-4811.9402985075,1102.4875621891}}},
 {map=1435,world=0,item=16970,record=382545,nx=0.9481,ny=0.4402,x=-10293.9,y=-4397.7,origins={{-10336.3184079602,-4398.0099502487565,2},{-10296.517412935324,-4350.248756218905,16},{-10264.676616915423,-4366.169154228855,4},{-10328.358208955224,-4366.169154228855,12}},dry=true,approach={{-10296.517412935,-4390.0497512438},{-10288.55721393,-4390.0497512438}}},
 {map=1443,world=1,item=16968,record=382546,nx=0.2607,ny=0.7561,x=-1814.6,y=3061.1,origins={{-1611.9402985074628,3060.6965174129355,38},{-1858.7064676616915,3060.6965174129355,2},{-1810.9452736318408,2989.054726368159,24},{-1707.4626865671642,3164.179104477612,10},{-1842.7860696517414,3028.855721393035,10}},dry=false},
 {map=1434,world=0,item=16969,record=382547,nx=0.2642,ny=0.6845,x=-14080.7,y=534.9,origins={{-14037.810945273632,537.3134328358209,6},{-13942.288557213931,672.636815920398,2},{-14045.771144278608,505.4726368159204,2},{-14133.333333333334,481.59203980099505,4}},dry=false}}

local before=os.getenv("NQT_NAT_PAGLE_BEFORE")=="1"
local function step()
 AT.CancelQuestWalking();t=t+40
 local callbacks=update()
 local a,b=layers()
 local snap=AT.snapshot
 return AT.worldStatus,snap and snap.path,a,b,snap and snap.selected,callbacks
end
local function item(c,done)
 return {type="item",itemID=c.item,objectiveID=c.record,finished=done,numRequired=1,numFulfilled=done and 1 or 0}
end
local function focus(index)
 local c=cases[index]
 id,m,tm,mapShown,world=6607,c.map,c.map,c.map,c.world
 nx,ny=c.nx,c.ny
 objectives={}
 for i=#cases,1,-1 do objectives[#objectives+1]=item(cases[i],i~=index) end
end
local function qualifies(last,c)
 local out,position=C_Map.GetWorldPosFromMapPos(last.map,vec(last.x,last.y))
 assert(out==c.world)
 local lx,ly=position:GetXY()
 for _,anchor in ipairs(c.approach)do
  if math.abs(lx-anchor[1])<.01 and math.abs(ly-anchor[2])<.01 then return true end
 end
end
local n=0
for i,c in ipairs(cases)do
 if c.dry then
  focus(i)
  for _,origin in ipairs(c.origins)do
   x,y,z=unpack(origin)
   for _,f in ipairs({"Alliance","Horde"})do
    side=f
    for _,host in ipairs({c.map,chart[c.map][4]})do
     mapShown=host;native=true
     local s,p,a,b,pick,work=step()
     assert(s=="routed" and p and p.nearbyApproach and a>0 and b>0 and pick.map==c.map and pick.x==nx and pick.y==ny,
      "native must report a dry approach with the actual fishing reference retained")
     local nativePath=p
     assert(qualifies(p.waypoints[#p.waypoints],c) and work<=4)
     native=false
     s,p,a,b,pick,work=step()
     if before then
      assert(s=="objective_missing" and not p and a==0 and b==0)
     else
      assert(s=="routed" and p and p.nearbyApproach and not p.verifiedTurnInApproach and a>0 and b>0
       and pick.map==c.map and pick.x==nx and pick.y==ny and work<=4,"no standalone signed fishing approach: "..tostring(s))
      assert(p.yards==nativePath.yards and #p.waypoints==#nativePath.waypoints)
      for j,v in ipairs(p.waypoints)do
       local v0=nativePath.waypoints[j]
       assert(v.map==v0.map and v.x==v0.x and v.y==v0.y and p.cumulativeYards[j]==nativePath.cumulativeYards[j])
       if j>1 then assert(AT.IsFactionWalkSegmentSafe(p.waypoints[j-1],v))end
      end
      assert(qualifies(p.waypoints[#p.waypoints],c),"did not end on independently proved dry approach")
      print(("MEASURE %d %s %d %.8f %d"):format(c.map,side,host,p.yards,work))
     end
     n=n+1
    end
   end
  end
 else
  -- Saltwater/fatigue observations do not become standalone land destinations.
  focus(i);native=false;side="Horde"
  x,y,z=unpack(c.origins[2])
  local s,p,a,b=step()
  assert(s=="objective_missing" and not p and a==0 and b==0)
 end
end
if before then print("PASS stock missing standalone fishing approaches "..n);return end

for i=1,2 do
 local c=cases[i]
 focus(i);native=false;side="Alliance";x,y,z=unpack(c.origins[1])
 local live=objectives[5-i]
 local function hold()
  local s,p,a,b=step()
  assert((s=="objective_missing" or not held and s=="no_quest") and not p and a==0 and b==0,"bad identity or stale stage recovered")
 end
 local function verify()
  local s,p,a,b,pick=step()
  assert(s=="routed" and p.nearbyApproach and a>0 and b>0 and pick.map==c.map and pick.x==nx and pick.y==ny)
 end
 live.itemID=nil;verify() -- exact record-only clients
 live.itemID=c.item;live.objectiveID=nil;verify() -- legacy exact item-only clients
 live.objectiveID=cases[3].record;hold() -- different same-count fish
 live.objectiveID=c.record;live.itemID=cases[3].item;hold()
 live.objectiveID=nil;live.itemID=nil;hold()
 focus(i);live=objectives[5-i];live.finished=true;hold()
 focus(i);held=false;hold();held=true
 instance=true
 local s,p,a,b=step();assert(not p and a==0 and b==0)
 instance=false

 -- With a third same-count item active, the local known fishing site is still kept.
 focus(i);objectives[1].finished=false;objectives[1].numFulfilled=0
 verify()

 -- Faction safety applies to the observed target as well as every traversed path.
 local original=AT.NQTDB.FactionSettlementHazards
 local copied={};for k,v in pairs(original)do copied[k]=v end
 local guards={};for j,v in ipairs(copied[c.world] or {})do guards[j]=v end
 guards[#guards+1]={2,c.x-32,c.y-32,c.x+32,c.y+32}
 copied[c.world]=guards;AT.NQTDB.FactionSettlementHazards=copied
 local blocked={map=c.map,x=c.nx,y=c.ny}
 assert(not AT.IsFactionWalkSegmentSafe(blocked,blocked))
 local s,p,a,b=step();assert((s=="hostile_settlement" or s=="offmesh") and not p and a==0 and b==0,
  ("synthetic guard %d: %s, %d,%d"):format(c.map,tostring(s),a,b))
 native=true
 local nativeS,np,na,nb=step()
 assert(nativeS==s and not np and na==0 and nb==0)
 native=false
 AT.NQTDB.FactionSettlementHazards=original

 -- A separate native map pin remains the route, not the active fishing objective.
 local pu,pv=norm(m,c.origins[2][1],c.origins[2][2])
 C_Map.HasUserWaypoint=function()return true end
 C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(pu,pv)}end
 local s,p,a,b,pick=step()
 assert(s=="routed" and p and a>0 and b>0 and pick.map==m and pick.x==pu and pick.y==pv,("independent pin %d: %s"):format(c.map,tostring(s)))
 C_Map.HasUserWaypoint=function()return false end
 C_Map.GetUserWaypoint=function()return nil end
end
print("PASS two exact dry Nat Pagle fishing approaches; unchanged wet cases "..n)
