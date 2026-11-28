-- Feed the TSV emitted by audit-nqtdb-route-legs.cjs to the actual Lua planner.
-- This injects recorded endpoint/world coords via simulated chart APIs. It cannot
-- certify live UI map loading, player position disclosure, height, or quest eligibility.
local file=os.getenv("NQT_ROUTE_TSV") or "route-legs.json.tsv"
local out=assert(io.open(os.getenv("NQT_ROUTE_REPORT") or "route-replay.tsv","w"))
local first=tonumber(os.getenv("NQT_ROUTE_START")) or 1
local last=tonumber(os.getenv("NQT_ROUTE_END")) or math.huge
local delay=tonumber(os.getenv("NQT_ROUTE_MIN_YARDS")) or 0
local cap=tonumber(os.getenv("NQT_ROUTE_MAX_YARDS")) or math.huge
local AT={NQTDB={},db={}}
local sx,sy,fromMap,goalMap,world,quest,leg,goal
local function vec(a,b)return {GetXY=function()return a,b end}end
local function norm(x,y)return .5+(x-sx)/80000,.5+(y-sy)/80000 end
CreateVector2D=vec
C_Map={
 GetWorldPosFromMapPos=function(m,p)
  if m~=fromMap and m~=goalMap then return end
  local u,v=p:GetXY();return world,vec(sx+(u-.5)*80000,sy+(v-.5)*80000)
 end,
 GetMapPosFromWorldPos=function(w,p,hint)
  if w~=world then return end
  local x,y=p:GetXY();return hint or fromMap,vec(norm(x,y))
 end,
 GetMapInfo=function()return {mapType=3}end,GetBestMapForUnit=function()return fromMap end,
}
function UnitPosition()return sx,sy,0,world end
function GetBuildInfo()return "1.60.1","71139"end
local now=0
function GetTime()return now end
local q={}
C_Timer={After=function(_,fn)q[#q+1]=fn end}
function AT.GetQuestNavigationID()return quest end
function AT.GetFocusedQuestRouteTargets()return quest,{goal}end
function AT.IsQuestTurnInNavigation()return leg=="return"end
for _,s in ipairs({"NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Walking"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local n,runs,ok,bad,pending=0,0,0,0,0
out:write("quest\tleg\texpected\tworld\tstatus\tyards\tvertices\tcallbacks\n")
for ln in io.lines(file)do
 if not ln:find("^quest") then
  n=n+1
  local a={};for v in ln:gmatch("[^\t\r\n]+")do a[#a+1]=v end
  assert(#a==10)
  quest,leg,world,fromMap,sx,sy,goalMap=tonumber(a[1]),a[2],tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7]),tonumber(a[8])
  local tx,ty=tonumber(a[9]),tonumber(a[10])
  local d=((sx-tx)^2+(sy-ty)^2)^.5
  if n>=first and n<=last and d>=delay and d<=cap then
   AT.CancelQuestWalking();now=now+40
   local gx,gy=norm(tx,ty);goal={map=goalMap,x=gx,y=gy}
   local from={map=fromMap,x=.5,y=.5}
   local function drive()return AT.GetFocusedQuestWalkingPath(quest,from,80000,80000)end
   drive()
   local count=0
   while #q>0 do count=count+1;assert(count<20000,"callback safety limit");table.remove(q,1)()end
   local path,pin,status=drive()
   if path then
    assert(pin==goal and path.waypoints and #path.waypoints>=1 and not path.nearbyApproach)
    assert(path.cumulativeYards and math.abs(path.cumulativeYards[#path.waypoints]-path.yards)<.001)
    assert(a[3]~="disconnected","component boundary crossed");ok=ok+1
   elseif a[3]=="connected" then bad=bad+1 else pending=pending+1 end
   runs=runs+1
   out:write(("%d\t%s\t%s\t%d\t%s\t%.2f\t%d\t%d\n"):format(quest,leg,a[3],world,status or "",path and path.yards or 0,path and #path.waypoints or 0,count))
   if runs%20==0 then out:flush()end
  end
 end
end
out:close()
print(("PASS completed %d leg probes: %d exact walks, %d topologically connected but unresolved, %d disconnected controls rejected."):format(runs,ok,bad,pending))

