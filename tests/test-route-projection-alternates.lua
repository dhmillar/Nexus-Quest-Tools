-- Production dry terrain and the user-facing walking entry point; only game APIs are mocked.
local AT={NQTDB={},db={}}
local sx,sy,unit=547.3,1593.1,(1600/3)/67
local cx,cy=math.floor(sx/unit),math.floor(sy/unit)
local qid,map,indoor=770,1420,1998
local function vec(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=vec
local function point(x,y)return {map=map,x=(x-sx)/42000+.5,y=(y-sy)/42000+.5}end
local function center(x,y)return point((x+.5)*unit,(y+.5)*unit)end
local from=point(sx,sy)
local refused,wrong,terrainChecks={},false,0
local function key(x,y)return math.floor(x/unit)..":"..math.floor(y/unit)end
local function pkey(p)return key((p.x-.5)*42000+sx,(p.y-.5)*42000+sy)end
C_Map={
 GetWorldPosFromMapPos=function(m,p)local a,b=p:GetXY();return 0,vec((a-.5)*42000+sx,(b-.5)*42000+sy)end,
 GetMapPosFromWorldPos=function(w,p,hint)
  local x,y=p:GetXY(); local k=key(x,y)
  if refused[k] then
   terrainChecks=terrainChecks+1
   if not wrong then return end
   -- Some clients answer with the best chart even when given a different hint.
   return indoor,vec((x-sx)/42000+.5,(y-sy)/42000+.5)
  end
  return hint or map,vec((x-sx)/42000+.5,(y-sy)/42000+.5)
 end,
 GetMapInfo=function(m)return {mapType=m==indoor and 4 or 3}end,
 GetBestMapForUnit=function()return map end,
}
function GetBuildInfo()return "1.60.1","71139"end
function UnitPosition()return sx,sy,0,0 end
local now=0
function GetTime()return now end
local list={}
C_Timer={After=function(_,f)list[#list+1]=f end}
local function drain()
 local i=0 while #list>0 do i=i+1;assert(i<600,"unbounded alternate search");table.remove(list,1)()end
end
for _,s in ipairs({"NQTDBRouteWorld0","NQTDBDryComponents","NQTDBWalking","Walking"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local api=assert(AT.GetBundledWalkingAPI(from))
local far=point(518,1599.7)
local direct
assert(api.WalkPath("control",from,far,function(r)direct=r end));drain()
assert(direct and direct.yards>20)
local used={}
for _,p in ipairs(direct.waypoints)do used[pkey(p)]=true end
local near
for x=cx-2,cx+2 do for y=cy-2,cy+2 do
 local p=center(x,y)
 if not near and not used[pkey(p)] then
  local shortest
  api.WalkPath("find branched neighbor",from,p,function(r)shortest=r end);drain()
  if shortest and shortest.yards>0 and shortest.yards<direct.yards then near=p end
 end
end end
assert(near,"independent certified dry goal beside the longer path")
local goals={far,near}
function AT.GetQuestNavigationID()return qid end
function AT.GetFocusedQuestRouteTargets()return qid,goals end
local function drive()
 AT.CancelQuestWalking();qid=qid+1;now=now+20
 AT.GetFocusedQuestWalkingPath(qid,from,42000,42000);drain()
 return AT.GetFocusedQuestWalkingPath(qid,from,42000,42000)
end
local r,target=drive();assert(r and target==near,"nearest wins when it can be drawn")
refused[pkey(near)]=true
r,target=drive();assert(r and target==far and r.targetIndex==1 and r.yards==direct.yards,"map-chart outage at nearest goal discarded the reachable second site")
for _,p in ipairs(r.waypoints)do assert(not refused[pkey(p)])end
wrong=true
r,target=drive();assert(r and target==far,"an unsolicited dungeon chart must not draw an outdoor route")
wrong=false;refused[pkey(far)]=true
assert(not drive(),"no invented crossing when both charts are unavailable")
refused={};terrainChecks=0
local delivered=false
local cancel=assert(api.WalkBestPath("cancel",from,goals,function()delivered=true end))
refused[pkey(near)]=true
while terrainChecks==0 do assert(#list>0);table.remove(list,1)()end
cancel();drain();assert(not delivered)
print(("PASS multi-goal quest: alternate %.2f-yard verified walk, no interior chart, no fabricated path, cancellation OK"):format(direct.yards))

