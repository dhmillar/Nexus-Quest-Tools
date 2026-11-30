-- Highvale Ranger is the third exact objective of four with the same 15-kill requirement.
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


local cases={
 {u=0.3156,v=0.4948,origins={{147.2636815920398,-2790.049751243781,112},{195.02487562189054,-2742.2885572139303,122},{195.02487562189054,-2853.731343283582,106},{163.18407960199005,-2758.208955223881,112}}},
 {u=0.318,v=0.4917,origins={{155.22388059701493,-2798.0099502487565,110},{202.98507462686567,-2750.2487562189053,122},{202.98507462686567,-2845.771144278607,108}}},
 {u=0.2911,v=0.4805,origins={{155.22388059701493,-2694.5273631840796,116},{234.82587064676616,-2614.9253731343283,160},{234.82587064676616,-2774.129353233831,124},{187.06467661691542,-2742.2885572139303,120}}},
 {u=0.3228,v=0.476,origins={{290.547263681592,-2813.9303482587065,116},{242.7860696517413,-2885.572139303483,110}}}}
local before=os.getenv("NQT_619_HIGHVALE_BEFORE")=="1"
local points={}
for _,c in ipairs(cases)do points[("%.4f/%.4f"):format(c.u,c.v)]=true end
local function step()
 AT.CancelQuestWalking();t=t+40
 local work=update()
 local a,b=layers()
 local snap=AT.snapshot
 return AT.worldStatus,snap and snap.path,a,b,snap and snap.selected,work
end
local function objective(actor,record,t,complete)
 return {type="monster",npcID=actor,objectiveID=record,text=t and t..(complete and ": 15/15" or ": 0/15"),
  numRequired=15,numFulfilled=complete and 15 or 0,finished=complete}
end
local function focus(actor,record,name,done)
 -- The API row is reordered on purpose: match identity or record, not the Lua row.
 objectives={objective(2693,384237,"Highvale Marksman",true),objective(actor,record,name,done),
             objective(2691,384235,"Highvale Outrunner",true),objective(2692,384234,"Highvale Scout",true)}
end
id,m,tm,world,side=7841,1425,1425,0,"Horde"
focus(2694,384236,"Highvale Ranger",false)
local count,min,max,selectedPoints=0,10000,0,{}
for _,c in ipairs(cases)do
 for _,origin in ipairs(c.origins)do
  x,y,z=unpack(origin)
  for _,host in ipairs({1425,1415})do
   mapShown=host;native=false
   local s,p,a,b,chosen,work=step()
   if before then
    assert(s=="objective_missing" and not p and a==0 and b==0,"baseline did not reproduce standalone blank: "..tostring(s))
    nx,ny=c.u,c.v;native=true
    s,p,a,b,chosen,work=step()
    assert(s=="routed" and a>0 and b>0 and p and chosen.x==nx and chosen.y==ny,"associated native point fails: "..tostring(s))
   else
    assert(s=="routed" and p and a>0 and b>0 and chosen.map==1425,"standalone could not reach a signed locus: "..tostring(s))
    local k=("%.4f/%.4f"):format(chosen.x,chosen.y)
    assert(points[k] and work<12 and not p.nearbyApproach,"not an exact dry objective route")
    selectedPoints[k]=true
    for i=2,#p.waypoints do assert(p.cumulativeYards[i]>p.cumulativeYards[i-1] and AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],p.waypoints[i]))end
    min,max=math.min(min,p.yards),math.max(max,p.yards)
    local refYield,last=p.yards,p.waypoints[#p.waypoints]
    nx,ny=chosen.x,chosen.y;native=true
    s,p,a,b,chosen,work=step()
    assert(s=="routed" and p and a>0 and b>0 and chosen.x==nx and chosen.y==ny and p.yards==refYield
     and p.waypoints[#p.waypoints].x==last.x and p.waypoints[#p.waypoints].y==last.y,"standalone/native routes to same locus diverged")
   end
   count=count+1
  end
 end
end
if before then print("PASS stock standalone blanks "..count);return end

x,y,z=unpack(cases[1].origins[1])
native=false;mapShown=1425
local function mustRoute()
 local s,p,a,b,chosen=step()
 assert(s=="routed" and p and a>0 and b>0 and points[("%.4f/%.4f"):format(chosen.x,chosen.y)],"exact optional field resolution failed")
end
local function hold()
 local s,p,a,b=step()
 assert((s=="objective_missing" or not held and s=="no_quest") and not p and a==0 and b==0,"unsafe or unrelated Ranger identity painted a route: "..tostring(s))
end
focus(nil,384236,nil,false);mustRoute() -- direct actor unavailable, exact native record
focus(nil,nil,"Highvale Ranger",false);mustRoute() -- neither ID available, exact known caption
focus(2694,nil,nil,false);mustRoute() -- legacy typed actor only
focus(2694,384237,"Highvale Ranger",false);hold()
focus(2693,384236,"Highvale Marksman",false)
-- Native row explicitly says another actor; even a matching ranger record cannot relabel it.
hold()
focus(nil,nil,nil,false);hold()
focus(2694,384236,"Highvale Ranger",true);hold()
focus(2694,384236,"Highvale Ranger",false)
local duplicate=objective(2694,384236,"Highvale Ranger",false);objectives[#objectives+1]=duplicate;hold()
focus(2694,384236,"Highvale Ranger",false)
side="Alliance";hold();side=nil;hold();side="Horde"
-- An unrelated historic row retains its own eligibility. The new faction rule is per row.
objectives[3].finished=false;objectives[3].numFulfilled=0
side="Alliance"
local sibling=AT.GetObservedQuestObjectiveSpots(id,m)
assert(sibling and #sibling>0)
for _,p in ipairs(sibling)do assert(not points[("%.4f/%.4f"):format(p[2],p[3])])end
side="Horde";focus(2694,384236,"Highvale Ranger",false)
held=false;hold();held=true
instance=true
local _,p,a,b=step()
assert(not p and a==0 and b==0,"instance used outdoor objective")
instance=false

-- A player's native map pin overrides the verified grouped quest objective.
local u,v=norm(1425,cases[3].origins[1][1],cases[3].origins[1][2])
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=1425,position=vec(u,v)}end
local s,path,aa,bb,selected=step()
assert(s=="routed" and path and aa>0 and bb>0 and selected.x==u and selected.y==v and selected.map==1425,"independent pin lost priority")
local n=0;for _ in pairs(selectedPoints)do n=n+1 end
assert(n==4)
print(("PASS exact Highvale Ranger paths %d tests / %d loci / %.6f to %.6f yd"):format(count,n,min,max))
