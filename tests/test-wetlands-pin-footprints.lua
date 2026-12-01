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
 [1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766},
 [1437]={1437,0,3,1415,-4904.1665039062,-4525,-2147.9165039062,-389.58331298828},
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
local actualID=549
function AT.GetQuestNavigationID()return actualID end -- pin override must win
function AT.GetFocusedQuestRouteTargets()local a,b=norm(tm,tx,ty);return actualID,{{map=tm,x=a,y=b}},{}end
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
 local nav,d=AT.GetWalkingNavigationID();assert(exposeWaypoint and nav==-1 and d=="waypoint" or not exposeWaypoint and nav==actualID)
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


AT.InitQuestRoute();actualID=470
local region=AT.NQTDB.NativeSurveyLegs[1437];local leg=region.legs[1]
local pad=assert(leg.pinPads);local cell=(1600/3)/256;local total=0;local deltaMin=math.huge;local gained,saved,unchanged=0,0,0;local sample={}
local anchors={{-2872.8,-2249,27.998251},{-3748,-874.3,10.35812}}
for n,g in ipairs(pad)do
 for key,parent in pairs(g)do
  local i,j=math.floor(key/16384),key%16384
  local X,Y=32*(1600/3)-(j+.5)*cell+.1,32*(1600/3)-(i+.5)*cell+.1
  local src=anchors[3-n]
  local r={"pin",1437,src[1],src[2],src[3],1437,X,Y}
  exposeWaypoint=true;local s,p,M,W=run(r,"outdoors","Alliance")
  assert(s=="routed" and p and p.yards>1800 and p.yards<1910 and M>0 and W>0,"signed pin not routed at "..key)
  local last=p.waypoints[#p.waypoints];local u,v=norm(1437,X,Y)
  assert(last.map==1437 and math.abs(last.x-u)<1e-8 and math.abs(last.y-v)<1e-8,"snap instead of exact clicked point")
  leg.pinPads=nil
  local oldStatus,oldPath=run(r,"outdoors","Alliance")
  leg.pinPads=pad
  if not oldPath then gained=gained+1 elseif oldPath.yards>p.yards+25 then saved=saved+1;deltaMin=math.min(deltaMin,oldPath.yards-p.yards) else unchanged=unchanged+1 end
  total=total+1
  if not sample[n] and parent~=-1 and math.abs(i-leg[n][1])+math.abs(j-leg[n][2])>=5 then sample[n]=r end
 end
end
print("cold pins: formerly unavailable | shortened >25 | remainder | minimum yards saved",gained,saved,unchanged,deltaMin);assert(total==169 and gained+saved+unchanged==169)
for _,r in ipairs(sample) do
 local function drive(r,mode,who,build,usePad,pin)
  exposeWaypoint=pin;clientBuild=build or "71139";leg.pinPads=usePad and pad or nil
  local s,p,m,w,n=run(r,mode or "outdoors",who or "Alliance");return s,p and p.yards,m,w,n
 end
 local a,d=drive(r,nil,nil,nil,false,true);local S,D=drive(r,nil,nil,nil,true,true)
 print("pad example (without/with)",a,d,S,D);assert(S=="routed" and (not d or d>D+100))
 local function check(r,mode,side,build,pin)
  local a,b,c,d,e=drive(r,mode,side,build,false,pin);local A,B,C,D,E=drive(r,mode,side,build,true,pin)
  assert(a==A and b==B and c==C and d==D and e==E)
 end
 check(r,nil,"Horde",nil,true);check(r,nil,"Unknown",nil,true);check(r,"indoors",nil,nil,true);check(r,"instance",nil,nil,true);check(r,nil,nil,"71140",true);check(r,nil,nil,nil,false)
 local h={unpack(r)};h[5]=h[5]+15;check(h,nil,nil,nil,true)
 local far={unpack(r)};far[7]=far[7]+100;check(far,nil,nil,nil,true)
 local edge={unpack(r)};edge[7]=edge[7]+.82;check(edge,nil,nil,nil,true)
end
leg.pinPads=pad;clientBuild="71139"
print("PASS 169 exact clicked targets, both renderers, 18 stock-equivalence controls")
