-- Exact dry cell centers across component joins introduced by SPF v1.50.1.
-- World coordinates are verified against both tagged derived grids; no fallback.
local fixtures={
 {0,2989.0547263681583,-1118.407960199005,3004.975124378109,-1102.4875621890544,22.51},
 {0,-7231.840796019902,-1691.5422885572139,-7263.6815920398,-1659.7014925373137,81.53},
 {1,-688.5572139303482,-1436.81592039801,-696.5174129353235,-1460.6965174129357,38.44},
 {1,2821.8905472636816,-1046.7661691542285,2821.8905472636816,-1094.5273631840791,230.61},
}
local AT={NQTDB={}}
local world,sx,sy
local function vec(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=vec
local function mp(x,y)return {map=100+world,x=(x-sx)/42000+.5,y=(y-sy)/42000+.5}end
C_Map={
 GetWorldPosFromMapPos=function(m,p)local u,v=p:GetXY();return m-100,vec(sx+(u-.5)*42000,sy+(v-.5)*42000)end,
 GetMapPosFromWorldPos=function(w,p,id)local x,y=p:GetXY();local q=mp(x,y);return id,vec(q.x,q.y)end,
}
function GetBuildInfo() return "1.60.1","71139" end
function GetTime() return 10 end
function UnitPosition() return sx,sy,0,world end
local q={}
C_Timer={After=function(_,f)q[#q+1]=f end}
local function drain()
 local n=0 while #q>0 do n=n+1;assert(n<350);table.remove(q,1)()end
end
for _,s in ipairs({"NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBRouteTiles","NQTDBDryComponents","NQTDBWalking"}) do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
for _,r in ipairs(fixtures) do
 world,sx,sy=r[1],r[2],r[3]
 local from,to=mp(sx,sy),mp(r[4],r[5])
 local api=assert(AT.GetBundledWalkingAPI(from),"origin must be safe in both grids")
 local found
 local job,why=api.WalkPath("reconnected terrain",from,to,function(route,err)
   assert(not err,err)
   found=route
 end)
 drain()
 if AT.NQTDB.RouteWorlds[world].navigationBuild==71139 then
   assert(job and found and math.abs(found.yards-r[6])<.02)
   assert(#found.waypoints>2 and found.cumulativeYards[#found.waypoints]==found.yards and not found.nearbyApproach)
   print(("PASS world %d: full %.2f-yard dry route across a repaired bridge"):format(world,found.yards))
 else
   assert(AT.NQTDB.RouteWorlds[world].navigationBuild==71037)
   assert(not job and not found and why=="unreachable","older terrain must reject this topology")
   print(("PASS old world %d: exact endpoints lie on disconnected dry surfaces"):format(world))
 end
end
