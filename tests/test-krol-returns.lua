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
local chart={[2548]={2548,0,3,1415,-9700,-6741.666015625,-6466.666015625,-1891.666015625},[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},[2482]={2482,1,3,1414,3989.5830078125,-4395.833984375,6304.166015625,-922.916015625}}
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
function IsInInstance() return instance end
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
local id,objective,native,ready=0,nil,false,false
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

local f={{94982,0.6658,0.81,{{-9125.66654296875,-5110.796015624999,42}}},{94984,0.6672,0.8108,{{-9128.25321015625,-5117.586015625,42},{-9043.25321015625,-5117.586015625,40}}},{94983,0.3066,0.4902,{{-8126.646334765625,-3368.676015625,154},{-8091.646334765625,-3368.676015625,166},{-7976.646334765625,-3388.676015625,164},{-7976.646334765625,-3368.676015625,162}}},{94980,0.644,0.82,{{-9072.999882812499,-5025.066015625,40},{-9042.999882812499,-5005.066015625,40}}},{94981,0.6441,0.8201,{{-9073.323216210938,-5025.551015625,40},{-9043.323216210938,-5005.551015625,40}}}}
local counters={offmesh=0,approach=0,negative=0}
for _,r in ipairs(f)do
 local u,v,orig;id,u,v,orig=unpack(r);m,tm,mapShown,world=2548,2548,2548,0
 local _,w=C_Map.GetWorldPosFromMapPos(m,vec(u,v));tx,ty=w:GetXY()
 for _,o in ipairs(orig)do
  x,y,z=unpack(o)
  for _,case in ipairs({"native","standalone","beforeReady","opposite","instance"})do
   native=case=="native";ready=case~="beforeReady";side=case=="opposite" and "Horde" or "Alliance";instance=case=="instance"
   objective={finished=ready};AT.CancelQuestWalking();t=t+40;update()
   local p=AT.snapshot and AT.snapshot.path
   local a,b=0,0
   for _,l in ipairs(widgetList)do if l.isLine and l.shown and l.parent.shown then if l.parent.parent==worldCanvas then b=b+1 else a=a+1 end end end
   local sel=AT.snapshot and AT.snapshot.selected
   if case=="native" or case=="standalone" then
    if id==94982 or id==94984 then
     assert(AT.worldStatus=="offmesh" and not p and a==0 and b==0,id..": unsafe destination selected")
     counters.offmesh=counters.offmesh+1
    else
     assert(AT.worldStatus=="routed" and p and p.nearbyApproach==true and a>0 and b>0,id..": failed to retain existing honest approach")
     assert(sel.map==2548 and math.abs(sel.x-u)<1e-9 and math.abs(sel.y-v)<1e-9,id..": replaced exact destination")
     counters.approach=counters.approach+1
    end
   else
    assert(not p and a==0 and b==0,id..": leaked route for "..case)
    assert(case~="instance" or AT.worldStatus=="interior")
    counters.negative=counters.negative+1
   end
  end
 end
end
assert(counters.offmesh==6 and counters.approach==16 and counters.negative==33)
print("PASS Krol'dok exterior return guard 6 offmesh, 16 labelled approaches, 33 phase/faction/instance controls")
