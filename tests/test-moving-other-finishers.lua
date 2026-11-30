-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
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
local chart={[1411]={1411,1,3,1414,-1716.6666259766,-7249.9995117188,1808.3332519531,-1962.4998779297},[1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062},[1420]={1420,0,3,1415,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531}}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return mapShown end,GetCanvas=function()return worldCanvas end}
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
local targetHeight
local aameliaId,spawn,vis,enemy,ready,second,posMissing,tgt,wrongFloor,plateCalls=252800,1,true,false,true,false,false,false,false,0
local function exposed(u)
 return vis and (u=="nameplate1" or u=="nameplate2" and second or u=="target" and tgt)
end
function UnitExists(u)return exposed(u)end
function UnitIsVisible(u)return exposed(u)end
function UnitIsDeadOrGhost()return false end
function UnitPlayerControlled()return false end
function UnitIsFriend(_,u)return exposed(u) and not enemy end
function UnitGUID(u)if exposed(u)then return "Creature-0-1-1-1-"..aameliaId.."-"..(u=="nameplate2" and 2 or spawn) end end
function UnitPosition(u)
 if u=="player" or u==nil then return x,y,z,world end
 if exposed(u) and not posMissing then return tx,ty,wrongFloor and 700 or targetHeight,world end
end
C_NamePlate={GetNamePlates=function()
 plateCalls=plateCalls+1
 return second and {{namePlateUnitToken="nameplate1"},{namePlateUnitToken="nameplate2"}} or {{namePlateUnitToken="nameplate1"}}
end}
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
C_QuestLog={
 IsOnQuest=function(q)return q==id end, ReadyForTurnIn=function(q)return q==id and ready end,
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
local before=(...)=="before"
local function fresh()
 AT.CancelQuestWalking();t=t+40
end
local function assertOutput(expect)
 update()
 local status,p=AT.worldStatus,AT.snapshot and AT.snapshot.path
 local a,b=0,0
 for _,l in ipairs(widgetList)do if l.isLine and l.shown and l.parent.shown then
  if l.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 if expect then
  assert(status=="routed" and p and not p.nearbyApproach and p.yards>25 and a>0 and b>0,"live route failed "..tostring(status))
  local pin=assert(AT.snapshot.selected)
  local _,r=C_Map.GetWorldPosFromMapPos(m,vec(pin.x,pin.y));local rx,ry=r:GetXY()
  assert(pin.liveFinisher and math.abs(rx-tx)<.1 and math.abs(ry-ty)<.1)
 else
  assert(not p and a==0 and b==0,"unsafe stale/mismatched route appeared")
 end
end
for _,p in ipairs({
 {786,1411,3140,-883.6,-4825.6,15.34123,-838.6,-4820.6,20.35244},
 {846,1413,3341,-3881.4,-2049.9,95.89577,-3836.4,-2044.9,91.66666},
 {5482,1420,10665,2416.5,362.9,33.97181,2461.5,367.9,30.99415},
}) do
 local npc
 id,m,npc,tx,ty,targetHeight,x,y,z=unpack(p)
 tm,world,side,mapShown=m,chart[m][2],"Horde",m
 aameliaId=npc
 objective={type="item",itemID=253591,numRequired=10,finished=true}
 print("tested",id)
 tgt=true;fresh();assertOutput(true);tgt=false
 fresh();assertOutput(not before)
 -- No manual cancellation here: live visibility loss must clear both maps itself.
 vis=false;assertOutput(false);vis=true
 second=true;fresh();assertOutput(false);second=false
 enemy=true;fresh();assertOutput(false);enemy=false
 wrongFloor=true;fresh();assertOutput(false);wrongFloor=false
 aameliaId=npc+100;fresh();assertOutput(false);aameliaId=npc
 posMissing=true;fresh();assertOutput(false);posMissing=false
 ready=false;fresh();assertOutput(false);ready=true
end
print("PASS targeted regression and exact friendly visible moving-finisher in both actual renderers")
