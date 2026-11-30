-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function mod(f)assert(loadfile(root.."/"..f..".lua"))("NQT",AT)end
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
local chart={
 [1415]={1415,0,2,947,-16000.0,-19199.900390625,7466.6000976562,16000.0},
 [1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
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
local sight,npcGUID=false,267121
function UnitPosition(u)
 reads=reads+1;if inaccessible then error("protected access") end
 if u=="target" and sight then return tx,ty,1561.4228515625,world end
 return x,y,z,world
end
function UnitExists(u)return u=="target" and sight end
function UnitIsVisible(u)return UnitExists(u) end
function UnitIsFriend(_,u)return UnitExists(u) end
function UnitIsDeadOrGhost()return false end
function UnitPlayerControlled()return false end
function UnitGUID(u)if UnitExists(u) then return "Creature-0-1-1-1-"..npcGUID.."-0001" end end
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
local holding,selectedQuest=true,303
local slots
local node={type="monster",npcID=268220,objectiveID=475157,numRequired=1,finished=false}
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()end
C_QuestLog={IsOnQuest=function(id)return holding and id==selectedQuest end,
    ReadyForTurnIn=function(id)return holding and complete and id==selectedQuest end,
    GetQuestObjectives=function(id)if id==selectedQuest then return slots end end,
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










chart[1420]={1420,0,3,1415,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531}
m,tm,hostMap,world,side=1420,1420,1420,0,"Horde"
selectedQuest=375
slots={{type="item",itemID=2876,numRequired=5,objectiveID=381270,finished=false},{type="item",itemID=2320,numRequired=1,objectiveID=381271,finished=true}}





local pts={
 {2399.3,1359.1,34.992557525634766,2156.5,1197.9,false},
 {2551.7,1061,85.98429870605469,2444,857.2,false},
 {2204.7,-140.4,34.40156936645508,2160.1,-76.1,false},
 {2156.5,1197.9,41.580177307128906,2173.1,954.2,false},
 {2399.3,1359.1,34.992557525634766,2251.9,237.7,true},
 {2551.7,1061,85.98429870605469,2252.9,236.5,true},
 {2204.7,-140.4,34.40156936645508,2253.2,236.7,true},
 {2156.5,1197.9,41.580177307128906,2251.9,237.7,true},
}

local red=not AT.NQTDB.Q1WitnessOrigins[750]
local nativeD={314.19544752485,249.44370726292,95.307330077967,253.36062089552,false,false,false,"offmesh"}
local staticD={314.19544752485,432.52828437735,217.44180967996,"arrival",false,false,false,"offmesh"}
local xy={{.4062,.558},{.4601,.5525},{.658,.5408}}
local function render(d,u,v)
 local p,r,a,b=run()
 if type(d)~="number" then
  assert((d and p==d or not d and (p=="provider_missing" or p=="hostile_settlement")) and a==0 and b==0 and not (r and r.path),tostring(p));return
 end
 assert(p=="routed" and math.abs(r.path.yards-d)<.05 and a>0 and b>0,tostring(p))
 assert(math.abs(r.selected.x-u)<1e-6 and math.abs(r.selected.y-v)<1e-6,"original pin changed")
end
local function set(i)
 x,y,z,tx,ty,complete=unpack(pts[i]);slots[1].finished=complete
end
for i=1,#pts do
 set(i);local allow=i>=4 or not red
 native=true;local u,v=norm(tm,tx,ty);render(allow and nativeD[i],u,v)
 native=false;render(allow and staticD[i],unpack(xy[i] or {}))
end
set(1);native=false
slots[1].finished=true;slots[2].finished=false
-- A separate, exact Coarse Thread seller is now routable from this
-- already verified pelt-field start. Require the same yardage, marker and
-- every path vertex as routing to Abigail through the native provider.
local thread=AT.NQTDB.ExactDuplicateApproaches and AT.NQTDB.ExactDuplicateApproaches[375]
thread=thread and thread[2]
if not red and thread and thread[2]==2320 and thread[6]==381271 then
 local oldX,oldY,oldHost=tx,ty,hostMap
 local u,v=.6099,.5244
 local _,shop=C_Map.GetWorldPosFromMapPos(tm,vec(u,v));tx,ty=shop:GetXY()
 for _,host in ipairs({1420,1415})do
  hostMap=host;native=true
  local status,withNative,mini,wm,work=run()
  assert(status=="routed" and mini>0 and wm>0 and work<=8 and withNative.path.nearbyApproach)
  local known=withNative.path
  native=false
  local state,standalone,a,b,steps=run()
  assert(state=="routed" and a>0 and b>0 and steps<=8)
  local path,mark=standalone.path,standalone.selected
  assert(mark.map==1420 and mark.x==u and mark.y==v and path.nearbyApproach)
  assert(math.abs(path.yards-1136.8274395647)<.001 and path.yards==known.yards)
  assert(#path.waypoints==142 and #path.waypoints==#known.waypoints)
  for j,pt in ipairs(path.waypoints)do
   local expected=known.waypoints[j]
   assert(pt.map==expected.map and pt.x==expected.x and pt.y==expected.y and path.cumulativeYards[j]==known.cumulativeYards[j])
   if j>1 then assert(AT.IsFactionWalkSegmentSafe(path.waypoints[j-1],pt))end
  end
  local last=path.waypoints[#path.waypoints]
  local _,p=C_Map.GetWorldPosFromMapPos(last.map,vec(last.x,last.y));local ex,ey=p:GetXY()
  assert(math.abs(ex-2264.6766169154)<1e-6 and math.abs(ey-282.5870646766)<1e-6)
 end
 tx,ty,hostMap=oldX,oldY,oldHost
 print("PASS exact 1136.827 yd Brill merchant approach on local and parent views")
else
 render(not red and "objective_missing")
end
slots[1].finished=false;slots[2].finished=true
native=true
for _,s in ipairs({"Alliance","unknown",secret})do side=s;render(false)end
side="Horde";z=z+12;render(false);set(1)
x=x+1;render(false);set(1)
clientBuild="71140";render(false);clientBuild="71139"
local nav=AT.GetWalkingNavigationID
AT.GetWalkingNavigationID=function()return 375,"guide" end;render(false)
AT.GetWalkingNavigationID=function()return 375,"waypoint" end;render(false)
AT.GetWalkingNavigationID=nav
selectedQuest=371;render(false)
print(red and "BASELINE: six outgoing cases missing and return held" or "CANDIDATE: six scavenging routes on both maps; separate thread and ready scope checked")

