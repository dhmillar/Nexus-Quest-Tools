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
 [1433]={1433,0,3,1415,-10022.916015625,-3852.083984375,-8575.0,-1681.25},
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
local native=false
local holding,selectedQuest=true,98407
local node={type="item",itemID=280911,numRequired=5,finished=false}
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()end
C_QuestLog={IsOnQuest=function(id)return holding and id==selectedQuest end,
    ReadyForTurnIn=function(id)return holding and id==selectedQuest end,
    GetQuestObjectives=function(id)if id==selectedQuest then return {node} end end,
    GetQuestsOnMap=function(i) if native and i==tm then local U,V=norm(tm,tx,ty);return {{questID=selectedQuest,x=U,y=V,isQuestStart=false,inProgress=false}} end return {} end}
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


m,tm,hostMap,world=1433,1433,1433,0
local originX,originY,floorZ=-9262,-2244.2,63.93342590332031
local anchorX,anchorY=-9269.651741293534,-2248.756218905473
tx,ty=-9447.2,-2238.6
-- Exercise the proof shipped in the package, not injected test data.
assert(AT.NQTDB.Q1WitnessOrigins[196815], "Redridge measured origin missing from bundled data")
local function rendered()
 update()
 local a,b=0,0
 for _,w in ipairs(widgetList)do if w.isLine and w.shown and w.parent.shown then
  if w.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return AT.worldStatus,AT.snapshot,a,b
end
local function start()
 AT.CancelQuestWalking();x,y,z=originX,originY,floorZ;t=t+40
end
local function yes()
 local status,s,a,b=rendered()
 assert(status=="routed" and s and s.path and s.path.measuredFloorOrigin and a>0 and b>0,status)
 local pin=s.selected
 local _,v=C_Map.GetWorldPosFromMapPos(pin.map,vec(pin.x,pin.y));local wx,wy=v:GetXY()
 assert((wx-tx)^2+(wy-ty)^2<.25^2,"hand-in pin moved")
 return s.path
end
local function no()
 local status,_,a,b=rendered()
 assert(status~="routed" and a==0 and b==0,"invalid origin painted: "..tostring(status))
end
for _,sample in ipairs({false,true}) do
 native=sample
 start();local first=yes();assert(first.yards>216 and first.yards<217)
 x=originX+16;z=93.17
 assert(not AT.IsMeasuredFloorOriginCurrent(first,{map=m,x=norm(m,x,y),y=select(2,norm(m,x,y))}),"unproved exit")
 x=originX;no() -- return at the upper height is never allowed
 start();first=yes()
 local function current()
  local u,v=norm(m,x,y);return AT.IsMeasuredFloorOriginCurrent(first,{map=m,x=u,y=v})
 end
 x,y,z=anchorX,anchorY,floorZ;assert(current(),"signed exit")
 yes() -- Still the real route on both maps while crossing the prefix.
 local farther
 for i,distance in ipairs(first.cumulativeYards)do
  if distance>30 and distance<45 then farther=first.waypoints[i];break end
 end
 assert(farther,"fixture needs a real distal path vertex")
 local _,wx=C_Map.GetWorldPosFromMapPos(farther.map,vec(farther.x,farther.y))
 x,y=wx:GetXY()
 local priorReads=reads;assert(current() and reads==priorReads,"distal route must not poll height")
 yes()
 x,y,z=originX,originY,93.17;assert(not current());no()
 start();yes();z=nil;no()
 start();yes();z=0;no()
 start();yes();z=secret;no()
 start();yes();inaccessible=true;no();inaccessible=false
 start();AT.RefreshQuestRoute();z=93.17;drain();no() -- height switches during pending search
end
start()
clientBuild="71037";no();clientBuild="71139"
side="Horde";no();side="Alliance"
selectedQuest=19;no();selectedQuest=98407
start();yes()
local wp={uiMapID=m,position=onMap(tm,tx,ty)}
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return wp end
assert(AT.GetWalkingNavigationID()==-1)
no();assert(C_Map.GetUserWaypoint()==wp,"manual pin cleared")
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()return nil end
start();yes()
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return wp end
AT.IsLevelGuideNativeWaypoint=function(p)return p~=nil end
AT.GetLevelGuideRoutePoint=function()local U,V=norm(tm,tx,ty);return 98407,tm,U,V,"Feldon" end
local nav,source=AT.GetWalkingNavigationID()
assert(nav==98407 and source=="guide")
no();assert(C_Map.GetUserWaypoint()==wp,"guide pin cleared")
print("PASS: exact Redridge 98407 origin, both map surfaces, stale/re-entry, protected results, and owned pins")




