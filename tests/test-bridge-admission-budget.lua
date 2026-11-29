-- Compact signed fixtures for a two-proof chain and a >18k local search.
-- Synthetic terrain is test-only. Both pass through the actual bundled API.
local AT={NQTDB={RouteWorlds={}}}
local step=1600/3/67
local world,map=99,701
local sx,sy,faction,build=.5*step,.5*step,"Alliance","71139"
local function V(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=V
function GetBuildInfo()return "1.60.1",build end
function GetTime()return 100 end
function UnitPosition()return sx,sy,0,world end
function UnitFactionGroup()return faction end
C_Map={
 GetWorldPosFromMapPos=function(m,p)local x,y=p:GetXY();if m==map then return world,V(x*5000,y*5000)end end,
 GetMapPosFromWorldPos=function(w,p,m)local x,y=p:GetXY();if w==world and m==map then return m,V(x/5000,y/5000)end end,
 GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end
}
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
local function drain()
 local n=1
 while queue[n] do assert(n<380,"bounded continuation");queue[n]();n=n+1 end
 queue={}
 return n-1
end
local function point(x,y)return {map=map,x=(x+.5)*step/5000,y=(y+.5)*step/5000}end
local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function enc(n,count)
 local s=""
 for _=1,count do
  local x=n%64;n=math.floor(n/64);s=alphabet:sub(x+1,x+1)..s
 end
 assert(n==0);return s
end
local function buildMap(nx,ny,setup)
 local masks,parts={},{ }
 local W=ny*67
 local function key(x,y)return x*W+y end
 local function edge(x,y,X,Y,p,a,b)
  local k,j=key(x,y),key(X,Y)
  assert(not parts[k] or parts[k]==p)
  assert(not parts[j] or parts[j]==p)
  parts[k],parts[j]=p,p
  masks[k]=(masks[k]or 0)+a;masks[j]=(masks[j]or 0)+b
 end
 local routes=setup(edge)
 local D={world=world,cells=67,nx=nx,ny=ny,tx=0,ty=0,navigationBuild=71139,endpointFlags2=true,tiles={}}
 local C={}
 for X=0,nx-1 do for Y=0,ny-1 do
  local bytes,runs={},{}
  local old,n=nil,0
  local function flush()
   if n>0 then runs[#runs+1]=enc(n,2)..enc(old,3) end
  end
  for x=0,66 do for y=0,66 do
   local k=key(X*67+x,Y*67+y)
   local p=parts[k]or 0
   bytes[#bytes+1]=string.char(masks[k]or 0,0,0)
   if n==4095 or p~=old then flush();n,old=0,p end
   n=n+1
  end end
  flush();local k=X*ny+Y+1
  D.tiles[k]=table.concat(bytes);C[k]=table.concat(runs)
 end end
 AT.NQTDB.RouteWorlds[world]=D
 AT.NQTDB.DryComponents={[world]=C}
 AT.NQTDB.LocalDryContours={[world]={build="71139",rows=routes}}
end
assert(loadfile(os.getenv("NQT_BRIDGE_SOLVER_FILE") or "NQT/NQTDBWalking.lua"))("NQT",AT)
local start=point(0,0)
local function certified(a,b,c,d,P,Q)
 return {a,b,c,d,{{(a+c+1)*step/2,(b+d+1)*step/2}},nil,{P,Q}}
end
local stock=os.getenv("NQT_BRIDGE_TEST_STOCK")=="1"
local function solve(target)
 local api=assert(AT.GetBundledWalkingAPI(start))
 local path,reason
 local cancel,immediate=api:WalkPath(start,target,function(route,err) path,reason=route,err end)
 local ticks=drain()
 return path,reason or immediate,ticks,cancel
end

local second=certified(6,0,10,0,2,3)
buildMap(1,1,function(edge)
 edge(0,0,1,0,1,1,2)
 edge(4,0,5,0,2,1,2);edge(5,0,6,0,2,1,2)
 edge(10,0,11,0,3,1,2)
 edge(14,0,15,0,4,1,2)
 return {certified(1,0,4,0,1,2),second,certified(11,0,14,0,3,4)}
end)
local path,why=solve(point(11,0))
if stock then assert(not path and why=="unreachable");io.write("stock: two-proof chain rejected before A*\n")
else
 assert(path and math.abs(path.yards-11*step)<.0003,"two safe neighboring proofs should compose")
 assert(math.abs(path.waypoints[1].x-start.x)<1e-9 and math.abs(path.waypoints[#path.waypoints].x-point(11,0).x)<1e-9)
 local api=assert(AT.GetBundledWalkingAPI(start))
 local ranked
 assert(api:WalkBestPath(start,{point(15,0),point(11,0)},function(p)ranked=p end));drain()
 assert(ranked and ranked.targetIndex==2,"unrelated farther goal must not discard local chain")
 local costs
 assert(api:EstimateWalks(start,{point(11,0)},function(r)costs=r end));drain()
 assert(costs and type(costs[1])=="number" and math.abs(costs[1]-path.yards)<.001)
 local three,err=solve(point(15,0));assert(not three and err=="unreachable","arbitrary three-proof expansion")
 second[7][1]=999
 local stale,err=solve(point(11,0));assert(not stale and err=="unreachable","altered component proof")
 second[7][1]=2
 build="71037"
 stale,err=solve(point(11,0));assert(not stale and err=="unreachable","wrong-build certificate")
 build="71139"
 local mx,my=unpack(second[5][1])
 AT.NQTDB.FactionSettlementHazards={[world]={{1,mx-.1,my-.1,mx+.1,my+.1,"guard"}}}
 assert(solve(point(11,0)))
 faction="Horde";local guarded,deny=solve(point(11,0));assert(not guarded and deny=="unreachable")
 faction="Unknown";guarded,deny=solve(point(11,0));assert(not guarded and deny=="unreachable")
 AT.NQTDB.FactionSettlementHazards=nil;faction="Alliance"
end

buildMap(5,2,function(edge)
 for row=0,63 do
  for x=0,298 do edge(x,row,x+1,row,1,1,2) end
  if row<63 then
   local x=row%2==0 and 299 or 0
   edge(x,row,x,row+1,1,4,8)
  end
 end
 edge(0,66,1,66,2,1,2)
 return {certified(0,63,0,66,1,2)}
end)
local crossed,reason,timers=solve(point(1,66))
if stock then
 assert(not crossed and reason=="unreachable" and timers>150,"old retry should drop the only bridge")
 io.write(("stock: essential bridge lost at 18k, failure in %d slices\n"):format(timers))
else
 assert(crossed and not reason,"18k fallback discarded a necessary certified link")
 assert(math.abs(crossed.yards-(64*299+63+3+1)*step)<.01,"exact geometry was not retained")
 assert(timers>=100 and timers<=167,("important bridge reused search rather than duplicating it; got %d slices"):format(timers))
 io.write(("PASS direct and two-proof scoped reachability; no fallback data loss after 18k (route solved in %d slices)\n"):format(timers))
end

