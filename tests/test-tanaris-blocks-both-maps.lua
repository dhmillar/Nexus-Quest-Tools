-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local reagentA,reagentB
C_Item={GetItemCount=function(i,bank,uses) assert(bank==false and uses==false); return (i==7586 and reagentA) or 0 end}
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local function mod(f)assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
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
local chart={[1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121}}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return mapShown end,GetCanvas=function()return worldCanvas end}
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=1446,0,0,0,1449,0,0,0,1,"outdoors","Horde",false,false,1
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
local pinned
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
 HasUserWaypoint=function()return pinned~=nil end,
 GetUserWaypoint=function()return pinned end,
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
local id,objective,native=0,nil,false
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
local turn=false
C_QuestLog={
 IsOnQuest=function(q)return q==id end, ReadyForTurnIn=function()return turn end,
 GetQuestObjectives=function(q)return q==id and {objective} or {} end,
 GetNextWaypointForMap=function(q,map) if q==id and native and map==tm then return norm(map,tx,ty) end end,
 GetNextWaypoint=function(q) if q==id and native then return tm,norm(tm,tx,ty) end end,
 GetQuestsOnMap=function()return {}end,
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



m,tm,mapShown=1446,1446,1446
local function go(n,obj)
 native=n
 objective=obj
 AT.CancelQuestWalking();t=t+40;update()
 local status,p=AT.worldStatus,AT.snapshot and AT.snapshot.path
 local a,b=0,0
 for _,line in ipairs(widgetList)do if line.isLine and line.shown and line.parent.shown then
  if line.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return status,p,a,b
end

x,y,z=-7193.6,-3790.4,9.508622169494629
for _,case in ipairs({
 {2882,-10114.4,-4060.8,{type="item",itemID=9275,numRequired=1,finished=false,objectiveID=382210}},
 {8366,-7970.8,-5189.6,{type="monster",npcID=7855,numRequired=10,finished=false,objectiveID=383490}},
})do
 local obj
 id,tx,ty,obj=unpack(case)
 local gx,gy=norm(m,tx,ty)
 for _,n in ipairs({true,false})do
  local status,route,a,b=go(n,obj)
  if id==2882 then
   assert(status=="unreachable" and not route and a==0 and b==0,"must not draw a fabricated Cuergo walking line")
  else
   assert(status=="routed" and route and math.abs(route.yards-2744.9728929346)<.01 and a>0 and b>0,
    "signed Tanaris shore connector must work for active Southsea Shakedown, not only for its manual pin")
  end
  local _,pts=AT.GetFocusedQuestRouteTargets(m);assert(#pts>0,"failure is graph reachability rather than missing target")
 end
 local pu,pv=norm(m,-7109.6,-3774.3)
 pinned={uiMapID=m,position=vec(pu,pv)}
 local status,p,a,b=go(false,obj)
 assert(status=="routed" and p and a>0 and b>0 and AT.snapshot.selected.x==pu and AT.snapshot.selected.y==pv,"known reachable user pin must override this quest")
 pinned=nil
 turn=true
 go(false,obj)
 assert(AT.IsQuestTurnInNavigation(id)==true,"turn-in stage never uses an objective route")
 local _,points=AT.GetFocusedQuestRouteTargets(m)
 for _,p in ipairs(points or {}) do
  assert((p.x-gx)^2+(p.y-gy)^2>.000001,"turn-in used outbound objective point")
 end
 turn=false
end
print("PASS signed Southsea objective recovery, unsupported Cuergo held, explicit pin override, no stale after ready")

id,tx,ty=8366,-7970.8,-5189.6
x,y,z=-7569.6,-4723.5,10.029889106750488
local function obj(id,record,done) return {type="monster",npcID=id,numRequired=10,finished=done,objectiveID=record} end
local function none(o,msg)
 local status,p,a,b=go(true,o)
 assert(status~="routed" and not p and a==0 and b==0,msg)
end
for _,f in ipairs({"Alliance","Horde"}) do
 side=f
 for _,n in ipairs({false,true}) do
  local status,p,a,b=go(n,obj(7855,383490,false))
  assert(status=="routed" and p and math.abs(p.yards-2229.0628272629)<.01 and a>0 and b>0 and AT.GetWalkingNavigationID()==8366,
   "both maps and faction must route verified active Dock Worker credit")
  local target=AT.snapshot.selected
  local u,v=norm(1446,tx,ty)
  assert(target.map==1446 and math.abs(u-target.x)<.00003 and math.abs(v-target.y)<.00003,
   "same quest credit, not a nearby approach or altered map pin")
 end
 none(obj(7856,383490,false),"contradictory creature cannot use the scoped crossing")
 none(obj(7855,383491,false),"contradictory objective record cannot use the scoped crossing")
 none(obj(7855,383490,true),"completed Dock Worker objective must not select the old spot")
 indoors=true;none(obj(7855,383490,false),"not an indoor path");indoors=false
 clientBuild="71140";none(obj(7855,383490,false),"no cross-build approximation");clientBuild="71139"
 local u,v=norm(1446,tx,ty)
 pinned={uiMapID=1446,position=vec(u,v)}
 local status,p,a,b=go(true,obj(7855,383490,false))
 assert(status=="routed" and p and math.abs(p.yards-2229.0628272629)<.01 and a>0 and b>0 and AT.GetWalkingNavigationID()==-1,
  "native pin behavior stays unchanged")
 pinned=nil
end
local rows=assert(AT.NQTDB.MapPinDryLinks[1].rows)
local removed=0
for j=#rows,1,-1 do
 local r=rows[j]
 if r[1]==-1031 and r[2]==-647 and r[3]==-1039 and r[4]==-644 then
  table.remove(rows,j);removed=removed+1
 end
end
assert(removed==1)
none(obj(7855,383490,false),"must not draw if the exact signed crossing is missing")
print("PASS both factions, both renderers, objective/floor/build guards and unchanged pin priority")
