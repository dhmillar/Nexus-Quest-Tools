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
local chart={[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828},[1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121},[1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375}}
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
local id,objective,native,ready,held=0,nil,false,true,true
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
C_QuestLog={
 IsOnQuest=function(q)return held and q==id end, ReadyForTurnIn=function(q)return ready and q==id end,
 GetQuestObjectives=function(q)return q==id and {objective} or {} end,
 GetNextWaypointForMap=function(q,map) if q==id and native and ready and map==tm then return norm(map,tx,ty) end end,
 GetNextWaypoint=function(q) if q==id and native and ready then return tm,norm(tm,tx,ty) end end,
 GetQuestsOnMap=function(map)if native and ready and map==tm then local u,v=norm(map,tx,ty); return {{questID=id,x=u,y=v,isQuestStart=false,inProgress=false}} end return {}end,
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

local function layers()
 local a,b=0,0
 for _,line in ipairs(widgetList)do if line.isLine and line.shown and line.parent.shown then
  if line.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return a,b
end

local isBefore=os.getenv("NQT_617_MODISTE_BEFORE")=="1"
local sx,sy=-6901.8,-4812.9
local ex,ey=-6900.1,-4815.1
local origins={{-6873.63184079602,-4811.940298507463,9.712608337402344,979},{-6873.63184079602,-4780.099502487562,9.17376708984375,979},{-6905.472636815921,-4780.099502487562,8.623215675354004,979},{-6953.233830845771,-4764.179104477612,8.45997428894043,979},{-6953.233830845771,-4811.940298507463,3.947831392288208,979}}
local cross={-6275.98648349605,-1557.9065835204801,-230.812,2211}
local function updateScene()
 AT.CancelQuestWalking();t=t+40
 local work=update()
 local a,b=layers();local d=AT.snapshot
 return AT.worldStatus,d and d.path,a,b,work,d and d.selected
end
local function testOrigin(o,fromMap)
 id,m,tx,ty,tm,world,mapShown=8365,fromMap,sx,sy,1446,1,fromMap
 x,y,z=unpack(o)
 for _,f in ipairs({"Alliance","Horde"}) do
  side=f
  for _,n in ipairs({true,false}) do
   native=n
   for _,host in ipairs({fromMap,1414}) do
    mapShown=host
    local status,p,a,b,work,selected=updateScene()
    if isBefore then
     assert(status=="offmesh" and not p and a==0 and b==0,"stock unexpectedly routed")
    else
     assert(status=="routed" and p and p.verifiedTurnInApproach and p.nearbyApproach and a>0 and b>0,"expected signed turn-in route, got "..tostring(status))
     assert(work<500,"unexpected path cost")
     local u,v=.6658,.2232
     if native then u,v=norm(1446,sx,sy) end
     assert(selected and selected.map==1446 and selected.x==u and selected.y==v,"lost true hand-in marker")
     local last=p.waypoints[#p.waypoints]
     local X,Y=norm(1446,ex,ey)
     assert(last.map==1446 and math.abs(last.x-X)<.0000001 and math.abs(last.y-Y)<.0000001,"should end at actual witnessed exterior player stand")
     if fromMap==1446 then assert(p.yards>=49 and p.yards<=86) end
     assert(p.cumulativeYards[#p.cumulativeYards]==p.yards)
     for i=2,#p.cumulativeYards do
      assert(p.cumulativeYards[i]>p.cumulativeYards[i-1] and AT.IsFactionWalkSegmentSafe(p.waypoints[i-1],p.waypoints[i]),"unsafe or non-monotonic route")
     end
    end
   end
  end
 end
end
for _,o in ipairs(origins) do testOrigin(o,1446) end
testOrigin(cross,1449)

id,m,tx,ty,tm,world,mapShown=8365,1446,sx,sy,1446,1,1446
x,y,z=unpack(origins[3]);side="Alliance";native=true
local function noRecovery()
 local _,p=updateScene()
 assert(not p or not p.verifiedTurnInApproach,"unrelated input got special hand-in tail")
 local _,main,backs=AT.GetFocusedQuestRouteTargets(m)
 for _,b in ipairs(backs or {}) do assert(not b.handInTail,"unverified scene exposed our approach") end
end
ready=false;noRecovery();ready=true
held=false;noRecovery();held=true
id=8366;tx,ty=-6974.8,-4844.4;noRecovery();id=8365;tx,ty=sx,sy
tx=sx+12;noRecovery();tx=sx
clientBuild="71037";noRecovery();clientBuild="71139"
indoors=true;noRecovery();indoors=false
instance=true;noRecovery();instance=false
local old=AT.ObservedQuestTurnIns[id]
AT.ObservedQuestTurnIns[id]={{1446,.6658,.2232,1,15166,0,"different actor"}}
noRecovery()
AT.ObservedQuestTurnIns[id]=old
local originalHazards=AT.NQTDB.FactionSettlementHazards
local hazards={}
for k,v in pairs(originalHazards) do hazards[k]=v end
local one={}
for i,h in ipairs(hazards[1]) do one[i]=h end
one[#one+1]={2,-6905.35,-4817.8,-6905.0,-4817.5}
hazards[1]=one
AT.NQTDB.FactionSettlementHazards=hazards
noRecovery()
AT.NQTDB.FactionSettlementHazards=originalHazards
local wx,wy=-6889.55223880597,-4780.099502487562
local u,v=norm(1446,wx,wy)
local pnt={map=1446,x=u,y=v}
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return {uiMapID=1446,position=vec(u,v)}end
local function unrelated()
 local status,walk,a,b,_,selected=updateScene()
 assert(status=="routed" and walk and a>0 and b>0 and not walk.verifiedTurnInApproach and selected and selected.x==u and selected.y==v and selected.map==1446)
end
unrelated()
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()return nil end
AT.GetTownServiceWaypoint=function()return pnt end
unrelated()
print("PASS Haughty Modiste exact exterior turn-in, original marker and independent waypoint policies")
