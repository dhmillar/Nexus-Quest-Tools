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
 [1437]={1437,0,3,1415,-4904.1665039062,-4525,-2147.9165039062,-389.58331298828},
}
local hostMap=1415
local worldCanvas={GetWidth=function()return 1200 end,GetHeight=function()return 800 end,GetFrameLevel=function()return 5 end}
WorldMapFrame={IsVisible=function()return true end,GetMapID=function()return hostMap end,GetCanvas=function()return worldCanvas end}
local m,x,y,z,tm,tx,ty,N,t,mode,side,indoors,instance,world=1446,0,0,0,1449,0,0,0,1,"outdoors","Alliance",false,false,1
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
function AT.GetQuestNavigationID()return 2605 end -- pin override must win
function AT.GetFocusedQuestRouteTargets()local a,b=norm(tm,tx,ty);return 2605,{{map=tm,x=a,y=b}},{}end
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
 local nav,d=AT.GetWalkingNavigationID();assert(exposeWaypoint and nav==-1 and d=="waypoint" or not exposeWaypoint and nav==2605)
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

local cases={
 {{"loop0-out",1437,-2901.492537313433,-1954.228855721393,8.420262336730957,1437,-2869.6517412935323,-1826.865671641791},{"loop0-back",1437,-2869.6517412935323,-1826.865671641791,8.659213066101074,1437,-2901.492537313433,-1954.228855721393},1457.4675343284,145.24529736897108,{-2888.541666666668,-1890.625}},
 {{"loop1-out",1437,-2901.492537313433,-1842.7860696517414,9.442996978759766,1437,-2869.6517412935323,-1826.865671641791},{"loop1-back",1437,-2869.6517412935323,-1826.865671641791,8.659213066101074,1437,-2901.492537313433,-1842.7860696517414},1809.6477691542,69.1190514474473,{-2873.958333333332,-1821.875}},
 {{"loop7-out",1437,-2981.094527363184,-1842.7860696517414,9.121760368347168,1437,-2869.6517412935323,-1826.865671641791},{"loop7-back",1437,-2869.6517412935323,-1826.865671641791,8.659213066101074,1437,-2981.094527363184,-1842.7860696517414},1537.8695402985,172.58413404241938,{-2915.625,-1853.125}},
}

local before=(...)=="before"
local key=AT.NQTDB.MapPinNativeShortcuts
if before then assert(key and key[1] and not key[0]) else assert(key and key[0][1437]) end
local function eqOld(r,where,who,expected)
 local state,path,mini,world=run(r,where,who)
 assert(state=="routed" and path and math.abs(path.yards-expected)<.002 and mini>0 and world>0,
   r[1].." old route changed: "..tostring(state).."/"..tostring(path and path.yards))
end
local function sameWithAndWithout(r,where,who,restore)
 AT.NQTDB.MapPinNativeShortcuts=nil
 local S,P,a,b,work=run(r,where,who)
 AT.NQTDB.MapPinNativeShortcuts=restore
 local s,p,A,B,n=run(r,where,who)
 assert(s==S and (p and p.yards)==(P and P.yards) and a==A and b==B and n==work,
  r[1].." unrelated/unsafe route changed")
