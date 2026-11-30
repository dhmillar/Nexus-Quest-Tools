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
local chart={[1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121}}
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
local pinned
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
 IsOnQuest=function(q)return q==id end, ReadyForTurnIn=function()return false end,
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



m,tm,mapShown=1446,1446,1446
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
for _,f in ipairs({
 {2605,-7193.6,-3790.4,9.508622169494629,-8815,-2330,"item",8428,1,380348,.306,.6391,1,2278.33,2490.29},
 {5863,-7136.2,-3860.4,9.254225730895996,-8189.9,-2964,"monster",5472,10,383580,.3979,.5032,2,1467.80,false},
}) do
 local typ,entity,count,rec,u,v,slot,witness,before
 id,x,y,z,tx,ty,typ,entity,count,rec,u,v,slot,witness,before=unpack(f)
 local data=AT.NQTDB.ObjectiveSpots[id] or AT.NQTDB.ExactDuplicateApproaches[id]
 local patched=data[slot][4][#data[slot][4]][2]==u
 local function objectiveFor(item,n,finished,record)
  local o={type=typ,numRequired=n,finished=finished,objectiveID=record}
  o[typ=="item" and "itemID" or "npcID"]=item
  return o
 end
 local good=objectiveFor(entity,count,false,rec)
 if id==2605 then
  local pu,pv=norm(1446,-7109.6,-3774.3)
  pinned={uiMapID=1446,position=vec(pu,pv)}
  local status,p,a,b=go(false,good)
  assert(status=="routed" and p and a>0 and b>0,"explicit user pin suppresses quest routes")
  assert(AT.snapshot.selected.x==pu and AT.snapshot.selected.y==pv,"quest supplanted explicit user pin")
  pinned=nil
 end
 local function routed(native,expected)
  local status,p,a,b=go(native,good)
  assert(status=="routed" and p and not p.nearbyApproach and a>0 and b>0)
  if expected then
   assert(math.abs(p.yards-expected)<.025,("Expected %.2f got %.3f"):format(expected,p.yards))
  else
   assert(p.yards>witness+3,"must illustrate bounded least route with older sites only")
  end
  print(id,tostring(native),p.yards)
 end
 routed(true,witness)
 routed(false,patched and witness or before)
 if patched then assert(AT.snapshot.selected.x==u and AT.snapshot.selected.y==v) end
 for _,ctrl in ipairs({objectiveFor(entity+1,count,false,rec+1),objectiveFor(entity,count+1,false,rec),objectiveFor(entity,count,true,rec)}) do
  local status,p,a,b=go(false,ctrl)
  assert(status=="objective_missing" and not p and a==0 and b==0,"wrong identity/count/status returned a quest route")
 end
 if patched then
  local status,p,a,b=go(false,objectiveFor(entity,count,false,rec+1))
  assert(status=="objective_missing" and not p and a==0 and b==0,"conflicting typed record returned a quest route")
 end
end
print("PASS both-map Tanaris typed routes and stale objective controls")
