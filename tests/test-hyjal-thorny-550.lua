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
 [1415]={1415,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [2482]={2482,1,3,1415,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},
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
local holding,selectedQuest=true,92959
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

m,tm,hostMap,world=2482,2482,2482,1
local scenarios={
 {93547,5132.8,-3316.9,{{"object",613773,466733,5171.3,-3394.9},{"object",659199,475072,5246.2,-3330.3},{"object",659200,475073,5179.6,-3362.3}}},

}
local bas=os.getenv("NQT_EXPECT_HYJAL_TYPED_BASELINE")=="1"
local function openCase(r,i)
 selectedQuest=r[1]; x,y,z=r[2],r[3],0
 tx,ty=r[4][i][4],r[4][i][5]
 slots={}
 for j,p in ipairs(r[4]) do
  local s={type=p[1],objectiveID=p[3],numRequired=1,finished=j~=i}
  s[p[1]=="object" and "objectID" or "npcID"]=p[2]
  slots[j]=s
 end
 AT.CancelQuestWalking();t=t+40
end
local function rendered()
 update()
 local a,b=0,0
 for _,w in ipairs(widgetList)do if w.isLine and w.shown and w.parent.shown then
  if w.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return AT.worldStatus,AT.snapshot,a,b
end
local expected={
 [1]={[2]=105.97979701493,[3]=35.138021890547},
 [2]={[1]=105.97979701493,[3]=84.830694527363},
 [3]={[1]="arrival",[2]=84.830694527363},
}
if not bas then assert(AT.NQTDB.ExactDuplicateApproaches[93547]) end
local r=scenarios[1]
local function phase(i,j)
 openCase(r,i)
 x,y=r[4][j][4],r[4][j][5]
end
local function verify(want)
 local state,route,a,b=rendered()
 if type(want)=="number" then
  assert(state=="routed" and route and route.path and a>0 and b>0,"expected both real route lines")
  assert(math.abs(route.path.yards-want)<.015,"unexpected terrain cost")
  local p=route.selected
  local _,v=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y));local wx,wy=v:GetXY()
  assert((wx-tx)^2+(wy-ty)^2<.35^2,"replaced another seed site")
 else
  assert(state==want and not route and a==0 and b==0,"unexpected route or false completion: "..tostring(state))
 end
end
for _,who in ipairs({"Alliance","Horde"}) do
 side=who;complete=false
 for i=1,#r[4] do for j=1,#r[4] do if i~=j then
  for _,mode in ipairs({false,true}) do
   native=mode;phase(i,j)
   verify((native or not bas) and expected[i][j] or "objective_missing")
  end
 end end end
 native=false;phase(2,1)
 slots[2].type="gameObject";slots[2].objectID=nil -- exact known ID alone must match
 verify(bas and "objective_missing" or expected[2][1])
 phase(2,1);slots[2].objectID=659200;verify("objective_missing")
 phase(2,1);slots[2].objectiveID=475073;verify("objective_missing")
 phase(2,1);slots[2].objectiveID=secret;verify("objective_missing")
 phase(2,1);slots[2].objectID=nil;slots[2].objectiveID=nil;verify("objective_missing")
 phase(2,1);slots[2].finished=true;verify("objective_missing")
 phase(2,1);holding=false
 assert(not AT.GetObservedQuestObjectiveSpots(93547,m),"offer acquired a held stage")
 holding=true;complete=true
 assert(not AT.GetObservedQuestObjectiveSpots(93547,m),"ready quest reused planting site")
 complete=false
end
native=false;phase(2,1)
local wp={uiMapID=m,position=onMap(tm,tx,ty)}
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return wp end
assert(AT.GetWalkingNavigationID()==-1)
verify(expected[2][1])
assert(C_Map.GetUserWaypoint()==wp,"manual pin cleared")
print("PASS: all independently typed thorn-seed sites, real both-map routes, 5 directed legs per side, scope and pin controls")
