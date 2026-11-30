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
 [1414]={1414,1,2,947,-11733.299804688,-19733.2109375,12799.900390625,17066.599609375},
 [1445]={1445,1,3,1414,-5533.3330078125,-6225,-2033.3332519531,-974.99993896484},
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
local unknownIndoor,unknownInstance
function IsIndoors()if unknownIndoor then return nil end;return indoors end
function IsInInstance()if unknownInstance then return nil end;return instance end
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
 {{"loop0-out",1445,-2805.9701492537315,-3649.7512437810947,35.90610122680664,1445,-2861.6915422885572,-3625.870646766169},{"loop0-back",1445,-2861.6915422885572,-3625.870646766169,33.01365280151367,1445,-2805.9701492537315,-3649.7512437810947},1531.6154746269,71.29783403321306,{-2834.375,-3642.708333333332}},
 {{"loop1-out",1445,-2845.771144278607,-3594.029850746269,38.431758880615234,1445,-2821.8905472636816,-3649.7512437810947},{"loop1-back",1445,-2821.8905472636816,-3649.7512437810947,31.41118812561035,1445,-2845.771144278607,-3594.029850746269},1515.6950766169,71.08004129845129,{-2830.208333333332,-3619.791666666668}},
 {{"loop2-out",1445,-2925.3731343283584,-3594.029850746269,37.01085662841797,1445,-2829.8507462686566,-3673.63184079602},{"loop2-back",1445,-2829.8507462686566,-3673.63184079602,34.6804313659668,1445,-2925.3731343283584,-3594.029850746269},1554.1303243781,142.8324002667077,{-2867.708333333332,-3619.791666666668}},
}

local before=(...)=="before"
local key=AT.NQTDB.MapPinNativeShortcuts
if before then assert(not key) else assert(key and key[1][1445]) end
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
    local wrong={unpack(r)};wrong[6]=1414;sameWithAndWithout(wrong,"outdoors",who,key)
    local high={unpack(r)};high[5]=high[5]+12;sameWithAndWithout(high,"outdoors",who,key)
    sameWithAndWithout(r,"indoors",who,key);sameWithAndWithout(r,"instance",who,key)
    clientBuild="71037";sameWithAndWithout(r,"outdoors",who,key);clientBuild="71139"
    unknownIndoor=true;sameWithAndWithout(r,"outdoors",who,key);unknownIndoor=false
    unknownInstance=true;sameWithAndWithout(r,"outdoors",who,key);unknownInstance=false
    missingHeight=true;eqOld(r,"outdoors",who,pair[3]);missingHeight=false
    local check=key[1][1445].tile
    check[3]=check[3]+1;eqOld(r,"outdoors",who,pair[3]);check[3]=check[3]-1
    local old=AT.NQTDB.FactionSettlementHazards
    local all,rows={},{}
    for k,v in pairs(old) do all[k]=v end
    for k,v in ipairs(old[1]) do rows[k]=v end
    local X,Y=unpack(pair[5])
    rows[#rows+1]={who=="Alliance" and 2 or 1,X-.25,Y-.25,X+.25,Y+.25}
    all[1]=rows;AT.NQTDB.FactionSettlementHazards=all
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
 world,hostMap,indoors,instance,side=1,1414,false,false,"Alliance"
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
print("PASS exact Dustwallow terrain shortcuts, both directions/factions and map surfaces, old route fallback, eligibility, and cancellation")
