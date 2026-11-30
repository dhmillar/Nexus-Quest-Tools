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
 [1429]={1429,0,3,1415,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766},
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
function UnitPosition() return x,y,z,world end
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
function AT.GetQuestNavigationID()return 2605 end -- pin override must win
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
 world=chart[m][2];hostMap=r.view or chart[m][4];mode=flag;indoors=flag=="indoors";instance=flag=="instance";side=faction;crossProject=project or "available"
 AT.CancelQuestWalking();t=t+40
 local nav,d=AT.GetWalkingNavigationID();assert(nav==-1 and d=="waypoint")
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
AT.InitQuestRoute()


local out={"goldshire-bypass-out",1429,-9048.7,-238.7,72.11821746826172,1429,-9858.2,197.8}
local back={"goldshire-bypass-back",1429,-9858.2,197.8,15.653676986694336,1429,-9048.7,-238.7}
local enemyIn={"goldshire-hostile-goal",1429,-9048.7,-238.7,72.11821746826172,1429,-9461.9,72.7}
local enemyOut={"goldshire-hostile-source",1429,-9461.9,72.7,56.579620361328125,1429,-9048.7,-238.7}
local function blank(q,expected,mode,projection)
 local state,p,mini,world=run(q,mode or "outdoors","Horde",projection)
 assert(not p and mini==0 and world==0 and (not expected or state==expected),q[1].." "..tostring(state).." expected "..tostring(expected))
end
local function ready(q,who,expected,checkPad)
 local state,p,mini,world,work=run(q,"outdoors",who)
 assert(state=="routed" and p and math.abs(p.yards-expected)<.001 and mini>0 and world>0,q[1].." "..who.." "..tostring(state).." "..tostring(p and p.yards).." expected "..expected.." view "..tostring(q.view).." "..debug.traceback())
 local u,v=norm(q[6],q[7],q[8]);local goal=AT.snapshot.selected;assert(goal.map==q[6] and math.abs(goal.x-u)+math.abs(goal.y-v)<1e-10)
 local pin=C_Map.GetUserWaypoint();local x,y=pin.position:GetXY();assert(pin.uiMapID==q[6] and x==u and y==v)
 if checkPad then
  assert(work<=7)
  for i=2,#p.waypoints do
   local a,b=p.waypoints[i-1],p.waypoints[i]
   local _,ap=C_Map.GetWorldPosFromMapPos(a.map,vec(a.x,a.y))
   local _,bp=C_Map.GetWorldPosFromMapPos(b.map,vec(b.x,b.y))
   local s,t=ap:GetXY();local u,v=bp:GetXY()
   local lo,hi=0,1
   local function slab(start,goal,min,max)
    local d=goal-start
    if d==0 then return start>=min and start<=max end
    local a,b=(min-start)/d,(max-start)/d
    lo=math.max(lo,math.min(a,b));hi=math.min(hi,math.max(a,b));return lo<=hi
   end
   assert(not (slab(s,u,-9543,-9386) and slab(t,v,-60,152)),"walk crossed padded Goldshire exclusion")
  end
 end
 return p
end
local stock=os.getenv("NQT_EXPECT_STOCK")=="1"
for _,q in ipairs({out,back}) do
 if stock then blank(q,q==out and "hostile_settlement" or "budget")
 else
  ready(q,"Horde",1040.341,true)
  q.view=1429;ready(q,"Horde",1040.341,true);q.view=nil
 end
 ready(q,"Alliance",1334.445,false)
end
blank(enemyIn,"hostile_settlement")
blank(enemyOut,"hostile_settlement")
if stock then print("PASS stock Goldshire path/limit failure in both directions, exact hostiles and friendlies");return end

blank(back,"interior","indoors")
blank(back,"interior","instance")
blank(back,"not_walking","swimming")
blank(back,"projection","outdoors","not-ready");ready(back,"Horde",1040.341,true)
clientBuild="71037";blank(back);clientBuild="71139"
local rule=AT.NQTDB.MapPinExactSameGroup[0][1429]
assert(#rule.path==74 and rule.faction==2 and rule.component==23)
local h=AT.NQTDB.FactionSettlementHazards;local function clone()
 local other={};for k,v in pairs(h) do other[k]=v end
 local rows={};other[0]=rows
 return other,rows
end
local other,rows=clone();for _,v in ipairs(h[0])do rows[#rows+1]=v end
local g=rule.path;local a,b=g[35],g[36];local x,y=(a[1]+b[1])*.5,(a[2]+b[2])*.5
rows[#rows+1]={1,x-.5,y-.5,x+.5,y+.5};AT.NQTDB.FactionSettlementHazards=other
blank(out,"hostile_settlement")
ready(out,"Alliance",1334.445,false)
local degate,du=clone();for _,v in ipairs(h[0])do if v[2]~=-9528 then du[#du+1]=v end end
AT.NQTDB.FactionSettlementHazards=degate
local without,p1,m1,w1,n1=run(out,"outdoors","Horde")
local all=AT.NQTDB.MapPinExactSameGroup;AT.NQTDB.MapPinExactSameGroup=nil
local stockWithout,p2,m2,w2,n2=run(out,"outdoors","Horde")
AT.NQTDB.MapPinExactSameGroup=all
assert(without==stockWithout and (p1 and p1.yards)==(p2 and p2.yards) and m1==m2 and w1==w2 and n1==n2,
 "without the matched Goldshire blocker use stock Horde behavior; Stormwind still applies")
AT.NQTDB.FactionSettlementHazards=h
local z=rule.a[3];rule.a[3]=z+2;blank(out,"hostile_settlement");rule.a[3]=z
local Z=out[5];out[5]=Z+35;blank(out,"provider_missing");out[5]=Z
local G=rule.a[2];rule.a[2]=G+1;blank(out,"hostile_settlement");rule.a[2]=G
ready(out,"Horde",1040.341,true)
print("PASS verified Goldshire detour both directions, both map levels, exact pin, guard/faction/build/floor safeguards")
