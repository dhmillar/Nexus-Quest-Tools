-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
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
local chart={[2548]={2548,0,3,1415,-9700,-6741.666015625,-6466.666015625,-1891.666015625},[1452]={1452,1,3,1414,3799.9997558594,-7416.6665039062,8533.3330078125,-316.66665649414},[2482]={2482,1,3,1414,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625},[1450]={1450,1,3,1414,6952.0830078125,-3689.5832519531,8491.666015625,-1381.25}}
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
local onQuest,ready=true,false
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
C_QuestLog={
 IsOnQuest=function(q)return q==id and onQuest end, ReadyForTurnIn=function(q)return q==id and ready end,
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


local function painted()
 local a,b=0,0
 for _,l in ipairs(widgetList)do if l.isLine and l.shown and l.parent.shown then
  if l.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return a,b
end
local count,corridor=0,0
local before=(...)=="before"
id,m,tx,ty,world,tm,mapShown=95943,2548,-8315.2,-4374.3,0,2548,2548
for _,o in ipairs({{45,5,24},{-45,5,26},{5,-45,26},{-35,30,26},{-758,-590.8,42,true}})do
 x,y,z=tx+o[1],ty+o[2],o[3]
 for mode=1,11 do
  AT.CancelQuestWalking();t=t+40
  native=mode==1;instance=mode==8;side=mode==10 and "Horde" or "Alliance";onQuest=mode~=9;ready=mode==11
  objective={type="item",itemID=271620,objectiveID=471697,numRequired=1,finished=mode==4 or ready}
  if mode==3 then objective.objectiveID=471698 end
  if mode==5 then objective.numRequired=2 end
  if mode==6 then objective.itemID=271621 end
  if mode==7 then objective.itemID=nil;objective.objectiveID=nil end
  update()
  local a,b=painted(); local p=AT.snapshot and AT.snapshot.path
  if (not o[4] and (mode==1 or mode==2 and not before)) or (o[4] and (mode==1 or mode==2) and not before) then
   assert(AT.worldStatus=="routed" and p and not p.nearbyApproach and p.yards>0 and a>0 and b>0,"mode:"..mode.." "..o[1]..","..o[2].." "..tostring(AT.worldStatus))
   if o[4] then assert(p.yards>1420 and p.yards<1435 and #p.waypoints>50,"full physical itinerary");corridor=corridor+1 end; if mode==2 then
    local target=AT.snapshot.selected
    assert(target.map==2548 and target.x==.5119 and target.y==.5717,"incorrect crate site")
    count=count+1
   end
  elseif mode==11 then
    local selected=AT.snapshot and AT.snapshot.selected
    assert(not selected or selected.map~=2548 or selected.x~=.5119 or selected.y~=.5717,"ready kept crate instead of turn-in")
  else
   assert(not p and a==0 and b==0,"negative mode "..mode.." drew a line")
   if o[4] and (mode==1 or mode==2) then
    assert(AT.worldStatus==(before and mode==2 and "objective_missing" or "unreachable"),"claimed unsupported full corridor")
    corridor=corridor+1
   end
  end
 end
end
assert(count==(before and 0 or 5) and corridor==2)
print("PASS Foreman's Plight local exact crate routes="..count.." and original giver-to-crate corridor")

-- Pickup, objective and turn-in use the selected game's quest state, not
-- hardcoded walking-target callbacks. No native POI available in this replay.
AT.CancelQuestWalking();t=t+40;native=false;instance=false;side="Alliance";ready=true;onQuest=true
x,y,z=-8315.2,-4374.3,25.6828
objective={type="item",itemID=271620,objectiveID=471697,numRequired=1,finished=true}
local qid,g=AT.GetFocusedQuestRouteTargets(m)
for i,v in ipairs(g or {}) do print("turnin-choice",i,v.map,v.x,v.y)end
update()
local a,b=painted();local pp=AT.snapshot and AT.snapshot.path
print("standalone turnin",AT.worldStatus,pp and pp.yards,a,b)
assert(AT.worldStatus=="routed" and pp and pp.yards>1415 and pp.yards<1430 and a>0 and b>0 and AT.snapshot.selected.x==.6333 and AT.snapshot.selected.y==.8069,"real turn-in destination not rendered")
