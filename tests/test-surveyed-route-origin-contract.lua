-- Read-only packaged runtime + solver at independently known map chart rectangles.
-- No claim that any controlled origin/pin is the user's unspecified coordinate.
local AT={db={enabled=true,showQuestRoute=true,routeStraightFallback=false},char={}}
local function mod(f)assert(loadfile((os.getenv("NQT_ADDON_ROOT") or "NQT").."/"..f..".lua"))("NQT",AT)end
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
 [1415]={1415,0,2,947,-16000,-19199.900390625,7466.6000976562,16000},
 [2548]={2548,0,3,1415,-9700.0,-6741.666015625,-6466.666015625,-1891.666015625},
}
local hostMap=1415
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return hostMap end,GetCanvas=function()return worldCanvas end}
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=2548,0,0,0,2548,0,0,0,1,"outdoors","Alliance",false,false,1
local crossProject="available"
local exposeWaypoint,missingHeight=true,false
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
 HasUserWaypoint=function()return exposeWaypoint end,
 GetUserWaypoint=function()if exposeWaypoint then return {uiMapID=tm,position=onMap(tm,tx,ty)} end end,
}
function UnitPosition() if missingHeight then return x,y,nil,world end;return x,y,z,world end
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
function AT.IsQuestTurnInNavigation()return type(N)=="string" and N:sub(1,6)=="return" end
function AT.GetQuestNavigationID()return 95943 end -- pin override must win
function AT.GetFocusedQuestRouteTargets()local a,b=norm(tm,tx,ty);return 95943,{{map=tm,x=a,y=b}},{}end
for _,f in ipairs({"Route","Walking","WorldRoute","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do mod(f)end
local worldRender=AT.RenderWorldQuestRoute
function AT.RenderWorldQuestRoute(status,quest,route)
 AT.worldStatus,AT.snapshot=status,route
 worldRender(status,quest,route)
end
local raw,called=AT.GetFocusedQuestWalkingPath,0
function AT.GetFocusedQuestWalkingPath(...)called=called+1;return raw(...)end
local function update()t=t+1;AT.RefreshQuestRoute();local n=drain();t=t+.1;AT.RefreshQuestRoute();return n end
local function run(r,flag,faction,project)
 N,m,x,y,z,tm,tx,ty=r[1],r[2],r[3],r[4],r[5],r[6],r[7],r[8]
 world=chart[m][2];hostMap=chart[m][4];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
 AT.CancelQuestWalking();t=t+40
 local nav,d=AT.GetWalkingNavigationID();assert(exposeWaypoint and nav==-1 and d=="waypoint" or not exposeWaypoint and nav==95943)
 local prev=called
 local n=update()
 local status,path=AT.worldStatus,AT.snapshot and AT.snapshot.path
 local miniLines,worldLines=0,0
 for _,a in ipairs(widgetList) do
  if a.isLine and a.shown and a.parent.shown then
   if a.parent.parent==worldCanvas then worldLines=worldLines+1 else miniLines=miniLines+1 end
  end
 end
 local cs={}
 if path then
  local goal=AT.snapshot.selected;assert(goal and goal.map==tm,"cross-zone selected pin replaced or lost")
  if path.yards<1435 and #path.waypoints>50 then print("survey-origin-cost",path.cumulativeYards[1]);assert(path.cumulativeYards[1]==0,"missing exact zero-cost origin: "..tostring(path.cumulativeYards[1]))
  local uu,vv=norm(m,x,y);assert(path.waypoints[1].map==m and math.abs(path.waypoints[1].x-uu)<1e-7 and math.abs(path.waypoints[1].y-vv)<1e-7,"zero-cost point not actual player location") end
  assert(path.cumulativeYards[#path.waypoints]==path.yards,"path and measured distance must agree")
  for i,p in ipairs(path.waypoints) do
   cs[p.map]=true
   if i>1 then
    assert(path.cumulativeYards[i]>path.cumulativeYards[i-1],"strict progress")
    assert(AT.IsFactionWalkSegmentSafe(path.waypoints[i-1],p),"verified path cannot cross blocked settlements")
   end
  end
 elseif indoors or instance then assert(called==prev and status=="interior","open dry or cave guard bypassed") end
 return status,path,miniLines,worldLines,n
end

local function XY(u,v) local c=chart[2548];return c[7]-(c[7]-c[5])*v,c[8]-(c[8]-c[6])*u end
local ax,ay=XY(.6337,.8061);local bx,by=XY(.5119,.5717)
local pair={{"outbound",2548,ax,ay,41.325496673584,2548,bx,by},{"return",2548,bx,by,25.6828079223633,2548,ax,ay},{"objective-short-control",2548,bx+16,by+5,0,2548,bx,by}}
AT.InitQuestRoute()
for _,on in ipairs({true,false}) do exposeWaypoint=on
for _,r in ipairs(pair) do local s,p,mini,world,n=run(r,"outdoors","Alliance");print(on and "pin" or "quest",r[1],s,p and p.yards or "NA",mini,world,n) end end



local db=AT.NQTDB.NativeSurveyLegs
for _,on in ipairs({true,false})do exposeWaypoint=on
 for _,i in ipairs({1,2})do
  local r=pair[i]
  local function trial(k,scenario,actor,build)
   clientBuild=build or "71139"
   local function runwith(value)
    AT.NQTDB.NativeSurveyLegs=value
    local S,P,M,W=run(k,scenario,actor)
    return S,P and P.yards,M,W
   end
   local S,P,M,W=runwith(nil)
   local ss,pp,mm,ww=runwith(db)
   assert(S==ss and P==pp and M==mm and W==ww,"unsafe fallback difference: "..scenario.." "..actor.." "..clientBuild)
  end
  for _,v in ipairs({"Horde","Unknown"})do trial(r,"outdoors",v)end
  for _,v in ipairs({"indoors","instance"})do trial(r,v,"Alliance")end
  trial(r,"outdoors","Alliance","71140")
  local r2={unpack(r)};r2[5]=r2[5]+10;trial(r2,"outdoors","Alliance")
  local r3={unpack(r)};r3[3]=r3[3]+1.3;trial(r3,"outdoors","Alliance")
  local r4={unpack(r)};r4[7]=r4[7]+1.3;trial(r4,"outdoors","Alliance")
  clientBuild="71139"; AT.NQTDB.NativeSurveyLegs=db
  local s,p,m,w=run(r,"outdoors","Alliance")
  assert(s=="routed" and p and p.yards>1420 and p.yards<1435 and m>0 and w>0)
 end
end
print("PASS 32 stock-equivalence scope controls and four independently rendered full corridor checks")

local checkpoints={{-8973.958333333336,-4771.875,23.2304630279541},{-8767.708333333336,-4621.875,23.344776153564453},{-8471.875,-4573.958333333332,23.56682586669922}}
local joinCount=0
for _,pin in ipairs({true,false})do
 exposeWaypoint=pin
 local prev
 for _,v in ipairs(checkpoints)do
  local k={"outbound",2548,v[1]+.1,v[2]-.1,v[3],2548,bx,by}
  local s,p,M,W=run(k,"outdoors","Alliance")
  assert(s=="routed" and p and p.yards<1426 and (not prev or p.yards<prev) and M>0 and W>0,"cold rejoin failed")
  print("cold-rejoin",pin and "pin" or "quest", p.yards,M,W)
  prev=p.yards;joinCount=joinCount+1
 end
end
assert(joinCount==6)



