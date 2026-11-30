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
 [1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0},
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
function UnitPosition() return x,y,z,world end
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
local holding,selectedQuest=true,7815
local node={type="monster",npcID=2505,objectiveID=383840,numRequired=15,finished=false}
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()end
C_QuestLog={IsOnQuest=function(id)return holding and id==selectedQuest end,
    ReadyForTurnIn=function()return false end,
    GetQuestObjectives=function(id)if id==selectedQuest then return {node} end end,
    GetQuestsOnMap=function()return {} end}
C_SuperTrack={GetSuperTrackedQuestID=function()return selectedQuest end}
for _,f in ipairs({"Quests","LevelGuideData","Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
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

m,tm,hostMap=1425,1425,1425
x,y,z,world,side=414.8,-4824.2,0,0,"Horde"
tx,ty=203.5,-4724.3
local status,r,a,b=run()
assert(status=="unreachable" and (not r or not r.path),tostring(status))
assert(a==0 and b==0,"blocked coastal route must not draw synthetic terrain")
x,y=-339.4,-4484.1
status,r,a,b=run()
assert(status=="routed" and r and r.path and a>0 and b>0,"Revantusk coastal control must still draw on both surfaces: "..tostring(status))

local cases={
 {-334.9,-4630.9,10.518951416015625},
 {-302.9,-4594.6,10.290103912353516},
 {-6,-4654,11.633880615234375},
 {-.1,-4710.1,5.745902061462402},
 {-2.9,-4658.3,11.239198684692383},
}
for i,p in ipairs(cases) do
 x,y,z=unpack(p)
 status,r,a,b=run()
 if i<=2 then
  assert(status=="routed" and r and r.path and a>0 and b>0,"signed origin must draw on both maps: "..tostring(status).." "..x)
 else
  assert(status=="arrival" and a==0 and b==0,"inside target area the route must legitimately stop")
 end
 local path=r and r.path
 if path then local w,origin=C_Map.GetWorldPosFromMapPos(path.waypoints[1].map,vec(path.waypoints[1].x,path.waypoints[1].y))
 local px,py=origin:GetXY()
 assert(w==0 and math.abs(px-x)+math.abs(py-y)<.001,"origin must remain exact") end
 z=p[3]+19
 status,r,a,b=run()
 assert(status=="provider_missing" and a==0 and b==0,"wrong floor may not draw")
 z=p[3]
end
x,y,z=cases[1][1],cases[1][2],cases[1][3]
local p=C_Map.GetPlayerMapPosition(m,"player")
local u,v=p:GetXY()
assert(AT.GetBundledWalkingAPI({map=m,x=u,y=v}))
selectedQuest=7819
assert(not AT.GetBundledWalkingAPI({map=m,x=u,y=v}),"unrelated quest acquired origin")
selectedQuest=7815
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=m,position=vec(.7,.6)} end
assert(not AT.GetBundledWalkingAPI({map=m,x=u,y=v}),"manual waypoint acquired quest-only origin")
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()end
x=x+.9
p=C_Map.GetPlayerMapPosition(m,"player");u,v=p:GetXY()
assert(not AT.GetBundledWalkingAPI({map=m,x=u,y=v}),"off-witness origin acquired connector")
x=cases[1][1]
clientBuild="71037"
status,r,a,b=run()
assert(status=="provider_missing" and a==0 and b==0,"old build may not use exact connector")
print("PASS #7815 five exact signed origins, terrain blockers and both live map renderers")
