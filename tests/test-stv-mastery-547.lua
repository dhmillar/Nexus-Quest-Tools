-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local root=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function routeRelease()
 local f=assert(io.open(root.."/NQT.toc","r"))
 local toc=f:read("*a");f:close()
 return assert(tonumber(toc:match("## Version:%s*1%.5%.(%d+)")),"exact archive version required")
end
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
 [1434]={1434,0,3,1415,-15422.916015625,-4160.4165039062,-11168.75,2220.8332519531},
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
function UnitPosition() reads=reads+1;if inaccessible then error("protected access") end;return x,y,z,world end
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
local holding,selectedQuest=true,191
local node={type="monster",npcID=736,numRequired=10,finished=false}
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()end
C_QuestLog={IsOnQuest=function(id)return holding and id==selectedQuest end,
    ReadyForTurnIn=function(id)return holding and complete and id==selectedQuest end,
    GetQuestObjectives=function(id)if id==selectedQuest then return {node} end end,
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

m,tm,hostMap,world=1434,1434,1434,0
local cases={
 {191,736,-11620,-51,11.15456867218,-11653.300,242.008,322.55},
 {191,736,-11615.7,-45.2,10.94014644623,-11653.300,242.008,310.88},
 {191,736,-11620.6,-49.9,11.06153106689,-11653.300,242.008,325.66},
 {191,736,-11617,-49.2,11.02552509308,-11653.300,242.008,323.08},
 {195,686,-11625.6,-53.3,10.94184875488,-11804.322,166.071,316.51}
}
local bas=os.getenv("NQT_EXPECT_MASTERY_BASELINE")=="1"
local function start(q)
 selectedQuest,node.npcID,x,y,z,tx,ty=unpack(q,1,7)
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
local function no()
 local status,_,a,b=rendered()
 assert(status~="routed" and a==0 and b==0,debug.traceback("incorrect route "..selectedQuest..": "..tostring(status)))
end
local function yes(q,limit)
 local status,s,a,b=rendered()
 assert(status=="routed" and s and s.path and a>0 and b>0,debug.traceback("no line "..selectedQuest..": "..tostring(status)))
 local p=s.selected
 local _,v=C_Map.GetWorldPosFromMapPos(p.map,vec(p.x,p.y));local wx,wy=v:GetXY()
 assert((wx-tx)^2+(wy-ty)^2<limit^2,"exact objective or known turn-in pin moved")
 assert(math.abs(s.path.yards-q)<.04,"unexpected path length")
end
for _,faction in ipairs({"Alliance","Horde"})do
 side=faction
 for _,mode in ipairs({false,true}) do
  native=mode;complete=false
  for _,q in ipairs(cases) do
   start(q)
   if bas then no() else assert(AT.NQTDB.Q1WitnessOrigins[q[1]*2]);yes(q[8],.20) end
   start(q);z=z+20;no()
   start(q);clientBuild="71037";no();clientBuild="71139"
  end
  start(cases[1]);complete=true
  x,y,z,tx,ty=tx,ty,0,x,y
  yes(303.05,4) -- already-supported Erlgadin return, original pin still retained
  complete=false
 end
end
start(cases[1])
local wp={uiMapID=m,position=onMap(tm,tx,ty)}
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return wp end
assert(AT.GetWalkingNavigationID()==-1)
-- The old signed #191 trail is quest-only. Release 717 adds a separately
-- audited native waypoint to the same exact solid-ground endpoint.
for _,faction in ipairs({"Alliance","Horde"})do
 side=faction;start(cases[1])
 if routeRelease()>=717 then yes(496.25163974792,.03) else no() end
 assert(C_Map.GetUserWaypoint()==wp,"manual pin cleared")
 start(cases[1]);z=z+20;no()
 start(cases[1]);clientBuild="71037";no();clientBuild="71139"
end
start(cases[1])
AT.IsLevelGuideNativeWaypoint=function(p)return p~=nil end
AT.GetLevelGuideRoutePoint=function()local U,V=norm(tm,tx,ty);return 191,tm,U,V,"Panther site" end
local nav,source=AT.GetWalkingNavigationID();assert(nav==191 and source=="guide")
no();assert(C_Map.GetUserWaypoint()==wp,"guide pin cleared")
print("PASS: Panther and Raptor mastery, both factions, both maps, original return, missing data guards")
