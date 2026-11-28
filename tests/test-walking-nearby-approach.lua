-- A pin one cell outside the dry grid, with a wall forcing a real detour.
local AT={db={},NQTDB={}}
local n,T=67,1600/3
local dx,dy={1,-1,0,0,1,1,-1,-1},{0,0,1,-1,1,-1,1,-1}
local function dry(x,y)return x>=10 and x<=16 and y>=10 and y<=16 and (x~=13 or y==15)end
local bytes={}
for x=0,n-1 do for y=0,n-1 do
 local k=0
 if dry(x,y) then for i=1,4 do if dry(x+dx[i],y+dy[i]) then k=k+2^(i-1) end end end
 -- Mark a separate test pin as stacked; it must never be guessed.
 bytes[#bytes+1]=string.char(k,x==16 and y==13 and 1 or 0,0)
end end
AT.NQTDB.RouteWorlds={[0]={world=0,cells=n,nx=1,ny=1,tx=0,ty=0,tiles={table.concat(bytes)},endpointFlags2=true}}
local function p(x,y)return {map=101,x=(x+.5)/n,y=(y+.5)/n}end
local function vec(x,y)return {GetXY=function()return x,y end}end
local from,goal=p(10,10),p(17,10)
CreateVector2D=vec
C_Map={GetWorldPosFromMapPos=function(m,p)local x,y=p:GetXY();return m==101 and 0 or 1,vec(x*T,y*T)end,
 GetMapPosFromWorldPos=function(_,p,m)local x,y=p:GetXY();return m,vec(x/T,y/T)end,
 GetBestMapForUnit=function()return 101 end, GetPlayerMapPosition=function()return vec(from.x,from.y)end}
function GetBuildInfo()return "1.60.1","71139" end
function AT.GetQuestNavigationID()return 1 end
function AT.GetFocusedQuestRouteTargets()return 1,{goal} end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
local function drain()
 local count=0
 while #q>0 do count=count+1;assert(count<40);table.remove(q,1)() end
end
for _,f in ipairs({"NQTDBWalking","Walking"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local function drive()return AT.GetFocusedQuestWalkingPath(1,from,T,T)end
local r,_,status=drive()
assert(not r and status=="planning")
drain()
local route,pin,status=drive()
assert(route and pin==goal and status=="routed" and route.nearbyApproach)
assert(route.yards>100 and #route.waypoints>=14,"wall must force a detour, not a straight line")
local far=false
for _,v in ipairs(route.waypoints) do
 local x,y=math.floor(v.x*n),math.floor(v.y*n)
 assert(dry(x,y),"walk entered the wall or invented a final segment")
 if x==13 then assert(y==15);far=true end
end
assert(far)
local stop=route.waypoints[#route.waypoints]
assert(math.floor(stop.x*n)==16 and stop.x~=pin.x,"real quest marker preserved; walk stops on ground")
local function nextGoal(nextPoint,expect)
 AT.CancelQuestWalking();goal=nextPoint
 drive();drain()
 local r,_,s=drive()
 assert((r~=nil)==expect,s)
 if r then assert(not r.nearbyApproach,"exact route always wins")end
end
nextGoal(p(16,10),true)
nextGoal(p(16,13),false)
nextGoal(p(27,10),false)
local other=p(17,10);other.map=303
nextGoal(other,false)
print("PASS off-grid destinations take a real detour via dry connected cells; no exact, stacked, distant or other-world pin substitution")

-- The native marker and the independently verified same-quest fallback can
-- both lie off-grid. Only the fallback has a certified, reachable approach.
local backup=p(17,10)
local primary=p(19,10)
local turn=true
function AT.IsQuestTurnInNavigation()return turn end
function AT.GetFocusedQuestRouteTargets()return 1,{primary},{backup} end
for _,isReady in ipairs({true,false}) do
 turn=isReady;AT.CancelQuestWalking();drive();drain()
 local r,pin,s=drive()
 assert(r and s=="routed" and pin==backup and r.nearbyApproach,"verified backup's reachable dry approach was discarded")
 assert((r.verifiedTurnInApproach==true)==turn and (r.observedApproach==true)==not turn)
 local last=r.waypoints[#r.waypoints]
 assert(math.floor(last.x*n)==16 and last.x~=backup.x and last.x~=primary.x,"never draw a connector to either blocked pin")
 assert(r.yards>100 and #r.waypoints>=14)
end
primary=p(17,11);AT.CancelQuestWalking();drive();drain()
local first,pin=drive()
assert(first and first.nearbyApproach and pin==primary and not first.observedApproach,"native nearby approach still wins")
print("PASS verified turn-in/objective backup approach, native precedence, no unverified final segment")
