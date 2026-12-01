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
 [1437]={1437,0,3,1415,-4904.1665039062,-4525,-2147.9165039062,-389.58331298828},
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

m,tm,hostMap,world,side=1437,1437,1437,0,"Alliance"
local slotspec={
 {1051,15,380150,-2619.6,-2450.6},{1053,5,380151,-2622.6,-2317.7},
 {1052,5,380152,-2607.7,-2364.4},{1054,5,380153,-2620.7,-2320.5}
}
local function setup(i)
 x,y,z=-2654.7,-2443.7,79.86471557617188
 tx,ty=slotspec[i][4],slotspec[i][5]
 slots={}
 for j,p in ipairs(slotspec)do slots[j]={type="monster",npcID=p[1],numRequired=p[2],objectiveID=p[3],finished=j~=i} end
 AT.CancelQuestWalking();t=t+40
end
local function render()
 update()
 local a,b=0,0
 for _,w in ipairs(widgetList)do if w.isLine and w.shown and w.parent.shown then
  if w.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 local snap=AT.snapshot
 local px,py
 if snap and snap.selected then local p=snap.selected;local _,v=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y));px,py=v:GetXY() end
 return AT.worldStatus,snap and snap.path and snap.path.yards,a,b,px,py
end
local lens={43.706680360997,147.75499876896,104.65677787343,147.75499876896}
local base=os.getenv("NQT_EXPECT_DARK_IRON_BASELINE")=="1"
if not base then
 assert(AT.NQTDB.Q1WitnessOrigins[606],"missing origin")
 assert(AT.NQTDB.ExactDuplicateApproaches[303][2] and AT.NQTDB.ExactDuplicateApproaches[303][4],"missing typed slots")
end
local function notRouted(reason)
 local s,d,a,b=render()
 assert((not reason or s==reason) and s~="routed" and not d and a==0 and b==0,"unverified route drew: "..tostring(s))
end
for i=1,4 do for _,f in ipairs({false,true})do
 native=f;setup(i)
 if base then notRouted("provider_missing")
 else
  local s,d,a,b,wx,wy=render()
  assert(s=="routed" and a>0 and b>0,"did not draw on both maps")
  assert(math.abs(d-lens[i])<.015 and (wx-tx)^2+(wy-ty)^2<.25^2,"incorrect independently typed objective")
 end
 setup(i);z=z+20;notRouted()
 setup(i);clientBuild="71037";notRouted();clientBuild="71139"
 setup(i);side="Horde";notRouted();side="Alliance"
 setup(i);holding=false;notRouted();holding=true
end end
native=false;setup(2);complete=true
assert(not AT.GetObservedQuestObjectiveSpots(303,m),"ready-for-turn-in reused the objective")
notRouted()
complete=false
for _,i in ipairs({2,4})do
 setup(i);slots[i].npcID=99999
 notRouted()
 setup(i);slots[i].objectiveID=380152
 notRouted()
 setup(i);slots[i].objectiveID=secret
 notRouted()
 setup(i);slots[i].objectiveID=nil;slots[i].npcID=nil
 notRouted()
end
setup(2)
local wp={uiMapID=m,position=onMap(tm,tx,ty)}
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return wp end
assert(AT.GetWalkingNavigationID()==-1)
local signed=false
for _,leg in ipairs((AT.NQTDB.NativeSurveyLegs[m] or {}).legs or {}) do
 if leg.pinOnly and leg[1][4]==x and leg[1][5]==y and leg[2][4]==tx and leg[2][5]==ty then signed=true;break end
end
if signed then
 local s,d,a,b,gx,gy=render()
 assert(s=="routed" and d and math.abs(d-155.88341778439)<.015 and a>0 and b>0 and math.abs(gx-tx)<.001 and math.abs(gy-ty)<.001,"signed manual pin did not render its exact independent WALK route")
else notRouted() end
assert(C_Map.GetUserWaypoint()==wp,"manual pin cleared")
AT.IsLevelGuideNativeWaypoint=function(p)return p~=nil end
AT.GetLevelGuideRoutePoint=function()local U,V=norm(tm,tx,ty);return 303,tm,U,V,"Motley Garmason" end
local nav,source=AT.GetWalkingNavigationID();assert(nav==303 and source=="guide")
notRouted();assert(C_Map.GetUserWaypoint()==wp,"guide pin cleared")
print("PASS: four separate Dark Iron War slots, origin proof, native and standalone, phase/faction/manual/guide guards")