end
AT.InitQuestRoute()
local passed=0
for _,pair in ipairs(cases) do
 for _,r in ipairs({pair[1],pair[2]}) do
  for _,who in ipairs({"Alliance","Horde"}) do
   if before then eqOld(r,"outdoors",who,pair[3])
   else
    local state,p,a,b,n=run(r,"outdoors",who)
    assert(state=="routed" and p and not p.nearbyApproach and a>5 and b>5 and n<=3 and math.abs(p.yards-pair[4])<.003 and pair[3]-p.yards>1000,
     r[1].." measured dry route not drawn: "..tostring(state).."/"..tostring(p and p.yards))
    local u,v=norm(r[6],r[7],r[8])
    local pin=AT.snapshot.selected
    local last=p.waypoints[#p.waypoints]
    assert(pin.map==r[6] and pin.x==u and pin.y==v and last.map==r[6] and math.abs(last.x-u)+math.abs(last.y-v)<1e-9,"keep both selected and rendered destination exact")
    local host=WorldMapFrame.GetMapID
    WorldMapFrame.GetMapID=function()return r[2]end
    local st,route,minimap,canvas=run(r,"outdoors",who)
    assert(st=="routed" and route.yards==p.yards and minimap>5 and canvas>5)
    WorldMapFrame.GetMapID=host
    AT.NQTDB.MapPinNativeShortcuts=nil;eqOld(r,"outdoors",who,pair[3]);AT.NQTDB.MapPinNativeShortcuts=key
    local moved={unpack(r)};moved[4]=moved[4]+.1
    sameWithAndWithout(moved,"outdoors",who,key)
    local shifted={unpack(r)};shifted[8]=shifted[8]+.1
    AT.db.routeStraightFallback=true
    sameWithAndWithout(shifted,"outdoors",who,key)
    AT.db.routeStraightFallback=false
    local wrong={unpack(r)};wrong[6]=1415;sameWithAndWithout(wrong,"outdoors",who,key)
    local high={unpack(r)};high[5]=high[5]+12;sameWithAndWithout(high,"outdoors",who,key)
    sameWithAndWithout(r,"indoors",who,key);sameWithAndWithout(r,"instance",who,key)
    clientBuild="71037";sameWithAndWithout(r,"outdoors",who,key);clientBuild="71139"
    missingHeight=true;eqOld(r,"outdoors",who,pair[3]);missingHeight=false
    local check=key[0][1437].tile
    check[3]=check[3]+1;eqOld(r,"outdoors",who,pair[3]);check[3]=check[3]-1
    local old=AT.NQTDB.FactionSettlementHazards
    local all,rows={},{}
    for k,v in pairs(old) do all[k]=v end
    for k,v in ipairs(old[0]) do rows[k]=v end
    local X,Y=unpack(pair[5])
    rows[#rows+1]={who=="Alliance" and 2 or 1,X-.25,Y-.25,X+.25,Y+.25}
    all[0]=rows;AT.NQTDB.FactionSettlementHazards=all
    sameWithAndWithout(r,"outdoors",who,key)
    AT.NQTDB.FactionSettlementHazards=old
    -- Turning off manual navigation exposes the real quest planner, for
    -- which none of these optional native-only edges should be visible.
    exposeWaypoint=false;sameWithAndWithout(r,"outdoors",who,key);exposeWaypoint=true
   end
   passed=passed+1
  end
 end
end
if not before then
 local r=cases[1][1]
 N,m,x,y,z,tm,tx,ty=unpack(r)
 world,hostMap,indoors,instance,side=0,1415,false,false,"Alliance"
 AT.CancelQuestWalking();t=t+40;AT.RefreshQuestRoute()
 assert(#q>0 and not AT.snapshot,"must schedule even the short edge cooperatively")
 tx,ty=cases[2][1][7],cases[2][1][8]
 drain()
 assert(not AT.snapshot,"old callback cannot publish after replacing a pin")
 update()
 local u,v=norm(tm,tx,ty)
 if AT.snapshot then assert(AT.snapshot.selected.x==u and AT.snapshot.selected.y==v,"replaced pin cannot reuse previous goal") end
end
assert(passed==12)
print("PASS exact Wetlands terrain shortcuts, both directions/factions and map surfaces, old route fallback, eligibility, and cancellation")

if not before then
 local signed=key[0][1437]
 local tested=0
 for k,pair in ipairs(cases) do
  local row=signed.rows[k]
  for dir=1,2 do
   local r={unpack(pair[dir])}
   local a,v=row[dir],row[3][dir==1 and 1 or #row[3]]
   r[3],r[4]=(a[1]+v[1])*.5,(a[2]+v[2])*.5
   for _,who in ipairs({"Alliance","Horde"}) do
    for _,host in ipairs({1415,1437}) do
     local previous=WorldMapFrame.GetMapID
     WorldMapFrame.GetMapID=function()return host end
     local state,p,a,b,n=run(r,"outdoors",who)
     assert(state=="routed" and p and a>5 and b>5 and n<=3 and math.abs(p.yards-pair[4])<.003,
       r[1].." signed partial first leg detoured: "..tostring(p and p.yards))
     local goal,last=AT.snapshot.selected,p.waypoints[#p.waypoints]
     local u,v=norm(r[6],r[7],r[8])
     assert(goal.map==r[6] and goal.x==u and goal.y==v and last.map==r[6]
       and math.abs(last.x-u)+math.abs(last.y-v)<1e-9,"pin and route require exact native destination")
     AT.NQTDB.MapPinNativeShortcuts=nil
     eqOld(r,"outdoors",who,pair[3])
     AT.NQTDB.MapPinNativeShortcuts=key
     local shifted={unpack(r)};shifted[4]=shifted[4]+.1
     sameWithAndWithout(shifted,"outdoors",who,key)
     shifted={unpack(r)};shifted[8]=shifted[8]+.1
     sameWithAndWithout(shifted,"outdoors",who,key)
     local wrongFloor={unpack(r)};wrongFloor[5]=wrongFloor[5]+12
     sameWithAndWithout(wrongFloor,"outdoors",who,key)
     clientBuild="71037";sameWithAndWithout(r,"outdoors",who,key);clientBuild="71139"
     sameWithAndWithout(r,"indoors",who,key)
     exposeWaypoint=false;sameWithAndWithout(r,"outdoors",who,key);exposeWaypoint=true
     WorldMapFrame.GetMapID=previous
     tested=tested+1
    end
   end
  end
 end
 assert(tested==24)
 print("PASS 24 partial Wetlands approaches and neighboring guards")
end
