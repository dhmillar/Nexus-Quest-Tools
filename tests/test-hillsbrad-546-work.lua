-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local reagentA,reagentB
C_Item={GetItemCount=function(i,bank,uses) assert(bank==false and uses==false); return (i==7586 and reagentA) or 0 end}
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
local chart={[1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400,1066.6666259766}}
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return mapShown end,GetCanvas=function()return worldCanvas end}
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=1446,0,0,0,1449,0,0,0,1,"outdoors","Horde",false,false,1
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
local pinned,failLocalProjection
C_Map={
 GetBestMapForUnit=function()return m end,
 GetMapInfo=function(i)local a=chart[i];if a then return {mapType=a[3],parentMapID=a[4]}end end,
 GetMapWorldSize=function(i)local a=chart[i];if a then return a[8]-a[6],a[7]-a[5]end end,
 GetPlayerMapPosition=function(i)return onMap(i,x,y)end,
 GetMapPosFromWorldPos=function(w,p,i)
  local X,Y=p:GetXY()
  if failLocalProjection and X < -550 and Y < -450 then return end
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
 HasUserWaypoint=function()return pinned~=nil end,
 GetUserWaypoint=function()return pinned end,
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
C_SuperTrack={GetSuperTrackedQuestID=function()return id end}
C_QuestLog={
 IsOnQuest=function(q)return q==id and side=="Horde" end, ReadyForTurnIn=function()return false end,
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



m,tm,mapShown,world,side=1424,1424,1424,0,"Horde"
local function go(n,obj)
 native=n
 objective=obj
 AT.CancelQuestWalking();t=t+40;update()
 local status,p=AT.worldStatus,AT.snapshot and AT.snapshot.path
 local a,b=0,0
 for _,line in ipairs(widgetList)do if line.isLine and line.shown and line.parent.shown then
  if line.parent.parent==worldCanvas then b=b+1 else a=a+1 end
 end end
 return status,p,a,b
end

id,x,y,z,tx,ty=546,-23.3,-922.2,55.05514144897461,-602.5,-1008
local function sample(item,count,record,done)
 return {type="item",itemID=item,numRequired=count,objectiveID=record,finished=done}
end
local objective=sample(3692,30,380516,false)
local data=AT.NQTDB.ObjectiveSpots[546][1]
local candidate=data[6]==380516
local function route(n,want)
 local s,p,a,b=go(n,objective)
 assert(s=="routed" and p and not p.nearbyApproach and a>0 and b>0)
 assert(math.abs(p.yards-want)<.025,("wanted %.2f got %.3f"):format(want,p.yards))
end

assert(data[6]==380516,"work-budget fixture expects matching exact data")
local fu,fv=norm(1424,x,y)
local beforeGoals,afterGoals={},{}
for i,coord in ipairs(data[4]) do
 local p={map=coord[1],x=coord[2],y=coord[3]}
 afterGoals[i]=p
 if i<#data[4] then beforeGoals[i]=p end
end
local function solve(goals,cancelAt)
 local calls,results=0,0
 local path,why,cancel
 local from={map=1424,x=fu,y=fv}
 local api=assert(AT.GetBundledWalkingAPI(from))
 cancel=api:WalkBestPath(from,goals,function(p,s)
  results=results+1;path,why=p,s
 end,function()
  calls=calls+1
  if cancelAt and calls==cancelAt then assert(cancel,"second slice must be scheduled, not synchronous");cancel() end
 end)
 assert(type(cancel)=="function")
 local frames=drain()
 return path,why,calls,frames,results
end
local base,bwhy,bcalls,bframes,bcount=solve(beforeGoals)
assert(base and bcount==1 and math.abs(base.yards-1007.28)<.025)
local found,fwhy,fcalls,fframes,fcount=solve(afterGoals)
assert(found and fcount==1 and found.targetIndex==#afterGoals and math.abs(found.yards-709.46)<.025)
assert(fcalls>bcalls+2 and fcalls-bcalls<45)
local cancelled,cwhy,ccalls,cframes,ccount=solve(afterGoals,bcalls+2)
assert(cancelled==nil and ccount==0 and ccalls==bcalls+2,"cancellation in candidate must not deliver primary or duplicate")
failLocalProjection=true
local primary,pwhy,pcalls,pframes,pcount=solve(afterGoals)
failLocalProjection=false
assert(primary and pcount==1 and math.abs(primary.yards-1007.28)<.025,"invalid candidate must return primary exactly once")
print("primary work/slices/callbacks",bcalls,bframes,bcount,
      "candidate",fcalls,fframes,fcount,"cancel",ccalls,cframes,ccount,
      "candidate invalid",pcalls,pframes,pcount)
