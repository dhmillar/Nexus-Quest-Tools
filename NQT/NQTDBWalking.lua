-- NQT's independent, cooperative walking search for the bundled dry grid.
local _,AT=...
local dx,dy={1,-1,0,0,1,1,-1,-1},{0,0,1,-1,1,-1,1,-1}
local UNIT,DIAG=1000000,1414214
local costs={UNIT,UNIT,UNIT,UNIT,DIAG,DIAG,DIAG,DIAG}
local floor,abs,sqrt=math.floor,math.abs,math.sqrt
-- Link masks are bytes. Decode their ordered neighbor lists once rather
-- than dividing eight times on every A* expansion, including open terrain.
local allowedLinks={}
do
    local powers={1,2,4,8,16,32,64,128}
    for mask=1,255 do
        local links={}
        for i=1,8 do
            if floor(mask/powers[i])%2==1 then links[#links+1]=i end
        end
        allowedLinks[mask]=links
    end
end
local TILE=1600/3
local MAX_VISITS,KNOWN_CONNECTED_VISITS,DISTANT_CONNECTED_VISITS=36000,90000,132000
local function finite(v) return (not issecretvalue or not issecretvalue(v)) and type(v)=="number" and v==v and abs(v)<math.huge end
local function call(f,...)
    if type(f)~="function" then return end
    local ok,a,b,c,d=pcall(f,...)
    if ok then return a,b,c,d end
end
-- Forever 71309 reuses 71139 evidence only after byte-for-byte parity of
-- the complete signed nav and wall payloads (0: 736, 1: 988, 2991: 72) and six native
-- map/liquid tables. See the release's client compatibility audit.
-- This is not an open-ended minimum-version check.
local function geometryEvidenceBuild()
    local _,build=call(GetBuildInfo)
    if issecretvalue and issecretvalue(build) then return end
    -- 71346 has the same three world manifests, referenced terrain asset
    -- content keys, and routing-related table rows as verified 71309.
    if build=="71309" or build=="71346" then return "71139" end
    return build
end
local digits={}
do
    local chars="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for i=1,#chars do digits[chars:byte(i)]=i-1 end
end
local tileCache,clock={},0
local hotKey,hotSource,hotBytes
local hazardData,hazardIndices
function AT.ReleaseBundledWalkingCaches()
    tileCache,clock={},0
    hotKey,hotSource,hotBytes=nil,nil,nil
    hazardData,hazardIndices=nil,nil
    if AT.ReleaseBundledSurveyData then AT.ReleaseBundledSurveyData() end
end
local function decoded(D,key,tile)
    if D.codec~="nq1" then return tile end
    local id=D.world*10000+key
    -- Consecutive reads are on the already most-recent tile. Skip the
    -- cache clock and table churn until the search actually changes tiles.
    if id==hotKey and tile==hotSource then return hotBytes end
    local old=tileCache[id]
    clock=clock+1
    if old and old.source==tile then
        old.used=clock
        hotKey,hotSource,hotBytes=id,tile,old.bytes
        return old.bytes
    end
    local chunks,size,p,z={},0,1,0
    local cap=D.cells*D.cells
    local function digit()
        local a=digits[tile:byte(p)]
        p=p+1
        return a
    end
    while p<=#tile do
        local a,b,c=digit(),digit(),digit()
        if not(a and b and c) then return end
        if a==0 then
            local n=b*64+c
            if n==0 or size+n>cap then return end
            chunks[#chunks+1]=string.rep(string.char(0),3*n)
            size=size+n
        else
            local mask=(a-1)*64+b
            if mask==0 or mask>255 or size>=cap then return end
            if c==63 then
                local d,e,f=digit(),digit(),digit()
                if not(d and e and f) then return end
                local n=d*4096+e*64+f
                z=n%2==0 and n/2 or -(n+1)/2
            else z=z+c-31 end
            if z < -32768 or z > 32767 then return end
            chunks[#chunks+1]=string.char(mask,z%256,floor(z/256)%256)
            size=size+1
        end
    end
    if size~=cap then return end
    local count,oldID,last=0
    for k,v in pairs(tileCache) do
        count=count+1
        if not last or v.used<last then oldID,last=k,v.used end
    end
    if not old and count>=18 then tileCache[oldID]=nil end
    local bytes=table.concat(chunks)
    tileCache[id]={used=clock,bytes=bytes,source=tile}
    hotKey,hotSource,hotBytes=id,tile,bytes
    return bytes
end
local function project(point)
    if not point or not finite(point.map) or not finite(point.x) or not finite(point.y)
        or not(CreateVector2D and C_Map) then return end
    local world,v=call(C_Map.GetWorldPosFromMapPos,point.map,CreateVector2D(point.x,point.y))
    if not finite(world) or not v or issecretvalue and issecretvalue(v) then return end
    local x,y=call(v.GetXY,v)
    if finite(x) and finite(y) then return world,x,y end
end
-- Indexed once per table/world/faction, never scan all settlements in an A* relaxation.
-- Unknown faction is conservative: it must not be treated as friendly to both.
local function playerSide()
    local side=call(UnitFactionGroup,"player")
    if issecretvalue and issecretvalue(side) then return 0 end
    return side=="Alliance" and 1 or side=="Horde" and 2 or 0
end
local function bucket(tx,ty) return tx*256+ty end
local function factionHazards(world)
    local src=AT.NQTDB and AT.NQTDB.FactionSettlementHazards
    if not src or not src[world] then return end
    if src~=hazardData then hazardData,hazardIndices=src,{} end
    local side=playerSide()
    local key=world*4+side
    if hazardIndices[key] then return hazardIndices[key] end
    local index={rows={},buckets={}}
    for _,r in ipairs(src[world]) do
        if r[1]~=side then
            index.rows[#index.rows+1]=r
            -- Margin also indexes the adjacent tile for a one-cell diagonal.
            for x=floor((r[2]-16)/TILE),floor((r[4]+16)/TILE) do
                for y=floor((r[3]-16)/TILE),floor((r[5]+16)/TILE) do
                    local k=bucket(x,y)
                    local rows=index.buckets[k] or {}
                    rows[#rows+1]=r;index.buckets[k]=rows
                end
            end
        end
    end
    hazardIndices[key]=index
    return index
end
local function intersects(rows,x,y,X,Y)
    for _,r in ipairs(rows) do
        if math.max(x,X)>=r[2] and math.min(x,X)<=r[4]
            and math.max(y,Y)>=r[3] and math.min(y,Y)<=r[5] then
            -- Closed rectangle slab intersection, including tangency and
            -- positive-length diagonal corner crossings.
            local enter,exit=0,1
            if X~=x then
                local a,b=(r[2]-x)/(X-x),(r[4]-x)/(X-x)
                enter,exit=math.max(enter,math.min(a,b)),math.min(exit,math.max(a,b))
            end
            if Y~=y then
                local a,b=(r[3]-y)/(Y-y),(r[5]-y)/(Y-y)
                enter,exit=math.max(enter,math.min(a,b)),math.min(exit,math.max(a,b))
            end
            if enter<=exit then return true end
        end
    end
    return false
end
-- One shared policy for solver endcaps, minimap fallback and world-map fallback.
-- Without comparable coordinates there is no evidence that a direct line is safe.
function AT.IsFactionWalkSegmentSafe(from,to)
    if not(AT.NQTDB and AT.NQTDB.FactionSettlementHazards) then return true end
    local w,x,y=project(from)
    local v,X,Y=project(to)
    if not w or w~=v then return false end
    local h=factionHazards(w)
    return not h or not intersects(h.rows,x,y,X,Y)
end
local function cellCenter(D,x,y)
    return (D.tx+(x+.5)/D.cells)*TILE,(D.ty+(y+.5)/D.cells)*TILE
end
local function approachSafe(D,h,p,x,y)
    if not h then return true end
    local w,px,py=project(p)
    if w~=D.world then return false end
    local X,Y=cellCenter(D,x,y)
    local b=h.buckets[bucket(floor(px/TILE),floor(py/TILE))]
    return not b or not intersects(b,px,py,X,Y)
end
local function data(point)
    local world=project(point)
    local db=AT.NQTDB
    if not db or not world then return end
    if db.RouteWorlds and db.RouteWorlds[world] then return db.RouteWorlds[world] end
    if db.RouteTiles and db.RouteTiles.world==world then return db.RouteTiles end
end
local function bits(D,x,y)
    if x<0 or y<0 or x>=D.nx*D.cells or y>=D.ny*D.cells then return end
    local n=D.cells
    local key=floor(x/n)*D.ny+floor(y/n)+1
    local tile=D.tiles[key]
    if tile then tile=decoded(D,key,tile) end
    if not tile then return end
    local p=((x%n)*n+y%n)*3+1
    local mask,l,h=string.byte(tile,p,p+2)
    if not mask or mask==0 or not h then return end
    local z=l+256*h
    if z>=32768 then z=z-65536 end
    if D.endpointFlags2 then
        local flags=z%4
        return mask,(z-flags)/2,flags%2==1,flags>=2
    end
    local layerFlag=D.layerTransit and z%2 or 0
    return mask,z-layerFlag,layerFlag==1,false
end
local function component(D,x,y)
    local groups=AT.NQTDB and AT.NQTDB.DryComponents
    local data=groups and groups[D.world]
    if not data then return end
    local n=D.cells
    local key=floor(x/n)*D.ny+floor(y/n)+1
    local row=data[key]
    if type(row)~="string" or #row%5~=0 then return end
    local at=(x%n)*n+y%n
    for i=1,#row,5 do
        local a,b,c,d,e=row:byte(i,i+4)
        a,b,c,d,e=digits[a],digits[b],digits[c],digits[d],digits[e]
        if not(a and b and c and d and e) then return end
        local span=a*64+b
        if span<=0 then return end
        if at<span then
            local id=c*4096+d*64+e
            if id>0 then return id end
            return
        end
        at=at-span
    end
end
-- Advice-only footprint classifier. These small same-component
-- envelopes cover the independently replayed approaches, not the ship
-- stops, and never contribute a new vertex or edge to the route graph.
function AT.GetFeathermoonDryShore(point,isPlayer)
    if geometryEvidenceBuild()~="71139" or not point or point.map~=1444 or playerSide()~=1 then return end
    local world,x,y=project(point)
    if world~=1 then return end
    local group
    if x>=-4830 and x<=-4284 and y>=1315 and y<=2402 then group=5422
    elseif x>=-4527 and x<=-4252 and y>=3193 and y<=3374 then group=6651
    else return end
    local worlds=AT.NQTDB and AT.NQTDB.RouteWorlds
    local D=worlds and worlds[1]
    if not D or D.navigationBuild~=71139 or not D.endpointFlags2 or D.cells~=67 then return end
    local i,j=floor((x/TILE-D.tx)*D.cells),floor((y/TILE-D.ty)*D.cells)
    local h=factionHazards(world)
    if h and intersects(h.rows,x,y,x,y) then return end
    local mask,z,stacked,narrow=bits(D,i,j)
    if isPlayer then
        local px,py,pz,w=call(UnitPosition,"player")
        if mask and not stacked and not narrow and component(D,i,j)==group
            and finite(px) and finite(py) and finite(pz) and finite(w) and w==world
            and (px-x)^2+(py-y)^2<=2^2 and abs(pz-z)<=4 then return group end
        return
    end
    if mask then
        if not stacked and not narrow and component(D,i,j)==group
            and approachSafe(D,h,point,i,j) then return group end
        return
    end
    -- A destination can be just outside the packed footprint (Troyas
    -- is 11.18 yd out). Reject opposite nearby components and never
    -- substitute the nearest cell for the user's actual map pin.
    local found
    for a=i-2,i+2 do for b=j-2,j+2 do
        local X,Y=cellCenter(D,a,b)
        if (X-x)^2+(Y-y)^2<=14^2 then
            local m,_,layer,edge=bits(D,a,b)
            if m and not layer and not edge then
                local nearby=component(D,a,b)
                if nearby and nearby~=group then return end
                if nearby==group and approachSafe(D,h,point,a,b) then found=true end
            end
        end
    end end
    if found then return group end
end

local function differentComponent(D,sx,sy,tx,ty)
    local a,b=component(D,sx,sy),component(D,tx,ty)
    return a and b and a~=b
end
-- The exact cut avoids trying hundreds of thousands of dry cells when
-- Southern Watch closes the only signed exit of a horde route pocket.
local function cutSeparated(D,sx,sy,x,y)
    local c=AT.NQTDB and AT.NQTDB.SouthernWatchDryCut
    if not c or D.world~=0 or c.proof~=D.topologyProof or c.nx~=D.nx*D.cells or c.ny~=D.ny*D.cells then return false end
    local a,b=c.rows[sx],c.rows[x]
    if not a and not b then return false end
    local function inside(r,p)
        if r then for i=1,#r,2 do
            if p<r[i] then break end
            if p<=r[i+1] then return true end
        end end
        return false
    end
    if inside(a,sy)==inside(b,y) then return false end
    local h=factionHazards(D.world)
    if h then for _,r in ipairs(h.rows) do
        if r[1]==1 and r[2]==-8978 and r[3]==-3871 and r[4]==-8822 and r[5]==-3597 then return true end
    end end
    return false -- No proof when the footprint or terrain revision changes.
end
local function confirmOrigin(world,x,y,z,map)
    local px,py,az,area=call(UnitPosition,"player")
    if finite(area) and area~=world then return false end
    -- Forever can return a placeholder 0, or not disclose height at all.
    -- The caller has already excluded water, stacked cells and instances.
    -- A meaningful but contradictory height still disqualifies the origin.
    if finite(az) and az~=0 and abs(az-z)>5 then return false end
    if finite(px) and finite(py) and finite(area) then
        return (x-px)^2+(y-py)^2<=16
    end
    -- Use only independent, currently readable player-map inputs. Do not
    -- try to interpret the hidden values or infer a particular stacked floor.
    local current=call(C_Map.GetBestMapForUnit,"player")
    if not finite(current) or current~=map then return false end
    local position=call(C_Map.GetPlayerMapPosition,map,"player")
    if not position or issecretvalue and issecretvalue(position) then return false end
    local u,v=call(position.GetXY,position)
    if not(finite(u) and finite(v) and u>=0 and u<=1 and v>=0 and v<=1) then return false end
    local w,X,Y=project({map=map,x=u,y=v})
    return w==world and (X-x)^2+(Y-y)^2<=16
end
-- Audit candidate: exact-coordinate origin connector only. Never admit a new endpoint/floor or enable another addon.
local function q1Origin(D,p,check,measuredOnly)
 local src=AT.NQTDB and AT.NQTDB.Q1WitnessOrigins
 if not src or not D or D.cells~=67 or D.navigationBuild~=71139 or not D.endpointFlags2 then return end
 local build=geometryEvidenceBuild();if build~="71139" then return end
 local q,source=call(AT.GetWalkingNavigationID); if not finite(q) or q<=0 or source=="waypoint" or source=="guide" then return end
 local closed=call(AT.IsQuestTurnInNavigation,q)==true
 local rows=src[q*2+(closed and 1 or 0)]
 local gretaReturn=not rows and closed and (q==5157 or q==5159 or q==5165 or q==5242 or q==8257) and not measuredOnly
 if gretaReturn then rows=src[10311] end
 if not rows then return end
 local w,x,y=project(p);if w~=D.world then return end
 local fine=TILE/256
 for _,r in ipairs(rows) do
  -- Same Greta Mosshoof stand; reuse only the exact signed Horde origin, not all of #5155.
  local exactGreta=not gretaReturn or r[1]==1448 and r[2]==4824 and r[3]==-387.5 and r[4]==351.08758544921875 and r[9]=="Horde"
  if exactGreta and (not measuredOnly or r[8]=="measured-floor") and p.map==r[1] and (x-r[2])^2+(y-r[3])^2<=.8^2
    and floor((32*TILE-x)/fine)==floor((32*TILE-r[2])/fine) and floor((32*TILE-y)/fine)==floor((32*TILE-r[3])/fine) then
   if r[9] then
    local side=call(UnitFactionGroup,"player")
    if (issecretvalue and issecretvalue(side)) or side~=r[9] then return end
   end
   local rx=floor(x/TILE*D.cells-D.tx*D.cells);local ry=floor(y/TILE*D.cells-D.ty*D.cells)
   local mask,_,layer,narrow=bits(D,rx,ry)
   if r[8]=="measured-floor" then
    local px,py,pz,pw=call(UnitPosition,"player")
    local side=call(UnitFactionGroup,"player")
    if (issecretvalue and issecretvalue(side)) or side~="Alliance" then return end
    if not check or not finite(px) or not finite(py) or not finite(pz) or not finite(pw) or pw~=w or pz==0
       or abs(pz-r[4])>.8 or (px-x)^2+(py-y)^2>.5^2 then return end
    -- exact whitelisted signed narrow floor does not become coarse-valid
   else
    if not mask or layer or not narrow then return end
    if check and not confirmOrigin(w,x,y,r[4],p.map) then return end
   end
   local X=floor(r[5]/TILE*D.cells-D.tx*D.cells);local Y=floor(r[6]/TILE*D.cells-D.ty*D.cells)
   local open,_,stack,tight=bits(D,X,Y);if not open or stack or tight then return end
   local h=factionHazards(w);local px,py=x,y;local connectorYards=0
   local function safe(nx,ny)
    if h then
     for hx=floor(math.min(px,nx)/TILE),floor(math.max(px,nx)/TILE) do
      for hy=floor(math.min(py,ny)/TILE),floor(math.max(py,ny)/TILE) do
       local obstacles=h.buckets[bucket(hx,hy)];if obstacles and intersects(obstacles,px,py,nx,ny) then return false end
      end
     end
    end
    connectorYards=connectorYards+sqrt((px-nx)^2+(py-ny)^2); px,py=nx,ny;return true
   end
   for _,a in ipairs(r[7]) do if not safe(a[1],a[2]) then return end end
   if safe(r[5],r[6]) then return X,Y,r,connectorYards end
  end
 end
end

local function transform(D,point,checkHeight,asOrigin)
    local world,x,y=project(point)
    if not D or world~=D.world then return end
    local X,Y=floor(x/TILE*D.cells-D.tx*D.cells),floor(y/TILE*D.cells-D.ty*D.cells)
    local mask,z,layered,narrow=bits(D,X,Y)
    -- Transit-only cells can carry a proven dry edge, not a guessed endpoint.
    if not mask or layered then if asOrigin and checkHeight then return q1Origin(D,point,true,true) end; return end
    if narrow then
        -- The tile bake only certifies the centerline. Reserve that point
        -- for a live origin close to it, never a guessed quest destination.
        if not asOrigin then return end
        local cx=(D.tx+(X+.5)/D.cells)*TILE
        local cy=(D.ty+(Y+.5)/D.cells)*TILE
        if (x-cx)^2+(y-cy)^2>1.5^2 then return q1Origin(D,point,checkHeight) end
    end
    if checkHeight and not confirmOrigin(world,x,y,z,point.map) then return end
    return X,Y
end
-- Local contours only add exact-build, independently certified foot paths.
-- A group ID is a necessary identity check, never a substitute for searching
-- the verified path between its anchors and respecting the current faction.
local function localContours(D,sx,sy,tx,ty,goals,bridgesOnly)
    local source=AT.NQTDB and AT.NQTDB.LocalDryContours
    source=source and source[D.world]
    if not source then return end
    local build=geometryEvidenceBuild()
    if source.build~=build or D.navigationBuild~=tonumber(build) or D.cells~=67 or not D.endpointFlags2 then return end
    local step=TILE/D.cells
    local radius=550/step
    -- The old test measured center-to-center even though each checked
    -- endpoint can be half a coarse cell from its centre. Use one cell
    -- of quantization allowance, only for exact cross-partition proofs.
    local bridgeRadius=radius+1
    local W=D.ny*D.cells
    local rows,h,side={},factionHazards(D.world),playerSide()
    local originGroup,targets
    local bridges,starts,used={},{},{}
    local regionalProofs={}
    local minX,minY=D.tx*D.cells,D.ty*D.cells
    local function nearby(x,y,a,b,range)
        return abs(x-a)<=range and abs(y-b)<=range
    end
    local function inRegion(box,x,y)
        if type(box)~="table" or not (finite(box[1]) and finite(box[2]) and finite(box[3]) and finite(box[4])) then return false end
        local X,Y=x+minX,y+minY
        return X>=box[1] and Y>=box[2] and X<=box[3] and Y<=box[4]
    end
    local scopes=AT.NQTDB.ScopedSameGroupContour
    local scope=scopes and scopes[D.world]
    local function sameGroupWindow(e,a,b,A,B)
        if not h or (side~=1 and side~=2) or not scope or scope.build~=build
            or e[1]~=scope.a[1] or e[2]~=scope.a[2]
            or e[3]~=scope.b[1] or e[4]~=scope.b[2] then return end
        local targetBox
        if inRegion(scope.north,sx,sy) then targetBox=scope.south
        elseif inRegion(scope.south,sx,sy) then targetBox=scope.north
        else return end
        local group=component(D,a,b)
        if not group or group~=component(D,A,B) or group~=component(D,sx,sy) then return end
        local function eligible(x,y)
            return inRegion(targetBox,x,y) and component(D,x,y)==group
        end
        if goals then
            for _,g in ipairs(goals) do
                if eligible(g[1],g[2]) then return true end
            end
        else return eligible(tx,ty) end
    end
    local function bridgeNear(box,x,y,a,b)
        if box then return inRegion(box,x,y) end
        return nearby(x,y,a,b,bridgeRadius)
    end
    local function add(k,edge)
        rows[k]=rows[k] or {}
        rows[k][#rows[k]+1]=edge
    end
    local function pack(e,i,j,I,J,reverse)
        local x,y=cellCenter(D,i,j)
        local tx,ty=cellCenter(D,I,J)
        local vertices,cost={},0
        local function vertex(X,Y,store)
            if h and intersects(h.rows,x,y,X,Y) then return false end
            cost=cost+sqrt((X-x)^2+(Y-y)^2)/step*UNIT
            if store then vertices[#vertices+1]={X,Y,cost} end
            x,y=X,Y
            return true
        end
        local m=#e[5]
        for q=1,m do
            local v=e[5][reverse and m+1-q or q]
            if not vertex(v[1],v[2],true) then return end
        end
        if not vertex(tx,ty,false) then return end
        return {I*W+J,math.ceil(cost),vertices}
    end
    local function collectTargets()
        targets={}
        originGroup=component(D,sx,sy)
        if not originGroup then return end
        local sourceNear
        for _,e in ipairs(source.rows) do
            local proof,region=e[7],e[8]
            if proof and (not e[6] or e[6]==side) and
                ((proof[1]==originGroup and bridgeNear(region and region[1],sx,sy,e[1]-minX,e[2]-minY))
                or (proof[2]==originGroup and bridgeNear(region and region[2],sx,sy,e[3]-minX,e[4]-minY))) then
                sourceNear=true
                break
            end
        end
        if not sourceNear then return end
        local function candidate(x,y)
            local g=component(D,x,y)
            if g and g~=originGroup then
                targets[g]=targets[g] or {}
                targets[g][#targets[g]+1]={x,y}
            end
        end
        if goals then for _,g in ipairs(goals) do candidate(g[1],g[2]) end
        else candidate(tx,ty) end
    end
    local function nearFinish(group,x,y,box)
        local r=targets[group]
        if r then for _,g in ipairs(r) do
            if bridgeNear(box,g[1],g[2],x,y) then return true end
        end end
        return false
    end
    local function register(src,dest,x,y,X,Y,proof)
        local start=src==originGroup and nearby(sx,sy,x,y,bridgeRadius)
        local finish=nearFinish(dest,X,Y)
        if not start and not finish then return end
        local e={dest,x,y,X,Y,finish,proof}
        if start then starts[#starts+1]=e end
        if finish then
            bridges[src]=bridges[src] or {}
            bridges[src][#bridges[src]+1]=e
        end
    end
    for _,e in ipairs(source.rows) do
        local bridge=e[7]
        if (bridge or not bridgesOnly) and (not e[6] or e[6]==side) then
            local a,b,A,B=e[1]-minX,e[2]-minY,e[3]-minX,e[4]-minY
            if bridge then
                if not targets then collectTargets() end
                local region=e[8]
                local boxesOK=region and region[1] and region[2]
                    and inRegion(region[1],a,b) and inRegion(region[2],A,B)
                local regionalForward=boxesOK and originGroup==bridge[1]
                    and inRegion(region[1],sx,sy) and nearFinish(bridge[2],A,B,region[2])
                local regionalReverse=boxesOK and originGroup==bridge[2]
                    and inRegion(region[2],sx,sy) and nearFinish(bridge[1],a,b,region[1])
                -- Limit considered edges to those entering from near the
                -- origin, or leaving close to an actual goal. From these
                -- only use a direct proof or two local neighboring proofs.
                -- Regional proofs are scoped to an exact group pair and their
                -- two independently witnessed chart footprints. They are
                -- never a global radius increase or part of a speculative chain.
                local relevant=next(targets) and (regionalForward or regionalReverse or not region and
                    ((originGroup==bridge[1] and nearby(sx,sy,a,b,bridgeRadius))
                    or (originGroup==bridge[2] and nearby(sx,sy,A,B,bridgeRadius))
                    or nearFinish(bridge[1],a,b) or nearFinish(bridge[2],A,B)))
                if relevant and bridge[1]~=bridge[2] and component(D,a,b)==bridge[1]
                    and component(D,A,B)==bridge[2] and bits(D,a,b) and bits(D,A,B)
                    and not cutSeparated(D,a,b,A,B) then
                    local f,r=pack(e,a,b,A,B,false),pack(e,A,B,a,b,true)
                    if f and r then
                        local proof={a*W+b,A*W+B,f,r}
                        if region then
                            regionalProofs[#regionalProofs+1]={proof,regionalForward and {proof[1],proof[2],f[2]} or {proof[2],proof[1],r[2]}}
                        else
                            register(bridge[1],bridge[2],a,b,A,B,proof)
                            register(bridge[2],bridge[1],A,B,a,b,proof)
                        end
                    end
                end
            else
                local localGoals=sameGroupWindow(e,a,b,A,B)
                if not localGoals and (nearby(sx,sy,a,b,radius) or nearby(sx,sy,A,B,radius)) then
                    localGoals=true
                    if goals then
                        for _,g in ipairs(goals) do
                            if not nearby(g[1],g[2],a,b,radius) and not nearby(g[1],g[2],A,B,radius) then localGoals=false;break end
                        end
                    else localGoals=nearby(tx,ty,a,b,radius) or nearby(tx,ty,A,B,radius) end
                end
                local ag=localGoals and component(D,a,b)
                if ag and ag==component(D,A,B) and bits(D,a,b) and bits(D,A,B) and not cutSeparated(D,a,b,A,B) then
                    local f,r=pack(e,a,b,A,B,false),pack(e,A,B,a,b,true)
                    if f then add(a*W+b,f) end
                    if r then add(A*W+B,r) end
                end
            end
        end
    end
    local needsBridge,acceptedBridges
    acceptedBridges=0
    local function include(p)
        if not used[p] then
            used[p]=true
            add(p[1],p[3]);add(p[2],p[4])
            needsBridge=true
            acceptedBridges=acceptedBridges+1
        end
    end
    for _,p in ipairs(regionalProofs) do include(p[1]) end
    for _,a in ipairs(starts) do
        if a[6] then include(a[7]) end
        for _,b in ipairs(bridges[a[1]] or {}) do
            if nearby(a[4],a[5],b[2],b[3],bridgeRadius)
                and not cutSeparated(D,a[4],a[5],b[2],b[3]) then
                include(a[7]);include(b[7])
            end
        end
    end
    if next(rows) then
        if #regionalProofs>0 then rows.regional=true end
        if #regionalProofs==1 and acceptedBridges==1 and (not goals or #goals<=4) then
            local route=regionalProofs[1][2]
            local exitX,exitY=floor(route[2]/W),route[2]%W
            local opposite=component(D,exitX,exitY)
            local safe=opposite and opposite~=originGroup
            if goals then
                for _,g in ipairs(goals) do
                    if component(D,g[1],g[2])~=opposite then safe=false;break end
                end
            end
            if safe then rows.regionalGate=route end
            local p=regionalProofs[1][1]
            -- Only reuse the base graph landmark bounds when the gate is
            -- the sole injected edge. A same-side contour can invalidate ALT.
            local sole=true
            for k,list in pairs(rows) do
                if type(k)=="number" and (k~=p[1] and k~=p[2] or #list~=1) then sole=false;break end
            end
            route[4]=sole
        end
        return rows,needsBridge
    end
end

local function connectedOrBridged(D,sx,sy,x,y)
    if not differentComponent(D,sx,sy,x,y) then return true end
    return localContours(D,sx,sy,x,y,nil,true)~=nil
end
local function exactConnection(D,sx,sy,x,y)
    if not differentComponent(D,sx,sy,x,y) then return true end
    local contours,bridged=localContours(D,sx,sy,x,y)
    if bridged then return true,contours end
    return false
end
-- Optional additional ALT bounds for ordinary same-component walks. These
-- distances use a relaxed reciprocal graph; guards in the actual solver
-- can only increase true distance. No contour or goal admission changes.
local function ordinaryProfile(D,atlas,P,tx,ty,h)
    if not (P and P.proof==D.topologyProof) then return end
    if P.side and P.side~=0 then
        -- Every cut used offline must still be forbidden by this query.
        -- Extra current hazards can only raise the true walk length.
        if playerSide()~=P.side or not h or not P.guards then return end
        for _,guard in ipairs(P.guards) do
            local found
            for _,r in ipairs(h.rows) do
                if r[1]==guard[1] and r[2]==guard[2] and r[3]==guard[3]
                    and r[4]==guard[4] and r[5]==guard[5] then found=true;break end
            end
            if not found then return end
        end
    end
    local stride=P.n*4
    local function index(x,y) return floor(x/atlas.step)*atlas.groups+floor(y/atlas.step)+1 end
    local function range(k)
        local band=P.runs[floor((k-1)/atlas.groups)]
        if band then
            local low,high,found=1,#band/2
            while low<=high do
                local i=floor((low+high)/2)
                if band[2*i-1]<=k then found=i;low=i+1 else high=i-1 end
            end
            if found then
                local offset=(k-band[2*found-1])*stride
                local row=band[2*found]
                if offset+stride<=#row then
                    local values={}
                    for a=offset+1,offset+stride,2 do
                        local d,e=row:byte(a,a+1)
                        if not (digits[d] and digits[e]) then return end
                        values[#values+1]=digits[d]*64+digits[e]
                    end
                    return values
                end
            end
        end
        return false -- All component cells in this region saturated.
    end
    local goal=range(index(tx,ty))
    if goal==nil then return end
    for _,f in ipairs(P.fine or {}) do
        if tx>=f[1] and tx<=f[3] and ty>=f[2] and ty<=f[4] then
            local row=f[5][tx-f[1]+1]
            local offset=(ty-f[2])*P.n*2
            local narrow={}
            for i=1,P.n*2,2 do
                local a,b=row:byte(offset+i,offset+i+1)
                if not (digits[a] and digits[b]) then break end
                local low=digits[a]*64+digits[b]
                narrow[#narrow+1],narrow[#narrow+2]=low,math.min(P.cap,low+1)
            end
            if #narrow==P.n*2 then goal=narrow;break end
        end
    end
    local memo={}
    return function(x,y)
        local k=index(x,y)
        local split=P.split and P.split[k]
        local j=split and ((x%8>=4 and 2 or 0)+(y%8>=4 and 1 or 0)) or nil
        local m=j and (-4*k-j) or k
        if memo[m]~=nil then return memo[m] end
        local r
        if j then
            r={}
            local at=j*stride
            for i=1,stride,2 do
                local a,b=split:byte(at+i,at+i+1)
                if not (digits[a] and digits[b]) then r=nil;break end
                r[#r+1]=digits[a]*64+digits[b]
            end
        else r=range(k) end
        local v=0
        if r~=nil then
            for i=1,stride/2,2 do
                v=math.max(v,(goal and goal[i] or P.cap)-(r and r[i+1] or P.cap),
                    (r and r[i] or P.cap)-(goal and goal[i+1] or P.cap))
            end
        end
        local cost=v*P.quantum*1000
        memo[m]=cost
        return cost
    end
end

local function ordinaryRegionalBound(D,atlas,group,sx,sy,tx,ty,h)
    if not atlas or not (atlas.regional or atlas.regionalGuard)
        or not D.endpointFlags2 or not D.topologyProof
        or D.navigationBuild~=tonumber(geometryEvidenceBuild()) or group~=atlas.component
        or component(D,tx,ty)~=group or (sx-tx)^2+(sy-ty)^2<315^2 then return end
    local a,_,layer,narrow=bits(D,sx,sy)
    local b,_,endLayer,endNarrow=bits(D,tx,ty)
    if not (a and b) or layer or narrow or endLayer or endNarrow then return end
    local universal=ordinaryProfile(D,atlas,atlas.regional,tx,ty,h)
    local guarded=ordinaryProfile(D,atlas,atlas.regionalGuard,tx,ty,h)
    local side=playerSide()
    local function near(P)
        if P and P.seeds and P.radius then
            local square=P.radius*P.radius
            for _,r in ipairs(P.seeds) do
                if (sx-r[1])^2+(sy-r[2])^2<=square or (tx-r[1])^2+(ty-r[2])^2<=square then
                    if P.blocked then
                        local function outside(x,y)
                            local intervals=P.blocked[x]
                            if intervals then for i=1,#intervals,2 do
                                if y<intervals[i] then break end
                                if y<=intervals[i+1] then return true end
                            end end
                        end
                        if outside(sx,sy) or outside(tx,ty) then return end
                    end
                    return ordinaryProfile(D,atlas,P,tx,ty,h)
                end
            end
        end
    end
    -- Region-local profiles only guide an existing eligible ordinary request.
    -- One faction-specific supplement is enough; no extra search or state.
    local supplement=near(side==1 and atlas.extraAlliance or side==2 and atlas.extraHorde)
    if not supplement then supplement=near(atlas.extraNeutral) end
    if not supplement then
        if not (universal and guarded) then return universal or guarded end
        return function(x,y) return math.max(universal(x,y),guarded(x,y)) end
    end
    return function(x,y)
        return math.max(universal and universal(x,y) or 0,guarded and guarded(x,y) or 0,supplement(x,y))
    end
end

local function search(D,sx,sy,tx,ty,callback,estimateOnly,goals,onWork,skipContours,validated,visitCap,allowRegional)
    local W=D.ny*D.cells
    local h=factionHazards(D.world)
    local contours,needsBridge
    if validated then contours,needsBridge=validated,not validated.nativePinExact
    elseif not skipContours then contours,needsBridge=localContours(D,sx,sy,tx,ty,goals) end
    local walkCell=contours and contours.walkCell or bits
    local via=contours and not estimateOnly and {}
    local lastTileX,lastTileY,rows,avoided
    local function encode(x,y)return x*W+y end
    local function unpackKey(k)return floor(k/W),k%W end
    local lowX,highX,lowY,highY=tx,tx,ty,ty
    local cells={}
    if goals then
        for _,g in ipairs(goals) do
            local x,y=g[1],g[2]
            local k=encode(x,y)
            if not cells[k] then cells[k]=g[3] end
            lowX=not lowX and x or math.min(lowX,x)
            highX=not highX and x or math.max(highX,x)
            lowY=not lowY and y or math.min(lowY,y)
            highY=not highY and y or math.max(highY,y)
        end
    else cells[encode(tx,ty)]=1 end
    local limit=contours and contours.regional and KNOWN_CONNECTED_VISITS or MAX_VISITS
    local group=component(D,sx,sy)
    if group then
        if goals then
            for _,g in ipairs(goals) do
                if component(D,g[1],g[2])==group then limit=KNOWN_CONNECTED_VISITS;break end
            end
        elseif component(D,tx,ty)==group then limit=KNOWN_CONNECTED_VISITS end
    end
    local atlas=AT.NQTDB and AT.NQTDB.DryLandmarks
    -- Existing ALT bounds assumed no contour edges. Use a geometric lower bound locally.
    local gate=contours and contours.regionalGate
    atlas=(not contours or gate and gate[4]) and atlas and atlas[D.world]
    local destinations,regionScores={},{}
    -- With a few goals, keep their intervals separate. The union can
    -- bridge an entire watershed and remove useful bounds in between.
    local perGoal=goals and #goals>=2 and #goals<=4 and {} or nil
    local function region(x,y)
        return floor(x/atlas.step)*atlas.groups+floor(y/atlas.step)+1
    end
    local extra
    local function rangeAt(index)
        local r=atlas.ranges[index]
        if type(r)=="table" then return r end
        if atlas.codec~="b64x4" or type(r)~="string" or #r~=32 then return end
        local out={}
        for i=1,32,4 do
            local a,b,c,d=r:byte(i,i+3)
            if not (digits[a] and digits[b] and digits[c] and digits[d]) then return end
            out[#out+1]=((digits[a]*64+digits[b])*64+digits[c])*64+digits[d]
        end
        if extra then
            local band=extra.runs[floor((index-1)/atlas.groups)]
            local near,indexIn
            local stride=4*extra.n
            if band then for j=1,#band,2 do
                local offset=(index-band[j])*stride
                if offset<0 then break end
                if offset+stride<=#band[j+1] then near,indexIn=band[j+1],offset+1;break end
            end end
            for j=0,2*extra.n-1 do
                local v=extra.cap
                if near then
                    local a,b=near:byte(indexIn+2*j,indexIn+2*j+1)
                    if not(digits[a] and digits[b]) then return end
                    v=digits[a]*64+digits[b]
                end
                out[#out+1]=v*extra.quantum
            end
        end
        return out
    end
    if atlas and group==atlas.component then
        -- Enable extra lower bounds only near the signed mesa approaches. They
        -- never add a walk edge or modify the scheduling/expansion limits.
        local e=atlas.extra
        if e and abs(sx-e.centerX)<=e.radius and abs(sy-e.centerY)<=e.radius then extra=e end
        local function include(x,y)
            if component(D,x,y)~=group then atlas=nil;return end
            local r=rangeAt(region(x,y))
            if not r then atlas=nil;return end
            if perGoal then perGoal[#perGoal+1]=r;return end
            for i=1,#r,2 do
                destinations[i]=destinations[i] and math.min(destinations[i],r[i]) or r[i]
                destinations[i+1]=destinations[i+1] and math.max(destinations[i+1],r[i+1]) or r[i+1]
            end
        end
        if goals then for _,g in ipairs(goals) do
            include(g[1],g[2]);if not atlas then break end
        end
        else include(tx,ty) end
    else atlas=nil end
    local function intervalBound(a,b)
        local best=0
        if a and b then for i=1,#b,2 do
            best=math.max(best,b[i]-a[i+1],a[i]-b[i+1])
        end end
        return best*1000
    end
    local function lowerBound(x,y)
        if not atlas then return 0 end
        local k=region(x,y)
        if regionScores[k] then return regionScores[k] end
        local r=rangeAt(k)
        -- Distances were computed with no greater costs; interval
        -- separation cannot exceed the true cost to any accepted goal.
        local bound
        if perGoal then
            bound={}
            for i=1,#perGoal do bound[i]=intervalBound(r,perGoal[i]) end
        else bound=intervalBound(r,destinations) end
        regionScores[k]=bound
        return bound
    end
    -- A wide box between a few alternate destinations can have a zero
    -- lower bound even when every actual destination is far away. For
    -- small goal sets use the nearest actual cell in the relaxed grid.
    -- Keep the constant-work bounding box for large search sets.
    local max,min=math.max,math.min
    local function octile(X,Y)
        if contours and not (gate and gate[4]) then return UNIT*sqrt(X*X+Y*Y) end
        return UNIT*max(X,Y)+(DIAG-UNIT)*min(X,Y)
    end
    local crossed=gate and {}
    local entryX,entryY,remainingAfter,entryIntervals,entryBounds
    if gate then
        entryX,entryY=unpackKey(gate[1])
        local exitX,exitY=unpackKey(gate[2])
        local remaining
        if goals then
            remaining=math.huge
            local bounds=atlas and lowerBound(exitX,exitY)
            for i,g in ipairs(goals) do
                local v=octile(abs(g[1]-exitX),abs(g[2]-exitY))
                if bounds then v=max(v,perGoal and bounds[i] or bounds) end
                remaining=min(remaining,v)
            end
        else
            remaining=max(octile(abs(tx-exitX),abs(ty-exitY)),lowerBound(exitX,exitY))
        end
        remainingAfter=gate[3]+remaining
        if atlas then entryIntervals,entryBounds=rangeAt(region(entryX,entryY)),{} end
    end
    local regional=allowRegional and not (contours or estimateOnly or goals)
        and ordinaryRegionalBound(D,atlas,group,sx,sy,tx,ty,h)
    local function heuristic(x,y,afterGate,baseOnly)
        -- With one admitted cross-partition proof, an exact target in the
        -- other partition must use this gate. Regular and local same-group
        -- edges stay on their original side; Euclidean bounds stay valid
        -- even with those local shortcuts. No global landmark assumption.
        if gate and not afterGate then
            local before=octile(abs(entryX-x),abs(entryY-y))
            if entryBounds then
                local k=region(x,y)
                local v=entryBounds[k]
                if v==nil then v=intervalBound(rangeAt(k),entryIntervals);entryBounds[k]=v end
                before=max(before,v)
            end
            return before+remainingAfter
        end
        local geometric
        if perGoal then
            local bounds=atlas and lowerBound(x,y)
            geometric=math.huge
            for i=1,#goals do
                local dest=goals[i]
                local v=octile(abs(dest[1]-x),abs(dest[2]-y))
                if bounds then v=max(v,bounds[i]) end
                if v<geometric then geometric=v end
            end
            return geometric
        else
            geometric=octile(max(lowX-x,0,x-highX),max(lowY-y,0,y-highY))
        end
        return max(lowerBound(x,y),geometric,not baseOnly and regional and regional(x,y) or 0)
    end
    local source=encode(sx,sy)
    local g,parents,heap,queued={[source]=0},{},{},{}
    local function better(f,c,b)
        return f<b[3] or (f==b[3] and (regional and c<b[2] or not regional and c>b[2]))
    end
    local function push(k,c,f)
        -- Each queued cell has one heap row. Improving a tentative route
        -- decreases its key in place rather than keeping stale entries
        -- that later consume the frame and visit budgets.
        local i=queued[k] or #heap+1
        local entry=heap[i]
        if entry then
            -- Pathmax inherited from a different parent may increase f despite
            -- a lower g. Keep the smaller lower bound so this remains a real
            -- decrease-key (never raise a queued priority without sinking).
            if regional then f=math.min(f,entry[3]) end
            entry[2],entry[3]=c,f
        else entry={k,c,f} end
        while i>1 do
            local p=floor(i/2)
            local parent=heap[p]
            if not better(f,c,parent) then break end
            heap[i]=parent;queued[parent[1]]=i;i=p
        end
        heap[i]=entry;queued[k]=i
    end
    local function pop()
        local first,last=heap[1],table.remove(heap)
        queued[first[1]]=nil
        if #heap>0 then
            local i=1
            while i*2<=#heap do
                local ch=i*2
                if heap[ch+1] and better(heap[ch+1][3],heap[ch+1][2],heap[ch]) then ch=ch+1 end
                local child=heap[ch]
                if not better(child[3],child[2],last) then break end
                heap[i]=child;queued[child[1]]=i;i=ch
            end
            heap[i]=last;queued[last[1]]=i
        end
        return first
    end
    local initial=heuristic(sx,sy,nil,true)
    -- A long route in a proven connected component can need more search.
    -- Keep the original frame budget, and never extend a speculative search.
    if limit==KNOWN_CONNECTED_VISITS and initial/UNIT*TILE/D.cells>=3000 then
        limit=DISTANT_CONNECTED_VISITS
    end
    if visitCap then limit=math.min(limit,visitCap) end
    push(source,0,regional and math.max(initial,regional(sx,sy)) or initial)
    local done,cancelled,visits,baseSearch
    visits=0
    local function finish(a,b,c,d)
        done=true
        if not cancelled then callback(a,b,c,d) end
    end
    local function tick()
        if done or cancelled then return end
        if onWork then onWork() end
        local start=call(debugprofilestop)
        for i=1,180 do
            if i%24==0 and finite(start) then
                local now=call(debugprofilestop)
                if finite(now) and now-start>1.5 then break end
            end
            -- If no dry detour exists, do not restore a straight bearing
            -- just because the XY chord misses terrain and guard boundaries.
            if #heap==0 then return finish(nil,avoided and "hostile_settlement" or "unreachable") end
            -- Fine contours are a local optimization, never a reason to lose
            -- a valid long signed route. Fall back to original ALT on a
            -- bounded unsuccessful local search, preserving cancellation.
            -- Dropping an essential bridge cannot answer this request.
            -- Continue the same search within the existing overall cap.
            if contours and not needsBridge and visits>=18000 then
                done=true
                baseSearch=search(D,sx,sy,tx,ty,callback,estimateOnly,goals,onWork,true)
                return
            end
            if visits>=limit then return finish(nil,"budget") end
            local row=pop()
            local k,c=row[1],row[2]
            visits=visits+1
            if c==g[k] then
                local winner=cells[k]
                if winner then
                    if estimateOnly then return finish(true,c/UNIT*TILE/D.cells) end
                    local keys,vertexCosts={k},{c}
                    local function trace()
                        if done or cancelled then return end
                        if onWork then onWork() end
                        for step=1,512 do
                            local prev=parents[k]
                            if not prev then return finish(keys,c/UNIT*TILE/D.cells,winner,vertexCosts) end
                            local outline=via and via[k]
                            if outline then for i=#outline,1,-1 do
                                local v=outline[i]
                                keys[#keys+1]=v;vertexCosts[#keys]=g[prev]+v[3]
                            end end
                            keys[#keys+1]=prev;vertexCosts[#keys]=g[prev];k=prev
                        end
                        C_Timer.After(0,trace)
                    end
                    return trace()
                end
                local x,y=unpackKey(k)
                local mask=bits(D,x,y)
                local links=mask and allowedLinks[mask]
                if links and h then
                    local tileX,tileY=floor(x/D.cells),floor(y/D.cells)
                    if tileX~=lastTileX or tileY~=lastTileY then
                        lastTileX,lastTileY=tileX,tileY
                        rows=h.buckets[bucket(D.tx+tileX,D.ty+tileY)]
                    end
                end
                if links then for slot=1,#links do
                    local d=links[slot]
                    local X,Y=x+dx[d],y+dy[d]
                    local nextKey,v=encode(X,Y),c+costs[d]
                    local old=g[nextKey]
                    -- Reject already dominated relaxations before reading
                    -- the terrain tile; improving moves still check it.
                    if (old==nil or v<old) and walkCell(D,X,Y) then
                        local safe=true
                        if rows then
                            local wx,wy=cellCenter(D,x,y)
                            local u,v=cellCenter(D,X,Y)
                            safe=not intersects(rows,wx,wy,u,v)
                        end
                        if not safe then avoided=true end
                        if safe then
                            g[nextKey]=v
                            if not estimateOnly then parents[nextKey]=k;if via then via[nextKey]=nil end end
                            local afterGate=crossed and crossed[k]
                            if afterGate then crossed[nextKey]=true end
                            local bound=v+heuristic(X,Y,afterGate)
                            if regional then bound=math.max(bound,row[3]) end
                            push(nextKey,v,bound)
                        end
                    end
                end end
                if contours and contours[k] then for _,edge in ipairs(contours[k]) do
                    local dest,v=edge[1],c+edge[2]
                    if not g[dest] or v<g[dest] then
                        g[dest]=v
                        if via then parents[dest],via[dest]=k,edge[3] end
                        local X,Y=unpackKey(dest)
                        local afterGate=gate and (dest==gate[2] or dest~=gate[1] and crossed[k])
                        if crossed then crossed[dest]=afterGate or nil end
                        push(dest,v,v+heuristic(X,Y,afterGate))
                    end
                end end
            end
        end
        C_Timer.After(0,tick)
    end
    C_Timer.After(0,tick)
    return function()cancelled=true;if baseSearch then baseSearch() end end
end
local verified=setmetatable({},{__mode="k"})
local api={version=2,minor=7,progressCallbacks=true,exactSingleGoal=true,GetFactionContext=playerSide,NavVersion=function()return "NQTDB-dry-multiworld-faction-1" end}
function api.EstimateWalks(_,from,targets,callback,onWork)
    local D=data(from)
    local sx,sy,usingWitness,connectorYards=transform(D,from,true,true)
    if not sx then return nil,"offmesh" end
    local h=factionHazards(D.world)
    if not approachSafe(D,h,from,sx,sy) then return nil,"hostile_settlement" end
    local now=call(GetTime)
    if finite(now) then verified[from]={sx,sy,now,D,usingWitness~=nil} end
    local result,estimated,i,stop,cancel={},{},0,nil,nil
    local stride=D.ny*D.cells
    local function nextGoal()
        if stop then return end
        if onWork then onWork() end
        i=i+1
        local target=targets[i]
        if not target then callback(result);return end
        local x,y=transform(D,target,false)
        if not x or not approachSafe(D,h,target,x,y) then result[i]=false;C_Timer.After(0,nextGoal);return end
        local cell=x*stride+y
        local prior=estimated[cell]
        if prior~=nil then result[i]=prior;C_Timer.After(0,nextGoal);return end
        local ok,contours
        if not cutSeparated(D,sx,sy,x,y) then ok,contours=exactConnection(D,sx,sy,x,y) end
        if not ok then
            result[i],estimated[cell]=false,false
            C_Timer.After(0,nextGoal);return
        end
        cancel=search(D,sx,sy,x,y,function(keys,yards)
            if not keys and yards=="budget" then callback(nil,"budget");return end
            local cost=keys and (yards+(connectorYards or 0)) or false
            result[i],estimated[cell]=cost,cost
            C_Timer.After(0,nextGoal)
        end,true,nil,onWork,nil,contours)
    end
    C_Timer.After(0,nextGoal)
    return function()stop=true;if cancel then cancel()end end
end
local function mapCandidates(from,to)
    local out,seen={},{}
    local function add(map)
        if finite(map) and map>0 and not seen[map] then seen[map]=true;out[#out+1]=map end
    end
    add(from.map);add(to.map)
    -- Walk known map ancestors only. Never project through another continent.
    for _,p in ipairs({from,to}) do
        local map=p.map
        for _=1,5 do
            local info=call(C_Map.GetMapInfo,map)
            if not info or issecretvalue and issecretvalue(info) or type(info)~="table" then break end
            local up=info.parentMapID
            if not finite(up) or up<=0 or up==map then break end
            add(up);map=up
        end
    end
    return out
end
local function projectOut(world,x,y,hint,strictBlank,reportZero)
    local map,p,blank
    if strictBlank then
        local ok
        ok,map,p=pcall(C_Map.GetMapPosFromWorldPos,world,CreateVector2D(x,y),hint)
        if not ok or issecretvalue and (issecretvalue(map) or issecretvalue(p)) then return nil,true,false end
        blank=(map==nil or hint and map==hint) and p==nil
    else
        map,p=call(C_Map.GetMapPosFromWorldPos,world,CreateVector2D(x,y),hint)
    end
    if not finite(map) or map<1 or not p or issecretvalue and issecretvalue(p) then
        return nil,true,blank -- The chart did not produce readable coordinates.
    end
    -- A client may ignore a projection hint. Handle that result only through
    -- the native-chart path below, which verifies the chart is outdoors.
    if hint and map~=hint then return end
    local u,v=call(p.GetXY,p)
    if not(finite(u) and finite(v) and u>=0 and u<=1 and v>=0 and v<=1) then return end
    local result={map=map,x=u,y=v}
    local w,rx,ry=project(result)
    if w==world and (rx-x)^2+(ry-y)^2<=1 then return result end
    -- Only the exact City origin adds this sentinel observation. Keep
    -- the ordinary pending/missing meanings for every existing caller.
    if reportZero and strictBlank and hint==map and u==0 and v==0 then return nil,w==nil,false,true end
    if w==nil then return nil,true end -- Forward transform is not ready either.
end
-- A restored chart coordinate does not establish a dry or reachable endpoint.
-- Only allow the same supported packed ordinary endpoint/guard checks.
function AT.IsBundledColdOutdoorPin(point,world)
    if geometryEvidenceBuild()~="71139" or not finite(world) or world~=0 and world~=1 then return false end
    local D=data(point)
    if not D or D.world~=world or D.navigationBuild~=71139 or not D.endpointFlags2
        or call(IsIndoors)~=false or call(IsInInstance)~=false then return false end
    local X,Y=transform(D,point,false)
    local h=factionHazards(world)
    return X~=nil and Y~=nil and component(D,X,Y)~=nil and h~=nil and approachSafe(D,h,point,X,Y)
end

local function startCell(from)
    local D=data(from)
    local sx,sy,witness=transform(D,from,true,true)
    local now=call(GetTime)
    local previous=verified[from]
    if D and not sx and previous and not previous[5] and previous[4]==D and finite(now) and now-previous[3]>=0 and now-previous[3]<=35 then
        sx,sy=previous[1],previous[2]
    end
    verified[from]=nil
    return D,sx,sy,witness
end
-- Only a real direct stock Zone pin can sponsor missing intermediate
-- coordinate projections. The two native endpoint anchors still have
-- to be readable; pre-existing overview and special-floor routes are
-- separate. This cannot authorize a terrain edge or arrival.
local function directProjectionOwner(D,from,to)
    local maps,character,db=C_Map,AT.char,AT.db
    if not maps or type(character)~="table" or not db or db.enabled==false or db.showQuestRoute==false
        or type(AT.ProjectExactColdWalkChart)~="function" or not (D.world==0 or D.world==1)
        or D.navigationBuild~=71139 or geometryEvidenceBuild()~="71139" then return end
    local function clean(v) return not issecretvalue or not issecretvalue(v) end
    if not clean(character) then return end
    local fwd,inv,meta,stock,position=maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,maps.GetMapInfo,
        maps.GetUserWaypoint,maps.GetPlayerMapPosition
    local best,isCity,hasPin,body=maps.GetBestMapForUnit,maps.IsCityMap,maps.HasUserWaypoint,UnitPosition
    local side=playerSide()
    if side~=1 and side~=2 then return end
    local root=D.world==0 and 1415 or 1414
    local types=Enum and Enum.UIMapType
    local function typed(map,kind,parent)
        local row=call(meta,map)
        if not clean(row) or type(row)~="table" then return false end
        local m,t,p=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
        return finite(m) and m==map and finite(t) and t==kind and finite(p) and p==parent
    end
    local function off(fn,...)
        local v=call(fn,...)
        return clean(v) and v==false
    end
    local function still()
        if not rawequal(C_Map,maps) or not rawequal(AT.char,character) or not rawequal(AT.db,db)
            or db.enabled==false or db.showQuestRoute==false or playerSide()~=side
            or not rawequal(maps.GetWorldPosFromMapPos,fwd) or not rawequal(maps.GetMapPosFromWorldPos,inv)
            or not rawequal(maps.GetMapInfo,meta) or not rawequal(maps.GetUserWaypoint,stock)
            or not rawequal(maps.GetPlayerMapPosition,position) or not rawequal(maps.GetBestMapForUnit,best)
            or not rawequal(maps.IsCityMap,isCity) or not rawequal(maps.HasUserWaypoint,hasPin)
            or not rawequal(UnitPosition,body) or geometryEvidenceBuild()~="71139" then return false end
        local map=call(best,"player")
        local q,kind=call(AT.GetWalkingNavigationID)
        local has=call(hasPin)
        if not (finite(map) and map==from.map and finite(q) and q==-1 and clean(kind) and kind=="waypoint"
            and clean(has) and has==true and off(IsIndoors) and off(IsInInstance)
            and off(IsSwimming) and off(IsFlying) and off(UnitOnTaxi,"player") and off(IsFalling)
            and off(UnitInVehicle,"player") and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)) then return false end
        local p=call(AT.GetNativeUserWaypoint)
        return clean(p) and type(p)=="table" and finite(p.map) and finite(p.x) and finite(p.y)
            and p.map==to.map and p.x==to.x and p.y==to.y
    end
    local zone=types and types.Zone or 3
    local function roundtrip(point)
        local w,x,y=project(point)
        if w~=D.world then return end
        local id,v=call(inv,w,CreateVector2D(x,y),point.map)
        if not finite(id) or id~=point.map or not clean(v) or not v then return end
        local u,b=call(v.GetXY,v)
        if not (finite(u) and finite(b) and u>=0 and u<=1 and b>=0 and b<=1
                and abs(u-point.x)<=1e-7 and abs(b-point.y)<=1e-7) then return end
        local W,X,Y=project({map=id,x=u,y=b})
        if W==w and (X-x)^2+(Y-y)^2<=.10^2 then return x,y end
    end
    local function verify()
        if not still() or not typed(root,types and types.Continent or 2,947)
            or not typed(from.map,zone,root) or not typed(to.map,zone,root)
            or not off(isCity,from.map) or not off(isCity,to.map) then return false end
        local X,Y=roundtrip(from)
        if not X or not roundtrip(to) or call(AT.IsBundledColdOutdoorPin,to,D.world)~=true then return false end
        local pos=call(position,from.map,"player")
        if not clean(pos) or not pos then return false end
        local a,b=call(pos.GetXY,pos)
        if not finite(a) or not finite(b) or a<0 or a>1 or b<0 or b>1 then return false end
        local live={map=from.map,x=a,y=b}
        local w,x,y=project(live)
        local wx,wy,z,world=call(body,"player")
        return w==D.world and finite(world) and world==w and finite(wx) and finite(wy) and finite(z)
            and (X-x)^2+(Y-y)^2<=18^2 and (wx-x)^2+(wy-y)^2<=.10^2
            and call(AT.IsRecoveredWaypointOriginGround,live,w,x,y,z)==true and still()
    end
    if not verify() then return end
    if from.map==to.map then return verify end
    -- A continent can carry already searched coordinates, not choose a
    -- destination or grant a floor. Both endpoint positions must have a
    -- fresh, correctly typed, independent native parent inverse.
    local function parentAnchor(point)
        local w,x,y=project(point)
        if w~=D.world then return false end
        local id,v=call(inv,w,CreateVector2D(x,y),root)
        if not finite(id) or id~=root or not clean(v) or not v then return false end
        local u,b=call(v.GetXY,v)
        if not (finite(u) and finite(b) and u>=0 and u<=1 and b>=0 and b<=1
            and (u~=0 or b~=0)) then return false end
        local W,X,Y=project({map=root,x=u,y=b})
        return W==w and (X-x)^2+(Y-y)^2<=.10^2
    end
    local function verifyParent()
        return typed(root,types and types.Continent or 2,947)
            and parentAnchor(from) and parentAnchor(to) and still()
    end
    return verify,verifyParent,root
end

local function beginPath(D,sx,sy,tx,ty,from,targets,callback,goals,onWork,verifiedContours,compress,witnessOrigin,visitCap,ordinaryOnly,allowRegional,coldWaypoint,directPin)
    -- The origin proof belongs to this request, not future player movement or a later objective.
    local witness
    if witnessOrigin then
        local ax,ay,r=q1Origin(D,from,true)
        if r~=witnessOrigin or ax~=sx or ay~=sy then callback(nil,"offmesh");return function()end end
        witness=r
    end
    local stopped
    local cancel=search(D,sx,sy,tx,ty,function(keys,yards,winner,vertexCosts)
        if not keys then callback(nil,yards);return end
        local to=targets[winner]
        local points,cumulativeYards={},{}
        local W=D.ny*D.cells
        local i=#keys
        local candidates=mapCandidates(from,to)
        local lastHint=candidates[1]
        local attempts,totalRetries=0,0
        local projectionWorld=D.world
        local coldCaches=coldWaypoint and {} or nil
        local directCache,decision,originalProjectionOwner
        local parentProof,parentChart,parentDecision,usedParent
        local directAllowed=directPin and not coldWaypoint
        local cityPin=directAllowed and from.coldCapitalSource==true
            and from.map==to.map and from.map>=1453 and from.map<=1458
        local cityX,cityY
        if cityPin then
            local world,x,y=project(from)
            if world==projectionWorld then cityX,cityY=x,y end
        end
        local function projectKnown(x,y,hint)
            if not coldCaches or not hint then
                return projectOut(projectionWorld,x,y,hint,directAllowed,cityPin and hint==from.map)
            end
            local vector=CreateVector2D(x,y)
            local ok,map,p=pcall(C_Map.GetMapPosFromWorldPos,projectionWorld,vector,hint)
            if not ok or issecretvalue and (issecretvalue(map) or issecretvalue(p)) then return end
            if map==nil and p==nil or map==hint and p==nil then
                local state=coldCaches[hint]
                if not state then state={};coldCaches[hint]=state end
                local cold=call(AT.ProjectExactColdWalkChart,projectionWorld,vector,hint,state,true)
                return cold
            end
            if finite(map) and map==hint and p then
                local u,v=call(p.GetXY,p)
                if finite(u) and finite(v) and u>=0 and u<=1 and v>=0 and v<=1 then
                    local out={map=map,x=u,y=v}
                    local world,X,Y=project(out)
                    if world==projectionWorld and (X-x)^2+(Y-y)^2<=1 then return out end
                    if u==0 and v==0 then
                        local state=coldCaches[hint]
                        if not state then state={};coldCaches[hint]=state end
                        return call(AT.ProjectExactColdWalkChart,projectionWorld,vector,hint,state,true)
                    end
                end
            end
        end
        local function projectVertex(x,y,lastHint)
            local point,_,empty,zero=projectKnown(x,y,lastHint)
            -- Keep a signed same-city walk projected on its real chart
            -- when only the actual origin's inverse is blank. Do not
            -- override positive contradictory data or project any other vertex.
            if not point and cityX and lastHint==from.map and (x-cityX)^2+(y-cityY)^2<=.000001^2 then
                if empty==true or zero==true then
                    point=call(AT.GetExactColdCapitalRouteVertex,from,projectionWorld,x,y)
                end
                if not point then
                    -- Do not publish a City solve under a revoked
                    -- originating witness. Existing projection-not-ready
                    -- backoff may observe just this exact vertex later.
                    local function ready()
                        local projected,_,blank,sentinel=projectKnown(x,y,lastHint)
                        return projected~=nil or (blank==true or sentinel==true)
                            and call(AT.GetExactColdCapitalRouteVertex,from,projectionWorld,x,y)~=nil
                    end
                    return nil,lastHint,false,ready
                end
            end
            local allBlank=directAllowed and empty==true
            if not point then
                for _,hint in ipairs(candidates) do
                    if hint~=lastHint then
                        point,_,empty=projectKnown(x,y,hint)
                        if point then return point,hint end
                        allBlank=allBlank and empty==true
                    end
                end
            end
            local mayLoad
            if not point then
                -- A path may pass through an outdoor chart other than
                -- the start, destination or an available parent. Ask
                -- the client for that chart and verify its round trip.
                local native,pending,missing=projectOut(projectionWorld,x,y,nil,directAllowed)
                local info=native and call(C_Map.GetMapInfo,native.map)
                mayLoad=pending or native and (not issecretvalue or not issecretvalue(info)) and info==nil
                if native and (not issecretvalue or not issecretvalue(info)) and type(info)=="table" then
                    local kind=info.mapType
                    if finite(kind) and kind==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) then
                        return native,native.map
                    end
                end
                if allBlank and missing==true then
                    if decision==nil then
                        local authority=type(directPin)=="table" and directPin or nil
                        -- A reverse search uses swapped computational
                        -- endpoints, not swapped native pin ownership.
                        decision,parentProof,parentChart=directProjectionOwner(D,
                            authority and authority.origin or from,authority and authority.goal or to)
                        decision=decision or false
                    end
                    if decision then
                        directCache=directCache or {}
                        local vector=CreateVector2D(x,y)
                        local function on(map,continent)
                            if not directCache[map] then directCache[map]={} end
                            return call(AT.ProjectExactColdWalkChart,projectionWorld,vector,map,directCache[map],continent)
                        end
                        local first=lastHint==to.map and to.map or from.map
                        local second=first==from.map and to.map or from.map
                        local result=on(first,false)
                        if not result and second~=first then result=on(second,false) end
                        if not result and parentProof then
                            if parentDecision==nil then parentDecision=parentProof()==true end
                            if parentDecision then
                                result=on(parentChart,true)
                                if result then usedParent=true end
                            end
                        end
                        if result then originalProjectionOwner=decision;return result,result.map end
                    end
                end
            end
            return point,lastHint,mayLoad
        end
        local function projectBatch()
            if stopped then return end
            if originalProjectionOwner and not originalProjectionOwner()
                or usedParent and not parentProof() then
                callback(nil,"projection",winner);return
            end
            decision=originalProjectionOwner
            parentDecision=usedParent and true or nil
            if onWork then onWork() end
            -- Small batches keep long multi-tile paths from blocking a frame.
            for _=1,48 do
                if i<1 then
                    local rc=witness
                    if rc then
                        local prefix,distances={},{}
                        local w,px,py=project(from);local total=0
                        if w~=D.world then callback(nil,"projection");return end
                        prefix[1],distances[1]=from,0
                        local function add(wx,wy)
                            local dx,dy=wx-px,wy-py
                            if dx*dx+dy*dy<.00001 then return true end
                            local p=projectOut(w,wx,wy,from.map);if not p then return false end
                            total=total+sqrt(dx*dx+dy*dy);prefix[#prefix+1]=p;distances[#distances+1]=total
                            px,py=wx,wy;return true
                        end
                        for _,s in ipairs(rc[7]) do if not add(s[1],s[2]) then callback(nil,"projection");return end end
                        if not add(rc[5],rc[6]) then callback(nil,"projection");return end
                        local anchorWorld,anchorX,anchorY=project(points[1])
                        if anchorWorld~=D.world or (anchorX-rc[5])^2+(anchorY-rc[6])^2>1 then callback(nil,"projection");return end
                        local offset=total
                        for j,p in ipairs(points) do
                            if j>1 then prefix[#prefix+1]=p;distances[#distances+1]=offset+cumulativeYards[j] end
                        end
                        points,cumulativeYards,yards=prefix,distances,yards+offset
                    end
                    if originalProjectionOwner and not originalProjectionOwner()
                        or usedParent and not parentProof() then
                        callback(nil,"projection",winner);return
                    end
                    if originalProjectionOwner and type(directPin)=="table" then
                        -- Reversal copies the route in scheduled batches,
                        -- so the same original evidence must still hold
                        -- after projection, not just when A* finished.
                        directPin.stillCurrent=function()
                            return originalProjectionOwner() and (not usedParent or parentProof())
                        end
                    end
                    callback({waypoints=points,yards=yards,cumulativeYards=cumulativeYards,navVersion=api.NavVersion(),roadAware=false,targetIndex=winner,coldForwardWaypoint=(coldWaypoint or originalProjectionOwner) and true or nil,continentProjectionCarrier=usedParent or nil,measuredFloorOrigin=rc and rc[8]=="measured-floor" and rc or nil})
                    return
                end
                local k=keys[i]
                local nextIndex=i-1
                if (#keys>512 or compress) and i>=3 and type(k)=="number" and type(keys[i-1])=="number" then
                    -- Merge identical directions only, following already validated
                    -- edges. Keep periodic vertices and never skip a turn.
                    local delta=keys[i-1]-k
                    for j=i-2,math.max(1,i-48),-1 do
                        if type(keys[j])~="number" or keys[j]-keys[j+1]~=delta then break end
                        nextIndex=j
                    end
                end
                local x,y
                if type(k)=="table" then x,y=k[1],k[2] else x,y=cellCenter(D,floor(k/W),k%W) end
                local point,hint,mayLoad,coldCapitalReady=projectVertex(x,y,lastHint)
                if coldCapitalReady then
                    callback(nil,"projection",winner,coldCapitalReady)
                    return
                end
                if point then lastHint=hint end
                if not point then
                    -- A later chart may be populating. Preserve the verified
                    -- terrain and prefix while it settles; never paper over
                    -- known invalid/out-of-world charts or retry indefinitely.
                    if mayLoad and attempts<2 and totalRetries<8 then
                        attempts,totalRetries=attempts+1,totalRetries+1
                        C_Timer.After(.12*attempts,projectBatch)
                    else
                        -- Capture only the one interrupted vertex. The
                        -- caller can wait for a real, round-tripping chart
                        -- instead of re-running A* while it is unavailable.
                        local recordedHint=lastHint
                        local function projectionReady()
                            if originalProjectionOwner and not originalProjectionOwner()
                                or usedParent and not parentProof() then return false end
                            decision=originalProjectionOwner
                            parentDecision=usedParent and true or nil
                            return projectVertex(x,y,recordedHint)~=nil
                        end
                        callback(nil,"projection",winner,projectionReady)
                    end
                    return
                end
                attempts=0
                points[#points+1]=point
                -- Projected vertices and exact costs use the same retained
                -- parent indices. A merged straight segment still has
                -- linear progress in the original graph's cost units.
                cumulativeYards[#points]=vertexCosts[i]/UNIT*TILE/D.cells
                i=nextIndex
            end
            C_Timer.After(0,projectBatch)
        end
        projectBatch()
    end,false,goals,onWork,ordinaryOnly,verifiedContours,visitCap,allowRegional)
    return function() stopped=true;cancel() end
end
-- Exact, collision-sampled native leg. Endpoints must remain in their surveyed
-- subcells; never snap a nearby 2D pin, or guess a floor from a different build.
-- Four audited Barrens return legs share precisely the same stationary
-- recipient (Thork #3429), factions, exact coordinates and native build
-- for #871, #872 and #5041. Match both the signed origin and destination rather
-- than making every route to the same named NPC available by proximity.
local thorkReturnAlternates = {
    [871] = {quest=872, [-49.6]=-2879.1, [-222.1]=-2996.3},
    [872] = {quest=871, [-44.5]=-3397.8, [-22.9]=-3145.1},
}
local function acceptsSurveyReturn(leg,quest,fromMap)
    local primary=leg.returnQuest
    if quest==primary then return true end
    -- The collected manuscript and all chapters have the same Barnil receiver.
    -- Only these two signed dry Chapter III approaches are shared here.
    if primary==341 and fromMap==1434 and (quest==338 or quest==339 or quest==340 or quest==342) then
        local from,to=leg[1],leg[2]
        return to[4]==-11612.3 and to[5]==-54.8 and
            ((from[4]==-11621 and from[5]==684.1) or (from[4]==-12036.8 and from[5]==-737.1))
    end
    -- Share this surveyed outdoor approach only with exact ready turn-ins.
    -- The active dungeon objective does not qualify.
    if primary==3362 and fromMap==1446 and (quest==4504 or quest==2865 or (quest==2864 and playerSide()==2)) then
        local from,to=leg[1],leg[2]
        return from[4]==-8979.7 and from[5]==-2152.1 and to[4]==-7108.3 and to[5]==-3775.2
    end
    -- #3380 is a verified Horde-only breadcrumb to the same ready POI.
    if primary==3161 and fromMap==1446 and (quest==3444 or (quest==3380 and playerSide()==2)) then
        local from,to=leg[1],leg[2]
        -- Six signed walks end at Marvon's separate observed reward stand.
        if to[4]==-7989.2 and to[5]==-3858.9 then
            local x,y=from[4],from[5]
            return x==-8910.4 and y==-3472.3 or x==-8875.8 and y==-3310.3
                or x==-8843 and y==-3467.5 or x==-8840.6 and y==-3360.5
                or x==-8827.2 and y==-3424.6 or x==-8730 and y==-3194.2
        end
        if to[4]~=-7988.700000000001 or to[5]~=-3858.4997352218884 then return false end
        local x,y=from[4],from[5]
        return x==-8910.4 and y==-3472.3 or x==-8875.8 and y==-3310.3
            or x==-8843 and y==-3467.5 or x==-8840.6 and y==-3360.5
    end
    if primary==95156 and fromMap==2548 and (quest==95184 or quest==95912) then
        local from,to=leg[1],leg[2]
        return to[4]==-9041.9 and to[5]==-5101.1 and
            ((from[4]==-8942.2 and from[5]==-4600) or (from[4]==-8871.8 and from[5]==-4575.6))
    end
    if primary==99130 and fromMap==1429 and (quest==47 or quest==99129) then
        local from,to=leg[1],leg[2]
        return from[4]==-10018.4 and from[5]==85.5 and to[4]==-9494.8 and to[5]==69.6
    end
    if primary==96825 and fromMap==1411 and (quest==815 or (quest==96655 and playerSide()==2)) then
        local from,to=leg[1],leg[2]
        return to[4]==310.4 and to[5]==-4669 and
            ((from[4]==88.9 and from[5]==-4487) or (from[4]==112.3 and from[5]==-4483)
                or (from[4]==113.2 and from[5]==-4483.8))
    end
    local origins=thorkReturnAlternates[primary]
    if not origins or fromMap~=1413 or (quest~=origins.quest and quest~=5041 and quest~=906) then return false end
    local from,to=leg[1],leg[2]
    local y=origins[from[4]]
    return y~=nil and y==from[5] and to[4]==-471.5 and to[5]==-2600.3
end
-- Two already surveyed Horde-only outdoor pins end at Selendra's
-- same-build hand-in locations. Expose only the exact ready #7064 quest
-- through those forward-only pins without changing the pin registry.
local function selendraReadyPin(r,from,leg)
    if from.map~=1443 or r.world~=1 or r.side~=2 or r.build~="71139"
        or not leg.pinOnly or not leg.forwardOnly then return false end
    local a,b=leg[1],leg[2]
    return a[4]==-2114.7 and a[5]==2608.5 and b[4]==-1877.3 and b[5]==3020.7
        or a[4]==-1703.8 and a[5]==3107.6 and b[4]==-1873.6 and b[5]==3024.6
end
-- Reuse exactly the two signed Menethil walks that end at Halloran's observed stand.
local function halloranReadyPin(r,from,leg)
    if from.map~=1437 or r.world~=0 or r.side~=1 or r.build~="71139"
        or not leg.pinOnly or not leg.forwardOnly or leg.maps then return false end
    local a,b=leg[1],leg[2]
    return b[4]==-3686.1 and b[5]==-741.7 and
        (a[4]==-3791 and a[5]==-839.2 or a[4]==-3762.3 and a[5]==-852.6)
end
-- The exact Aerie Peak approach legs end at Gilveradin's observed #77 hand-in.
local function sunchaserReadyPin(r,from,leg)
    if from.map~=1425 or r.world~=0 or r.side~=1 or r.build~="71139"
        or not leg.pinOnly or not leg.forwardOnly or leg.maps then return false end
    local a,b=leg[1],leg[2]
    if b[4]~=221.5 or b[5]~=-2602.8 then return false end
    return a[4]==352.2 and a[5]==-2715.3 or a[4]==360.6 and a[5]==-2731.9
        or a[4]==349.4 and a[5]==-2791.2 or a[4]==377.9 and a[5]==-2849.6
        or a[4]==199.4 and a[5]==-2923.7
end
-- These forward, signed pins land on the native Gelkis shard gain point.
-- Admit them only as walks to the current, exact quest objective.
local function gelkisShardPin(r,from,to,leg)
    if r.world~=1 or r.build~="71139" or to.map~=1443 or not leg.pinOnly or not leg.forwardOnly then return false end
    local a,b=leg[1],leg[2]
    if b[4]~=-2114.7 or b[5]~=2608.5 then return false end
    if from.map==1444 then
        return leg.maps and leg.maps[1]==1444 and leg.maps[2]==1443 and a[4]==-2762.8 and a[5]==2620.1
    end
    return from.map==1443 and not leg.maps and (a[4]==-2151.4 and a[5]==2144.7 or a[4]==-1914.6 and a[5]==2280.9)
end
-- Verified outbound Alliance legs from Willem's exact Northshire stand to the
-- seven observed Red Burlap Bandana objective gain points (Forever 71139).
local function willemBandanaPin(r,from,to,leg)
    if from.map~=1429 or to.map~=1429 or r.world~=0 or r.side~=1 or r.build~="71139"
        or not leg.pinOnly or not leg.forwardOnly or leg.maps then return false end
    local a,b=leg[1],leg[2]
    if a[4]~=-8931.1 or a[5]~=-136.1 then return false end
    local x,y=b[4],b[5]
    return (x==-9063.2 and y==-417.8) or (x==-9038.8 and y==-437.1)
        or (x==-9022.7 and y==-307.6) or (x==-9012.3 and y==-295.1)
        or (x==-9000.7 and y==-362.6) or (x==-8999.9 and y==-393.7)
        or (x==-8986.9 and y==-418.6)
end
local exactItemSurveySpecs={
    [94924]={469336,259052,12,2548,1,true}, -- Hunting the Hunters
    [484]={380162,3397,6,1437,1}, -- Young Crocolisk Skins
    [196]={380077,687,10,1434,nil,true}, -- Raptor Mastery Jungle Stalkers
    [587]={381086,3910,15,1434}, -- Up to Snuff
    [97328]={475815,277953,8,1434}, -- Anything of Value
    [7815]={383840,2505,15,1425,2,true}, -- Snapjaws, Mon!
    [7829]={384309,2929,20,1425,2,true}, -- Hunt the Savages
    [7850]={383874,19071,10,1425,2}, -- Dark Vessels
    [3904]={382933,11119,8,1429,1}, -- Milly's Harvest
    [91743]={463359,247839,8,1429,1}, -- Rascally Rodents
    [99127]={479441,286205,7,1429,1}, -- A Net Disaster
    [99143]={479442,286209,6,1429,1}, -- Bottles and Baubles
}
-- Shared quest IDs can have distinct counter-specific terrain proofs.
local exactSurveyVariants={
    [94614]={[468989]={468989,258574,8,2548,1,true},[468990]={468990,258573,8,2548,1,true}},
    [94925]={[469337]={469337,266888,8,2548,1,false}},
    [95986]={[471755]={471755,281052,1,2548,1,false}},
    [94889]={[469303]={469303,256795,8,2548,1,true},[469302]={469302,256797,8,2548,1,true},[469573]={469573,256799,8,2548,1,true}},
    [7862]={[384013]={384013,2645,20,1425,2,true},[384015]={384015,2647,20,1425,2,true}},
    [3161]={[382197]={382197,8443,30,1446}},
    [95507]={[470747]={470747,269719,8,1413,2}},
    [261]={[381330]={381330,11561,30,2652,1,true}},
    [3123]={[381982]={381982,9594,10,1425,2}},
    [94678]={[469074]={469074,255770,8,2548,1,true},[469075]={469075,255772,8,2548,1,true}},
    [94877]={[469290]={469290,256952,8,2548,1,true}},
    [813]={[380953]={380953,4886,4,1411,2}},
    [835]={[380645]={380645,3118,8,1411,2,true}},
    [837]={[380987]={380987,3111,4,1411,2,true}},
    [97282]={[475722]={475722,277665,5,1411,2}},
    [4504]={[383126]={383126,11834,12,1449}},
    [3362]={[382383]={382383,5490,8,1446,nil,true}},
    [5863]={[383579]={383579,5474,10,1446,nil,true},[383580]={383580,5472,10,1446,nil,true}},
    [8366]={[383490]={383490,7855,10,1446,nil,true}},
    [3124]={[381834]={381834,9595,10,1444,2}},
    [3125]={[382211]={382211,9596,8,1444,2}},
    [3128]={[382281]={382281,9589,6,1444,2}},
    [95261]={[470197]={470197,268632,15,2548}},
    [14]={[379978]={379978,122,15,1436,1,true},[379979]={379979,121,5,1436,1,true},[379980]={379980,449,5,1436,1,true}},
    [7828]={[384060]={384060,2926,15,1425,2,true},[384061]={384061,2925,15,1425,2,true}},
    [7844]={[383891]={383891,4466,30,1425,2,true},[383892]={383892,4467,15,1425,2,true}},
}
local function exactSurveySpec(q,goal)
    local variants=exactSurveyVariants[q]
    if variants then return variants[goal] end
    return exactItemSurveySpecs[q]
end
local function exactItemPending(expectedQuest,goal,item,required,requireRemaining,monster)
    local quest,source=call(AT.GetWalkingNavigationID)
    if not finite(quest) or quest~=expectedQuest or issecretvalue and issecretvalue(source)
        or (source~="selected" and source~="hud" and source~="watched" and source~="order" and source~="nearby") then return false end
    local ready=call(AT.IsQuestTurnInNavigation,quest)
    local held=call(C_QuestLog and C_QuestLog.IsOnQuest,quest)
    if issecretvalue and (issecretvalue(ready) or issecretvalue(held)) or ready~=false or held~=true then return false end
    local rows=call(C_QuestLog.GetQuestObjectives,quest)
    if issecretvalue and issecretvalue(rows) or type(rows)~="table" or #rows>32 then return false end
    local found=false
    for _,o in ipairs(rows) do
        if issecretvalue and issecretvalue(o) or type(o)~="table" then return false end
        if finite(o.objectiveID) and o.objectiveID==goal then
            local objectiveID=o.itemID
            if monster then objectiveID=o.npcID end
            if found or issecretvalue and (issecretvalue(o.type) or issecretvalue(o.finished))
                or o.type~=(monster and "monster" or "item") or o.finished~=false or not finite(objectiveID) or objectiveID~=item
                or not finite(o.numRequired) or o.numRequired~=required
                or requireRemaining and (not finite(o.numFulfilled) or o.numFulfilled<0 or o.numFulfilled>=required) then return false end
            found=true
        end
    end
    return found
end
function AT.IsQuestSurveyPhaseCurrent(path)
    local phase=path.questSurveyPhase
    if phase~="northshire-bandana" and phase~="gelkis-shard" and phase~="ungoro-soil" and phase~="lost-grog" and phase~="barrens-fungal-spores" and phase~="exact-item-survey" and phase~="exact-objective-survey" then return false end
    local build=geometryEvidenceBuild()
    local indoors,instance=call(IsIndoors),call(IsInInstance)
    if (issecretvalue and (issecretvalue(build) or issecretvalue(indoors) or issecretvalue(instance)))
        or build~="71139" or indoors~=false or instance~=false then return false end
    local side=playerSide()
    if phase=="exact-item-survey" or phase=="exact-objective-survey" then
        local quest=path.questSurveyItemQuest
        local spec=exactSurveySpec(quest,path.questSurveyItemGoal)
        if not (spec~=nil and side~=0 and side==path.questSurveySide and (not spec[5] or spec[5]==side)
            and exactItemPending(quest,spec[1],spec[2],spec[3],true,spec[6])) then return false end
        local goal=path.questSurveyNativeGoal
        if goal then
            local x,y=call(C_QuestLog.GetNextWaypointForMap,quest,goal.map)
            return finite(x) and finite(y) and abs(x-goal.x)<1e-7 and abs(y-goal.y)<1e-7
        end
        return true
    end
    if phase=="barrens-fungal-spores" then
        return side==2 and side==path.questSurveySide and exactItemPending(848,380742,5012,4,true)
    end
    if phase=="lost-grog" then
        return side~=0 and side==path.questSurveySide and exactItemPending(580,380447,3900,12,true)
    end
    if phase=="ungoro-soil" then
        if side~=path.questSurveySide or side~=1 and side~=2 then return false end
        return exactItemPending(side==1 and 3764 or 3761,side==1 and 380640 or 380578,11018,20,true)
    end
    if phase=="gelkis-shard" then
        return side~=0 and side==path.questSurveySide and exactItemPending(96010,471807,255657,1)
    end
    return side==1 and exactItemPending(18,381191,752,12,true)
end

-- Signed 71139 first fine centers from the Hinterlands collision audit.
-- Resume native pins without growing the accepted origin tolerance.
local coldFineRestarts
local function hinterlandsFineRestart(i,j,I,J)
    if not coldFineRestarts then
        coldFineRestarts={
            ["10157:8170:10165:8170"]={{10157,8170,138.99894714355469,44.791666666667879,-4094.791666666667879},{10165,8170,132.84501647949219,43.781094527363187,-4111.442786069651447},{{44.791666666667879,-4096.875000000000000},{44.791666666667879,-4098.958333333332121},{44.791666666667879,-4101.041666666667879},{44.791666666667879,-4103.125000000000000},{44.791666666667879,-4105.208333333332121},{44.791666666667879,-4107.291666666667879},{44.791666666667879,-4109.375000000000000},{44.791666666667879,-4111.458333333332121}},{},pinOnly=true,forwardOnly=true},
            ["10165:8170:10157:8170"]={{10165,8170,132.84501647949219,44.791666666667879,-4111.458333333332121},{10157,8170,138.99894714355469,43.781094527363187,-4095.522388059701370},{{44.791666666667879,-4109.375000000000000},{44.791666666667879,-4107.291666666667879},{44.791666666667879,-4105.208333333332121},{44.791666666667879,-4103.125000000000000},{44.791666666667879,-4101.041666666667879},{44.791666666667879,-4098.958333333332121},{44.791666666667879,-4096.875000000000000},{44.791666666667879,-4094.791666666667879}},{},pinOnly=true,forwardOnly=true},
            ["9989:7991:9978:7991"]={{9989,7991,151.60578918457031,417.708333333332121,-3744.791666666667879},{9978,7991,133.20166015625000,417.910447761194064,-3721.393034825870927},{{415.625000000000000,-3742.708333333332121},{413.541666666667879,-3742.708333333332121},{411.458333333332121,-3740.625000000000000},{411.458333333332121,-3738.541666666667879},{411.458333333332121,-3736.458333333332121},{411.458333333332121,-3734.375000000000000},{413.541666666667879,-3732.291666666667879},{413.541666666667879,-3730.208333333332121},{415.625000000000000,-3728.125000000000000},{415.625000000000000,-3726.041666666667879},{415.625000000000000,-3723.958333333332121},{417.708333333332121,-3721.875000000000000}},{},pinOnly=true,forwardOnly=true},
            ["9978:7991:9989:7991"]={{9978,7991,133.20166015625000,417.708333333332121,-3721.875000000000000},{9989,7991,151.60578918457031,417.910447761194064,-3745.273631840796043},{{417.708333333332121,-3723.958333333332121},{417.708333333332121,-3726.041666666667879},{417.708333333332121,-3728.125000000000000},{415.625000000000000,-3730.208333333332121},{413.541666666667879,-3732.291666666667879},{411.458333333332121,-3734.375000000000000},{411.458333333332121,-3736.458333333332121},{411.458333333332121,-3738.541666666667879},{411.458333333332121,-3740.625000000000000},{413.541666666667879,-3742.708333333332121},{415.625000000000000,-3742.708333333332121},{417.708333333332121,-3744.791666666667879}},{},pinOnly=true,forwardOnly=true},
            ["9947:7895:9943:7907"]={{9947,7895,130.77319335937500,617.708333333332121,-3657.291666666667879},{9943,7907,115.13195800781250,593.034825870646728,-3649.751243781094672},{{615.625000000000000,-3657.291666666667879},{613.541666666667879,-3657.291666666667879},{611.458333333332121,-3657.291666666667879},{609.375000000000000,-3655.208333333332121},{607.291666666667879,-3655.208333333332121},{605.208333333332121,-3653.125000000000000},{605.208333333332121,-3651.041666666667879},{603.125000000000000,-3648.958333333332121},{601.041666666667879,-3648.958333333332121},{598.958333333332121,-3648.958333333332121},{596.875000000000000,-3648.958333333332121},{594.791666666667879,-3648.958333333332121},{592.708333333332121,-3648.958333333332121}},{},pinOnly=true,forwardOnly=true},
            ["9943:7907:9947:7895"]={{9943,7907,115.13195800781250,592.708333333332121,-3648.958333333332121},{9947,7895,130.77319335937500,616.915422885572184,-3657.711442786069711},{{594.791666666667879,-3648.958333333332121},{596.875000000000000,-3648.958333333332121},{598.958333333332121,-3648.958333333332121},{601.041666666667879,-3648.958333333332121},{603.125000000000000,-3648.958333333332121},{605.208333333332121,-3651.041666666667879},{605.208333333332121,-3653.125000000000000},{607.291666666667879,-3655.208333333332121},{609.375000000000000,-3655.208333333332121},{611.458333333332121,-3655.208333333332121},{613.541666666667879,-3655.208333333332121},{615.625000000000000,-3657.291666666667879},{617.708333333332121,-3657.291666666667879}},{},pinOnly=true,forwardOnly=true},
        }
    end
    return coldFineRestarts[i..":"..j..":"..I..":"..J]
end
local stonetalonColdLegs
local function stonetalonFineRestart(i,j,I,J)
    if not stonetalonColdLegs then stonetalonColdLegs={
        ["8725:7972:8732:7957"]={{8725,7972,122.02166748046875,457.29166666666788,-1111.4583333333321},{8732,7957,103.55817413330078,489.55223880597015,-1126.3681592039802},{{459.375,-1111.4583333333321},{461.45833333333212,-1113.5416666666679},{463.54166666666788,-1113.5416666666679},{465.625,-1113.5416666666679},{467.70833333333212,-1113.5416666666679},{469.79166666666788,-1113.5416666666679},{471.875,-1113.5416666666679},{473.95833333333212,-1113.5416666666679},{476.04166666666788,-1115.625},{478.125,-1117.7083333333321},{480.20833333333212,-1119.7916666666679},{482.29166666666788,-1121.875},{484.375,-1123.9583333333321},{486.45833333333212,-1123.9583333333321},{488.54166666666788,-1126.0416666666679}},{},pinOnly=true,forwardOnly=true},
        ["8732:7957:8725:7972"]={{8732,7957,103.55817413330078,488.54166666666788,-1126.0416666666679},{8725,7972,122.02166748046875,457.71144278606965,-1110.4477611940299},{{486.45833333333212,-1123.9583333333321},{484.375,-1123.9583333333321},{482.29166666666788,-1121.875},{480.20833333333212,-1119.7916666666679},{478.125,-1117.7083333333321},{476.04166666666788,-1115.625},{473.95833333333212,-1113.5416666666679},{471.875,-1113.5416666666679},{469.79166666666788,-1113.5416666666679},{467.70833333333212,-1113.5416666666679},{465.625,-1113.5416666666679},{463.54166666666788,-1113.5416666666679},{461.45833333333212,-1113.5416666666679},{459.375,-1111.4583333333321},{457.29166666666788,-1111.4583333333321}},{},pinOnly=true,forwardOnly=true},
    } end
    return stonetalonColdLegs[i..":"..j..":"..I..":"..J]
end
-- Directional first fine centers of the ash9158-0 collision-vetted dry trace.
local dustwallowColdLegs
local function dustwallowFineRestart(i,j,I,J)
    if not dustwallowColdLegs then dustwallowColdLegs={
        ["9309:9745:9298:9729"]={{9309,9745,135.184326171875,-3236.4583333333321,-2328.125},
            {9298,9729,108.91390991210938,-3203.9800995024875,-2304.4776119402986},
            {
            {-3236.4583333333321,-2326.0416666666679},
            {-3236.4583333333321,-2323.9583333333321},
            {-3236.4583333333321,-2321.875},
            {-3238.5416666666679,-2319.7916666666679},
            {-3240.625,-2317.7083333333321},
            {-3242.7083333333321,-2315.625},
            {-3242.7083333333321,-2313.5416666666679},
            {-3242.7083333333321,-2311.4583333333321},
            {-3242.7083333333321,-2309.375},
            {-3244.7916666666679,-2307.2916666666679},
            {-3244.7916666666679,-2305.2083333333321},
            {-3246.875,-2303.125},
            {-3248.9583333333321,-2301.0416666666679},
            {-3251.0416666666679,-2298.9583333333321},
            {-3253.125,-2296.875},
            {-3255.2083333333321,-2294.7916666666679},
            {-3257.2916666666679,-2294.7916666666679},
            {-3259.375,-2294.7916666666679},
            {-3261.4583333333321,-2294.7916666666679},
            {-3261.4583333333321,-2292.7083333333321},
            {-3261.4583333333321,-2290.625},
            {-3261.4583333333321,-2288.5416666666679},
            {-3263.5416666666679,-2286.4583333333321},
            {-3263.5416666666679,-2284.375},
            {-3265.625,-2282.2916666666679},
            {-3265.625,-2280.2083333333321},
            {-3265.625,-2278.125},
            {-3265.625,-2276.0416666666679},
            {-3267.7083333333321,-2273.9583333333321},
            {-3269.7916666666679,-2271.875},
            {-3271.875,-2269.7916666666679},
            {-3273.9583333333321,-2267.7083333333321},
            {-3276.0416666666679,-2265.625},
            {-3278.125,-2263.5416666666679},
            {-3280.2083333333321,-2261.4583333333321},
            {-3282.2916666666679,-2259.375},
            {-3284.375,-2257.2916666666679},
            {-3286.4583333333321,-2255.2083333333321},
            {-3288.5416666666679,-2253.125},
            {-3290.625,-2251.0416666666679},
            {-3292.7083333333321,-2248.9583333333321},
            {-3294.7916666666679,-2248.9583333333321},
            {-3296.875,-2248.9583333333321},
            {-3296.875,-2246.875},
            {-3296.875,-2244.7916666666679},
            {-3298.9583333333321,-2242.7083333333321},
            {-3301.0416666666679,-2240.625},
            {-3303.125,-2238.5416666666679},
            {-3303.125,-2236.4583333333321},
            {-3301.0416666666679,-2236.4583333333321},
            {-3298.9583333333321,-2236.4583333333321},
            {-3298.9583333333321,-2234.375},
            {-3298.9583333333321,-2232.2916666666679},
            {-3298.9583333333321,-2230.2083333333321},
            {-3298.9583333333321,-2228.125},
            {-3298.9583333333321,-2226.0416666666679},
            {-3298.9583333333321,-2223.9583333333321},
            {-3301.0416666666679,-2221.875},
            {-3301.0416666666679,-2219.7916666666679},
            {-3298.9583333333321,-2219.7916666666679},
            {-3296.875,-2217.7083333333321},
            {-3294.7916666666679,-2217.7083333333321},
            {-3292.7083333333321,-2217.7083333333321},
            {-3290.625,-2217.7083333333321},
            {-3288.5416666666679,-2217.7083333333321},
            {-3286.4583333333321,-2217.7083333333321},
            {-3284.375,-2217.7083333333321},
            {-3282.2916666666679,-2217.7083333333321},
            {-3280.2083333333321,-2217.7083333333321},
            {-3278.125,-2217.7083333333321},
            {-3276.0416666666679,-2217.7083333333321},
            {-3273.9583333333321,-2217.7083333333321},
            {-3271.875,-2217.7083333333321},
            {-3269.7916666666679,-2217.7083333333321},
            {-3267.7083333333321,-2217.7083333333321},
            {-3265.625,-2219.7916666666679},
            {-3263.5416666666679,-2221.875},
            {-3261.4583333333321,-2223.9583333333321},
            {-3259.375,-2226.0416666666679},
            {-3257.2916666666679,-2228.125},
            {-3255.2083333333321,-2230.2083333333321},
            {-3253.125,-2232.2916666666679},
            {-3251.0416666666679,-2234.375},
            {-3248.9583333333321,-2236.4583333333321},
            {-3246.875,-2238.5416666666679},
            {-3244.7916666666679,-2240.625},
            {-3242.7083333333321,-2242.7083333333321},
            {-3240.625,-2244.7916666666679},
            {-3238.5416666666679,-2246.875},
            {-3236.4583333333321,-2248.9583333333321},
            {-3234.375,-2248.9583333333321},
            {-3232.2916666666679,-2248.9583333333321},
            {-3230.2083333333321,-2248.9583333333321},
            {-3228.125,-2248.9583333333321},
            {-3226.0416666666679,-2248.9583333333321},
            {-3223.9583333333321,-2248.9583333333321},
            {-3221.875,-2248.9583333333321},
            {-3219.7916666666679,-2248.9583333333321},
            {-3217.7083333333321,-2248.9583333333321},
            {-3215.625,-2248.9583333333321},
            {-3213.5416666666679,-2248.9583333333321},
            {-3211.4583333333321,-2248.9583333333321},
            {-3209.375,-2248.9583333333321},
            {-3207.2916666666679,-2248.9583333333321},
            {-3205.2083333333321,-2248.9583333333321},
            {-3205.2083333333321,-2251.0416666666679},
            {-3205.2083333333321,-2253.125},
            {-3205.2083333333321,-2255.2083333333321},
            {-3205.2083333333321,-2257.2916666666679},
            {-3205.2083333333321,-2259.375},
            {-3205.2083333333321,-2261.4583333333321},
            {-3205.2083333333321,-2263.5416666666679},
            {-3205.2083333333321,-2265.625},
            {-3205.2083333333321,-2267.7083333333321},
            {-3205.2083333333321,-2269.7916666666679},
            {-3205.2083333333321,-2271.875},
            {-3205.2083333333321,-2273.9583333333321},
            {-3205.2083333333321,-2276.0416666666679},
            {-3205.2083333333321,-2278.125},
            {-3205.2083333333321,-2280.2083333333321},
            {-3205.2083333333321,-2282.2916666666679},
            {-3205.2083333333321,-2284.375},
            {-3205.2083333333321,-2286.4583333333321},
            {-3205.2083333333321,-2288.5416666666679},
            {-3205.2083333333321,-2290.625},
            {-3205.2083333333321,-2292.7083333333321},
            {-3205.2083333333321,-2294.7916666666679},
            {-3205.2083333333321,-2296.875},
            {-3205.2083333333321,-2298.9583333333321},
            {-3205.2083333333321,-2301.0416666666679},
            {-3205.2083333333321,-2303.125},
            {-3203.125,-2305.2083333333321}},
            {},pinOnly=true,forwardOnly=true},
        ["9298:9729:9309:9745"]={{9298,9729,108.91390991210938,-3203.125,-2305.2083333333321},
            {9309,9745,135.184326171875,-3235.8208955223881,-2328.3582089552237},
            {
            {-3205.2083333333321,-2303.125},
            {-3205.2083333333321,-2301.0416666666679},
            {-3205.2083333333321,-2298.9583333333321},
            {-3205.2083333333321,-2296.875},
            {-3205.2083333333321,-2294.7916666666679},
            {-3205.2083333333321,-2292.7083333333321},
            {-3205.2083333333321,-2290.625},
            {-3205.2083333333321,-2288.5416666666679},
            {-3205.2083333333321,-2286.4583333333321},
            {-3205.2083333333321,-2284.375},
            {-3205.2083333333321,-2282.2916666666679},
            {-3205.2083333333321,-2280.2083333333321},
            {-3205.2083333333321,-2278.125},
            {-3205.2083333333321,-2276.0416666666679},
            {-3205.2083333333321,-2273.9583333333321},
            {-3205.2083333333321,-2271.875},
            {-3205.2083333333321,-2269.7916666666679},
            {-3205.2083333333321,-2267.7083333333321},
            {-3205.2083333333321,-2265.625},
            {-3205.2083333333321,-2263.5416666666679},
            {-3205.2083333333321,-2261.4583333333321},
            {-3205.2083333333321,-2259.375},
            {-3205.2083333333321,-2257.2916666666679},
            {-3205.2083333333321,-2255.2083333333321},
            {-3205.2083333333321,-2253.125},
            {-3205.2083333333321,-2251.0416666666679},
            {-3205.2083333333321,-2248.9583333333321},
            {-3207.2916666666679,-2248.9583333333321},
            {-3209.375,-2248.9583333333321},
            {-3211.4583333333321,-2248.9583333333321},
            {-3213.5416666666679,-2248.9583333333321},
            {-3215.625,-2248.9583333333321},
            {-3217.7083333333321,-2248.9583333333321},
            {-3219.7916666666679,-2248.9583333333321},
            {-3221.875,-2248.9583333333321},
            {-3223.9583333333321,-2248.9583333333321},
            {-3226.0416666666679,-2248.9583333333321},
            {-3228.125,-2248.9583333333321},
            {-3230.2083333333321,-2248.9583333333321},
            {-3232.2916666666679,-2248.9583333333321},
            {-3234.375,-2248.9583333333321},
            {-3236.4583333333321,-2248.9583333333321},
            {-3238.5416666666679,-2246.875},
            {-3240.625,-2244.7916666666679},
            {-3242.7083333333321,-2242.7083333333321},
            {-3244.7916666666679,-2240.625},
            {-3246.875,-2238.5416666666679},
            {-3248.9583333333321,-2236.4583333333321},
            {-3251.0416666666679,-2234.375},
            {-3253.125,-2232.2916666666679},
            {-3255.2083333333321,-2230.2083333333321},
            {-3257.2916666666679,-2228.125},
            {-3259.375,-2226.0416666666679},
            {-3261.4583333333321,-2223.9583333333321},
            {-3263.5416666666679,-2221.875},
            {-3265.625,-2219.7916666666679},
            {-3267.7083333333321,-2217.7083333333321},
            {-3269.7916666666679,-2217.7083333333321},
            {-3271.875,-2217.7083333333321},
            {-3273.9583333333321,-2217.7083333333321},
            {-3276.0416666666679,-2217.7083333333321},
            {-3278.125,-2217.7083333333321},
            {-3280.2083333333321,-2217.7083333333321},
            {-3282.2916666666679,-2217.7083333333321},
            {-3284.375,-2217.7083333333321},
            {-3286.4583333333321,-2217.7083333333321},
            {-3288.5416666666679,-2217.7083333333321},
            {-3290.625,-2217.7083333333321},
            {-3292.7083333333321,-2217.7083333333321},
            {-3294.7916666666679,-2217.7083333333321},
            {-3296.875,-2217.7083333333321},
            {-3298.9583333333321,-2219.7916666666679},
            {-3301.0416666666679,-2219.7916666666679},
            {-3301.0416666666679,-2221.875},
            {-3298.9583333333321,-2223.9583333333321},
            {-3298.9583333333321,-2226.0416666666679},
            {-3298.9583333333321,-2228.125},
            {-3298.9583333333321,-2230.2083333333321},
            {-3298.9583333333321,-2232.2916666666679},
            {-3298.9583333333321,-2234.375},
            {-3298.9583333333321,-2236.4583333333321},
            {-3301.0416666666679,-2236.4583333333321},
            {-3303.125,-2236.4583333333321},
            {-3303.125,-2238.5416666666679},
            {-3301.0416666666679,-2240.625},
            {-3298.9583333333321,-2242.7083333333321},
            {-3296.875,-2244.7916666666679},
            {-3296.875,-2246.875},
            {-3296.875,-2248.9583333333321},
            {-3294.7916666666679,-2248.9583333333321},
            {-3292.7083333333321,-2248.9583333333321},
            {-3290.625,-2251.0416666666679},
            {-3288.5416666666679,-2253.125},
            {-3286.4583333333321,-2255.2083333333321},
            {-3284.375,-2257.2916666666679},
            {-3282.2916666666679,-2259.375},
            {-3280.2083333333321,-2261.4583333333321},
            {-3278.125,-2263.5416666666679},
            {-3276.0416666666679,-2265.625},
            {-3273.9583333333321,-2267.7083333333321},
            {-3271.875,-2269.7916666666679},
            {-3269.7916666666679,-2271.875},
            {-3267.7083333333321,-2273.9583333333321},
            {-3265.625,-2276.0416666666679},
            {-3265.625,-2278.125},
            {-3265.625,-2280.2083333333321},
            {-3265.625,-2282.2916666666679},
            {-3263.5416666666679,-2284.375},
            {-3263.5416666666679,-2286.4583333333321},
            {-3261.4583333333321,-2288.5416666666679},
            {-3261.4583333333321,-2290.625},
            {-3261.4583333333321,-2292.7083333333321},
            {-3261.4583333333321,-2294.7916666666679},
            {-3259.375,-2294.7916666666679},
            {-3257.2916666666679,-2294.7916666666679},
            {-3255.2083333333321,-2294.7916666666679},
            {-3253.125,-2296.875},
            {-3251.0416666666679,-2298.9583333333321},
            {-3248.9583333333321,-2301.0416666666679},
            {-3246.875,-2303.125},
            {-3246.875,-2305.2083333333321},
            {-3246.875,-2307.2916666666679},
            {-3244.7916666666679,-2309.375},
            {-3244.7916666666679,-2311.4583333333321},
            {-3242.7083333333321,-2313.5416666666679},
            {-3242.7083333333321,-2315.625},
            {-3240.625,-2317.7083333333321},
            {-3240.625,-2319.7916666666679},
            {-3238.5416666666679,-2321.875},
            {-3238.5416666666679,-2323.9583333333321},
            {-3236.4583333333321,-2326.0416666666679},
            {-3236.4583333333321,-2328.125}},
            {},pinOnly=true,forwardOnly=true},
    } end
    return dustwallowColdLegs[i..":"..j..":"..I..":"..J]
end
-- Signed dry pin suffix; deliberately excluded from the ready-quest ledger.
local marshRimNorthbound={{9321,10499,113.19869995117188,-4807.291666666668,-2353.125},{9321,10474,87.5963134765625,-4756.218905472637,-2352.2388059701493},{
  {-4805.208333333332,-2353.125},
  {-4803.125,-2353.125},
  {-4801.041666666668,-2353.125},
  {-4798.958333333332,-2353.125},
  {-4796.875,-2353.125},
  {-4794.791666666668,-2353.125},
  {-4792.708333333332,-2353.125},
  {-4790.625,-2355.208333333332},
  {-4788.541666666668,-2355.208333333332},
  {-4786.458333333332,-2355.208333333332},
  {-4784.375,-2355.208333333332},
  {-4782.291666666668,-2355.208333333332},
  {-4780.208333333332,-2355.208333333332},
  {-4778.125,-2355.208333333332},
  {-4776.041666666668,-2355.208333333332},
  {-4773.958333333332,-2355.208333333332},
  {-4771.875,-2355.208333333332},
  {-4769.791666666668,-2355.208333333332},
  {-4767.708333333332,-2355.208333333332},
  {-4765.625,-2355.208333333332},
  {-4763.541666666668,-2355.208333333332},
  {-4761.458333333332,-2355.208333333332},
  {-4759.375,-2355.208333333332},
  {-4757.291666666668,-2355.208333333332},
  {-4755.208333333332,-2353.125}
 },{
    [152725762]={2,2, 113.21663665771484},
    [152725761]={3,3, 113.21663665771484},
    [152725760]={4,4, 112.94241333007812},
    [152725759]={5,5, 111.87553405761719},
    [152725758]={6,6,110.48234558105469},
    [152725757]={7,7,108.9404296875},
    [152725756]={8,8,106.89431762695312},
    [152742139]={9,9,103.7782974243164},
    [152742138]={10,10,101.6330795288086},
    [152742137]={11,11,99.59554290771484},
    [152742136]={12,12,97.81877899169922}
 },maps={1441,1413},pinOnly=true,forwardOnly=true}
-- Separate native dry witness in the other direction. Do not reverse the
-- northbound fine geometry: the two validated traces differ.
local marshRimSouthbound={{9321,10477,86.28697204589844,-4761.458333333332,-2353.125},{9321,10501,112.66717529296875,-4811.940298507463,-2352.2388059701493},{
  {-4763.541666666668,-2353.125},
  {-4765.625,-2353.125},
  {-4767.708333333332,-2353.125},
  {-4769.791666666668,-2353.125},
  {-4771.875,-2353.125},
  {-4773.958333333332,-2353.125},
  {-4776.041666666668,-2353.125},
  {-4778.125,-2353.125},
  {-4780.208333333332,-2353.125},
  {-4782.291666666668,-2353.125},
  {-4784.375,-2353.125},
  {-4786.458333333332,-2355.208333333332},
  {-4788.541666666668,-2355.208333333332},
  {-4790.625,-2355.208333333332},
  {-4792.708333333332,-2355.208333333332},
  {-4794.791666666668,-2355.208333333332},
  {-4796.875,-2355.208333333332},
  {-4798.958333333332,-2355.208333333332},
  {-4801.041666666668,-2355.208333333332},
  {-4803.125,-2355.208333333332},
  {-4805.208333333332,-2355.208333333332},
  {-4807.291666666668,-2355.208333333332},
  {-4809.375,-2355.208333333332},
  {-4811.458333333332,-2353.125}
 },{
    [152725742]={2,2,86.21267700195312},
    [152725743]={3,3,86.3807373046875},
    [152725744]={4,4,86.89198303222656},
    [152725745]={5,5,87.5586929321289},
    [152725746]={6,6,88.90406036376953},
    [152725747]={7,7,90.67789459228516},
    [152725748]={8,8,92.36624908447266},
    [152725749]={9,9,94.24807739257812},
    [152725750]={10,10,95.58981323242188},
    [152725751]={11,11,97.0919418334961}
 },maps={1413,1441},pinOnly=true,forwardOnly=true}

-- Exact native destination shortlist; applicability is decided by the verified guards below.
local surveyBucketBlob=[[
11371372qr0p50y13161k
11371372qvxog0p0y161c1f1m
11371372qwzl9131c1k1m
11371372rdufa0p0s1f1h
11371372rma1b0u1b
11371372rp2wm0z
11371372rqhgw17
11371372rsll00u1b
11371372rveii0s1h
11371372sa5fn0z17
11371372sl1ct020406
11371372sl1cu080a
11371372sl1cx0103050709
11371372sl1cy0b0c0d0e0f0g0h0j0k0m0n
11371372sle000i0l0o
11371372ssrtc0w11
11371372sv8au151a
11371372swmva0r0x11121j
11371372swmvo0r0x15
11371372swzit0w121a1j
11371372sxc5b1d1e
11371372te6nq090a0f
11371372tejau05060d
11371372tiedp07080e
11371372tiedq0m0n0o0t101418
11371372tlwtk01020b
11371372tm9go0g0h0i0q0t181g
11371372to0no03040c
11371372todat0j0k0l0q10141g
11371372tqu311d1e
11371372tuotr0v1i
11371372tz94q191l
11371372u3tiq0v1i
11371372u7ojt191l
113813825oil30102030405060708090a0b0c0d0e0f0g0h
113813825s0t90f
113813825tffp03
113813825u4pq0607
113813825uhbz0c
113813825utxy0g0h
113813825xag10d
113813825xzq90e
113813825xzrz0405
113813825yp2d0102
1138138262k4c0809
1138138263m1n0a0b
11391392gba6g09
11391392gino207
11391392gmvd6080a
11391392grfn7050708090b
11391392gtw4k040a0c
11391392h9cch0405
11391392hci7s0b0c
11391392nllr306
11391392ntbth06
11391392olslj0102
11391392or1xx03
11391392p6i250102
11391392pjudx03
113d13d2gbaqc111213
113d13d2ge3v6141516
113d13d2gmvxe0v0w0x
113d13d2gn8k70y0z10
113d13d2gr3n70p0q0r
113d13d2gsuuk0s0t0u
113d13d2h9pbs090l
113d13d2hbt640c0o
113d13d2hdkeb0b0n
113d13d2hi4ra0a0m
113d13d2hihen040g
113d13d2hn1qu050h
113d13d2hsbe0010d
113d13d2hso0e070j
113d13d2hso0k060i
113d13d2htdb7020e
113d13d2htpy7030f
113d13d2hv4hs080k
113d13d2jp5cz0102030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0v0w0x0y0z10111213141516
113e13e2ivcxq040809
113e13e2jat4c0307
113e13e2jivw20206
113e13e2khnjg0105
113e13e2mk3hs010203050607
113e13e2mkss20408
113e13e2ml5f309
113h13h26nm5q01
113h13h276kvn01
113l13k2f557t0304
113l13k2fvu2d0102
113l13l2k3j4l0a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t
113l13l2ka7dm0b
113l13l2km5660a
113l13l2kmhqu0c0d
113l13l2kn72w2a
113l13l2kpavm0e0f
113l13l2kxqcz0g
113l13l2kz4uw0i0j
113l13l2l41ws0h
113l13l2l4ehz0l
113l13l2l53sm0k
113l13l2l7kbo0m
113l13l2l8ytm0o0p
113l13l2laq500n
113l13l2lb2sl0q2a
113l13l2lctzr26
113l13l2lexqt0r
113l13l2llm000s0t
113l13l2m715p26
113l13l2mvm89242b2f2h
113l13l2njug41y
113l13l2nl9551s1t
113l13l2nmnls1y242e2f
113l13l2np47p2b
113l13l2nqver1s1t2h
113l13l2o70ph09
113l13l2ocn3r2k
113l13l2ojbbh272c
113l13l2oo8be282e
113l13l2ooxi409
113l13l2ossh41d1m
113l13l2oztaz1m
113l13l2p0ipt1d
113l13l2p0vct1i
113l13l2p2mk71e21
113l13l2p4qep2c2g2k
113l13l2p7w3u2g
113l13l2pbr9n1i20212728
113l13l2pct4l081e
113l13l2pkjay1j20
113l13l2q70ci08
113l13l2qghv21c1k
113l13l2qp9ro1f1z
113l13l2qrqkg23
113l13l2qtu3j1z
113l13l2qujen1j
113l13l2quw1m1f
113l13l2r1wti1o1p
113l13l2r1x3u22
113l13l2r40o005
113l13l2r6h5z1l
113l13l2r6ttb1r
113l13l2r6u3o1c1k
113l13l2r76g71u
113l13l2r7w2l23
113l13l2rbe551q
113l13l2rd5d41o1p
113l13l2rdi031l
113l13l2rj4km22
113l13l2ru07h05
113l13l2rwgtq1v292i
113l13l2ry80e1v
113l13l2rzmm9252d
113l13l2s1dp81n
113l13l2s34wl1q
113l13l2s3hjo1u
113l13l2s58rk0607
113l13l2s6ao51n1r
113l13l2s93v91x25
113l13l2scyxa292d2i
113l13l2smsvm1w
113l13l2sth3n06071w1x
113l13l2t2ym51h
113l13l2t9zcz1314
113l13l2tbqlj0z17
113l13l2tdhup1g
113l13l2tdugb1h
113l13l2tf91t0u0v0w0x0y101213171g2j2l
113l13l2tjtb02j
113l13l2tkv8p10181a
113l13l2tmmfq2l
113l13l2tp2wy0x0y0z1114151618191a1b
113l13l2tpflh1216
113l13l2twgdl0w191b
113l13l2u0bdq0u11
113l13l2u1pzu0v15
113p13p24nqjj0c0d0e0f0g0h0i
113p13p24o36n0a0b
113p13p24y9xa0g
113p13p250qfg0a
113p13p256cpp0d
113p13p2583x30e
113p13p2583xl0c
113p13p2595rn0h
113p13p25bmb40b
113p13p25f4qm0f0i
113p13p261yfd14
113p13p2630cy15
113p13p26a17g16
113p13p26v3ph35
113p13p26w5m711
113p13p2700p11035
113p13p27dpqf1g
113p13p27gvjy32
113p13p27ia4o1415161g1h1i32
113p13p27kqf40w0x0y0z1011
113p13p27l32l1i
113p13p27q0801h
113p13p283cbc0y
113p13p2865gq0x
113p13p28a0jk0w
113p13p28apwx1718191d1e343a
113p13p28c4hr1a1b1c1s1t1w1x24252k2l2q2r2u2v343a
113p13p28excx2i2j
113p13p28gouf1u1v222324252k2l2m2n2s2t
113p13p28hdv12g2h
113p13p28hqlc0z
113p13p28jhpl2e2f
113p13p28juf20v1j1k1l1m1n1o1p
113p13p28juf50102
113p13p28llua1d1e1w1x202122232m2n2o2p2q2r2y
113p13p28n04y30
113p13p28qv7526272e2f2g2h2i2j30
113p13p28r847171a1y1z2y36
113p13p28rxdm18191b1c1u1v1y1z2s2t3339
113p13p28szba1s1t20212o2p2u2v3339
113p13p28y8yt131f36
113p13p2911ua2627
113p13p2911x30102
113p13p29aj8l1m
113p13p29cn3e1l
113p13p29czr228292a2b2c2d3138
113p13p29e1o338
113p13p29gi5n2c2d
113p13p29hwqv2a2b
113p13p29iyob31
113p13p29kpvx2829
113p13p29l2p51f2z
113p13p29lryx2z37
113p13p29m4f41n
113p13p29pzof1337
113p13p29r1en1o
113p13p29v93t1p
113p13p29v94u1j
113p13p29yewi1k
113p13p29zguc0v
113p13p2a1kuq1q1r2w2x
113p13p2a539d1q1r2w2x
113p13p2azaiy0r0s0t0u
113p13p2azn630n0o0p0q
113p13p2bfsf60u
113p13p2bk04z0t
113p13p2bqbq10s
113p13p2bsfj30n
113p13p2bujfj0r
113p13p2bwzut0q
113p13p2c0ux70p
113p13p2c29hv0o
113p13p2cqi2u0j0k0l0m
113p13p2d2sgp03
113p13p2d58ya0j0l
113p13p2d9tb30508
113p13p2dgu540609
113p13p2dl1tm04
113p13p2dp9jh0k0m
113p13p2dy1mq0506070809
113p13p2dye9u0304
113p13p2ecfwk07
113p13w23mik912
113r13r24zom40o
113r13r24zom70n0p
113r13r25vn2c0n0o0p
113r13r25xeb00104
113r13r2db8b20102030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m
113r13r2du6w007
113r13r2e061x0g
113r13r2e0vbq080l
113r13r2e17ze0f
113r13r2e2z6l0h
113r13r2e4qdx0i
113r13r2e5fnp0c
113r13r2e5fo409
113r13r2e6hkm0k
113r13r2e6hkx0d
113r13r2e76vm0a
113r13r2e8le10205
113r13r2e9apa0e0m
113r13r2e9nam0306
113r13r2e9nd90b
113r13r2eb1xu0j
113u13u23ay212g2h2w
113u13u23bapi2c
113u13u23gkbu2f
113u13u23l4o32j
113u13u23lhbw2a2b2u
113u13u23n8k327282t
113u13u23qeah2k
113u13u23qqxz2i
113u13u23si6e29
113u13u23si7e2l2m2x
113u13u24aeu42r2s30
113u13u24aeux2p2q2z
113u13u24dko6hdhl
113u13u24dkom1p1q23
113u13u24gqg0g3g4g7g8gtgugwgxgygzh0h1h3h4h7hdhl
113u13u24gqga1v
113u13u24h33h1t
113u13u24ky5p2d2e2v
113u13u24p5u32n2o2y
113u13u24pih6fufxhh
113u13u24q7s7gngrgvgygzh4hhhk
113u13u24sbn9g5gjgkgpgqgrgsgtguh2h3h7h8hehk
113u13u24t0x5he
113u13u2501rpg6g7g8gjgkglgmgngohj
113u13u251sz31s
113u13u252uvg1x1y24
113u13u2560ot212226
113u13u257f90g9glgmgpgqgvgwgxh2h8hj
113u13u2584hpg3g5g6g9h1
113u13u25a8djg4gogsh0
113u13u25habxg0
113u13u25je78fz
113u13u25luoahm
113u13u25ob68g2
113u13u25ontghg
113u13u25pd3vg1
113u13u25ppqghm
113u13u25qf0phn
113u13u25s68ifwhghn
113u13u25tjn79d9e9f9g
113u13u25uybn6t6u6v6w
113u13u25wpi77d7e7f7g
113u13u25y41ja3a4
113u13u25yt9r5h5i5j5k
113u13u25z60y6x6y6z70
113u13u25zil88d8e8f8g
113u13u25zv7a51525354
113u13u260x4y4d4e4f4g
113u13u2619tx7t7u7v7w
113u13u261mh87l7m7n7o
113u13u2630z5595a5b5c
113u13u26310f898a8b8c
113u13u2642xh8l8m8n8o
113u13u2642yx7p7q7r7s
113u13u2666rb4x4y4z50
113u13u2666tna1a2
113u13u266w5071727374
113u13u267ldn7x7y7z80
113u13u267ler797a7b7c
113u13u268ama4h4i4j4k
113u13u268ame91929394
113u13u268zwc4l4m4n4o
113u13u269cpk1g
113u13u26b3re8x8y8z90
113u13u26b3rj8t8u8v8w
113u13u26bge0999a9b9c
113u13u26bge34p4q4r4s
113u13u26c6t5fw
113u13u26cjg8h5h6
113u13u26cv3t1h
113u13u26d8pzfzg0g1g2h5h6
113u13u26dwvl5d5e5f5g
113u13u26dww945464748
113u13u26fo3e4t4u4v4w
113u13u26fo6t35363738
113u13u26gq4731323334
113u13u26hfa79h9i9j9k
113u13u26hfbo3p3q3r3s
113u13u26i4lu8p8q8r8s
113u13u26ih8v3x3y3z40
113u13u26ihbh9p9q
113u13u26ii87ga
113u13u26itz09n9o
113u13u26kl2y95969798
113u13u26kl4r81828384
113u13u26kxpx55565758
113u13u26kxru3h3i3j3k
113u13u26kxsg9x9y
113u13u26lag85l5m
113u13u26lzo23t3u3v3w
113u13u26mcdk3d3e3f3g
113u13u26n1l841424344
113u13u26nea97h7i7j7ka5a6
113u13u26neb0393a3b3c75767778
113u13u26nqwa3l3m3n3o
113u13u26o3jh85868788a7a8
113u13u26o3ky5n5o
113u13u26p5hu9v9wa9aa
113u13u26p5if9t9u
113u13u26q7cp5p5q
113u13u26ryl58h8i8j8k
113u13u26rynb9r9s
113u13u26snuv494a4b4c
113u13u26vh389l9m
113u13u26w6bx9za0
113u13u26wvm31n
113u13u26x8811w
113u13u26yn9bfn
113u13u2701dd1r
113u13u2701slfq
113u13u270e0d1u
113u13u270eg0foh9hahbhc
113u13u2749ba1g1h1i1j1k1l1m1n1o1q1r1s1t1u1v1w1y202228292b2c2e2f2h2i2j2k2m2o2q2s
113u13u2749bc1p1x272a2d2g
113u13u274lyg1z21232425262l2n2p2r2t2u2v2w2x2y2z30
113u13u276pkz1o
113u13u277fc6010203
113u13u278h85fjgf
113u13u27a80g1m
113u13u27cox5fmgi
113u13u27efne1213
113u13u27fi0aft
113u13u27j0gvfp
113u13u27m5ti0m0n1a1b
113u13u27mv3r0k0l
113u13u27n7si1j
113u13u27o9pf1z2025
113u13u27o9pk1k
113u13u27oyzl1l
113u13u27oze2flgh
113u13u27pbkq1011
113u13u27r37zfs
113u13u27tjpufrh9hahbhc
113u13u27u8mx1i
113u13u27vn5r16171e1f
113u13u27wcga0c0d
113u13u27x1qd14151c1d
113u13u27xrfvfkgg
113u13u27ygav696a
113u13u27z5ypf0f1gbgcgdgeho
113u13u27zi750w0x
113u13u281yow0y0z
113u13u281yqa0a0b
113u13u284f5z6v6w6z70737477787b7c7f7g7j7k7n7o7r7s7v7w7z80838487888b8c8f8g8j8k8n8o8r8s8v8w8z90939497989b9c9f9g9j9kadaeahaialamapaqatauaxayb1b2b5b6b9babdbe
113u13u284ru20u0v
113u13u2854g89l9m9n9o9p9q9r9s9t9u9v9w9x9y9za0a1a2a3a4a5a6a7a8a9aa
113u13u2854g9bfbgbjbkbnbobrbsbvbwbzc0c3c4c7c8cbcccfcgcjckcncocrcscvcwczd0d3d4d7d8dbdcdfdgdhdidjdkdldmdndodpdqdrdsdtdudvdwdxdydze0e1e2e3e4e5e6e7e8e9eaebecedeeefegeheiejekelemeneoepeqereseteuevewexeyezf0f1f2f3f4f5f6f7f8f9fafbfcfdfefffgfhfi
113u13u285h3d6t6u6x6y71727576797a7d7e7h7i7l7m7p7q7t7u7x7y81828586898a8d8e8h8i8l8m8p8q8t8u8x8y91929596999a9d9e9h9iabacafagajakanaoarasavawazb0b3b4b7b8bbbc
113u13u285h3e5l5m5n5o5p5q
113u13u285h3f31323536393a3d3e3h3i3l3m3p3q3t3u3x3y41424546494a4d4e4h4i4l4m4p4q4t4u4x4y51525556595a5d5e5h5i
113u13u285tqebhbiblbmbpbqbtbubxbyc1c2c5c6c9cacdcechciclcmcpcqctcucxcyd1d2d5d6d9daddde
113u13u285tqi1415161718191a1b1c1d1e1f5r5s5t5u5v5w5x5y5z606162636465666768696a6b6c6d6e6f6g6h6i6j6k6l6m6n6o6p6q6r6s
113u13u2866dhfufvfxfy
113u13u2866dm0405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0v0w0x0y0z10111213333437383b3c3f3g3j3k3n3o3r3s3v3w3z40434447484b4c4f4g4j4k4n4o4r4s4v4w4z50535457585b5c5f5g5j5k
113u13u286j0t010203fjfkflfmfnfofpfqfrfsftgfggghgi
113u13u286jfxf2fbho
113u13u2878cj0g0h
113u13u287lcqf3fc
113u13u288zjh0s0t
113u13u289c6n0o0p
113u13u28ar4hf5fe
113u13u28b3e70q0r
113u13u28bg1w0e0f
113u13u28dk9ff4fd
113u13u28eyvyezfa
113u13u28fb3z0i0j1819
113u13u291fw6f6ffge
113u13u2925jphf
113u13u293k4zhi
113u13u293wd1f7fggd
113u13u2948pi0809
113u13u294ld60405
113u13u296pw7gahfhi
113u13u297ehy0607
113u13u29ax7ebzc0c1c2e9ea
113u13u29efrcbfbgbhbidze0
113u13u29jcqfbnbobpbqe3e4
113u13u29jp8vf8fhgc
113u13u29n7n5f9figb
113u13u29tvztbjbkblbme1e2
113u13u29ul8dbvbwbxbye7e8
113u13u29wp3sbrbsbtbue5e6
113u13u2afnd963646n6o
113u13u2ao2sc5x5y6h6i
113u13u2aoff95z606j6k
113u13u2asn4867686r6s
113u13u2azbbl61626l6m
113u13u2b1rtr5v5w6f6g
113u13u2b36e85t5u6d6e
113u13u2b5mw25r5s6b6c
113u13u2b9hxp65666p6q
113u13u2bd0ghfvfy
113u13u2bjoozcncocpcqelem
113u13u2boybocjckclcmejek
113u13u2bqpj1crcsctcueneo
113u13u2brrgrcfcgchciehei
113u13u2bs43bczd0d1d2eres
113u13u2bsgqfavawaxaydpdq
113u13u2bsgqqarasataudndo
113u13u2bu7xld7d8d9daevew
113u13u2bv9uzd3d4d5d6eteu
113u13u2c0jh4dbdcdddeexey
113u13u2c0w40bbbcbdbedxdy
113u13u2c0w43b7b8b9badvdw
113u13u2c18rwb3b4b5b6dtdu
113u13u2c3cniajakalamdjdk
113u13u2c3pauc7c8c9caedee
113u13u2c89ntc3c4c5c6ebec
113u13u2cb2t2abacadaedfdg
113u13u2cd6m1cvcwcxcyepeq
113u13u2cdvxbafagahaidhdi
113u13u2cgcejanaoapaqdldm
113u13u2ciswbcbcccdceefeg
113u13u2cji5pazb0b1b2drds
113v13v2l3gfm0506070b
113v13v2l4icv02030408090a
113v13v2os72g020508
113v13v2pb5ps0309
113v13v2pbuzh0406070a0b
113v13v2qw1xt01
113v13v2rp78t01
113w13w20xlfm0b
113w13w20yaq309
113w13w20yzzx0d
113w13w2101xg0a
113w13w2101xw06
113w13w212ivq0g0h0y0z
113w13w213wzl0c
113w13w215o7l07
113w13w219vww08
113w13w21cphv0e18
113w13w21drf70i0m
113w13w21f5zf0j0k0l0n0o0p0q0y0z181i1j1k1l1q1r1s
113w13w21fimk0f1t
113w13w223dyg03
113w13w224g6i1b1c1k1l
113w13w224g7i1q
113w13w224g7o1r
113w13w224sid05
113w13w2255i516171s
113w13w225huy01
113w13w22790m04
113w13w228b9o10111e1f1o1p
113w13w22a2gx1i1j
113w13w22af4a0q0w0x
113w13w22btd802
113w13w22c6at0h0m0o0p0s0t0u0v0w0x1011121314151617191a1b1c1t
113w13w22dkut191a
113w13w22fopa0e0f0g0i0j0k0s0t0u0v1d1e1f1g1h1m1n1o1p
113w13w22gqog0n12131m1n
113w13w22iuj80l14151g1h
113w13w22mcq80102030405060708090a0b0c0d
113w13w22tddc0r
113w13w230r3p1d
113w13w23mik90r
113x13d2k60ja0u0v0w
113x13x2bdzah0x0y
113x13x2bu4uz0x0z
113x13x2bwlcd0y
113x13x2bxn9j01
113x13x2bxzwk01
113x13x2bxzwl01
113x13x2bxzwm01
113x13x2bxzwn01
113x13x2bxzwo01
113x13x2bxzwp01
113x13x2bxzwq01
113x13x2bycjn01
113x13x2bycjo01
113x13x2bycjp01
113x13x2bycjq01
113x13x2bycjr01
113x13x2bycjs01
113x13x2bycjt01
113x13x2bycju01
113x13x2bycjv01
113x13x2byp6q01
113x13x2byp6r01
113x13x2byp6s01
113x13x2byp6t01
113x13x2byp6u01
113x13x2byp6v01
113x13x2byp6w01
113x13x2byp6x01
113x13x2byp6y01
113x13x2byp6z01
113x13x2byp7001
113x13x2bz1tt01
113x13x2bz1tu01
113x13x2bz1tv01
113x13x2bz1tw01
113x13x2bz1tx01
113x13x2bz1ty01
113x13x2bz1tz01
113x13x2bz1u001
113x13x2bz1u101
113x13x2bz1u201
113x13x2bz1u301
113x13x2bz1u401
113x13x2bz1u501
113x13x2bzegx01
113x13x2bzegy01
113x13x2bzegz01
113x13x2bzeh001
113x13x2bzeh101
113x13x2bzeh201
113x13x2bzeh301
113x13x2bzeh401
113x13x2bzeh501
113x13x2bzeh601
113x13x2bzeh701
113x13x2bzeh801
113x13x2bzeh901
113x13x2bzr4101
113x13x2bzr4201
113x13x2bzr4301
113x13x2bzr4401
113x13x2bzr4501
113x13x2bzr4601
113x13x2bzr4701
113x13x2bzr4901
113x13x2bzr4a01
113x13x2bzr4b01
113x13x2bzr4c01
113x13x2bzr4d01
113x13x2c03r401
113x13x2c03r501
113x13x2c03r601
113x13x2c03r701
113x13x2c03r801
113x13x2c03r901
113x13x2c03ra01
113x13x2c03rb01
113x13x2c03rd01
113x13x2c03re01
113x13x2c03rf01
113x13x2c03rg01
113x13x2c0gee0z
113x13x2c0gei01
113x13x2cm83q14151617
113x13x2ddm7k10111213
113x13x2dkmzb1011121314151617
113x13x2iden601
113x13x2idra801
113x13x2idra901
113x13x2idraa01
113x13x2idrab01
113x13x2idrac01
113x13x2idrad01
113x13x2ie3xe01
113x13x2ie3xf01
113x13x2ie3xg01
113x13x2ie3xh01
113x13x2ie3xi01
113x13x2iegkd01
113x13x2iegkj01
113x13x2iegkk01
113x13x2iegkl01
113x13x2iegkm01
113x13x2iegkn01
113x13x2iet7g01
113x13x2iet7h01
113x13x2iet7m01
113x13x2iet7n01
113x13x2iet7o01
113x13x2iet7p01
113x13x2iet7q01
113x13x2iet7r01
113x13x2iet7s01
113x13x2if5uk01
113x13x2if5ul01
113x13x2if5um01
113x13x2if5up01
113x13x2if5uq01
113x13x2if5ur01
113x13x2if5us01
113x13x2if5ut01
113x13x2if5uu01
113x13x2if5uv01
113x13x2if5uw01
113x13x2ifihp01
113x13x2ifihq01
113x13x2ifihr01
113x13x2ifihs01
113x13x2ifiht01
113x13x2ifihu01
113x13x2ifihv01
113x13x2ifihw01
113x13x2ifihx01
113x13x2ifihy01
113x13x2ifihz01
113x13x2ifii001
113x13x2ifv4u01
113x13x2ifv4v01
113x13x2ifv4w01
113x13x2ifv4x01
113x13x2ifv4y01
113x13x2ifv4z01
113x13x2ifv5001
113x13x2ifv5101
113x13x2ifv5201
113x13x2ifv5301
113x13x2ifv5401
113x13x2ifv5501
113x13x2ig7rz01
113x13x2ig7s001
113x13x2ig7s101
113x13x2ig7s201
113x13x2ig7s301
113x13x2ig7s401
113x13x2ig7s501
113x13x2ig7s601
113x13x2ig7s701
113x13x2ig7s801
113x13x2igkf401
113x13x2igkf701
113x13x2igkf801
113x13x2igkf901
113x13x2igkfa01
113x13x2igkfb01
113x13x2igkfc01
113x13x2igx2c01
113x13x2igx2d01
113x13x2igx2e01
113x13x2igx2f01
113x13x2igx2g01
113x13x2ih9ph01
113x13x2ih9pi01
113x13x2ih9pj01
113x13x2ihmcl01
113x13x2ihmcm01
113x13x2ihyzp01
113x13x2iqqxt02030e0f0g
113x13x2iqqy40l
113x13x2irg8a0m0n0o
113x13x2irsvd0r0s0t
113x13x2iz6cj0p0q
113x13x2j1muh0a0b
113x13x2j1zha0j0k
113x13x2j3qou0h0i
113x13x2jarj50c0d
113x13x2jcire02030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t
113x13x2jdxbd0809
113x13x2lln5k0607
113x13x2lnedb0405
113y13y1yvaej01
113y13y1yvn0605
113y13y1yvznf03
113y13y1yxe7k06
113y13y1yy3hz04
113y13y1yzuqn02
113y13y1z6681010203040506
113y13y241rc30708090a0b0c0d0e0f0g0h0i
113y13y24xpoo0e
113y13y24xpop08
113y13y24yeyi0i
113y13y24yrlr0c
113y13y25066f0g
113y13y250itf0b
113y13y250itj0a
113y13y251kqr0h
113y13y253byg090f
113y13y253olr07
113y13y2553620d
113z13z251n0f0l
113z13z25w69e01
113z13z261sdp01
113z13z26n8000k
113z13z26oa300k0l0m
113z13z26qd6j020b
113z13z2766mu0m
113z13z27n0tu030g
113z13z283j0e050f
113z13z28jbtf040j
113z13z292zwa070c
113z13z2953n7090i
113z13z29e8g8060a
113z13z29npoo080h
113z13z29rksp02030405060708090d0e0n0o
113z13z2aajhe0n0o
113z13z2akdfl0a0b0c0d0e0f0g0h0i0j
11411412o49vf1c20
11411412o4z60151t
11411412o9w3y3p5p
11411412oalbr1l292i
11411412oay1a3r5r
11411412obzze3i5i
11411412occks3w5w
11411412ocp7z3v5v
11411412ocp9o3g5g
11411412od1x73a5a
11411412odejf3m5m
11411412odejr3j5j
11411412odek83c5c
11411412odr873353
11411412oe3s23x5x
11411412oe3sw3s5s
11411412oegeu3z5z
11411412oegf33y5y
11411412oegh63h5h
11411412oet3t3n5n
11411412of5q63t5t
11411412of5sj3454
11411412ogwxe3u5u
11411412ogx4c2n4n
11411412ohm851h25
11411412ojde14464
11411412ojdk62u4u
11411412okryg4565
11411412oks5j2s4s
11411412olheq2v4v
11411412oltzj0n
11411412omja50m
11411412onxqp4060
11411412onxtk3b5b
11411412onxtq3959
11411412onxul0k
11411412onxun121q
11411412ooahl3151
11411412oon121i26
11411412oon4p0l
11411412oozrw0j2z4z
11411412opp2s2x4x
11411412or3na03
11411412osi6d171v
11411412otk5k2w4w
11411412otk7b2r4r
11411412otwnh4161
11411412otwvb2p4p
11411412otwve2o4o
11411412ou9ai4363
11411412ovbac3k5k
11411412ovbez2q4q
11411412ow0o82t4t
11411412oz6i00q
11411412p0xkc1g24
11411412p2ooe1m2a
11411412p5hvy3q5q
11411412p7lri3f5f
11411412pa2634767
11411412pcirs02
11411412pd7yq1j272h
11411412pgdpk4g6g
11411412pgdqi4262
11411412pgdsv04
11411412phsf50t
11411412pklfd4969
11411412plnco4a6a
11411412pmp951n2b
11411412pmper111p
11411412pmpnf2j4j
11411412pnewn2k4k
11411412ppiq30e
11411412ppvda0f
11411412pr9y62m4m
11411412prm8s4h6h
11411412psbiw4i6i
11411412psbx70x
11411412pso920i
11411412pv50o0g
11411412pvho80u0y
11411412pwje60a
11411412pwvvu4e6e
11411412pww780d
11411412pyakk01
11411412pyapb2j2k2l2m2n2o2p2q2r2s2t2u2v2w2x2y2z303132333435363738393a3b3c3d3e3f3g3h3i3j3k3l3m3n3o3p3q3r3s3t3u3v3w3x3y3z404142434445464748494a4b4c4d4e4f4g4h4i6j6k6l6m
11411412pzcmn4j4k4l4m4n4o4p4q4r4s4t4u4v4w4x4y4z505152535455565758595a5b5c5d5e5f5g5h5i5j5k5l5m5n5o5p5q5r5s5t5u5v5w5x5y5z606162636465666768696a6b6c6d6e6f6g6h6i
11411412q2i614868
11411412q2ut24b6b
11411412q2v6g0v0z
11411412q3kh20w
11411412q8h2h4f6f
11411412q8tu20r
11411412qbadp07
11411412qd1ff4666
11411412qfusc101112131415161718191a1b1c1d1e1f1g1h1i1j1k1l1m1n2c2d2e2f2g2h2i
11411412qg7be0o
11411412qgjyf0p
11411412qgk2j1o1p1q1r1s1t1u1v1w1x1y1z202122232425262728292a2b
11411412qinsl0s1e22
11411412qjpm24d6d
11411412qr3cr0102030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0v0w0x0y0z
11411412qtjqn101o
11411412qwpdw1k28
11411412qzv5i4c6c
11411412r07wf38586m
11411412r084h2l4l
11411412r5u8508
11411412r6jj506
11411412r6w7k05
11411412remdo0b
11411412rh2w70c
11411412rk8gg3o5o
11411412rlae93l5l
11411412rqk1r37576l
11411412rrlyo3d5d
11411412rsb8u3e5e
11411412rsb9o141s
11411412rurrb36566k
11411412rvh1x131r2c
11411412rvtoi191x2d
11411412rwvlg1f232g
11411412rwvlr1b1z2f
11411412rx8az090h
11411412rxxju3050
11411412rymtb1a1y2e
11411412ryzga1d21
11411412s0e12161u
11411412s0qo4181w
11411412s376135556j
11411412s49462y4y
11411412s845z3252
11411462oa97u6n
11431431trr7p0809
11431431voxrr040506070809
11431431x8f4n0405
11431431xv8y00607
11431441vn6su03
114321o21s2ip0102
11441431voxrr01
11441431xv8y002
11441441uwi3o0h0y
11441441uylyo0n0p0s0u
11441441uyyls0g0j0l
11441441uzba3030e0f0j0n0r0t
11441441v3ixo0v
11441441v6c2u0m0t
11441441vblpt0c0r
11441441vdpjw0g0h0p
11441441vf44c0e0f0k0l0s0x0y
11441441vg60w0c0d0i0m0u0v
11441441vn6su0i0k0w0x
11441441w53lq030d0w
114414420e8fh08
114414420k7b708
1144144242ys40506070b0q
114414424ac9h0b
114414424hpr30o0q
114414424j4bj0a
114414424wgpt090a0o
114414425111i09
11441442522xi07
1144144254w3e05
1144144257cle06
114414427zs4504
11441442bi7ah04
11451452koa470a
11451452kziod010i
11451452kzvav0b
11451452l0klc06
11451452l0x8q03
11451452l0x8t02
11451452l1z5n08
11451452l2og105
11451452l2og804
11451452l43050c
11451452l54x70f0h0i0k
11451452l54xq07
11451452l5u7t09
11451452l78s10e0g0j
11451452la1wx0d
11451452n7xoa0j0k
11451452q3j4b0102030405060708090a0b0c0d0e0f
11451452q3vrf0g0h
11461412osv3d23
11461412pk95u21
11461412przak2024
11461412q3kh222
11461462ht3nb294546
11461462htgaf2g
11461462hzrva25262j2k31323h424344454660
11461462i1j0y2b31
11461462i28ch2e
11461462i51gt2a
11461462i8jwx274344
11461462iab192i2k
11461462iiqii2f
11461462ij33e2c42
11461462ij35m2832
11461462ikudg2d
11461462innht2h60
11461462kl6g30v
11461462kp1fp0t2t66
11461462kp1fr0u2u64
11461462la41k383z
11461462la41l37
11461462ld9tr1f1l
11461462ldz1w1h1i1n2o33353637383a3b3c3f3v404147486466
11461462lf11b1g1m2l2m2n343536393e3x5h5t
11461462lh4sn1j1o2p3b3c3g3w3y3z494a4b4c4d4e
11461462lhhfu3x4748
11461462lngc60m
11461462lo5mg0l
11461462lq9gn2l334c4d4e
11461462lrbep3a494a4b
11461462lvj160i2s
11461462m2k1c39
11461462m39380f
11461462m4nl20h
11461462m62g43441
11461462m6f373y405h5t
11461462m7h131e1k
11461462mk4302m3v3w
11461462mvcri0p2q3n3t5758595a5f5j5m5n5r5v5x5y62636768
11461462nd8x70x
11461462nenoe0c
11461462neo4k0s3j3p4n4o4p4q5556595a5d5g5i5q5s5u63
11461462nfdeb0r5152535457585o5z61
11461462nng5v0n2r3l3r4l4m4v4w4x4y4z505n5y68
11461462nng5x0o4j4k4r4s4t4u5j5v
11461462nu43p08
11461462nxzf10k2v3m3s4n4o5153545556
11461462o5cwk0j3k3q4p4q4r4t4u4v4w4x4y525b5c5g5m5o5s5x5z67
11461462o5oyq0e
11461462o627o0q2s2t2u3i3o4j4k4l4m4s4z505d5f5i5q5r5u6162
11461462o97ir0a
11461462o9wt109
11461462oa97u14
11461462omwe50g
11461462ooayf0w
11461462orgou11
11461462osvac0y
11461462pgeaz0w0x0y0z10111213141516
11461462pgqy31718191a1b1c1d
11461462plb9v252728292a2b2c2d2e2f2g2h2i3h
11461462plb9w26
11461462pnrss2j
11461462pql2y020407
11461462pu3mz062q2r2v
11461462pzcyo1e1k1l1m1n1o1p1q1r1s1t1u1v1w1x1y1z
11461462pzcyp1f1g1h1i1j3e3f3g
11461462pzda20102030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0v3i3j3k3l3m3n3o3p3q3r3s3t
11461462pzplt2n2o2p
11461462q8utc0b5c
11461462qdemf0z
11461462qegjs18
11461462qhmb313
11461462qibld1a
11461462qlu8w010305
11461462qsuwc17
11461462qw1810d5b
11461462r678a161x
11461462r678z12
11461462remlm1d
11461462rez941c
11461462ri52e1b
11461462rihpg1p
11461462riuck15
11461462rm0531t
11461462rvhg11r
11461462rwjep10
11461462rwjet19
11461462s0efw1w
11461462s9j4m1q
11461462s9vr51y
11461462sal281v
11461462sf5dj1z
11461462sgjz71u
11461462sltkn1s
11461462vtd4k2y
11461462vzooy3d
11461462w6pjd3u
11461462w727i2x
11461462w7eum2w4f4g5k5w65
11461462w8gs04h4i
11461462wakly2y4f4g4h4i5e5l5p69
11461462wgjj72z
11461462why3o30
11461462wmihm5l
11461462wn7ry2w5p69
11461462wnkes5e
11461462wvail2x2z303d3u5k5w65
11481482cm5fy0f
11481482cn7dj05
11481482crrq708
11481482ctiy00e
11481482cy3b40c
11481482d428q0b
11481482d6vdk07
11481482d6vdl01
11481482d780i03
11481482d7knw06
11481482d8ml302
11481482dadry04
11481482db31b09
11481482dbsbf0a
11481482dc4z40d
11481482dxwot0102030405060708090a0b0c0d0e0f
11491492c8wx50108
11491492ctmpj030a
11491492d0nix060c
11491492d105i050d
11491492d226q0209
11491492d5kid0i0j
11491492d7ock040e
11491492ddna60g0h
11491492dggcv0f
11491492dhicy070b
11491492di7lo0102030405060708090a0b0c0d0e0f0g0h0i0j0k
11491492djysy0k
114c14c2jdh6j05
114c14c2jej3k02
114c14c2jjsqb0c
114c14c2jkunn0b
114c14c2jkuo304
114c14c2jl7ap0e
114c14c2jmlv906
114c14c2jmlva0a
114c14c2jod2p07
114c14c2jod2q0d
114c14c2jpezw08
114c14c2jr6dk0f
114c14c2jskxv0102030405060708090a0b0c0d0e
114c14c2kau6h09
114c14c2kdzyn030f
114c14c2kg3ti01
11wy1wy2fkw9508090a0b0c0d0e
11wy1wy2g6bew09
11wy1wy2ghjz708
11wy1wy2hhdfb0c
11wy1wy2i11dz0a
11wy1wy2idbuj0b
11wy1wy2ie13s0e
11wy1wy2ieqev0d
11wy1wy2jf96t03
11wy1wy2jlkqi05
11wy1wy2jupf107
11wy1wy2jvepq04
11wy1wy2k2fjs06
11wy1wy2k8r6001020304050607
11wy1wy2k9gfc01
11wy1wy2k9t1i02
11ys1ys2llcmg0718191a1b2v2w
11ys1ys2lo5qf2v2w
11ys1ys2lvj7l09
11ys1ys2lwxs01b
11ys1ys2mlifn0t0u0v0w0x0y0z10363i40434t
11ys1ys2mvcfi373j
11ys1ys2n20mm3335363f3h3i3v424m
11ys1ys2n2dbn383k40434l4q4t
11ys1ys2n56eh1e
11ys1ys2n7mvg4q
11ys1ys2n91j8101c
11ys1ys2n9e503132333435373d3e3f3g3h3j
11ys1ys2nag223c3o
11ys1ys2nasqs0z1d
11ys1ys2nbi0y32343e3g
11ys1ys2ncjyp313d3v424m
11ys1ys2ndm0h2x2y
11ys1ys2ndyhw383a3k3m
11ys1ys2nugoc0u0v1e393a3l3m
11ys1ys2nugvk1a
11ys1ys2nwkix0t3b3n
11ys1ys2nwxdu0818192x2y
11ys1ys2nybpe0y393l4l
11ys1ys2o0fjg0w0x1c1d3b3c3n3o
11ys1ys2pm13p06
11ys1ys2pqy7b070809
11ys1ys2q5p1p05
11ys1ys2qjqna0q0r
11ys1ys2qp0a20s
11ys1ys2quz3h2z30
11ys1ys2r8ohj3y484r
11ys1ys2ra2p42z30
11ys1ys2rdlhx494b4c4d4e4g4i4j4k4p
11ys1ys2rybc64a4f
11ys1ys2s8hxy0f
11ys1ys2s8hyl0b4b4i
11ys1ys2s9jvh0e
11ys1ys2s9wj00k4d4k
11ys1ys2sa9560o
11ys1ys2saygc0c4e4p
11ys1ys2sbb3i0a3w47494g4n
11ys1ys2sbnq70m
11ys1ys2sc0cx0g
11ys1ys2sdrka0n
11ys1ys2sdrl60d0l3x4o
11ys1ys2sdrlc0i3p3u3y44484c4j4r
11ys1ys2se3yv0102
11ys1ys2segub0h
11ys1ys2sf65q0j3q4h
11ys1ys2t31sp03044a4f
11ys1ys2t8bdw3z4s
11ys1ys2t8o0c03040a0b0c0d0e0f0g0h0i0j0k0l0m0n0o
11ys1ys2tc6g21q
11ys1ys2tcj690q0r0s3p3q3u3w3x3z44474h4n4o4s
11ys1ys2tge6c1p
11ys1ys2txlfq1z202122
11ys1ys2tz0051v1w1x1y
11ys1ys2u0r653r45
11ys1ys2u25si1r1s1t1u
11ys1ys2u60uc1r1s1t1u1v1w1x1y1z202122
11ys1ys2uaxti0p
11ys1ys2uccbf3t46
11ys1ys2uk28d1o
11ys1ys2uuyfu2324
11ys1ys2uy46d2o2p2q3r3s3t414546
11ys1ys2uzvfs23242d2e2f
11ys1ys2v55ac0506
11ys1ys2v5hxg02
11ys1ys2v5ukj01
11ys1ys2v6jba1o
11ys1ys2va20q252627282k2l2m2n2o2p2q2r2s2t2u
11ys1ys2vc5wh292a2b2c2d2e2f2r2s2t2u
11ys1ys2vjw1d2g2h2i2j3s41
11ys1ys2vmchp25262728
11ys1ys2vmci5292a2b2c2g2h2i2j2k2l2m2n
11ys1ys2vsoac1p1q
11ys1ys2w96370p
11ys1ys2wlter121i
11ys1ys2wvzz8111314151f1g1h1i1j
11ys1ys2x2biy16
11ys1ys2xeym71j
11ys1ys2xymla1h
11ys1ys2y3w741g
11ys1ys2y4y4h1f
11ys1ys2yg6bd1m
11ys1ys2ymujn1l1m1n
11ys1ys2yo92y1n
11ys1ys2yqd01171l
11ys1ys2yyfpc17
11ys1ys2z5grq121415161k
11ys1ys2zh1xm131k
11ys1ys30kqe111
121o21o20irkp03041b1c3334
121o21o20r706090a191a1b1c1j1k1r1s1t1u1v1w1x1y212223242b2c2d2e2f2g2p2q2t2u2z30393a
121o21o213u4m090a11121h1i3738
121o21o2158p20x0y191a1f1g3536
121o21o21a5ou0f0g13141j1k3132
121o21o21bwvr17181r1s2n2o3h
121o21o21gh8c05060f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0x0y0z1011121l1m1v1w1x1y2526272833343b3c3h
121o21o21gh8q05060d0e1t1u2h2i3f
121o21o21hvs70n0o1d1e1z202t2u
121o21o21koye0l0m21222x2y
121o21o21le8k0j0k23242r2s
121o21o21nhzc0b0c3b3c3d3e3i
121o21o21nuqc0407080d0e0r0s0t0u0v0w1314151617181d1e1f1g1h1i2d2e2f2g2j2k2l2m3d3e3f3g
121o21o21o7dc0p0q292a2b2c
121o21o21p99w07080h0i1p1q2p2q3g
121o21o21r0ha0z1015161n1o2z30
121o21o21rppr030b0c1n1o1p1q1z2025262728292a2h2i2j2k2l2m2n2o2r2s2v2w2x2y3132353637383i
121o21o21zsk60v0w1l1m2v2w393a
121o21o2510f102
121o21o2522cg01
121o21o253gx20102
21371372qr0p52q3j3k3l3m3z434e4f
21371372qvxog2r3j3k3n3o3q3z4b4e4h4i
21371372qwzl92s3l3m3n3o3p434b4f4h
21371372r88m00f
21371372r8l970e
21371372r9mna2t
21371372rbedf0g
21371372rbr0h0h
21371372rdufa3q3t4i4k
21371372rma1b2e2h3v4a
21371372roqjd2i2l3i
21371372rp2wm2u
21371372rp3jg0u0w0y10111213141618191a1b1c1d1e1f1g
21371372rq5gt0t0v0x0z1517
21371372rqhgw3132
21371372rqhqk2g2k
21371372rr70m2f2j
21371372rsll03i3v4a
21371372rveii2q2r2s3p3t4k
21371372rveym0v0w
21371372rw4970t0u
21371372ry8311b
21371372ryxdd0z10
21371372s46zn13
21371372s4js60i0j0k
21371372s4wfa0c0d0e0f0g0h
21371372s592d0l0m0n0o0p0q0r0s
21371372s5y781f
21371372s8ep81c
21371372s8euj0i
21371372s8eum0d0o
21371372s9t9j11
21371372sa5fn2t2u3132
21371372sdobo1g
21371372se0yn14
21371372se0zc19
21371372se0zk1718
21371372sedmr1516
21371372sedpw0l0q
21371372sgu421a
21371372sjalv0x0y
21371372sjn8n12
21371372sl1ct1i1k1m
21371372sl1cu1o1q
21371372sl1cx1h1j1l1n1p
21371372sl1cy1r1s1t1u1v1w1x1z202223
21371372sl1t51e
21371372sle001y2124
21371372smgdl1d
21371372snuzi0j
21371372so7ml0m0r
21371372sqo320k0p
21371372sr0q80n0s
21371372ssrtc3x41
21371372suvxr0c
21371372sv8au4549
21371372swa8a262w
21371372swmva2h2j2k2l3s3y41424c4m
21371372swmvd30
21371372swmvo2e2f2g2i2z3g3h3s3y454c
21371372swzi93g3h
21371372swzit252v3x4248494m
21371372te6nq1p1q1v
21371372tejau1l1m1t
21371372tiedp1n1o1u
21371372tiedq2223243u404446
21371372tlwtk1h1i1r
21371372tm9go1w1x1y3r3u464j
21371372to0no1j1k1s
21371372todat1z20213r40444j
21371372tqu312z48
21371372tr6ng2526
21371372trvxn2v2w30
21371372tta7d2728292x2y3e3f
21371372tuc4u3a3b3c3d
21371372tuotr3w4d4l
21371372txuk73839
21371372tz94q2a2b2c36373c3d3e3f474g
21371372u350803
21371372u3tiq3w4d4l
21371372u4jkp02
21371372u6mnq333435
21371372u7ojt2d2x2y363738393a3b474g
21371372ue0wg050b
21371372ueq6s040a
21371372ufepx292c35
21371372uggnd282b34
21371372uh5xt272a2d33
21371372ujaiy06
21371372uo7id07
21371372uxc6508
21371372uye13090a0b
21371372uye140102030405060708
21371372v4png0109
21371392ovxxp2m
21371392p6u7g2o
21371392p7w5g2n
21371392qh7bv2p
213813825h4yw0g
213813825ntaj0i0k0m0q0r
213813825oikp0g0h0j0l0n0o0p
213813825oikr0d0e0f
213813825oil30102030405060708090a0b0c0s0t0u0v0w0x0y0z101112131415161718
213813825q9my0i0j
213813825rbjy0o
213813825s0t916
213813825tffp0u
213813825ts1c0e
213813825u4p10m0n0r
213813825u4pq03090x0y
213813825uhb50p
213813825uhbz13
213813825utxy060c1718
213813825xag114
213813825xzq915
213813825xzqy0d
213813825xzrz02080v0w
213813825yp2d01070s0t
213813825z1nj0f
2138138262k4c040a0z10
2138138263m1n050b1112
213813826dsnb0k0l0q
213813826dsns0h
21391372px63w5253
21391392d67hk0m
21391392f2ojc5b
21391392faepm5a
21391392fv4dw0s
21391392fyn0g31
21391392g258v0105
21391392g6cw90407
21391392g726i0206
21391392gba6g5u
21391392geflw04141516171819
21391392gefly030u0v0w0x0y0z101112133t3u3v3w3x3y4w4x4y4z5051
21391392ges9201020506071a1b1c1d1e1f
21391392gf4y803
21391392gf58a30
21391392ggw554z5n5o5p5q
21391392gh8sg4y
21391392giar05g
21391392gino25s
21391392gj02g0r
21391392gjcpi11
21391392gl3tt515q
21391392gm5s03x
21391392gmvd65t5v
21391392gnkf45f
21391392gpbky12
21391392grfn75l5m5s5t5u5w
21391392grsxd2p
21391392grt6i1g1h1i1j1k1l1m1n1o1p1q1r1s1t1u1v1w1x1y1z202122232425
21391392gtw4k5j5k5v5x
21391392guxtd0t
21391392guxvi3u
21391392gwde31h
21391392gwp3g5c
21391392gygbf4w5n
21391392gygbi3t
21391392h07go13
21391392h1you5h
21391392h30lg3v
21391392h3d7r5i
21391392h3e841k
21391392h4sso1i
21391392h54f9505p
21391392h55fi1l
21391392h5upy1j
21391392h6j1l4x5o
21391392h9cch5j5k5l5m
21391392hchxd3w
21391392hci7s5w5x
21391392hdxhs1g
21391392hh3wi3l3n3r
21391392hht3u3m3o3s
21391392hi5vr3j3p
21391392hiv5v3k3q
21391392hospl0n
21391392hpi0i2y
21391392hqw8w5d
21391392hu20q3y
21391392hwwx33n3o
21391392i1sgy2z
21391392i2vua3j3k3l3m
21391392i38hf3p3q3r3s
21391392i96lv36373i
21391392i9vvm32
21391392id1lm3a3b
21391392iq1c93e3f
21391392irs7v0a
21391392it6lc5e
21391392iytdy3g3h
21391392j1mk333
21391392j2okh3435
21391392jmbzq0c
21391392jogfj1z
21391392jot2b1n
21391392jq7nd1y
21391392jt06o0d
21391392jt0ru20
21391392ju22n0f
21391392jues90b
21391392jur920j
21391392jus091x
21391392jx7vz0e
21391392jxxnn3839
21391392k2i4x1m
21391392k36qq404142434445464748494a4b4c4d4e4f4g4h4i4j4k4l4m4n4o4p4q4r4s4t4u4v56575859
21391392k4lsg3c3d
21391392k6pro1p
21391392k6ps31o
21391392ka7lj3537393b3d3f3h
21391392kak8q3436383a3c3e3g3i
21391392kak8r3233
21391392kbzdk1r
21391392kdq6308
21391392ke2nd08090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t2r2s2t2u2v2w2x2y2z3031
21391392keffw09
21391392khkz50k
21391392kn7wf24
21391392kn7x11s
21391392knx6i1u
21391392ko9u51t
21391392koyjf0g
21391392kqdoy22
21391392kstih0l
21391392kt6u21q
21391392ktjg31v
21391392ktvin0h
21391392ktw301w
21391392kxejk21
21391392kxr5f25
21391392kxr6823
21391392l1yfh2s
21391392l3pgp0i
21391392l4ex52t
21391392lbfqe2v
21391392ldvyv4759
21391392lkk520o
21391392lkk6d4e
21391392lkx522r
21391392lmbnp2u
21391392lo2m54f
21391392lszlm4g
21391392ltc8s4d
21391392lue6y4a
21391392lvg3r4c
21391392lvg4c42
21391392lwi1846
21391392lx7bj45
21391392lxjym4b
21391392lxwmi4056
21391392ly98w44
21391392lylwj41
21391392lyyj643
21391392lyyjy48
21391392m1f1p49
21391392mmu4q4q57
21391392molc84s
21391392n4e4w0q
21391392n65g04l54
21391392n6hzr0p
21391392nd6a24r
21391392ne87i4m55
21391392nh1c64n
21391392nhqme4t
21391392nllr34v5r
21391392nmaz54k
21391392nn08s4o
21391392nncxf4p
21391392nnpip4u
21391392noeu14h
21391392ns9w44j
21391392ntbth4i5455585r
21391392ny8zq18
21391392o009v28
21391392o0ph82x
21391392o0phd2m2q
21391392o7doi1a1e
21391392o7qbi1b1f
21391392ob8rw16
21391392ob8sl2k
21391392oby0f19
21391392oi9mu2j
21391392ojbka2i
21391392ojo4q2n
21391392ol2sq2f
21391392olrzq10
21391392olslj2627
21391392omtzp2h
21391392ooxuu2g
21391392or1xx3z
21391392orqw52o
21391392ot5jm14
21391392ov9cr0w2b
21391392ox0kb0x2a
21391392oy2hj171d
21391392p0iz80z
21391392p0vmb2e
21391392p1xke29
21391392p2a6v2c
21391392p2muk0v
21391392p3c460y2d
21391392p6i1h2q5a5b5c5d5e5f5g5h5i
21391392p6i1i2p
21391392p6i252627
21391392p6uom28292a2b2c2d2e2f2g2h2i2j2k2l2m2n2o
21391392pbewi15
21391392pbrk42l
21391392pdir22w
21391392pdve80u1c
21391392pjudx3z
213d13k2c737t01
213e13e2i50mx0102030405
213e13e2ivcxq090a
213e13e2jat4c08
213e13e2jivw207
213e13e2khnjg06
213e13e2kwr1k01
213e13e2ky5m005
213e13e2l0yqh02
213e13e2lbunj03
213e13e2lenru04
213e13e2mk3hs060708
213e13e2mkss209
213e13e2ml5f30a
213g13g22ce0227
213g13g22sw6j26
213g13g23ng1q24
213g13g23t2bq25
213g13g24glgx13
213g13g24l5to0z
213g13g24nma514
213g13g24oo7717
213g13g24oo7s151619
213g13g24q2t6101118
213g13g24qs2103
213g13g24rtzo12
213g13g24rtzt0y
213g13g24tl7704
213g13g25099425262728
213g13g25g23z1l
213g13g25iv8r1d1i
213g13g25jx6m1f1k1n
213g13g25jx781p
213g13g25m10l1g1o
213g13g25pjfw1c
213g13g25rao41e1m
213g13g25t1wv1h1i1j1k1l1m1n1o1p1q1r
213g13g25u3rl1s1u1w1y20
213g13g25ut1z1a1b1c1d
213g13g25ut381r
213g13g25w7m81t1v1x1z21
213g13g25wwwk2223
213g13g25x9kj1b
213g13g262vkw0e
213g13g262vtp1e1f1g
213g13g264adc2428
213g13g264n271j
213g13g265cch1a1h
213g13g2661my1q
213g13g26alpj0d
213g13g26cpke0c
213g13g26ic3f1116
213g13g26j1dn1819
213g13g26j1do0y0z101213141517
213g13g26je0r01
213g13g26je0s02
213g13g26ksla0304
213g13g27i5o30102
213g13g27jk8j05060c0d0e
213g13g27k9ir0708090a
213g13g27k9is0b0i0j0k
213g13g27kyt00f0g0h0l0m0n0o0p0q0r0s0t0u0v0w0x
213g13g2814al050709
213g13g28desk06080a
213g13g28m6vb0x
213g13g28uyx60b0f0i
213g13g29g1fw1w1x
213g13g29gqqg0g0j
213g13g29iukd2021
213g13g29iukj1y1z
213g13g29iul10n
213g13g29jwi81u1v
213g13g29jwid1s1t
213g13g29qxcn0l
213g13g29rz9y0m
213g13g29v50i0q
213g13g29wjl30h0k
213g13g29zpef2223
213g13g2a01zq0w
213g13g2a37s20u
213g13g2a3kev0v
213g13g2a3x2w0o
213g13g2a4md10t
213g13g2a4z060p
213g13g2a5ob10r
213g13g2a60xl0s
213h13h20dtl20305080a0c0f
213h13h20e6840i0l0o0s0w10
213h13h20eivb060d0g0j0m0p0q0t0u0x0y13
213h13h20evic0h0k0n0r0v0z
213h13h20evif020407090b0e
213h13h20evig11
213h13h20f85h12
213h13h2357hx0j0k0l
213h13h23ah440e0f
213h13h23atrd090a
213h13h23eoto0q0r0s0t
213h13h23fe3u0u0v0w0x
213h13h23fqr60m0n0o0p
213h13h23hhz80g0h0i
213h13h23m2bi0203
213h13h23mrpk111213
213h13h23qmnd0b0c0d
213h13h23vwa20708
213h13h23ycrc0y0z10
213h13h242x4n040506
213h13h26nm5q01
213h13h276kvn01
213k13d2harda01
213l13k2f557t0304
213l13k2fvu2d0102
213l13l2kmhqu0g0i0l
213l13l2kn72w4n
213l13l2kpavm0f0j0m
213l13l2l8ytm0h0k
213l13l2laq500l0m
213l13l2lb2sl0f0g0h4n
213l13l2lctzr4j
213l13l2ld6mx0i0j0k
213l13l2llm000v13
213l13l2m715p144j
213l13l2m8fow13
213l13l2muk4y14
213l13l2mvm894h4o4v4z51
213l13l2nbrsa0u
213l13l2ne8ap0q
213l13l2njug43m3n
213l13l2nl9550r0t393a3b3c
213l13l2nmnls3m3n4h4r4y4z
213l13l2np47p4o4v
213l13l2nqver0s393a3b3c51
213l13l2o70ph090e
213l13l2ocn3r54
213l13l2oiymu0n0o
213l13l2ojbbh1z4k4p4t4w
213l13l2okd780p
213l13l2okps70v
213l13l2oo8be1b1f4l4r4u4y
213l13l2ookwt20
213l13l2ooxi4090e1a1g
213l13l2opa4n1i
213l13l2ossh40t15161718191b1c1d1e1h2e2f2v2w2x
213l13l2ouwbh0r0s0u
213l13l2ovy8u0q
213l13l2oztaz2v2w2x
213l13l2p0ipt2e2f
213l13l2p0vct2n2o
213l13l2p2mk72g2h3s3t
213l13l2p4qep4p4w5054
213l13l2p7w3u50
213l13l2pbr9n2n2o3q3r3s3t4k4l4t4u
213l13l2pct4l080d2g2h
213l13l2pkjay2p2q3q3r
213l13l2pud9d494a
213l13l2pupvt4b4c
213l13l2pwh5d48
213l13l2pxj2q47
213l13l2pza9c1z20212223464748494a4b4c
213l13l2q70ci080d
213l13l2qdbzl2246
213l13l2qffr823
213l13l2qfg313u3v
213l13l2qghv21j1k2c2d2r2s4243
213l13l2qghv44041
213l13l2qhwai1h
213l13l2qhwgk40414243
213l13l2qp9ro1c1d1f2i2j3o3p
213l13l2qpz7q4445
213l13l2qqomv3u3v3w3x
213l13l2qrqkg4e4g
213l13l2qt4v016
213l13l2qtu3j1e3o3p
213l13l2qtu964445
213l13l2qu6s117
213l13l2qujen18191i2p2q
213l13l2quw1m2i2j
213l13l2qwajv1g
213l13l2qxp88151a
213l13l2r1wti31323334
213l13l2r1wxv21
213l13l2r1x3u4d4f
213l13l2r2z0n3y3z
213l13l2r40o0050a
213l13l2r6h5z2t2u
213l13l2r6ttb11123738
213l13l2r6u3o2c2d2r2s
213l13l2r76g73d3e3f
213l13l2r7w2l4e4g
213l13l2rb1i40y0z
213l13l2rbe553536
213l13l2rd5d41031323334
213l13l2rdi032t2u
213l13l2rdi9g3y3z
213l13l2rewww3w3x
213l13l2rj4km4d4f
213l13l2rjtug1j1k
213l13l2ru07h050a
213l13l2rwgpl0y0z1112
213l13l2rwgtq0x3g3h4m52
213l13l2ry80e3g3h
213l13l2rzmm94i4q4s4x
213l13l2s1dp8102y2z30
213l13l2s34wl3536
213l13l2s3hjo3d3e3f
213l13l2s3hmd0w
213l13l2s58rk06070b0c
213l13l2s58tg0x
213l13l2s6ao52y2z303738
213l13l2s93v90n0o0p3k3l4i4s
213l13l2scyxa4m4q4x52
213l13l2smsvm3i3j
213l13l2sth3n06070b0c0w3i3j3k3l
213l13l2syqwy1l
213l13l2t2ym51m1n1o2l2m
213l13l2t9zcz1y24
213l13l2tbqlj1u27
213l13l2tdhup2k
213l13l2tdugb2l2m
213l13l2tf91t1p1q1r1s1t1v1x1y272k5355
213l13l2tjtb053
213l13l2tkv8p1v282a
213l13l2tmmfq55
213l13l2tp2wy1s1t1u1w24252628292a2b
213l13l2tpflh1x26
213l13l2twgdl1r292b
213l13l2u0bdq1p1w
213l13l2u0o171m
213l13l2u1pzu1q25
213l13l2u4j3j1l1n1o
213p13p26v3ph10
213p13p2700p110
213p13p27gvjy0x
213p13p27ia4o0x
213p13p28apwx0304060p0r0z15
213p13p28c4hr05080c0k0n0q0z15
213p13p28excx0j
213p13p28gouf070b0c0k0l0o
213p13p28hdv10i
213p13p28jhpl0h
213p13p28llua06080a0b0l0m0n0p0t
213p13p28n04y0v
213p13p28qv750d0h0i0j0v
213p13p28r84703090t11
213p13p28rxdm0407090o0r0y14
213p13p28szba050a0m0q0y14
213p13p28y8yt11
213p13p2911ua0d
213p13p29czr20e0f0g0w13
213p13p29e1o313
213p13p29gi5n0g
213p13p29hwqv0f
213p13p29iyob0w
213p13p29kpvx0e
213p13p29l2p50u
213p13p29lryx0u12
213p13p29pzof12
213p13p2a1kuq020s
213p13p2a539d020s
213p13w23mik901
213u13u23ay212g2h2w
213u13u23bapi2c
213u13u23gkbu2f
213u13u23l4o32j
213u13u23lhbw2a2b2u
213u13u23n8k327282t
213u13u23qeah2k
213u13u23qqxz2i
213u13u23si6e29
213u13u23si7e2l2m2x
213u13u24aeu42r2s30
213u13u24aeux2p2q2z
213u13u24dko6hdhl
213u13u24dkom1p1q23
213u13u24gqg0g3g4g7g8gtgugwgxgygzh0h1h3h4h7hdhl
213u13u24gqga1v
213u13u24h33h1t
213u13u24ky5p2d2e2v
213u13u24p5u32n2o2y
213u13u24pih6fufxhh
213u13u24q7s7gngrgvgygzh4hhhk
213u13u24sbn9g5gjgkgpgqgrgsgtguh2h3h7h8hehk
213u13u24t0x5he
213u13u2501rpg6g7g8gjgkglgmgngohj
213u13u251sz31s
213u13u252uvg1x1y24
213u13u2560ot212226
213u13u257f90g9glgmgpgqgvgwgxh2h8hj
213u13u2584hpg3g5g6g9h1
213u13u25a8djg4gogsh0
213u13u25habxg0
213u13u25je78fz
213u13u25luoahm
213u13u25ob68g2
213u13u25ontghg
213u13u25pd3vg1
213u13u25ppqghm
213u13u25qf0phn
213u13u25s68ifwhghn
213u13u25tjn79d9e9f9g
213u13u25uybn6t6u6v6w
213u13u25wpi77d7e7f7g
213u13u25y41ja3a4
213u13u25yt9r5h5i5j5k
213u13u25z60y6x6y6z70
213u13u25zil88d8e8f8g
213u13u25zv7a51525354
213u13u260x4y4d4e4f4g
213u13u2619tx7t7u7v7w
213u13u261mh87l7m7n7o
213u13u2630z5595a5b5c
213u13u26310f898a8b8c
213u13u2642xh8l8m8n8o
213u13u2642yx7p7q7r7s
213u13u2666rb4x4y4z50
213u13u2666tna1a2
213u13u266w5071727374
213u13u267ldn7x7y7z80
213u13u267ler797a7b7c
213u13u268ama4h4i4j4k
213u13u268ame91929394
213u13u268zwc4l4m4n4o
213u13u269cpk1g
213u13u26b3re8x8y8z90
213u13u26b3rj8t8u8v8w
213u13u26bge0999a9b9c
213u13u26bge34p4q4r4s
213u13u26c6t5fw
213u13u26cjg8h5h6
213u13u26cv3t1h
213u13u26d8pzfzg0g1g2h5h6
213u13u26dwvl5d5e5f5g
213u13u26dww945464748
213u13u26fo3e4t4u4v4w
213u13u26fo6t35363738
213u13u26gq4731323334
213u13u26hfa79h9i9j9k
213u13u26hfbo3p3q3r3s
213u13u26i4lu8p8q8r8s
213u13u26ih8v3x3y3z40
213u13u26ihbh9p9q
213u13u26ii87ga
213u13u26itz09n9o
213u13u26kl2y95969798
213u13u26kl4r81828384
213u13u26kxpx55565758
213u13u26kxru3h3i3j3k
213u13u26kxsg9x9y
213u13u26lag85l5m
213u13u26lzo23t3u3v3w
213u13u26mcdk3d3e3f3g
213u13u26n1l841424344
213u13u26nea97h7i7j7ka5a6
213u13u26neb0393a3b3c75767778
213u13u26nqwa3l3m3n3o
213u13u26o3jh85868788a7a8
213u13u26o3ky5n5o
213u13u26p5hu9v9wa9aa
213u13u26p5if9t9u
213u13u26q7cp5p5q
213u13u26ryl58h8i8j8k
213u13u26rynb9r9s
213u13u26snuv494a4b4c
213u13u26vh389l9m
213u13u26w6bx9za0
213u13u26wvm31n
213u13u26x8811w
213u13u26yn9bfn
213u13u2701dd1r
213u13u2701slfq
213u13u270e0d1u
213u13u270eg0foh9hahbhc
213u13u2749ba1g1h1i1j1k1l1m1n1o1q1r1s1t1u1v1w1y202228292b2c2e2f2h2i2j2k2m2o2q2s
213u13u2749bc1p1x272a2d2g
213u13u274lyg1z21232425262l2n2p2r2t2u2v2w2x2y2z30
213u13u276pkz1o
213u13u277fc6010203
213u13u278h85fjgf
213u13u27a80g1m
213u13u27cox5fmgi
213u13u27efne1213
213u13u27fi0aft
213u13u27j0gvfp
213u13u27m5ti0m0n1a1b
213u13u27mv3r0k0l
213u13u27n7si1j
213u13u27o9pf1z2025
213u13u27o9pk1k
213u13u27oyzl1l
213u13u27oze2flgh
213u13u27pbkq1011
213u13u27r37zfs
213u13u27tjpufrh9hahbhc
213u13u27u8mx1i
213u13u27vn5r16171e1f
213u13u27wcga0c0d
213u13u27x1qd14151c1d
213u13u27xrfvfkgg
213u13u27ygav696a
213u13u27z5ypf0f1gbgcgdgeho
213u13u27zi750w0x
213u13u281yow0y0z
213u13u281yqa0a0b
213u13u284f5z6v6w6z70737477787b7c7f7g7j7k7n7o7r7s7v7w7z80838487888b8c8f8g8j8k8n8o8r8s8v8w8z90939497989b9c9f9g9j9kadaeahaialamapaqatauaxayb1b2b5b6b9babdbe
213u13u284ru20u0v
213u13u2854g89l9m9n9o9p9q9r9s9t9u9v9w9x9y9za0a1a2a3a4a5a6a7a8a9aa
213u13u2854g9bfbgbjbkbnbobrbsbvbwbzc0c3c4c7c8cbcccfcgcjckcncocrcscvcwczd0d3d4d7d8dbdcdfdgdhdidjdkdldmdndodpdqdrdsdtdudvdwdxdydze0e1e2e3e4e5e6e7e8e9eaebecedeeefegeheiejekelemeneoepeqereseteuevewexeyezf0f1f2f3f4f5f6f7f8f9fafbfcfdfefffgfhfi
213u13u285h3d6t6u6x6y71727576797a7d7e7h7i7l7m7p7q7t7u7x7y81828586898a8d8e8h8i8l8m8p8q8t8u8x8y91929596999a9d9e9h9iabacafagajakanaoarasavawazb0b3b4b7b8bbbc
213u13u285h3e5l5m5n5o5p5q
213u13u285h3f31323536393a3d3e3h3i3l3m3p3q3t3u3x3y41424546494a4d4e4h4i4l4m4p4q4t4u4x4y51525556595a5d5e5h5i
213u13u285tqebhbiblbmbpbqbtbubxbyc1c2c5c6c9cacdcechciclcmcpcqctcucxcyd1d2d5d6d9daddde
213u13u285tqi1415161718191a1b1c1d1e1f5r5s5t5u5v5w5x5y5z606162636465666768696a6b6c6d6e6f6g6h6i6j6k6l6m6n6o6p6q6r6s
213u13u2866dhfufvfxfy
213u13u2866dm0405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0v0w0x0y0z10111213333437383b3c3f3g3j3k3n3o3r3s3v3w3z40434447484b4c4f4g4j4k4n4o4r4s4v4w4z50535457585b5c5f5g5j5k
213u13u286j0t010203fjfkflfmfnfofpfqfrfsftgfggghgi
213u13u286jfxf2fbho
213u13u2878cj0g0h
213u13u287lcqf3fc
213u13u288zjh0s0t
213u13u289c6n0o0p
213u13u28ar4hf5fe
213u13u28b3e70q0r
213u13u28bg1w0e0f
213u13u28dk9ff4fd
213u13u28eyvyezfa
213u13u28fb3z0i0j1819
213u13u291fw6f6ffge
213u13u2925jphf
213u13u293k4zhi
213u13u293wd1f7fggd
213u13u2948pi0809
213u13u294ld60405
213u13u296pw7gahfhi
213u13u297ehy0607
213u13u29ax7ebzc0c1c2e9ea
213u13u29efrcbfbgbhbidze0
213u13u29jcqfbnbobpbqe3e4
213u13u29jp8vf8fhgc
213u13u29n7n5f9figb
213u13u29tvztbjbkblbme1e2
213u13u29ul8dbvbwbxbye7e8
213u13u29wp3sbrbsbtbue5e6
213u13u2afnd963646n6o
213u13u2ao2sc5x5y6h6i
213u13u2aoff95z606j6k
213u13u2asn4867686r6s
213u13u2azbbl61626l6m
213u13u2b1rtr5v5w6f6g
213u13u2b36e85t5u6d6e
213u13u2b5mw25r5s6b6c
213u13u2b9hxp65666p6q
213u13u2bd0ghfvfy
213u13u2bjoozcncocpcqelem
213u13u2boybocjckclcmejek
213u13u2bqpj1crcsctcueneo
213u13u2brrgrcfcgchciehei
213u13u2bs43bczd0d1d2eres
213u13u2bsgqfavawaxaydpdq
213u13u2bsgqqarasataudndo
213u13u2bu7xld7d8d9daevew
213u13u2bv9uzd3d4d5d6eteu
213u13u2c0jh4dbdcdddeexey
213u13u2c0w40bbbcbdbedxdy
213u13u2c0w43b7b8b9badvdw
213u13u2c18rwb3b4b5b6dtdu
213u13u2c3cniajakalamdjdk
213u13u2c3pauc7c8c9caedee
213u13u2c89ntc3c4c5c6ebec
213u13u2cb2t2abacadaedfdg
213u13u2cd6m1cvcwcxcyepeq
213u13u2cdvxbafagahaidhdi
213u13u2cgcejanaoapaqdldm
213u13u2ciswbcbcccdceefeg
213u13u2cji5pazb0b1b2drds
213v13v2l3gfm0607080c
213v13v2l4icv0405090a0b
213v13v2os72g040609
213v13v2pb5ps0a
213v13v2pbuzh0507080b0c
213v13v2qw1xt03
213v13v2r1obg0102
213v13v2r7zs201
213v13v2rkmv702
213v13v2rp78t03
213w13w212ivq04
213w13w21cphv09
213w13w21drf70q
213w13w21f5zf04090f0g0j0k0l0m0n0p
213w13w21fimk0o
213w13w224g6i0b0g
213w13w224g7i0l
213w13w224g7o0m
213w13w2255i5080n
213w13w228b9o050d0i
213w13w22a2gx0f
213w13w22af4a030j
213w13w22c6at010203050607080a0b0k0o0p0q
213w13w22dkut0a
213w13w22fopa01020c0d0e0h0i
213w13w22gqog060h
213w13w22iuj8070e
213w13w230r3p0c
213x13d2k60ja010203
213x13x2cm83q0607
213x13x2ddm7k0405
213x13x2dkmzb04050607
213z13z251n0f0k
213z13z26n8000j
213z13z26oa300j0k0l
213z13z26qd6j020a
213z13z2766mu0l
213z13z27n0tu050f
213z13z283j0e040e
213z13z28jbtf080i
213z13z292zwa030b
213z13z2953n7070h
213z13z29e8g80109
213z13z29npoo060g
213z13z29rksp01020304050607080c0d0m0n
213z13z2aajhe0m0n
213z13z2akdfl090a0b0c0d0e0f0g0h0i
21401402aal9a070n
21401402abn2e020i
21401402aulvk0e0u
21401402avb1n0102030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0v0w
21401402b31a80g0w
21401402b6wce0f0v
21401402b8nhx0d0t
21401402b9pf30c0s
21401402bbgmm030j
21401402bdkj1080o
21401402bfbn4090p
21401402bgq7f010h
21401402bhfiy0a0q
21401402bkl8j040k
21401402bkxxk0b0r
21401402bln80050l
21401402bmci4060m
21411412nvhth6n6o
21411412o49vf1c20
21411412o4z60151t
21411412o8hs56n6o
21411412o9w3y3p5p
21411412oalbr1l292i
21411412oay1a3r5r
21411412obzze3i5i
21411412occks3w5w
21411412ocp7z3v5v
21411412ocp9o3g5g
21411412od1x73a5a
21411412odejf3m5m
21411412odejr3j5j
21411412odek83c5c
21411412odr873353
21411412oe3s23x5x
21411412oe3sw3s5s
21411412oegeu3z5z
21411412oegf33y5y
21411412oegh63h5h
21411412oet3t3n5n
21411412of5q63t5t
21411412of5sj3454
21411412ogwxe3u5u
21411412ogx4c2n4n
21411412ohm851h25
21411412ojde14464
21411412ojdk62u4u
21411412okryg4565
21411412oks5j2s4s
21411412olheq2v4v
21411412oltzj0n
21411412omja50m
21411412onxqp4060
21411412onxtk3b5b
21411412onxtq3959
21411412onxul0k
21411412onxun121q
21411412ooahl3151
21411412oon121i26
21411412oon4p0l
21411412oozrw0j2z4z
21411412opp2s2x4x
21411412or3na03
21411412osi6d171v
21411412otk5k2w4w
21411412otk7b2r4r
21411412otwnh4161
21411412otwvb2p4p
21411412otwve2o4o
21411412ou9ai4363
21411412ovbac3k5k
21411412ovbez2q4q
21411412ow0o82t4t
21411412oz6i00q
21411412p0xkc1g24
21411412p2ooe1m2a
21411412p5hvy3q5q
21411412p7lri3f5f
21411412pa2634767
21411412pcirs02
21411412pd7yq1j272h
21411412pgdpk4g6g
21411412pgdqi4262
21411412pgdsv04
21411412phsf50t
21411412pklfd4969
21411412plnco4a6a
21411412pmp951n2b
21411412pmper111p
21411412pmpnf2j4j
21411412pnewn2k4k
21411412ppiq30e
21411412ppvda0f
21411412pr9y62m4m
21411412prm8s4h6h
21411412psbiw4i6i
21411412psbx70x
21411412pso920i
21411412pv50o0g
21411412pvho80u0y
21411412pwje60a
21411412pwvvu4e6e
21411412pww780d
21411412pyakk01
21411412pyapb2j2k2l2m2n2o2p2q2r2s2t2u2v2w2x2y2z303132333435363738393a3b3c3d3e3f3g3h3i3j3k3l3m3n3o3p3q3r3s3t3u3v3w3x3y3z404142434445464748494a4b4c4d4e4f4g4h4i6j6k6l6m
21411412pzcmn4j4k4l4m4n4o4p4q4r4s4t4u4v4w4x4y4z505152535455565758595a5b5c5d5e5f5g5h5i5j5k5l5m5n5o5p5q5r5s5t5u5v5w5x5y5z606162636465666768696a6b6c6d6e6f6g6h6i
21411412q2i614868
21411412q2ut24b6b
21411412q2v6g0v0z
21411412q3kh20w
21411412q8h2h4f6f
21411412q8tu20r
21411412qbadp07
21411412qd1ff4666
21411412qfusc101112131415161718191a1b1c1d1e1f1g1h1i1j1k1l1m1n2c2d2e2f2g2h2i
21411412qg7be0o
21411412qgjyf0p
21411412qgk2j1o1p1q1r1s1t1u1v1w1x1y1z202122232425262728292a2b
21411412qinsl0s1e22
21411412qjpm24d6d
21411412qr3cr0102030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0v0w0x0y0z
21411412qtjqn101o
21411412qwpdw1k28
21411412qzv5i4c6c
21411412r07wf38586m
21411412r084h2l4l
21411412r5u8508
21411412r6jj506
21411412r6w7k05
21411412remdo0b
21411412rh2w70c
21411412rk8gg3o5o
21411412rlae93l5l
21411412rqk1r37576l
21411412rrlyo3d5d
21411412rsb8u3e5e
21411412rsb9o141s
21411412rurrb36566k
21411412rvh1x131r2c
21411412rvtoi191x2d
21411412rwvlg1f232g
21411412rwvlr1b1z2f
21411412rx8az090h
21411412rxxju3050
21411412rymtb1a1y2e
21411412ryzga1d21
21411412s0e12161u
21411412s0qo4181w
21411412s376135556j
21411412s49462y4y
21411412s845z3252
21411462oa97u6p
21421422169an01
2142142216lxm02
214214223ijia0102
21431431td06p1c1j
21431431tr1xf1c
21431431trr7p1h1i
21431431voxrr1d1e1f1g1h1i
21431431x8f4n1d1e1j
21431431xv8y01f1g
21431431zxc3j0102030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q
21431431zxc3k0r0s0t101316
21431431zxoqn0u0v0w0x0y0z111214151718
214314322c2ku0t0w0z161718
214314322ejey0r0u0x101112
214314322fl8g0b0o
214314322hp4e040h
214314322i1td010e
214314322jt1b0s0v0y131415
214314322l7hh0d0q
214314322p2kr070k
214314322uc6w0c0p
2143143230b53060j
2143143230nr90a0n
2143143232rm0080l
2143143234iuh050i
214314323b72k020f
214314323bwcr030g
214314323g406090m
21431441vn6su1b
214321o21s2ip191a
21441431voxrr07
21441431xv8y008
21441441uwi3o0m2h
21441441uylyo26282b2d
21441441uyyls0n2224
21441441uzba3090i0j22262a2c
21441441v3ixo2e
21441441v6c2u252c
21441441vblpt0l2a
21441441vdpjw0m0n28
21441441vf44c0i0j23242b2g2h
21441441vg60w0k0l21252d2e
21441441vn6su21232f2g
21441441w53lq090k2f
214414420e8fh1t1u
214414420fmxe0f
214414420k7b70d0e0f1t1u
214414420ptji0d
214414420u1930e
2144144242ys40c0o0p1g1h1q1r1s1z2029
214414424ac9h1e1f1z20
214414424bqtu0g0y0z
214414424hd3x1c1d
214414424hpr318192729
214414424j4bj0w0x1x1y
214414424q55w0s0t
214414424rjqh0q0r
214414424wgpt0a0b0g0h0u0v1v1w1x1y27
214414424z9v31617
214414425111i10111v1w
2144144251qcd1a1b
21441442522xi1o1p1s
2144144254w3e1m1n1q
2144144256zyb1213
2144144257cle1k1l1r
2144144259gfx0h1415
214414425a5qc1i1j
214414425wzac05
21441442628yh010206
2144144263nir0304
214414426mywq0a0o0q0s0u0w0y10121416181a1c1e1g1i1k1m1o
214414426nbjq0c
214414426no6u0b0p0r0t0v0x0z11131517191b1d1f1h1j1l1n1p
214414426sxsz01030506
214414426tn350204
21451452koa470e
21451452kziod050r0u
21451452kzvav0f
21451452l0klc0a
21451452l0x8q070p0q
21451452l0x8t060s0t
21451452l1z5n0c
21451452l2og1090m
21451452l2og8080n0o
21451452l43050g
21451452l54x70j0l0u0w
21451452l54xq0b
21451452l5u7t0d
21451452l78s10i0k0v
21451452la1wx0h
21451452lg0yf0102030m0n0p0s
21451452lgdlj040o0q0r0t
21451452luru502
21451452n7xoa030v0w
21451452pdwbb0104
21451452q3j4b05060708090a0b0c0d0e0f0g0h0i0j
21451452q3vrf0k0l
21461412osv3d23
21461412pk95u21
21461412przak2024
21461412q3kh222
21461462ht3nb294546
21461462htgaf2g
21461462hzrva25262j2k31323h424344454660
21461462i1j0y2b31
21461462i28ch2e
21461462i51gt2a
21461462i8jwx274344
21461462iab192i2k
21461462iiqii2f
21461462ij33e2c42
21461462ij35m2832
21461462ikudg2d
21461462innht2h60
21461462kl6g30v
21461462kp1fp0t2t66
21461462kp1fr0u2u64
21461462la41k383z
21461462la41l37
21461462ld9tr1f1l
21461462ldz1w1h1i1n2o33353637383a3b3c3f3v404147486466
21461462lf11b1g1m2l2m2n343536393e3x5h5t
21461462lh4sn1j1o2p3b3c3g3w3y3z494a4b4c4d4e
21461462lhhfu3x4748
21461462lngc60m
21461462lo5mg0l
21461462lq9gn2l334c4d4e
21461462lrbep3a494a4b
21461462lvj160i2s
21461462m2k1c39
21461462m39380f
21461462m4nl20h
21461462m62g43441
21461462m6f373y405h5t
21461462m7h131e1k
21461462mk4302m3v3w
21461462mvcri0p2q3n3t5758595a5f5j5m5n5r5v5x5y62636768
21461462nd8x70x
21461462nenoe0c
21461462neo4k0s3j3p4n4o4p4q5556595a5d5g5i5q5s5u63
21461462nfdeb0r5152535457585o5z61
21461462nng5v0n2r3l3r4l4m4v4w4x4y4z505n5y68
21461462nng5x0o4j4k4r4s4t4u5j5v
21461462nu43p08
21461462nxzf10k2v3m3s4n4o5153545556
21461462o5cwk0j3k3q4p4q4r4t4u4v4w4x4y525b5c5g5m5o5s5x5z67
21461462o5oyq0e
21461462o627o0q2s2t2u3i3o4j4k4l4m4s4z505d5f5i5q5r5u6162
21461462o97ir0a
21461462o9wt109
21461462oa97u14
21461462omwe50g
21461462ooayf0w
21461462orgou11
21461462osvac0y
21461462pgeaz0w0x0y0z10111213141516
21461462pgqy31718191a1b1c1d
21461462plb9v252728292a2b2c2d2e2f2g2h2i3h
21461462plb9w26
21461462pnrss2j
21461462pql2y020407
21461462pu3mz062q2r2v
21461462pzcyo1e1k1l1m1n1o1p1q1r1s1t1u1v1w1x1y1z
21461462pzcyp1f1g1h1i1j3e3f3g
21461462pzda20102030405060708090a0b0c0d0e0f0g0h0i0j0k0l0m0n0o0p0q0r0s0t0u0v3i3j3k3l3m3n3o3p3q3r3s3t
21461462pzplt2n2o2p
21461462q8utc0b5c
21461462qdemf0z
21461462qegjs18
21461462qhmb313
21461462qibld1a
21461462qlu8w010305
21461462qsuwc17
21461462qw1810d5b
21461462r678a161x
21461462r678z12
21461462remlm1d
21461462rez941c
21461462ri52e1b
21461462rihpg1p
21461462riuck15
21461462rm0531t
21461462rvhg11r
21461462rwjep10
21461462rwjet19
21461462s0efw1w
21461462s9j4m1q
21461462s9vr51y
21461462sal281v
21461462sf5dj1z
21461462sgjz71u
21461462sltkn1s
21461462vtd4k2y
21461462vzooy3d
21461462w6pjd3u
21461462w727i2x
21461462w7eum2w4f4g5k5w65
21461462w8gs04h4i
21461462wakly2y4f4g4h4i5e5l5p69
21461462wgjj72z
21461462why3o30
21461462wmihm5l
21461462wn7ry2w5p69
21461462wnkes5e
21461462wvail2x2z303d3u5k5w65
21481482cm5fy0f
21481482cn7dj05
21481482crrq708
21481482ctiy00e
21481482cy3b40c
21481482d428q0b
21481482d6vdk07
21481482d6vdl01
21481482d780i03
21481482d7knw06
21481482d8ml302
21481482dadry04
21481482db31b09
21481482dbsbf0a
21481482dc4z40d
21481482dxwot0102030405060708090a0b0c0d0e0f
21491492c8wx501
21491492ctmpj03
21491492d0nix0609
21491492d105i050a
21491492d226q02
21491492d5kid0f0g
21491492d7ock040b
21491492ddna60d0e
21491492dggcv0c
21491492dhicy0708
21491492di7lo0102030405060708090a0b0c0d0e0f0g0h
21491492djysy0h
214c14c2jdh6j05
214c14c2jej3k02
214c14c2jjsqb0c
214c14c2jkunn0b
214c14c2jkuo304
214c14c2jl7ap0e
214c14c2jmlv906
214c14c2jmlva0a
214c14c2jod2p07
214c14c2jod2q0d
214c14c2jpezw08
214c14c2jr6dk0f
214c14c2jskxv0102030405060708090a0b0c0d0e
214c14c2kau6h09
214c14c2kdzyn030f
214c14c2kg3ti01
214c14c2tyhrc0g0h
214c14c2uh3kz0g0h
21wy1wy2ebxx7080a0d0g0h0i
21wy1wy2ecn7d090b0c0e0f
21wy1wy2fkw950j0k0l0m0n0o0p
21wy1wy2g6bew0k
21wy1wy2ghjz70j
21wy1wy2gox7a0a0b0h
21wy1wy2gzt3o0c
21wy1wy2h17nu0d0e0i
21wy1wy2h3bif0f
21wy1wy2hc3l008090g
21wy1wy2hhdfb0n
21wy1wy2i11dz0l
21wy1wy2idbuj0m
21wy1wy2ie13s0p
21wy1wy2ieqev0o
21wy1wy2jf96t03
21wy1wy2jlkqi05
21wy1wy2jupf107
21wy1wy2jvepq04
21wy1wy2k2fjs06
21wy1wy2k8r6001020304050607
21wy1wy2k9gfc01
21wy1wy2k9t1i02
21ys1ys2mlifn1s2b2o
21ys1ys2mvcfi1t
21ys1ys2n20mm1p1r1s252h
21ys1ys2n2dbn1u2b2g2l2o
21ys1ys2n7mvg2l
21ys1ys2n91j828
21ys1ys2n9e501n1o1p1q1r1t
21ys1ys2nag221y
21ys1ys2nbi0y1o1q
21ys1ys2ncjyp1n252h
21ys1ys2ndm0h2j
21ys1ys2ndyhw1u1w
21ys1ys2nugoc1v1w
21ys1ys2nwkix1x
21ys1ys2nwxdu2j
21ys1ys2nybpe1v2g
21ys1ys2o0fjg1x1y28
21ys1ys2r8ohj292m
21ys1ys2r9dt207
21ys1ys2rc6w706
21ys1ys2rpj4p01
21ys1ys2rybc62d2e
21ys1ys2sbb3i262i
21ys1ys2sdrl6272k
21ys1ys2sdrlc1z24292m
21ys1ys2sf65q202f
21ys1ys2sfvbg0203
21ys1ys2t31sp2d2e
21ys1ys2t8b2i0405
21ys1ys2t8bdw2a2n
21ys1ys2tcj691z202426272a2f2i2k2n
21ys1ys2txlfq0t0u
21ys1ys2tz0050r0s
21ys1ys2u0r6521
21ys1ys2u25si0p0q
21ys1ys2u60uc0p0q0r0s0t0u
21ys1ys2u8h5x03
21ys1ys2u96g50607
21ys1ys2u9j390102
21ys1ys2uaxti08
21ys1ys2uccbf23
21ys1ys2uuyfu0v0w
21ys1ys2uy46d1g1h1i2122232c
21ys1ys2uzvfs0v0w151617
21ys1ys2va20q0x0y0z101c1d1e1f1g1h1i1j1k1l1m
21ys1ys2vc5wh111213141516171j1k1l1m
21ys1ys2vjw1d18191a1b222c
21ys1ys2vmchp0x0y0z10
21ys1ys2vmci51112131418191a1b1c1d1e1f
21ys1ys2vyz3g05
21ys1ys2vzbqk04
21ys1ys2w963708
21ys1ys2wlter0a0j
21ys1ys2wvzz8090b0c0d0g0h0i0j0k
21ys1ys2x2biy0e
21ys1ys2xeym70k
21ys1ys2xymla0i
21ys1ys2y3w740h
21ys1ys2y4y4h0g
21ys1ys2yg6bd0n
21ys1ys2ymujn0m0n0o
21ys1ys2yo92y0o
21ys1ys2yqd010f0m
21ys1ys2yyfpc0f
21ys1ys2z5grq0a0c0d0e0l
21ys1ys2zh1xm0b0l
21ys1ys30kqe109
221o21o20irkp0e0u1b
221o21o20r7060a0q0x0y0z101112131415161718191a1b
221o21o213u4m060o141j
221o21o2158p2070p151k
221o21o21a5ou040m121h
221o21o21bwvr09171m1t
221o21o21gh8c080h0i0j0k0l0m0n0o0p0q0r0s0t0u0v0w161l1t
221o21o21gh8q050n131i1r
221o21o21hvs70d0t1a1p
221o21o21koye0h0x1c
221o21o21le8k0k101f
221o21o21nhzc0g0w1q1u
221o21o21nuqc030405060708090a0b0c0d0e0f0g0j0z1e1r1s
221o21o21o7dc0l111g
221o21o21p99w0b0r181n1s
221o21o21r0ha0c0s191o
221o21o21rppr0f0v1c1d1e1f1g1h1i1j1k1l1m1n1o1p1q1u
221o21o21zsk6030i0y1d
221o21o2510f102
221o21o2522cg01
221o21o253gx20102
]]
local surveyBuckets={}
local surveyOffset=1
while surveyOffset<=#surveyBucketBlob do
 surveyBuckets[#surveyBuckets+1]=surveyOffset
 surveyOffset=assert(string.find(surveyBucketBlob,"\n",surveyOffset,true))+1
end
local function atlasKey(value,width)
 local chars="0123456789abcdefghijklmnopqrstuvwxyz"
 local result=""
 for n=1,width do
  local i=value%36+1
  result=string.sub(chars,i,i)..result
  value=math.floor(value/36)
 end
 if value==0 then return result end
end
local function atlasBucket(side,fromMap,toMap,I,J)
 if I<0 or J<0 or I>=16384 or J>=16384 then return nil end
 local a,b=atlasKey(fromMap,3),atlasKey(toMap,3)
 if not a or not b then return nil end
 local key=tostring(side)..a..b..atlasKey(I*16384+J,6)
 local lo,hi=1,#surveyBuckets
 while lo<=hi do
  local m=math.floor((lo+hi)/2)
  local off=surveyBuckets[m]
  local test=string.sub(surveyBucketBlob,off,off+12)
  if test<key then lo=m+1
  elseif test>key then hi=m-1
  else
   local finish=surveyBuckets[m+1] and surveyBuckets[m+1]-2 or #surveyBucketBlob-1
   return string.sub(surveyBucketBlob,off+13,finish)
  end
 end
end
local function surveyedLeg(from,to,checkOnly,pinTarget,objectiveAlternative,typedNative,narrowRecovery)
    local packed=AT.GetPackedNativeSurveyHeader and AT.NQTDB and not rawget(AT.NQTDB,"NativeSurveyLegs") and not rawget(AT.NQTDB,"HordeNativeSurveyLegs")
    local r,store
    if from and to and packed then r,store=AT.GetPackedNativeSurveyHeader(from.map,playerSide())
    elseif not packed then
    r=from and to and AT.NQTDB and AT.NQTDB.NativeSurveyLegs and AT.NQTDB.NativeSurveyLegs[from.map]
    if from and to and playerSide()==2 and AT.NQTDB and AT.NQTDB.HordeNativeSurveyLegs then r=AT.NQTDB.HordeNativeSurveyLegs[from.map] or r end
    end
    if not r or playerSide()~=r.side then return end
    local build=geometryEvidenceBuild()
    if (issecretvalue and issecretvalue(build)) or build~=r.build then return end
    local indoors,instance=call(IsIndoors),call(IsInInstance)
    if (issecretvalue and (issecretvalue(indoors) or issecretvalue(instance))) or indoors~=false or instance~=false then return end
    local w,x,y=project(from);local W,X,Y=project(to)
    if w~=r.world or W~=w or not finite(x) or not finite(X) then return end
    local cell=TILE/256
    local function index(x,y)return floor((32*TILE-y)/cell),floor((32*TILE-x)/cell) end
    local i,j=index(x,y);local I,J=index(X,Y)
    local restart=pinTarget and r.world==0 and r.build=="71139" and from.map==1425 and to.map==1425
        and hinterlandsFineRestart(i,j,I,J)
    if pinTarget and r.build=="71139" and r.world==1 and from.map==1445 and to.map==1445 then restart=dustwallowFineRestart(i,j,I,J) end
    if pinTarget and r.side==2 and r.build=="71139" and r.world==1 and from.map==1442 and to.map==1442 then restart=stonetalonFineRestart(i,j,I,J) end
    if pinTarget and r.world==1 and r.build=="71139" and from.map==1441 and to.map==1413
        and I==9321 and J==10474 then
        -- The original exact center and only the explicitly indexed surveyed dry centers.
        -- A neighboring projected pin/floor must not inherit the suffix.
        local cx,cy=32*TILE-(j+.5)*cell,32*TILE-(i+.5)*cell
        if i==9321 and j==10499
            or (marshRimNorthbound[4][i*16384+j] and (x-cx)^2+(y-cy)^2<=.2^2) then
            restart=marshRimNorthbound
        end
    end
    if pinTarget and r.world==1 and r.build=="71139" and from.map==1413 and to.map==1441
        and I==9321 and J==10501 then
        local cx,cy=32*TILE-(j+.5)*cell,32*TILE-(i+.5)*cell
        local start=marshRimSouthbound[1]
        if (i==start[1] and j==start[2] or marshRimSouthbound[4][i*16384+j])
            and (x-cx)^2+(y-cy)^2<=.2^2 then
            restart=marshRimSouthbound
        end
    end
    local legs
    if packed then
        local bucket=atlasBucket(r.side,from.map,to.map,I,J)
        legs=AT.GetPackedNativeSurveyLegs(r,store,bucket)
    else legs=r.legs end
    if not legs then return end
    for n=1,#legs+(restart and 1 or 0) do
        local leg=legs[n] or restart
        local selendra=not pinTarget and selendraReadyPin(r,from,leg)
        local halloran=not pinTarget and halloranReadyPin(r,from,leg)
        local sunchaser=not pinTarget and sunchaserReadyPin(r,from,leg)
        local readyPin=selendra or halloran or sunchaser
        local soil
        if leg.soil and not pinTarget and not objectiveAlternative and from.map==1449 and to.map==1449
            and call(exactItemPending,leg.soil,leg.soil==3764 and 380640 or 380578,11018,20,true)==true then
            local ox,oy=call(C_QuestLog.GetNextWaypointForMap,leg.soil,to.map)
            soil=finite(ox) and finite(oy) and abs(ox-to.x)<1e-7 and abs(oy-to.y)<1e-7
        end
        local gelkis=not pinTarget and not objectiveAlternative and I==6939 and J==9207 and gelkisShardPin(r,from,to,leg)
        local bandana=not pinTarget and not objectiveAlternative and from.map==1429 and willemBandanaPin(r,from,to,leg)
        local grog
        if leg.grog==580 and not pinTarget and not objectiveAlternative and from.map==1425 and to.map==1425
            and call(exactItemPending,580,380447,3900,12,true)==true then
            local ox,oy=call(C_QuestLog.GetNextWaypointForMap,580,to.map)
            grog=finite(ox) and finite(oy) and abs(ox-to.x)<1e-7 and abs(oy-to.y)<1e-7
        end
        local fungal
        if leg.fungal==848 and r.side==2 and not pinTarget and not objectiveAlternative and from.map==1413 and to.map==1413
            and call(exactItemPending,848,380742,5012,4,true)==true then
            local ox,oy=call(C_QuestLog.GetNextWaypointForMap,848,to.map)
            fungal=finite(ox) and finite(oy) and abs(ox-to.x)<1e-7 and abs(oy-to.y)<1e-7
        end
        local itemSurvey,itemSurveySpec
        if leg.activeItem and not pinTarget and (not objectiveAlternative or typedNative) then
            local spec=exactSurveySpec(leg.activeItem,leg.activeGoal)
            itemSurveySpec=spec
            if spec and (not spec[5] or spec[5]==r.side) and from.map==spec[4] and to.map==spec[4]
                and call(exactItemPending,leg.activeItem,spec[1],spec[2],spec[3],true,spec[6])==true then
                local ox,oy=call(C_QuestLog.GetNextWaypointForMap,leg.activeItem,to.map)
                itemSurvey=finite(ox) and finite(oy) and abs(ox-to.x)<1e-7 and abs(oy-to.y)<1e-7
            end
        end
        if (not narrowRecovery or leg.pinOnly and not leg.questOnly and not leg.activeItem
                and not leg.grog and not leg.fungal and not leg.soil and not leg.returnQuest
                and not leg.reverseObjectiveQuest and not leg.reverseObjectiveOnly
                and type(leg[3])=="table" and #leg[3]<=96)
            and (not typedNative or itemSurvey and type(leg[3])=="table" and #leg[3]<=128) and (not leg.activeItem or itemSurvey)
            and (not leg.fungal or fungal) and (not leg.grog or grog) and (not leg.soil or soil)
            and (not leg.pinOnly or pinTarget or readyPin or gelkis or bandana) and (not leg.questOnly or not pinTarget)
            and (not objectiveAlternative or not (leg.returnQuest or readyPin)) then
        local a,b=leg[1],leg[2]
        if not(a and b and leg[4]) then return end
        local member=not narrowRecovery and leg[4][i*16384+j]
        local rev,first,expectedZ,midX,midY,tail
        for n=1,2 do
            local reverse=n==2;local src,dst=reverse and b or a, reverse and a or b
            local sourceMap,targetMap
            if leg.maps then sourceMap=leg.maps[reverse and 2 or 1];targetMap=leg.maps[reverse and 1 or 2] end
            local charts=(sourceMap and from.map==sourceMap and to.map==targetMap) or (not sourceMap and from.map==to.map)
            local exactRadius=narrowRecovery and .03 or .2
            local exact=I==dst[1] and J==dst[2] and (X-dst[4])^2+(Y-dst[5])^2<=exactRadius^2
            local chain
            if not exact and pinTarget and leg.pinPads and not narrowRecovery then
                local pad=leg.pinPads[reverse and 1 or 2]
                local cx,cy=32*TILE-(J+.5)*cell,32*TILE-(I+.5)*cell
                local k,root=I*16384+J,dst[1]*16384+dst[2]
                if pad and pad[k] and (X-cx)^2+(Y-cy)^2<=.8^2 then
                    -- Only an unambiguous physically sampled destination is valid.
                    -- Walk the measured reciprocal parents; never bridge the pad.
                    local nodes={}
                    for step=1,32 do
                        if k==root and pad[k]==-1 then chain=nodes;break end
                        local parent=pad[k]
                        if not parent or parent<0 then break end
                        local i,j=floor(k/16384),k%16384
                        if abs(i-floor(parent/16384))+abs(j-parent%16384)~=1 then break end
                        nodes[#nodes+1]={32*TILE-(j+.5)*cell,32*TILE-(i+.5)*cell}
                        k=parent
                    end
                end
            end
            local authorizedReturnReverse=false
            if reverse and charts and exact and leg.reverseObjectiveQuest and not pinTarget
                and (i==src[1] and j==src[2] and (x-src[4])^2+(y-src[5])^2<=.2^2 or member and j==13773 and (i==8220 or i==8221)) then
                -- A reciprocal survey can leave this exact floor for an independently live objective.
                -- Never authorize a pin, the ready/Guide phases, or a guessed objective center.
                local quest,source=call(AT.GetWalkingNavigationID)
                if finite(quest) and quest==leg.reverseObjectiveQuest and (not issecretvalue or not issecretvalue(source))
                    and (source=="selected" or source=="hud" or source=="nearby" or source=="watched" or source=="order")
                    and C_QuestLog then
                    local held=call(C_QuestLog.IsOnQuest,quest)
                    local ready=call(AT.IsQuestTurnInNavigation,quest)
                    if (not issecretvalue or (not issecretvalue(held) and not issecretvalue(ready)))
                        and held==true and ready==false then
                        local ox,oy=call(C_QuestLog.GetNextWaypointForMap,quest,to.map)
                        authorizedReturnReverse=finite(ox) and finite(oy) and abs(ox-to.x)<1e-7 and abs(oy-to.y)<1e-7
                    end
                end
            end
            if charts and (not leg.reverseObjectiveOnly or authorizedReturnReverse)
                and (not leg.forwardOnly or not reverse or authorizedReturnReverse) and (exact or chain) then
                if i==src[1] and j==src[2] and (x-src[4])^2+(y-src[5])^2<=exactRadius^2 then
                    rev,first,expectedZ=reverse,reverse and #leg[3] or 1,src[3]
                elseif member then
                    local cx,cy=32*TILE-(j+.5)*cell,32*TILE-(i+.5)*cell
                    if (x-cx)^2+(y-cy)^2<=.8^2 then
                        rev,first,expectedZ,midX,midY=reverse,reverse and member[1] or member[2],member[3],cx,cy
                    end
                end
                if rev~=nil then tail=chain;break end
            end
        end
        if rev~=nil and (gelkis and call(exactItemPending,96010,471807,255657,1)~=true
            or bandana and call(exactItemPending,18,381191,752,12,true)~=true) then rev=nil end
        if rev~=nil and (leg.returnQuest or readyPin) and not pinTarget then
            -- A stale objective can retain the exact NPC point after transition.
            -- A signed return is separate from active or Guide point selection.
            local quest,source=call(AT.GetWalkingNavigationID)
            local matches=finite(quest) and (selendra and quest==7064 or halloran and (quest==471 or quest==484)
                or sunchaser and quest==77 or not readyPin and acceptsSurveyReturn(leg,quest,from.map))
            if not matches
                or source=="guide" or source=="waypoint" or call(AT.IsQuestTurnInNavigation,quest)~=true then rev=nil end
        end
        if rev~=nil then
            local px,py,z,world=call(UnitPosition,"player")
            if not(finite(px) and finite(py) and finite(z) and finite(world) and world==w and (px-x)^2+(py-y)^2<.02^2 and abs(z-expectedZ)<=(narrowRecovery and .8 or 2)) then return end
            local D=data(from);local h=factionHazards(w)
            if not D or D.navigationBuild~=tonumber(build) or not h then return end
            if checkOnly then return true end
            local p,c,d={from},{0},0
            local function push(X,Y,v)
                if intersects(h.rows,x,y,X,Y) then return false end
                local dl=sqrt((X-x)^2+(Y-y)^2)
                if dl>.00001 then
                    local projected=v or projectOut(w,X,Y,from.map) or (leg.maps and projectOut(w,X,Y,to.map))
                    if not projected then return false end
                    d=d+dl;p[#p+1]=projected;c[#p]=d
                end
                x,y=X,Y;return true
            end
            if midX and not push(midX,midY) then return end
            for k=first,rev and 1 or #leg[3],rev and -1 or 1 do
                local v=leg[3][k]
                if not push(v[1],v[2]) then return end
            end
            if tail then
                for k=#tail,1,-1 do if not push(tail[k][1],tail[k][2]) then return end end
            end
            if not push(X,Y,to) or #p<2 then return end
            return {waypoints=p,cumulativeYards=c,yards=d,navVersion=api.NavVersion(),roadAware=false,targetIndex=1,questSurveyPhase=bandana and "northshire-bandana" or gelkis and "gelkis-shard" or soil and "ungoro-soil" or grog and "lost-grog" or fungal and "barrens-fungal-spores" or itemSurvey and (itemSurveySpec[5] and "exact-objective-survey" or "exact-item-survey") or nil,
                questSurveySide=(gelkis or soil or grog or fungal or itemSurvey) and r.side or nil, questSurveyItemQuest=itemSurvey and leg.activeItem or nil,questSurveyItemGoal=itemSurvey and leg.activeGoal or nil}
        end
        end
    end
end


-- The bundled #906 marker and the separately surveyed Thork stand are
-- different points in the same layered cell. Keep the quest marker and
-- reuse only the already-certified walk to the observed interaction stand.
local function thorkCanonicalApproach(from,to,checkOnly,pinTarget)
    if pinTarget or not from or not to or from.map~=1413 or to.map~=1413
        or not finite(to.x) or not finite(to.y) or abs(to.x-.5154)>1e-7 or abs(to.y-.3089)>1e-7
        or call(IsIndoors)~=false or call(IsInInstance)~=false or playerSide()~=2
        or geometryEvidenceBuild()~="71139" then return end
    local id,source=call(AT.GetWalkingNavigationID)
    if not finite(id) or id~=906 or issecretvalue and issecretvalue(source)
        or source=="guide" or source=="waypoint" or call(AT.IsQuestTurnInNavigation,906)~=true then return end
    local Q=C_QuestLog
    if not Q or call(Q.IsOnQuest,906)~=true or call(Q.IsQuestDisabledForSession,906)==true then return end
    local ready=call(Q.ReadyForTurnIn,906)
    if ready~=true and ready~=1 then return end
    local refs=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[906]
    local r=type(refs)=="table" and #refs==1 and refs[1]
    if not (r and r[1]==1413 and r[2]==.5154 and r[3]==.3089 and r[4]==1 and r[5]==3429 and r[6]==2) then return end
    local rows=call(Q.GetQuestObjectives,906)
    local o=type(rows)=="table" and (not issecretvalue or not issecretvalue(rows)) and #rows==1 and rows[1]
    if type(o)~="table" or issecretvalue and issecretvalue(o) or not finite(o.itemID) or o.itemID~=5072
        or not finite(o.numRequired) or o.numRequired~=1 or not finite(o.numFulfilled) or o.numFulfilled~=1
        or issecretvalue and (issecretvalue(o.finished) or issecretvalue(o.objectiveID) or issecretvalue(o.type) or issecretvalue(o.itemId))
        or o.finished~=true or o.type~="item" then return end
    if o.objectiveID~=nil and (not finite(o.objectiveID) or o.objectiveID~=381103) then return end
    if o.itemId~=nil and (not finite(o.itemId) or o.itemId~=5072) then return end
    local stand=projectOut(1,-471.5,-2600.3,1413)
    if not stand or stand.map~=1413 then return end
    local path=surveyedLeg(from,stand,checkOnly,false)
    if checkOnly or not path then return path end
    local world,x,y=project(from)
    local _,_,z=call(UnitPosition,"player")
    if not (finite(world) and finite(x) and finite(y) and finite(z)) then return end
    -- Reuse the signed-floor cache invalidation used by the map and minimap.
    path.signedAlternative={side=2,map=1413,world=world,worldX=x,worldY=y,z=z}
    path.nearbyApproach=true
    path.verifiedTurnInApproach=true
    return path
end

function api.WalkPath(_,from,to,callback,onWork,pinTarget)
    local leg=surveyedLeg(from,to,false,pinTarget) or thorkCanonicalApproach(from,to,false,pinTarget);if leg then callback(leg);return function()end end
    local D,sx,sy,witness=startCell(from)
    local tx,ty=transform(D,to,false)
    if not(sx and tx) then return nil,"offmesh" end
    local h=factionHazards(D.world)
    if not approachSafe(D,h,from,sx,sy) or not approachSafe(D,h,to,tx,ty) then return nil,"hostile_settlement" end
    if cutSeparated(D,sx,sy,tx,ty) then return nil,"hostile_settlement" end
    local ok,contours=exactConnection(D,sx,sy,tx,ty)
    if not ok then return nil,"unreachable" end
    local projectDirect=pinTarget and not witness and not contours
    return beginPath(D,sx,sy,tx,ty,from,{to},callback,nil,onWork,contours,nil,witness,nil,nil,pinTarget and not witness,
        projectDirect and call(AT.IsNavigationColdForwardPin,to)==true,projectDirect)
end
-- Direction is a search order, never a new terrain edge. Ordinary dry
-- group adjacency, contours and faction cuts used here are reciprocal.
local function reverseWitness(D,from,to,sx,sy,tx,ty,build)
    local all=AT.NQTDB and AT.NQTDB.MapPinReverseSearch
    local current=all and all[D.world]
    if not current or current.build~=build or D.navigationBuild~=tonumber(build)
        or D.cells~=67 or not D.endpointFlags2 then return false end
    local X,Y=D.tx*D.cells,D.ty*D.cells
    for _,r in ipairs(current.rows or {}) do
        if r[1]==from.map and r[2]==to.map and r[4]==sx+X and r[5]==sy+Y
            and r[6]==tx+X and r[7]==ty+Y
            and component(D,sx,sy)==r[3] and component(D,tx,ty)==r[3] then
            if r[9]==nil then return true end
            local side=playerSide()
            local a,_,layer,narrow=bits(D,sx,sy)
            local b,_,goalLayer,goalNarrow=bits(D,tx,ty)
            if (side==1 or side==2) and (r[8]==0 or r[8]==side)
                and a and b and not (layer or narrow or goalLayer or goalNarrow)
                and call(IsIndoors)==false and call(IsInInstance)==false then
                -- Reordering is allowed only when both endpoints still
                -- belong to their original dry cells, and the real start
                -- is known to be on the surveyed surface.
                local w,x,y=project(from)
                local px,py,pz,pw=call(UnitPosition,"player")
                if w==D.world and finite(pw) and pw==w and finite(px) and finite(py) and finite(pz)
                    and (x-px)^2+(y-py)^2<=.5^2 and abs(pz-r[9])<=2 then return r end
            end
        end
    end
    return false
end

local function solveReversePin(D,from,to,sx,sy,tx,ty,callback,onWork,singlePass,profiled)
    local stopped,job=false,nil
    local authority=profiled and singlePass and {origin=from,goal=to} or nil
    job=beginPath(D,tx,ty,sx,sy,to,{from},function(path,why,winner,projectionReady)
        if stopped then return end
        if not path then
            -- Old exact query keeps its legacy fallback. The new cohort
            -- selects order up front with only one ordinary search budget.
            if why=="budget" and not singlePass then job=beginPath(D,sx,sy,tx,ty,from,{to},callback,nil,onWork)
            else callback(nil,why,winner,projectionReady) end
            return
        end
        local n=#path.waypoints
        local points,costs={},{}
        local function copy()
            if stopped then return end
            if authority and authority.stillCurrent and not authority.stillCurrent() then
                callback(nil,"projection",winner);return
            end
            if onWork then onWork() end
            for _=1,64 do
                if n<1 then
                    if authority and authority.stillCurrent and not authority.stillCurrent() then
                        callback(nil,"projection",winner);return
                    end
                    path.waypoints,path.cumulativeYards=points,costs
                    callback(path)
                    return
                end
                points[#points+1]=path.waypoints[n]
                costs[#costs+1]=path.yards-path.cumulativeYards[n]
                n=n-1
            end
            C_Timer.After(0,copy)
        end
        copy()
    end,nil,onWork,nil,nil,nil,nil,profiled,profiled,profiled and call(AT.IsNavigationColdForwardPin,to)==true,authority)
    return function() stopped=true;if job then job() end end
end


-- A manually selected 2D pin can match a signed floor witness while the
-- coarser grid still excludes that exact cell as a walking endpoint.
-- Only return the verified stand; never set or replace the clicked pin.
local function knownPinApproach(D,from,to,build)
    local all=AT.NQTDB and AT.NQTDB.MapPinApproachWitnesses
    local src=all and all[D.world]
    if not(src and src.build==build and D.navigationBuild==tonumber(build)
        and D.cells==67 and D.endpointFlags2 and from and to
        and src.charts[from.map] and to.map==src.map) then return end
    local world,x,y=project(to)
    if world~=D.world then return end
    local step=TILE/D.cells
    local u,v=floor(x/step-D.tx*D.cells),floor(y/step-D.ty*D.cells)
    local mask,_,layered,narrow=bits(D,u,v)
    if layered or mask and not narrow then return end
    local h=factionHazards(world)
    for _,r in ipairs(src.rows) do
        -- The static data proves a point on one floor, not every spot in
        -- its coarse cell. A clicked pin must match that same observation.
        if (x-r[1])^2+(y-r[2])^2<=.25^2 then
            local I,J=r[3]-D.tx*D.cells,r[4]-D.ty*D.cells
            local m,_,stacked,only=bits(D,I,J)
            if not m or stacked or only or component(D,I,J)~=r[5] then return end
            local ax,ay=cellCenter(D,I,J)
            if (ax-x)^2+(ay-y)^2>16^2 then return end
            if h then
                local a,b=ax,ay
                for _,q in ipairs(r[6]) do
                    if intersects(h.rows,a,b,q[1],q[2]) then return nil,"hostile_settlement" end
                    a,b=q[1],q[2]
                end
                if intersects(h.rows,a,b,x,y) then return nil,"hostile_settlement" end
            end
            local p=projectOut(world,ax,ay,to.map)
            if not p then return nil,"projection" end
            local gi,gj=transform(D,p,false)
            if gi==I and gj==J then return p end
            return nil,"projection"
        end
    end
end


-- Exact manual pins can span several independently proven terrain gates.
-- Solve each same-component foot leg with its own existing atlas/budget.
-- The user and pin are never moved to an intermediate anchor.
-- A small set of known hostile detours can exceed the goal-directed
-- budget when searched as one leg. This signed relay is a goal on the
-- existing graph, not a new edge, larger budget or relaxed faction rule.
local function pinGuardRelay(D,from,to,sx,sy,tx,ty,build)
    local rows=AT.NQTDB and AT.NQTDB.MapPinGuardRelay
    local rule=rows and rows[D.world]
    if not rule or playerSide()~=rule.faction or D.navigationBuild~=tonumber(build)
        or rule.build~=build or D.topologyProof~=rule.topology or D.cells~=67 or not D.endpointFlags2 then return end
    local X,Y=D.tx*D.cells,D.ty*D.cells
    local function endpoint(point,x,y,r)
        return point.map==r[1] and x+X==r[2] and y+Y==r[3] and component(D,x,y)==rule.component
    end
    if not (endpoint(from,sx,sy,rule.a) and endpoint(to,tx,ty,rule.b)
        or endpoint(from,sx,sy,rule.b) and endpoint(to,tx,ty,rule.a)) then return end
    local h,g=factionHazards(D.world),rule.guard
    if not h then return end
    local stillBlocked
    for _,r in ipairs(h.rows) do
        if r[1]==g[1] and r[2]==g[2] and r[3]==g[3] and r[4]==g[4] and r[5]==g[5] then
            stillBlocked=true;break
        end
    end
    if not stillBlocked then return end
    local m,i,j=rule.relay[1],rule.relay[2]-X,rule.relay[3]-Y
    local mask,z,layer,narrow=bits(D,i,j)
    if not mask or z~=rule.relay[4] or layer or narrow or component(D,i,j)~=rule.component then return end
    local x,y=cellCenter(D,i,j)
    local anchor=projectOut(D.world,x,y,m)
    if not anchor or anchor.map~=m then return nil,"projection" end
    if not approachSafe(D,h,from,sx,sy) or not approachSafe(D,h,to,tx,ty)
        or not approachSafe(D,h,anchor,i,j)
        or cutSeparated(D,sx,sy,i,j) or cutSeparated(D,tx,ty,i,j)
        or cutSeparated(D,sx,sy,tx,ty) then return nil,"hostile_settlement" end
    return anchor,i,j
end

local function solveGuardRelay(D,from,to,sx,sy,tx,ty,anchor,i,j,callback,onWork)
    local cancelled,sub=false,nil
    local function second(a,why)
        if cancelled then return end
        if not a then callback(nil,why);return end
        -- Solve the second leg from the original pin toward the relay.
        -- The same reciprocal dry edges and guard rectangles apply in reverse.
        sub=beginPath(D,tx,ty,i,j,to,{anchor},function(b,reason)
            if cancelled then return end
            if not b then callback(nil,reason);return end
            local n=#b.waypoints-1 -- the common relay is already last in leg one
            local function join()
                if cancelled then return end
                if onWork then onWork() end
                for _=1,64 do
                    if n<1 then
                        a.yards=a.cumulativeYards[#a.cumulativeYards];callback(a);return
                    end
                    a.waypoints[#a.waypoints+1]=b.waypoints[n]
                    a.cumulativeYards[#a.cumulativeYards+1]=a.yards+b.yards-b.cumulativeYards[n]
                    n=n-1
                end
                C_Timer.After(0,join)
            end
            join()
        end,nil,onWork,nil,true)
    end
    sub=beginPath(D,sx,sy,i,j,from,{anchor},second,nil,onWork,nil,true)
    return function() cancelled=true;if sub then sub() end end
end



-- Admit an in-motion start only on the first reciprocal ordinary edge
-- of an opt-in signed feeder. This is a line segment, not a cell or a radius.
local dryFeederTopology={
    [0]="82b91bc86c642615a686c338150cfb2d57a878ea578b20e24cfbdd532ff885f4",
    [1]="709e75820390ed725deb8c41be51b9042ec78ba3b7a3ce0c290f4cbbec0a6b6b",
}
local function dryFeederPrefix(D,r,pair,from,to,x,y,side)
    local k=pair.originEdge
    if not (finite(k) and dx[k] and r[6]==side and (side==1 or side==2)
        and D.topologyProof==dryFeederTopology[D.world]
        and pair.exactChartRoundTrip and type(pair.originFloors)=="table") then return end
    local a,b=pair[1],pair[2]
    local z=pair.originFloors[1]
    if not finite(z) then return end
    local step=TILE/D.cells
    local vx,vy=dx[k]*step,dy[k]*step
    local l=vx*vx+vy*vy
    local function t(u,v)
        u,v=u-a,v-b
        local q=(u*vx+v*vy)/l
        -- Stop short of the half-edge/cell boundary. Numerical tolerance
        -- covers only rounding of stock float vectors (1.5 mm in world yards).
        if q>.004 and q<.449999 and (u-q*vx)^2+(v-q*vy)^2<=.0015^2 then return q end
    end
    if not t(x,y) then return end
    local world,map=D.world,from.map
    local i,j=floor(a/step-D.tx*D.cells),floor(b/step-D.ty*D.cells)
    local X,Y=cellCenter(D,i,j)
    if (X-a)^2+(Y-b)^2>1e-10 then return end
    local I,J=i+dx[k],j+dy[k]
    local opposite=k<=4 and (k%2==1 and k+1 or k-1) or 13-k
    local chartAPI=C_Map
    local function zone(point)
        local chart=call(chartAPI.GetMapInfo,point.map)
        local kind=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if not chart or issecretvalue and issecretvalue(chart) or type(chart)~="table" then return false end
        local dataID,typeID,parent=rawget(chart,"mapID"),rawget(chart,"mapType"),rawget(chart,"parentMapID")
        return finite(dataID) and dataID==point.map and finite(typeID) and typeID==kind
            and finite(parent) and parent==(world==0 and 1415 or 1414)
    end
    local function inverse(p,x,y)
        local restored=projectOut(world,x,y,p.map)
        if not restored or abs(restored.x-p.x)>.000001 or abs(restored.y-p.y)>.000001 then return false end
        local w,X,Y=project(restored)
        return w==world and (X-x)^2+(Y-y)^2<=.002^2
    end
    local function proof(completing)
        if not (rawequal(C_Map,chartAPI) and geometryEvidenceBuild()=="71139"
            and data(from)==D and playerSide()==side and zone(from) and zone(to)) then return end
        local indoors,instance=call(IsIndoors),call(IsInInstance)
        if issecretvalue and (issecretvalue(indoors) or issecretvalue(instance)) then return end
        if indoors~=false or instance~=false then return end
        local best=call(chartAPI.GetBestMapForUnit,"player")
        if not finite(best) or best~=map then return end
        local mask,h,layer,narrow=bits(D,i,j)
        local other,H,stacked,hard=bits(D,I,J)
        if not mask or not other or h~=z or H~=z or layer or stacked or narrow or hard
            or floor(mask/2^(k-1))%2~=1 or floor(other/2^(opposite-1))%2~=1
            or component(D,i,j)~=r[7][1] or component(D,I,J)~=r[7][1] or cutSeparated(D,i,j,I,J) then return end
        local hazards=factionHazards(world)
        if not hazards or intersects(hazards.rows,a,b,a+vx,b+vy) then return end
        local native=call(chartAPI.GetPlayerMapPosition,map,"player")
        if not native or issecretvalue and issecretvalue(native) then return end
        local u,v=call(native.GetXY,native)
        if not (finite(u) and finite(v) and u>=0 and u<=1 and v>=0 and v<=1) then return end
        local p={map=map,x=u,y=v}
        local w,rx,ry=project(p)
        if w~=world then return end
        local px,py,pz,pw=call(UnitPosition,"player")
        if not finite(px) or not finite(py) or not finite(pz) or not finite(pw)
            or pw~=world or abs(pz-z)>.8 or (px-rx)^2+(py-ry)^2>.002^2
            or not t(px,py) then return end
        local q=t(rx,ry)
        if not q or not inverse(p,rx,ry) then return end
        if completing then
            local tw,tx,ty=project(to)
            if tw~=world or (tx-pair[3])^2+(ty-pair[4])^2>=.02^2 or not inverse(to,tx,ty) then return end
        end
        return p,q,rx,ry
    end
    local _,q,rx,ry=proof()
    if not q or (rx-x)^2+(ry-y)^2>.002^2 then return end
    return function(points,cumulative)
        -- If the underlying ordinary solve selected a different first edge,
        -- do not walk back to the old witness. Retain no stale partial path.
        if #points<2 or #points>256 or points[1].map~=map or points[2].map~=map then return false end
        local w,x,y=project(points[1])
        local W,X,Y=project(points[2])
        local cost=costs[k]*step/UNIT
        if w~=world or W~=world or (x-a)^2+(y-b)^2>.002^2
            or (X-a-vx)^2+(Y-b-vy)^2>.002^2 or abs(cumulative[2]-cost)>1e-7 then return false end
        local live,q=proof(true)
        if not q then return false end
        local trim=q*cost
        points[1]=live
        for n=2,#cumulative do cumulative[n]=cumulative[n]-trim end
        return true
    end
end

-- A signed exact pin scope uses either one chart or an ordered chart pair.
-- Coordinates remain bound to their corresponding chart when reversed.
local function matchesPinWitness(r,D,from,to,side)
    local scope=r[11]
    if type(scope)~="table" or type(scope[2])~="table" or r[9]~="exact-pair"
        or (r[6] and r[6]~=side) then return false end
    local a,b=scope[1],scope[1]
    if type(a)=="table" then a,b=a[1],a[2] end
    if not (finite(a) and finite(b)) then return false end
    local forward=from.map==a and to.map==b
    local reverse=from.map==b and to.map==a
    if not (forward or reverse) then return false end
    local w,x,y=project(from)
    local W,X,Y=project(to)
    if w~=D.world or W~=D.world then return false end
    local function exact(u,v,A,B) return (u-A)^2+(v-B)^2<.02^2 end
    for _,pair in ipairs(scope[2]) do
        if type(pair)=="table" then
            local u,v,U,V=unpack(pair)
            if finite(u) and finite(v) and finite(U) and finite(V) then
                local f=forward and exact(x,y,u,v) and exact(X,Y,U,V)
                local b=reverse and exact(x,y,U,V) and exact(X,Y,u,v)
                local prefix
                if not (f or b) and forward and pair.originEdge and exact(X,Y,U,V) then
                    prefix=dryFeederPrefix(D,r,pair,from,to,x,y,side)
                    f=prefix~=nil
                end
                if f or b then
                    local stockSource
                    if pair.exactChartRoundTrip then
                        local g=r[7]
                        local certified=D.world==0 and from.map==1421 and to.map==1420 and f
                            and type(g)=="table" and r[6]==nil
                            and (g[1]==15494 and r[1]==102 and r[2]==27
                                  and (g[2]==15805 and r[3]==107 and r[4]==24 or g[2]==16194 and r[3]==131 and r[4]==27)
                                 or g[1]==15805 and r[1]==128 and r[2]==22 and g[2]==16194 and r[3]==131 and r[4]==27)
                        local function observedZone(p,u,v,classifyBlank)
                            local chart=call(C_Map.GetMapInfo,p.map)
                            local kind=(not issecretvalue or not issecretvalue(chart))
                                and type(chart)=="table" and rawget(chart,"mapType")
                            local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
                            if not finite(kind) or kind~=zone then return false end
                            local inverse,_,blank,zero=projectOut(w,u,v,p.map,classifyBlank,classifyBlank)
                            return inverse~=nil and abs(inverse.x-p.x)<=.000001 and abs(inverse.y-p.y)<=.000001,
                                blank==true or zero==true
                        end
                        local origin,blank=observedZone(from,x,y,certified)
                        if not origin then
                            -- A positive contradictory inverse must still
                            -- fail. Only the existing precise stock-overview
                            -- proof can replace a cleanly missing source here.
                            local function signedGoal()
                                local info=call(C_Map.GetMapInfo,to.map)
                                if type(info)~="table" or issecretvalue and issecretvalue(info) then return false end
                                local id,parent=rawget(info,"mapID"),rawget(info,"parentMapID")
                                return finite(id) and id==1420 and finite(parent) and parent==1415
                                    and call(C_Map.IsCityMap,to.map)==false and observedZone(to,X,Y)
                            end
                            if prefix or not certified or not blank or not signedGoal() then return false end
                            stockSource=call(AT.GetManualStockGatewayOriginWitness,from,to)
                            if not stockSource then return false end
                            prefix=function()
                                return playerSide()==side and stockSource() and signedGoal()
                            end
                        elseif not observedZone(to,X,Y) then return false end
                    end
                    -- Optional live-floor witnesses bind a surveyed two-leg
                    -- composition to the exact outdoor origin in either direction.
                    local floors=pair.originFloors
                    if floors~=nil and (not prefix or stockSource) then
                        local z=type(floors)=="table" and floors[f and 1 or 2]
                        local function occupiedFloor()
                            local px,py,pz,pw=call(UnitPosition,"player")
                            return finite(z) and finite(px) and finite(py) and finite(pz)
                                and finite(pw) and pw==w and exact(px,py,x,y) and abs(pz-z)<=.8
                                and call(IsIndoors)==false and call(IsInInstance)==false
                        end
                        if not occupiedFloor() then return false end
                        if stockSource then
                            local verify=prefix
                            prefix=function()return verify() and occupiedFloor() end
                        end
                    end
                    if pair.terminalTail and not f and pair.reverseTerminalWitness~=true then return false end
                    return true,prefix,pair.terminalTail
                end
            end
        end
    end
    return false
end

-- An optional same-component native edge. Keep the ordinary graph and
-- existing contours available, so the planner can still choose a lower cost.
local packedShortcutChecks=setmetatable({}, {__mode="k"})
-- This is numeric membership in an already signed first segment, not a
-- proximity snap. Never use it for the destination, another segment, a
-- shifted pin, or a route without an explicit endcap proof.
local function onNativePinStartEndcap(x,y,anchor,vertex)
    if not (vertex and finite(vertex[1]) and finite(vertex[2])) then return false end
    local dx,dy=vertex[1]-anchor[1],vertex[2]-anchor[2]
    local d=dx*dx+dy*dy
    if not (d>.02^2 and d<=1.25^2) then return false end
    local sx,sy=x-anchor[1],y-anchor[2]
    local q=(sx*dx+sy*dy)/d
    if q<=0 or q>=1 or sx*sx+sy*sy>1 then return false end
    -- Only floating-point tolerance for map-to-world conversion.
    return (sx-q*dx)^2+(sy-q*dy)^2<.001^2
end
-- Certified sub-cell starts of already published reciprocal dry contours.
-- Match chart, world and both exact anchors, never extra rows or new geometry.
local surveyedPinEndcaps={
    [1445]={world=1,anchors={
        [-2845.7711442786072]={[-3594.0298507462689]={-2821.890547263682,-3649.7512437810951}},
        [-2925.373134328358]={[-3594.0298507462689]={-2829.8507462686571,-3673.6318407960198}},
    }},
    [1437]={world=0,anchors={
        [-2901.492537313433]={
            [-1954.228855721393]={-2869.651741293532,-1826.865671641791},
            [-1842.786069651741]={-2869.651741293532,-1826.865671641791},
        },
        [-2981.094527363184]={[-1842.786069651741]={-2869.651741293532,-1826.865671641791}},
    }},
}
local function nativePinWitness(D,from,to,build)
    if not D or not from or not to or from.map~=to.map then return end
    local all=AT.NQTDB and AT.NQTDB.MapPinNativeShortcuts
    local regions=all and all[D.world]
    local chart=regions and regions[from.map]
    if not chart or (issecretvalue and issecretvalue(build)) or chart.build~=build or D.navigationBuild~=tonumber(build)
        or D.cells~=67 or not D.endpointFlags2 or #chart.rows>8
        or playerSide()==0 then return end
    local interior=call(IsIndoors)
    local instance=call(IsInInstance)
    if (issecretvalue and (issecretvalue(interior) or issecretvalue(instance)))
        or interior~=false or instance~=false then return end
    local w,x,y=project(from)
    local W,X,Y=project(to)
    if w~=D.world or W~=D.world then return end
    local signedChart=build=="71139" and surveyedPinEndcaps[from.map]
    local signedAnchors=signedChart and signedChart.world==w and signedChart.anchors
    for _,e in ipairs(chart.rows) do
        local a,b=e[1],e[2]
        local ab=(x-a[1])^2+(y-a[2])^2<.02^2 and (X-b[1])^2+(Y-b[2])^2<.02^2
        local ba=(x-b[1])^2+(y-b[2])^2<.02^2 and (X-a[1])^2+(Y-a[2])^2<.02^2
        if ab or ba then return chart,e,ba end
        local anchor=signedAnchors and signedAnchors[a[1]]
        local signed=anchor and anchor[a[2]]
        local exactEndcap=signed and b[1]==signed[1] and b[2]==signed[2]
        if e.liveEndcapAdmission==true or exactEndcap then
            local p=e[3]
            if type(p)=="table" then
              if (X-b[1])^2+(Y-b[2])^2<.02^2 and onNativePinStartEndcap(x,y,a,p[1]) then
                  return chart,e,false,true
              elseif (X-a[1])^2+(Y-a[2])^2<.02^2 and onNativePinStartEndcap(x,y,b,p[#p]) then
                  return chart,e,true,true
              end
            end
        end
    end
end

local function nativePinContour(D,sx,sy,tx,ty,from,to,chart,row,reverse,onEndcap)
    if #row[3]<2 or #row[3]>64 then return end
    local version=chart.tile
    local tile=D.tiles[version[1]]
    if type(tile)~="string" or #tile~=version[2] then return end
    local saved=packedShortcutChecks[chart]
    local hash=saved and saved.tile==tile and saved.hash
    if not hash then
        hash=0
        for i=1,#tile do hash=(hash*31+tile:byte(i))%2147483647 end
        packedShortcutChecks[chart]={tile=tile,hash=hash}
    end
    if hash~=version[3] then return end
    local step=TILE/D.cells
    local ox,oy=D.tx*D.cells,D.ty*D.cells
    local a,b=row[reverse and 2 or 1],row[reverse and 1 or 2]
    local function floorMatch(x,y,p)
        local mask,z,layer,narrow=bits(D,x,y)
        return mask and not layer and not narrow and z==p[5] and component(D,x,y)==chart.component
            and x+ox==p[3] and y+oy==p[4]
    end
    if not floorMatch(sx,sy,a) or not floorMatch(tx,ty,b) then return end
    local px,py,pz,w=call(UnitPosition,"player")
    if not (finite(w) and w==D.world and finite(px) and finite(py) and finite(pz)
        and (px-a[1])^2+(py-a[2])^2<=1 and abs(pz-a[6])<=2.5) then return end
    if onEndcap then
        local _,fx,fy=project(from)
        if not fx or (px-fx)^2+(py-fy)^2>.02^2
            or not onNativePinStartEndcap(px,py,a,row[3][reverse and #row[3] or 1]) then return end
    end
    local h=factionHazards(D.world)
    if not h or not approachSafe(D,h,from,sx,sy) or not approachSafe(D,h,to,tx,ty)
        or cutSeparated(D,sx,sy,tx,ty) then return end
    local x,y=cellCenter(D,sx,sy)
    local X,Y=cellCenter(D,tx,ty)
    local vertices,cost={},0
    for i=1,#row[3] do
        local v=row[3][reverse and #row[3]+1-i or i]
        if intersects(h.rows,x,y,v[1],v[2]) then return end
        cost=cost+sqrt((x-v[1])^2+(y-v[2])^2)/step*UNIT
        vertices[#vertices+1]={v[1],v[2],cost}
        x,y=v[1],v[2]
    end
    if intersects(h.rows,x,y,X,Y) then return end
    cost=cost+sqrt((x-X)^2+(y-Y)^2)/step*UNIT
    local contours=localContours(D,sx,sy,tx,ty) or {}
    if contours.regional then return end
    contours.nativePinExact=true
    local stride=D.ny*D.cells
    local key=sx*stride+sy
    local list=contours[key] or {}
    list[#list+1]={tx*stride+ty,math.ceil(cost),vertices}
    contours[key]=list
    return contours
end

local function ordinaryCorridorGuards(source,world)
    local guard=source and source[world]
    if not guard then return end
    local signature={}
    for i,r in ipairs(guard) do signature[i]=table.concat(r,",") end
    return table.concat(signature,";")
end

local function ordinaryPinCorridor(D,from,to,sx,sy,tx,ty,build)
    local rule=AT.NQTDB and AT.NQTDB.MapPinOrdinaryCorridor
    if not rule or not D or D.world~=1 or D.cells~=67 or not D.endpointFlags2
        or D.navigationBuild~=tonumber(build) or rule.build~=build
        or rule.topology~=D.topologyProof then return end
    local A,B=rule.a,rule.b
    local X,Y=D.tx*D.cells,D.ty*D.cells
    local function endpoint(p,i,j,r)
        return p.map==r[1] and i+X==r[2] and j+Y==r[3]
    end
    local forward=endpoint(from,sx,sy,A) and endpoint(to,tx,ty,B)
    if not forward and not (endpoint(from,sx,sy,B) and endpoint(to,tx,ty,A)) then return end
    local side=playerSide()
    local plan=rule[side]
    local w,x,y=project(from)
    local px,py,pz,pw=call(UnitPosition,"player")
    local indoors,instance=call(IsIndoors),call(IsInInstance)
    if not plan or #plan~=7 or issecretvalue and (issecretvalue(indoors) or issecretvalue(instance))
        or indoors~=false or instance~=false or w~=D.world or not finite(pw) or pw~=w
        or not (finite(px) and finite(py) and finite(pz)) or (px-x)^2+(py-y)^2>.5^2
        or abs(pz-(forward and A or B)[4])>2 then return end
    local function nativeZone(point,u,v)
        local info=call(C_Map.GetMapInfo,point.map)
        local kind=(not issecretvalue or not issecretvalue(info)) and type(info)=="table" and rawget(info,"mapType")
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        if not finite(kind) or kind~=zone then return false end
        local back=projectOut(D.world,u,v,point.map)
        return back~=nil and abs(back.x-point.x)<=.000001 and abs(back.y-point.y)<=.000001
    end
    local goalWorld,goalX,goalY=project(to)
    if goalWorld~=w or not nativeZone(from,x,y) or not nativeZone(to,goalX,goalY) then return end
    local raw=AT.NQTDB.FactionSettlementHazards
    if ordinaryCorridorGuards(raw,D.world)~=rule.guards then return end
    local watched=factionHazards(D.world)
    if not watched or not approachSafe(D,watched,from,sx,sy)
        or not approachSafe(D,watched,to,tx,ty) or localContours(D,sx,sy,tx,ty) then return end
    for _,r in ipairs(plan) do
        local i,j=r[1]-X,r[2]-Y
        local mask,_,layer,narrow=bits(D,i,j)
        if not mask or layer or narrow or component(D,i,j)~=rule.component then return end
    end
    return plan,forward,side,raw
end

local function solveOrdinaryPinCorridor(D,from,to,plan,forward,side,guardSource,callback,onWork)
    local stopped,sub=false,nil
    local points,cumulative={},{}
    local index=forward and 1 or #plan
    local direction=forward and 1 or -1
    local total=plan[#plan][3]/UNIT*TILE/D.cells
    local offset=0
    local X,Y=D.tx*D.cells,D.ty*D.cells
    local tiles,seal,guardSeal=D.tiles,D.topologyProof,AT.NQTDB.MapPinOrdinaryCorridor.guards
    local function contextValid()
        return not stopped and playerSide()==side and rawequal(D.tiles,tiles) and D.topologyProof==seal
            and rawequal(AT.NQTDB.FactionSettlementHazards,guardSource)
    end
    local step
    step=function()
        if not contextValid() or ordinaryCorridorGuards(guardSource,D.world)~=guardSeal then
            if not stopped then callback(nil,"unavailable") end
            return
        end
        local a,b=plan[index],plan[index+direction]
        if not b then
            if #points<2 or abs(offset-total)>.00001 then callback(nil,"unavailable");return end
            cumulative[#cumulative]=total
            callback({waypoints=points,cumulativeYards=cumulative,yards=total,
                navVersion=api.NavVersion(),roadAware=false,targetIndex=1})
            return
        end
        -- Six stages share no more than the original long-route ceiling.
        -- Only ordinary atlas edges are allowed; do not restart a stage
        -- internally to drop a shortcut or take a second visit budget.
        sub=beginPath(D,a[1]-X,a[2]-Y,b[1]-X,b[2]-Y,from,{to},function(path,why,winner,ready)
            if stopped then return end
            if not contextValid() then callback(nil,"unavailable");return end
            if not path then callback(nil,why,winner,ready);return end
            local leg=abs(b[3]-a[3])/UNIT*TILE/D.cells
            if abs(path.yards-leg)>.00001 or #path.waypoints<2 then callback(nil,"unavailable");return end
            local k=1
            if #points>0 then
                local wa,ax,ay=project(points[#points])
                local wb,bx,by=project(path.waypoints[1])
                if wa~=D.world or wb~=wa or (ax-bx)^2+(ay-by)^2>.05^2 then
                    callback(nil,"projection");return
                end
                k=2 -- one verified shared checkpoint, not another movement edge
            end
            local function append()
                if stopped then return end
                if not contextValid() then callback(nil,"unavailable");return end
                if onWork then onWork() end
                for _=1,64 do
                    local point=path.waypoints[k]
                    if not point then
                        index,offset=index+direction,offset+leg
                        step();return
                    end
                    points[#points+1]=point
                    cumulative[#cumulative+1]=offset+path.cumulativeYards[k]
                    k=k+1
                end
                C_Timer.After(0,append)
            end
            append()
        end,nil,onWork,nil,true,nil,floor(DISTANT_CONNECTED_VISITS/(#plan-1)),true)
    end
    step()
    return function() stopped=true;if sub then sub() end end
end

-- For ordinary Tirisfal pins toward the certified Wetlands region, use the
-- more efficient opposite search order before spending any visit budget.
-- This does not add edges, try a second search, or flatten any selected floor.
local function eastOrdinaryOrder(D,from,to,sx,sy,tx,ty,witness,build)
    if witness or D.world~=0 or from.map~=1420 or to.map~=1437
        or D.navigationBuild~=tonumber(build) or not D.topologyProof or not D.endpointFlags2
        or D.cells~=67 or call(IsIndoors)~=false or call(IsInInstance)~=false then return end
    local all=AT.NQTDB and AT.NQTDB.DryLandmarks
    local atlas=all and all[0];if not atlas then return end
    local side=playerSide()
    local P=side==1 and atlas.extraAlliance or side==2 and atlas.extraHorde
    local a,b=P and P.seeds and P.seeds[1],P and P.seeds and P.seeds[3]
    if not (a and b) or (tx-a[1])^2+(ty-a[2])^2>83^2 or (sx-b[1])^2+(sy-b[2])^2>83^2 then return end
    if component(D,sx,sy)~=atlas.component or component(D,tx,ty)~=atlas.component then return end
    local start,_,layer,narrow=bits(D,sx,sy)
    local goal,_,endLayer,endNarrow=bits(D,tx,ty)
    if not (start and goal) or layer or narrow or endLayer or endNarrow
        or localContours(D,sx,sy,tx,ty) or localContours(D,tx,ty,sx,sy) then return end
    local h=factionHazards(D.world)
    if not ordinaryProfile(D,atlas,P,sx,sy,h) then return end
    if P.blocked then
        local function off(x,y)
            for i=1,#(P.blocked[x] or {}),2 do
                local row=P.blocked[x]
                if y<row[i] then break end
                if y<=row[i+1] then return true end
            end
        end
        if off(sx,sy) or off(tx,ty) then return end
    end
    if not approachSafe(D,h,from,sx,sy) or not approachSafe(D,h,to,tx,ty)
        or cutSeparated(D,sx,sy,tx,ty) then return end
    return true
end

-- A signed inter-component walk has its own chart projection step,
-- outside beginPath's ordinary vertex revalidation. Return only one
-- small readiness proof, not the captured A* path, chain or callbacks.
local function gatewayProjectionWitness(world,x,y,hints,build)
    local owner=C_Map
    local types=Enum and Enum.UIMapType
    local zone,continent=types and types.Zone or 3,types and types.Continent or 2
    local function chart(map)
        local info=call(owner and owner.GetMapInfo,map)
        if type(info)~="table" or issecretvalue and issecretvalue(info) then return end
        local id,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
        if not (finite(id) and id==map and finite(kind) and finite(parent) and parent>0 and parent~=id) then return end
        local ownContinent=world==0 and 1415 or world==1 and 1414
        if kind==zone or kind==continent and map==ownContinent then return kind,parent end
    end
    local owners={}
    for _,m in ipairs(hints) do
        local kind,parent=chart(m)
        if kind then owners[#owners+1]={m,kind,parent} end
    end
    if #owners==0 then return end
    return function()
        if not rawequal(C_Map,owner) or geometryEvidenceBuild()~=build then return false end
        for _,row in ipairs(owners) do
            local map=row[1]
            local kind,parent=chart(map)
            if kind==row[2] and parent==row[3] then
                local ready=projectOut(world,x,y,map)
                if ready then
                    local w,rx,ry=project(ready)
                    -- A loosely plausible inverse is not evidence that
                    -- this specific gate vertex is now available again.
                    if w==world and (rx-x)^2+(ry-y)^2<=.1^2 then return true end
                end
            end
        end
        return false
    end
end

-- The existing long crossing is solved to its original signed terminus.
-- Only an explicit reciprocal ordinary tail may continue it to this pin.
local function fixedGatewayTerminal(D,from,to,side,tail,sx,sy,tx,ty,startGroup,goalGroup,h)
    local reverse=from.map==1417 and to.map==1425
    local cusp=reverse and startGroup or goalGroup
    if D.world~=0 or (not reverse and (from.map~=1425 or to.map~=1417)) or not h or cusp~=10661
        or type(tail)~="string" or #tail==0 or #tail>8 or (side~=1 and side~=2) then return end
    local map,character,settings=C_Map,AT.char,AT.db
    local mask,z,layer,narrow=bits(D,sx,sy)
    local W,X,Y=project(from)
    if not mask or layer or narrow or not finite(z) or W~=D.world then return end
    local function clean(v) return not issecretvalue or not issecretvalue(v) end
    local function off(f,...)
        local v=call(f,...)
        return clean(v) and v==false
    end
    local active,module,raw=call(AT.GetSelectedUserWaypoint)
    local function same(p)
        return type(p)=="table" and (not issecretvalue or not issecretvalue(p))
            and finite(p.map) and finite(p.x) and finite(p.y)
            and p.map==to.map and p.x==to.x and p.y==to.y
    end
    if not same(active) or not clean(raw) or (not finite(raw) and (not clean(module) or type(module)~="table")) then return end
    local function chart(id)
        local info=call(map.GetMapInfo,id)
        if type(info)~="table" or issecretvalue and issecretvalue(info) then return false end
        local m,k,p=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        return finite(m) and m==id and finite(k) and k==zone and finite(p) and p==1415
    end
    local function current()
        if not rawequal(C_Map,map) or not rawequal(AT.char,character) or not rawequal(AT.db,settings)
            or not settings or settings.enabled==false or settings.showQuestRoute==false
            or playerSide()~=side or geometryEvidenceBuild()~="71139"
            or not off(IsIndoors) or not off(IsInInstance)
            or not off(IsSwimming) or not off(IsFlying) or not off(UnitOnTaxi,"player")
            or type(UnitInVehicle)=="function" and not off(UnitInVehicle,"player")
            or type(IsFalling)=="function" and not off(IsFalling)
            or type(UnitIsDeadOrGhost)=="function" and not off(UnitIsDeadOrGhost,"player")
            or type(InCombatLockdown)=="function" and not off(InCombatLockdown) then return false end
        local q,source=call(AT.GetWalkingNavigationID)
        local best=call(map.GetBestMapForUnit,"player")
        if not finite(q) or q~=-1 or not clean(source) or source~="waypoint" or not finite(best) or best~=from.map
            or not chart(from.map) or not chart(to.map) then return false end
        local x,y,H,w=call(UnitPosition,"player")
        local v=call(map.GetPlayerMapPosition,from.map,"player")
        if not(finite(x) and finite(y) and finite(H) and finite(w) and w==W
             and abs(H-z)<=.8 and (x-X)^2+(y-Y)^2<.02^2 and v and clean(v)) then return false end
        local p,r=call(v.GetXY,v)
        if not(finite(p) and finite(r) and abs(p-from.x)<=.000001 and abs(r-from.y)<=.000001) then return false end
        local pin,owner,original=call(AT.GetSelectedUserWaypoint)
        if not same(pin) or not clean(original) then return false end
        if finite(raw) then
            return finite(original) and raw==to.map and original==raw
                and same(call(AT.GetNativeUserWaypoint))
        end
        return original==nil and clean(owner) and rawequal(owner,module)
    end
    if not current() then return end
    local i,j=-119-D.tx*D.cells,-392-D.ty*D.cells
    local a,b=i,j
    if component(D,i,j)~=cusp then return end
    local path,dist={},0
    for k=1,#tail do
        local d=tail:byte(k)-48
        if not dx[d] then return end
        local x,y=i+dx[d],j+dy[d]
        local u,_,ul,un=bits(D,i,j)
        local v,_,vl,vn=bits(D,x,y)
        local r=d<=4 and (d%2==1 and d+1 or d-1) or 13-d
        if not(u and v and not ul and not un and not vl and not vn
            and floor(u/2^(d-1))%2==1 and floor(v/2^(r-1))%2==1)
            or component(D,x,y)~=cusp or cutSeparated(D,i,j,x,y) then return end
        local px,py=cellCenter(D,i,j)
        local X,Y=cellCenter(D,x,y)
        if intersects(h.rows,px,py,X,Y) then return end
        dist=dist+sqrt((px-X)^2+(py-Y)^2)
        path[k]={X,Y,dist}
        i,j=x,y
    end
    local endpoint=reverse and from or to
    local endX,endY=reverse and sx or tx,reverse and sy or ty
    local w,gx,gy=project(endpoint)
    local X,Y=cellCenter(D,endX,endY)
    if i~=endX or j~=endY or w~=D.world or (gx-X)^2+(gy-Y)^2>.002^2
        or component(D,endX,endY)~=cusp then return end
    local px,py=cellCenter(D,a,b)
    local function actualCenter(p)
        local W,x,y=project(p)
        return W==D.world and (x-px)^2+(y-py)^2<=.002^2
    end
    if reverse then
        -- Independently certified in this direction: walk the bounded edge
        -- sequence back to the old Arathi origin, then keep the whole old
        -- reverse search. Every checked edge was safe in both directions.
        local prefix,yards={},{}
        for k=#path,1,-1 do
            local r=path[k]
            local p=projectOut(D.world,r[1],r[2],from.map)
            local world,U,V=project(p)
            if world~=D.world or p.map~=from.map or (U-r[1])^2+(V-r[2])^2>.10^2 then return end
            prefix[#prefix+1]=p
            yards[#yards+1]=dist-r[3]
        end
        local goalWorld,goalX,goalY=project(to)
        if goalWorld~=D.world then return end
        local function publishPrefix()
            if not current() then return false end
            for k=1,#path do
                local p=prefix[k]
                local r=path[#path-k+1]
                local fresh=projectOut(D.world,r[1],r[2],from.map)
                local world,U,V=project(fresh)
                if world~=D.world or (U-r[1])^2+(V-r[2])^2>.10^2
                    or abs(fresh.x-p.x)>.000001 or abs(fresh.y-p.y)>.000001 then return false end
            end
            local g=projectOut(goalWorld,goalX,goalY,to.map)
            local world,U,V=project(g)
            return world==goalWorld and (U-goalX)^2+(V-goalY)^2<=.10^2
                and abs(g.x-to.x)<=.000001 and abs(g.y-to.y)<=.000001 and current()
        end
        return a,b,publishPrefix,prefix,yards,dist,actualCenter
    end
    return a,b,function(points,costs)
        if not current() then return false end
        local W,x,y=project(points[#points])
        if W~=D.world or (x-px)^2+(y-py)^2>.002^2 then return false end
        local d=costs[#costs]
        for _,r in ipairs(path) do
            local p=projectOut(D.world,r[1],r[2],to.map)
            local world,U,V=project(p)
            if world~=D.world or p.map~=to.map or (U-r[1])^2+(V-r[2])^2>.10^2 then return false end
            points[#points+1]=p
            costs[#costs+1]=d+r[3]
        end
        return current()
    end
end

local function walkGatewayPath(owner,from,to,callback,onWork,coastObjective)
    if not coastObjective then
        local leg=surveyedLeg(from,to,false,true);if leg then callback(leg);return function()end end
    end
    local D=data(from)
    local db=AT.NQTDB and AT.NQTDB.MapPinDryLinks
    local domain=D and db and db[D.world]
    local build=geometryEvidenceBuild()
    local worldProof=domain and type(domain.charts)=="table" and from and to and domain.build==build
        and D.navigationBuild==tonumber(build) and D.cells==67 and D.endpointFlags2
    local domainOK=worldProof and domain.charts[from.map] and domain.charts[to.map]
    local scopedDomainRow,scopedPrefix
    if coastObjective then
        if not domainOK or D.world~=1 or from.map~=1446 or to.map~=1446 then return nil,"unreachable" end
        for _,r in ipairs(domain.rows or {}) do
            local g=r[7]
            if g and g[1]==2234 and g[2]==979 and r[1]==-1031 and r[2]==-647
                and r[3]==-1039 and r[4]==-644 then scopedDomainRow=r;break end
        end
        if not scopedDomainRow then return nil,"unreachable" end
    end
    -- Unlisted charts may enter only with an exact eligible witness. For
    -- same-chart pins require an affirmative opt-in on that specific row.
    -- Neither admission exposes any other map-pin overlay rows.
    local sameUnlisted=from and to and from.map==to.map
    if worldProof and not domainOK and (sameUnlisted or domain.charts[from.map] or domain.charts[to.map]) then
        local side=playerSide()
        for _,r in ipairs(domain.rows or {}) do
            local scope=r[11]
            if not sameUnlisted or type(scope)=="table" and scope[1]==from.map and scope[3]=="same-chart-witness" then
                local matches,prefix=matchesPinWitness(r,D,from,to,side)
                if matches then scopedDomainRow,scopedPrefix,domainOK=r,prefix,true;break end
            end
        end
    end
    local allowReverse
    local byWorld=AT.NQTDB and AT.NQTDB.MapPinReverseSearch
    local config=D and byWorld and byWorld[D.world]
    if config and config.build==build and from and to then
        for _,r in ipairs(config.rows or {}) do
            if r[1]==from.map and r[2]==to.map then allowReverse=true;break end
        end
    end
    local guardRelays=AT.NQTDB and AT.NQTDB.MapPinGuardRelay
    local guard=guardRelays and D and guardRelays[D.world]
    local allowRelay=guard and from and to and
        ((from.map==guard.a[1] and to.map==guard.b[1]) or (from.map==guard.b[1] and to.map==guard.a[1]))
    local sameByWorld=AT.NQTDB and AT.NQTDB.MapPinExactSameGroup
    local sameByMap=D and sameByWorld and sameByWorld[D.world]
    local same=from and to and sameByMap and sameByMap[from.map]
    if same and (same.build~=build or D.navigationBuild~=tonumber(build) or D.cells~=67
        or not D.endpointFlags2 or same.faction~=playerSide()) then same=nil end
    local shortcut,shortcutRow,shortcutBack,shortcutEndcap
    if coastObjective then
        allowReverse,allowRelay,same=nil,nil,nil
    else
        shortcut,shortcutRow,shortcutBack,shortcutEndcap=nativePinWitness(D,from,to,build)
    end
    local corridor=not coastObjective and D and D.world==1 and from and to
        and (from.map==1445 and to.map==1411 or from.map==1411 and to.map==1445)
    local eastOrder=not (coastObjective or same or shortcut or allowReverse or allowRelay) and D and D.world==0
        and from and to and from.map==1420 and to.map==1437
    if not (domainOK or allowReverse or allowRelay or same or shortcut or corridor or eastOrder) then return api.WalkPath(owner,from,to,callback,onWork,true) end
    local saved=verified[from]
    local _,sx,sy,witness=startCell(from)
    local tx,ty=transform(D,to,false)
    -- Preserve the unchanged caller handoff if this is not one of the
    -- exact connected pin groups. Do not synthesize a new live snapshot.
    local function existing()
        verified[from]=saved
        if coastObjective then return nil,"unreachable" end
        return api.WalkPath(owner,from,to,callback,onWork,true)
    end
    if not coastObjective and sx and not tx then
        local approach,why=knownPinApproach(D,from,to,build)
        if why then return nil,why end
        if approach then
            verified[from]=saved
            return api.WalkPinnedPath(owner,from,approach,function(path,reason)
                if path then path.nearbyApproach=true end
                callback(path,reason)
            end,onWork)
        end
    end
    if not (sx and tx) then return existing() end
    if eastOrder and eastOrdinaryOrder(D,from,to,sx,sy,tx,ty,witness,build) then
        return solveReversePin(D,from,to,sx,sy,tx,ty,callback,onWork,true,true)
    end
    if corridor then
        local plan,forward,side,guards=ordinaryPinCorridor(D,from,to,sx,sy,tx,ty,build)
        if plan then return solveOrdinaryPinCorridor(D,from,to,plan,forward,side,guards,callback,onWork) end
    end
    if shortcut then
        local contours=nativePinContour(D,sx,sy,tx,ty,from,to,shortcut,shortcutRow,shortcutBack,shortcutEndcap)
        if contours then return beginPath(D,sx,sy,tx,ty,from,{to},callback,nil,onWork,contours) end
    end
    local reverse=allowReverse and reverseWitness(D,from,to,sx,sy,tx,ty,build)
    if reverse then
        local h=factionHazards(D.world)
        if not approachSafe(D,h,from,sx,sy) or not approachSafe(D,h,to,tx,ty)
            or cutSeparated(D,sx,sy,tx,ty) then return nil,"hostile_settlement" end
        return solveReversePin(D,from,to,sx,sy,tx,ty,callback,onWork,type(reverse)=="table")
    end
    if allowRelay then
        local anchor,i,j=pinGuardRelay(D,from,to,sx,sy,tx,ty,build)
        if anchor then return solveGuardRelay(D,from,to,sx,sy,tx,ty,anchor,i,j,callback,onWork) end
        if i then return nil,i end
    end
    if not domainOK and not same then return existing() end
    local startGroup,goalGroup=component(D,sx,sy),component(D,tx,ty)
    if not startGroup or not goalGroup then return existing() end
    if coastObjective and (startGroup~=979 or goalGroup~=2234) then return existing() end
    local minX,minY=D.tx*D.cells,D.ty*D.cells
    local h,side=factionHazards(D.world),playerSide()
    local reverseExact
    if startGroup==goalGroup then
        -- One signed same-component detour for an exact pin pair only; never a
        -- substitute for a general walking edge or a third-component relay.
        if not same or same.component~=startGroup or not h then return existing() end
        local function endpoint(x,y,r)
            if x+minX~=r[1] or y+minY~=r[2] then return false end
            local mask,z,layer,narrow=bits(D,x,y)
            return mask and not layer and not narrow and z==r[3]
        end
        reverseExact=endpoint(sx,sy,same.b) and endpoint(tx,ty,same.a)
        if not reverseExact and not (endpoint(sx,sy,same.a) and endpoint(tx,ty,same.b)) then return existing() end
        local active,g=false,same.guard
        for _,r in ipairs(h.rows) do
            if r[1]==g[1] and r[2]==g[2] and r[3]==g[3] and r[4]==g[4] and r[5]==g[5] then active=true;break end
        end
        if not active then return existing() end
    else
        same=nil
        if not domainOK then return existing() end
    end
    if not approachSafe(D,h,from,sx,sy) or not approachSafe(D,h,to,tx,ty)
        or cutSeparated(D,sx,sy,tx,ty) then return nil,"hostile_settlement" end
    -- Prefer an already validated ordinary dry connection to a longer overlay
    -- only for a previously replayed, exact reciprocal native-pin pair.
    local preferences=AT.NQTDB and AT.NQTDB.MapPinPreferDirectContours
    local scope=preferences and preferences[D.world]
    local pairs=scope and scope.build==build and from.map==to.map and type(scope.charts)=="table" and scope.charts[from.map]
    if domainOK and type(pairs)=="table" and startGroup~=goalGroup and (side==1 or side==2) then
        local a,_,layer,narrow=bits(D,sx,sy)
        local b,_,targetLayer,targetNarrow=bits(D,tx,ty)
        local W,X,Y=project(from)
        local w,x,y=project(to)
        if a and b and not layer and not narrow and not targetLayer and not targetNarrow
            and W==D.world and w==D.world and finite(X) and finite(Y) and finite(x) and finite(y) then
            local limit=.02^2 -- At most two centimeters; not a nearby grid-cell match.
            for _,pair in ipairs(pairs) do
                local A,B,U,V=unpack(pair)
                if finite(A) and finite(B) and finite(U) and finite(V)
                    and (((X-A)^2+(Y-B)^2<limit and (x-U)^2+(y-V)^2<limit)
                    or ((X-U)^2+(Y-V)^2<limit and (x-A)^2+(y-B)^2<limit)) then
                    local ok,proof=exactConnection(D,sx,sy,tx,ty)
                    if ok and proof then return existing() end
                    break
                end
            end
        end
    end
    local graph={}
    local function proofCell(x,y,g)
        local mask,_,layer,narrow=bits(D,x,y)
        return mask and not layer and not narrow and component(D,x,y)==g
    end
    local function edge(src,dst,A,B,X,Y,raw,reverse,prefix,terminalTail)
        local x,y=cellCenter(D,A,B)
        local u,v=cellCenter(D,X,Y)
        local path={{x,y,0}}
        local yards=0
        local function vertex(U,V)
            if not finite(U) or not finite(V) or h and intersects(h.rows,x,y,U,V) then return false end
            local distance=sqrt((U-x)^2+(V-y)^2)
            if distance>.00001 then
                yards=yards+distance
                path[#path+1]={U,V,yards}
                x,y=U,V
            end
            return true
        end
        for i=1,#raw do
            local e=raw[reverse and #raw+1-i or i]
            if not vertex(e[1],e[2]) then return end
        end
        if not vertex(u,v) then return end
        graph[src]=graph[src] or {}
        graph[src][#graph[src]+1]={dst,A,B,X,Y,path,prefix,terminalTail}
    end
    local function inScope(box,x,y)
        return type(box)=="table" and finite(box[1]) and finite(box[2]) and finite(box[3]) and finite(box[4])
            and x+minX>=box[1] and x+minX<=box[3] and y+minY>=box[2] and y+minY<=box[4]
    end
    if same then edge(startGroup,goalGroup,sx,sy,tx,ty,same.path,reverseExact) end
    for _,r in ipairs(not same and domain.rows or {}) do
        local g=r[7]
        local x,y,X,Y=r[1]-minX,r[2]-minY,r[3]-minX,r[4]-minY
        local extension
        local e=r[10]
        if type(e)=="table" and r[9]=="exact-pair" and r[6]==side and from.map==e[1] and to.map==e[1] and h
            and type(g)=="table" and e[2]==g[1] and e[3]==g[2]
            and ((startGroup==e[2] and goalGroup==e[3]) or (startGroup==e[3] and goalGroup==e[2])) then
            local function witness(p,i,j,point)
                local w,u,v=project(p)
                local mask,z,layer,narrow=bits(D,i,j)
                return w==D.world and finite(u) and finite(v) and mask and not layer and not narrow and z==point[5]
                    and i+minX==point[3] and j+minY==point[4]
                    and (u-point[1])^2+(v-point[2])^2<.02^2
            end
            local _,az=bits(D,x,y)
            local _,bz=bits(D,X,Y)
            local forward=startGroup==e[2]
            local origin,goal=forward and e[4] or e[5],forward and e[5] or e[4]
            local sidePose,wx,wy=project(from)
            local px,py,pz,pw=call(UnitPosition,"player")
            -- Certified placement was captured outdoors against the exact
            -- signed floor; don't carry the exception to a hidden/other floor.
            extension=az==e[4][5] and bz==e[6]
                and witness(from,sx,sy,origin) and witness(to,tx,ty,goal)
                and pw==sidePose and sidePose==D.world and finite(wx) and finite(wy) and finite(px) and finite(py) and finite(pz)
                and (px-wx)^2+(py-wy)^2<.05^2 and abs(pz-origin[6])<=.8
            if extension then extension=e[3] end
        end
        local matchesPinScope,prefix,terminalTail=r[11]==nil,nil,nil
        if r==scopedDomainRow and scopedPrefix then matchesPinScope,prefix=true,scopedPrefix
        elseif r[11] and (not scopedDomainRow or r==scopedDomainRow) then matchesPinScope,prefix,terminalTail=matchesPinWitness(r,D,from,to,side) end
        local region=r[8]
        local function applies(box,a,b,group)
            return inScope(box,a,b) and (startGroup~=group or inScope(box,sx,sy) or extension==group)
                and (goalGroup~=group or inScope(box,tx,ty) or extension==group)
        end
        if (not scopedDomainRow or r==scopedDomainRow) and matchesPinScope and g and g[1]~=g[2] and (not r[6] or r[6]==side)
            and (r[9]~="exact-pair" or (startGroup==g[1] and goalGroup==g[2]) or (startGroup==g[2] and goalGroup==g[1]))
            and (not region or type(region)=="table" and applies(region[1],x,y,g[1]) and applies(region[2],X,Y,g[2]))
            and proofCell(x,y,g[1]) and proofCell(X,Y,g[2])
            and not cutSeparated(D,x,y,X,Y) then
            if not terminalTail or from.map==1425 then edge(g[1],g[2],x,y,X,Y,r[5],false,prefix,terminalTail) end
            if not terminalTail or from.map==1417 then edge(g[2],g[1],X,Y,x,y,r[5],true,nil,terminalTail) end
        end
    end
    local chain,used={},{}
    local function reach(group)
        if group==goalGroup then return true end
        if #chain>=3 then return false end
        used[group]=true
        for _,v in ipairs(graph[group] or {}) do
            if not used[v[1]] then
                chain[#chain+1]=v
                if reach(v[1]) then return true end
                chain[#chain]=nil
            end
        end
        used[group]=nil
        return false
    end
    if same then
        chain[1]=graph[startGroup] and graph[startGroup][1]
        if not chain[1] then return existing() end
    elseif not reach(startGroup) then return existing() end
    local finalX,finalY,finish=tx,ty,nil
    local points,cumulative,distance={}, {}, 0
    local checkCenter
    local tail=chain[1] and chain[1][8]
    if tail then
        if #chain~=1 then return existing() end
        local a,b,valid,prefix,yards,delta,check=fixedGatewayTerminal(D,from,to,side,tail,
            sx,sy,tx,ty,startGroup,goalGroup,h)
        if not valid then return existing() end
        finish=valid
        if prefix then
            sx,sy,points,cumulative,distance,checkCenter=a,b,prefix,yards,delta,check
        else finalX,finalY=a,b end
    end
    local cancelled,sub,section=false,nil,1
    local hint=mapCandidates(from,to)
    local function append(p,cost)
        if #points>0 and cost<=cumulative[#cumulative]+.00001 then return end
        points[#points+1]=p
        cumulative[#cumulative+1]=cost
    end
    local function fail(reason,projectionReady)
        if not cancelled then callback(nil,reason,nil,projectionReady) end
    end
    local function nextSection()
        if cancelled then return end
        local r=chain[section]
        local x,y=r and r[2] or finalX,r and r[3] or finalY
        if cutSeparated(D,sx,sy,x,y) then fail("hostile_settlement");return end
        sub=beginPath(D,sx,sy,x,y,from,{to},function(path,why,_,projectionReady)
            if cancelled then return end
            if not path then fail(why,projectionReady);return end
            if checkCenter then
                if not checkCenter(path.waypoints[1]) then fail("offmesh");return end
                checkCenter=nil
            end
            local offset,p=distance,1
            local function copy()
                if cancelled then return end
                if onWork then onWork() end
                for _=1,64 do
                    local v=path.waypoints[p]
                    if not v then break end
                    append(v,offset+path.cumulativeYards[p]);p=p+1
                end
                if path.waypoints[p] then C_Timer.After(0,copy);return end
                distance=offset+path.yards
                if not r then
                    local prefix=chain[1] and chain[1][7]
                    if prefix and not prefix(points,cumulative) or finish and not finish(points,cumulative) then
                        fail("offmesh");return
                    end
                    callback({waypoints=points,cumulativeYards=cumulative,yards=cumulative[#cumulative],
                        navVersion=api.NavVersion(),roadAware=false,targetIndex=1})
                    return
                end
                local j=2 -- the existing path ends at the gate's first anchor
                local function projectGate()
                    if cancelled then return end
                    if onWork then onWork() end
                    for _=1,24 do
                        local v=r[6][j]
                        if not v then
                            distance=cumulative[#cumulative]
                            sx,sy,section=r[4],r[5],section+1
                            nextSection()
                            return
                        end
                        local out,loading
                        for _,m in ipairs(hint) do
                            local missing
                            out,missing=projectOut(D.world,v[1],v[2],m)
                            if out then break end
                            loading=loading or missing
                        end
                        if not out then
                            local probe=not coastObjective and loading
                                and gatewayProjectionWitness(D.world,v[1],v[2],hint,build) or nil
                            fail("projection",probe)
                            return
                        end
                        append(out,distance+v[3]);j=j+1
                    end
                    C_Timer.After(0,projectGate)
                end
                projectGate()
            end
            copy()
        end,nil,onWork)
    end
    nextSection()
    return function() cancelled=true;if sub then sub() end end
end


-- Additional exact native cross-zone manual pin witnesses. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1413]={
  {goal=1441,side=2,row=249,origin={-4405.970149253732,-1277.611940298508,-554,-161},target={-4421.890547263682,-1229.850746268657,-556,-155,122},bridge={-552,-158,-554,-155,7587,7603,11,4272219193},head="355",tail="22"}, -- r100-cz-001
  {goal=1441,side=2,row=249,origin={-4405.970149253732,-1277.611940298508,-554,-161},target={-4390.049751243781,-1229.850746268657,-552,-155,128},bridge={-552,-158,-554,-155,7587,7603,11,4272219193},head="355",tail="11"}, -- r100-cz-002
  {goal=1441,side=2,row=249,origin={-4382.089552238806,-1269.651741293532,-551,-160},target={-4413.930348258707,-1253.731343283582,-555,-158,128},bridge={-552,-158,-554,-155,7587,7603,11,4272219193},head="73",tail="844"}, -- r100-cz-003
  {goal=1441,side=2,row=249,origin={-4382.089552238806,-1269.651741293532,-551,-160},target={-4382.089552238806,-1221.890547263682,-551,-154,128},bridge={-552,-158,-554,-155,7587,7603,11,4272219193},head="73",tail="115"}, -- r100-cz-004
  {goal=1441,side=1,row=248,origin={-4413.930348258707,-1293.532338308458,-555,-163},target={-4421.890547263682,-1221.890547263682,-556,-154,122},bridge={-553,-159,-554,-155,7587,7603,9,321169154},head="5335",tail="27"}, -- r100-cz-005
  {goal=1441,side=1,row=248,origin={-4405.970149253732,-1285.572139303483,-554,-162},target={-4421.890547263682,-1253.731343283582,-556,-158,126},bridge={-553,-159,-554,-155,7587,7603,9,321169154},head="335",tail="848"}, -- r100-cz-006
  {goal=1441,side=1,row=248,origin={-4413.930348258707,-1293.532338308458,-555,-163},target={-4421.890547263682,-1237.810945273632,-556,-156,122},bridge={-553,-159,-554,-155,7587,7603,9,321169154},head="5335",tail="28"}, -- r100-cz-007
  {goal=1441,side=1,row=248,origin={-4421.890547263682,-1293.532338308458,-556,-163},target={-4390.049751243781,-1229.850746268657,-552,-155,128},bridge={-553,-159,-554,-155,7587,7603,9,321169154},head="5535",tail="11"}, -- r100-cz-008
  {goal=1441,side=1,row=248,origin={-4429.850746268657,-1285.572139303483,-557,-162},target={-4413.930348258707,-1221.890547263682,-555,-154,120},bridge={-553,-159,-554,-155,7587,7603,9,321169154},head="11535",tail="7"}, -- r100-cz-009
  {goal=1441,side=2,row=249,origin={-4390.049751243781,-1269.651741293532,-552,-160},target={-4374.129353233831,-1237.810945273632,-550,-156,126},bridge={-552,-158,-554,-155,7587,7603,11,4272219193},head="33",tail="1116"}, -- r100-cz-010
  {goal=1442,side=2,row=253,origin={632.8358208955224,-919.4029850746269,79,-116},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="7227",tail="47"}, -- r100-cz-011
  {goal=1442,side=2,row=253,origin={577.1144278606965,-871.6417910447761,72,-110},target={616.9154228855722,-887.5621890547263,77,-112,264},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="46461",tail="6"}, -- r100-cz-012
  {goal=1442,side=2,row=253,origin={561.1940298507462,-887.5621890547263,70,-112},target={616.9154228855722,-887.5621890547263,77,-112,264},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="66111",tail="6"}, -- r100-cz-013
  {goal=1442,side=2,row=253,origin={640.7960199004975,-919.4029850746269,80,-116},target={616.9154228855722,-887.5621890547263,77,-112,264},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="72227",tail="6"}, -- r100-cz-014
  {goal=1442,side=2,row=253,origin={561.1940298507462,-903.4825870646766,70,-114},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="11111",tail="47"}, -- r100-cz-015
  {goal=1442,side=1,row=252,origin={561.1940298507462,-903.4825870646766,70,-114},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,77,-112,12990,13335,15,647585859},head="11111",tail="3"}, -- r100-cz-016
  {goal=1442,side=1,row=252,origin={616.9154228855722,-919.4029850746269,77,-116},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,77,-112,12990,13335,15,647585859},head="77",tail="27"}, -- r100-cz-017
  {goal=1442,side=1,row=252,origin={577.1144278606965,-895.5223880597015,72,-113},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,77,-112,12990,13335,15,647585859},head="611",tail="7"}, -- r100-cz-018
  {goal=1442,side=1,row=252,origin={624.8756218905472,-919.4029850746269,78,-116},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,77,-112,12990,13335,15,647585859},head="727",tail="3"}, -- r100-cz-019
  {goal=1442,side=1,row=252,origin={561.1940298507462,-887.5621890547263,70,-112},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,77,-112,12990,13335,15,647585859},head="66111",tail="27"}, -- r100-cz-020
 },
 [1426]={
  {goal=1437,side=2,row=207,origin={-4191.044776119403,-1572.139303482587,-527,-198},target={-4167.164179104478,-1524.378109452736,-524,-192,280},bridge={-527,-196,-523,-193,10714,10997,15,664078114},head="33",tail="7"}, -- r100-cz-021
  {goal=1437,side=1,row=206,origin={-4206.965174129354,-1580.099502487562,-529,-199},target={-4167.164179104478,-1532.338308457711,-524,-193,282},bridge={-527,-197,-523,-193,10714,10997,10,1999083521},head="55",tail="2"}, -- r100-cz-022
  {goal=1437,side=1,row=208,origin={-4159.203980099503,-1524.378109452736,-523,-192},target={-4127.363184079602,-1468.656716417911,-519,-185,226},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="22",tail="3"}, -- r100-cz-023
  {goal=1437,side=1,row=206,origin={-4206.965174129354,-1580.099502487562,-529,-199},target={-4167.164179104478,-1516.417910447761,-524,-191,280},bridge={-527,-197,-523,-193,10714,10997,10,1999083521},head="55",tail="37"}, -- r100-cz-024
  {goal=1437,side=1,row=208,origin={-4159.203980099503,-1524.378109452736,-523,-192},target={-4111.442786069651,-1476.616915422886,-517,-186,220},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="22",tail="361"}, -- r100-cz-025
 },
 [1428]={
  {goal=1433,side=1,row=204,origin={-8600.995024875621,-2145.273631840796,-1081,-270},target={-8577.114427860697,-2224.875621890547,-1078,-280,300},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="44",tail="4"}, -- r100-cz-026
  {goal=1433,side=1,row=204,origin={-8616.915422885573,-2161.194029850746,-1083,-272},target={-8577.114427860697,-2224.875621890547,-1078,-280,300},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="11",tail="4"}, -- r100-cz-027
  {goal=1433,side=1,row=204,origin={-8600.995024875621,-2145.273631840796,-1081,-270},target={-8593.034825870647,-2224.875621890547,-1080,-280,302},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="44",tail="82"}, -- r100-cz-028
  {goal=1433,side=1,row=204,origin={-8616.915422885573,-2161.194029850746,-1083,-272},target={-8593.034825870647,-2224.875621890547,-1080,-280,302},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="11",tail="82"}, -- r100-cz-029
  {goal=1433,side=1,row=204,origin={-8600.995024875621,-2145.273631840796,-1081,-270},target={-8577.114427860697,-2240.796019900497,-1078,-282,294},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="44",tail="444"}, -- r100-cz-030
  {goal=1433,side=2,row=205,origin={-8632.835820895523,-2153.233830845771,-1085,-271},target={-8577.114427860697,-2224.875621890547,-1078,-280,300},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="1111",tail="4"}, -- r100-cz-031
  {goal=1433,side=2,row=205,origin={-8616.915422885573,-2153.233830845771,-1083,-271},target={-8577.114427860697,-2240.796019900497,-1078,-282,294},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="11",tail="444"}, -- r100-cz-032
  {goal=1433,side=2,row=205,origin={-8632.835820895523,-2153.233830845771,-1085,-271},target={-8593.034825870647,-2224.875621890547,-1080,-280,302},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="1111",tail="82"}, -- r100-cz-033
  {goal=1433,side=2,row=205,origin={-8632.835820895523,-2153.233830845771,-1085,-271},target={-8577.114427860697,-2240.796019900497,-1078,-282,294},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="1111",tail="444"}, -- r100-cz-034
  {goal=1433,side=2,row=205,origin={-8648.756218905473,-2153.233830845771,-1087,-271},target={-8577.114427860697,-2224.875621890547,-1078,-280,300},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="111111",tail="4"}, -- r100-cz-035
 },
 [1434]={
  {goal=1436,side=2,row=179,origin={-11267.66169154229,417.9104477611941,-1416,52},target={-11251.74129353234,346.2686567164179,-1414,43,58},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="8444",tail="41444"}, -- r100-cz-036
  {goal=1436,side=2,row=179,origin={-11275.62189054726,409.9502487562189,-1417,51},target={-11267.66169154229,346.2686567164179,-1416,43,60},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="444",tail="414482"}, -- r100-cz-037
  {goal=1436,side=2,row=179,origin={-11267.66169154229,417.9104477611941,-1416,52},target={-11227.86069651741,394.0298507462687,-1411,49,70},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="8444",tail="1551"}, -- r100-cz-038
  {goal=1436,side=2,row=179,origin={-11275.62189054726,417.9104477611941,-1417,52},target={-11235.82089552239,409.9502487562189,-1412,51,76},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4444",tail="15533"}, -- r100-cz-040
  {goal=1436,side=2,row=179,origin={-11267.66169154229,417.9104477611941,-1416,52},target={-11235.82089552239,362.1890547263682,-1412,45,64},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="8444",tail="4116"}, -- r100-cz-041
 },
 [1436]={
  {goal=1434,side=2,row=171,origin={-11410.94527363184,999.0049751243781,-1434,125},target={-11458.70646766169,1014.925373134328,-1440,127,102},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="38",tail="47333"}, -- r100-cz-039
  {goal=1434,side=2,row=171,origin={-11410.94527363184,999.0049751243781,-1434,125},target={-11474.62686567164,991.044776119403,-1442,124,96},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="38",tail="4227"}, -- r100-cz-042
  {goal=1434,side=2,row=171,origin={-11410.94527363184,999.0049751243781,-1434,125},target={-11458.70646766169,999.0049751243781,-1440,125,100},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="38",tail="473"}, -- r100-cz-043
  {goal=1434,side=2,row=171,origin={-11410.94527363184,999.0049751243781,-1434,125},target={-11458.70646766169,983.0845771144279,-1440,123,100},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="38",tail="42"}, -- r100-cz-044
 },
 [1446]={
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6778.109452736318,-3514.427860696518,-852,-442,90},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="15533"}, -- r100-cz-045
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6762.189054726368,-3530.348258706468,-850,-444,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="11155"}, -- r100-cz-046
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6762.189054726368,-3562.189054726368,-850,-448,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="11166"}, -- r100-cz-047
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6786.069651741293,-3586.069651741293,-853,-451,88},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="44466"}, -- r100-cz-048
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6754.228855721393,-3546.268656716418,-849,-446,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="111111"}, -- r100-cz-049
 },
 [1448]={
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6483.582089552239,-2599.004975124378,814,-327,572},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="1111111"}, -- r100-cz-050
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6403.980099502488,-2567.164179104478,804,-323,552},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="3333222"}, -- r100-cz-051
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6427.860696517413,-2543.283582089553,807,-320,556},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="3333333"}, -- r100-cz-052
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6475.621890547264,-2614.925373134328,813,-329,568},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="111166"}, -- r100-cz-053
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6451.741293532338,-2638.805970149254,810,-332,558},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="146446"}, -- r100-cz-054
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional disjoint exact native cross-zone manual pin witnesses. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1421]={
  {goal=1420,side=1,row=40,origin={815.9203980099503,218.9054726368159,102,27},target={855.7213930348258,202.9850746268657,107,25,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="",tail="3"}, -- r101-extra-015
  {goal=1420,side=1,row=40,origin={800,226.865671641791,100,28},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="61",tail=""}, -- r101-extra-016
  {goal=1420,side=1,row=40,origin={815.9203980099503,218.9054726368159,102,27},target={871.6417910447761,202.9850746268657,109,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="",tail="15"}, -- r101-extra-017
  {goal=1420,side=1,row=40,origin={815.9203980099503,218.9054726368159,102,27},target={879.6019900497513,218.9054726368159,110,27,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="",tail="555"}, -- r101-extra-018
  {goal=1420,side=1,row=40,origin={815.9203980099503,218.9054726368159,102,27},target={887.5621890547263,202.9850746268657,111,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="",tail="1511"}, -- r101-extra-019
  {goal=1420,side=1,row=40,origin={800,242.7860696517413,100,30},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="4461",tail=""}, -- r101-extra-020
  {goal=1420,side=1,row=40,origin={800,226.865671641791,100,28},target={855.7213930348258,210.9452736318408,107,26,34},bridge={102,27,107,24,15494,15805,7,4122982589},head="61",tail="33"}, -- r101-extra-021
  {goal=1420,side=1,row=40,origin={784.0796019900498,234.8258706467662,98,29},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="1661",tail=""}, -- r101-extra-022
  {goal=1420,side=2,row=41,origin={815.9203980099503,218.9054726368159,102,27},target={1054.726368159204,218.9054726368159,132,27,34},bridge={102,27,131,27,15494,16194,20,2031383287},head="",tail="1"}, -- r101-extra-023
  {goal=1420,side=2,row=41,origin={815.9203980099503,218.9054726368159,102,27},target={1038.805970149254,218.9054726368159,130,27,34},bridge={102,27,131,27,15494,16194,20,2031383287},head="",tail="2"}, -- r101-extra-024
  {goal=1420,side=2,row=41,origin={815.9203980099503,218.9054726368159,102,27},target={1046.766169154229,234.8258706467662,131,29,36},bridge={102,27,131,27,15494,16194,20,2031383287},head="",tail="33"}, -- r101-extra-025
  {goal=1420,side=2,row=41,origin={800,226.865671641791,100,28},target={1046.766169154229,218.9054726368159,131,27,34},bridge={102,27,131,27,15494,16194,20,2031383287},head="61",tail=""}, -- r101-extra-026
  {goal=1420,side=2,row=41,origin={815.9203980099503,218.9054726368159,102,27},target={1030.845771144279,234.8258706467662,129,29,36},bridge={102,27,131,27,15494,16194,20,2031383287},head="",tail="77"}, -- r101-extra-027
  {goal=1420,side=2,row=41,origin={815.9203980099503,218.9054726368159,102,27},target={1022.885572139303,218.9054726368159,128,27,34},bridge={102,27,131,27,15494,16194,20,2031383287},head="",tail="222"}, -- r101-extra-028
  {goal=1420,side=2,row=41,origin={784.0796019900498,242.7860696517413,98,30},target={1046.766169154229,218.9054726368159,131,27,34},bridge={102,27,131,27,15494,16194,20,2031383287},head="6661",tail=""}, -- r101-extra-029
 },
 [1424]={
  {goal=1425,side=1,row=144,origin={-218.9054726368159,-1938.308457711443,-28,-244},target={-171.1442786069652,-1914.427860696517,-22,-241,268},bridge={-27,-243,-25,-241,14192,14226,5,3068073221},head="5",tail="111"}, -- r101-extra-030
  {goal=1425,side=1,row=144,origin={-218.9054726368159,-1938.308457711443,-28,-244},target={-187.0646766169154,-1906.467661691542,-24,-240,264},bridge={-27,-243,-25,-241,14192,14226,5,3068073221},head="5",tail="5"}, -- r101-extra-031
 },
 [1432]={
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2368.159203980099,-783,-298},target={-6260.696517412935,-2376.119402985075,-787,-299,428},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="4",tail="273"}, -- r101-extra-007
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2368.159203980099,-783,-298},target={-6252.73631840796,-2415.92039800995,-786,-304,428},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="4",tail="844"}, -- r101-extra-008
  {goal=1418,side=1,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6228.855721393035,-2407.960199004975,-783,-303,438},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="66"}, -- r101-extra-009
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6228.855721393035,-2423.880597014926,-783,-305,442},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="6644"}, -- r101-extra-010
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6252.73631840796,-2431.840796019901,-786,-306,424},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="84444"}, -- r101-extra-011
  {goal=1418,side=1,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6252.73631840796,-2400,-786,-302,430},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="8"}, -- r101-extra-012
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6228.855721393035,-2439.800995024876,-783,-307,442},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="664444"}, -- r101-extra-013
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6252.73631840796,-2447.761194029851,-786,-308,420},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="8444444"}, -- r101-extra-014
 },
 [1433]={
  {goal=1435,side=2,row=187,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9938.308457711442,-3371.144278606965,-1249,-424,130},bridge={-1244,-424,-1247,-424,3431,3399,2,61523022},head="4",tail="8374"}, -- r101-extra-048
  {goal=1435,side=2,row=187,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9914.427860696518,-3363.18407960199,-1246,-423,150},bridge={-1244,-424,-1247,-424,3431,3399,2,61523022},head="4",tail="453"}, -- r101-extra-049
  {goal=1435,side=2,row=187,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9922.388059701492,-3379.10447761194,-1247,-425,144},bridge={-1244,-424,-1247,-424,3431,3399,2,61523022},head="4",tail="4"}, -- r101-extra-051
 },
 [1434]={
  {goal=1431,side=2,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11307.46268656717,-792.0398009950248,-1421,-100,148},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="5533"}, -- r101-extra-032
  {goal=1431,side=2,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11323.38308457712,-792.0398009950248,-1423,-100,146},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="3357"}, -- r101-extra-033
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-823.8805970149253,-1427,-104},target={-11299.50248756219,-807.9601990049752,-1420,-102,138},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="1",tail="155"}, -- r101-extra-034
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-815.9203980099503,-1427,-103},target={-11323.38308457712,-839.8009950248756,-1423,-106,144},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="6",tail="462"}, -- r101-extra-035
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11323.38308457712,-839.8009950248756,-1423,-106,144},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="462"}, -- r101-extra-036
  {goal=1431,side=2,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11323.38308457712,-855.7213930348258,-1423,-108,150},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="46244"}, -- r101-extra-037
  {goal=1431,side=2,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11291.54228855721,-792.0398009950248,-1419,-100,140},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="5555"}, -- r101-extra-038
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11315.42288557214,-807.9601990049752,-1422,-102,138},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="35"}, -- r101-extra-039
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11323.38308457712,-815.9203980099503,-1423,-103,138},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="3"}, -- r101-extra-040
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11323.38308457712,-831.8407960199005,-1423,-105,138},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="4"}, -- r101-extra-041
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11307.46268656717,-823.8805970149253,-1421,-104,136},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="11"}, -- r101-extra-042
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11307.46268656717,-807.9601990049752,-1421,-102,140},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="55"}, -- r101-extra-043
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11323.38308457712,-847.7611940298508,-1423,-107,148},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="4624"}, -- r101-extra-044
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11307.46268656717,-792.0398009950248,-1421,-100,148},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="5533"}, -- r101-extra-045
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11323.38308457712,-792.0398009950248,-1423,-100,146},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="3357"}, -- r101-extra-046
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11291.54228855721,-807.9601990049752,-1419,-102,136},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="1551"}, -- r101-extra-047
 },
 [1435]={
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9898.507462686568,-3363.18407960199,-1244,-423,162},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},head="3",tail=""}, -- r101-extra-050
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9874.626865671642,-3379.10447761194,-1241,-425,188},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="3",tail=""}, -- r101-extra-052
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9874.626865671642,-3395.024875621891,-1241,-427,192},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="44"}, -- r101-extra-053
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9890.547263681592,-3395.024875621891,-1243,-427,182},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="482"}, -- r101-extra-054
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9874.626865671642,-3410.945273631841,-1241,-429,188},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="4444"}, -- r101-extra-055
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="4848"}, -- r101-extra-056
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="444444"}, -- r101-extra-057
 },
 [1443]={
  {goal=2652,side=2,row=131,origin={-2113.432835820895,1229.850746268657,-266,154},target={-2153.233830845771,1198.009950248756,-271,150,156},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="2",tail="22"}, -- r101-extra-058
  {goal=2652,side=2,row=131,origin={-2121.39303482587,1229.850746268657,-267,154},target={-2153.233830845771,1182.089552238806,-271,148,156},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="",tail="284"}, -- r101-extra-059
  {goal=2652,side=2,row=131,origin={-2113.432835820895,1229.850746268657,-266,154},target={-2137.313432835821,1190.049751243781,-269,149,160},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="2",tail="4"}, -- r101-extra-060
 },
 [1445]={
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3944.278606965174,-2519.402985074627,-496,-317,182},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="3"}, -- r101-extra-001
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3944.278606965174,-2503.482587064677,-496,-315,176},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="333"}, -- r101-extra-002
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3944.278606965174,-2487.562189054726,-496,-313,174},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="33333"}, -- r101-extra-003
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3928.358208955224,-2511.442786069652,-494,-316,166},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="333366"}, -- r101-extra-004
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3952.238805970149,-2471.641791044776,-497,-311,182},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="3373333"}, -- r101-extra-005
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3928.358208955224,-2495.522388059701,-494,-314,164},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="3333631"}, -- r101-extra-006
 },
 [1450]={
  {goal=1452,side=2,row=197,origin={7104.477611940299,-2224.875621890547,892,-280},target={7064.676616915423,-2256.716417910448,887,-284,690},bridge={891,-280,887,-284,22987,22953,16,3520941841},head="2",tail=""}, -- r101-extra-061
  {goal=1452,side=2,row=197,origin={7096.517412935324,-2224.875621890547,891,-280},target={7064.676616915423,-2272.636815920398,887,-286,682},bridge={891,-280,887,-284,22987,22953,16,3520941841},head="",tail="68"}, -- r101-extra-062
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins for the eastern Barrens–Thousand Needles signed passages. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1413]={
  {goal=1441,side=1,row=250,origin={-4159.203980099503,-1086.567164179105,-523,-137},target={-4183.084577114428,-1030.845771144279,-526,-130,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="3",tail="333"}, -- r113-bn-001
  {goal=1441,side=1,row=250,origin={-4167.164179104478,-1078.606965174129,-524,-136},target={-4183.084577114428,-1030.845771144279,-526,-130,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="1",tail="333"}, -- r113-bn-002
  {goal=1441,side=1,row=250,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4191.044776119403,-1046.766169154229,-527,-132,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="55",tail="7"}, -- r113-bn-003
  {goal=1441,side=1,row=250,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4199.004975124378,-1038.805970149254,-528,-131,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="5",tail="77"}, -- r113-bn-004
  {goal=1441,side=1,row=250,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4206.965174129354,-1030.845771144279,-529,-130,86},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="",tail="777"}, -- r113-bn-005
  {goal=1441,side=1,row=250,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4167.164179104478,-1030.845771144279,-524,-130,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="",tail="355"}, -- r113-bn-006
  {goal=1441,side=1,row=250,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4214.925373134329,-1046.766169154229,-530,-132,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="",tail="7222"}, -- r113-bn-007
  {goal=1441,side=1,row=250,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4167.164179104478,-1038.805970149254,-524,-131,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="5",tail="351"}, -- r113-bn-008
  {goal=1441,side=1,row=250,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4159.203980099503,-1046.766169154229,-523,-132,86},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="",tail="3516"}, -- r113-bn-009
  {goal=1441,side=1,row=250,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4183.084577114428,-1014.925373134328,-526,-128,90},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="",tail="33333"}, -- r113-bn-010
  {goal=1441,side=1,row=250,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4175.124378109453,-1038.805970149254,-525,-131,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="55",tail="35"}, -- r113-bn-011
  {goal=1441,side=1,row=250,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4183.084577114428,-1046.766169154229,-526,-132,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="5",tail="3"}, -- r113-bn-012
  {goal=1441,side=1,row=250,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4199.004975124378,-1046.766169154229,-528,-132,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="",tail="72"}, -- r113-bn-013
  {goal=1441,side=1,row=250,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4214.925373134329,-1046.766169154229,-530,-132,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="5",tail="7222"}, -- r113-bn-014
  {goal=1441,side=1,row=250,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4191.044776119403,-1030.845771144279,-527,-130,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="55",tail="337"}, -- r113-bn-015
  {goal=1441,side=1,row=250,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4199.004975124378,-1022.885572139303,-528,-129,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="5",tail="3377"}, -- r113-bn-016
  {goal=1441,side=1,row=250,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4167.164179104478,-1022.885572139303,-524,-129,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="5",tail="3355"}, -- r113-bn-017
  {goal=1441,side=1,row=250,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4206.965174129354,-1046.766169154229,-529,-132,88},bridge={-523,-136,-526,-133,7935,7616,18,3209225997},head="55",tail="722"}, -- r113-bn-018
  {goal=1441,side=2,row=251,origin={-4167.164179104478,-1078.606965174129,-524,-136},target={-4151.243781094528,-1046.766169154229,-522,-132,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="1",tail="2"}, -- r113-bn-019
  {goal=1441,side=2,row=251,origin={-4167.164179104478,-1078.606965174129,-524,-136},target={-4135.323383084577,-1046.766169154229,-520,-132,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="1",tail="1"}, -- r113-bn-020
  {goal=1441,side=2,row=251,origin={-4159.203980099503,-1086.567164179105,-523,-137},target={-4151.243781094528,-1046.766169154229,-522,-132,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="3",tail="2"}, -- r113-bn-021
  {goal=1441,side=2,row=251,origin={-4159.203980099503,-1086.567164179105,-523,-137},target={-4135.323383084577,-1046.766169154229,-520,-132,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="3",tail="1"}, -- r113-bn-022
  {goal=1441,side=2,row=251,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4143.283582089553,-1030.845771144279,-521,-130,88},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="",tail="33"}, -- r113-bn-023
  {goal=1441,side=2,row=251,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4143.283582089553,-1046.766169154229,-521,-132,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="55",tail=""}, -- r113-bn-024
  {goal=1441,side=2,row=251,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4159.203980099503,-1030.845771144279,-523,-130,88},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="",tail="77"}, -- r113-bn-025
  {goal=1441,side=2,row=251,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4127.363184079602,-1030.845771144279,-519,-130,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="",tail="55"}, -- r113-bn-026
  {goal=1441,side=2,row=251,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4143.283582089553,-1030.845771144279,-521,-130,88},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="5",tail="33"}, -- r113-bn-027
  {goal=1441,side=2,row=251,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4143.283582089553,-1014.925373134328,-521,-128,88},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="",tail="3333"}, -- r113-bn-028
  {goal=1441,side=2,row=251,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4159.203980099503,-1030.845771144279,-523,-130,88},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="5",tail="77"}, -- r113-bn-029
  {goal=1441,side=2,row=251,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4127.363184079602,-1030.845771144279,-519,-130,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="5",tail="55"}, -- r113-bn-030
  {goal=1441,side=2,row=251,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4175.124378109453,-1038.805970149254,-525,-131,88},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="",tail="2272"}, -- r113-bn-031
  {goal=1441,side=2,row=251,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4159.203980099503,-1046.766169154229,-523,-132,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="55",tail="22"}, -- r113-bn-032
  {goal=1441,side=2,row=251,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4159.203980099503,-1014.925373134328,-523,-128,90},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="",tail="3377"}, -- r113-bn-033
  {goal=1441,side=2,row=251,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4127.363184079602,-1038.805970149254,-519,-131,86},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="55",tail="15"}, -- r113-bn-034
  {goal=1441,side=2,row=251,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4151.243781094528,-1030.845771144279,-522,-130,88},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="55",tail="37"}, -- r113-bn-035
  {goal=1441,side=2,row=251,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4143.283582089553,-1014.925373134328,-521,-128,88},bridge={-523,-136,-521,-132,7935,7616,19,1396318556},head="5",tail="3333"}, -- r113-bn-036
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact Dustwallow-Barrens and Burning Steppes-Redridge signed pins. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1428]={
  {goal=1433,side=1,row=204,origin={-8608.955223880597,-2153.233830845771,-1082,-271},target={-8585.074626865671,-2232.835820895522,-1079,-281,298},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="6",tail="48"}, -- r115-br-001
  {goal=1433,side=1,row=204,origin={-8600.995024875621,-2145.273631840796,-1081,-270},target={-8577.114427860697,-2232.835820895522,-1078,-281,298},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="44",tail="44"}, -- r115-br-002
  {goal=1433,side=1,row=204,origin={-8600.995024875621,-2161.194029850746,-1081,-272},target={-8577.114427860697,-2248.756218905473,-1078,-283,290},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="",tail="4444"}, -- r115-br-003
  {goal=1433,side=1,row=204,origin={-8624.875621890547,-2161.194029850746,-1084,-272},target={-8577.114427860697,-2224.875621890547,-1078,-280,300},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="111",tail="4"}, -- r115-br-004
  {goal=1433,side=1,row=204,origin={-8632.835820895523,-2153.233830845771,-1085,-271},target={-8577.114427860697,-2216.915422885572,-1078,-279,304},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="6111",tail=""}, -- r115-br-005
  {goal=1433,side=1,row=204,origin={-8600.995024875621,-2161.194029850746,-1081,-272},target={-8593.034825870647,-2232.835820895522,-1080,-281,298},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="",tail="88"}, -- r115-br-006
  {goal=1433,side=1,row=204,origin={-8600.995024875621,-2145.273631840796,-1081,-270},target={-8593.034825870647,-2232.835820895522,-1080,-281,298},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="44",tail="88"}, -- r115-br-007
  {goal=1433,side=1,row=204,origin={-8640.796019900497,-2161.194029850746,-1086,-272},target={-8577.114427860697,-2216.915422885572,-1078,-279,304},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="11111",tail=""}, -- r115-br-008
  {goal=1433,side=1,row=204,origin={-8616.915422885573,-2161.194029850746,-1083,-272},target={-8577.114427860697,-2240.796019900497,-1078,-282,294},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="11",tail="444"}, -- r115-br-009
  {goal=1433,side=1,row=204,origin={-8608.955223880597,-2153.233830845771,-1082,-271},target={-8577.114427860697,-2248.756218905473,-1078,-283,290},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="6",tail="4444"}, -- r115-br-010
  {goal=1433,side=1,row=204,origin={-8624.875621890547,-2161.194029850746,-1084,-272},target={-8593.034825870647,-2224.875621890547,-1080,-280,302},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="111",tail="82"}, -- r115-br-011
  {goal=1433,side=1,row=204,origin={-8600.995024875621,-2161.194029850746,-1081,-272},target={-8577.114427860697,-2232.835820895522,-1078,-281,298},bridge={-1081,-272,-1078,-279,4881,4991,16,3963998306},head="",tail="44"}, -- r115-br-012
  {goal=1433,side=2,row=205,origin={-8600.995024875621,-2161.194029850746,-1081,-272},target={-8585.074626865671,-2232.835820895522,-1079,-281,298},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="3",tail="48"}, -- r115-br-013
  {goal=1433,side=2,row=205,origin={-8600.995024875621,-2145.273631840796,-1081,-270},target={-8585.074626865671,-2232.835820895522,-1079,-281,298},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="4",tail="48"}, -- r115-br-014
  {goal=1433,side=2,row=205,origin={-8624.875621890547,-2161.194029850746,-1084,-272},target={-8577.114427860697,-2216.915422885572,-1078,-279,304},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="115",tail=""}, -- r115-br-015
  {goal=1433,side=2,row=205,origin={-8616.915422885573,-2153.233830845771,-1083,-271},target={-8585.074626865671,-2224.875621890547,-1079,-280,302},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="11",tail="8"}, -- r115-br-016
  {goal=1433,side=2,row=205,origin={-8600.995024875621,-2153.233830845771,-1081,-271},target={-8577.114427860697,-2248.756218905473,-1078,-283,290},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="",tail="4444"}, -- r115-br-017
  {goal=1433,side=2,row=205,origin={-8640.796019900497,-2153.233830845771,-1086,-271},target={-8577.114427860697,-2216.915422885572,-1078,-279,304},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="11111",tail=""}, -- r115-br-018
  {goal=1433,side=2,row=205,origin={-8624.875621890547,-2161.194029850746,-1084,-272},target={-8577.114427860697,-2232.835820895522,-1078,-281,298},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="115",tail="44"}, -- r115-br-019
  {goal=1433,side=2,row=205,origin={-8608.955223880597,-2161.194029850746,-1082,-272},target={-8577.114427860697,-2248.756218905473,-1078,-283,290},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="5",tail="4444"}, -- r115-br-020
  {goal=1433,side=2,row=205,origin={-8616.915422885573,-2153.233830845771,-1083,-271},target={-8585.074626865671,-2240.796019900497,-1079,-282,294},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="11",tail="448"}, -- r115-br-021
  {goal=1433,side=2,row=205,origin={-8600.995024875621,-2153.233830845771,-1081,-271},target={-8577.114427860697,-2264.676616915423,-1078,-285,284},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="",tail="444444"}, -- r115-br-022
  {goal=1433,side=2,row=205,origin={-8632.835820895523,-2153.233830845771,-1085,-271},target={-8577.114427860697,-2232.835820895522,-1078,-281,298},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="1111",tail="44"}, -- r115-br-023
  {goal=1433,side=2,row=205,origin={-8624.875621890547,-2161.194029850746,-1084,-272},target={-8593.034825870647,-2232.835820895522,-1080,-281,298},bridge={-1081,-271,-1078,-279,4881,4991,14,2330593831},head="115",tail="88"}, -- r115-br-024
 },
 [1445]={
  {goal=1413,side=1,row=182,origin={-3960.199004975124,-2575.124378109453,-498,-324},target={-3944.278606965174,-2519.402985074627,-496,-317,182},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="8",tail="3"}, -- r115-db-001
  {goal=1413,side=1,row=182,origin={-3976.119402985075,-2583.084577114428,-500,-325},target={-3944.278606965174,-2519.402985074627,-496,-317,182},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="1",tail="3"}, -- r115-db-002
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3952.238805970149,-2503.482587064677,-497,-315,182},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="337"}, -- r115-db-003
  {goal=1413,side=1,row=182,origin={-3960.199004975124,-2575.124378109453,-498,-324},target={-3944.278606965174,-2503.482587064677,-496,-315,176},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="8",tail="333"}, -- r115-db-004
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3952.238805970149,-2487.562189054726,-497,-313,182},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="33733"}, -- r115-db-005
  {goal=1413,side=1,row=182,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3936.318407960199,-2503.482587064677,-495,-315,170},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="",tail="33336"}, -- r115-db-006
  {goal=1413,side=1,row=182,origin={-3960.199004975124,-2575.124378109453,-498,-324},target={-3944.278606965174,-2487.562189054726,-496,-313,174},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="8",tail="33333"}, -- r115-db-007
  {goal=1413,side=2,row=182,origin={-3968.159203980099,-2575.124378109453,-499,-324},target={-3944.278606965174,-2519.402985074627,-496,-317,182},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="4",tail="3"}, -- r115-db-008
  {goal=1413,side=2,row=182,origin={-3960.199004975124,-2583.084577114428,-498,-325},target={-3944.278606965174,-2519.402985074627,-496,-317,182},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="2",tail="3"}, -- r115-db-009
  {goal=1413,side=2,row=182,origin={-3976.119402985075,-2583.084577114428,-500,-325},target={-3944.278606965174,-2511.442786069652,-496,-316,180},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="1",tail="33"}, -- r115-db-010
  {goal=1413,side=2,row=182,origin={-3968.159203980099,-2575.124378109453,-499,-324},target={-3944.278606965174,-2503.482587064677,-496,-315,176},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="4",tail="333"}, -- r115-db-011
  {goal=1413,side=2,row=182,origin={-3960.199004975124,-2583.084577114428,-498,-325},target={-3944.278606965174,-2503.482587064677,-496,-315,176},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="2",tail="333"}, -- r115-db-012
  {goal=1413,side=2,row=182,origin={-3976.119402985075,-2583.084577114428,-500,-325},target={-3944.278606965174,-2495.522388059701,-496,-314,174},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="1",tail="3333"}, -- r115-db-013
  {goal=1413,side=2,row=182,origin={-3968.159203980099,-2575.124378109453,-499,-324},target={-3944.278606965174,-2487.562189054726,-496,-313,174},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="4",tail="33333"}, -- r115-db-014
  {goal=1413,side=2,row=182,origin={-3960.199004975124,-2583.084577114428,-498,-325},target={-3944.278606965174,-2487.562189054726,-496,-313,174},bridge={-499,-325,-496,-318,8191,8134,12,4150797169},head="2",tail="33333"}, -- r115-db-015
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact Silverpine-Tirisfal signed corridor pins. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1421]={
  {goal=1420,side=1,row=40,origin={815.9203980099503,218.9054726368159,102,27},target={887.5621890547263,210.9452736318408,111,26,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="",tail="1515"}, -- r117-st-001
  {goal=1420,side=1,row=40,origin={800,234.8258706467662,100,29},target={863.681592039801,202.9850746268657,108,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="461",tail="5"}, -- r117-st-002
  {goal=1420,side=1,row=40,origin={807.9601990049752,242.7860696517413,101,30},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="8461",tail=""}, -- r117-st-003
  {goal=1420,side=1,row=40,origin={807.9601990049752,218.9054726368159,101,27},target={879.6019900497513,202.9850746268657,110,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="1",tail="151"}, -- r117-st-004
  {goal=1420,side=1,row=40,origin={784.0796019900498,242.7860696517413,98,30},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="6661",tail=""}, -- r117-st-005
  {goal=1420,side=1,row=40,origin={800,226.865671641791,100,28},target={871.6417910447761,210.9452736318408,109,26,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="61",tail="55"}, -- r117-st-006
  {goal=1420,side=1,row=40,origin={807.9601990049752,218.9054726368159,101,27},target={879.6019900497513,218.9054726368159,110,27,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="1",tail="555"}, -- r117-st-007
  {goal=1420,side=1,row=40,origin={815.9203980099503,218.9054726368159,102,27},target={895.5223880597015,202.9850746268657,112,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="",tail="15111"}, -- r117-st-008
  {goal=1420,side=1,row=40,origin={800,234.8258706467662,100,29},target={855.7213930348258,210.9452736318408,107,26,34},bridge={102,27,107,24,15494,15805,7,4122982589},head="461",tail="33"}, -- r117-st-009
  {goal=1420,side=1,row=40,origin={800,250.7462686567164,100,31},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="44461",tail=""}, -- r117-st-010
  {goal=1420,side=1,row=40,origin={792.0398009950248,234.8258706467662,99,29},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="661",tail=""}, -- r117-st-011
  {goal=1420,side=1,row=40,origin={807.9601990049752,218.9054726368159,101,27},target={871.6417910447761,210.9452736318408,109,26,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="1",tail="55"}, -- r117-st-012
  {goal=1420,side=1,row=40,origin={776.1194029850747,234.8258706467662,97,29},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="11661",tail=""}, -- r117-st-013
  {goal=1420,side=1,row=40,origin={800,226.865671641791,100,28},target={879.6019900497513,202.9850746268657,110,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="61",tail="151"}, -- r117-st-014
  {goal=1420,side=1,row=40,origin={784.0796019900498,234.8258706467662,98,29},target={863.681592039801,202.9850746268657,108,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="1661",tail="5"}, -- r117-st-015
  {goal=1420,side=1,row=40,origin={807.9601990049752,242.7860696517413,101,30},target={863.681592039801,202.9850746268657,108,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="8461",tail="5"}, -- r117-st-016
  {goal=1420,side=1,row=40,origin={800,226.865671641791,100,28},target={879.6019900497513,218.9054726368159,110,27,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="61",tail="555"}, -- r117-st-017
  {goal=1420,side=1,row=40,origin={792.0398009950248,234.8258706467662,99,29},target={871.6417910447761,210.9452736318408,109,26,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="661",tail="55"}, -- r117-st-018
  {goal=1420,side=1,row=40,origin={784.0796019900498,234.8258706467662,98,29},target={855.7213930348258,210.9452736318408,107,26,34},bridge={102,27,107,24,15494,15805,7,4122982589},head="1661",tail="33"}, -- r117-st-019
  {goal=1420,side=1,row=40,origin={807.9601990049752,242.7860696517413,101,30},target={855.7213930348258,210.9452736318408,107,26,34},bridge={102,27,107,24,15494,15805,7,4122982589},head="8461",tail="33"}, -- r117-st-020
  {goal=1420,side=2,row=40,origin={792.0398009950248,234.8258706467662,99,29},target={855.7213930348258,202.9850746268657,107,25,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="661",tail="3"}, -- r117-st-021
  {goal=1420,side=2,row=40,origin={800,226.865671641791,100,28},target={871.6417910447761,202.9850746268657,109,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="61",tail="15"}, -- r117-st-022
  {goal=1420,side=2,row=40,origin={792.0398009950248,234.8258706467662,99,29},target={863.681592039801,195.0248756218905,108,24,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="661",tail="1"}, -- r117-st-023
  {goal=1420,side=2,row=40,origin={807.9601990049752,218.9054726368159,101,27},target={879.6019900497513,210.9452736318408,110,26,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="1",tail="155"}, -- r117-st-024
  {goal=1420,side=2,row=40,origin={807.9601990049752,218.9054726368159,101,27},target={887.5621890547263,202.9850746268657,111,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="1",tail="1511"}, -- r117-st-025
  {goal=1420,side=2,row=40,origin={800,242.7860696517413,100,30},target={855.7213930348258,202.9850746268657,107,25,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="4461",tail="3"}, -- r117-st-026
  {goal=1420,side=2,row=40,origin={800,242.7860696517413,100,30},target={863.681592039801,195.0248756218905,108,24,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="4461",tail="1"}, -- r117-st-027
  {goal=1420,side=2,row=40,origin={815.9203980099503,218.9054726368159,102,27},target={895.5223880597015,210.9452736318408,112,26,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="",tail="15115"}, -- r117-st-028
  {goal=1420,side=2,row=40,origin={792.0398009950248,250.7462686567164,99,31},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="64461",tail=""}, -- r117-st-029
  {goal=1420,side=2,row=40,origin={807.9601990049752,250.7462686567164,101,31},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="84461",tail=""}, -- r117-st-030
  {goal=1420,side=2,row=40,origin={815.9203980099503,242.7860696517413,102,30},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="28461",tail=""}, -- r117-st-031
  {goal=1420,side=2,row=40,origin={800,226.865671641791,100,28},target={863.681592039801,195.0248756218905,108,24,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="61",tail="1"}, -- r117-st-032
  {goal=1420,side=2,row=40,origin={807.9601990049752,218.9054726368159,101,27},target={871.6417910447761,202.9850746268657,109,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="1",tail="15"}, -- r117-st-033
  {goal=1420,side=2,row=40,origin={800,226.865671641791,100,28},target={855.7213930348258,202.9850746268657,107,25,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="61",tail="3"}, -- r117-st-034
  {goal=1420,side=2,row=40,origin={784.0796019900498,242.7860696517413,98,30},target={855.7213930348258,202.9850746268657,107,25,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="6661",tail="3"}, -- r117-st-035
  {goal=1420,side=2,row=40,origin={776.1194029850747,226.865671641791,97,28},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="51661",tail=""}, -- r117-st-036
  {goal=1420,side=2,row=40,origin={784.0796019900498,242.7860696517413,98,30},target={863.681592039801,195.0248756218905,108,24,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="6661",tail="1"}, -- r117-st-037
  {goal=1420,side=2,row=40,origin={792.0398009950248,234.8258706467662,99,29},target={871.6417910447761,202.9850746268657,109,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="661",tail="15"}, -- r117-st-038
  {goal=1420,side=2,row=40,origin={800,258.7064676616915,100,32},target={855.7213930348258,195.0248756218905,107,24,36},bridge={102,27,107,24,15494,15805,7,4122982589},head="444461",tail=""}, -- r117-st-039
  {goal=1420,side=2,row=40,origin={800,242.7860696517413,100,30},target={871.6417910447761,202.9850746268657,109,25,38},bridge={102,27,107,24,15494,15805,7,4122982589},head="4461",tail="15"}, -- r117-st-040
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on three surveyed Eastern Kingdoms crossings. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1426]={
  {goal=1437,side=1,row=206,origin={-4206.965174129354,-1580.099502487562,-529,-199},target={-4175.124378109453,-1524.378109452736,-525,-192,280},bridge={-527,-197,-523,-193,10714,10997,10,1999083521},head="55",tail="27"}, -- r119-ec-033
  {goal=1437,side=1,row=206,origin={-4199.004975124378,-1580.099502487562,-528,-199},target={-4167.164179104478,-1516.417910447761,-524,-191,280},bridge={-527,-197,-523,-193,10714,10997,10,1999083521},head="53",tail="37"}, -- r119-ec-034
  {goal=1437,side=1,row=206,origin={-4206.965174129354,-1580.099502487562,-529,-199},target={-4159.203980099503,-1524.378109452736,-523,-192,282},bridge={-527,-197,-523,-193,10714,10997,10,1999083521},head="55",tail="3"}, -- r119-ec-035
  {goal=1437,side=1,row=206,origin={-4199.004975124378,-1572.139303482587,-528,-198},target={-4175.124378109453,-1524.378109452736,-525,-192,280},bridge={-527,-197,-523,-193,10714,10997,10,1999083521},head="5",tail="27"}, -- r119-ec-036
  {goal=1437,side=1,row=206,origin={-4199.004975124378,-1556.218905472637,-528,-196},target={-4167.164179104478,-1516.417910447761,-524,-191,280},bridge={-527,-197,-523,-193,10714,10997,10,1999083521},head="6",tail="37"}, -- r119-ec-037
  {goal=1437,side=1,row=206,origin={-4199.004975124378,-1556.218905472637,-528,-196},target={-4175.124378109453,-1524.378109452736,-525,-192,280},bridge={-527,-197,-523,-193,10714,10997,10,1999083521},head="6",tail="27"}, -- r119-ec-038
  {goal=1437,side=2,row=207,origin={-4199.004975124378,-1580.099502487562,-528,-199},target={-4175.124378109453,-1524.378109452736,-525,-192,280},bridge={-527,-196,-523,-193,10714,10997,15,664078114},head="533",tail="27"}, -- r119-ec-039
  {goal=1437,side=2,row=207,origin={-4199.004975124378,-1572.139303482587,-528,-198},target={-4167.164179104478,-1516.417910447761,-524,-191,280},bridge={-527,-196,-523,-193,10714,10997,15,664078114},head="53",tail="37"}, -- r119-ec-040
  {goal=1437,side=2,row=207,origin={-4199.004975124378,-1580.099502487562,-528,-199},target={-4167.164179104478,-1532.338308457711,-524,-193,282},bridge={-527,-196,-523,-193,10714,10997,15,664078114},head="533",tail="2"}, -- r119-ec-041
  {goal=1437,side=2,row=207,origin={-4199.004975124378,-1580.099502487562,-528,-199},target={-4159.203980099503,-1524.378109452736,-523,-192,282},bridge={-527,-196,-523,-193,10714,10997,15,664078114},head="533",tail="3"}, -- r119-ec-042
  {goal=1437,side=2,row=207,origin={-4191.044776119403,-1572.139303482587,-527,-198},target={-4175.124378109453,-1524.378109452736,-525,-192,280},bridge={-527,-196,-523,-193,10714,10997,15,664078114},head="33",tail="27"}, -- r119-ec-043
  {goal=1437,side=2,row=207,origin={-4183.084577114428,-1564.179104477612,-526,-197},target={-4167.164179104478,-1516.417910447761,-524,-191,280},bridge={-527,-196,-523,-193,10714,10997,15,664078114},head="7",tail="37"}, -- r119-ec-044
  {goal=1437,side=1,row=208,origin={-4159.203980099503,-1532.338308457711,-523,-193},target={-4119.402985074627,-1476.616915422886,-518,-186,222},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="72",tail="36"}, -- r119-ec-045
  {goal=1437,side=1,row=208,origin={-4167.164179104478,-1516.417910447761,-524,-191},target={-4119.402985074627,-1468.656716417911,-518,-185,220},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="8",tail="363"}, -- r119-ec-046
  {goal=1437,side=1,row=208,origin={-4167.164179104478,-1516.417910447761,-524,-191},target={-4111.442786069651,-1476.616915422886,-517,-186,220},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="8",tail="361"}, -- r119-ec-047
  {goal=1437,side=1,row=208,origin={-4175.124378109453,-1524.378109452736,-525,-192},target={-4103.482587064676,-1484.577114427861,-516,-187,222},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="",tail="3616"}, -- r119-ec-048
  {goal=1437,side=1,row=208,origin={-4175.124378109453,-1524.378109452736,-525,-192},target={-4111.442786069651,-1476.616915422886,-517,-186,220},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="",tail="361"}, -- r119-ec-049
  {goal=1437,side=2,row=208,origin={-4167.164179104478,-1532.338308457711,-524,-193},target={-4119.402985074627,-1468.656716417911,-518,-185,220},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="7",tail="363"}, -- r119-ec-050
  {goal=1437,side=2,row=208,origin={-4167.164179104478,-1532.338308457711,-524,-193},target={-4111.442786069651,-1476.616915422886,-517,-186,220},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="7",tail="361"}, -- r119-ec-051
  {goal=1437,side=2,row=208,origin={-4159.203980099503,-1524.378109452736,-523,-192},target={-4119.402985074627,-1476.616915422886,-518,-186,222},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="22",tail="36"}, -- r119-ec-052
  {goal=1437,side=2,row=208,origin={-4167.164179104478,-1516.417910447761,-524,-191},target={-4119.402985074627,-1476.616915422886,-518,-186,222},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="8",tail="36"}, -- r119-ec-053
  {goal=1437,side=2,row=208,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4103.482587064676,-1484.577114427861,-516,-187,222},bridge={-525,-192,-519,-186,10997,11081,15,3642312566},head="2",tail="3616"}, -- r119-ec-054
 },
 [1432]={
  {goal=1418,side=1,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6252.73631840796,-2455.721393034826,-786,-309,418},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="84444444"}, -- r119-ec-001
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6260.696517412935,-2447.761194029851,-787,-308,414},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="844444447"}, -- r119-ec-002
  {goal=1418,side=1,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6220.89552238806,-2447.761194029851,-782,-308,436},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="6644464"}, -- r119-ec-003
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6220.89552238806,-2463.681592039801,-782,-310,442},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="664444464"}, -- r119-ec-004
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6252.73631840796,-2463.681592039801,-786,-310,414},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="844444444"}, -- r119-ec-005
  {goal=1418,side=1,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6212.935323383084,-2447.761194029851,-781,-308,432},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="66444641"}, -- r119-ec-006
  {goal=1418,side=1,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6244.776119402985,-2447.761194029851,-785,-308,428},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="8444464"}, -- r119-ec-007
  {goal=1418,side=1,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6260.696517412935,-2447.761194029851,-787,-308,414},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="844444447"}, -- r119-ec-008
  {goal=1418,side=2,row=162,origin={-6228.855721393035,-2368.159203980099,-783,-298},target={-6220.89552238806,-2455.721393034826,-782,-309,438},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="4",tail="66444446"}, -- r119-ec-009
  {goal=1418,side=2,row=162,origin={-6228.855721393035,-2368.159203980099,-783,-298},target={-6212.935323383084,-2447.761194029851,-781,-308,432},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="4",tail="66444641"}, -- r119-ec-010
  {goal=1418,side=2,row=162,origin={-6228.855721393035,-2368.159203980099,-783,-298},target={-6252.73631840796,-2455.721393034826,-786,-309,418},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="4",tail="84444444"}, -- r119-ec-011
  {goal=1418,side=2,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6228.855721393035,-2447.761194029851,-783,-308,440},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="6644444"}, -- r119-ec-012
  {goal=1418,side=2,row=162,origin={-6228.855721393035,-2368.159203980099,-783,-298},target={-6260.696517412935,-2447.761194029851,-787,-308,414},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="4",tail="844444447"}, -- r119-ec-013
  {goal=1418,side=2,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6220.89552238806,-2439.800995024876,-782,-307,438},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="664446"}, -- r119-ec-014
  {goal=1418,side=2,row=162,origin={-6220.89552238806,-2368.159203980099,-782,-298},target={-6244.776119402985,-2439.800995024876,-785,-307,428},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="8",tail="844446"}, -- r119-ec-015
  {goal=1418,side=2,row=162,origin={-6228.855721393035,-2376.119402985075,-783,-299},target={-6260.696517412935,-2463.681592039801,-787,-310,408},bridge={-783,-299,-785,-301,8162,7773,13,3347256281},head="",tail="84444444474"}, -- r119-ec-016
 },
 [1436]={
  {goal=1434,side=1,row=171,origin={-11410.94527363184,999.0049751243781,-1434,125},target={-11458.70646766169,1022.885572139303,-1440,128,104},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="38",tail="473333"}, -- r119-ec-017
  {goal=1434,side=1,row=171,origin={-11418.90547263682,1006.965174129353,-1435,126},target={-11466.66666666667,1030.845771144279,-1441,129,110},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="4",tail="47333332"}, -- r119-ec-018
  {goal=1434,side=1,row=171,origin={-11418.90547263682,999.0049751243781,-1435,125},target={-11450.74626865672,1038.805970149254,-1439,130,114},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="",tail="473333313"}, -- r119-ec-019
  {goal=1434,side=1,row=171,origin={-11410.94527363184,1006.965174129353,-1434,126},target={-11450.74626865672,1030.845771144279,-1439,129,112},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="8",tail="47333331"}, -- r119-ec-020
  {goal=1434,side=1,row=171,origin={-11418.90547263682,1006.965174129353,-1435,126},target={-11458.70646766169,1022.885572139303,-1440,128,104},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="4",tail="473333"}, -- r119-ec-021
  {goal=1434,side=1,row=171,origin={-11410.94527363184,999.0049751243781,-1434,125},target={-11450.74626865672,1006.965174129353,-1439,126,102},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="38",tail="4735"}, -- r119-ec-022
  {goal=1434,side=1,row=171,origin={-11410.94527363184,999.0049751243781,-1434,125},target={-11466.66666666667,1030.845771144279,-1441,129,110},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="38",tail="47333332"}, -- r119-ec-023
  {goal=1434,side=1,row=171,origin={-11418.90547263682,999.0049751243781,-1435,125},target={-11442.78606965174,1030.845771144279,-1438,129,118},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="",tail="4733333136"}, -- r119-ec-024
  {goal=1434,side=2,row=171,origin={-11410.94527363184,1006.965174129353,-1434,126},target={-11458.70646766169,1030.845771144279,-1440,129,108},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="8",tail="4733333"}, -- r119-ec-025
  {goal=1434,side=2,row=171,origin={-11418.90547263682,999.0049751243781,-1435,125},target={-11450.74626865672,1030.845771144279,-1439,129,112},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="",tail="47333331"}, -- r119-ec-026
  {goal=1434,side=2,row=171,origin={-11418.90547263682,999.0049751243781,-1435,125},target={-11466.66666666667,1030.845771144279,-1441,129,110},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="",tail="47333332"}, -- r119-ec-027
  {goal=1434,side=2,row=171,origin={-11418.90547263682,999.0049751243781,-1435,125},target={-11458.70646766169,1038.805970149254,-1440,130,114},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="",tail="473333325"}, -- r119-ec-028
  {goal=1434,side=2,row=171,origin={-11418.90547263682,999.0049751243781,-1435,125},target={-11450.74626865672,1046.766169154229,-1439,131,118},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="",tail="4733333133"}, -- r119-ec-029
  {goal=1434,side=2,row=171,origin={-11410.94527363184,1006.965174129353,-1434,126},target={-11450.74626865672,1038.805970149254,-1439,130,114},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="8",tail="473333313"}, -- r119-ec-030
  {goal=1434,side=2,row=171,origin={-11410.94527363184,999.0049751243781,-1434,125},target={-11458.70646766169,1006.965174129353,-1440,126,100},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="38",tail="4733"}, -- r119-ec-031
  {goal=1434,side=2,row=171,origin={-11418.90547263682,1006.965174129353,-1435,126},target={-11458.70646766169,1014.925373134328,-1440,127,102},bridge={-1435,125,-1439,124,1791,1640,5,2779095483},head="4",tail="47333"}, -- r119-ec-032
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on existing surveyed northern and southern Kalimdor walks. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1443]={
  {goal=2652,side=1,row=131,origin={-2113.432835820895,1229.850746268657,-266,154},target={-2161.194029850746,1182.089552238806,-272,148,158},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="2",tail="288"}, -- r121-kw-067
  {goal=2652,side=1,row=131,origin={-2113.432835820895,1229.850746268657,-266,154},target={-2153.233830845771,1190.049751243781,-271,149,156},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="2",tail="28"}, -- r121-kw-068
  {goal=2652,side=2,row=131,origin={-2113.432835820895,1229.850746268657,-266,154},target={-2153.233830845771,1182.089552238806,-271,148,156},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="2",tail="284"}, -- r121-kw-069
  {goal=2652,side=2,row=131,origin={-2113.432835820895,1229.850746268657,-266,154},target={-2161.194029850746,1190.049751243781,-272,149,158},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="2",tail="228"}, -- r121-kw-070
 },
 [1446]={
  {goal=1441,side=1,row=116,origin={-6841.79104477612,-3538.308457711443,-860,-445},target={-6754.228855721393,-3506.467661691542,-849,-441,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="1",tail="155555"}, -- r121-kw-031
  {goal=1441,side=1,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6746.268656716418,-3586.069651741293,-848,-451,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="",tail="1166666"}, -- r121-kw-032
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6754.228855721393,-3522.388059701493,-849,-443,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="111555"}, -- r121-kw-033
  {goal=1441,side=1,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6738.308457711443,-3522.388059701493,-847,-443,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="",tail="11111555"}, -- r121-kw-034
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6770.149253731343,-3506.467661691542,-851,-441,88},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="155335"}, -- r121-kw-035
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6754.228855721393,-3570.149253731343,-849,-449,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="111666"}, -- r121-kw-036
  {goal=1441,side=1,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6738.308457711443,-3570.149253731343,-847,-449,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="",tail="11111666"}, -- r121-kw-037
  {goal=1441,side=1,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6762.189054726368,-3578.109452736318,-850,-450,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="141666"}, -- r121-kw-038
  {goal=1441,side=1,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6770.149253731343,-3490.547263681592,-851,-439,88},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="",tail="15533335"}, -- r121-kw-039
  {goal=1441,side=1,row=116,origin={-6841.79104477612,-3538.308457711443,-860,-445},target={-6778.109452736318,-3601.990049751244,-852,-453,88},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="1",tail="4444666"}, -- r121-kw-040
  {goal=1441,side=1,row=116,origin={-6841.79104477612,-3538.308457711443,-860,-445},target={-6770.149253731343,-3594.029850746269,-851,-452,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="1",tail="4441666"}, -- r121-kw-041
  {goal=1441,side=2,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6754.228855721393,-3498.507462686567,-849,-440,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="",tail="1553555"}, -- r121-kw-042
  {goal=1441,side=2,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6746.268656716418,-3506.467661691542,-848,-441,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="",tail="1155555"}, -- r121-kw-043
  {goal=1441,side=2,row=116,origin={-6841.79104477612,-3538.308457711443,-860,-445},target={-6746.268656716418,-3522.388059701493,-848,-443,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="1",tail="1111555"}, -- r121-kw-044
  {goal=1441,side=2,row=116,origin={-6841.79104477612,-3538.308457711443,-860,-445},target={-6746.268656716418,-3570.149253731343,-848,-449,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="1",tail="1111666"}, -- r121-kw-045
  {goal=1441,side=2,row=116,origin={-6841.79104477612,-3538.308457711443,-860,-445},target={-6770.149253731343,-3498.507462686567,-851,-440,88},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="1",tail="1553335"}, -- r121-kw-046
  {goal=1441,side=2,row=116,origin={-6841.79104477612,-3538.308457711443,-860,-445},target={-6762.189054726368,-3586.069651741293,-850,-451,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="1",tail="1414666"}, -- r121-kw-047
  {goal=1441,side=2,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6778.109452736318,-3594.029850746269,-852,-452,88},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="444666"}, -- r121-kw-048
  {goal=1441,side=2,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6778.109452736318,-3609.950248756219,-852,-454,88},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="",tail="44444666"}, -- r121-kw-049
  {goal=1441,side=2,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6801.990049751244,-3601.990049751244,-855,-453,100},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="4444444"}, -- r121-kw-050
  {goal=1441,side=2,row=116,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6746.268656716418,-3546.268656716418,-848,-446,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="11",tail="1111111"}, -- r121-kw-051
  {goal=1441,side=2,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6730.348258706468,-3546.268656716418,-846,-446,86},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},head="",tail="111111111"}, -- r121-kw-052
  {goal=1441,side=1,row=117,origin={-6849.751243781095,-4135.323383084577,-861,-520},target={-6897.512437810946,-4135.323383084577,-867,-520,26},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="6",tail="22777"}, -- r121-kw-053
  {goal=1441,side=1,row=117,origin={-6849.751243781095,-4135.323383084577,-861,-520},target={-6897.512437810946,-4167.164179104478,-867,-524,16},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="6",tail="22228"}, -- r121-kw-054
  {goal=1441,side=1,row=117,origin={-6849.751243781095,-4135.323383084577,-861,-520},target={-6897.512437810946,-4151.243781094528,-867,-522,18},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="6",tail="22227"}, -- r121-kw-055
  {goal=1441,side=1,row=117,origin={-6841.79104477612,-4143.283582089553,-860,-521},target={-6897.512437810946,-4135.323383084577,-867,-520,26},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="",tail="22777"}, -- r121-kw-056
  {goal=1441,side=1,row=117,origin={-6849.751243781095,-4135.323383084577,-861,-520},target={-6889.55223880597,-4143.283582089553,-866,-521,22},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="6",tail="2277"}, -- r121-kw-057
  {goal=1441,side=1,row=117,origin={-6841.79104477612,-4143.283582089553,-860,-521},target={-6897.512437810946,-4167.164179104478,-867,-524,16},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="",tail="22228"}, -- r121-kw-058
  {goal=1441,side=1,row=117,origin={-6841.79104477612,-4143.283582089553,-860,-521},target={-6897.512437810946,-4151.243781094528,-867,-522,18},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="",tail="22227"}, -- r121-kw-059
  {goal=1441,side=2,row=117,origin={-6849.751243781095,-4135.323383084577,-861,-520},target={-6897.512437810946,-4143.283582089553,-867,-521,22},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="6",tail="22277"}, -- r121-kw-060
  {goal=1441,side=2,row=117,origin={-6849.751243781095,-4135.323383084577,-861,-520},target={-6889.55223880597,-4135.323383084577,-866,-520,24},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="6",tail="2777"}, -- r121-kw-061
  {goal=1441,side=2,row=117,origin={-6849.751243781095,-4135.323383084577,-861,-520},target={-6897.512437810946,-4159.203980099503,-867,-523,14},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="6",tail="22222"}, -- r121-kw-062
  {goal=1441,side=2,row=117,origin={-6841.79104477612,-4143.283582089553,-860,-521},target={-6897.512437810946,-4143.283582089553,-867,-521,22},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="",tail="22277"}, -- r121-kw-063
  {goal=1441,side=2,row=117,origin={-6849.751243781095,-4135.323383084577,-861,-520},target={-6889.55223880597,-4167.164179104478,-866,-524,18},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="6",tail="2228"}, -- r121-kw-064
  {goal=1441,side=2,row=117,origin={-6841.79104477612,-4135.323383084577,-860,-520},target={-6889.55223880597,-4151.243781094528,-866,-522,18},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="4",tail="2227"}, -- r121-kw-065
  {goal=1441,side=2,row=117,origin={-6841.79104477612,-4143.283582089553,-860,-521},target={-6889.55223880597,-4135.323383084577,-866,-520,24},bridge={-860,-521,-862,-523,3650,979,5,3700243001},head="",tail="2777"}, -- r121-kw-066
 },
 [1448]={
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6411.940298507463,-2543.283582089553,805,-320,548},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="33337233"}, -- r121-kw-001
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6443.781094527363,-2654.726368159204,809,-334,550},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="14644444"}, -- r121-kw-002
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6419.900497512438,-2535.323383084577,806,-319,550},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="33333373"}, -- r121-kw-003
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6435.820895522388,-2535.323383084577,808,-319,562},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="33333353"}, -- r121-kw-004
  {goal=1452,side=1,row=59,origin={6411.940298507463,-2614.925373134328,805,-329},target={6427.860696517413,-2527.363184079602,807,-318,556},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="7",tail="333333333"}, -- r121-kw-005
  {goal=1452,side=1,row=59,origin={6411.940298507463,-2614.925373134328,805,-329},target={6499.502487562189,-2599.004975124378,816,-327,570},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="7",tail="111111111"}, -- r121-kw-006
  {goal=1452,side=1,row=59,origin={6411.940298507463,-2606.965174129353,805,-328},target={6443.781094527363,-2535.323383084577,809,-319,566},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="2",tail="333333531"}, -- r121-kw-007
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2606.965174129353,804,-328},target={6419.900497512438,-2519.402985074627,806,-317,550},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="",tail="3333337333"}, -- r121-kw-008
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2606.965174129353,804,-328},target={6435.820895522388,-2519.402985074627,808,-317,560},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="",tail="3333333335"}, -- r121-kw-009
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2606.965174129353,804,-328},target={6507.462686567164,-2606.965174129353,817,-328,570},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="",tail="1111111116"}, -- r121-kw-010
  {goal=1452,side=1,row=59,origin={6411.940298507463,-2614.925373134328,805,-329},target={6491.542288557214,-2583.084577114428,815,-325,572},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="7",tail="11111155"}, -- r121-kw-011
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2606.965174129353,804,-328},target={6499.502487562189,-2575.124378109453,816,-324,572},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="",tail="111111555"}, -- r121-kw-012
  {goal=1452,side=1,row=59,origin={6411.940298507463,-2614.925373134328,805,-329},target={6491.542288557214,-2614.925373134328,815,-329,570},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="7",tail="11111166"}, -- r121-kw-013
  {goal=1452,side=1,row=59,origin={6403.980099502488,-2614.925373134328,804,-329},target={6459.701492537313,-2654.726368159204,811,-334,554},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="3",tail="14644466"}, -- r121-kw-014
  {goal=1452,side=1,row=59,origin={6411.940298507463,-2606.965174129353,805,-328},target={6459.701492537313,-2654.726368159204,811,-334,554},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="2",tail="14644466"}, -- r121-kw-015
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6491.542288557214,-2606.965174129353,815,-328,570},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="11111116"}, -- r121-kw-016
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6491.542288557214,-2591.044776119403,815,-326,572},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="11111115"}, -- r121-kw-017
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2614.925373134328,804,-329},target={6419.900497512438,-2527.363184079602,806,-318,550},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="3",tail="333333733"}, -- r121-kw-018
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2614.925373134328,804,-329},target={6435.820895522388,-2527.363184079602,808,-318,560},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="3",tail="333333335"}, -- r121-kw-019
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2614.925373134328,804,-329},target={6443.781094527363,-2535.323383084577,809,-319,566},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="3",tail="333333531"}, -- r121-kw-020
  {goal=1452,side=2,row=59,origin={6411.940298507463,-2606.965174129353,805,-328},target={6419.900497512438,-2527.363184079602,806,-318,550},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="2",tail="333333733"}, -- r121-kw-021
  {goal=1452,side=2,row=59,origin={6411.940298507463,-2606.965174129353,805,-328},target={6435.820895522388,-2527.363184079602,808,-318,560},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="2",tail="333333335"}, -- r121-kw-022
  {goal=1452,side=2,row=59,origin={6411.940298507463,-2606.965174129353,805,-328},target={6499.502487562189,-2606.965174129353,816,-328,570},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="2",tail="111111116"}, -- r121-kw-023
  {goal=1452,side=2,row=59,origin={6411.940298507463,-2606.965174129353,805,-328},target={6499.502487562189,-2591.044776119403,816,-326,572},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="2",tail="111111115"}, -- r121-kw-024
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6483.582089552239,-2583.084577114428,814,-325,572},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="11111153"}, -- r121-kw-025
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2614.925373134328,804,-329},target={6491.542288557214,-2575.124378109453,815,-324,572},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="3",tail="11555111"}, -- r121-kw-026
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2606.965174129353,804,-328},target={6499.502487562189,-2622.885572139303,816,-330,570},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="",tail="111111666"}, -- r121-kw-027
  {goal=1452,side=2,row=59,origin={6411.940298507463,-2614.925373134328,805,-329},target={6411.940298507463,-2535.323383084577,805,-319,548},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="7",tail="33333377"}, -- r121-kw-028
  {goal=1452,side=2,row=59,origin={6403.980099502488,-2622.885572139303,804,-330},target={6483.582089552239,-2622.885572139303,814,-330,570},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="33",tail="1111666"}, -- r121-kw-029
  {goal=1452,side=2,row=59,origin={6411.940298507463,-2614.925373134328,805,-329},target={6403.980099502488,-2543.283582089553,804,-320,546},bridge={804,-328,807,-327,22201,19875,13,1055804515},head="7",tail="33337237"}, -- r121-kw-030
 },
 [1450]={
  {goal=1452,side=1,row=197,origin={7104.477611940299,-2224.875621890547,892,-280},target={7064.676616915423,-2272.636815920398,887,-286,682},bridge={891,-280,887,-284,22987,22953,16,3520941841},head="2",tail="68"}, -- r121-kw-071
  {goal=1452,side=1,row=197,origin={7104.477611940299,-2224.875621890547,892,-280},target={7056.716417910447,-2264.676616915423,886,-285,684},bridge={891,-280,887,-284,22987,22953,16,3520941841},head="2",tail="24"}, -- r121-kw-072
  {goal=1452,side=1,row=197,origin={7104.477611940299,-2224.875621890547,892,-280},target={7056.716417910447,-2248.756218905473,886,-283,692},bridge={891,-280,887,-284,22987,22953,16,3520941841},head="2",tail="7"}, -- r121-kw-073
  {goal=1452,side=1,row=197,origin={7104.477611940299,-2224.875621890547,892,-280},target={7072.636815920398,-2264.676616915423,888,-285,686},bridge={891,-280,887,-284,22987,22953,16,3520941841},head="2",tail="6"}, -- r121-kw-074
  {goal=1452,side=2,row=197,origin={7104.477611940299,-2224.875621890547,892,-280},target={7064.676616915423,-2264.676616915423,887,-285,684},bridge={891,-280,887,-284,22987,22953,16,3520941841},head="2",tail="26"}, -- r121-kw-075
  {goal=1452,side=2,row=197,origin={7104.477611940299,-2224.875621890547,892,-280},target={7056.716417910447,-2256.716417910448,886,-284,688},bridge={891,-280,887,-284,22987,22953,16,3520941841},head="2",tail="2"}, -- r121-kw-076
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on existing surveyed Eastern Kingdoms crossings. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1433]={
  {goal=1435,side=1,row=187,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9946.268656716418,-3379.10447761194,-1250,-425,126},bridge={-1244,-424,-1247,-424,3431,3399,2,61523022},head="",tail="83748"}, -- r123-ed-094
  {goal=1435,side=1,row=187,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9938.308457711442,-3363.18407960199,-1249,-423,132},bridge={-1244,-424,-1247,-424,3431,3399,2,61523022},head="4",tail="837"}, -- r123-ed-095
  {goal=1435,side=2,row=187,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9938.308457711442,-3379.10447761194,-1249,-425,130},bridge={-1244,-424,-1247,-424,3431,3399,2,61523022},head="",tail="83744"}, -- r123-ed-096
  {goal=1435,side=2,row=187,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9930.348258706468,-3363.18407960199,-1248,-423,136},bridge={-1244,-424,-1247,-424,3431,3399,2,61523022},head="4",tail="833"}, -- r123-ed-097
 },
 [1434]={
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11299.50248756219,-807.9601990049752,-1420,-102,138},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="4",tail="155"}, -- r123-ed-001
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11307.46268656717,-800,-1421,-101,144},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="4",tail="553"}, -- r123-ed-002
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11315.42288557214,-792.0398009950248,-1422,-100,148},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="5537"}, -- r123-ed-003
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11299.50248756219,-792.0398009950248,-1420,-100,142},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="5535"}, -- r123-ed-004
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11291.54228855721,-800,-1419,-101,138},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="1555"}, -- r123-ed-005
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11323.38308457712,-839.8009950248756,-1423,-106,144},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="4",tail="462"}, -- r123-ed-006
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11323.38308457712,-855.7213930348258,-1423,-108,150},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="46244"}, -- r123-ed-007
  {goal=1431,side=1,row=168,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11315.42288557214,-807.9601990049752,-1422,-102,138},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="4",tail="35"}, -- r123-ed-008
  {goal=1431,side=2,row=168,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11299.50248756219,-800,-1420,-101,140},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="4",tail="555"}, -- r123-ed-009
  {goal=1431,side=2,row=168,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11315.42288557214,-800,-1422,-101,142},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="4",tail="335"}, -- r123-ed-010
  {goal=1431,side=2,row=168,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11323.38308457712,-847.7611940298508,-1423,-107,148},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="4",tail="4624"}, -- r123-ed-011
  {goal=1431,side=2,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11291.54228855721,-792.0398009950248,-1419,-100,140},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="5555"}, -- r123-ed-012
  {goal=1431,side=2,row=168,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11307.46268656717,-792.0398009950248,-1421,-100,148},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="4",tail="5533"}, -- r123-ed-013
  {goal=1431,side=2,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11323.38308457712,-784.0796019900498,-1423,-99,146},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="33573"}, -- r123-ed-014
  {goal=1431,side=2,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11315.42288557214,-855.7213930348258,-1422,-108,152},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="46246"}, -- r123-ed-015
  {goal=1431,side=2,row=168,origin={-11347.26368159204,-792.0398009950248,-1426,-100},target={-11331.34328358209,-855.7213930348258,-1424,-108,154},bridge={-1426,-100,-1423,-104,1905,1628,11,1149830321},head="",tail="462442"}, -- r123-ed-016
  {goal=1431,side=1,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11267.66169154229,-800,-1416,-101,138},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="1555516"}, -- r123-ed-017
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-815.9203980099503,-1427,-103},target={-11275.62189054726,-792.0398009950248,-1417,-100,138},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="6",tail="155551"}, -- r123-ed-018
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11275.62189054726,-792.0398009950248,-1417,-100,138},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="155551"}, -- r123-ed-019
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-823.8805970149253,-1427,-104},target={-11315.42288557214,-871.6417910447761,-1422,-110,160},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="1",tail="4624644"}, -- r123-ed-020
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-823.8805970149253,-1427,-104},target={-11323.38308457712,-768.1592039800995,-1423,-97,148},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="1",tail="3357333"}, -- r123-ed-021
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-823.8805970149253,-1427,-104},target={-11331.34328358209,-871.6417910447761,-1424,-110,158},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="1",tail="4624448"}, -- r123-ed-022
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-823.8805970149253,-1427,-104},target={-11307.46268656717,-768.1592039800995,-1421,-97,152},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="1",tail="5533333"}, -- r123-ed-023
  {goal=1431,side=1,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11299.50248756219,-760.1990049751244,-1420,-96,152},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="55333335"}, -- r123-ed-024
  {goal=1431,side=1,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11307.46268656717,-879.6019900497513,-1421,-111,164},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="46246446"}, -- r123-ed-025
  {goal=1431,side=1,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11315.42288557214,-760.1990049751244,-1422,-96,152},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="33573335"}, -- r123-ed-026
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11315.42288557214,-776.1194029850747,-1422,-98,150},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="335735"}, -- r123-ed-027
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-815.9203980099503,-1427,-103},target={-11315.42288557214,-776.1194029850747,-1422,-98,150},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="6",tail="335735"}, -- r123-ed-028
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11307.46268656717,-863.681592039801,-1421,-109,156},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="462466"}, -- r123-ed-029
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-815.9203980099503,-1427,-103},target={-11307.46268656717,-863.681592039801,-1421,-109,156},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="6",tail="462466"}, -- r123-ed-030
  {goal=1431,side=1,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11299.50248756219,-776.1194029850747,-1420,-98,150},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="553335"}, -- r123-ed-031
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11323.38308457712,-871.6417910447761,-1423,-110,158},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="4624444"}, -- r123-ed-032
  {goal=1431,side=2,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11315.42288557214,-879.6019900497513,-1422,-111,162},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="46244446"}, -- r123-ed-033
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-815.9203980099503,-1427,-103},target={-11323.38308457712,-871.6417910447761,-1423,-110,158},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="6",tail="4624444"}, -- r123-ed-034
  {goal=1431,side=2,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11323.38308457712,-760.1990049751244,-1423,-96,148},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="33573333"}, -- r123-ed-035
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11331.34328358209,-863.681592039801,-1424,-109,156},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="4624424"}, -- r123-ed-036
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-815.9203980099503,-1427,-103},target={-11331.34328358209,-863.681592039801,-1424,-109,156},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="6",tail="4624424"}, -- r123-ed-037
  {goal=1431,side=2,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11331.34328358209,-879.6019900497513,-1424,-111,160},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="46244448"}, -- r123-ed-038
  {goal=1431,side=2,row=173,origin={-11347.26368159204,-823.8805970149253,-1426,-104},target={-11307.46268656717,-760.1990049751244,-1421,-96,156},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="",tail="55333333"}, -- r123-ed-039
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-815.9203980099503,-1427,-103},target={-11307.46268656717,-768.1592039800995,-1421,-97,152},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="6",tail="5533333"}, -- r123-ed-040
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11307.46268656717,-768.1592039800995,-1421,-97,152},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="5533333"}, -- r123-ed-041
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-815.9203980099503,-1427,-103},target={-11323.38308457712,-768.1592039800995,-1423,-97,148},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="6",tail="3357333"}, -- r123-ed-042
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-831.8407960199005,-1427,-105},target={-11323.38308457712,-768.1592039800995,-1423,-97,148},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="5",tail="3357333"}, -- r123-ed-043
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-823.8805970149253,-1427,-104},target={-11307.46268656717,-871.6417910447761,-1421,-110,160},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="1",tail="4624646"}, -- r123-ed-044
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-823.8805970149253,-1427,-104},target={-11275.62189054726,-792.0398009950248,-1417,-100,138},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="1",tail="155551"}, -- r123-ed-045
  {goal=1431,side=2,row=173,origin={-11355.22388059702,-823.8805970149253,-1427,-104},target={-11315.42288557214,-776.1194029850747,-1422,-98,150},bridge={-1426,-104,-1423,-104,1893,1628,7,940663283},head="1",tail="335735"}, -- r123-ed-046
  {goal=1436,side=1,row=179,origin={-11267.66169154229,409.9502487562189,-1416,51},target={-11259.70149253731,346.2686567164179,-1415,43,60},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="844",tail="41448"}, -- r123-ed-047
  {goal=1436,side=1,row=179,origin={-11275.62189054726,409.9502487562189,-1417,51},target={-11235.82089552239,409.9502487562189,-1412,51,76},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="444",tail="15533"}, -- r123-ed-048
  {goal=1436,side=1,row=179,origin={-11275.62189054726,401.9900497512438,-1417,50},target={-11267.66169154229,338.3084577114428,-1416,42,56},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="44",tail="414488"}, -- r123-ed-049
  {goal=1436,side=1,row=179,origin={-11267.66169154229,417.9104477611941,-1416,52},target={-11243.78109452736,354.228855721393,-1413,44,58},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="8444",tail="4164"}, -- r123-ed-050
  {goal=1436,side=1,row=179,origin={-11275.62189054726,417.9104477611941,-1417,52},target={-11227.86069651741,394.0298507462687,-1411,49,70},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4444",tail="1551"}, -- r123-ed-051
  {goal=1436,side=1,row=179,origin={-11283.58208955224,378.1094527363184,-1418,47},target={-11211.94029850746,401.9900497512438,-1409,50,62},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="5",tail="155151"}, -- r123-ed-052
  {goal=1436,side=1,row=179,origin={-11275.62189054726,394.0298507462687,-1417,49},target={-11211.94029850746,394.0298507462687,-1409,49,62},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4",tail="155156"}, -- r123-ed-053
  {goal=1436,side=1,row=179,origin={-11259.70149253731,409.9502487562189,-1415,51},target={-11227.86069651741,394.0298507462687,-1411,49,70},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="884",tail="1551"}, -- r123-ed-054
  {goal=1436,side=1,row=179,origin={-11259.70149253731,409.9502487562189,-1415,51},target={-11235.82089552239,401.9900497512438,-1412,50,74},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="884",tail="1553"}, -- r123-ed-055
  {goal=1436,side=1,row=179,origin={-11267.66169154229,401.9900497512438,-1416,50},target={-11219.90049751244,401.9900497512438,-1410,50,66},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="84",tail="15515"}, -- r123-ed-056
  {goal=1436,side=1,row=179,origin={-11275.62189054726,417.9104477611941,-1417,52},target={-11251.74129353234,346.2686567164179,-1414,43,58},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4444",tail="41444"}, -- r123-ed-057
  {goal=1436,side=1,row=179,origin={-11275.62189054726,417.9104477611941,-1417,52},target={-11235.82089552239,362.1890547263682,-1412,45,64},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4444",tail="4116"}, -- r123-ed-058
  {goal=1436,side=1,row=179,origin={-11267.66169154229,417.9104477611941,-1416,52},target={-11227.86069651741,378.1094527363184,-1411,47,64},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="8444",tail="1111"}, -- r123-ed-059
  {goal=1436,side=1,row=179,origin={-11267.66169154229,417.9104477611941,-1416,52},target={-11235.82089552239,401.9900497512438,-1412,50,74},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="8444",tail="1553"}, -- r123-ed-060
  {goal=1436,side=1,row=179,origin={-11275.62189054726,409.9502487562189,-1417,51},target={-11219.90049751244,401.9900497512438,-1410,50,66},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="444",tail="15515"}, -- r123-ed-061
  {goal=1436,side=1,row=179,origin={-11275.62189054726,394.0298507462687,-1417,49},target={-11211.94029850746,409.9502487562189,-1409,51,60},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4",tail="1551513"}, -- r123-ed-062
  {goal=1436,side=1,row=179,origin={-11283.58208955224,378.1094527363184,-1418,47},target={-11267.66169154229,338.3084577114428,-1416,42,56},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="5",tail="414488"}, -- r123-ed-063
  {goal=1436,side=2,row=179,origin={-11267.66169154229,401.9900497512438,-1416,50},target={-11267.66169154229,346.2686567164179,-1416,43,60},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="84",tail="414482"}, -- r123-ed-064
  {goal=1436,side=2,row=179,origin={-11259.70149253731,409.9502487562189,-1415,51},target={-11251.74129353234,346.2686567164179,-1414,43,58},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="884",tail="41444"}, -- r123-ed-065
  {goal=1436,side=2,row=179,origin={-11275.62189054726,417.9104477611941,-1417,52},target={-11235.82089552239,401.9900497512438,-1412,50,74},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4444",tail="1553"}, -- r123-ed-066
  {goal=1436,side=2,row=179,origin={-11283.58208955224,386.0696517412936,-1418,48},target={-11211.94029850746,394.0298507462687,-1409,49,62},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="1",tail="155156"}, -- r123-ed-067
  {goal=1436,side=2,row=179,origin={-11275.62189054726,417.9104477611941,-1417,52},target={-11243.78109452736,354.228855721393,-1413,44,58},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4444",tail="4164"}, -- r123-ed-068
  {goal=1436,side=2,row=179,origin={-11275.62189054726,409.9502487562189,-1417,51},target={-11259.70149253731,346.2686567164179,-1415,43,60},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="444",tail="41448"}, -- r123-ed-069
  {goal=1436,side=2,row=179,origin={-11267.66169154229,409.9502487562189,-1416,51},target={-11235.82089552239,409.9502487562189,-1412,51,76},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="844",tail="15533"}, -- r123-ed-070
  {goal=1436,side=2,row=179,origin={-11275.62189054726,401.9900497512438,-1417,50},target={-11211.94029850746,401.9900497512438,-1409,50,62},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="44",tail="155151"}, -- r123-ed-071
  {goal=1436,side=2,row=179,origin={-11275.62189054726,386.0696517412936,-1417,48},target={-11211.94029850746,417.9104477611941,-1409,52,60},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="",tail="15515133"}, -- r123-ed-072
  {goal=1436,side=2,row=179,origin={-11275.62189054726,386.0696517412936,-1417,48},target={-11203.98009950249,409.9502487562189,-1408,51,56},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="",tail="15515131"}, -- r123-ed-073
  {goal=1436,side=2,row=179,origin={-11259.70149253731,409.9502487562189,-1415,51},target={-11243.78109452736,354.228855721393,-1413,44,58},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="884",tail="4164"}, -- r123-ed-074
  {goal=1436,side=2,row=179,origin={-11267.66169154229,409.9502487562189,-1416,51},target={-11227.86069651741,394.0298507462687,-1411,49,70},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="844",tail="1551"}, -- r123-ed-075
  {goal=1436,side=2,row=179,origin={-11259.70149253731,409.9502487562189,-1415,51},target={-11235.82089552239,362.1890547263682,-1412,45,64},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="884",tail="4116"}, -- r123-ed-076
  {goal=1436,side=2,row=179,origin={-11275.62189054726,417.9104477611941,-1417,52},target={-11227.86069651741,378.1094527363184,-1411,47,64},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="4444",tail="1111"}, -- r123-ed-077
  {goal=1436,side=2,row=179,origin={-11267.66169154229,409.9502487562189,-1416,51},target={-11219.90049751244,401.9900497512438,-1410,50,66},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="844",tail="15515"}, -- r123-ed-078
  {goal=1436,side=2,row=179,origin={-11283.58208955224,378.1094527363184,-1418,47},target={-11211.94029850746,409.9502487562189,-1409,51,60},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="5",tail="1551513"}, -- r123-ed-079
  {goal=1436,side=2,row=179,origin={-11283.58208955224,378.1094527363184,-1418,47},target={-11267.66169154229,346.2686567164179,-1416,43,60},bridge={-1417,48,-1415,47,1982,23,7,2972020040},head="5",tail="414482"}, -- r123-ed-080
 },
 [1435]={
  {goal=1433,side=1,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9882.587064676618,-3395.024875621891,-1242,-427,186},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="48"}, -- r123-ed-081
  {goal=1433,side=1,row=185,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9874.626865671642,-3387.064676616916,-1241,-426,190},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="3",tail="4"}, -- r123-ed-082
  {goal=1433,side=1,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9874.626865671642,-3402.985074626866,-1241,-428,190},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="444"}, -- r123-ed-083
  {goal=1433,side=1,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9890.547263681592,-3402.985074626866,-1243,-428,182},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="488"}, -- r123-ed-084
  {goal=1433,side=1,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9882.587064676618,-3410.945273631841,-1242,-429,186},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="4448"}, -- r123-ed-085
  {goal=1433,side=1,row=185,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9874.626865671642,-3418.905472636816,-1241,-430,184},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="3",tail="44444"}, -- r123-ed-086
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9874.626865671642,-3395.024875621891,-1241,-427,192},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="3",tail="44"}, -- r123-ed-087
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="484"}, -- r123-ed-088
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9890.547263681592,-3395.024875621891,-1243,-427,182},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="3",tail="482"}, -- r123-ed-089
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9874.626865671642,-3410.945273631841,-1241,-429,188},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="3",tail="4444"}, -- r123-ed-090
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="44484"}, -- r123-ed-091
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="",tail="44446"}, -- r123-ed-092
  {goal=1433,side=2,row=185,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},head="3",tail="4848"}, -- r123-ed-093
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on existing surveyed Hinterlands, Tanaris and Un’Goro local walks. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1424]={
  {goal=1425,side=1,row=144,origin={-218.9054726368159,-1938.308457711443,-28,-244},target={-179.1044776119403,-1914.427860696517,-23,-241,266},bridge={-27,-243,-25,-241,14192,14226,5,3068073221},head="5",tail="11"}, -- r125-dry-081
  {goal=1425,side=1,row=144,origin={-210.9452736318408,-1930.348258706468,-27,-243},target={-179.1044776119403,-1914.427860696517,-23,-241,266},bridge={-27,-243,-25,-241,14192,14226,5,3068073221},head="",tail="11"}, -- r125-dry-082
 },
 [1425]={
  {goal=1425,side=1,row=49,origin={75.62189054726369,-4095.522388059701,9,-515},target={27.86069651741294,-4111.442786069651,3,-517,122},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="2222",tail="742"}, -- r125-dry-001
  {goal=1425,side=1,row=49,origin={83.58208955223881,-4103.482587064676,10,-516},target={35.82089552238806,-4103.482587064676,4,-516,130},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="223222",tail="7"}, -- r125-dry-002
  {goal=1425,side=1,row=49,origin={67.66169154228857,-4103.482587064676,8,-516},target={27.86069651741294,-4111.442786069651,3,-517,122},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="3222",tail="742"}, -- r125-dry-003
  {goal=1425,side=1,row=49,origin={75.62189054726369,-4111.442786069651,9,-517},target={35.82089552238806,-4103.482587064676,4,-516,130},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="323222",tail="7"}, -- r125-dry-004
  {goal=1425,side=1,row=49,origin={43.78109452736319,-4095.522388059701,5,-515},target={11.94029850746269,-4119.402985074627,1,-518,118},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="",tail="742784"}, -- r125-dry-005
  {goal=1425,side=1,row=49,origin={67.66169154228857,-4095.522388059701,8,-515},target={19.90049751243781,-4087.562189054726,2,-514,122},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="222",tail="777"}, -- r125-dry-006
  {goal=1425,side=1,row=49,origin={67.66169154228857,-4095.522388059701,8,-515},target={35.82089552238806,-4087.562189054726,4,-514,130},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="222",tail="775"}, -- r125-dry-007
  {goal=1425,side=1,row=49,origin={59.70149253731343,-4087.562189054726,7,-514},target={11.94029850746269,-4095.522388059701,1,-515,122},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="82",tail="7722"}, -- r125-dry-008
  {goal=1425,side=1,row=49,origin={51.74129353233831,-4095.522388059701,6,-515},target={3.980099502487562,-4103.482587064676,0,-516,122},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="2",tail="77228"}, -- r125-dry-009
  {goal=1425,side=1,row=49,origin={51.74129353233831,-4095.522388059701,6,-515},target={3.980099502487562,-4087.562189054726,0,-514,124},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="2",tail="77227"}, -- r125-dry-010
  {goal=1425,side=2,row=49,origin={75.62189054726369,-4103.482587064676,9,-516},target={35.82089552238806,-4111.442786069651,4,-517,126},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="23222",tail="74"}, -- r125-dry-011
  {goal=1425,side=2,row=49,origin={67.66169154228857,-4087.562189054726,8,-514},target={19.90049751243781,-4095.522388059701,2,-515,122},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="822",tail="772"}, -- r125-dry-012
  {goal=1425,side=2,row=49,origin={59.70149253731343,-4095.522388059701,7,-515},target={11.94029850746269,-4103.482587064676,1,-516,122},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="22",tail="7728"}, -- r125-dry-013
  {goal=1425,side=2,row=49,origin={59.70149253731343,-4095.522388059701,7,-515},target={11.94029850746269,-4087.562189054726,1,-514,124},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="22",tail="7727"}, -- r125-dry-014
  {goal=1425,side=2,row=49,origin={59.70149253731343,-4079.601990049751,7,-513},target={19.90049751243781,-4095.522388059701,2,-515,122},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="482",tail="772"}, -- r125-dry-015
  {goal=1425,side=2,row=49,origin={67.66169154228857,-4087.562189054726,8,-514},target={27.86069651741294,-4103.482587064676,3,-516,124},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="822",tail="747"}, -- r125-dry-016
  {goal=1425,side=2,row=49,origin={67.66169154228857,-4087.562189054726,8,-514},target={27.86069651741294,-4087.562189054726,3,-514,126},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="822",tail="773"}, -- r125-dry-017
  {goal=1425,side=2,row=49,origin={59.70149253731343,-4095.522388059701,7,-515},target={35.82089552238806,-4079.601990049751,4,-513,128},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="22",tail="7735"}, -- r125-dry-018
  {goal=1425,side=2,row=49,origin={59.70149253731343,-4079.601990049751,7,-513},target={27.86069651741294,-4103.482587064676,3,-516,124},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="482",tail="747"}, -- r125-dry-019
  {goal=1425,side=2,row=49,origin={59.70149253731343,-4079.601990049751,7,-513},target={27.86069651741294,-4087.562189054726,3,-514,126},bridge={5,-515,5,-517,14556,10661,9,3555714006},head="482",tail="773"}, -- r125-dry-020
  {goal=1425,side=1,row=50,origin={417.9104477611941,-3745.273631840796,52,-471},target={425.8706467661692,-3673.63184079602,53,-462,124},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="",tail="335333"}, -- r125-dry-021
  {goal=1425,side=1,row=50,origin={433.8308457711443,-3745.273631840796,54,-471},target={394.0298507462687,-3705.47263681592,49,-466,128},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="22",tail="3227"}, -- r125-dry-022
  {goal=1425,side=1,row=50,origin={433.8308457711443,-3745.273631840796,54,-471},target={386.0696517412936,-3713.432835820895,48,-467,130},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="22",tail="2227"}, -- r125-dry-023
  {goal=1425,side=1,row=50,origin={425.8706467661692,-3753.233830845771,53,-472},target={394.0298507462687,-3705.47263681592,49,-466,128},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="23",tail="3227"}, -- r125-dry-024
  {goal=1425,side=1,row=50,origin={417.9104477611941,-3753.233830845771,52,-472},target={378.1094527363184,-3713.432835820895,47,-467,130},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="3",tail="22227"}, -- r125-dry-025
  {goal=1425,side=1,row=50,origin={433.8308457711443,-3745.273631840796,54,-471},target={425.8706467661692,-3689.55223880597,53,-464,126},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="22",tail="3353"}, -- r125-dry-026
  {goal=1425,side=1,row=50,origin={425.8706467661692,-3753.233830845771,53,-472},target={425.8706467661692,-3689.55223880597,53,-464,126},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="23",tail="3353"}, -- r125-dry-027
  {goal=1425,side=1,row=50,origin={417.9104477611941,-3753.233830845771,52,-472},target={449.7512437810946,-3689.55223880597,56,-464,124},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="3",tail="5555"}, -- r125-dry-028
  {goal=1425,side=1,row=50,origin={425.8706467661692,-3745.273631840796,53,-471},target={449.7512437810946,-3689.55223880597,56,-464,124},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="2",tail="5555"}, -- r125-dry-029
  {goal=1425,side=1,row=50,origin={417.9104477611941,-3745.273631840796,52,-471},target={386.0696517412936,-3689.55223880597,48,-464,128},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="",tail="32777"}, -- r125-dry-030
  {goal=1425,side=2,row=50,origin={425.8706467661692,-3745.273631840796,53,-471},target={378.1094527363184,-3713.432835820895,47,-467,130},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="2",tail="22227"}, -- r125-dry-031
  {goal=1425,side=2,row=50,origin={425.8706467661692,-3745.273631840796,53,-471},target={425.8706467661692,-3681.592039800995,53,-463,124},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="2",tail="33533"}, -- r125-dry-032
  {goal=1425,side=2,row=50,origin={417.9104477611941,-3753.233830845771,52,-472},target={425.8706467661692,-3681.592039800995,53,-463,124},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="3",tail="33533"}, -- r125-dry-033
  {goal=1425,side=2,row=50,origin={417.9104477611941,-3745.273631840796,52,-471},target={457.7114427860697,-3689.55223880597,57,-464,124},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="",tail="55155"}, -- r125-dry-034
  {goal=1425,side=2,row=50,origin={417.9104477611941,-3745.273631840796,52,-471},target={449.7512437810946,-3681.592039800995,56,-463,122},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="",tail="35555"}, -- r125-dry-035
  {goal=1425,side=2,row=50,origin={425.8706467661692,-3745.273631840796,53,-471},target={394.0298507462687,-3689.55223880597,49,-464,128},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="2",tail="3777"}, -- r125-dry-036
  {goal=1425,side=2,row=50,origin={417.9104477611941,-3745.273631840796,52,-471},target={378.1094527363184,-3697.512437810945,47,-465,128},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="",tail="22777"}, -- r125-dry-037
  {goal=1425,side=2,row=50,origin={425.8706467661692,-3745.273631840796,53,-471},target={409.9502487562189,-3689.55223880597,51,-464,124},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="2",tail="3775"}, -- r125-dry-038
  {goal=1425,side=2,row=50,origin={433.8308457711443,-3745.273631840796,54,-471},target={441.7910447761194,-3697.512437810945,55,-465,124},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="22",tail="555"}, -- r125-dry-039
  {goal=1425,side=2,row=50,origin={417.9104477611941,-3753.233830845771,52,-472},target={394.0298507462687,-3689.55223880597,49,-464,128},bridge={52,-471,52,-468,15086,10661,13,1464149629},head="3",tail="3777"}, -- r125-dry-040
  {goal=1425,side=1,row=51,origin={624.8756218905472,-3665.671641791045,78,-461},target={585.0746268656717,-3617.910447761194,73,-455,112},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="32",tail="3373"}, -- r125-dry-041
  {goal=1425,side=1,row=51,origin={616.9154228855722,-3657.71144278607,77,-460},target={585.0746268656717,-3601.990049751244,73,-453,106},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="",tail="337333"}, -- r125-dry-042
  {goal=1425,side=1,row=51,origin={624.8756218905472,-3657.71144278607,78,-460},target={553.2338308457712,-3657.71144278607,69,-460,104},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="2",tail="22228"}, -- r125-dry-043
  {goal=1425,side=1,row=51,origin={624.8756218905472,-3665.671641791045,78,-461},target={585.0746268656717,-3681.592039800995,73,-463,120},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="32",tail="4448"}, -- r125-dry-044
  {goal=1425,side=1,row=51,origin={624.8756218905472,-3665.671641791045,78,-461},target={561.1940298507462,-3665.671641791045,70,-461,110},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="32",tail="2288"}, -- r125-dry-045
  {goal=1425,side=1,row=51,origin={624.8756218905472,-3657.71144278607,78,-460},target={577.1144278606965,-3689.55223880597,72,-464,118},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="2",tail="44488"}, -- r125-dry-046
  {goal=1425,side=1,row=51,origin={624.8756218905472,-3657.71144278607,78,-460},target={577.1144278606965,-3609.950248756219,72,-454,106},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="2",tail="37733"}, -- r125-dry-047
  {goal=1425,side=1,row=51,origin={616.9154228855722,-3657.71144278607,77,-460},target={545.273631840796,-3665.671641791045,68,-461,102},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="",tail="222288"}, -- r125-dry-048
  {goal=1425,side=1,row=51,origin={624.8756218905472,-3657.71144278607,78,-460},target={593.0348258706467,-3609.950248756219,74,-454,112},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="2",tail="33735"}, -- r125-dry-049
  {goal=1425,side=1,row=51,origin={624.8756218905472,-3665.671641791045,78,-461},target={569.1542288557214,-3625.870646766169,71,-456,106},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="32",tail="2773"}, -- r125-dry-050
  {goal=1425,side=2,row=51,origin={624.8756218905472,-3657.71144278607,78,-460},target={585.0746268656717,-3609.950248756219,73,-454,108},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="2",tail="33733"}, -- r125-dry-051
  {goal=1425,side=2,row=51,origin={624.8756218905472,-3665.671641791045,78,-461},target={561.1940298507462,-3657.71144278607,70,-460,108},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="32",tail="2228"}, -- r125-dry-052
  {goal=1425,side=2,row=51,origin={624.8756218905472,-3657.71144278607,78,-460},target={553.2338308457712,-3665.671641791045,69,-461,108},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="2",tail="22288"}, -- r125-dry-053
  {goal=1425,side=2,row=51,origin={624.8756218905472,-3665.671641791045,78,-461},target={577.1144278606965,-3681.592039800995,72,-463,118},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="32",tail="4488"}, -- r125-dry-054
  {goal=1425,side=2,row=51,origin={624.8756218905472,-3665.671641791045,78,-461},target={577.1144278606965,-3617.910447761194,72,-455,108},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="32",tail="3773"}, -- r125-dry-055
  {goal=1425,side=2,row=51,origin={616.9154228855722,-3657.71144278607,77,-460},target={577.1144278606965,-3697.512437810945,72,-465,118},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="",tail="444884"}, -- r125-dry-056
  {goal=1425,side=2,row=51,origin={616.9154228855722,-3657.71144278607,77,-460},target={545.273631840796,-3673.63184079602,68,-462,106},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="",tail="222888"}, -- r125-dry-057
  {goal=1425,side=2,row=51,origin={616.9154228855722,-3657.71144278607,77,-460},target={553.2338308457712,-3681.592039800995,69,-463,112},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="",tail="228884"}, -- r125-dry-058
  {goal=1425,side=2,row=51,origin={624.8756218905472,-3665.671641791045,78,-461},target={569.1542288557214,-3633.830845771144,71,-457,106},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="32",tail="277"}, -- r125-dry-059
  {goal=1425,side=2,row=51,origin={616.9154228855722,-3657.71144278607,77,-460},target={569.1542288557214,-3617.910447761194,71,-455,104},bridge={77,-460,74,-459,15501,10661,14,1003125420},head="",tail="27733"}, -- r125-dry-060
  {goal=1425,side=1,row=113,origin={378.1094527363184,-2957.213930348259,47,-372},target={338.3084577114428,-2933.333333333333,42,-369,116},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="4",tail="333372"}, -- r125-dry-061
  {goal=1425,side=1,row=113,origin={386.0696517412936,-2949.253731343284,48,-371},target={354.228855721393,-2933.333333333333,44,-369,118},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="84",tail="33333"}, -- r125-dry-062
  {goal=1425,side=1,row=113,origin={378.1094527363184,-2957.213930348259,47,-372},target={362.1890547263682,-2925.373134328358,45,-368,120},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="4",tail="333335"}, -- r125-dry-063
  {goal=1425,side=1,row=113,origin={378.1094527363184,-2957.213930348259,47,-372},target={346.2686567164179,-2925.373134328358,43,-368,116},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="4",tail="333337"}, -- r125-dry-064
  {goal=1425,side=1,row=113,origin={378.1094527363184,-2957.213930348259,47,-372},target={306.4676616915423,-2965.174129353234,38,-373,114},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="4",tail="222722"}, -- r125-dry-065
  {goal=1425,side=1,row=113,origin={378.1094527363184,-2965.174129353234,47,-373},target={338.3084577114428,-3020.89552238806,42,-380,126},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="",tail="884846"}, -- r125-dry-066
  {goal=1425,side=1,row=113,origin={378.1094527363184,-2965.174129353234,47,-373},target={322.3880597014925,-3020.89552238806,40,-380,120},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="",tail="884848"}, -- r125-dry-067
  {goal=1425,side=1,row=113,origin={378.1094527363184,-2965.174129353234,47,-373},target={322.3880597014925,-2925.373134328358,40,-368,114},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="",tail="377737"}, -- r125-dry-068
  {goal=1425,side=1,row=113,origin={378.1094527363184,-2965.174129353234,47,-373},target={306.4676616915423,-3004.97512437811,38,-378,116},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="",tail="228888"}, -- r125-dry-069
  {goal=1425,side=1,row=113,origin={386.0696517412936,-2949.253731343284,48,-371},target={322.3880597014925,-2997.014925373134,40,-377,116},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="84",tail="2888"}, -- r125-dry-070
  {goal=1425,side=2,row=113,origin={378.1094527363184,-2965.174129353234,47,-373},target={362.1890547263682,-2917.412935323383,45,-367,118},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="",tail="3333335"}, -- r125-dry-071
  {goal=1425,side=2,row=113,origin={378.1094527363184,-2965.174129353234,47,-373},target={346.2686567164179,-2917.412935323383,43,-367,116},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="",tail="3333337"}, -- r125-dry-072
  {goal=1425,side=2,row=113,origin={378.1094527363184,-2965.174129353234,47,-373},target={298.5074626865672,-2965.174129353234,37,-373,114},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="",tail="2227222"}, -- r125-dry-073
  {goal=1425,side=2,row=113,origin={378.1094527363184,-2965.174129353234,47,-373},target={306.4676616915423,-2941.293532338309,38,-370,110},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="",tail="227777"}, -- r125-dry-074
  {goal=1425,side=2,row=113,origin={386.0696517412936,-2949.253731343284,48,-371},target={330.3482587064677,-3004.97512437811,41,-378,120},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="84",tail="8848"}, -- r125-dry-075
  {goal=1425,side=2,row=113,origin={386.0696517412936,-2949.253731343284,48,-371},target={330.3482587064677,-2941.293532338309,41,-370,114},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="84",tail="3777"}, -- r125-dry-076
  {goal=1425,side=2,row=113,origin={378.1094527363184,-2957.213930348259,47,-372},target={322.3880597014925,-3012.935323383085,40,-379,118},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="4",tail="88488"}, -- r125-dry-077
  {goal=1425,side=2,row=113,origin={378.1094527363184,-2957.213930348259,47,-372},target={322.3880597014925,-2933.333333333333,40,-369,114},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="4",tail="37777"}, -- r125-dry-078
  {goal=1425,side=2,row=113,origin={378.1094527363184,-2957.213930348259,47,-372},target={314.4278606965174,-3004.97512437811,39,-378,116},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="4",tail="28888"}, -- r125-dry-079
  {goal=1425,side=2,row=113,origin={386.0696517412936,-2949.253731343284,48,-371},target={322.3880597014925,-2949.253731343284,40,-371,114},bridge={47,-373,44,-374,15030,10661,13,1495052728},head="84",tail="2777"}, -- r125-dry-080
 },
 [1446]={
  {goal=1446,side=1,row=37,origin={-9213.930348258707,-4278.606965174129,-1158,-538},target={-9253.731343283582,-4230.845771144279,-1163,-532,26},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="4",tail="77"}, -- r125-dry-086
  {goal=1446,side=1,row=37,origin={-9213.930348258707,-4278.606965174129,-1158,-538},target={-9253.731343283582,-4254.726368159204,-1163,-535,36},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="4",tail="82"}, -- r125-dry-087
  {goal=1446,side=1,row=37,origin={-9213.930348258707,-4278.606965174129,-1158,-538},target={-9221.890547263682,-4254.726368159204,-1159,-535,38},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="4",tail="16"}, -- r125-dry-088
  {goal=1446,side=1,row=37,origin={-9213.930348258707,-4286.567164179105,-1158,-539},target={-9269.651741293532,-4230.845771144279,-1165,-532,22},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="",tail="7722"}, -- r125-dry-089
  {goal=1446,side=1,row=37,origin={-9213.930348258707,-4278.606965174129,-1158,-538},target={-9245.771144278608,-4238.805970149254,-1162,-533,28},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="4",tail="7"}, -- r125-dry-090
  {goal=1446,side=1,row=37,origin={-9213.930348258707,-4286.567164179105,-1158,-539},target={-9277.611940298508,-4214.925373134329,-1166,-530,16},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="",tail="77277"}, -- r125-dry-091
  {goal=1446,side=1,row=37,origin={-9213.930348258707,-4286.567164179105,-1158,-539},target={-9285.572139303482,-4230.845771144279,-1167,-532,22},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="",tail="772222"}, -- r125-dry-092
  {goal=1446,side=1,row=37,origin={-9213.930348258707,-4286.567164179105,-1158,-539},target={-9285.572139303482,-4206.965174129354,-1167,-529,14},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="",tail="772777"}, -- r125-dry-093
  {goal=1446,side=2,row=37,origin={-9213.930348258707,-4286.567164179105,-1158,-539},target={-9261.691542288558,-4230.845771144279,-1164,-532,22},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="",tail="772"}, -- r125-dry-094
  {goal=1446,side=2,row=37,origin={-9213.930348258707,-4278.606965174129,-1158,-538},target={-9253.731343283582,-4238.805970149254,-1163,-533,28},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="4",tail="27"}, -- r125-dry-095
  {goal=1446,side=2,row=37,origin={-9213.930348258707,-4286.567164179105,-1158,-539},target={-9213.930348258707,-4254.726368159204,-1158,-535,42},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="",tail="161"}, -- r125-dry-096
  {goal=1446,side=2,row=37,origin={-9213.930348258707,-4278.606965174129,-1158,-538},target={-9245.771144278608,-4254.726368159204,-1162,-535,34},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="4",tail="8"}, -- r125-dry-097
  {goal=1446,side=2,row=37,origin={-9213.930348258707,-4286.567164179105,-1158,-539},target={-9269.651741293532,-4222.885572139304,-1165,-531,18},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="",tail="7727"}, -- r125-dry-098
  {goal=1446,side=2,row=37,origin={-9213.930348258707,-4278.606965174129,-1158,-538},target={-9237.810945273632,-4238.805970149254,-1161,-533,30},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="4",tail="3"}, -- r125-dry-099
  {goal=1446,side=2,row=37,origin={-9213.930348258707,-4278.606965174129,-1158,-538},target={-9229.850746268658,-4246.766169154229,-1160,-534,34},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="4",tail="1"}, -- r125-dry-100
  {goal=1446,side=2,row=37,origin={-9213.930348258707,-4286.567164179105,-1158,-539},target={-9277.611940298508,-4230.845771144279,-1166,-532,22},bridge={-1158,-539,-1161,-534,1497,979,17,244770216},head="",tail="77222"}, -- r125-dry-101
  {goal=1446,side=1,row=38,origin={-8967.164179104479,-2025.870646766169,-1127,-255},target={-8975.124378109453,-2073.63184079602,-1128,-261,18},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="1",tail="482"}, -- r125-dry-102
  {goal=1446,side=1,row=38,origin={-8959.203980099503,-2025.870646766169,-1126,-255},target={-8983.084577114429,-2081.592039800995,-1129,-262,20},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="",tail="4828"}, -- r125-dry-103
  {goal=1446,side=1,row=38,origin={-8959.203980099503,-2025.870646766169,-1126,-255},target={-8991.044776119403,-2089.55223880597,-1130,-263,20},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="",tail="48288"}, -- r125-dry-104
  {goal=1446,side=1,row=38,origin={-8967.164179104479,-2025.870646766169,-1127,-255},target={-8959.203980099503,-2065.671641791045,-1126,-260,18},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="1",tail="4"}, -- r125-dry-105
  {goal=1446,side=1,row=38,origin={-8967.164179104479,-2025.870646766169,-1127,-255},target={-8951.243781094528,-2057.71144278607,-1125,-259,26},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="1",tail="1"}, -- r125-dry-106
  {goal=1446,side=1,row=38,origin={-8959.203980099503,-2025.870646766169,-1126,-255},target={-8983.084577114429,-2097.512437810945,-1129,-264,14},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="",tail="482844"}, -- r125-dry-107
  {goal=1446,side=1,row=38,origin={-8959.203980099503,-2025.870646766169,-1126,-255},target={-8991.044776119403,-2105.47263681592,-1130,-265,14},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="",tail="4828448"}, -- r125-dry-108
  {goal=1446,side=1,row=38,origin={-8967.164179104479,-2025.870646766169,-1127,-255},target={-8975.124378109453,-2105.47263681592,-1128,-265,12},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="1",tail="4828446"}, -- r125-dry-109
  {goal=1446,side=2,row=38,origin={-8959.203980099503,-2025.870646766169,-1126,-255},target={-8983.084577114429,-2073.63184079602,-1129,-261,22},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="",tail="4822"}, -- r125-dry-110
  {goal=1446,side=2,row=38,origin={-8967.164179104479,-2025.870646766169,-1127,-255},target={-8967.164179104479,-2073.63184079602,-1127,-261,16},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="1",tail="48"}, -- r125-dry-111
  {goal=1446,side=2,row=38,origin={-8959.203980099503,-2025.870646766169,-1126,-255},target={-8983.084577114429,-2089.55223880597,-1129,-263,18},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="",tail="48284"}, -- r125-dry-112
  {goal=1446,side=2,row=38,origin={-8959.203980099503,-2025.870646766169,-1126,-255},target={-8991.044776119403,-2097.512437810945,-1130,-264,16},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="",tail="482848"}, -- r125-dry-113
  {goal=1446,side=2,row=38,origin={-8959.203980099503,-2025.870646766169,-1126,-255},target={-8983.084577114429,-2105.47263681592,-1129,-265,12},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="",tail="4828444"}, -- r125-dry-114
  {goal=1446,side=2,row=38,origin={-8967.164179104479,-2025.870646766169,-1127,-255},target={-8975.124378109453,-2097.512437810945,-1128,-264,12},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="1",tail="4828441"}, -- r125-dry-115
  {goal=1446,side=2,row=38,origin={-8967.164179104479,-2025.870646766169,-1127,-255},target={-8967.164179104479,-2105.47263681592,-1127,-265,12},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="1",tail="48284416"}, -- r125-dry-116
  {goal=1446,side=2,row=38,origin={-8967.164179104479,-2025.870646766169,-1127,-255},target={-8975.124378109453,-2113.432835820895,-1128,-266,12},bridge={-1126,-255,-1126,-259,1700,979,8,3671993103},head="1",tail="48284446"}, -- r125-dry-117
 },
 [1449]={
  {goal=1449,side=1,row=39,origin={-7725.373134328358,-2312.437810945274,-971,-291},target={-7661.691542288558,-2352.238805970149,-963,-296,-186},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="",tail="11"}, -- r125-dry-118
  {goal=1449,side=1,row=39,origin={-7725.373134328358,-2312.437810945274,-971,-291},target={-7653.731343283583,-2344.278606965174,-962,-295,-190},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="",tail="115"}, -- r125-dry-119
  {goal=1449,side=1,row=39,origin={-7725.373134328358,-2312.437810945274,-971,-291},target={-7645.771144278607,-2352.238805970149,-961,-296,-190},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="",tail="1111"}, -- r125-dry-120
  {goal=1449,side=1,row=39,origin={-7725.373134328358,-2312.437810945274,-971,-291},target={-7661.691542288558,-2336.318407960199,-963,-294,-192},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="",tail="1157"}, -- r125-dry-121
  {goal=1449,side=1,row=39,origin={-7733.333333333334,-2312.437810945274,-972,-291},target={-7645.771144278607,-2336.318407960199,-961,-294,-190},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="1",tail="1155"}, -- r125-dry-122
  {goal=1449,side=1,row=39,origin={-7733.333333333334,-2312.437810945274,-972,-291},target={-7653.731343283583,-2328.358208955224,-962,-293,-192},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="1",tail="11533"}, -- r125-dry-123
  {goal=1449,side=1,row=39,origin={-7733.333333333334,-2312.437810945274,-972,-291},target={-7637.810945273632,-2360.199004975124,-960,-297,-190},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="1",tail="11116"}, -- r125-dry-124
  {goal=1449,side=1,row=39,origin={-7733.333333333334,-2312.437810945274,-972,-291},target={-7637.810945273632,-2344.278606965174,-960,-295,-190},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="1",tail="11115"}, -- r125-dry-125
  {goal=1449,side=2,row=39,origin={-7733.333333333334,-2312.437810945274,-972,-291},target={-7669.651741293533,-2352.238805970149,-964,-296,-186},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="1",tail="1"}, -- r125-dry-126
  {goal=1449,side=2,row=39,origin={-7725.373134328358,-2312.437810945274,-971,-291},target={-7661.691542288558,-2360.199004975124,-963,-297,-182},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="",tail="16"}, -- r125-dry-127
  {goal=1449,side=2,row=39,origin={-7725.373134328358,-2312.437810945274,-971,-291},target={-7653.731343283583,-2352.238805970149,-962,-296,-188},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="",tail="111"}, -- r125-dry-128
  {goal=1449,side=2,row=39,origin={-7725.373134328358,-2312.437810945274,-971,-291},target={-7653.731343283583,-2336.318407960199,-962,-294,-192},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="",tail="1153"}, -- r125-dry-129
  {goal=1449,side=2,row=39,origin={-7725.373134328358,-2312.437810945274,-971,-291},target={-7645.771144278607,-2360.199004975124,-961,-297,-188},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="",tail="1116"}, -- r125-dry-130
  {goal=1449,side=2,row=39,origin={-7733.333333333334,-2312.437810945274,-972,-291},target={-7645.771144278607,-2344.278606965174,-961,-295,-190},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="1",tail="1115"}, -- r125-dry-131
  {goal=1449,side=2,row=39,origin={-7733.333333333334,-2312.437810945274,-972,-291},target={-7637.810945273632,-2352.238805970149,-960,-296,-190},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="1",tail="11111"}, -- r125-dry-132
  {goal=1449,side=2,row=39,origin={-7733.333333333334,-2312.437810945274,-972,-291},target={-7661.691542288558,-2328.358208955224,-963,-293,-194},bridge={-971,-291,-965,-296,2891,2893,17,3420127070},head="1",tail="11537"}, -- r125-dry-133
  {goal=1449,side=1,row=68,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7574.129353233831,-2224.875621890547,-952,-280,-272},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="1",tail="351111111"}, -- r125-dry-134
  {goal=1449,side=1,row=68,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7574.129353233831,-2224.875621890547,-952,-280,-272},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="3",tail="351111111"}, -- r125-dry-135
  {goal=1449,side=1,row=68,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7574.129353233831,-2224.875621890547,-952,-280,-272},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="2",tail="351111111"}, -- r125-dry-136
  {goal=1449,side=1,row=68,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7645.771144278607,-2169.154228855722,-961,-273,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="",tail="333377335"}, -- r125-dry-137
  {goal=1449,side=1,row=68,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7677.611940298508,-2193.034825870647,-965,-276,-268},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="1",tail="33377722"}, -- r125-dry-138
  {goal=1449,side=1,row=68,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7661.691542288558,-2177.114427860697,-963,-274,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="1",tail="33337737"}, -- r125-dry-139
  {goal=1449,side=1,row=68,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7677.611940298508,-2193.034825870647,-965,-276,-268},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="3",tail="33377722"}, -- r125-dry-140
  {goal=1449,side=1,row=68,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7661.691542288558,-2177.114427860697,-963,-274,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="3",tail="33337737"}, -- r125-dry-141
  {goal=1449,side=1,row=68,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7677.611940298508,-2193.034825870647,-965,-276,-268},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="2",tail="33377722"}, -- r125-dry-142
  {goal=1449,side=1,row=68,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7661.691542288558,-2177.114427860697,-963,-274,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="2",tail="33337737"}, -- r125-dry-143
  {goal=1449,side=1,row=68,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7574.129353233831,-2208.955223880597,-952,-278,-272},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="",tail="351111155"}, -- r125-dry-144
  {goal=1449,side=1,row=68,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7669.651741293533,-2169.154228855722,-964,-273,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="",tail="333377377"}, -- r125-dry-145
  {goal=1449,side=2,row=68,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7566.169154228856,-2224.875621890547,-951,-280,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="",tail="3511111111"}, -- r125-dry-146
  {goal=1449,side=2,row=68,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7661.691542288558,-2169.154228855722,-963,-273,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="",tail="333377337"}, -- r125-dry-147
  {goal=1449,side=2,row=68,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7669.651741293533,-2177.114427860697,-964,-274,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="1",tail="33337777"}, -- r125-dry-148
  {goal=1449,side=2,row=68,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7669.651741293533,-2177.114427860697,-964,-274,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="3",tail="33337777"}, -- r125-dry-149
  {goal=1449,side=2,row=68,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7669.651741293533,-2177.114427860697,-964,-274,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="2",tail="33337777"}, -- r125-dry-150
  {goal=1449,side=2,row=68,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7677.611940298508,-2185.074626865672,-965,-275,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="1",tail="33377727"}, -- r125-dry-151
  {goal=1449,side=2,row=68,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7677.611940298508,-2185.074626865672,-965,-275,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="3",tail="33377727"}, -- r125-dry-152
  {goal=1449,side=2,row=68,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7677.611940298508,-2185.074626865672,-965,-275,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="2",tail="33377727"}, -- r125-dry-153
  {goal=1449,side=2,row=68,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7574.129353233831,-2216.915422885572,-952,-279,-272},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="1",tail="351111115"}, -- r125-dry-154
  {goal=1449,side=2,row=68,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7574.129353233831,-2216.915422885572,-952,-279,-272},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="3",tail="351111115"}, -- r125-dry-155
  {goal=1449,side=2,row=68,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7574.129353233831,-2216.915422885572,-952,-279,-272},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="2",tail="351111115"}, -- r125-dry-156
  {goal=1449,side=2,row=68,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7653.731343283583,-2161.194029850746,-962,-272,-270},bridge={-959,-283,-960,-282,2977,2211,6,4153536479},head="",tail="3333773333"}, -- r125-dry-157
  {goal=1449,side=1,row=69,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7661.691542288558,-2193.034825870647,-963,-276,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="11",tail="333777"}, -- r125-dry-158
  {goal=1449,side=1,row=69,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7653.731343283583,-2185.074626865672,-962,-275,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="5",tail="3333773"}, -- r125-dry-159
  {goal=1449,side=1,row=69,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7590.049751243781,-2224.875621890547,-954,-280,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="11",tail="3511111"}, -- r125-dry-160
  {goal=1449,side=1,row=69,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7653.731343283583,-2177.114427860697,-962,-274,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="",tail="33337733"}, -- r125-dry-161
  {goal=1449,side=1,row=69,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7598.009950248756,-2216.915422885572,-955,-279,-272},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="11",tail="351115"}, -- r125-dry-162
  {goal=1449,side=1,row=69,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7590.049751243781,-2224.875621890547,-954,-280,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="5",tail="3511111"}, -- r125-dry-163
  {goal=1449,side=1,row=69,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7582.089552238806,-2216.915422885572,-953,-279,-272},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="",tail="35111115"}, -- r125-dry-164
  {goal=1449,side=1,row=69,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7661.691542288558,-2193.034825870647,-963,-276,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="5",tail="333777"}, -- r125-dry-165
  {goal=1449,side=1,row=69,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7669.651741293533,-2185.074626865672,-964,-275,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="",tail="3337777"}, -- r125-dry-166
  {goal=1449,side=1,row=69,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7653.731343283583,-2185.074626865672,-962,-275,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="11",tail="3333773"}, -- r125-dry-167
  {goal=1449,side=1,row=69,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7598.009950248756,-2216.915422885572,-955,-279,-272},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="5",tail="351115"}, -- r125-dry-168
  {goal=1449,side=1,row=69,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7677.611940298508,-2177.114427860697,-965,-274,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="",tail="33377777"}, -- r125-dry-169
  {goal=1449,side=2,row=69,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7669.651741293533,-2193.034825870647,-964,-276,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="1",tail="3337772"}, -- r125-dry-170
  {goal=1449,side=2,row=69,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7661.691542288558,-2185.074626865672,-963,-275,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="1",tail="3333777"}, -- r125-dry-171
  {goal=1449,side=2,row=69,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7582.089552238806,-2224.875621890547,-953,-280,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="1",tail="35111111"}, -- r125-dry-172
  {goal=1449,side=2,row=69,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7653.731343283583,-2193.034825870647,-962,-276,-268},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="11",tail="333377"}, -- r125-dry-173
  {goal=1449,side=2,row=69,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7653.731343283583,-2177.114427860697,-962,-274,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="1",tail="33337733"}, -- r125-dry-174
  {goal=1449,side=2,row=69,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7598.009950248756,-2224.875621890547,-955,-280,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="11",tail="351111"}, -- r125-dry-175
  {goal=1449,side=2,row=69,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7653.731343283583,-2193.034825870647,-962,-276,-268},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="5",tail="333377"}, -- r125-dry-176
  {goal=1449,side=2,row=69,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7574.129353233831,-2208.955223880597,-952,-278,-272},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="",tail="351111155"}, -- r125-dry-177
  {goal=1449,side=2,row=69,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7661.691542288558,-2169.154228855722,-963,-273,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="",tail="333377337"}, -- r125-dry-178
  {goal=1449,side=2,row=69,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7645.771144278607,-2169.154228855722,-961,-273,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="",tail="333377335"}, -- r125-dry-179
  {goal=1449,side=2,row=69,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7566.169154228856,-2224.875621890547,-951,-280,-270},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="",tail="3511111111"}, -- r125-dry-180
  {goal=1449,side=2,row=69,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7605.970149253732,-2232.835820895522,-956,-281,-266},bridge={-958,-283,-960,-282,2977,2211,10,539737643},head="11",tail="35116"}, -- r125-dry-181
  {goal=1449,side=1,row=70,origin={-7693.532338308458,-322.3880597014925,-967,-41},target={-7733.333333333334,-354.228855721393,-972,-45,-176},bridge={-967,-42,-971,-45,2895,2897,6,3978663247},head="4",tail="2"}, -- r125-dry-182
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on existing surveyed local rugged Eastern Kingdoms walks and the surveyed Swamp–Redridge approach. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1418]={
  {goal=1418,side=1,row=88,origin={-7200,-3164.179104477612,-905,-398},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="553",tail="544"}, -- r127-rp-065
  {goal=1418,side=1,row=88,origin={-7207.960199004975,-3164.179104477612,-906,-398},target={-7168.1592039801,-3092.537313432836,-901,-389,274},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="5153",tail="53"}, -- r127-rp-066
  {goal=1418,side=1,row=88,origin={-7200,-3172.139303482587,-905,-399},target={-7168.1592039801,-3092.537313432836,-901,-389,274},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="5533",tail="53"}, -- r127-rp-067
  {goal=1418,side=1,row=88,origin={-7207.960199004975,-3188.059701492537,-906,-401},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="553533",tail=""}, -- r127-rp-068
  {goal=1418,side=1,row=88,origin={-7192.039800995025,-3156.218905472637,-904,-397},target={-7160.199004975125,-3076.616915422886,-900,-387,272},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="53",tail="5335"}, -- r127-rp-069
  {goal=1418,side=1,row=88,origin={-7184.07960199005,-3140.298507462687,-903,-395},target={-7168.1592039801,-3060.696517412935,-901,-385,274},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="",tail="533537"}, -- r127-rp-070
  {goal=1418,side=2,row=88,origin={-7207.960199004975,-3164.179104477612,-906,-398},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="5153",tail="54"}, -- r127-rp-071
  {goal=1418,side=2,row=88,origin={-7200,-3172.139303482587,-905,-399},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="5533",tail="54"}, -- r127-rp-072
  {goal=1418,side=2,row=88,origin={-7200,-3164.179104477612,-905,-398},target={-7168.1592039801,-3084.577114427861,-901,-388,274},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="553",tail="533"}, -- r127-rp-073
  {goal=1418,side=2,row=88,origin={-7192.039800995025,-3148.258706467662,-904,-396},target={-7160.199004975125,-3076.616915422886,-900,-387,272},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="13",tail="5335"}, -- r127-rp-074
  {goal=1418,side=2,row=88,origin={-7184.07960199005,-3156.218905472637,-903,-397},target={-7160.199004975125,-3076.616915422886,-900,-387,272},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="33",tail="5335"}, -- r127-rp-075
  {goal=1418,side=2,row=88,origin={-7192.039800995025,-3180.099502487562,-904,-400},target={-7168.1592039801,-3100.497512437811,-901,-390,272},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="33533",tail="5"}, -- r127-rp-076
  {goal=1418,side=1,row=89,origin={-7200,-3156.218905472637,-905,-397},target={-7168.1592039801,-3084.577114427861,-901,-388,274},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="153",tail="3333"}, -- r127-rp-077
  {goal=1418,side=1,row=89,origin={-7192.039800995025,-3164.179104477612,-904,-398},target={-7168.1592039801,-3084.577114427861,-901,-388,274},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="533",tail="3333"}, -- r127-rp-078
  {goal=1418,side=1,row=89,origin={-7184.07960199005,-3148.258706467662,-903,-396},target={-7160.199004975125,-3068.656716417911,-900,-386,276},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="3",tail="333353"}, -- r127-rp-079
  {goal=1418,side=1,row=89,origin={-7192.039800995025,-3188.059701492537,-904,-401},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="333533",tail="3"}, -- r127-rp-080
  {goal=1418,side=1,row=89,origin={-7215.92039800995,-3180.099502487562,-907,-400},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="55553",tail="3"}, -- r127-rp-081
  {goal=1418,side=1,row=89,origin={-7207.960199004975,-3188.059701492537,-906,-401},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="553533",tail=""}, -- r127-rp-082
  {goal=1418,side=2,row=89,origin={-7192.039800995025,-3172.139303482587,-904,-399},target={-7168.1592039801,-3092.537313432836,-901,-389,274},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="3533",tail="333"}, -- r127-rp-083
  {goal=1418,side=2,row=89,origin={-7223.880597014925,-3180.099502487562,-908,-400},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="555153",tail=""}, -- r127-rp-084
  {goal=1418,side=2,row=89,origin={-7215.92039800995,-3188.059701492537,-907,-401},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="555533",tail=""}, -- r127-rp-085
  {goal=1418,side=2,row=89,origin={-7207.960199004975,-3180.099502487562,-906,-400},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="55533",tail="3"}, -- r127-rp-086
  {goal=1418,side=2,row=89,origin={-7200,-3164.179104477612,-905,-398},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="553",tail="338"}, -- r127-rp-087
  {goal=1418,side=2,row=89,origin={-7215.92039800995,-3172.139303482587,-907,-399},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="55153",tail="3"}, -- r127-rp-088
  {goal=1418,side=1,row=90,origin={-7192.039800995025,-3172.139303482587,-904,-399},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="3533",tail="38"}, -- r127-rp-089
  {goal=1418,side=1,row=90,origin={-7215.92039800995,-3164.179104477612,-907,-398},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="15153",tail="4"}, -- r127-rp-090
  {goal=1418,side=1,row=90,origin={-7215.92039800995,-3164.179104477612,-907,-398},target={-7168.1592039801,-3100.497512437811,-901,-390,272},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="15153",tail="3"}, -- r127-rp-091
  {goal=1418,side=1,row=90,origin={-7200,-3180.099502487562,-905,-400},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="53533",tail="4"}, -- r127-rp-092
  {goal=1418,side=1,row=90,origin={-7200,-3180.099502487562,-905,-400},target={-7168.1592039801,-3100.497512437811,-901,-390,272},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="53533",tail="3"}, -- r127-rp-093
  {goal=1418,side=1,row=90,origin={-7207.960199004975,-3172.139303482587,-906,-399},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="5553",tail="4"}, -- r127-rp-094
  {goal=1418,side=2,row=90,origin={-7200,-3188.059701492537,-905,-401},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="533533",tail=""}, -- r127-rp-095
  {goal=1418,side=2,row=90,origin={-7192.039800995025,-3180.099502487562,-904,-400},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="33533",tail="4"}, -- r127-rp-096
  {goal=1418,side=2,row=90,origin={-7207.960199004975,-3172.139303482587,-906,-399},target={-7168.1592039801,-3100.497512437811,-901,-390,272},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="5553",tail="3"}, -- r127-rp-097
  {goal=1418,side=2,row=90,origin={-7207.960199004975,-3164.179104477612,-906,-398},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="5153",tail="38"}, -- r127-rp-098
  {goal=1418,side=2,row=90,origin={-7200,-3172.139303482587,-905,-399},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="5533",tail="38"}, -- r127-rp-099
  {goal=1418,side=2,row=90,origin={-7215.92039800995,-3172.139303482587,-907,-399},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="55153",tail="4"}, -- r127-rp-100
 },
 [1428]={
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1834.825870646766,-1050,-231},target={-8338.308457711442,-1914.427860696517,-1048,-241,168},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="44",tail="4444644"}, -- r127-rp-101
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8322.388059701492,-1898.507462686567,-1046,-239,158},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="444464113"}, -- r127-rp-102
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1834.825870646766,-1050,-231},target={-8338.308457711442,-1882.587064676617,-1048,-237,168},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="44",tail="4444633"}, -- r127-rp-103
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8338.308457711442,-1866.666666666667,-1048,-235,168},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="444463333"}, -- r127-rp-104
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1834.825870646766,-1050,-231},target={-8330.348258706468,-1906.467661691542,-1047,-240,164},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="44",tail="4444641"}, -- r127-rp-105
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8322.388059701492,-1922.388059701493,-1046,-242,160},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="44446466"}, -- r127-rp-106
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1842.786069651741,-1050,-232},target={-8338.308457711442,-1874.626865671642,-1048,-236,168},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="4",tail="44446333"}, -- r127-rp-107
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1842.786069651741,-1050,-232},target={-8322.388059701492,-1906.467661691542,-1046,-240,160},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="4",tail="44446411"}, -- r127-rp-108
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1842.786069651741,-1050,-232},target={-8330.348258706468,-1922.388059701493,-1047,-242,164},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="4",tail="44446446"}, -- r127-rp-109
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1834.825870646766,-1050,-231},target={-8330.348258706468,-1898.507462686567,-1047,-239,164},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="44",tail="4444645"}, -- r127-rp-110
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8322.388059701492,-1930.348258706468,-1046,-243,158},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="444464664"}, -- r127-rp-111
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8314.427860696518,-1898.507462686567,-1045,-239,154},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="4444641131"}, -- r127-rp-112
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1898.507462686567,-1050,-239},target={-8314.427860696518,-1938.308457711443,-1045,-244,152},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="3",tail="46466414"}, -- r127-rp-113
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1882.587064676617,-1050,-237},target={-8314.427860696518,-1938.308457711443,-1045,-244,152},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="4",tail="46466414"}, -- r127-rp-114
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1898.507462686567,-1050,-239},target={-8306.467661691542,-1914.427860696517,-1044,-241,150},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="3",tail="46411366"}, -- r127-rp-115
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1882.587064676617,-1050,-237},target={-8306.467661691542,-1914.427860696517,-1044,-241,150},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="4",tail="46411366"}, -- r127-rp-116
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1890.547263681592,-1050,-238},target={-8306.467661691542,-1898.507462686567,-1044,-239,148},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="",tail="464113136"}, -- r127-rp-117
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1898.507462686567,-1050,-239},target={-8314.427860696518,-1882.587064676617,-1045,-237,152},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="3",tail="464113133"}, -- r127-rp-118
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1890.547263681592,-1050,-238},target={-8314.427860696518,-1946.268656716418,-1045,-245,152},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="",tail="464664144"}, -- r127-rp-119
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1890.547263681592,-1050,-238},target={-8306.467661691542,-1938.308457711443,-1044,-244,148},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="",tail="464664141"}, -- r127-rp-120
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1890.547263681592,-1050,-238},target={-8306.467661691542,-1906.467661691542,-1044,-240,148},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="",tail="464113663"}, -- r127-rp-121
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1898.507462686567,-1050,-239},target={-8314.427860696518,-1914.427860696517,-1045,-241,154},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="3",tail="46411364"}, -- r127-rp-122
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1882.587064676617,-1050,-237},target={-8314.427860696518,-1914.427860696517,-1045,-241,154},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="4",tail="46411364"}, -- r127-rp-123
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1882.587064676617,-1050,-237},target={-8314.427860696518,-1882.587064676617,-1045,-237,152},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="4",tail="464113133"}, -- r127-rp-124
  {goal=1428,side=1,row=104,origin={-7781.094527363184,-632.8358208955224,-978,-80},target={-7789.054726368159,-720.3980099502488,-979,-91,180},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="44444",tail="4"}, -- r127-rp-125
  {goal=1428,side=1,row=104,origin={-7797.014925373134,-656.7164179104478,-980,-83},target={-7812.935323383084,-720.3980099502488,-982,-91,176},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="66",tail="822"}, -- r127-rp-126
  {goal=1428,side=1,row=104,origin={-7797.014925373134,-656.7164179104478,-980,-83},target={-7765.174129353234,-720.3980099502488,-976,-91,182},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="66",tail="611"}, -- r127-rp-127
  {goal=1428,side=1,row=104,origin={-7789.054726368159,-664.6766169154229,-979,-84},target={-7757.213930348259,-728.3582089552239,-975,-92,182},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="6",tail="6116"}, -- r127-rp-128
  {goal=1428,side=1,row=104,origin={-7812.935323383084,-648.7562189054727,-982,-82},target={-7789.054726368159,-720.3980099502488,-979,-91,180},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="6166",tail="4"}, -- r127-rp-129
  {goal=1428,side=1,row=104,origin={-7797.014925373134,-640.7960199004975,-980,-81},target={-7797.014925373134,-720.3980099502488,-980,-91,178},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="6644",tail="8"}, -- r127-rp-130
  {goal=1428,side=2,row=104,origin={-7781.094527363184,-624.8756218905472,-978,-79},target={-7789.054726368159,-712.4378109452737,-979,-90,180},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="444444",tail=""}, -- r127-rp-131
  {goal=1428,side=2,row=104,origin={-7804.975124378109,-656.7164179104478,-981,-83},target={-7804.975124378109,-720.3980099502488,-981,-91,178},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="166",tail="82"}, -- r127-rp-132
  {goal=1428,side=2,row=104,origin={-7804.975124378109,-656.7164179104478,-981,-83},target={-7773.134328358209,-720.3980099502488,-977,-91,182},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="166",tail="61"}, -- r127-rp-133
  {goal=1428,side=2,row=104,origin={-7797.014925373134,-648.7562189054727,-980,-82},target={-7804.975124378109,-720.3980099502488,-981,-91,178},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="664",tail="82"}, -- r127-rp-134
  {goal=1428,side=2,row=104,origin={-7797.014925373134,-648.7562189054727,-980,-82},target={-7773.134328358209,-720.3980099502488,-977,-91,182},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="664",tail="61"}, -- r127-rp-135
  {goal=1428,side=2,row=104,origin={-7804.975124378109,-632.8358208955224,-981,-80},target={-7789.054726368159,-712.4378109452737,-979,-90,180},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="66644",tail=""}, -- r127-rp-136
  {goal=1428,side=1,row=105,origin={-7781.094527363184,-672.636815920398,-978,-85},target={-7812.935323383084,-720.3980099502488,-982,-91,176},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="",tail="22222"}, -- r127-rp-137
  {goal=1428,side=1,row=105,origin={-7781.094527363184,-672.636815920398,-978,-85},target={-7733.333333333334,-720.3980099502488,-972,-91,184},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="",tail="11111"}, -- r127-rp-138
  {goal=1428,side=1,row=105,origin={-7781.094527363184,-656.7164179104478,-978,-83},target={-7797.014925373134,-720.3980099502488,-980,-91,178},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="44",tail="222"}, -- r127-rp-139
  {goal=1428,side=1,row=105,origin={-7781.094527363184,-656.7164179104478,-978,-83},target={-7749.253731343284,-720.3980099502488,-974,-91,184},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="44",tail="111"}, -- r127-rp-140
  {goal=1428,side=1,row=105,origin={-7781.094527363184,-640.7960199004975,-978,-81},target={-7781.094527363184,-720.3980099502488,-978,-91,182},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="4444",tail="2"}, -- r127-rp-141
  {goal=1428,side=1,row=105,origin={-7781.094527363184,-640.7960199004975,-978,-81},target={-7765.174129353234,-720.3980099502488,-976,-91,182},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="4444",tail="1"}, -- r127-rp-142
  {goal=1428,side=2,row=105,origin={-7781.094527363184,-664.6766169154229,-978,-84},target={-7804.975124378109,-720.3980099502488,-981,-91,178},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="4",tail="2222"}, -- r127-rp-143
  {goal=1428,side=2,row=105,origin={-7781.094527363184,-664.6766169154229,-978,-84},target={-7741.293532338309,-720.3980099502488,-973,-91,184},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="4",tail="1111"}, -- r127-rp-144
  {goal=1428,side=2,row=105,origin={-7781.094527363184,-648.7562189054727,-978,-82},target={-7789.054726368159,-720.3980099502488,-979,-91,180},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="444",tail="22"}, -- r127-rp-145
  {goal=1428,side=2,row=105,origin={-7781.094527363184,-648.7562189054727,-978,-82},target={-7757.213930348259,-720.3980099502488,-975,-91,182},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="444",tail="11"}, -- r127-rp-146
  {goal=1428,side=2,row=105,origin={-7781.094527363184,-632.8358208955224,-978,-80},target={-7773.134328358209,-720.3980099502488,-977,-91,182},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="44444",tail=""}, -- r127-rp-147
  {goal=1428,side=2,row=105,origin={-7797.014925373134,-640.7960199004975,-980,-81},target={-7773.134328358209,-720.3980099502488,-977,-91,182},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="6644",tail=""}, -- r127-rp-148
 },
 [1432]={
  {goal=1432,side=1,row=63,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5512.437810945274,-2081.592039800995,-693,-262,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="2",tail="3335115"}, -- r127-rp-025
  {goal=1432,side=1,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5504.477611940299,-2097.512437810945,-692,-264,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="33351116"}, -- r127-rp-026
  {goal=1432,side=1,row=63,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5528.358208955224,-2065.671641791045,-695,-260,400},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="2",tail="3333355"}, -- r127-rp-027
  {goal=1432,side=1,row=63,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5592.039800995025,-2097.512437810945,-703,-264,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="2",tail="3222277"}, -- r127-rp-028
  {goal=1432,side=1,row=63,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5560.199004975125,-2065.671641791045,-699,-260,400},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="2",tail="3333377"}, -- r127-rp-029
  {goal=1432,side=1,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5584.07960199005,-2073.63184079602,-702,-261,400},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="3237777"}, -- r127-rp-030
  {goal=1432,side=2,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5504.477611940299,-2081.592039800995,-692,-262,400},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="33351115"}, -- r127-rp-031
  {goal=1432,side=2,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5528.358208955224,-2057.71144278607,-695,-259,400},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="33333355"}, -- r127-rp-032
  {goal=1432,side=2,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5600,-2097.512437810945,-704,-264,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="32222277"}, -- r127-rp-033
  {goal=1432,side=2,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5560.199004975125,-2057.71144278607,-699,-259,400},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="33333377"}, -- r127-rp-034
  {goal=1432,side=2,row=63,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5568.1592039801,-2073.63184079602,-700,-261,400},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="2",tail="3233377"}, -- r127-rp-035
  {goal=1432,side=2,row=63,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5544.278606965174,-2057.71144278607,-697,-259,400},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="2",tail="33333333"}, -- r127-rp-036
  {goal=1432,side=1,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5520.398009950249,-2105.47263681592,-694,-265,410},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="73566"}, -- r127-rp-037
  {goal=1432,side=1,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5520.398009950249,-2073.63184079602,-694,-261,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="73555"}, -- r127-rp-038
  {goal=1432,side=1,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5576.119402985075,-2081.592039800995,-701,-262,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="72777"}, -- r127-rp-039
  {goal=1432,side=1,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5568.1592039801,-2065.671641791045,-700,-260,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="733777"}, -- r127-rp-040
  {goal=1432,side=1,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5512.437810945274,-2089.55223880597,-693,-263,402},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="735111"}, -- r127-rp-041
  {goal=1432,side=1,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5536.318407960199,-2057.71144278607,-696,-259,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="7333335"}, -- r127-rp-042
  {goal=1432,side=2,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5520.398009950249,-2065.671641791045,-694,-260,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="733555"}, -- r127-rp-043
  {goal=1432,side=2,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5512.437810945274,-2073.63184079602,-693,-261,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="735155"}, -- r127-rp-044
  {goal=1432,side=2,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5584.07960199005,-2081.592039800995,-702,-262,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="722777"}, -- r127-rp-045
  {goal=1432,side=2,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5576.119402985075,-2073.63184079602,-701,-261,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="723777"}, -- r127-rp-046
  {goal=1432,side=2,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5536.318407960199,-2065.671641791045,-696,-260,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="733335"}, -- r127-rp-047
  {goal=1432,side=2,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5584.07960199005,-2097.512437810945,-702,-264,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="222277"}, -- r127-rp-048
  {goal=1432,side=1,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5520.398009950249,-2097.512437810945,-694,-264,406},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="333516"}, -- r127-rp-049
  {goal=1432,side=1,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5520.398009950249,-2081.592039800995,-694,-262,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="333515"}, -- r127-rp-050
  {goal=1432,side=1,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5528.358208955224,-2073.63184079602,-695,-261,400},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="333355"}, -- r127-rp-051
  {goal=1432,side=1,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5584.07960199005,-2097.512437810945,-702,-264,400},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="322277"}, -- r127-rp-052
  {goal=1432,side=1,row=65,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5552.23880597015,-2065.671641791045,-698,-260,400},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="",tail="3333337"}, -- r127-rp-053
  {goal=1432,side=1,row=65,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5592.039800995025,-2121.39303482587,-703,-267,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="",tail="3222228"}, -- r127-rp-054
  {goal=1432,side=2,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5576.119402985075,-2089.55223880597,-701,-263,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="322377"}, -- r127-rp-055
  {goal=1432,side=2,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5568.1592039801,-2081.592039800995,-700,-262,400},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="323377"}, -- r127-rp-056
  {goal=1432,side=2,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5560.199004975125,-2073.63184079602,-699,-261,400},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="333377"}, -- r127-rp-057
  {goal=1432,side=2,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5584.07960199005,-2121.39303482587,-702,-267,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="322228"}, -- r127-rp-058
  {goal=1432,side=2,row=65,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5592.039800995025,-2105.47263681592,-703,-265,400},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="",tail="3222227"}, -- r127-rp-059
  {goal=1432,side=2,row=65,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5600,-2113.432835820895,-704,-266,400},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="",tail="32222222"}, -- r127-rp-060
  {goal=1432,side=1,row=66,origin={-5440.796019900497,-2017.910447761194,-684,-254},target={-5464.676616915423,-2033.830845771144,-687,-256,404},bridge={-683,-256,-686,-255,9275,8287,14,356739815},head="64",tail="42"}, -- r127-rp-061
  {goal=1432,side=1,row=66,origin={-5432.835820895522,-2025.870646766169,-683,-255},target={-5464.676616915423,-2033.830845771144,-687,-256,404},bridge={-683,-256,-686,-255,9275,8287,14,356739815},head="4",tail="42"}, -- r127-rp-062
  {goal=1432,side=2,row=66,origin={-5440.796019900497,-2025.870646766169,-684,-255},target={-5464.676616915423,-2033.830845771144,-687,-256,404},bridge={-683,-256,-686,-255,9275,8287,14,356739815},head="6",tail="42"}, -- r127-rp-063
  {goal=1432,side=2,row=66,origin={-5432.835820895522,-2033.830845771144,-683,-256},target={-5464.676616915423,-2033.830845771144,-687,-256,404},bridge={-683,-256,-686,-255,9275,8287,14,356739815},head="",tail="42"}, -- r127-rp-064
 },
 [1435]={
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9898.507462686568,-3371.144278606965,-1244,-424,162},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},head="3",tail="4"}, -- r127-rp-149
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on existing surveyed surveyed Stonetalon, Barrens, Azshara and Thousand Needles dry walks. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1413]={
  {goal=1442,side=1,row=252,origin={640.7960199004975,-927.363184079602,80,-117},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,77,-112,12990,13335,15,647585859},head="77227",tail="3"}, -- r129-kw-117
  {goal=1442,side=1,row=252,origin={577.1144278606965,-879.6019900497513,72,-111},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,77,-112,12990,13335,15,647585859},head="6461",tail="27"}, -- r129-kw-118
  {goal=1442,side=1,row=252,origin={569.1542288557214,-887.5621890547263,71,-112},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,77,-112,12990,13335,15,647585859},head="6611",tail="27"}, -- r129-kw-119
  {goal=1442,side=1,row=252,origin={640.7960199004975,-927.363184079602,80,-117},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,77,-112,12990,13335,15,647585859},head="77227",tail="2"}, -- r129-kw-120
  {goal=1442,side=1,row=252,origin={553.2338308457712,-895.5223880597015,69,-113},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,77,-112,12990,13335,15,647585859},head="161111",tail="3"}, -- r129-kw-121
  {goal=1442,side=1,row=252,origin={553.2338308457712,-895.5223880597015,69,-113},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,77,-112,12990,13335,15,647585859},head="161111",tail="2"}, -- r129-kw-122
  {goal=1442,side=1,row=252,origin={561.1940298507462,-887.5621890547263,70,-112},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,77,-112,12990,13335,15,647585859},head="66111",tail="2"}, -- r129-kw-123
  {goal=1442,side=1,row=252,origin={632.8358208955224,-911.4427860696518,79,-115},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,77,-112,12990,13335,15,647585859},head="2227",tail="27"}, -- r129-kw-124
  {goal=1442,side=1,row=252,origin={561.1940298507462,-887.5621890547263,70,-112},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,77,-112,12990,13335,15,647585859},head="66111",tail="3"}, -- r129-kw-125
  {goal=1442,side=1,row=252,origin={585.0746268656717,-871.6417910447761,73,-110},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,77,-112,12990,13335,15,647585859},head="44461",tail="7"}, -- r129-kw-126
  {goal=1442,side=2,row=252,origin={577.1144278606965,-871.6417910447761,72,-110},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,77,-112,12990,13335,15,647585859},head="46461",tail="7"}, -- r129-kw-127
  {goal=1442,side=2,row=252,origin={561.1940298507462,-887.5621890547263,70,-112},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,77,-112,12990,13335,15,647585859},head="66111",tail="7"}, -- r129-kw-128
  {goal=1442,side=2,row=252,origin={640.7960199004975,-919.4029850746269,80,-116},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,77,-112,12990,13335,15,647585859},head="72227",tail="7"}, -- r129-kw-129
  {goal=1442,side=2,row=252,origin={648.7562189054727,-927.363184079602,81,-117},target={616.9154228855722,-887.5621890547263,77,-112,264},bridge={75,-114,77,-112,12990,13335,15,647585859},head="772227",tail=""}, -- r129-kw-130
  {goal=1442,side=2,row=252,origin={545.273631840796,-895.5223880597015,68,-113},target={616.9154228855722,-887.5621890547263,77,-112,264},bridge={75,-114,77,-112,12990,13335,15,647585859},head="1161111",tail=""}, -- r129-kw-131
  {goal=1442,side=2,row=252,origin={569.1542288557214,-895.5223880597015,71,-113},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,77,-112,12990,13335,15,647585859},head="6111",tail="27"}, -- r129-kw-132
  {goal=1442,side=2,row=252,origin={632.8358208955224,-927.363184079602,79,-117},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,77,-112,12990,13335,15,647585859},head="7727",tail="27"}, -- r129-kw-133
  {goal=1442,side=2,row=252,origin={656.7164179104478,-919.4029850746269,82,-116},target={616.9154228855722,-887.5621890547263,77,-112,264},bridge={75,-114,77,-112,12990,13335,15,647585859},head="2272227",tail=""}, -- r129-kw-134
  {goal=1442,side=2,row=252,origin={577.1144278606965,-887.5621890547263,72,-112},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,77,-112,12990,13335,15,647585859},head="661",tail="27"}, -- r129-kw-135
  {goal=1442,side=2,row=252,origin={632.8358208955224,-927.363184079602,79,-117},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,77,-112,12990,13335,15,647585859},head="7727",tail="2"}, -- r129-kw-136
  {goal=1442,side=1,row=253,origin={656.7164179104478,-935.3233830845771,82,-118},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="7772227",tail=""}, -- r129-kw-137
  {goal=1442,side=1,row=253,origin={640.7960199004975,-927.363184079602,80,-117},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="77227",tail="47"}, -- r129-kw-138
  {goal=1442,side=1,row=253,origin={553.2338308457712,-895.5223880597015,69,-113},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="161111",tail="47"}, -- r129-kw-139
  {goal=1442,side=1,row=253,origin={656.7164179104478,-919.4029850746269,82,-116},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="2272227",tail="4"}, -- r129-kw-140
  {goal=1442,side=1,row=253,origin={656.7164179104478,-919.4029850746269,82,-116},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="2272227",tail="1"}, -- r129-kw-141
  {goal=1442,side=1,row=253,origin={545.273631840796,-895.5223880597015,68,-113},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="1161111",tail="1"}, -- r129-kw-142
  {goal=1442,side=1,row=253,origin={545.273631840796,-895.5223880597015,68,-113},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="1161111",tail="4"}, -- r129-kw-143
  {goal=1442,side=1,row=253,origin={648.7562189054727,-927.363184079602,81,-117},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="772227",tail="1"}, -- r129-kw-144
  {goal=1442,side=1,row=253,origin={648.7562189054727,-927.363184079602,81,-117},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="772227",tail="4"}, -- r129-kw-145
  {goal=1442,side=1,row=253,origin={577.1144278606965,-871.6417910447761,72,-110},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="46461",tail="47"}, -- r129-kw-146
  {goal=1442,side=2,row=253,origin={664.6766169154229,-919.4029850746269,83,-116},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="22272227",tail=""}, -- r129-kw-147
  {goal=1442,side=2,row=253,origin={537.3134328358209,-895.5223880597015,67,-113},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="11161111",tail=""}, -- r129-kw-148
  {goal=1442,side=2,row=253,origin={656.7164179104478,-927.363184079602,82,-117},target={608.955223880597,-879.6019900497513,76,-111,262},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="7272227",tail=""}, -- r129-kw-149
  {goal=1442,side=2,row=253,origin={640.7960199004975,-919.4029850746269,80,-116},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="72227",tail="47"}, -- r129-kw-150
  {goal=1442,side=2,row=253,origin={553.2338308457712,-887.5621890547263,69,-112},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="661111",tail="47"}, -- r129-kw-151
  {goal=1442,side=2,row=253,origin={648.7562189054727,-919.4029850746269,81,-116},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="272227",tail="1"}, -- r129-kw-152
  {goal=1442,side=2,row=253,origin={553.2338308457712,-887.5621890547263,69,-112},target={616.9154228855722,-879.6019900497513,77,-111,266},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="661111",tail="1"}, -- r129-kw-153
  {goal=1442,side=2,row=253,origin={648.7562189054727,-919.4029850746269,81,-116},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="272227",tail="4"}, -- r129-kw-154
  {goal=1442,side=2,row=253,origin={561.1940298507462,-895.5223880597015,70,-113},target={600.9950248756219,-879.6019900497513,75,-111,256},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="61111",tail="47"}, -- r129-kw-155
  {goal=1442,side=2,row=253,origin={553.2338308457712,-887.5621890547263,69,-112},target={608.955223880597,-887.5621890547263,76,-112,260},bridge={75,-114,76,-111,12990,13335,11,2128582552},head="661111",tail="4"}, -- r129-kw-156
 },
 [1441]={
  {goal=1441,side=1,row=119,origin={-6786.069651741293,-3466.666666666667,-853,-436},target={-6738.308457711443,-3530.348258706468,-847,-444,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="1",tail="44446666"}, -- r129-kw-061
  {goal=1441,side=1,row=119,origin={-6786.069651741293,-3466.666666666667,-853,-436},target={-6738.308457711443,-3418.905472636816,-847,-430,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="1",tail="45333555"}, -- r129-kw-062
  {goal=1441,side=1,row=119,origin={-6778.109452736318,-3466.666666666667,-852,-436},target={-6722.388059701492,-3418.905472636816,-845,-430,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="",tail="45355555"}, -- r129-kw-063
  {goal=1441,side=1,row=119,origin={-6786.069651741293,-3466.666666666667,-853,-436},target={-6722.388059701492,-3522.388059701493,-845,-443,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="1",tail="4666666"}, -- r129-kw-064
  {goal=1441,side=1,row=119,origin={-6786.069651741293,-3466.666666666667,-853,-436},target={-6778.109452736318,-3538.308457711443,-852,-445,90},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="1",tail="444444448"}, -- r129-kw-065
  {goal=1441,side=1,row=119,origin={-6778.109452736318,-3466.666666666667,-852,-436},target={-6762.189054726368,-3546.268656716418,-850,-446,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="",tail="4444444446"}, -- r129-kw-066
  {goal=1441,side=1,row=119,origin={-6778.109452736318,-3466.666666666667,-852,-436},target={-6794.029850746268,-3538.308457711443,-854,-445,98},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="",tail="4444444882"}, -- r129-kw-067
  {goal=1441,side=1,row=119,origin={-6778.109452736318,-3466.666666666667,-852,-436},target={-6786.069651741293,-3546.268656716418,-853,-446,92},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="",tail="4444444488"}, -- r129-kw-068
  {goal=1441,side=2,row=119,origin={-6778.109452736318,-3466.666666666667,-852,-436},target={-6738.308457711443,-3538.308457711443,-847,-445,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="",tail="444446666"}, -- r129-kw-069
  {goal=1441,side=2,row=119,origin={-6778.109452736318,-3466.666666666667,-852,-436},target={-6738.308457711443,-3410.945273631841,-847,-429,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="",tail="453333555"}, -- r129-kw-070
  {goal=1441,side=2,row=119,origin={-6786.069651741293,-3466.666666666667,-853,-436},target={-6722.388059701492,-3426.865671641791,-845,-431,84},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="1",tail="4555555"}, -- r129-kw-071
  {goal=1441,side=2,row=119,origin={-6778.109452736318,-3466.666666666667,-852,-436},target={-6722.388059701492,-3530.348258706468,-845,-444,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="",tail="44666666"}, -- r129-kw-072
  {goal=1441,side=2,row=119,origin={-6786.069651741293,-3466.666666666667,-853,-436},target={-6762.189054726368,-3538.308457711443,-850,-445,86},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="1",tail="444444446"}, -- r129-kw-073
  {goal=1441,side=2,row=119,origin={-6778.109452736318,-3466.666666666667,-852,-436},target={-6778.109452736318,-3546.268656716418,-852,-446,88},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="",tail="4444444448"}, -- r129-kw-074
  {goal=1441,side=2,row=119,origin={-6786.069651741293,-3466.666666666667,-853,-436},target={-6786.069651741293,-3538.308457711443,-853,-445,94},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="1",tail="444444488"}, -- r129-kw-075
  {goal=1441,side=2,row=119,origin={-6786.069651741293,-3466.666666666667,-853,-436},target={-6746.268656716418,-3418.905472636816,-848,-430,88},bridge={-852,-436,-851,-436,3766,3715,2,3299448034},head="1",tail="45333355"}, -- r129-kw-076
  {goal=1441,side=1,row=152,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4238.805970149254,-1086.567164179105,-533,-137,90},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="8",tail="8"}, -- r129-kw-077
  {goal=1441,side=1,row=152,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4238.805970149254,-1086.567164179105,-533,-137,90},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="5",tail="8"}, -- r129-kw-078
  {goal=1441,side=1,row=152,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4246.766169154229,-1094.52736318408,-534,-138,88},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="",tail="88"}, -- r129-kw-079
  {goal=1441,side=1,row=152,origin={-4159.203980099503,-1086.567164179105,-523,-137},target={-4246.766169154229,-1078.606965174129,-534,-136,88},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="2",tail="22"}, -- r129-kw-080
  {goal=1441,side=1,row=152,origin={-4159.203980099503,-1086.567164179105,-523,-137},target={-4214.925373134329,-1078.606965174129,-530,-136,94},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="2",tail="11"}, -- r129-kw-081
  {goal=1441,side=1,row=152,origin={-4167.164179104478,-1078.606965174129,-524,-136},target={-4246.766169154229,-1078.606965174129,-534,-136,88},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="4",tail="22"}, -- r129-kw-082
  {goal=1441,side=1,row=152,origin={-4167.164179104478,-1078.606965174129,-524,-136},target={-4214.925373134329,-1078.606965174129,-530,-136,94},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="4",tail="11"}, -- r129-kw-083
  {goal=1441,side=1,row=152,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4222.885572139304,-1078.606965174129,-531,-136,92},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="5",tail="1"}, -- r129-kw-084
  {goal=1441,side=2,row=152,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4254.726368159204,-1078.606965174129,-535,-136,86},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="",tail="222"}, -- r129-kw-085
  {goal=1441,side=2,row=152,origin={-4167.164179104478,-1078.606965174129,-524,-136},target={-4238.805970149254,-1086.567164179105,-533,-137,90},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="4",tail="8"}, -- r129-kw-086
  {goal=1441,side=2,row=152,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4222.885572139304,-1078.606965174129,-531,-136,92},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="8",tail="1"}, -- r129-kw-087
  {goal=1441,side=2,row=152,origin={-4159.203980099503,-1086.567164179105,-523,-137},target={-4238.805970149254,-1086.567164179105,-533,-137,90},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="2",tail="8"}, -- r129-kw-088
  {goal=1441,side=2,row=152,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4238.805970149254,-1078.606965174129,-533,-136,90},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="5",tail="2"}, -- r129-kw-089
  {goal=1441,side=2,row=152,origin={-4175.124378109453,-1094.52736318408,-525,-138},target={-4214.925373134329,-1078.606965174129,-530,-136,94},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="5",tail="11"}, -- r129-kw-090
  {goal=1441,side=2,row=152,origin={-4159.203980099503,-1078.606965174129,-523,-136},target={-4246.766169154229,-1078.606965174129,-534,-136,88},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="8",tail="22"}, -- r129-kw-091
  {goal=1441,side=2,row=152,origin={-4167.164179104478,-1086.567164179105,-524,-137},target={-4214.925373134329,-1078.606965174129,-530,-136,94},bridge={-524,-137,-532,-136,7935,7616,9,2805784016},head="",tail="11"}, -- r129-kw-092
 },
 [1442]={
  {goal=1442,side=1,row=61,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-155.2238805970149,-1198.009950248756,-20,-151,66},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="3",tail="2422888"}, -- r129-kw-001
  {goal=1442,side=1,row=61,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-139.3034825870647,-1213.930348258707,-18,-153,70},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="3",tail="2484488"}, -- r129-kw-002
  {goal=1442,side=1,row=61,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-139.3034825870647,-1134.328358208955,-18,-143,58},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="3",tail="2477733"}, -- r129-kw-003
  {goal=1442,side=1,row=61,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-163.18407960199,-1158.208955223881,-21,-146,58},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="3",tail="2782227"}, -- r129-kw-004
  {goal=1442,side=1,row=61,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-163.18407960199,-1142.28855721393,-21,-144,56},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="",tail="2782777"}, -- r129-kw-005
  {goal=1442,side=1,row=61,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-155.2238805970149,-1213.930348258707,-20,-153,72},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="",tail="2488888"}, -- r129-kw-006
  {goal=1442,side=1,row=61,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-155.2238805970149,-1134.328358208955,-20,-143,56},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="",tail="2477777"}, -- r129-kw-007
  {goal=1442,side=1,row=61,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-171.1442786069652,-1182.089552238806,-22,-149,64},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="",tail="242222228"}, -- r129-kw-008
  {goal=1442,side=2,row=61,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-139.3034825870647,-1221.890547263682,-18,-154,72},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="",tail="24844488"}, -- r129-kw-009
  {goal=1442,side=2,row=61,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-139.3034825870647,-1126.36815920398,-18,-142,56},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="",tail="24777333"}, -- r129-kw-010
  {goal=1442,side=2,row=61,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-163.18407960199,-1198.009950248756,-21,-151,68},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="",tail="24222888"}, -- r129-kw-011
  {goal=1442,side=2,row=61,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-171.1442786069652,-1158.208955223881,-22,-146,58},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="",tail="27822227"}, -- r129-kw-012
  {goal=1442,side=2,row=61,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-155.2238805970149,-1142.28855721393,-20,-144,56},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="3",tail="278777"}, -- r129-kw-013
  {goal=1442,side=2,row=61,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-163.18407960199,-1182.089552238806,-21,-149,64},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="3",tail="24222228"}, -- r129-kw-014
  {goal=1442,side=2,row=61,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-123.3830845771144,-1221.890547263682,-16,-154,74},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="3",tail="24844444"}, -- r129-kw-015
  {goal=1442,side=2,row=61,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-163.18407960199,-1166.169154228856,-21,-147,58},bridge={-12,-148,-14,-147,12405,5422,9,3500532397},head="3",tail="2782222"}, -- r129-kw-016
  {goal=1442,side=1,row=62,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-115.4228855721393,-1158.208955223881,-15,-146,72},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="",tail="2233533"}, -- r129-kw-017
  {goal=1442,side=1,row=62,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-131.3432835820896,-1158.208955223881,-17,-146,62},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="",tail="2233337"}, -- r129-kw-018
  {goal=1442,side=1,row=62,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-163.18407960199,-1205.970149253731,-21,-152,70},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="",tail="2222228"}, -- r129-kw-019
  {goal=1442,side=1,row=62,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-163.18407960199,-1190.049751243781,-21,-150,66},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="",tail="2222227"}, -- r129-kw-020
  {goal=1442,side=1,row=62,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-139.3034825870647,-1237.810945273632,-18,-156,76},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="3",tail="88488"}, -- r129-kw-021
  {goal=1442,side=1,row=62,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-107.4626865671642,-1237.810945273632,-14,-156,76},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="3",tail="88466"}, -- r129-kw-022
  {goal=1442,side=1,row=62,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-147.2636815920398,-1229.850746268657,-19,-155,74},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="3",tail="28888"}, -- r129-kw-023
  {goal=1442,side=1,row=62,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-147.2636815920398,-1174.129353233831,-19,-148,60},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="3",tail="22777"}, -- r129-kw-024
  {goal=1442,side=2,row=62,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-155.2238805970149,-1205.970149253731,-20,-152,70},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="3",tail="222228"}, -- r129-kw-025
  {goal=1442,side=2,row=62,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-155.2238805970149,-1190.049751243781,-20,-150,64},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="3",tail="222227"}, -- r129-kw-026
  {goal=1442,side=2,row=62,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-131.3432835820896,-1166.169154228856,-17,-147,64},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="3",tail="223337"}, -- r129-kw-027
  {goal=1442,side=2,row=62,origin={-91.54228855721394,-1182.089552238806,-12,-149},target={-115.4228855721393,-1166.169154228856,-15,-147,72},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="3",tail="223353"}, -- r129-kw-028
  {goal=1442,side=2,row=62,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-155.2238805970149,-1166.169154228856,-20,-147,58},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="",tail="227777"}, -- r129-kw-029
  {goal=1442,side=2,row=62,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-139.3034825870647,-1245.771144278607,-18,-157,76},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="",tail="884488"}, -- r129-kw-030
  {goal=1442,side=2,row=62,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-107.4626865671642,-1245.771144278607,-14,-157,78},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="",tail="884466"}, -- r129-kw-031
  {goal=1442,side=2,row=62,origin={-91.54228855721394,-1174.129353233831,-12,-148},target={-155.2238805970149,-1229.850746268657,-20,-155,74},bridge={-12,-148,-14,-151,12405,5422,14,588641120},head="",tail="228888"}, -- r129-kw-032
  {goal=1442,side=1,row=76,origin={457.7114427860697,-1102.487562189055,57,-139},target={521.3930348258707,-1102.487562189055,65,-139,94},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="4",tail="15351"}, -- r129-kw-045
  {goal=1442,side=1,row=76,origin={457.7114427860697,-1102.487562189055,57,-139},target={505.4726368159204,-1166.169154228856,63,-147,96},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="4",tail="64644"}, -- r129-kw-046
  {goal=1442,side=1,row=76,origin={457.7114427860697,-1110.44776119403,57,-140},target={497.5124378109453,-1174.129353233831,62,-148,94},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="",tail="646448"}, -- r129-kw-047
  {goal=1442,side=1,row=76,origin={457.7114427860697,-1110.44776119403,57,-140},target={513.4328358208955,-1174.129353233831,64,-148,92},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="",tail="646446"}, -- r129-kw-048
  {goal=1442,side=1,row=76,origin={457.7114427860697,-1102.487562189055,57,-139},target={521.3930348258707,-1158.208955223881,65,-146,92},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="4",tail="6666"}, -- r129-kw-049
  {goal=1442,side=1,row=76,origin={457.7114427860697,-1102.487562189055,57,-139},target={497.5124378109453,-1158.208955223881,62,-146,100},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="4",tail="6486"}, -- r129-kw-050
  {goal=1442,side=1,row=76,origin={457.7114427860697,-1110.44776119403,57,-140},target={505.4726368159204,-1182.089552238806,63,-149,92},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="",tail="6464444"}, -- r129-kw-051
  {goal=1442,side=1,row=76,origin={457.7114427860697,-1110.44776119403,57,-140},target={481.5920398009951,-1174.129353233831,60,-148,94},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="",tail="6464882"}, -- r129-kw-052
  {goal=1442,side=2,row=76,origin={457.7114427860697,-1110.44776119403,57,-140},target={505.4726368159204,-1174.129353233831,63,-148,94},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="",tail="646444"}, -- r129-kw-053
  {goal=1442,side=2,row=76,origin={457.7114427860697,-1102.487562189055,57,-139},target={497.5124378109453,-1166.169154228856,62,-147,98},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="4",tail="64648"}, -- r129-kw-054
  {goal=1442,side=2,row=76,origin={457.7114427860697,-1102.487562189055,57,-139},target={513.4328358208955,-1166.169154228856,64,-147,92},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="4",tail="64646"}, -- r129-kw-055
  {goal=1442,side=2,row=76,origin={457.7114427860697,-1102.487562189055,57,-139},target={521.3930348258707,-1110.44776119403,65,-140,94},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="4",tail="15356"}, -- r129-kw-056
  {goal=1442,side=2,row=76,origin={457.7114427860697,-1110.44776119403,57,-140},target={489.5522388059701,-1174.129353233831,61,-148,94},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="",tail="646488"}, -- r129-kw-057
  {goal=1442,side=2,row=76,origin={457.7114427860697,-1110.44776119403,57,-140},target={521.3930348258707,-1174.129353233831,65,-148,92},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="",tail="646466"}, -- r129-kw-058
  {goal=1442,side=2,row=76,origin={457.7114427860697,-1102.487562189055,57,-139},target={521.3930348258707,-1150.248756218906,65,-145,94},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="4",tail="1666"}, -- r129-kw-059
  {goal=1442,side=2,row=76,origin={457.7114427860697,-1110.44776119403,57,-140},target={497.5124378109453,-1182.089552238806,62,-149,94},bridge={57,-140,61,-142,13160,5422,16,3680832370},head="",tail="6464448"}, -- r129-kw-060
 },
 [1447]={
  {goal=1447,side=1,row=73,origin={2288.557213930348,-5926.36815920398,287,-745},target={2320.398009950249,-5966.169154228855,291,-750,124},bridge={289,-745,291,-748,16092,5422,22,748480924},head="11",tail="44"}, -- r129-kw-033
  {goal=1447,side=1,row=73,origin={2288.557213930348,-5926.36815920398,287,-745},target={2312.437810945274,-5958.20895522388,290,-749,124},bridge={289,-745,291,-748,16092,5422,22,748480924},head="11",tail="8"}, -- r129-kw-034
  {goal=1447,side=1,row=73,origin={2296.517412935324,-5918.407960199005,288,-744},target={2320.398009950249,-5966.169154228855,291,-750,124},bridge={289,-745,291,-748,16092,5422,22,748480924},head="6",tail="44"}, -- r129-kw-035
  {goal=1447,side=1,row=73,origin={2296.517412935324,-5918.407960199005,288,-744},target={2312.437810945274,-5958.20895522388,290,-749,124},bridge={289,-745,291,-748,16092,5422,22,748480924},head="6",tail="8"}, -- r129-kw-036
  {goal=1447,side=1,row=73,origin={2288.557213930348,-5926.36815920398,287,-745},target={2320.398009950249,-5950.248756218905,291,-748,128},bridge={289,-745,291,-748,16092,5422,22,748480924},head="11",tail=""}, -- r129-kw-037
  {goal=1447,side=1,row=73,origin={2304.477611940299,-5926.36815920398,289,-745},target={2320.398009950249,-5966.169154228855,291,-750,124},bridge={289,-745,291,-748,16092,5422,22,748480924},head="",tail="44"}, -- r129-kw-038
  {goal=1447,side=2,row=73,origin={2288.557213930348,-5926.36815920398,287,-745},target={2320.398009950249,-5958.20895522388,291,-749,126},bridge={289,-745,291,-748,16092,5422,22,748480924},head="11",tail="4"}, -- r129-kw-039
  {goal=1447,side=2,row=73,origin={2296.517412935324,-5918.407960199005,288,-744},target={2320.398009950249,-5958.20895522388,291,-749,126},bridge={289,-745,291,-748,16092,5422,22,748480924},head="6",tail="4"}, -- r129-kw-040
  {goal=1447,side=1,row=74,origin={2296.517412935324,-5918.407960199005,288,-744},target={2320.398009950249,-5950.248756218905,291,-748,128},bridge={289,-745,291,-749,16092,5422,24,3417302911},head="6",tail="3"}, -- r129-kw-041
  {goal=1447,side=1,row=74,origin={2296.517412935324,-5926.36815920398,288,-745},target={2312.437810945274,-5958.20895522388,290,-749,124},bridge={289,-745,291,-749,16092,5422,24,3417302911},head="1",tail="2"}, -- r129-kw-042
  {goal=1447,side=1,row=74,origin={2296.517412935324,-5926.36815920398,288,-745},target={2320.398009950249,-5966.169154228855,291,-750,124},bridge={289,-745,291,-749,16092,5422,24,3417302911},head="1",tail="4"}, -- r129-kw-043
  {goal=1447,side=2,row=74,origin={2296.517412935324,-5926.36815920398,288,-745},target={2320.398009950249,-5950.248756218905,291,-748,128},bridge={289,-745,291,-749,16092,5422,24,3417302911},head="1",tail="3"}, -- r129-kw-044
  {goal=1447,side=1,row=171,origin={2392.039800995025,-4119.402985074627,300,-518},target={2352.238805970149,-4159.203980099503,295,-523,308},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="1",tail="22228"}, -- r129-kw-093
  {goal=1447,side=1,row=171,origin={2400,-4119.402985074627,301,-518},target={2352.238805970149,-4183.084577114428,295,-526,318},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="",tail="88828"}, -- r129-kw-094
  {goal=1447,side=1,row=171,origin={2392.039800995025,-4119.402985074627,300,-518},target={2360.199004975124,-4175.124378109453,296,-525,314},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="1",tail="8882"}, -- r129-kw-095
  {goal=1447,side=1,row=171,origin={2400,-4119.402985074627,301,-518},target={2344.278606965174,-4151.243781094528,294,-522,312},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="",tail="222222"}, -- r129-kw-096
  {goal=1447,side=1,row=171,origin={2400,-4119.402985074627,301,-518},target={2344.278606965174,-4175.124378109453,294,-525,316},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="",tail="888222"}, -- r129-kw-097
  {goal=1447,side=1,row=171,origin={2392.039800995025,-4119.402985074627,300,-518},target={2360.199004975124,-4151.243781094528,296,-522,306},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="1",tail="2222"}, -- r129-kw-098
  {goal=1447,side=1,row=171,origin={2400,-4119.402985074627,301,-518},target={2344.278606965174,-4191.044776119403,294,-527,320},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="",tail="888288"}, -- r129-kw-099
  {goal=1447,side=1,row=171,origin={2392.039800995025,-4119.402985074627,300,-518},target={2376.119402985075,-4175.124378109453,298,-525,306},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="1",tail="848"}, -- r129-kw-100
  {goal=1447,side=2,row=171,origin={2400,-4119.402985074627,301,-518},target={2344.278606965174,-4159.203980099503,294,-523,312},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="",tail="222228"}, -- r129-kw-101
  {goal=1447,side=2,row=171,origin={2400,-4119.402985074627,301,-518},target={2352.238805970149,-4167.164179104478,295,-524,312},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="",tail="222284"}, -- r129-kw-102
  {goal=1447,side=2,row=171,origin={2392.039800995025,-4119.402985074627,300,-518},target={2352.238805970149,-4151.243781094528,295,-522,308},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="1",tail="22222"}, -- r129-kw-103
  {goal=1447,side=2,row=171,origin={2392.039800995025,-4119.402985074627,300,-518},target={2352.238805970149,-4183.084577114428,295,-526,318},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="1",tail="88828"}, -- r129-kw-104
  {goal=1447,side=2,row=171,origin={2392.039800995025,-4119.402985074627,300,-518},target={2368.159203980099,-4175.124378109453,297,-525,312},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="1",tail="888"}, -- r129-kw-105
  {goal=1447,side=2,row=171,origin={2392.039800995025,-4119.402985074627,300,-518},target={2344.278606965174,-4175.124378109453,294,-525,316},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="1",tail="888222"}, -- r129-kw-106
  {goal=1447,side=2,row=171,origin={2400,-4119.402985074627,301,-518},target={2352.238805970149,-4199.004975124378,295,-528,322},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="",tail="8882844"}, -- r129-kw-107
  {goal=1447,side=2,row=171,origin={2400,-4119.402985074627,301,-518},target={2336.318407960199,-4191.044776119403,293,-527,322},bridge={301,-518,300,-522,16426,16175,11,3159305483},head="",tail="8882288"}, -- r129-kw-108
  {goal=1447,side=1,row=172,origin={2535.323383084577,-4445.771144278607,318,-559},target={2495.522388059701,-4390.049751243781,313,-552,236},bridge={317,-559,317,-556,16756,16597,8,1144595785},head="2",tail="37727"}, -- r129-kw-109
  {goal=1447,side=1,row=172,origin={2535.323383084577,-4445.771144278607,318,-559},target={2503.482587064677,-4398.009950248756,314,-553,232},bridge={317,-559,317,-556,16756,16597,8,1144595785},head="2",tail="3772"}, -- r129-kw-110
  {goal=1447,side=1,row=172,origin={2535.323383084577,-4445.771144278607,318,-559},target={2503.482587064677,-4413.930348258707,314,-555,226},bridge={317,-559,317,-556,16756,16597,8,1144595785},head="2",tail="272"}, -- r129-kw-111
  {goal=1447,side=1,row=172,origin={2535.323383084577,-4445.771144278607,318,-559},target={2511.442786069652,-4405.970149253732,315,-554,226},bridge={317,-559,317,-556,16756,16597,8,1144595785},head="2",tail="77"}, -- r129-kw-112
  {goal=1447,side=2,row=172,origin={2535.323383084577,-4445.771144278607,318,-559},target={2495.522388059701,-4398.009950248756,313,-553,232},bridge={317,-559,317,-556,16756,16597,8,1144595785},head="2",tail="37722"}, -- r129-kw-113
  {goal=1447,side=2,row=172,origin={2535.323383084577,-4445.771144278607,318,-559},target={2511.442786069652,-4398.009950248756,315,-553,228},bridge={317,-559,317,-556,16756,16597,8,1144595785},head="2",tail="377"}, -- r129-kw-114
  {goal=1447,side=2,row=172,origin={2535.323383084577,-4445.771144278607,318,-559},target={2511.442786069652,-4413.930348258707,315,-555,226},bridge={317,-559,317,-556,16756,16597,8,1144595785},head="2",tail="27"}, -- r129-kw-115
  {goal=1447,side=2,row=172,origin={2535.323383084577,-4445.771144278607,318,-559},target={2519.402985074627,-4405.970149253732,316,-554,228},bridge={317,-559,317,-556,16756,16597,8,1144595785},head="2",tail="37"}, -- r129-kw-116
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on existing surveyed surveyed Stonetalon, Barrens, Azshara and Thousand Needles dry walks. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local reverseScopes={
            [162]={1432,1418,-6228.8557213930353,-2376.1194029850749,-6244.7761194029854,-2392.039800995025},
            [116]={1446,1441,-6833.8308457711446,-3538.3084577114428,-6801.9900497512435,-3546.2686567164178},
            [117]={1446,1441,-6841.7910447761196,-4143.2835820895525,-6529.1000000000004,-3546},
            [182]={1445,1413,-3968.1592039800994,-2583.0845771144277,-3944.2786069651743,-2527.363184079602},
            [252]={1413,1442,600.99502487562199,-903.48258706467698,616.91542288557196,-887.56218905472599},
            [253]={1413,1442,600.99502487562199,-903.48258706467698,608.95522388059703,-879.60199004975095},
        }
        local extends={
 [1413]={
  {goal=1445,side=1,row=182,origin={-3944.278606965174,-2511.442786069652,-496,-316},target={-3968.159203980099,-2583.084577114428,-499,-325,228},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="44",tail=""}, -- r131-rev-049
  {goal=1445,side=1,row=182,origin={-3944.278606965174,-2511.442786069652,-496,-316},target={-3960.199004975124,-2575.124378109453,-498,-324,226},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="44",tail="5"}, -- r131-rev-050
  {goal=1445,side=1,row=182,origin={-3944.278606965174,-2495.522388059701,-496,-314},target={-3968.159203980099,-2583.084577114428,-499,-325,228},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="4444",tail=""}, -- r131-rev-051
  {goal=1445,side=1,row=182,origin={-3952.238805970149,-2503.482587064677,-497,-315},target={-3968.159203980099,-2575.124378109453,-499,-324,228},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="644",tail="3"}, -- r131-rev-052
  {goal=1445,side=1,row=182,origin={-3952.238805970149,-2503.482587064677,-497,-315},target={-3960.199004975124,-2583.084577114428,-498,-325,226},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="644",tail="1"}, -- r131-rev-053
  {goal=1445,side=1,row=182,origin={-3952.238805970149,-2503.482587064677,-497,-315},target={-3976.119402985075,-2583.084577114428,-500,-325,230},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="644",tail="2"}, -- r131-rev-054
  {goal=1445,side=1,row=182,origin={-3944.278606965174,-2495.522388059701,-496,-314},target={-3960.199004975124,-2575.124378109453,-498,-324,226},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="4444",tail="5"}, -- r131-rev-055
  {goal=1445,side=2,row=182,origin={-3944.278606965174,-2511.442786069652,-496,-316},target={-3968.159203980099,-2575.124378109453,-499,-324,228},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="44",tail="3"}, -- r131-rev-056
  {goal=1445,side=2,row=182,origin={-3944.278606965174,-2511.442786069652,-496,-316},target={-3960.199004975124,-2583.084577114428,-498,-325,226},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="44",tail="1"}, -- r131-rev-057
  {goal=1445,side=2,row=182,origin={-3944.278606965174,-2503.482587064677,-496,-315},target={-3976.119402985075,-2583.084577114428,-500,-325,230},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="444",tail="2"}, -- r131-rev-058
  {goal=1445,side=2,row=182,origin={-3952.238805970149,-2495.522388059701,-497,-314},target={-3968.159203980099,-2583.084577114428,-499,-325,228},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="4644",tail=""}, -- r131-rev-059
  {goal=1445,side=2,row=182,origin={-3952.238805970149,-2503.482587064677,-497,-315},target={-3960.199004975124,-2575.124378109453,-498,-324,226},bridge={-496,-318,-499,-325,8134,8191,12,3224175105},reverseScope=reverseScopes[182],head="644",tail="5"}, -- r131-rev-060
 },
 [1418]={
  {goal=1432,side=1,row=162,origin={-6252.73631840796,-2463.681592039801,-786,-310},target={-6228.855721393035,-2368.159203980099,-783,-298,456},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="333333335",tail="3"}, -- r131-rev-001
  {goal=1432,side=1,row=162,origin={-6220.89552238806,-2447.761194029851,-782,-308},target={-6228.855721393035,-2368.159203980099,-783,-298,456},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="3733377",tail="3"}, -- r131-rev-002
  {goal=1432,side=1,row=162,origin={-6260.696517412935,-2455.721393034826,-787,-309},target={-6228.855721393035,-2376.119402985075,-783,-299,452},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="6333333335",tail=""}, -- r131-rev-003
  {goal=1432,side=1,row=162,origin={-6244.776119402985,-2447.761194029851,-785,-308},target={-6228.855721393035,-2368.159203980099,-783,-298,456},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="3733335",tail="3"}, -- r131-rev-004
  {goal=1432,side=1,row=162,origin={-6228.855721393035,-2439.800995024876,-783,-307},target={-6220.89552238806,-2368.159203980099,-782,-298,450},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="333377",tail="5"}, -- r131-rev-005
  {goal=1432,side=1,row=162,origin={-6220.89552238806,-2463.681592039801,-782,-310},target={-6220.89552238806,-2368.159203980099,-782,-298,450},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="373333377",tail="5"}, -- r131-rev-006
  {goal=1432,side=1,row=162,origin={-6252.73631840796,-2439.800995024876,-786,-307},target={-6220.89552238806,-2368.159203980099,-782,-298,450},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="333335",tail="5"}, -- r131-rev-007
  {goal=1432,side=1,row=162,origin={-6252.73631840796,-2439.800995024876,-786,-307},target={-6228.855721393035,-2376.119402985075,-783,-299,452},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="333335",tail=""}, -- r131-rev-008
  {goal=1432,side=2,row=162,origin={-6220.89552238806,-2455.721393034826,-782,-309},target={-6228.855721393035,-2376.119402985075,-783,-299,452},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="73333377",tail=""}, -- r131-rev-009
  {goal=1432,side=2,row=162,origin={-6220.89552238806,-2455.721393034826,-782,-309},target={-6220.89552238806,-2368.159203980099,-782,-298,450},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="73333377",tail="5"}, -- r131-rev-010
  {goal=1432,side=2,row=162,origin={-6212.935323383084,-2447.761194029851,-781,-308},target={-6220.89552238806,-2368.159203980099,-782,-298,450},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="23733377",tail="5"}, -- r131-rev-011
  {goal=1432,side=2,row=162,origin={-6252.73631840796,-2463.681592039801,-786,-310},target={-6220.89552238806,-2368.159203980099,-782,-298,450},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="333333335",tail="5"}, -- r131-rev-012
  {goal=1432,side=2,row=162,origin={-6228.855721393035,-2447.761194029851,-783,-308},target={-6228.855721393035,-2368.159203980099,-783,-298,456},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="3333377",tail="3"}, -- r131-rev-013
  {goal=1432,side=2,row=162,origin={-6252.73631840796,-2447.761194029851,-786,-308},target={-6228.855721393035,-2368.159203980099,-783,-298,456},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="3333335",tail="3"}, -- r131-rev-014
  {goal=1432,side=2,row=162,origin={-6220.89552238806,-2439.800995024876,-782,-307},target={-6228.855721393035,-2368.159203980099,-783,-298,456},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="733377",tail="3"}, -- r131-rev-015
  {goal=1432,side=2,row=162,origin={-6244.776119402985,-2439.800995024876,-785,-307},target={-6228.855721393035,-2376.119402985075,-783,-299,452},bridge={-785,-301,-783,-299,7773,8162,13,856297849},reverseScope=reverseScopes[162],head="733335",tail=""}, -- r131-rev-016
 },
 [1441]={
  {goal=1446,side=1,row=116,origin={-6762.189054726368,-3538.308457711443,-850,-445},target={-6849.751243781095,-3538.308457711443,-861,-445,134},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="82222",tail="22"}, -- r131-rev-017
  {goal=1446,side=1,row=116,origin={-6746.268656716418,-3538.308457711443,-848,-445},target={-6833.830845771145,-3538.308457711443,-859,-445,128},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="8222222",tail=""}, -- r131-rev-018
  {goal=1446,side=1,row=116,origin={-6762.189054726368,-3554.228855721393,-850,-447},target={-6849.751243781095,-3538.308457711443,-861,-445,134},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="72222",tail="22"}, -- r131-rev-019
  {goal=1446,side=1,row=116,origin={-6746.268656716418,-3554.228855721393,-848,-447},target={-6833.830845771145,-3538.308457711443,-859,-445,128},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="7222222",tail=""}, -- r131-rev-020
  {goal=1446,side=1,row=116,origin={-6794.029850746268,-3586.069651741293,-854,-451},target={-6849.751243781095,-3538.308457711443,-861,-445,134},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="73333",tail="22"}, -- r131-rev-021
  {goal=1446,side=1,row=116,origin={-6778.109452736318,-3578.109452736318,-852,-450},target={-6841.79104477612,-3538.308457711443,-860,-445,130},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="722333",tail="2"}, -- r131-rev-022
  {goal=1446,side=1,row=116,origin={-6778.109452736318,-3594.029850746269,-852,-452},target={-6833.830845771145,-3538.308457711443,-859,-445,128},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="777333",tail=""}, -- r131-rev-023
  {goal=1446,side=1,row=116,origin={-6762.189054726368,-3570.149253731343,-850,-449},target={-6841.79104477612,-3538.308457711443,-860,-445,130},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="77722",tail="2"}, -- r131-rev-024
  {goal=1446,side=1,row=116,origin={-6770.149253731343,-3514.427860696518,-851,-442},target={-6841.79104477612,-3538.308457711443,-860,-445,130},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="84882",tail="2"}, -- r131-rev-025
  {goal=1446,side=2,row=116,origin={-6754.228855721393,-3538.308457711443,-849,-445},target={-6841.79104477612,-3538.308457711443,-860,-445,130},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="822222",tail="2"}, -- r131-rev-026
  {goal=1446,side=2,row=116,origin={-6754.228855721393,-3554.228855721393,-849,-447},target={-6841.79104477612,-3538.308457711443,-860,-445,130},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="722222",tail="2"}, -- r131-rev-027
  {goal=1446,side=2,row=116,origin={-6786.069651741293,-3578.109452736318,-853,-450},target={-6849.751243781095,-3538.308457711443,-861,-445,134},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="72333",tail="22"}, -- r131-rev-028
  {goal=1446,side=2,row=116,origin={-6778.109452736318,-3570.149253731343,-852,-449},target={-6849.751243781095,-3538.308457711443,-861,-445,134},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="73232",tail="22"}, -- r131-rev-029
  {goal=1446,side=2,row=116,origin={-6794.029850746268,-3594.029850746269,-854,-452},target={-6841.79104477612,-3538.308457711443,-860,-445,130},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="733333",tail="2"}, -- r131-rev-030
  {goal=1446,side=2,row=116,origin={-6762.189054726368,-3578.109452736318,-850,-450},target={-6833.830845771145,-3538.308457711443,-859,-445,128},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="777232",tail=""}, -- r131-rev-031
  {goal=1446,side=2,row=116,origin={-6754.228855721393,-3570.149253731343,-849,-449},target={-6833.830845771145,-3538.308457711443,-859,-445,128},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="777222",tail=""}, -- r131-rev-032
  {goal=1446,side=2,row=116,origin={-6770.149253731343,-3506.467661691542,-851,-441},target={-6833.830845771145,-3538.308457711443,-859,-445,128},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="844882",tail=""}, -- r131-rev-033
  {goal=1446,side=2,row=116,origin={-6770.149253731343,-3522.388059701493,-851,-443},target={-6849.751243781095,-3538.308457711443,-861,-445,134},bridge={-855,-446,-859,-445,3715,3663,5,226102169},reverseScope=reverseScopes[116],head="8882",tail="22"}, -- r131-rev-034
  {goal=1446,side=1,row=117,origin={-6897.512437810946,-4135.323383084577,-867,-520},target={-6841.79104477612,-4135.323383084577,-860,-520,52},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="66611",tail="3"}, -- r131-rev-035
  {goal=1446,side=1,row=117,origin={-6897.512437810946,-4167.164179104478,-867,-524},target={-6841.79104477612,-4135.323383084577,-860,-520,52},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="51111",tail="3"}, -- r131-rev-036
  {goal=1446,side=1,row=117,origin={-6897.512437810946,-4151.243781094528,-867,-522},target={-6841.79104477612,-4135.323383084577,-860,-520,52},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="61111",tail="3"}, -- r131-rev-037
  {goal=1446,side=1,row=117,origin={-6889.55223880597,-4159.203980099503,-866,-523},target={-6849.751243781095,-4135.323383084577,-861,-520,48},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="1111",tail="7"}, -- r131-rev-038
  {goal=1446,side=1,row=117,origin={-6881.592039800995,-4143.283582089553,-865,-521},target={-6849.751243781095,-4135.323383084577,-861,-520,48},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="661",tail="7"}, -- r131-rev-039
  {goal=1446,side=1,row=117,origin={-6881.592039800995,-4167.164179104478,-865,-524},target={-6849.751243781095,-4135.323383084577,-861,-520,48},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="511",tail="7"}, -- r131-rev-040
  {goal=1446,side=1,row=117,origin={-6889.55223880597,-4143.283582089553,-866,-521},target={-6841.79104477612,-4143.283582089553,-860,-521,48},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="6611",tail=""}, -- r131-rev-041
  {goal=1446,side=2,row=117,origin={-6897.512437810946,-4143.283582089553,-867,-521},target={-6841.79104477612,-4135.323383084577,-860,-520,52},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="66111",tail="3"}, -- r131-rev-042
  {goal=1446,side=2,row=117,origin={-6889.55223880597,-4135.323383084577,-866,-520},target={-6841.79104477612,-4135.323383084577,-860,-520,52},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="6661",tail="3"}, -- r131-rev-043
  {goal=1446,side=2,row=117,origin={-6897.512437810946,-4159.203980099503,-867,-523},target={-6841.79104477612,-4135.323383084577,-860,-520,52},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="11111",tail="3"}, -- r131-rev-044
  {goal=1446,side=2,row=117,origin={-6889.55223880597,-4151.243781094528,-866,-522},target={-6849.751243781095,-4135.323383084577,-861,-520,48},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="6111",tail="7"}, -- r131-rev-045
  {goal=1446,side=2,row=117,origin={-6873.63184079602,-4143.283582089553,-864,-521},target={-6849.751243781095,-4135.323383084577,-861,-520,48},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="461",tail="7"}, -- r131-rev-046
  {goal=1446,side=2,row=117,origin={-6881.592039800995,-4159.203980099503,-865,-523},target={-6849.751243781095,-4135.323383084577,-861,-520,48},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="111",tail="7"}, -- r131-rev-047
  {goal=1446,side=2,row=117,origin={-6889.55223880597,-4167.164179104478,-866,-524},target={-6841.79104477612,-4143.283582089553,-860,-521,48},bridge={-862,-523,-860,-521,979,3650,5,1305884009},reverseScope=reverseScopes[117],head="5111",tail=""}, -- r131-rev-048
 },
 [1442]={
  {goal=1413,side=1,row=252,origin={608.955223880597,-879.6019900497513,76,-111},target={632.8358208955224,-927.363184079602,79,-117,242},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="6",tail="6166"}, -- r131-rev-061
  {goal=1413,side=1,row=252,origin={616.9154228855722,-879.6019900497513,77,-111},target={577.1144278606965,-871.6417910447761,72,-110,242},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="4",tail="27373"}, -- r131-rev-062
  {goal=1413,side=1,row=252,origin={616.9154228855722,-879.6019900497513,77,-111},target={640.7960199004975,-919.4029850746269,80,-116,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="4",tail="61116"}, -- r131-rev-063
  {goal=1413,side=1,row=252,origin={608.955223880597,-879.6019900497513,76,-111},target={561.1940298507462,-895.5223880597015,70,-113,244},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="6",tail="22227"}, -- r131-rev-064
  {goal=1413,side=1,row=252,origin={608.955223880597,-887.5621890547263,76,-112},target={577.1144278606965,-871.6417910447761,72,-110,242},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="1",tail="27373"}, -- r131-rev-065
  {goal=1413,side=1,row=252,origin={608.955223880597,-887.5621890547263,76,-112},target={640.7960199004975,-919.4029850746269,80,-116,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="1",tail="61116"}, -- r131-rev-066
  {goal=1413,side=1,row=252,origin={600.9950248756219,-879.6019900497513,75,-111},target={569.1542288557214,-903.4825870646766,71,-114,242},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="61",tail="2222"}, -- r131-rev-067
  {goal=1413,side=1,row=252,origin={616.9154228855722,-887.5621890547263,77,-112},target={553.2338308457712,-895.5223880597015,69,-113,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="",tail="222272"}, -- r131-rev-068
  {goal=1413,side=1,row=252,origin={600.9950248756219,-879.6019900497513,75,-111},target={624.8756218905472,-919.4029850746269,78,-116,244},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="61",tail="616"}, -- r131-rev-069
  {goal=1413,side=1,row=252,origin={608.955223880597,-879.6019900497513,76,-111},target={569.1542288557214,-887.5621890547263,71,-112,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="6",tail="2277"}, -- r131-rev-070
  {goal=1413,side=1,row=252,origin={600.9950248756219,-879.6019900497513,75,-111},target={577.1144278606965,-895.5223880597015,72,-113,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="61",tail="227"}, -- r131-rev-071
  {goal=1413,side=2,row=252,origin={608.955223880597,-887.5621890547263,76,-112},target={561.1940298507462,-895.5223880597015,70,-113,244},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="1",tail="22227"}, -- r131-rev-072
  {goal=1413,side=2,row=252,origin={608.955223880597,-887.5621890547263,76,-112},target={585.0746268656717,-871.6417910447761,73,-110,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="1",tail="27333"}, -- r131-rev-073
  {goal=1413,side=2,row=252,origin={616.9154228855722,-879.6019900497513,77,-111},target={561.1940298507462,-895.5223880597015,70,-113,244},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="4",tail="22227"}, -- r131-rev-074
  {goal=1413,side=2,row=252,origin={616.9154228855722,-879.6019900497513,77,-111},target={585.0746268656717,-871.6417910447761,73,-110,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="4",tail="27333"}, -- r131-rev-075
  {goal=1413,side=2,row=252,origin={608.955223880597,-879.6019900497513,76,-111},target={632.8358208955224,-919.4029850746269,79,-116,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="6",tail="6116"}, -- r131-rev-076
  {goal=1413,side=2,row=252,origin={616.9154228855722,-887.5621890547263,77,-112},target={640.7960199004975,-927.363184079602,80,-117,242},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="",tail="61166"}, -- r131-rev-077
  {goal=1413,side=2,row=252,origin={608.955223880597,-879.6019900497513,76,-111},target={577.1144278606965,-879.6019900497513,72,-111,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="6",tail="2737"}, -- r131-rev-078
  {goal=1413,side=2,row=252,origin={608.955223880597,-887.5621890547263,76,-112},target={569.1542288557214,-887.5621890547263,71,-112,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="1",tail="2277"}, -- r131-rev-079
  {goal=1413,side=2,row=252,origin={600.9950248756219,-879.6019900497513,75,-111},target={624.8756218905472,-911.4427860696518,78,-115,248},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="61",tail="611"}, -- r131-rev-080
  {goal=1413,side=2,row=252,origin={616.9154228855722,-879.6019900497513,77,-111},target={569.1542288557214,-887.5621890547263,71,-112,246},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="4",tail="2277"}, -- r131-rev-081
  {goal=1413,side=2,row=252,origin={616.9154228855722,-879.6019900497513,77,-111},target={593.0348258706467,-879.6019900497513,74,-111,250},bridge={77,-112,75,-114,13335,12990,15,2097028067},reverseScope=reverseScopes[252],head="4",tail="2735"}, -- r131-rev-082
  {goal=1413,side=1,row=253,origin={608.955223880597,-879.6019900497513,76,-111},target={545.273631840796,-895.5223880597015,68,-113,244},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="",tail="2222722"}, -- r131-rev-083
  {goal=1413,side=1,row=253,origin={608.955223880597,-879.6019900497513,76,-111},target={656.7164179104478,-919.4029850746269,82,-116,250},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="",tail="6111611"}, -- r131-rev-084
  {goal=1413,side=1,row=253,origin={608.955223880597,-879.6019900497513,76,-111},target={648.7562189054727,-927.363184079602,81,-117,244},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="",tail="611166"}, -- r131-rev-085
  {goal=1413,side=1,row=253,origin={616.9154228855722,-887.5621890547263,77,-112},target={561.1940298507462,-895.5223880597015,70,-113,244},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="7",tail="22227"}, -- r131-rev-086
  {goal=1413,side=1,row=253,origin={616.9154228855722,-887.5621890547263,77,-112},target={585.0746268656717,-871.6417910447761,73,-110,246},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="7",tail="27333"}, -- r131-rev-087
  {goal=1413,side=1,row=253,origin={616.9154228855722,-887.5621890547263,77,-112},target={632.8358208955224,-927.363184079602,79,-117,242},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="7",tail="6166"}, -- r131-rev-088
  {goal=1413,side=1,row=253,origin={616.9154228855722,-887.5621890547263,77,-112},target={569.1542288557214,-887.5621890547263,71,-112,246},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="7",tail="2277"}, -- r131-rev-089
  {goal=1413,side=1,row=253,origin={608.955223880597,-879.6019900497513,76,-111},target={664.6766169154229,-927.363184079602,83,-117,248},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="",tail="61116116"}, -- r131-rev-090
  {goal=1413,side=1,row=253,origin={616.9154228855722,-879.6019900497513,77,-111},target={577.1144278606965,-879.6019900497513,72,-111,246},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="2",tail="2737"}, -- r131-rev-091
  {goal=1413,side=1,row=253,origin={608.955223880597,-887.5621890547263,76,-112},target={577.1144278606965,-879.6019900497513,72,-111,246},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="3",tail="2737"}, -- r131-rev-092
  {goal=1413,side=1,row=253,origin={608.955223880597,-887.5621890547263,76,-112},target={656.7164179104478,-935.3233830845771,82,-118,244},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="3",tail="6111666"}, -- r131-rev-093
  {goal=1413,side=2,row=253,origin={616.9154228855722,-887.5621890547263,77,-112},target={561.1940298507462,-903.4825870646766,70,-114,240},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="7",tail="22222"}, -- r131-rev-094
  {goal=1413,side=2,row=253,origin={608.955223880597,-879.6019900497513,76,-111},target={553.2338308457712,-895.5223880597015,69,-113,246},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="",tail="222272"}, -- r131-rev-095
  {goal=1413,side=2,row=253,origin={616.9154228855722,-879.6019900497513,77,-111},target={632.8358208955224,-927.363184079602,79,-117,242},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="2",tail="6166"}, -- r131-rev-096
  {goal=1413,side=2,row=253,origin={616.9154228855722,-887.5621890547263,77,-112},target={577.1144278606965,-879.6019900497513,72,-111,246},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="7",tail="2737"}, -- r131-rev-097
  {goal=1413,side=2,row=253,origin={616.9154228855722,-887.5621890547263,77,-112},target={593.0348258706467,-879.6019900497513,74,-111,250},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="7",tail="2735"}, -- r131-rev-098
  {goal=1413,side=2,row=253,origin={600.9950248756219,-879.6019900497513,75,-111},target={648.7562189054727,-919.4029850746269,81,-116,248},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="63",tail="611161"}, -- r131-rev-099
  {goal=1413,side=2,row=253,origin={608.955223880597,-887.5621890547263,76,-112},target={656.7164179104478,-927.363184079602,82,-117,248},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="3",tail="6111616"}, -- r131-rev-100
  {goal=1413,side=2,row=253,origin={616.9154228855722,-879.6019900497513,77,-111},target={656.7164179104478,-927.363184079602,82,-117,248},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="2",tail="6111616"}, -- r131-rev-101
  {goal=1413,side=2,row=253,origin={616.9154228855722,-887.5621890547263,77,-112},target={569.1542288557214,-895.5223880597015,71,-113,246},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="7",tail="2227"}, -- r131-rev-102
  {goal=1413,side=2,row=253,origin={608.955223880597,-887.5621890547263,76,-112},target={632.8358208955224,-919.4029850746269,79,-116,246},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="3",tail="6116"}, -- r131-rev-103
  {goal=1413,side=2,row=253,origin={608.955223880597,-887.5621890547263,76,-112},target={537.3134328358209,-895.5223880597015,67,-113,244},bridge={76,-111,75,-114,13335,12990,11,3585962824},reverseScope=reverseScopes[253],head="3",tail="22227222"}, -- r131-rev-104
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on existing surveyed surveyed Stonetalon, Barrens, Azshara and Thousand Needles dry walks. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local reverseScopes={
            [168]={1434,1431,-11347.26368159204,-792.03980099502485,-11323.383084577115,-823.88059701492534},
            [173]={1434,1431,-11347.26368159204,-823.88059701492534,-11323.383084577115,-823.88059701492534},
            [179]={1434,1436,-11275.621890547263,386.06965174129357,-11259.701492537313,378.10945273631842},
            [204]={1428,1433,-8600.9950248756213,-2161.1940298507461,-8577.1144278606971,-2216.9154228855718},
            [205]={1428,1433,-8600.9950248756213,-2153.2338308457711,-8577.1144278606971,-2216.9154228855718},
            [206]={1426,1437,-4191.0447761194027,-1564.1791044776121,-4159.2039800995026,-1532.338308457711},
            [207]={1426,1437,-4191.0447761194027,-1556.2189054726371,-4159.2039800995026,-1532.338308457711},
            [208]={1426,1437,-4175.1243781094527,-1524.378109452736,-4127.3631840796024,-1476.616915422886},
        }
        local extends={
 [1431]={
  {goal=1434,side=1,row=168,origin={-11299.50248756219,-800,-1420,-101},target={-11347.26368159204,-792.0398009950248,-1426,-100,154},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="888",tail=""}, -- r133-exit-001
  {goal=1434,side=1,row=168,origin={-11307.46268656717,-784.0796019900498,-1421,-99},target={-11347.26368159204,-792.0398009950248,-1426,-100,154},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="44488",tail=""}, -- r133-exit-002
  {goal=1434,side=1,row=168,origin={-11323.38308457712,-792.0398009950248,-1423,-100},target={-11347.26368159204,-784.0796019900498,-1426,-99,156},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="6844",tail="3"}, -- r133-exit-003
  {goal=1434,side=1,row=168,origin={-11291.54228855721,-807.9601990049752,-1419,-102},target={-11347.26368159204,-784.0796019900498,-1426,-99,156},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="2882",tail="3"}, -- r133-exit-004
  {goal=1434,side=1,row=168,origin={-11307.46268656717,-807.9601990049752,-1421,-102},target={-11347.26368159204,-784.0796019900498,-1426,-99,156},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="88",tail="3"}, -- r133-exit-005
  {goal=1434,side=1,row=168,origin={-11323.38308457712,-839.8009950248756,-1423,-106},target={-11347.26368159204,-792.0398009950248,-1426,-100,154},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="173",tail=""}, -- r133-exit-006
  {goal=1434,side=2,row=168,origin={-11299.50248756219,-807.9601990049752,-1420,-102},target={-11347.26368159204,-792.0398009950248,-1426,-100,154},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="882",tail=""}, -- r133-exit-007
  {goal=1434,side=2,row=168,origin={-11307.46268656717,-800,-1421,-101},target={-11347.26368159204,-792.0398009950248,-1426,-100,154},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="488",tail=""}, -- r133-exit-008
  {goal=1434,side=2,row=168,origin={-11315.42288557214,-792.0398009950248,-1422,-100},target={-11347.26368159204,-784.0796019900498,-1426,-99,156},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="6488",tail="3"}, -- r133-exit-009
  {goal=1434,side=2,row=168,origin={-11299.50248756219,-792.0398009950248,-1420,-100},target={-11347.26368159204,-784.0796019900498,-1426,-99,156},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="8488",tail="3"}, -- r133-exit-010
  {goal=1434,side=2,row=168,origin={-11291.54228855721,-800,-1419,-101},target={-11347.26368159204,-784.0796019900498,-1426,-99,156},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="8882",tail="3"}, -- r133-exit-011
  {goal=1434,side=2,row=168,origin={-11323.38308457712,-863.681592039801,-1423,-109},target={-11347.26368159204,-792.0398009950248,-1426,-100,154},bridge={-1423,-104,-1426,-100,1628,1905,11,1512062513},reverseScope=reverseScopes[168],head="333173",tail=""}, -- r133-exit-012
  {goal=1434,side=1,row=173,origin={-11299.50248756219,-871.6417910447761,-1420,-110},target={-11347.26368159204,-823.8805970149253,-1426,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="7773173",tail=""}, -- r133-exit-013
  {goal=1434,side=1,row=173,origin={-11299.50248756219,-776.1194029850747,-1420,-98},target={-11355.22388059702,-815.9203980099503,-1427,-103,158},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="844488",tail="7"}, -- r133-exit-014
  {goal=1434,side=1,row=173,origin={-11267.66169154229,-792.0398009950248,-1416,-100},target={-11347.26368159204,-823.8805970149253,-1426,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="2288882",tail=""}, -- r133-exit-015
  {goal=1434,side=1,row=173,origin={-11331.34328358209,-871.6417910447761,-1424,-110},target={-11355.22388059702,-815.9203980099503,-1427,-103,158},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="5333173",tail="7"}, -- r133-exit-016
  {goal=1434,side=1,row=173,origin={-11331.34328358209,-871.6417910447761,-1424,-110},target={-11355.22388059702,-831.8407960199005,-1427,-105,162},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="5333173",tail="8"}, -- r133-exit-017
  {goal=1434,side=1,row=173,origin={-11315.42288557214,-768.1592039800995,-1422,-97},target={-11355.22388059702,-823.8805970149253,-1427,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="8446844",tail="2"}, -- r133-exit-018
  {goal=1434,side=1,row=173,origin={-11315.42288557214,-871.6417910447761,-1422,-110},target={-11355.22388059702,-815.9203980099503,-1427,-103,158},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="3373173",tail="7"}, -- r133-exit-019
  {goal=1434,side=1,row=173,origin={-11315.42288557214,-871.6417910447761,-1422,-110},target={-11355.22388059702,-831.8407960199005,-1427,-105,162},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="3373173",tail="8"}, -- r133-exit-020
  {goal=1434,side=1,row=173,origin={-11323.38308457712,-879.6019900497513,-1423,-111},target={-11347.26368159204,-823.8805970149253,-1426,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="33333173",tail=""}, -- r133-exit-021
  {goal=1434,side=1,row=173,origin={-11307.46268656717,-863.681592039801,-1421,-109},target={-11355.22388059702,-823.8805970149253,-1427,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="773173",tail="2"}, -- r133-exit-022
  {goal=1434,side=1,row=173,origin={-11323.38308457712,-776.1194029850747,-1423,-98},target={-11355.22388059702,-831.8407960199005,-1427,-105,162},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="446844",tail="8"}, -- r133-exit-023
  {goal=1434,side=2,row=173,origin={-11299.50248756219,-768.1592039800995,-1420,-97},target={-11355.22388059702,-823.8805970149253,-1427,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="8444488",tail="2"}, -- r133-exit-024
  {goal=1434,side=2,row=173,origin={-11323.38308457712,-871.6417910447761,-1423,-110},target={-11355.22388059702,-823.8805970149253,-1427,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="3333173",tail="2"}, -- r133-exit-025
  {goal=1434,side=2,row=173,origin={-11331.34328358209,-863.681592039801,-1424,-109},target={-11355.22388059702,-823.8805970149253,-1427,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="3133173",tail="2"}, -- r133-exit-026
  {goal=1434,side=2,row=173,origin={-11323.38308457712,-887.5621890547263,-1423,-112},target={-11347.26368159204,-823.8805970149253,-1426,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="333333173",tail=""}, -- r133-exit-027
  {goal=1434,side=2,row=173,origin={-11315.42288557214,-863.681592039801,-1422,-109},target={-11355.22388059702,-831.8407960199005,-1427,-105,162},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="373173",tail="8"}, -- r133-exit-028
  {goal=1434,side=2,row=173,origin={-11315.42288557214,-863.681592039801,-1422,-109},target={-11355.22388059702,-815.9203980099503,-1427,-103,158},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="373173",tail="7"}, -- r133-exit-029
  {goal=1434,side=2,row=173,origin={-11315.42288557214,-768.1592039800995,-1422,-97},target={-11347.26368159204,-823.8805970149253,-1426,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="8446844",tail=""}, -- r133-exit-030
  {goal=1434,side=2,row=173,origin={-11323.38308457712,-776.1194029850747,-1423,-98},target={-11355.22388059702,-815.9203980099503,-1427,-103,158},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="446844",tail="7"}, -- r133-exit-031
  {goal=1434,side=2,row=173,origin={-11307.46268656717,-855.7213930348258,-1421,-108},target={-11355.22388059702,-831.8407960199005,-1427,-105,162},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="273173",tail="8"}, -- r133-exit-032
  {goal=1434,side=2,row=173,origin={-11307.46268656717,-855.7213930348258,-1421,-108},target={-11355.22388059702,-815.9203980099503,-1427,-103,158},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="273173",tail="7"}, -- r133-exit-033
  {goal=1434,side=2,row=173,origin={-11307.46268656717,-871.6417910447761,-1421,-110},target={-11347.26368159204,-823.8805970149253,-1426,-104,160},bridge={-1423,-104,-1426,-104,1628,1893,7,4012015619},reverseScope=reverseScopes[173],head="7373173",tail=""}, -- r133-exit-034
 },
 [1433]={
  {goal=1428,side=1,row=204,origin={-8585.074626865671,-2240.796019900497,-1079,-282},target={-8608.955223880597,-2153.233830845771,-1082,-271,298},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="533",tail="7"}, -- r133-exit-055
  {goal=1428,side=1,row=204,origin={-8585.074626865671,-2224.875621890547,-1079,-280},target={-8624.875621890547,-2153.233830845771,-1084,-271,294},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="5",tail="227"}, -- r133-exit-056
  {goal=1428,side=1,row=204,origin={-8593.034825870647,-2232.835820895522,-1080,-281},target={-8616.915422885573,-2161.194029850746,-1083,-272,292},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="55",tail="22"}, -- r133-exit-057
  {goal=1428,side=1,row=204,origin={-8577.114427860697,-2256.716417910448,-1078,-284},target={-8600.995024875621,-2161.194029850746,-1081,-272,298},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="33333",tail=""}, -- r133-exit-058
  {goal=1428,side=1,row=204,origin={-8577.114427860697,-2224.875621890547,-1078,-280},target={-8632.835820895523,-2161.194029850746,-1085,-272,290},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="3",tail="2222"}, -- r133-exit-059
  {goal=1428,side=1,row=204,origin={-8577.114427860697,-2232.835820895522,-1078,-281},target={-8616.915422885573,-2153.233830845771,-1083,-271,296},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="33",tail="27"}, -- r133-exit-060
  {goal=1428,side=1,row=204,origin={-8593.034825870647,-2232.835820895522,-1080,-281},target={-8608.955223880597,-2153.233830845771,-1082,-271,298},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="55",tail="7"}, -- r133-exit-061
  {goal=1428,side=1,row=204,origin={-8585.074626865671,-2240.796019900497,-1079,-282},target={-8600.995024875621,-2145.273631840796,-1081,-270,294},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="533",tail="33"}, -- r133-exit-062
  {goal=1428,side=1,row=204,origin={-8585.074626865671,-2240.796019900497,-1079,-282},target={-8616.915422885573,-2161.194029850746,-1083,-272,292},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="533",tail="22"}, -- r133-exit-063
  {goal=1428,side=1,row=204,origin={-8577.114427860697,-2216.915422885572,-1078,-279},target={-8640.796019900497,-2145.273631840796,-1086,-270,292},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="",tail="22277"}, -- r133-exit-064
  {goal=1428,side=1,row=204,origin={-8577.114427860697,-2248.756218905473,-1078,-283},target={-8600.995024875621,-2145.273631840796,-1081,-270,294},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="3333",tail="33"}, -- r133-exit-065
  {goal=1428,side=2,row=204,origin={-8585.074626865671,-2232.835820895522,-1079,-281},target={-8616.915422885573,-2153.233830845771,-1083,-271,296},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="53",tail="27"}, -- r133-exit-066
  {goal=1428,side=2,row=204,origin={-8593.034825870647,-2224.875621890547,-1080,-280},target={-8616.915422885573,-2153.233830845771,-1083,-271,296},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="15",tail="27"}, -- r133-exit-067
  {goal=1428,side=2,row=204,origin={-8577.114427860697,-2224.875621890547,-1078,-280},target={-8624.875621890547,-2153.233830845771,-1084,-271,294},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="3",tail="227"}, -- r133-exit-068
  {goal=1428,side=2,row=204,origin={-8577.114427860697,-2240.796019900497,-1078,-282},target={-8608.955223880597,-2153.233830845771,-1082,-271,298},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="333",tail="7"}, -- r133-exit-069
  {goal=1428,side=2,row=204,origin={-8585.074626865671,-2232.835820895522,-1079,-281},target={-8624.875621890547,-2161.194029850746,-1084,-272,290},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="53",tail="222"}, -- r133-exit-070
  {goal=1428,side=2,row=204,origin={-8577.114427860697,-2216.915422885572,-1078,-279},target={-8632.835820895523,-2161.194029850746,-1085,-272,290},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="",tail="2222"}, -- r133-exit-071
  {goal=1428,side=2,row=204,origin={-8593.034825870647,-2232.835820895522,-1080,-281},target={-8608.955223880597,-2161.194029850746,-1082,-272,296},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="55",tail="2"}, -- r133-exit-072
  {goal=1428,side=2,row=204,origin={-8593.034825870647,-2232.835820895522,-1080,-281},target={-8600.995024875621,-2153.233830845771,-1081,-271,298},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="55",tail="3"}, -- r133-exit-073
  {goal=1428,side=2,row=204,origin={-8577.114427860697,-2256.716417910448,-1078,-284},target={-8600.995024875621,-2153.233830845771,-1081,-271,298},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="33333",tail="3"}, -- r133-exit-074
  {goal=1428,side=2,row=204,origin={-8577.114427860697,-2240.796019900497,-1078,-282},target={-8624.875621890547,-2161.194029850746,-1084,-272,290},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="333",tail="222"}, -- r133-exit-075
  {goal=1428,side=2,row=204,origin={-8577.114427860697,-2256.716417910448,-1078,-284},target={-8608.955223880597,-2161.194029850746,-1082,-272,296},bridge={-1078,-279,-1081,-272,4991,4881,16,4017168618},reverseScope=reverseScopes[204],head="33333",tail="2"}, -- r133-exit-076
  {goal=1428,side=1,row=205,origin={-8585.074626865671,-2240.796019900497,-1079,-282},target={-8608.955223880597,-2161.194029850746,-1082,-272,296},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="533",tail="8"}, -- r133-exit-077
  {goal=1428,side=1,row=205,origin={-8585.074626865671,-2224.875621890547,-1079,-280},target={-8624.875621890547,-2161.194029850746,-1084,-272,290},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="5",tail="822"}, -- r133-exit-078
  {goal=1428,side=1,row=205,origin={-8593.034825870647,-2232.835820895522,-1080,-281},target={-8616.915422885573,-2153.233830845771,-1083,-271,296},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="55",tail="22"}, -- r133-exit-079
  {goal=1428,side=1,row=205,origin={-8577.114427860697,-2232.835820895522,-1078,-281},target={-8616.915422885573,-2161.194029850746,-1083,-272,292},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="33",tail="82"}, -- r133-exit-080
  {goal=1428,side=1,row=205,origin={-8577.114427860697,-2232.835820895522,-1078,-281},target={-8624.875621890547,-2153.233830845771,-1084,-271,294},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="33",tail="222"}, -- r133-exit-081
  {goal=1428,side=1,row=205,origin={-8585.074626865671,-2224.875621890547,-1079,-280},target={-8632.835820895523,-2153.233830845771,-1085,-271,294},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="5",tail="2222"}, -- r133-exit-082
  {goal=1428,side=1,row=205,origin={-8593.034825870647,-2224.875621890547,-1080,-280},target={-8608.955223880597,-2161.194029850746,-1082,-272,296},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="15",tail="8"}, -- r133-exit-083
  {goal=1428,side=1,row=205,origin={-8585.074626865671,-2240.796019900497,-1079,-282},target={-8600.995024875621,-2153.233830845771,-1081,-271,298},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="533",tail=""}, -- r133-exit-084
  {goal=1428,side=1,row=205,origin={-8577.114427860697,-2256.716417910448,-1078,-284},target={-8600.995024875621,-2145.273631840796,-1081,-270,294},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="33333",tail="3"}, -- r133-exit-085
  {goal=1428,side=1,row=205,origin={-8577.114427860697,-2256.716417910448,-1078,-284},target={-8608.955223880597,-2153.233830845771,-1082,-271,298},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="33333",tail="2"}, -- r133-exit-086
  {goal=1428,side=2,row=205,origin={-8585.074626865671,-2232.835820895522,-1079,-281},target={-8616.915422885573,-2161.194029850746,-1083,-272,292},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="53",tail="82"}, -- r133-exit-087
  {goal=1428,side=2,row=205,origin={-8577.114427860697,-2240.796019900497,-1078,-282},target={-8608.955223880597,-2161.194029850746,-1082,-272,296},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="333",tail="8"}, -- r133-exit-088
  {goal=1428,side=2,row=205,origin={-8585.074626865671,-2232.835820895522,-1079,-281},target={-8624.875621890547,-2153.233830845771,-1084,-271,294},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="53",tail="222"}, -- r133-exit-089
  {goal=1428,side=2,row=205,origin={-8593.034825870647,-2224.875621890547,-1080,-280},target={-8624.875621890547,-2153.233830845771,-1084,-271,294},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="15",tail="222"}, -- r133-exit-090
  {goal=1428,side=2,row=205,origin={-8585.074626865671,-2224.875621890547,-1079,-280},target={-8632.835820895523,-2161.194029850746,-1085,-272,290},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="5",tail="2228"}, -- r133-exit-091
  {goal=1428,side=2,row=205,origin={-8593.034825870647,-2224.875621890547,-1080,-280},target={-8608.955223880597,-2153.233830845771,-1082,-271,298},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="15",tail="2"}, -- r133-exit-092
  {goal=1428,side=2,row=205,origin={-8593.034825870647,-2224.875621890547,-1080,-280},target={-8600.995024875621,-2161.194029850746,-1081,-272,298},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="15",tail="4"}, -- r133-exit-093
  {goal=1428,side=2,row=205,origin={-8577.114427860697,-2240.796019900497,-1078,-282},target={-8624.875621890547,-2153.233830845771,-1084,-271,294},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="333",tail="222"}, -- r133-exit-094
  {goal=1428,side=2,row=205,origin={-8577.114427860697,-2224.875621890547,-1078,-280},target={-8640.796019900497,-2153.233830845771,-1086,-271,290},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="3",tail="22222"}, -- r133-exit-095
  {goal=1428,side=2,row=205,origin={-8577.114427860697,-2224.875621890547,-1078,-280},target={-8616.915422885573,-2153.233830845771,-1083,-271,296},bridge={-1078,-279,-1081,-271,4991,4881,14,545357735},reverseScope=reverseScopes[205],head="3",tail="22"}, -- r133-exit-096
 },
 [1436]={
  {goal=1434,side=1,row=179,origin={-11259.70149253731,346.2686567164179,-1415,43},target={-11275.62189054726,417.9104477611941,-1417,52,102},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="53323",tail="3333"}, -- r133-exit-035
  {goal=1434,side=1,row=179,origin={-11211.94029850746,409.9502487562189,-1409,51},target={-11283.58208955224,386.0696517412936,-1418,48,88},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="4282882",tail="2"}, -- r133-exit-036
  {goal=1434,side=1,row=179,origin={-11267.66169154229,338.3084577114428,-1416,42},target={-11267.66169154229,401.9900497512438,-1416,50,96},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="553323",tail="35"}, -- r133-exit-037
  {goal=1434,side=1,row=179,origin={-11259.70149253731,346.2686567164179,-1415,43},target={-11259.70149253731,409.9502487562189,-1415,51,100},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="53323",tail="355"}, -- r133-exit-038
  {goal=1434,side=1,row=179,origin={-11235.82089552239,409.9502487562189,-1412,51},target={-11259.70149253731,409.9502487562189,-1415,51,100},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="44882",tail="355"}, -- r133-exit-039
  {goal=1434,side=1,row=179,origin={-11211.94029850746,401.9900497512438,-1409,50},target={-11267.66169154229,401.9900497512438,-1416,50,96},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="282882",tail="35"}, -- r133-exit-040
  {goal=1434,side=1,row=179,origin={-11203.98009950249,417.9104477611941,-1408,52},target={-11275.62189054726,386.0696517412936,-1417,48,88},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="84282882",tail=""}, -- r133-exit-041
  {goal=1434,side=1,row=179,origin={-11211.94029850746,394.0298507462687,-1409,49},target={-11283.58208955224,378.1094527363184,-1418,47,88},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="782882",tail="8"}, -- r133-exit-042
  {goal=1434,side=1,row=179,origin={-11267.66169154229,338.3084577114428,-1416,42},target={-11275.62189054726,409.9502487562189,-1417,51,100},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="553323",tail="333"}, -- r133-exit-043
  {goal=1434,side=1,row=179,origin={-11219.90049751244,401.9900497512438,-1410,50},target={-11259.70149253731,409.9502487562189,-1415,51,100},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="82882",tail="355"}, -- r133-exit-044
  {goal=1434,side=2,row=179,origin={-11211.94029850746,394.0298507462687,-1409,49},target={-11275.62189054726,401.9900497512438,-1417,50,96},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="782882",tail="33"}, -- r133-exit-045
  {goal=1434,side=2,row=179,origin={-11259.70149253731,346.2686567164179,-1415,43},target={-11267.66169154229,417.9104477611941,-1416,52,100},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="53323",tail="3335"}, -- r133-exit-046
  {goal=1434,side=2,row=179,origin={-11235.82089552239,409.9502487562189,-1412,51},target={-11267.66169154229,417.9104477611941,-1416,52,100},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="44882",tail="3335"}, -- r133-exit-047
  {goal=1434,side=2,row=179,origin={-11267.66169154229,338.3084577114428,-1416,42},target={-11267.66169154229,409.9502487562189,-1416,51,98},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="553323",tail="335"}, -- r133-exit-048
  {goal=1434,side=2,row=179,origin={-11219.90049751244,401.9900497512438,-1410,50},target={-11275.62189054726,417.9104477611941,-1417,52,102},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="82882",tail="3333"}, -- r133-exit-049
  {goal=1434,side=2,row=179,origin={-11211.94029850746,409.9502487562189,-1409,51},target={-11275.62189054726,401.9900497512438,-1417,50,96},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="4282882",tail="33"}, -- r133-exit-050
  {goal=1434,side=2,row=179,origin={-11211.94029850746,417.9104477611941,-1409,52},target={-11283.58208955224,386.0696517412936,-1418,48,88},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="44282882",tail="2"}, -- r133-exit-051
  {goal=1434,side=2,row=179,origin={-11203.98009950249,409.9502487562189,-1408,51},target={-11283.58208955224,386.0696517412936,-1418,48,88},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="24282882",tail="2"}, -- r133-exit-052
  {goal=1434,side=2,row=179,origin={-11267.66169154229,346.2686567164179,-1416,43},target={-11275.62189054726,401.9900497512438,-1417,50,96},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="153323",tail="33"}, -- r133-exit-053
  {goal=1434,side=2,row=179,origin={-11251.74129353234,354.228855721393,-1414,44},target={-11267.66169154229,417.9104477611941,-1416,52,100},bridge={-1415,47,-1417,48,23,1982,7,3132331944},reverseScope=reverseScopes[179],head="3323",tail="3335"}, -- r133-exit-054
 },
 [1437]={
  {goal=1426,side=1,row=206,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4199.004975124378,-1556.218905472637,-528,-196,274},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="6",tail="7"}, -- r133-exit-097
  {goal=1426,side=1,row=206,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4199.004975124378,-1572.139303482587,-528,-198,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="6",tail="8"}, -- r133-exit-098
  {goal=1426,side=1,row=206,origin={-4159.203980099503,-1532.338308457711,-523,-193},target={-4199.004975124378,-1580.099502487562,-528,-199,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="",tail="48"}, -- r133-exit-099
  {goal=1426,side=1,row=206,origin={-4167.164179104478,-1516.417910447761,-524,-191},target={-4191.044776119403,-1564.179104477612,-527,-197,274},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="64",tail=""}, -- r133-exit-100
  {goal=1426,side=1,row=206,origin={-4175.124378109453,-1524.378109452736,-525,-192},target={-4191.044776119403,-1564.179104477612,-527,-197,274},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="61",tail=""}, -- r133-exit-101
  {goal=1426,side=1,row=206,origin={-4167.164179104478,-1532.338308457711,-524,-193},target={-4183.084577114428,-1564.179104477612,-526,-197,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="1",tail="1"}, -- r133-exit-102
  {goal=1426,side=1,row=206,origin={-4159.203980099503,-1524.378109452736,-523,-192},target={-4183.084577114428,-1564.179104477612,-526,-197,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="4",tail="1"}, -- r133-exit-103
  {goal=1426,side=2,row=206,origin={-4167.164179104478,-1532.338308457711,-524,-193},target={-4199.004975124378,-1572.139303482587,-528,-198,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="1",tail="8"}, -- r133-exit-104
  {goal=1426,side=2,row=206,origin={-4159.203980099503,-1524.378109452736,-523,-192},target={-4199.004975124378,-1572.139303482587,-528,-198,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="4",tail="8"}, -- r133-exit-105
  {goal=1426,side=2,row=206,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4191.044776119403,-1556.218905472637,-527,-196,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="6",tail="3"}, -- r133-exit-106
  {goal=1426,side=2,row=206,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4183.084577114428,-1564.179104477612,-526,-197,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="6",tail="1"}, -- r133-exit-107
  {goal=1426,side=2,row=206,origin={-4175.124378109453,-1524.378109452736,-525,-192},target={-4199.004975124378,-1564.179104477612,-528,-197,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="61",tail="2"}, -- r133-exit-108
  {goal=1426,side=2,row=206,origin={-4167.164179104478,-1516.417910447761,-524,-191},target={-4199.004975124378,-1564.179104477612,-528,-197,272},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="64",tail="2"}, -- r133-exit-109
  {goal=1426,side=2,row=206,origin={-4167.164179104478,-1516.417910447761,-524,-191},target={-4191.044776119403,-1572.139303482587,-527,-198,274},bridge={-523,-193,-527,-197,10997,10714,10,2486264049},reverseScope=reverseScopes[206],head="64",tail="4"}, -- r133-exit-110
  {goal=1426,side=1,row=207,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4206.965174129354,-1580.099502487562,-529,-199,272},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="6",tail="488"}, -- r133-exit-111
  {goal=1426,side=1,row=207,origin={-4175.124378109453,-1524.378109452736,-525,-192},target={-4183.084577114428,-1564.179104477612,-526,-197,272},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="61",tail="6"}, -- r133-exit-112
  {goal=1426,side=1,row=207,origin={-4167.164179104478,-1532.338308457711,-524,-193},target={-4191.044776119403,-1572.139303482587,-527,-198,274},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="1",tail="44"}, -- r133-exit-113
  {goal=1426,side=1,row=207,origin={-4159.203980099503,-1524.378109452736,-523,-192},target={-4191.044776119403,-1572.139303482587,-527,-198,274},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="4",tail="44"}, -- r133-exit-114
  {goal=1426,side=1,row=207,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4199.004975124378,-1564.179104477612,-528,-197,272},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="6",tail="8"}, -- r133-exit-115
  {goal=1426,side=1,row=207,origin={-4167.164179104478,-1516.417910447761,-524,-191},target={-4191.044776119403,-1556.218905472637,-527,-196,272},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="64",tail=""}, -- r133-exit-116
  {goal=1426,side=1,row=207,origin={-4175.124378109453,-1524.378109452736,-525,-192},target={-4191.044776119403,-1556.218905472637,-527,-196,272},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="61",tail=""}, -- r133-exit-117
  {goal=1426,side=2,row=207,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4199.004975124378,-1580.099502487562,-528,-199,272},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="6",tail="448"}, -- r133-exit-118
  {goal=1426,side=2,row=207,origin={-4159.203980099503,-1532.338308457711,-523,-193},target={-4199.004975124378,-1572.139303482587,-528,-198,272},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="",tail="48"}, -- r133-exit-119
  {goal=1426,side=2,row=207,origin={-4167.164179104478,-1524.378109452736,-524,-192},target={-4191.044776119403,-1564.179104477612,-527,-197,274},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="6",tail="4"}, -- r133-exit-120
  {goal=1426,side=2,row=207,origin={-4167.164179104478,-1532.338308457711,-524,-193},target={-4199.004975124378,-1556.218905472637,-528,-196,274},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="1",tail="2"}, -- r133-exit-121
  {goal=1426,side=2,row=207,origin={-4159.203980099503,-1524.378109452736,-523,-192},target={-4199.004975124378,-1556.218905472637,-528,-196,274},bridge={-523,-193,-527,-196,10997,10714,15,1436571698},reverseScope=reverseScopes[207],head="4",tail="2"}, -- r133-exit-122
  {goal=1426,side=1,row=208,origin={-4119.402985074627,-1468.656716417911,-518,-185},target={-4175.124378109453,-1524.378109452736,-525,-192,280},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="474",tail=""}, -- r133-exit-123
  {goal=1426,side=1,row=208,origin={-4127.363184079602,-1468.656716417911,-519,-185},target={-4159.203980099503,-1532.338308457711,-523,-193,284},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="4",tail="16"}, -- r133-exit-124
  {goal=1426,side=1,row=208,origin={-4119.402985074627,-1476.616915422886,-518,-186},target={-4167.164179104478,-1532.338308457711,-524,-193,282},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="74",tail="6"}, -- r133-exit-125
  {goal=1426,side=1,row=208,origin={-4127.363184079602,-1468.656716417911,-519,-185},target={-4167.164179104478,-1516.417910447761,-524,-191,280},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="4",tail="5"}, -- r133-exit-126
  {goal=1426,side=1,row=208,origin={-4103.482587064676,-1484.577114427861,-516,-187},target={-4167.164179104478,-1532.338308457711,-524,-193,282},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="7274",tail="6"}, -- r133-exit-127
  {goal=1426,side=1,row=208,origin={-4103.482587064676,-1484.577114427861,-516,-187},target={-4167.164179104478,-1516.417910447761,-524,-191,280},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="7274",tail="5"}, -- r133-exit-128
  {goal=1426,side=1,row=208,origin={-4103.482587064676,-1484.577114427861,-516,-187},target={-4159.203980099503,-1524.378109452736,-523,-192,282},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="7274",tail="11"}, -- r133-exit-129
  {goal=1426,side=2,row=208,origin={-4119.402985074627,-1476.616915422886,-518,-186},target={-4167.164179104478,-1524.378109452736,-524,-192,280},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="74",tail="1"}, -- r133-exit-130
  {goal=1426,side=2,row=208,origin={-4127.363184079602,-1468.656716417911,-519,-185},target={-4167.164179104478,-1532.338308457711,-524,-193,282},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="4",tail="6"}, -- r133-exit-131
  {goal=1426,side=2,row=208,origin={-4111.442786069651,-1476.616915422886,-517,-186},target={-4159.203980099503,-1532.338308457711,-523,-193,284},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="274",tail="16"}, -- r133-exit-132
  {goal=1426,side=2,row=208,origin={-4103.482587064676,-1484.577114427861,-516,-187},target={-4159.203980099503,-1532.338308457711,-523,-193,284},bridge={-519,-186,-525,-192,11081,10997,15,1292495382},reverseScope=reverseScopes[208],head="7274",tail="16"}, -- r133-exit-133
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Four exact two-leg walking cases around already signed Redridge and
-- Thousand Needles boundaries. Both original links and the intermediary
-- same-component survey remain mandatory; no invented or reusable graph edge.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local j1={row=188,bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},join="4",firstRev=false,secondRev=false,firstScope={1435,1433,-9970.1492537313443,-3363.1840796019901,-9898.507462686568,-3363.1840796019901},secondScope={1433,1433,-9898.507462686568,-3371.1442786069651,-9874.626865671642,-3379.1044776119402},heights={102,162,162,188}}
        local j2={row=188,bridge={-1241,-425,-1244,-424,3441,3431,5,3658147284},join="",firstRev=false,secondRev=true,firstScope={1435,1433,-9970.1492537313443,-3363.1840796019901,-9874.626865671642,-3379.1044776119402},secondScope={1433,1433,-9898.507462686568,-3371.1442786069651,-9874.626865671642,-3379.1044776119402},heights={102,188,188,162}}
        local j3={row=188,bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},join="",firstRev=true,secondRev=false,firstScope={1433,1435,-9898.507462686568,-3371.1442786069651,-9922.3880597014922,-3371.1442786069651},secondScope={1433,1433,-9898.507462686568,-3371.1442786069651,-9874.626865671642,-3379.1044776119402},heights={142,162,162,188}}
        local j4={row=119,bridge={-851,-436,-852,-436,3715,3766,2,1651353562},join="15533333353",firstRev=false,secondRev=true,firstScope={1446,1441,-6833.8308457711446,-3538.3084577114428,-6801.9900497512435,-3546.2686567164178},secondScope={1441,1441,-6778.1094527363184,-3466.666666666667,-6770.1492537313434,-3466.666666666667},heights={128,100,92,98}}
        local extends={
 [1435]={
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9882.587064676618,-3395.024875621891,-1242,-427,186},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="3",tail="48"}, -- r135-red-001
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9874.626865671642,-3387.064676616916,-1241,-426,190},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="",tail="4"}, -- r135-red-002
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9874.626865671642,-3402.985074626866,-1241,-428,190},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="3",tail="444"}, -- r135-red-003
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9890.547263681592,-3402.985074626866,-1243,-428,182},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="3",tail="488"}, -- r135-red-004
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9874.626865671642,-3418.905472636816,-1241,-430,184},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="",tail="44444"}, -- r135-red-005
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9882.587064676618,-3410.945273631841,-1242,-429,186},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="3",tail="4448"}, -- r135-red-006
  {goal=1433,side=1,row=184,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9866.666666666666,-3426.865671641791,-1240,-431,184},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="",tail="444446"}, -- r135-red-007
  {goal=1433,side=2,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="3",tail="484"}, -- r135-red-008
  {goal=1433,side=2,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="3",tail="44484"}, -- r135-red-010
  {goal=1433,side=2,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="3",tail="44446"}, -- r135-red-011
  {goal=1433,side=2,row=184,origin={-9970.149253731344,-3371.144278606965,-1253,-424},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1253,-423,-1244,-423,3376,3431,5,2647292639},follow=j1,head="3",tail="444444"}, -- r135-red-012
  {goal=1433,side=1,row=185,origin={-9970.149253731344,-3363.18407960199,-1253,-423},target={-9898.507462686568,-3371.144278606965,-1244,-424,162},bridge={-1253,-423,-1241,-425,3376,3441,11,2373695973},follow=j2,head="",tail=""}, -- r135-red-013
  {goal=1433,side=1,row=187,origin={-9938.308457711442,-3371.144278606965,-1249,-424},target={-9874.626865671642,-3418.905472636816,-1241,-430,184},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="3645",tail="44444"}, -- r135-red-015
  {goal=1433,side=1,row=187,origin={-9914.427860696518,-3363.18407960199,-1246,-423},target={-9866.666666666666,-3426.865671641791,-1240,-431,184},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="483",tail="444446"}, -- r135-red-016
  {goal=1433,side=1,row=187,origin={-9930.348258706468,-3363.18407960199,-1248,-423},target={-9866.666666666666,-3426.865671641791,-1240,-431,184},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="445",tail="444446"}, -- r135-red-017
  {goal=1433,side=1,row=187,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="53645",tail="484"}, -- r135-red-018
  {goal=1433,side=1,row=187,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9890.547263681592,-3395.024875621891,-1243,-427,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="53645",tail="482"}, -- r135-red-019
  {goal=1433,side=1,row=187,origin={-9938.308457711442,-3371.144278606965,-1249,-424},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="3645",tail="4848"}, -- r135-red-020
  {goal=1433,side=1,row=187,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9874.626865671642,-3410.945273631841,-1241,-429,188},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="53645",tail="4444"}, -- r135-red-021
  {goal=1433,side=1,row=187,origin={-9930.348258706468,-3363.18407960199,-1248,-423},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="445",tail="44484"}, -- r135-red-022
  {goal=1433,side=1,row=187,origin={-9914.427860696518,-3363.18407960199,-1246,-423},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="483",tail="44484"}, -- r135-red-023
  {goal=1433,side=1,row=187,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="53645",tail="4848"}, -- r135-red-024
  {goal=1433,side=1,row=187,origin={-9938.308457711442,-3371.144278606965,-1249,-424},target={-9866.666666666666,-3426.865671641791,-1240,-431,184},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="3645",tail="444446"}, -- r135-red-025
  {goal=1433,side=1,row=187,origin={-9930.348258706468,-3363.18407960199,-1248,-423},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="445",tail="4848"}, -- r135-red-026
  {goal=1433,side=1,row=187,origin={-9938.308457711442,-3371.144278606965,-1249,-424},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="3645",tail="484"}, -- r135-red-027
  {goal=1433,side=1,row=187,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9874.626865671642,-3395.024875621891,-1241,-427,192},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="53645",tail="44"}, -- r135-red-028
  {goal=1433,side=2,row=187,origin={-9938.308457711442,-3379.10447761194,-1249,-425},target={-9874.626865671642,-3410.945273631841,-1241,-429,188},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="33645",tail="4444"}, -- r135-red-029
  {goal=1433,side=2,row=187,origin={-9938.308457711442,-3363.18407960199,-1249,-423},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="645",tail="444444"}, -- r135-red-030
  {goal=1433,side=2,row=187,origin={-9938.308457711442,-3379.10447761194,-1249,-425},target={-9890.547263681592,-3402.985074626866,-1243,-428,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="33645",tail="488"}, -- r135-red-031
  {goal=1433,side=2,row=187,origin={-9914.427860696518,-3363.18407960199,-1246,-423},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="483",tail="444444"}, -- r135-red-032
  {goal=1433,side=2,row=187,origin={-9938.308457711442,-3371.144278606965,-1249,-424},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="3645",tail="44484"}, -- r135-red-033
  {goal=1433,side=2,row=187,origin={-9938.308457711442,-3371.144278606965,-1249,-424},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="3645",tail="44446"}, -- r135-red-034
  {goal=1433,side=2,row=187,origin={-9930.348258706468,-3363.18407960199,-1248,-423},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="445",tail="44446"}, -- r135-red-035
  {goal=1433,side=2,row=187,origin={-9914.427860696518,-3363.18407960199,-1246,-423},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="483",tail="44446"}, -- r135-red-036
  {goal=1433,side=2,row=187,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9882.587064676618,-3395.024875621891,-1242,-427,186},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="53645",tail="48"}, -- r135-red-037
  {goal=1433,side=2,row=187,origin={-9938.308457711442,-3363.18407960199,-1249,-423},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="645",tail="4848"}, -- r135-red-038
  {goal=1433,side=2,row=187,origin={-9930.348258706468,-3371.144278606965,-1248,-424},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="45",tail="444444"}, -- r135-red-039
  {goal=1433,side=2,row=187,origin={-9914.427860696518,-3363.18407960199,-1246,-423},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="483",tail="4848"}, -- r135-red-040
  {goal=1433,side=2,row=187,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="53645",tail="44484"}, -- r135-red-041
  {goal=1433,side=2,row=187,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1247,-424,-1244,-424,3399,3431,2,2443489222},follow=j3,head="53645",tail="44446"}, -- r135-red-042
 },
 [1446]={
  {goal=1441,side=1,row=116,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6778.109452736318,-3466.666666666667,-852,-436,98},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},follow=j4,head="",tail=""}, -- r135-red-043
  {goal=1441,side=2,row=116,origin={-6841.79104477612,-3538.308457711443,-860,-445},target={-6778.109452736318,-3466.666666666667,-852,-436,98},bridge={-859,-445,-855,-446,3663,3715,5,2359054393},follow=j4,head="1",tail=""}, -- r135-red-044
 },
        }
        for m,rows in pairs(extends) do
            if not bank[m] then bank[m]=rows
            else
                local current=bank[m]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Certified ordinary reentry after a native chart crossover. These are
-- exact current junctions for the specified original goals, not deck
-- or transfer detection and not an inferred player arrival.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local l1={scope={1433,1433,-9898.507462686568,-3371.1442786069651,-9874.626865671642,-3379.1044776119402},rev=false}
        local l2={scope={1441,1441,-6778.1094527363184,-3466.666666666667,-6770.1492537313434,-3466.666666666667},rev=true}
        local extends={
 [1433]={
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="4848"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="4848"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9890.547263681592,-3402.985074626866,-1243,-428,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="488"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9890.547263681592,-3402.985074626866,-1243,-428,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="488"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9890.547263681592,-3395.024875621891,-1243,-427,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="482"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="44484"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="44484"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9882.587064676618,-3410.945273631841,-1242,-429,186},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="4448"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="484"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="484"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9882.587064676618,-3395.024875621891,-1242,-427,186},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="48"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9882.587064676618,-3395.024875621891,-1242,-427,186},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="48"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="444444"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9874.626865671642,-3418.905472636816,-1241,-430,184},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="44444"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9874.626865671642,-3410.945273631841,-1241,-429,188},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="4444"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9874.626865671642,-3410.945273631841,-1241,-429,188},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="4444"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9874.626865671642,-3402.985074626866,-1241,-428,190},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="444"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9874.626865671642,-3395.024875621891,-1241,-427,192},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="44"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9874.626865671642,-3387.064676616916,-1241,-426,190},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="4"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9866.666666666666,-3426.865671641791,-1240,-431,184},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="444446"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3371.144278606965,-1244,-424},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="",tail="44446"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9890.547263681592,-3402.985074626866,-1243,-428,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="488"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="44484"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9882.587064676618,-3410.945273631841,-1242,-429,186},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="4448"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="484"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9882.587064676618,-3395.024875621891,-1242,-427,186},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="48"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="444444"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9874.626865671642,-3418.905472636816,-1241,-430,184},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="44444"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9874.626865671642,-3402.985074626866,-1241,-428,190},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="444"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9874.626865671642,-3387.064676616916,-1241,-426,190},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="4"},
  {goal=1433,side=1,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9866.666666666666,-3426.865671641791,-1240,-431,184},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="444446"},
  {goal=1433,side=2,row=188,origin={-9898.507462686568,-3363.18407960199,-1244,-423},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1244,-424,-1241,-425,3431,3441,5,2381958884},requiresReentry=true,reentry=l1,head="4",tail="44446"},
 },
 [1441]={
  {goal=1441,side=1,row=119,origin={-6801.990049751244,-3546.268656716418,-855,-446},target={-6778.109452736318,-3466.666666666667,-852,-436,98},bridge={-851,-436,-852,-436,3715,3766,2,1651353562},requiresReentry=true,reentry=l2,head="15533333353",tail=""},
  {goal=1441,side=2,row=119,origin={-6801.990049751244,-3546.268656716418,-855,-446},target={-6778.109452736318,-3466.666666666667,-852,-436,98},bridge={-851,-436,-852,-436,3715,3766,2,1651353562},requiresReentry=true,reentry=l2,head="15533333353",tail=""},
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on independently replayed Winterspring,
-- Felwood, Moonglade, Thousand Needles and Barrens connections. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local reverseScopes={
            [59]={1448,1452,6403.980099502488,-2606.9651741293533,6427.8606965174131,-2599.0049751243782},
            [197]={1450,1452,7096.5174129353236,-2224.8756218905473,7064.6766169154234,-2256.7164179104479},
            [248]={1413,1441,-4398.0099502487556,-1261.691542288557,-4405.9701492537324,-1229.8507462686571},
            [249]={1413,1441,-4390.0497512437814,-1253.731343283582,-4405.9701492537324,-1229.8507462686571},
        }
        local extends={
 [1441]={
  {goal=1413,side=1,row=248,origin={-4374.129353233831,-1237.810945273632,-550,-156},target={-4405.970149253732,-1269.651741293532,-554,-160,136},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="7222",tail="8"}, -- r137-cross-033
  {goal=1413,side=1,row=248,origin={-4374.129353233831,-1237.810945273632,-550,-156},target={-4390.049751243781,-1253.731343283582,-552,-158,144},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="7222",tail="5"}, -- r137-cross-034
  {goal=1413,side=1,row=248,origin={-4382.089552238806,-1229.850746268657,-551,-155},target={-4413.930348258707,-1277.611940298508,-555,-161,132},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="222",tail="88"}, -- r137-cross-035
  {goal=1413,side=1,row=248,origin={-4421.890547263682,-1253.731343283582,-556,-158},target={-4382.089552238806,-1261.691542288557,-551,-159,142},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="535",tail="11"}, -- r137-cross-036
  {goal=1413,side=1,row=248,origin={-4382.089552238806,-1213.930348258707,-551,-153},target={-4405.970149253732,-1269.651741293532,-554,-160,136},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="4822",tail="8"}, -- r137-cross-037
  {goal=1413,side=1,row=248,origin={-4382.089552238806,-1213.930348258707,-551,-153},target={-4390.049751243781,-1269.651741293532,-552,-160,142},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="4822",tail="6"}, -- r137-cross-038
  {goal=1413,side=1,row=248,origin={-4382.089552238806,-1213.930348258707,-551,-153},target={-4390.049751243781,-1253.731343283582,-552,-158,144},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="4822",tail="5"}, -- r137-cross-039
  {goal=1413,side=1,row=248,origin={-4374.129353233831,-1221.890547263682,-550,-154},target={-4405.970149253732,-1269.651741293532,-554,-160,136},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="8222",tail="8"}, -- r137-cross-040
  {goal=1413,side=1,row=248,origin={-4374.129353233831,-1221.890547263682,-550,-154},target={-4390.049751243781,-1269.651741293532,-552,-160,142},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="8222",tail="6"}, -- r137-cross-041
  {goal=1413,side=1,row=248,origin={-4374.129353233831,-1221.890547263682,-550,-154},target={-4390.049751243781,-1253.731343283582,-552,-158,144},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="8222",tail="5"}, -- r137-cross-042
  {goal=1413,side=1,row=248,origin={-4421.890547263682,-1237.810945273632,-556,-156},target={-4405.970149253732,-1285.572139303483,-554,-162,130},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="51",tail="844"}, -- r137-cross-043
  {goal=1413,side=1,row=248,origin={-4413.930348258707,-1245.771144278607,-555,-157},target={-4405.970149253732,-1285.572139303483,-554,-162,130},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="35",tail="844"}, -- r137-cross-044
  {goal=1413,side=2,row=248,origin={-4421.890547263682,-1229.850746268657,-556,-155},target={-4413.930348258707,-1285.572139303483,-555,-162,136},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="11",tail="848"}, -- r137-cross-045
  {goal=1413,side=2,row=248,origin={-4390.049751243781,-1229.850746268657,-552,-155},target={-4413.930348258707,-1285.572139303483,-555,-162,136},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="22",tail="848"}, -- r137-cross-046
  {goal=1413,side=2,row=248,origin={-4405.970149253732,-1229.850746268657,-554,-155},target={-4429.850746268657,-1285.572139303483,-557,-162,142},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="",tail="84822"}, -- r137-cross-047
  {goal=1413,side=2,row=248,origin={-4382.089552238806,-1221.890547263682,-551,-154},target={-4405.970149253732,-1277.611940298508,-554,-161,134},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="822",tail="84"}, -- r137-cross-048
  {goal=1413,side=2,row=248,origin={-4413.930348258707,-1253.731343283582,-555,-158},target={-4405.970149253732,-1277.611940298508,-554,-161,134},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="335",tail="84"}, -- r137-cross-049
  {goal=1413,side=2,row=248,origin={-4374.129353233831,-1229.850746268657,-550,-155},target={-4382.089552238806,-1261.691542288557,-551,-159,142},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="2222",tail="11"}, -- r137-cross-050
  {goal=1413,side=2,row=248,origin={-4382.089552238806,-1205.970149253731,-551,-152},target={-4398.009950248756,-1261.691542288557,-553,-159,140},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="44822",tail=""}, -- r137-cross-051
  {goal=1413,side=2,row=248,origin={-4413.930348258707,-1253.731343283582,-555,-158},target={-4382.089552238806,-1261.691542288557,-551,-159,142},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="335",tail="11"}, -- r137-cross-052
  {goal=1413,side=2,row=248,origin={-4382.089552238806,-1221.890547263682,-551,-154},target={-4382.089552238806,-1261.691542288557,-551,-159,142},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="822",tail="11"}, -- r137-cross-053
  {goal=1413,side=2,row=248,origin={-4374.129353233831,-1229.850746268657,-550,-155},target={-4405.970149253732,-1269.651741293532,-554,-160,136},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="2222",tail="8"}, -- r137-cross-054
  {goal=1413,side=2,row=248,origin={-4374.129353233831,-1229.850746268657,-550,-155},target={-4390.049751243781,-1269.651741293532,-552,-160,142},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="2222",tail="6"}, -- r137-cross-055
  {goal=1413,side=2,row=248,origin={-4374.129353233831,-1229.850746268657,-550,-155},target={-4390.049751243781,-1253.731343283582,-552,-158,144},bridge={-554,-155,-553,-159,7603,7587,9,1613664210},reverseScope=reverseScopes[248],head="2222",tail="5"}, -- r137-cross-056
  {goal=1413,side=1,row=249,origin={-4382.089552238806,-1229.850746268657,-551,-155},target={-4405.970149253732,-1269.651741293532,-554,-160,136},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="222",tail="88"}, -- r137-cross-057
  {goal=1413,side=1,row=249,origin={-4374.129353233831,-1237.810945273632,-550,-156},target={-4398.009950248756,-1261.691542288557,-553,-159,140},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="7222",tail="8"}, -- r137-cross-058
  {goal=1413,side=1,row=249,origin={-4374.129353233831,-1237.810945273632,-550,-156},target={-4382.089552238806,-1261.691542288557,-551,-159,142},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="7222",tail="6"}, -- r137-cross-059
  {goal=1413,side=1,row=249,origin={-4421.890547263682,-1253.731343283582,-556,-158},target={-4390.049751243781,-1269.651741293532,-552,-160,142},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="535",tail="44"}, -- r137-cross-060
  {goal=1413,side=1,row=249,origin={-4382.089552238806,-1213.930348258707,-551,-153},target={-4398.009950248756,-1261.691542288557,-553,-159,140},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="4822",tail="8"}, -- r137-cross-061
  {goal=1413,side=1,row=249,origin={-4382.089552238806,-1213.930348258707,-551,-153},target={-4382.089552238806,-1261.691542288557,-551,-159,142},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="4822",tail="6"}, -- r137-cross-062
  {goal=1413,side=1,row=249,origin={-4374.129353233831,-1221.890547263682,-550,-154},target={-4398.009950248756,-1261.691542288557,-553,-159,140},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="8222",tail="8"}, -- r137-cross-063
  {goal=1413,side=1,row=249,origin={-4374.129353233831,-1221.890547263682,-550,-154},target={-4382.089552238806,-1261.691542288557,-551,-159,142},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="8222",tail="6"}, -- r137-cross-064
  {goal=1413,side=1,row=249,origin={-4413.930348258707,-1229.850746268657,-555,-155},target={-4405.970149253732,-1285.572139303483,-554,-162,130},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="1",tail="8844"}, -- r137-cross-065
  {goal=1413,side=1,row=249,origin={-4398.009950248756,-1229.850746268657,-553,-155},target={-4405.970149253732,-1285.572139303483,-554,-162,130},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="2",tail="8844"}, -- r137-cross-066
  {goal=1413,side=1,row=249,origin={-4413.930348258707,-1221.890547263682,-555,-154},target={-4413.930348258707,-1277.611940298508,-555,-161,132},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="6",tail="888"}, -- r137-cross-067
  {goal=1413,side=1,row=249,origin={-4398.009950248756,-1221.890547263682,-553,-154},target={-4413.930348258707,-1277.611940298508,-555,-161,132},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="8",tail="888"}, -- r137-cross-068
  {goal=1413,side=2,row=249,origin={-4413.930348258707,-1237.810945273632,-555,-156},target={-4413.930348258707,-1277.611940298508,-555,-161,132},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="5",tail="888"}, -- r137-cross-069
  {goal=1413,side=2,row=249,origin={-4382.089552238806,-1205.970149253731,-551,-152},target={-4390.049751243781,-1253.731343283582,-552,-158,144},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="44822",tail=""}, -- r137-cross-070
  {goal=1413,side=2,row=249,origin={-4413.930348258707,-1253.731343283582,-555,-158},target={-4390.049751243781,-1269.651741293532,-552,-160,142},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="335",tail="44"}, -- r137-cross-071
  {goal=1413,side=2,row=249,origin={-4382.089552238806,-1221.890547263682,-551,-154},target={-4390.049751243781,-1269.651741293532,-552,-160,142},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="822",tail="44"}, -- r137-cross-072
  {goal=1413,side=2,row=249,origin={-4374.129353233831,-1229.850746268657,-550,-155},target={-4398.009950248756,-1261.691542288557,-553,-159,140},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="2222",tail="8"}, -- r137-cross-073
  {goal=1413,side=2,row=249,origin={-4382.089552238806,-1221.890547263682,-551,-154},target={-4405.970149253732,-1269.651741293532,-554,-160,136},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="822",tail="88"}, -- r137-cross-074
  {goal=1413,side=2,row=249,origin={-4421.890547263682,-1229.850746268657,-556,-155},target={-4413.930348258707,-1277.611940298508,-555,-161,132},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="11",tail="888"}, -- r137-cross-075
  {goal=1413,side=2,row=249,origin={-4390.049751243781,-1229.850746268657,-552,-155},target={-4413.930348258707,-1277.611940298508,-555,-161,132},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="22",tail="888"}, -- r137-cross-076
  {goal=1413,side=2,row=249,origin={-4413.930348258707,-1237.810945273632,-555,-156},target={-4405.970149253732,-1285.572139303483,-554,-162,130},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="5",tail="8844"}, -- r137-cross-077
  {goal=1413,side=2,row=249,origin={-4405.970149253732,-1229.850746268657,-554,-155},target={-4421.890547263682,-1285.572139303483,-556,-162,138},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="",tail="88482"}, -- r137-cross-078
  {goal=1413,side=2,row=249,origin={-4413.930348258707,-1221.890547263682,-555,-154},target={-4405.970149253732,-1285.572139303483,-554,-162,130},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="6",tail="8844"}, -- r137-cross-079
  {goal=1413,side=2,row=249,origin={-4398.009950248756,-1221.890547263682,-553,-154},target={-4405.970149253732,-1285.572139303483,-554,-162,130},bridge={-554,-155,-552,-158,7603,7587,11,80797241},reverseScope=reverseScopes[249],head="8",tail="8844"}, -- r137-cross-080
 },
 [1452]={
  {goal=1448,side=1,row=59,origin={6443.781094527363,-2575.124378109453,809,-324},target={6403.980099502488,-2622.885572139303,804,-330,584},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="848",tail="44"}, -- r137-cross-001
  {goal=1448,side=1,row=59,origin={6435.820895522388,-2567.164179104478,808,-323},target={6411.940298507463,-2614.925373134328,805,-329,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="8444",tail="6"}, -- r137-cross-002
  {goal=1448,side=1,row=59,origin={6451.741293532338,-2583.084577114428,810,-325},target={6403.980099502488,-2622.885572139303,804,-330,584},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="882",tail="44"}, -- r137-cross-003
  {goal=1448,side=1,row=59,origin={6459.701492537313,-2583.084577114428,811,-325},target={6411.940298507463,-2606.965174129353,805,-328,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="8822",tail="1"}, -- r137-cross-004
  {goal=1448,side=1,row=59,origin={6451.741293532338,-2630.845771144279,810,-331},target={6403.980099502488,-2606.965174129353,804,-328,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="73732",tail=""}, -- r137-cross-005
  {goal=1448,side=1,row=59,origin={6451.741293532338,-2614.925373134328,810,-329},target={6403.980099502488,-2622.885572139303,804,-330,584},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="772",tail="44"}, -- r137-cross-006
  {goal=1448,side=1,row=59,origin={6443.781094527363,-2622.885572139303,809,-330},target={6411.940298507463,-2614.925373134328,805,-329,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="3732",tail="6"}, -- r137-cross-007
  {goal=1448,side=1,row=59,origin={6459.701492537313,-2606.965174129353,811,-328},target={6411.940298507463,-2614.925373134328,805,-329,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="7222",tail="6"}, -- r137-cross-008
  {goal=1448,side=1,row=59,origin={6467.661691542288,-2614.925373134328,812,-329},target={6403.980099502488,-2606.965174129353,804,-328,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="77222",tail=""}, -- r137-cross-009
  {goal=1448,side=1,row=59,origin={6467.661691542288,-2599.004975124378,812,-327},target={6403.980099502488,-2614.925373134328,804,-329,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="22222",tail="4"}, -- r137-cross-010
  {goal=1448,side=1,row=59,origin={6467.661691542288,-2599.004975124378,812,-327},target={6411.940298507463,-2606.965174129353,805,-328,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="22222",tail="1"}, -- r137-cross-011
  {goal=1448,side=1,row=59,origin={6419.900497512438,-2567.164179104478,806,-323},target={6403.980099502488,-2614.925373134328,804,-329,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="14444",tail="4"}, -- r137-cross-012
  {goal=1448,side=1,row=59,origin={6419.900497512438,-2567.164179104478,806,-323},target={6411.940298507463,-2606.965174129353,805,-328,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="14444",tail="1"}, -- r137-cross-013
  {goal=1448,side=1,row=59,origin={6427.860696517413,-2559.203980099503,807,-322},target={6403.980099502488,-2614.925373134328,804,-329,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="44444",tail="4"}, -- r137-cross-014
  {goal=1448,side=1,row=59,origin={6459.701492537313,-2567.164179104478,811,-323},target={6403.980099502488,-2606.965174129353,804,-328,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="8888",tail=""}, -- r137-cross-015
  {goal=1448,side=2,row=59,origin={6459.701492537313,-2583.084577114428,811,-325},target={6403.980099502488,-2614.925373134328,804,-329,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="8822",tail="4"}, -- r137-cross-016
  {goal=1448,side=2,row=59,origin={6451.741293532338,-2622.885572139303,810,-330},target={6403.980099502488,-2614.925373134328,804,-329,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="7732",tail="4"}, -- r137-cross-017
  {goal=1448,side=2,row=59,origin={6451.741293532338,-2622.885572139303,810,-330},target={6411.940298507463,-2606.965174129353,805,-328,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="7732",tail="1"}, -- r137-cross-018
  {goal=1448,side=2,row=59,origin={6459.701492537313,-2614.925373134328,811,-329},target={6403.980099502488,-2614.925373134328,804,-329,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="7722",tail="4"}, -- r137-cross-019
  {goal=1448,side=2,row=59,origin={6459.701492537313,-2614.925373134328,811,-329},target={6411.940298507463,-2606.965174129353,805,-328,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="7722",tail="1"}, -- r137-cross-020
  {goal=1448,side=2,row=59,origin={6459.701492537313,-2599.004975124378,811,-327},target={6403.980099502488,-2622.885572139303,804,-330,584},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="2222",tail="44"}, -- r137-cross-021
  {goal=1448,side=2,row=59,origin={6427.860696517413,-2567.164179104478,807,-323},target={6403.980099502488,-2622.885572139303,804,-330,584},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="4444",tail="44"}, -- r137-cross-022
  {goal=1448,side=2,row=59,origin={6427.860696517413,-2559.203980099503,807,-322},target={6411.940298507463,-2606.965174129353,805,-328,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="44444",tail="1"}, -- r137-cross-023
  {goal=1448,side=2,row=59,origin={6411.940298507463,-2567.164179104478,805,-323},target={6403.980099502488,-2606.965174129353,804,-328,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="114444",tail=""}, -- r137-cross-024
  {goal=1448,side=2,row=59,origin={6475.621890547264,-2599.004975124378,813,-327},target={6403.980099502488,-2606.965174129353,804,-328,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="222222",tail=""}, -- r137-cross-025
  {goal=1448,side=2,row=59,origin={6451.741293532338,-2575.124378109453,810,-324},target={6411.940298507463,-2614.925373134328,805,-329,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="888",tail="6"}, -- r137-cross-026
  {goal=1448,side=2,row=59,origin={6467.661691542288,-2622.885572139303,812,-330},target={6403.980099502488,-2606.965174129353,804,-328,582},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="77722",tail=""}, -- r137-cross-027
  {goal=1448,side=2,row=59,origin={6451.741293532338,-2575.124378109453,810,-324},target={6403.980099502488,-2622.885572139303,804,-330,584},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="888",tail="44"}, -- r137-cross-028
  {goal=1448,side=2,row=59,origin={6459.701492537313,-2599.004975124378,811,-327},target={6411.940298507463,-2614.925373134328,805,-329,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="2222",tail="6"}, -- r137-cross-029
  {goal=1448,side=2,row=59,origin={6419.900497512438,-2567.164179104478,806,-323},target={6411.940298507463,-2614.925373134328,805,-329,580},bridge={807,-327,804,-328,19875,22201,13,3842637715},reverseScope=reverseScopes[59],head="14444",tail="6"}, -- r137-cross-030
  {goal=1450,side=1,row=197,origin={7064.676616915423,-2264.676616915423,887,-285},target={7096.517412935324,-2224.875621890547,891,-280,718},bridge={887,-284,891,-280,22953,22987,16,1660858433},reverseScope=reverseScopes[197],head="71",tail=""}, -- r137-cross-031
  {goal=1450,side=2,row=197,origin={7056.716417910447,-2264.676616915423,886,-285},target={7096.517412935324,-2224.875621890547,891,-280,718},bridge={887,-284,891,-280,22953,22987,16,1660858433},reverseScope=reverseScopes[197],head="31",tail=""}, -- r137-cross-032
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins on already surveyed in-zone outdoor road and ridge approaches. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1411]={
  {goal=1411,side=1,row=97,origin={-1436.81592039801,-3164.179104477612,-181,-398},target={-1404.97512437811,-3164.179104477612,-177,-398,102},bridge={-180,-401,-176,-399,10947,5422,22,3991536158},head="446",tail="32"}, -- r138-early-117
  {goal=1411,side=1,row=97,origin={-1436.81592039801,-3180.099502487562,-181,-400},target={-1404.97512437811,-3164.179104477612,-177,-398,102},bridge={-180,-401,-176,-399,10947,5422,22,3991536158},head="6",tail="32"}, -- r138-early-118
  {goal=1411,side=1,row=97,origin={-1436.81592039801,-3172.139303482587,-181,-399},target={-1397.014925373134,-3172.139303482587,-176,-399,108},bridge={-180,-401,-176,-399,10947,5422,22,3991536158},head="46",tail=""}, -- r138-early-119
  {goal=1411,side=1,row=97,origin={-1428.855721393035,-3188.059701492537,-180,-401},target={-1404.97512437811,-3164.179104477612,-177,-398,102},bridge={-180,-401,-176,-399,10947,5422,22,3991536158},head="",tail="32"}, -- r138-early-120
  {goal=1411,side=2,row=97,origin={-1436.81592039801,-3172.139303482587,-181,-399},target={-1404.97512437811,-3164.179104477612,-177,-398,102},bridge={-180,-401,-176,-399,10947,5422,22,3991536158},head="46",tail="32"}, -- r138-early-121
  {goal=1411,side=1,row=98,origin={-1428.855721393035,-3188.059701492537,-180,-401},target={-1397.014925373134,-3164.179104477612,-176,-398,104},bridge={-181,-398,-176,-399,10947,5422,30,1060356559},head="733",tail="3"}, -- r138-early-122
  {goal=1411,side=1,row=98,origin={-1436.81592039801,-3180.099502487562,-181,-400},target={-1397.014925373134,-3164.179104477612,-176,-398,104},bridge={-181,-398,-176,-399,10947,5422,30,1060356559},head="33",tail="3"}, -- r138-early-123
  {goal=1411,side=2,row=98,origin={-1436.81592039801,-3180.099502487562,-181,-400},target={-1397.014925373134,-3172.139303482587,-176,-399,108},bridge={-181,-398,-176,-399,10947,5422,30,1060356559},head="33",tail=""}, -- r138-early-124
  {goal=1411,side=1,row=99,origin={-1309.452736318408,-3259.701492537314,-165,-410},target={-1285.572139303483,-3227.860696517413,-162,-406,94},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="4",tail="3355"}, -- r138-early-125
  {goal=1411,side=1,row=99,origin={-1309.452736318408,-3267.661691542289,-165,-411},target={-1269.651741293532,-3227.860696517413,-160,-406,92},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="",tail="5555"}, -- r138-early-126
  {goal=1411,side=1,row=99,origin={-1309.452736318408,-3267.661691542289,-165,-411},target={-1277.611940298508,-3219.900497512438,-161,-405,92},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="",tail="33555"}, -- r138-early-127
  {goal=1411,side=1,row=99,origin={-1309.452736318408,-3267.661691542289,-165,-411},target={-1261.691542288557,-3235.820895522388,-159,-407,94},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="",tail="51551"}, -- r138-early-128
  {goal=1411,side=1,row=99,origin={-1309.452736318408,-3259.701492537314,-165,-410},target={-1293.532338308458,-3219.900497512438,-163,-405,98},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="4",tail="33533"}, -- r138-early-129
  {goal=1411,side=2,row=99,origin={-1309.452736318408,-3267.661691542289,-165,-411},target={-1285.572139303483,-3219.900497512438,-162,-405,94},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="",tail="33535"}, -- r138-early-130
  {goal=1411,side=2,row=99,origin={-1309.452736318408,-3259.701492537314,-165,-410},target={-1277.611940298508,-3227.860696517413,-161,-406,92},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="4",tail="3555"}, -- r138-early-131
  {goal=1411,side=2,row=99,origin={-1309.452736318408,-3259.701492537314,-165,-410},target={-1269.651741293532,-3235.820895522388,-160,-407,94},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="4",tail="5155"}, -- r138-early-132
  {goal=1411,side=2,row=99,origin={-1309.452736318408,-3267.661691542289,-165,-411},target={-1293.532338308458,-3211.940298507463,-163,-404,98},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="",tail="335333"}, -- r138-early-133
  {goal=1411,side=2,row=99,origin={-1309.452736318408,-3259.701492537314,-165,-410},target={-1293.532338308458,-3227.860696517413,-163,-406,96},bridge={-165,-411,-164,-410,11025,5422,5,546292951},head="4",tail="3353"}, -- r138-early-134
 },
 [1429]={
  {goal=1429,side=1,row=76,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9381.094527363184,-999.0049751243781,-1179,-126,64},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="3",tail="5337"}, -- r138-early-031
  {goal=1429,side=1,row=76,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9389.05472636816,-1006.965174129353,-1180,-127,66},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="3",tail="2735"}, -- r138-early-032
  {goal=1429,side=1,row=76,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9412.935323383084,-1014.925373134328,-1183,-128,62},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="3",tail="2277"}, -- r138-early-033
  {goal=1429,side=1,row=76,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9365.174129353234,-999.0049751243781,-1177,-126,66},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="3",tail="5335"}, -- r138-early-034
  {goal=1429,side=1,row=76,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9404.97512437811,-999.0049751243781,-1182,-126,64},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="",tail="27337"}, -- r138-early-035
  {goal=1429,side=2,row=76,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9381.094527363184,-991.044776119403,-1179,-125,64},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="",tail="53337"}, -- r138-early-036
  {goal=1429,side=2,row=76,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9365.174129353234,-991.044776119403,-1177,-125,66},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="",tail="53335"}, -- r138-early-037
  {goal=1429,side=2,row=76,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9420.89552238806,-1014.925373134328,-1184,-128,60},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="",tail="22277"}, -- r138-early-038
  {goal=1429,side=2,row=76,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9404.97512437811,-1006.965174129353,-1182,-127,62},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="3",tail="2737"}, -- r138-early-039
  {goal=1429,side=2,row=76,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9428.855721393034,-1030.845771144279,-1185,-130,60},bridge={-1177,-132,-1179,-130,3851,23,30,1401059839},head="",tail="222222"}, -- r138-early-040
  {goal=1429,side=1,row=77,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9397.014925373134,-1014.925373134328,-1181,-128,64},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="3",tail="3728"}, -- r138-early-041
  {goal=1429,side=1,row=77,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9397.014925373134,-999.0049751243781,-1181,-126,64},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="3",tail="3727"}, -- r138-early-042
  {goal=1429,side=1,row=77,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9412.935323383084,-1022.885572139303,-1183,-129,62},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="",tail="82227"}, -- r138-early-043
  {goal=1429,side=1,row=77,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9404.97512437811,-1038.805970149254,-1182,-131,62},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="3",tail="8228"}, -- r138-early-044
  {goal=1429,side=1,row=77,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9389.05472636816,-991.044776119403,-1180,-125,64},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="3",tail="3377"}, -- r138-early-045
  {goal=1429,side=2,row=77,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9404.97512437811,-1022.885572139303,-1182,-129,62},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="3",tail="8227"}, -- r138-early-046
  {goal=1429,side=2,row=77,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9389.05472636816,-983.0845771144279,-1180,-124,64},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="",tail="33377"}, -- r138-early-047
  {goal=1429,side=2,row=77,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9357.213930348258,-991.044776119403,-1176,-125,66},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="3",tail="3355"}, -- r138-early-048
  {goal=1429,side=2,row=77,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9373.13432835821,-983.0845771144279,-1178,-124,66},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="3",tail="33333"}, -- r138-early-049
  {goal=1429,side=2,row=77,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9404.97512437811,-1006.965174129353,-1182,-127,62},bridge={-1177,-132,-1178,-129,3851,23,27,1640958209},head="",tail="37222"}, -- r138-early-050
  {goal=1429,side=1,row=79,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9381.094527363184,-999.0049751243781,-1179,-126,64},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="4",tail="5337"}, -- r138-early-051
  {goal=1429,side=1,row=79,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9389.05472636816,-1006.965174129353,-1180,-127,66},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="4",tail="2735"}, -- r138-early-052
  {goal=1429,side=1,row=79,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9412.935323383084,-1014.925373134328,-1183,-128,62},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="4",tail="2277"}, -- r138-early-053
  {goal=1429,side=1,row=79,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9365.174129353234,-999.0049751243781,-1177,-126,66},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="4",tail="5335"}, -- r138-early-054
  {goal=1429,side=1,row=79,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9404.97512437811,-999.0049751243781,-1182,-126,64},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="",tail="27337"}, -- r138-early-055
  {goal=1429,side=2,row=79,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9381.094527363184,-991.044776119403,-1179,-125,64},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="",tail="53337"}, -- r138-early-056
  {goal=1429,side=2,row=79,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9365.174129353234,-991.044776119403,-1177,-125,66},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="",tail="53335"}, -- r138-early-057
  {goal=1429,side=2,row=79,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9420.89552238806,-1014.925373134328,-1184,-128,60},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="",tail="22277"}, -- r138-early-058
  {goal=1429,side=2,row=79,origin={-9365.174129353234,-1054.726368159204,-1177,-133},target={-9428.855721393034,-1030.845771144279,-1185,-130,60},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="",tail="222222"}, -- r138-early-059
  {goal=1429,side=2,row=79,origin={-9365.174129353234,-1046.766169154229,-1177,-132},target={-9397.014925373134,-1006.965174129353,-1181,-127,64},bridge={-1177,-133,-1179,-130,3851,23,28,499989349},head="4",tail="2733"}, -- r138-early-060
 },
 [1431]={
  {goal=1431,side=1,row=57,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10153.23383084577,-720.3980099502488,-1276,-91,42},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="",tail="44488"}, -- r138-early-001
  {goal=1431,side=1,row=57,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10137.31343283582,-728.3582089552239,-1274,-92,44},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="",tail="444444"}, -- r138-early-002
  {goal=1431,side=1,row=57,origin={-10153.23383084577,-664.6766169154229,-1276,-84},target={-10145.2736318408,-712.4378109452737,-1275,-90,44},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="4",tail="4448"}, -- r138-early-003
  {goal=1431,side=1,row=57,origin={-10161.19402985075,-656.7164179104478,-1277,-83},target={-10137.31343283582,-704.4776119402985,-1274,-89,44},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="64",tail="444"}, -- r138-early-004
  {goal=1431,side=1,row=57,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10161.19402985075,-712.4378109452737,-1277,-90,42},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="",tail="444822"}, -- r138-early-005
  {goal=1431,side=2,row=57,origin={-10153.23383084577,-664.6766169154229,-1276,-84},target={-10137.31343283582,-720.3980099502488,-1274,-91,44},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="4",tail="44444"}, -- r138-early-006
  {goal=1431,side=2,row=57,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10153.23383084577,-712.4378109452737,-1276,-90,42},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="",tail="44482"}, -- r138-early-007
  {goal=1431,side=2,row=57,origin={-10169.15422885572,-656.7164179104478,-1278,-83},target={-10137.31343283582,-696.5174129353234,-1274,-88,46},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="164",tail="44"}, -- r138-early-008
  {goal=1431,side=2,row=57,origin={-10161.19402985075,-656.7164179104478,-1277,-83},target={-10137.31343283582,-712.4378109452737,-1274,-90,44},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="64",tail="4444"}, -- r138-early-009
  {goal=1431,side=2,row=57,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10145.2736318408,-728.3582089552239,-1275,-92,44},bridge={-1276,-85,-1274,-86,3204,23,26,132671833},head="",tail="444448"}, -- r138-early-010
  {goal=1431,side=1,row=58,origin={-10153.23383084577,-664.6766169154229,-1276,-84},target={-10153.23383084577,-720.3980099502488,-1276,-91,42},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="",tail="44488"}, -- r138-early-011
  {goal=1431,side=1,row=58,origin={-10161.19402985075,-656.7164179104478,-1277,-83},target={-10145.2736318408,-712.4378109452737,-1275,-90,44},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="6",tail="4448"}, -- r138-early-012
  {goal=1431,side=1,row=58,origin={-10153.23383084577,-664.6766169154229,-1276,-84},target={-10137.31343283582,-728.3582089552239,-1274,-92,44},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="",tail="444444"}, -- r138-early-013
  {goal=1431,side=1,row=58,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10145.2736318408,-712.4378109452737,-1275,-90,44},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="3",tail="4448"}, -- r138-early-014
  {goal=1431,side=1,row=58,origin={-10169.15422885572,-656.7164179104478,-1278,-83},target={-10137.31343283582,-704.4776119402985,-1274,-89,44},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="16",tail="444"}, -- r138-early-015
  {goal=1431,side=2,row=58,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10137.31343283582,-720.3980099502488,-1274,-91,44},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="3",tail="44444"}, -- r138-early-016
  {goal=1431,side=2,row=58,origin={-10153.23383084577,-664.6766169154229,-1276,-84},target={-10153.23383084577,-712.4378109452737,-1276,-90,42},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="",tail="44482"}, -- r138-early-017
  {goal=1431,side=2,row=58,origin={-10169.15422885572,-656.7164179104478,-1278,-83},target={-10137.31343283582,-712.4378109452737,-1274,-90,44},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="16",tail="4444"}, -- r138-early-018
  {goal=1431,side=2,row=58,origin={-10153.23383084577,-664.6766169154229,-1276,-84},target={-10145.2736318408,-728.3582089552239,-1275,-92,44},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="",tail="444448"}, -- r138-early-019
  {goal=1431,side=2,row=58,origin={-10161.19402985075,-656.7164179104478,-1277,-83},target={-10153.23383084577,-712.4378109452737,-1276,-90,42},bridge={-1276,-84,-1274,-86,3204,23,23,1939467092},head="6",tail="44482"}, -- r138-early-020
  {goal=1431,side=1,row=59,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10161.19402985075,-720.3980099502488,-1277,-91,42},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="",tail="44828"}, -- r138-early-021
  {goal=1431,side=1,row=59,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10161.19402985075,-704.4776119402985,-1277,-89,42},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="",tail="44827"}, -- r138-early-022
  {goal=1431,side=1,row=59,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10137.31343283582,-736.318407960199,-1274,-93,44},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="",tail="444444"}, -- r138-early-023
  {goal=1431,side=1,row=59,origin={-10153.23383084577,-664.6766169154229,-1276,-84},target={-10145.2736318408,-720.3980099502488,-1275,-91,44},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="4",tail="4448"}, -- r138-early-024
  {goal=1431,side=1,row=59,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10169.15422885572,-712.4378109452737,-1278,-90,42},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="",tail="448222"}, -- r138-early-025
  {goal=1431,side=2,row=59,origin={-10153.23383084577,-664.6766169154229,-1276,-84},target={-10161.19402985075,-712.4378109452737,-1277,-90,42},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="4",tail="44822"}, -- r138-early-026
  {goal=1431,side=2,row=59,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10145.2736318408,-736.318407960199,-1275,-93,44},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="",tail="444448"}, -- r138-early-027
  {goal=1431,side=2,row=59,origin={-10161.19402985075,-656.7164179104478,-1277,-83},target={-10137.31343283582,-720.3980099502488,-1274,-91,44},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="64",tail="4444"}, -- r138-early-028
  {goal=1431,side=2,row=59,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10169.15422885572,-720.3980099502488,-1278,-91,42},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="",tail="448228"}, -- r138-early-029
  {goal=1431,side=2,row=59,origin={-10153.23383084577,-672.636815920398,-1276,-85},target={-10169.15422885572,-704.4776119402985,-1278,-89,42},bridge={-1276,-85,-1274,-87,3204,23,30,1851577047},head="",tail="448227"}, -- r138-early-030
  {goal=1431,side=1,row=169,origin={-10718.40796019901,-1580.099502487562,-1347,-199},target={-10790.04975124378,-1588.059701492537,-1356,-200,184},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="3",tail="2288"}, -- r138-early-076
  {goal=1431,side=1,row=169,origin={-10718.40796019901,-1580.099502487562,-1347,-199},target={-10774.12935323383,-1603.980099502488,-1354,-202,186},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="3",tail="4488"}, -- r138-early-077
  {goal=1431,side=1,row=169,origin={-10718.40796019901,-1580.099502487562,-1347,-199},target={-10774.12935323383,-1540.298507462687,-1354,-194,170},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="3",tail="7337"}, -- r138-early-078
  {goal=1431,side=1,row=169,origin={-10718.40796019901,-1580.099502487562,-1347,-199},target={-10798.00995024876,-1572.139303482587,-1357,-198,184},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="3",tail="22222"}, -- r138-early-079
  {goal=1431,side=1,row=169,origin={-10718.40796019901,-1572.139303482587,-1347,-198},target={-10758.20895522388,-1619.900497512438,-1352,-204,192},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="",tail="444444"}, -- r138-early-080
  {goal=1431,side=2,row=169,origin={-10718.40796019901,-1572.139303482587,-1347,-198},target={-10774.12935323383,-1532.338308457711,-1354,-193,170},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="",tail="73373"}, -- r138-early-081
  {goal=1431,side=2,row=169,origin={-10718.40796019901,-1572.139303482587,-1347,-198},target={-10805.97014925373,-1572.139303482587,-1358,-198,186},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="",tail="222222"}, -- r138-early-082
  {goal=1431,side=2,row=169,origin={-10718.40796019901,-1580.099502487562,-1347,-199},target={-10758.20895522388,-1611.940298507463,-1352,-203,188},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="3",tail="44444"}, -- r138-early-083
  {goal=1431,side=2,row=169,origin={-10718.40796019901,-1580.099502487562,-1347,-199},target={-10750.24875621891,-1603.980099502488,-1351,-202,184},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="3",tail="4446"}, -- r138-early-084
  {goal=1431,side=2,row=169,origin={-10718.40796019901,-1580.099502487562,-1347,-199},target={-10742.28855721393,-1596.019900497512,-1350,-201,174},bridge={-1347,-198,-1352,-198,2653,1968,12,1835805727},head="3",tail="1644"}, -- r138-early-085
 },
 [1433]={
  {goal=1433,side=1,row=192,origin={-9580.099502487563,-3689.55223880597,-1204,-464},target={-9540.298507462687,-3681.592039800995,-1199,-463,224},bridge={-1204,-463,-1199,-464,3628,3647,7,3748949384},head="3",tail="3"}, -- r138-early-086
  {goal=1433,side=1,row=193,origin={-9293.532338308458,-2710.44776119403,-1168,-341},target={-9229.850746268658,-2734.328358208955,-1160,-344,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="",tail="11661"}, -- r138-early-087
  {goal=1433,side=1,row=193,origin={-9301.492537313434,-2710.44776119403,-1169,-341},target={-9245.771144278608,-2734.328358208955,-1162,-344,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="1",tail="1164"}, -- r138-early-088
  {goal=1433,side=1,row=193,origin={-9285.572139303482,-2710.44776119403,-1167,-341},target={-9245.771144278608,-2734.328358208955,-1162,-344,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="2",tail="1164"}, -- r138-early-089
  {goal=1433,side=1,row=193,origin={-9293.532338308458,-2710.44776119403,-1168,-341},target={-9245.771144278608,-2750.248756218905,-1162,-346,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="",tail="116444"}, -- r138-early-090
  {goal=1433,side=1,row=193,origin={-9293.532338308458,-2710.44776119403,-1168,-341},target={-9253.731343283582,-2758.208955223881,-1163,-347,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="",tail="1164448"}, -- r138-early-091
  {goal=1433,side=2,row=193,origin={-9301.492537313434,-2710.44776119403,-1169,-341},target={-9237.810945273632,-2734.328358208955,-1161,-344,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="1",tail="1166"}, -- r138-early-092
  {goal=1433,side=2,row=193,origin={-9285.572139303482,-2710.44776119403,-1167,-341},target={-9237.810945273632,-2734.328358208955,-1161,-344,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="2",tail="1166"}, -- r138-early-093
  {goal=1433,side=2,row=193,origin={-9293.532338308458,-2710.44776119403,-1168,-341},target={-9245.771144278608,-2742.28855721393,-1162,-345,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="",tail="11644"}, -- r138-early-094
  {goal=1433,side=2,row=193,origin={-9293.532338308458,-2710.44776119403,-1168,-341},target={-9253.731343283582,-2750.248756218905,-1163,-346,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="",tail="116448"}, -- r138-early-095
  {goal=1433,side=2,row=193,origin={-9293.532338308458,-2710.44776119403,-1168,-341},target={-9221.890547263682,-2734.328358208955,-1159,-344,90},bridge={-1168,-341,-1165,-342,3905,23,5,1634224639},head="",tail="116611"}, -- r138-early-096
 },
 [1436]={
  {goal=1436,side=1,row=115,origin={-11275.62189054726,386.0696517412936,-1417,48},target={-11227.86069651741,394.0298507462687,-1411,49,70},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="2",tail="1551"}, -- r138-early-061
  {goal=1436,side=1,row=115,origin={-11275.62189054726,401.9900497512438,-1417,50},target={-11243.78109452736,362.1890547263682,-1413,45,62},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="48",tail="416"}, -- r138-early-062
  {goal=1436,side=1,row=115,origin={-11275.62189054726,409.9502487562189,-1417,51},target={-11243.78109452736,386.0696517412936,-1413,48,70},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="448",tail="15"}, -- r138-early-063
  {goal=1436,side=1,row=115,origin={-11267.66169154229,417.9104477611941,-1416,52},target={-11259.70149253731,370.1492537313433,-1415,46,70},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="8448",tail="4"}, -- r138-early-064
  {goal=1436,side=1,row=115,origin={-11275.62189054726,401.9900497512438,-1417,50},target={-11235.82089552239,370.1492537313433,-1412,46,64},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="48",tail="116"}, -- r138-early-065
  {goal=1436,side=2,row=115,origin={-11275.62189054726,394.0298507462687,-1417,49},target={-11243.78109452736,354.228855721393,-1413,44,58},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="8",tail="4164"}, -- r138-early-066
  {goal=1436,side=2,row=115,origin={-11267.66169154229,401.9900497512438,-1416,50},target={-11243.78109452736,370.1492537313433,-1413,46,64},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="88",tail="411"}, -- r138-early-067
  {goal=1436,side=2,row=115,origin={-11283.58208955224,378.1094527363184,-1418,47},target={-11227.86069651741,394.0298507462687,-1411,49,70},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="3",tail="1551"}, -- r138-early-068
  {goal=1436,side=2,row=115,origin={-11275.62189054726,386.0696517412936,-1417,48},target={-11235.82089552239,401.9900497512438,-1412,50,74},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="2",tail="1553"}, -- r138-early-069
  {goal=1436,side=2,row=115,origin={-11275.62189054726,394.0298507462687,-1417,49},target={-11235.82089552239,362.1890547263682,-1412,45,64},bridge={-1418,48,-1415,47,1982,23,15,2080341598},head="8",tail="4116"}, -- r138-early-070
  {goal=1436,side=1,row=116,origin={-11251.74129353234,1102.487562189055,-1414,138},target={-11243.78109452736,1142.28855721393,-1413,143,92},bridge={-1412,139,-1413,142,2039,23,12,2419769506},head="311",tail="3"}, -- r138-early-071
  {goal=1436,side=1,row=116,origin={-11243.78109452736,1110.44776119403,-1413,139},target={-11243.78109452736,1142.28855721393,-1413,143,92},bridge={-1412,139,-1413,142,2039,23,12,2419769506},head="1",tail="3"}, -- r138-early-072
  {goal=1436,side=2,row=116,origin={-11251.74129353234,1102.487562189055,-1414,138},target={-11243.78109452736,1134.328358208955,-1413,142,96},bridge={-1412,139,-1413,142,2039,23,12,2419769506},head="311",tail=""}, -- r138-early-073
  {goal=1436,side=1,row=117,origin={-11251.74129353234,1110.44776119403,-1414,139},target={-11243.78109452736,1142.28855721393,-1413,143,92},bridge={-1413,139,-1413,142,2039,23,12,1073507607},head="1",tail="3"}, -- r138-early-074
  {goal=1436,side=1,row=117,origin={-11235.82089552239,1110.44776119403,-1412,139},target={-11243.78109452736,1142.28855721393,-1413,143,92},bridge={-1413,139,-1413,142,2039,23,12,1073507607},head="2",tail="3"}, -- r138-early-075
 },
 [1438]={
  {goal=1438,side=1,row=115,origin={10431.8407960199,1269.651741293532,1310,159},target={10368.1592039801,1277.611940298508,1302,160,1400},bridge={1306,160,1303,160,25475,24752,14,21454646},head="22223",tail="2"}, -- r138-early-135
  {goal=1438,side=1,row=115,origin={10423.88059701493,1261.691542288557,1309,158},target={10368.1592039801,1277.611940298508,1302,160,1400},bridge={1306,160,1303,160,25475,24752,14,21454646},head="7223",tail="2"}, -- r138-early-136
  {goal=1438,side=1,row=115,origin={10415.92039800995,1253.731343283582,1308,157},target={10368.1592039801,1277.611940298508,1302,160,1400},bridge={1306,160,1303,160,25475,24752,14,21454646},head="7323",tail="2"}, -- r138-early-137
  {goal=1438,side=1,row=115,origin={10407.96019900498,1261.691542288557,1307,158},target={10376.11940298507,1277.611940298508,1303,160,1402},bridge={1306,160,1303,160,25475,24752,14,21454646},head="323",tail=""}, -- r138-early-138
  {goal=1438,side=1,row=115,origin={10415.92039800995,1269.651741293532,1308,159},target={10376.11940298507,1277.611940298508,1303,160,1402},bridge={1306,160,1303,160,25475,24752,14,21454646},head="223",tail=""}, -- r138-early-139
  {goal=1438,side=2,row=115,origin={10431.8407960199,1277.611940298508,1310,160},target={10368.1592039801,1277.611940298508,1302,160,1400},bridge={1306,160,1303,160,25475,24752,14,21454646},head="82223",tail="2"}, -- r138-early-140
  {goal=1438,side=2,row=115,origin={10423.88059701493,1269.651741293532,1309,159},target={10368.1592039801,1277.611940298508,1302,160,1400},bridge={1306,160,1303,160,25475,24752,14,21454646},head="2223",tail="2"}, -- r138-early-141
  {goal=1438,side=2,row=115,origin={10415.92039800995,1261.691542288557,1308,158},target={10368.1592039801,1277.611940298508,1302,160,1400},bridge={1306,160,1303,160,25475,24752,14,21454646},head="723",tail="2"}, -- r138-early-142
  {goal=1438,side=2,row=115,origin={10407.96019900498,1269.651741293532,1307,159},target={10376.11940298507,1277.611940298508,1303,160,1402},bridge={1306,160,1303,160,25475,24752,14,21454646},head="23",tail=""}, -- r138-early-143
  {goal=1438,side=1,row=208,origin={8943.283582089553,2599.004975124378,1123,326},target={9006.965174129353,2622.885572139303,1131,329,54},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="3",tail="5151"}, -- r138-early-156
  {goal=1438,side=1,row=208,origin={8943.283582089553,2599.004975124378,1123,326},target={8991.044776119403,2638.805970149254,1129,331,42},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="3",tail="3355"}, -- r138-early-157
  {goal=1438,side=1,row=208,origin={8943.283582089553,2599.004975124378,1123,326},target={8999.004975124379,2614.925373134328,1130,328,58},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="3",tail="5415"}, -- r138-early-158
  {goal=1438,side=1,row=208,origin={8943.283582089553,2606.965174129353,1123,327},target={9006.965174129353,2638.805970149254,1131,331,44},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="",tail="5555"}, -- r138-early-159
  {goal=1438,side=1,row=208,origin={8943.283582089553,2599.004975124378,1123,326},target={8975.124378109453,2646.766169154229,1127,332,30},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="3",tail="33333"}, -- r138-early-160
  {goal=1438,side=2,row=208,origin={8943.283582089553,2606.965174129353,1123,327},target={9006.965174129353,2614.925373134328,1131,328,60},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="",tail="54151"}, -- r138-early-161
  {goal=1438,side=2,row=208,origin={8943.283582089553,2606.965174129353,1123,327},target={8999.004975124379,2606.965174129353,1130,327,62},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="",tail="54154"}, -- r138-early-162
  {goal=1438,side=2,row=208,origin={8943.283582089553,2606.965174129353,1123,327},target={8991.044776119403,2646.766169154229,1129,332,38},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="",tail="33355"}, -- r138-early-163
  {goal=1438,side=2,row=208,origin={8943.283582089553,2606.965174129353,1123,327},target={8975.124378109453,2654.726368159204,1127,333,26},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="",tail="333333"}, -- r138-early-164
  {goal=1438,side=2,row=208,origin={8943.283582089553,2599.004975124378,1123,326},target={8983.084577114429,2638.805970149254,1128,331,38},bridge={1123,327,1127,327,24712,24726,5,3510872789},head="3",tail="3335"}, -- r138-early-165
  {goal=1438,side=1,row=209,origin={8951.243781094528,2606.965174129353,1124,327},target={8991.044776119403,2646.766169154229,1129,332,38},bridge={1124,327,1127,327,24717,24726,5,222247497},head="",tail="33355"}, -- r138-early-166
  {goal=1438,side=1,row=209,origin={8951.243781094528,2599.004975124378,1124,326},target={8999.004975124379,2614.925373134328,1130,328,58},bridge={1124,327,1127,327,24717,24726,5,222247497},head="3",tail="5415"}, -- r138-early-167
  {goal=1438,side=1,row=209,origin={8951.243781094528,2599.004975124378,1124,326},target={9006.965174129353,2622.885572139303,1131,329,54},bridge={1124,327,1127,327,24717,24726,5,222247497},head="3",tail="5151"}, -- r138-early-168
  {goal=1438,side=1,row=209,origin={8951.243781094528,2599.004975124378,1124,326},target={8975.124378109453,2646.766169154229,1127,332,30},bridge={1124,327,1127,327,24717,24726,5,222247497},head="3",tail="33333"}, -- r138-early-169
  {goal=1438,side=1,row=209,origin={8951.243781094528,2606.965174129353,1124,327},target={9006.965174129353,2638.805970149254,1131,331,44},bridge={1124,327,1127,327,24717,24726,5,222247497},head="",tail="5555"}, -- r138-early-170
  {goal=1438,side=2,row=209,origin={8951.243781094528,2606.965174129353,1124,327},target={8999.004975124379,2606.965174129353,1130,327,62},bridge={1124,327,1127,327,24717,24726,5,222247497},head="",tail="54154"}, -- r138-early-171
  {goal=1438,side=2,row=209,origin={8951.243781094528,2599.004975124378,1124,326},target={8991.044776119403,2638.805970149254,1129,331,42},bridge={1124,327,1127,327,24717,24726,5,222247497},head="3",tail="3355"}, -- r138-early-172
  {goal=1438,side=2,row=209,origin={8951.243781094528,2606.965174129353,1124,327},target={9006.965174129353,2614.925373134328,1131,328,60},bridge={1124,327,1127,327,24717,24726,5,222247497},head="",tail="54151"}, -- r138-early-173
  {goal=1438,side=2,row=209,origin={8951.243781094528,2606.965174129353,1124,327},target={8975.124378109453,2654.726368159204,1127,333,26},bridge={1124,327,1127,327,24717,24726,5,222247497},head="",tail="333333"}, -- r138-early-174
  {goal=1438,side=2,row=209,origin={8951.243781094528,2599.004975124378,1124,326},target={9006.965174129353,2630.845771144279,1131,330,48},bridge={1124,327,1127,327,24717,24726,5,222247497},head="3",tail="5551"}, -- r138-early-175
  {goal=1438,side=1,row=210,origin={9325.373134328358,226.865671641791,1171,28},target={9317.412935323384,187.0646766169154,1170,23,192},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="",tail="22266"}, -- r138-early-176
  {goal=1438,side=1,row=210,origin={9325.373134328358,226.865671641791,1171,28},target={9325.373134328358,179.1044776119403,1171,22,190},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="",tail="22664"}, -- r138-early-177
  {goal=1438,side=1,row=210,origin={9325.373134328358,226.865671641791,1171,28},target={9333.333333333334,187.0646766169154,1172,23,192},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="",tail="22661"}, -- r138-early-178
  {goal=1438,side=1,row=210,origin={9333.333333333334,226.865671641791,1172,28},target={9293.532338308458,210.9452736318408,1167,26,194},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="2",tail="2227"}, -- r138-early-179
  {goal=1438,side=1,row=210,origin={9333.333333333334,226.865671641791,1172,28},target={9325.373134328358,195.0248756218905,1171,24,198},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="2",tail="2261"}, -- r138-early-180
  {goal=1438,side=2,row=210,origin={9333.333333333334,226.865671641791,1172,28},target={9325.373134328358,187.0646766169154,1171,23,194},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="2",tail="2266"}, -- r138-early-181
  {goal=1438,side=2,row=210,origin={9325.373134328358,226.865671641791,1171,28},target={9333.333333333334,195.0248756218905,1172,24,198},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="",tail="22611"}, -- r138-early-182
  {goal=1438,side=2,row=210,origin={9325.373134328358,226.865671641791,1171,28},target={9293.532338308458,202.9850746268657,1167,25,190},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="",tail="22274"}, -- r138-early-183
  {goal=1438,side=2,row=210,origin={9333.333333333334,226.865671641791,1172,28},target={9309.452736318408,195.0248756218905,1169,24,194},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="2",tail="2226"}, -- r138-early-184
  {goal=1438,side=2,row=210,origin={9325.373134328358,226.865671641791,1171,28},target={9317.412935323384,179.1044776119403,1170,22,190},bridge={1171,28,1171,25,24870,24854,2,1315867282},head="",tail="22668"}, -- r138-early-185
 },
 [1439]={
  {goal=1439,side=1,row=227,origin={7168.1592039801,-1142.28855721393,900,-144},target={7112.437810945274,-1110.44776119403,893,-140,128},bridge={899,-143,895,-140,23099,23031,11,2439272052},head="7",tail="22"}, -- r138-early-186
  {goal=1439,side=1,row=227,origin={7168.1592039801,-1142.28855721393,900,-144},target={7136.318407960199,-1102.487562189055,896,-139,126},bridge={899,-143,895,-140,23099,23031,11,2439272052},head="7",tail="5"}, -- r138-early-187
  {goal=1439,side=1,row=227,origin={7160.199004975125,-1134.328358208955,899,-143},target={7112.437810945274,-1110.44776119403,893,-140,128},bridge={899,-143,895,-140,23099,23031,11,2439272052},head="",tail="22"}, -- r138-early-188
  {goal=1439,side=2,row=227,origin={7168.1592039801,-1142.28855721393,900,-144},target={7128.358208955224,-1102.487562189055,895,-139,130},bridge={899,-143,895,-140,23099,23031,11,2439272052},head="7",tail="3"}, -- r138-early-189
  {goal=1439,side=2,row=227,origin={7168.1592039801,-1142.28855721393,900,-144},target={7120.398009950249,-1110.44776119403,894,-140,126},bridge={899,-143,895,-140,23099,23031,11,2439272052},head="7",tail="2"}, -- r138-early-190
  {goal=1439,side=1,row=228,origin={7271.641791044776,-1134.328358208955,913,-143},target={7287.562189054726,-1166.169154228856,915,-147,152},bridge={914,-143,915,-145,23247,23242,4,1879652760},head="1",tail="44"}, -- r138-early-191
  {goal=1439,side=1,row=228,origin={7271.641791044776,-1134.328358208955,913,-143},target={7295.522388059701,-1158.208955223881,916,-146,150},bridge={914,-143,915,-145,23247,23242,4,1879652760},head="1",tail="6"}, -- r138-early-192
  {goal=1439,side=2,row=228,origin={7279.601990049751,-1134.328358208955,914,-143},target={7287.562189054726,-1166.169154228856,915,-147,152},bridge={914,-143,915,-145,23247,23242,4,1879652760},head="",tail="44"}, -- r138-early-193
  {goal=1439,side=1,row=229,origin={7900.497512437812,-1699.502487562189,992,-214},target={7900.497512437812,-1643.781094527363,992,-207,294},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="",tail="37135"}, -- r138-early-194
  {goal=1439,side=1,row=229,origin={7916.417910447762,-1691.542288557214,994,-213},target={7892.537313432836,-1659.701492537313,991,-209,286},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="82",tail="371"}, -- r138-early-195
  {goal=1439,side=1,row=229,origin={7908.457711442787,-1699.502487562189,993,-214},target={7892.537313432836,-1651.741293532338,991,-208,290},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="2",tail="3713"}, -- r138-early-196
  {goal=1439,side=1,row=229,origin={7900.497512437812,-1699.502487562189,992,-214},target={7908.457711442787,-1651.741293532338,993,-208,292},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="",tail="371311"}, -- r138-early-197
  {goal=1439,side=1,row=229,origin={7916.417910447762,-1683.582089552239,994,-212},target={7876.616915422886,-1683.582089552239,989,-212,278},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="88",tail="28"}, -- r138-early-198
  {goal=1439,side=2,row=229,origin={7908.457711442787,-1691.542288557214,993,-213},target={7892.537313432836,-1651.741293532338,991,-208,290},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="8",tail="3713"}, -- r138-early-199
  {goal=1439,side=2,row=229,origin={7916.417910447762,-1683.582089552239,994,-212},target={7892.537313432836,-1659.701492537313,991,-209,286},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="88",tail="371"}, -- r138-early-200
  {goal=1439,side=2,row=229,origin={7900.497512437812,-1699.502487562189,992,-214},target={7900.497512437812,-1651.741293532338,992,-208,292},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="",tail="37131"}, -- r138-early-201
  {goal=1439,side=2,row=229,origin={7900.497512437812,-1699.502487562189,992,-214},target={7892.537313432836,-1643.781094527363,991,-207,294},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="",tail="37133"}, -- r138-early-202
  {goal=1439,side=2,row=229,origin={7900.497512437812,-1699.502487562189,992,-214},target={7908.457711442787,-1643.781094527363,993,-207,296},bridge={992,-214,991,-211,23862,23831,4,2395229181},head="",tail="371315"}, -- r138-early-203
  {goal=1439,side=1,row=232,origin={7900.497512437812,-1420.89552238806,992,-179},target={7932.338308457712,-1436.81592039801,996,-181,226},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="73",tail="415"}, -- r138-early-204
  {goal=1439,side=1,row=232,origin={7900.497512437812,-1404.97512437811,992,-177},target={7940.298507462687,-1412.935323383085,997,-178,222},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="2",tail="5531"}, -- r138-early-205
  {goal=1439,side=1,row=232,origin={7900.497512437812,-1420.89552238806,992,-179},target={7932.338308457712,-1452.73631840796,996,-183,226},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="73",tail="416"}, -- r138-early-206
  {goal=1439,side=1,row=232,origin={7884.577114427861,-1420.89552238806,990,-179},target={7932.338308457712,-1436.81592039801,996,-181,226},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="53",tail="415"}, -- r138-early-207
  {goal=1439,side=1,row=232,origin={7892.537313432836,-1420.89552238806,991,-179},target={7932.338308457712,-1412.935323383085,996,-178,226},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="33",tail="553"}, -- r138-early-208
  {goal=1439,side=2,row=232,origin={7884.577114427861,-1412.935323383085,990,-178},target={7932.338308457712,-1460.696517412935,996,-184,222},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="5",tail="4164"}, -- r138-early-209
  {goal=1439,side=2,row=232,origin={7892.537313432836,-1404.97512437811,991,-177},target={7940.298507462687,-1420.89552238806,997,-179,220},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="",tail="55314"}, -- r138-early-210
  {goal=1439,side=2,row=232,origin={7884.577114427861,-1412.935323383085,990,-178},target={7940.298507462687,-1436.81592039801,997,-181,222},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="5",tail="4115"}, -- r138-early-211
  {goal=1439,side=2,row=232,origin={7884.577114427861,-1412.935323383085,990,-178},target={7940.298507462687,-1452.73631840796,997,-183,224},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="5",tail="4116"}, -- r138-early-212
  {goal=1439,side=2,row=232,origin={7892.537313432836,-1412.935323383085,991,-178},target={7948.258706467662,-1444.776119402985,998,-182,220},bridge={991,-177,994,-181,23832,23781,5,3892937950},head="3",tail="41111"}, -- r138-early-213
 },
 [1440]={
  {goal=1440,side=1,row=93,origin={2384.07960199005,-688.5572139303483,299,-87},target={2344.278606965174,-704.4776119402985,294,-89,134},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="68",tail="222"}, -- r138-early-097
  {goal=1440,side=1,row=93,origin={2400,-696.5174129353234,301,-88},target={2344.278606965174,-712.4378109452737,294,-90,132},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="82",tail="228"}, -- r138-early-098
  {goal=1440,side=1,row=93,origin={2384.07960199005,-704.4776119402985,299,-89},target={2328.358208955224,-720.3980099502488,292,-91,130},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="",tail="22288"}, -- r138-early-099
  {goal=1440,side=1,row=93,origin={2400,-704.4776119402985,301,-89},target={2336.318407960199,-704.4776119402985,293,-89,132},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="22",tail="2222"}, -- r138-early-100
  {goal=1440,side=1,row=93,origin={2392.039800995025,-696.5174129353234,300,-88},target={2336.318407960199,-704.4776119402985,293,-89,132},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="8",tail="2222"}, -- r138-early-101
  {goal=1440,side=2,row=93,origin={2392.039800995025,-696.5174129353234,300,-88},target={2336.318407960199,-712.4378109452737,293,-90,132},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="8",tail="2228"}, -- r138-early-102
  {goal=1440,side=2,row=93,origin={2392.039800995025,-704.4776119402985,300,-89},target={2328.358208955224,-704.4776119402985,292,-89,132},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="2",tail="22222"}, -- r138-early-103
  {goal=1440,side=2,row=93,origin={2400,-696.5174129353234,301,-88},target={2344.278606965174,-704.4776119402985,294,-89,134},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="82",tail="222"}, -- r138-early-104
  {goal=1440,side=2,row=93,origin={2384.07960199005,-688.5572139303483,299,-87},target={2344.278606965174,-712.4378109452737,294,-90,132},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="68",tail="228"}, -- r138-early-105
  {goal=1440,side=2,row=93,origin={2400,-704.4776119402985,301,-89},target={2336.318407960199,-712.4378109452737,293,-90,132},bridge={299,-89,297,-89,16391,5422,9,2150035598},head="22",tail="2228"}, -- r138-early-106
  {goal=1440,side=1,row=94,origin={2384.07960199005,-688.5572139303483,299,-87},target={2336.318407960199,-704.4776119402985,293,-89,132},bridge={299,-89,296,-89,16391,5422,13,897251058},head="68",tail="222"}, -- r138-early-107
  {goal=1440,side=1,row=94,origin={2400,-696.5174129353234,301,-88},target={2336.318407960199,-712.4378109452737,293,-90,132},bridge={299,-89,296,-89,16391,5422,13,897251058},head="82",tail="228"}, -- r138-early-108
  {goal=1440,side=1,row=94,origin={2392.039800995025,-704.4776119402985,300,-89},target={2328.358208955224,-720.3980099502488,292,-91,130},bridge={299,-89,296,-89,16391,5422,13,897251058},head="2",tail="2288"}, -- r138-early-109
  {goal=1440,side=1,row=94,origin={2400,-704.4776119402985,301,-89},target={2328.358208955224,-704.4776119402985,292,-89,132},bridge={299,-89,296,-89,16391,5422,13,897251058},head="22",tail="2222"}, -- r138-early-110
  {goal=1440,side=1,row=94,origin={2392.039800995025,-696.5174129353234,300,-88},target={2328.358208955224,-704.4776119402985,292,-89,132},bridge={299,-89,296,-89,16391,5422,13,897251058},head="8",tail="2222"}, -- r138-early-111
  {goal=1440,side=2,row=94,origin={2392.039800995025,-696.5174129353234,300,-88},target={2328.358208955224,-712.4378109452737,292,-90,130},bridge={299,-89,296,-89,16391,5422,13,897251058},head="8",tail="2228"}, -- r138-early-112
  {goal=1440,side=2,row=94,origin={2384.07960199005,-704.4776119402985,299,-89},target={2320.398009950249,-720.3980099502488,291,-91,128},bridge={299,-89,296,-89,16391,5422,13,897251058},head="",tail="22288"}, -- r138-early-113
  {goal=1440,side=2,row=94,origin={2400,-696.5174129353234,301,-88},target={2336.318407960199,-704.4776119402985,293,-89,132},bridge={299,-89,296,-89,16391,5422,13,897251058},head="82",tail="222"}, -- r138-early-114
  {goal=1440,side=2,row=94,origin={2384.07960199005,-688.5572139303483,299,-87},target={2336.318407960199,-712.4378109452737,293,-90,132},bridge={299,-89,296,-89,16391,5422,13,897251058},head="68",tail="228"}, -- r138-early-115
  {goal=1440,side=2,row=94,origin={2400,-704.4776119402985,301,-89},target={2328.358208955224,-712.4378109452737,292,-90,130},bridge={299,-89,296,-89,16391,5422,13,897251058},head="22",tail="2228"}, -- r138-early-116
  {goal=1440,side=1,row=145,origin={1397.014925373134,-1516.417910447761,175,-191},target={1460.696517412935,-1532.338308457711,183,-193,304},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="1",tail="1616"}, -- r138-early-144
  {goal=1440,side=1,row=145,origin={1397.014925373134,-1516.417910447761,175,-191},target={1444.776119402985,-1548.258706467662,181,-195,312},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="1",tail="4466"}, -- r138-early-145
  {goal=1440,side=1,row=145,origin={1397.014925373134,-1516.417910447761,175,-191},target={1452.73631840796,-1540.298507462687,182,-194,310},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="1",tail="666"}, -- r138-early-146
  {goal=1440,side=1,row=145,origin={1397.014925373134,-1516.417910447761,175,-191},target={1452.73631840796,-1524.378109452736,182,-192,308},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="1",tail="161"}, -- r138-early-147
  {goal=1440,side=1,row=145,origin={1404.97512437811,-1516.417910447761,176,-191},target={1436.81592039801,-1540.298507462687,180,-194,310},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="",tail="446"}, -- r138-early-148
  {goal=1440,side=2,row=145,origin={1397.014925373134,-1516.417910447761,175,-191},target={1460.696517412935,-1540.298507462687,183,-194,306},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="1",tail="1666"}, -- r138-early-149
  {goal=1440,side=2,row=145,origin={1397.014925373134,-1516.417910447761,175,-191},target={1452.73631840796,-1548.258706467662,182,-195,314},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="1",tail="4666"}, -- r138-early-150
  {goal=1440,side=2,row=145,origin={1397.014925373134,-1516.417910447761,175,-191},target={1444.776119402985,-1540.298507462687,181,-194,310},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="1",tail="466"}, -- r138-early-151
  {goal=1440,side=2,row=145,origin={1397.014925373134,-1516.417910447761,175,-191},target={1452.73631840796,-1532.338308457711,182,-193,308},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="1",tail="166"}, -- r138-early-152
  {goal=1440,side=2,row=145,origin={1404.97512437811,-1516.417910447761,176,-191},target={1444.776119402985,-1524.378109452736,181,-192,310},bridge={176,-191,179,-191,14272,14202,2,4177784188},head="",tail="16"}, -- r138-early-153
  {goal=1440,side=1,row=148,origin={2606.965174129353,-784.0796019900498,327,-99},target={2583.084577114428,-728.3582089552239,324,-92,162},bridge={327,-98,325,-93,16863,16833,5,3898368533},head="3",tail="23"}, -- r138-early-154
  {goal=1440,side=2,row=148,origin={2606.965174129353,-784.0796019900498,327,-99},target={2583.084577114428,-736.318407960199,324,-93,164},bridge={327,-98,325,-93,16863,16833,5,3898368533},head="3",tail="2"}, -- r138-early-155
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins around two independently surveyed dry
-- Un’Goro–Silithus shelf crossings. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local reverseScopes={
            [244]={1449,1451,-6220.8955223880603,-481.592039800995,-6228.8557213930353,-465.67164179104498},
            [246]={1449,1451,-8266.6666666666661,-545.27363184079604,-8258.7064676616919,-505.47263681592},
        }
        local extends={
 [1449]={
  {goal=1451,side=1,row=244,origin={-6228.855721393035,-505.4726368159204,-783,-64},target={-6220.89552238806,-473.6318407960199,-782,-60,-64},bridge={-782,-61,-783,-59,2211,2326,6,516816721},head="533",tail="6"}, -- r141-shelf-001
  {goal=1451,side=1,row=244,origin={-6228.855721393035,-505.4726368159204,-783,-64},target={-6228.855721393035,-465.6716417910448,-783,-59,-60},bridge={-782,-61,-783,-59,2211,2326,6,516816721},head="533",tail=""}, -- r141-shelf-002
  {goal=1451,side=1,row=244,origin={-6220.89552238806,-497.5124378109453,-782,-63},target={-6220.89552238806,-473.6318407960199,-782,-60,-64},bridge={-782,-61,-783,-59,2211,2326,6,516816721},head="33",tail="6"}, -- r141-shelf-003
  {goal=1451,side=1,row=244,origin={-6228.855721393035,-489.5522388059701,-783,-62},target={-6220.89552238806,-473.6318407960199,-782,-60,-64},bridge={-782,-61,-783,-59,2211,2326,6,516816721},head="5",tail="6"}, -- r141-shelf-004
  {goal=1451,side=1,row=244,origin={-6220.89552238806,-497.5124378109453,-782,-63},target={-6228.855721393035,-465.6716417910448,-783,-59,-60},bridge={-782,-61,-783,-59,2211,2326,6,516816721},head="33",tail=""}, -- r141-shelf-005
  {goal=1451,side=2,row=244,origin={-6228.855721393035,-505.4726368159204,-783,-64},target={-6228.855721393035,-473.6318407960199,-783,-60,-64},bridge={-782,-61,-783,-59,2211,2326,6,516816721},head="533",tail="4"}, -- r141-shelf-013
  {goal=1451,side=2,row=244,origin={-6220.89552238806,-497.5124378109453,-782,-63},target={-6228.855721393035,-473.6318407960199,-783,-60,-64},bridge={-782,-61,-783,-59,2211,2326,6,516816721},head="33",tail="4"}, -- r141-shelf-014
  {goal=1451,side=2,row=244,origin={-6228.855721393035,-489.5522388059701,-783,-62},target={-6228.855721393035,-473.6318407960199,-783,-60,-64},bridge={-782,-61,-783,-59,2211,2326,6,516816721},head="5",tail="4"}, -- r141-shelf-015
  {goal=1451,side=1,row=246,origin={-8266.666666666666,-553.2338308457712,-1039,-70},target={-8250.746268656716,-505.4726368159204,-1037,-64,224},bridge={-1039,-69,-1038,-64,2228,2244,9,4284627940},head="3",tail="1"}, -- r141-shelf-019
  {goal=1451,side=1,row=246,origin={-8258.706467661692,-545.273631840796,-1038,-69},target={-8250.746268656716,-505.4726368159204,-1037,-64,224},bridge={-1039,-69,-1038,-64,2228,2244,9,4284627940},head="2",tail="1"}, -- r141-shelf-020
  {goal=1451,side=2,row=246,origin={-8258.706467661692,-545.273631840796,-1038,-69},target={-8258.706467661692,-505.4726368159204,-1038,-64,222},bridge={-1039,-69,-1038,-64,2228,2244,9,4284627940},head="2",tail=""}, -- r141-shelf-023
 },
 [1451]={
  {goal=1449,side=1,row=244,origin={-6220.89552238806,-473.6318407960199,-782,-60},target={-6220.89552238806,-505.4726368159204,-782,-64,-80},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="7",tail="444"}, -- r141-shelf-007
  {goal=1449,side=1,row=244,origin={-6220.89552238806,-473.6318407960199,-782,-60},target={-6228.855721393035,-497.5124378109453,-783,-63,-78},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="7",tail="48"}, -- r141-shelf-008
  {goal=1449,side=1,row=244,origin={-6228.855721393035,-465.6716417910448,-783,-59},target={-6220.89552238806,-505.4726368159204,-782,-64,-80},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="",tail="444"}, -- r141-shelf-009
  {goal=1449,side=1,row=244,origin={-6228.855721393035,-465.6716417910448,-783,-59},target={-6228.855721393035,-497.5124378109453,-783,-63,-78},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="",tail="48"}, -- r141-shelf-010
  {goal=1449,side=1,row=244,origin={-6220.89552238806,-473.6318407960199,-782,-60},target={-6220.89552238806,-489.5522388059701,-782,-62,-74},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="7",tail="4"}, -- r141-shelf-011
  {goal=1449,side=1,row=244,origin={-6228.855721393035,-465.6716417910448,-783,-59},target={-6220.89552238806,-489.5522388059701,-782,-62,-74},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="",tail="4"}, -- r141-shelf-012
  {goal=1449,side=2,row=244,origin={-6228.855721393035,-473.6318407960199,-783,-60},target={-6220.89552238806,-505.4726368159204,-782,-64,-80},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="3",tail="444"}, -- r141-shelf-016
  {goal=1449,side=2,row=244,origin={-6228.855721393035,-473.6318407960199,-783,-60},target={-6228.855721393035,-497.5124378109453,-783,-63,-78},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="3",tail="48"}, -- r141-shelf-017
  {goal=1449,side=2,row=244,origin={-6228.855721393035,-473.6318407960199,-783,-60},target={-6220.89552238806,-489.5522388059701,-782,-62,-74},bridge={-783,-59,-782,-61,2326,2211,6,2803514929},reverseScope=reverseScopes[244],head="3",tail="4"}, -- r141-shelf-018
  {goal=1449,side=1,row=246,origin={-8250.746268656716,-505.4726368159204,-1037,-64},target={-8266.666666666666,-545.273631840796,-1039,-69,214},bridge={-1038,-64,-1039,-69,2244,2228,9,2803659524},reverseScope=reverseScopes[246],head="2",tail=""}, -- r141-shelf-021
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins around previously surveyed Swamp/Redridge
-- and other positively verified zone approaches. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local reverseScopes={
            [144]={1424,1425,-210.94527363184079,-1930.3482587064677,-195.02487562189054,-1914.4278606965174},
            [190]={1435,1433,-9906.4676616915422,-3371.1442786069651,-9874.626865671642,-3379.1044776119402},
            [199]={1435,1433,-9922.3880597014922,-3371.1442786069651,-9874.626865671642,-3379.1044776119402},
            [131]={1443,2652,-2121.3930348258705,1229.8507462686568,-2137.313432835821,1198.0099502487562},
        }
        local extends={
 [1424]={
  {goal=1425,side=1,row=144,origin={-218.9054726368159,-1938.308457711443,-28,-244},target={-195.0248756218905,-1914.427860696517,-25,-241,264},bridge={-27,-243,-25,-241,14192,14226,5,3068073221},head="5",tail=""}, -- r143-crossroad-001
  {goal=1425,side=1,row=144,origin={-210.9452736318408,-1930.348258706468,-27,-243},target={-187.0646766169154,-1906.467661691542,-24,-240,264},bridge={-27,-243,-25,-241,14192,14226,5,3068073221},head="",tail="5"}, -- r143-crossroad-002
 },
 [1433]={
  {goal=1435,side=1,row=190,origin={-9874.626865671642,-3426.865671641791,-1241,-431},target={-9906.467661691542,-3371.144278606965,-1245,-424,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="333333",tail=""}, -- r143-crossroad-017
  {goal=1435,side=1,row=190,origin={-9882.587064676618,-3410.945273631841,-1242,-429},target={-9906.467661691542,-3363.18407960199,-1245,-423,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="5333",tail="3"}, -- r143-crossroad-018
  {goal=1435,side=1,row=190,origin={-9866.666666666666,-3418.905472636816,-1240,-430},target={-9906.467661691542,-3371.144278606965,-1245,-424,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="73333",tail=""}, -- r143-crossroad-019
  {goal=1435,side=1,row=190,origin={-9890.547263681592,-3402.985074626866,-1243,-428},target={-9906.467661691542,-3363.18407960199,-1245,-423,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="553",tail="3"}, -- r143-crossroad-020
  {goal=1435,side=1,row=190,origin={-9874.626865671642,-3402.985074626866,-1241,-428},target={-9906.467661691542,-3363.18407960199,-1245,-423,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="333",tail="3"}, -- r143-crossroad-021
  {goal=1435,side=1,row=190,origin={-9882.587064676618,-3395.024875621891,-1242,-427},target={-9906.467661691542,-3371.144278606965,-1245,-424,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="53",tail=""}, -- r143-crossroad-022
  {goal=1435,side=2,row=190,origin={-9882.587064676618,-3418.905472636816,-1242,-430},target={-9906.467661691542,-3363.18407960199,-1245,-423,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="35333",tail="3"}, -- r143-crossroad-030
  {goal=1435,side=2,row=190,origin={-9866.666666666666,-3426.865671641791,-1240,-431},target={-9906.467661691542,-3363.18407960199,-1245,-423,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="733333",tail="3"}, -- r143-crossroad-031
  {goal=1435,side=2,row=190,origin={-9874.626865671642,-3410.945273631841,-1241,-429},target={-9906.467661691542,-3371.144278606965,-1245,-424,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="3333",tail=""}, -- r143-crossroad-032
  {goal=1435,side=2,row=190,origin={-9890.547263681592,-3402.985074626866,-1243,-428},target={-9906.467661691542,-3371.144278606965,-1245,-424,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="553",tail=""}, -- r143-crossroad-033
  {goal=1435,side=2,row=190,origin={-9874.626865671642,-3395.024875621891,-1241,-427},target={-9906.467661691542,-3363.18407960199,-1245,-423,156},bridge={-1241,-425,-1245,-424,3441,3432,6,3666625827},reverseScope=reverseScopes[190],head="33",tail="3"}, -- r143-crossroad-034
  {goal=1435,side=1,row=199,origin={-9882.587064676618,-3395.024875621891,-1242,-427},target={-9914.427860696518,-3363.18407960199,-1246,-423,150},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="53",tail="453"}, -- r143-crossroad-044
  {goal=1435,side=1,row=199,origin={-9874.626865671642,-3387.064676616916,-1241,-426},target={-9938.308457711442,-3371.144278606965,-1249,-424,130},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="3",tail="8374"}, -- r143-crossroad-045
  {goal=1435,side=1,row=199,origin={-9882.587064676618,-3395.024875621891,-1242,-427},target={-9930.348258706468,-3363.18407960199,-1248,-423,136},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="53",tail="833"}, -- r143-crossroad-046
  {goal=1435,side=1,row=199,origin={-9882.587064676618,-3410.945273631841,-1242,-429},target={-9930.348258706468,-3379.10447761194,-1248,-425,138},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="5333",tail="8"}, -- r143-crossroad-047
  {goal=1435,side=1,row=199,origin={-9874.626865671642,-3418.905472636816,-1241,-430},target={-9922.388059701492,-3363.18407960199,-1247,-423,142},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="33333",tail="3"}, -- r143-crossroad-048
  {goal=1435,side=1,row=199,origin={-9874.626865671642,-3402.985074626866,-1241,-428},target={-9930.348258706468,-3371.144278606965,-1248,-424,136},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="333",tail="83"}, -- r143-crossroad-049
  {goal=1435,side=1,row=199,origin={-9882.587064676618,-3410.945273631841,-1242,-429},target={-9922.388059701492,-3363.18407960199,-1247,-423,142},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="5333",tail="3"}, -- r143-crossroad-050
  {goal=1435,side=1,row=199,origin={-9874.626865671642,-3402.985074626866,-1241,-428},target={-9914.427860696518,-3371.144278606965,-1246,-424,148},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="333",tail="45"}, -- r143-crossroad-051
  {goal=1435,side=1,row=199,origin={-9890.547263681592,-3402.985074626866,-1243,-428},target={-9930.348258706468,-3379.10447761194,-1248,-425,138},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="553",tail="8"}, -- r143-crossroad-052
  {goal=1435,side=2,row=199,origin={-9882.587064676618,-3410.945273631841,-1242,-429},target={-9922.388059701492,-3379.10447761194,-1247,-425,144},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="5333",tail="4"}, -- r143-crossroad-062
  {goal=1435,side=2,row=199,origin={-9882.587064676618,-3395.024875621891,-1242,-427},target={-9938.308457711442,-3363.18407960199,-1249,-423,132},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="53",tail="837"}, -- r143-crossroad-063
  {goal=1435,side=2,row=199,origin={-9874.626865671642,-3402.985074626866,-1241,-428},target={-9914.427860696518,-3363.18407960199,-1246,-423,150},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="333",tail="453"}, -- r143-crossroad-064
  {goal=1435,side=2,row=199,origin={-9874.626865671642,-3402.985074626866,-1241,-428},target={-9930.348258706468,-3363.18407960199,-1248,-423,136},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="333",tail="833"}, -- r143-crossroad-065
  {goal=1435,side=2,row=199,origin={-9874.626865671642,-3418.905472636816,-1241,-430},target={-9930.348258706468,-3379.10447761194,-1248,-425,138},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="33333",tail="8"}, -- r143-crossroad-066
  {goal=1435,side=2,row=199,origin={-9882.587064676618,-3418.905472636816,-1242,-430},target={-9922.388059701492,-3363.18407960199,-1247,-423,142},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="35333",tail="3"}, -- r143-crossroad-067
  {goal=1435,side=2,row=199,origin={-9866.666666666666,-3418.905472636816,-1240,-430},target={-9922.388059701492,-3363.18407960199,-1247,-423,142},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="73333",tail="3"}, -- r143-crossroad-068
  {goal=1435,side=2,row=199,origin={-9882.587064676618,-3395.024875621891,-1242,-427},target={-9930.348258706468,-3371.144278606965,-1248,-424,136},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="53",tail="83"}, -- r143-crossroad-069
  {goal=1435,side=2,row=199,origin={-9882.587064676618,-3395.024875621891,-1242,-427},target={-9914.427860696518,-3371.144278606965,-1246,-424,148},bridge={-1241,-425,-1247,-424,3441,3399,6,1756209204},reverseScope=reverseScopes[199],head="53",tail="45"}, -- r143-crossroad-070
 },
 [1435]={
  {goal=1433,side=1,row=190,origin={-9906.467661691542,-3363.18407960199,-1245,-423},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="4",tail="4848"}, -- r143-crossroad-011
  {goal=1433,side=1,row=190,origin={-9906.467661691542,-3363.18407960199,-1245,-423},target={-9874.626865671642,-3418.905472636816,-1241,-430,184},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="4",tail="44444"}, -- r143-crossroad-012
  {goal=1433,side=1,row=190,origin={-9906.467661691542,-3371.144278606965,-1245,-424},target={-9866.666666666666,-3426.865671641791,-1240,-431,184},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="",tail="444446"}, -- r143-crossroad-013
  {goal=1433,side=1,row=190,origin={-9906.467661691542,-3363.18407960199,-1245,-423},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="4",tail="484"}, -- r143-crossroad-014
  {goal=1433,side=1,row=190,origin={-9906.467661691542,-3363.18407960199,-1245,-423},target={-9890.547263681592,-3395.024875621891,-1243,-427,182},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="4",tail="482"}, -- r143-crossroad-015
  {goal=1433,side=1,row=190,origin={-9906.467661691542,-3371.144278606965,-1245,-424},target={-9874.626865671642,-3395.024875621891,-1241,-427,192},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="",tail="44"}, -- r143-crossroad-016
  {goal=1433,side=2,row=190,origin={-9906.467661691542,-3371.144278606965,-1245,-424},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="",tail="44484"}, -- r143-crossroad-023
  {goal=1433,side=2,row=190,origin={-9906.467661691542,-3363.18407960199,-1245,-423},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="4",tail="44446"}, -- r143-crossroad-024
  {goal=1433,side=2,row=190,origin={-9906.467661691542,-3363.18407960199,-1245,-423},target={-9874.626865671642,-3410.945273631841,-1241,-429,188},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="4",tail="4444"}, -- r143-crossroad-025
  {goal=1433,side=2,row=190,origin={-9906.467661691542,-3371.144278606965,-1245,-424},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="",tail="4848"}, -- r143-crossroad-026
  {goal=1433,side=2,row=190,origin={-9906.467661691542,-3363.18407960199,-1245,-423},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="4",tail="444444"}, -- r143-crossroad-027
  {goal=1433,side=2,row=190,origin={-9906.467661691542,-3363.18407960199,-1245,-423},target={-9882.587064676618,-3395.024875621891,-1242,-427,186},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="4",tail="48"}, -- r143-crossroad-028
  {goal=1433,side=2,row=190,origin={-9906.467661691542,-3371.144278606965,-1245,-424},target={-9874.626865671642,-3387.064676616916,-1241,-426,190},bridge={-1245,-424,-1241,-425,3432,3441,6,61941203},head="",tail="4"}, -- r143-crossroad-029
  {goal=1433,side=1,row=199,origin={-9914.427860696518,-3371.144278606965,-1246,-424},target={-9890.547263681592,-3395.024875621891,-1243,-427,182},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="83",tail="482"}, -- r143-crossroad-035
  {goal=1433,side=1,row=199,origin={-9938.308457711442,-3379.10447761194,-1249,-425},target={-9874.626865671642,-3379.10447761194,-1241,-425,188},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="33645",tail=""}, -- r143-crossroad-036
  {goal=1433,side=1,row=199,origin={-9914.427860696518,-3371.144278606965,-1246,-424},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="83",tail="484"}, -- r143-crossroad-037
  {goal=1433,side=1,row=199,origin={-9938.308457711442,-3363.18407960199,-1249,-423},target={-9874.626865671642,-3395.024875621891,-1241,-427,192},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="645",tail="44"}, -- r143-crossroad-038
  {goal=1433,side=1,row=199,origin={-9922.388059701492,-3379.10447761194,-1247,-425},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="3",tail="4848"}, -- r143-crossroad-039
  {goal=1433,side=1,row=199,origin={-9922.388059701492,-3363.18407960199,-1247,-423},target={-9890.547263681592,-3410.945273631841,-1243,-429,182},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="4",tail="4848"}, -- r143-crossroad-040
  {goal=1433,side=1,row=199,origin={-9930.348258706468,-3371.144278606965,-1248,-424},target={-9890.547263681592,-3395.024875621891,-1243,-427,182},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="45",tail="482"}, -- r143-crossroad-041
  {goal=1433,side=1,row=199,origin={-9930.348258706468,-3371.144278606965,-1248,-424},target={-9882.587064676618,-3402.985074626866,-1242,-428,186},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="45",tail="484"}, -- r143-crossroad-042
  {goal=1433,side=1,row=199,origin={-9922.388059701492,-3379.10447761194,-1247,-425},target={-9874.626865671642,-3418.905472636816,-1241,-430,184},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="3",tail="44444"}, -- r143-crossroad-043
  {goal=1433,side=2,row=199,origin={-9922.388059701492,-3371.144278606965,-1247,-424},target={-9874.626865671642,-3426.865671641791,-1241,-431,180},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="",tail="444444"}, -- r143-crossroad-053
  {goal=1433,side=2,row=199,origin={-9930.348258706468,-3363.18407960199,-1248,-423},target={-9874.626865671642,-3395.024875621891,-1241,-427,192},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="445",tail="44"}, -- r143-crossroad-054
  {goal=1433,side=2,row=199,origin={-9930.348258706468,-3379.10447761194,-1248,-425},target={-9874.626865671642,-3410.945273631841,-1241,-429,188},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="5",tail="4444"}, -- r143-crossroad-055
  {goal=1433,side=2,row=199,origin={-9922.388059701492,-3371.144278606965,-1247,-424},target={-9882.587064676618,-3418.905472636816,-1242,-430,182},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="",tail="44484"}, -- r143-crossroad-056
  {goal=1433,side=2,row=199,origin={-9922.388059701492,-3371.144278606965,-1247,-424},target={-9866.666666666666,-3418.905472636816,-1240,-430,188},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="",tail="44446"}, -- r143-crossroad-057
  {goal=1433,side=2,row=199,origin={-9914.427860696518,-3363.18407960199,-1246,-423},target={-9874.626865671642,-3395.024875621891,-1241,-427,192},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="483",tail="44"}, -- r143-crossroad-058
  {goal=1433,side=2,row=199,origin={-9914.427860696518,-3371.144278606965,-1246,-424},target={-9890.547263681592,-3402.985074626866,-1243,-428,182},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="83",tail="488"}, -- r143-crossroad-059
  {goal=1433,side=2,row=199,origin={-9946.268656716418,-3379.10447761194,-1250,-425},target={-9874.626865671642,-3379.10447761194,-1241,-425,188},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="53645",tail=""}, -- r143-crossroad-060
  {goal=1433,side=2,row=199,origin={-9930.348258706468,-3371.144278606965,-1248,-424},target={-9890.547263681592,-3402.985074626866,-1243,-428,182},bridge={-1247,-424,-1241,-425,3399,3441,6,1909139724},head="45",tail="488"}, -- r143-crossroad-061
 },
 [1443]={
  {goal=2652,side=1,row=131,origin={-2121.39303482587,1229.850746268657,-267,154},target={-2161.194029850746,1182.089552238806,-272,148,158},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="",tail="288"}, -- r143-crossroad-003
  {goal=2652,side=1,row=131,origin={-2121.39303482587,1229.850746268657,-267,154},target={-2153.233830845771,1190.049751243781,-271,149,156},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="",tail="28"}, -- r143-crossroad-004
  {goal=2652,side=1,row=131,origin={-2113.432835820895,1229.850746268657,-266,154},target={-2145.273631840796,1198.009950248756,-270,150,158},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="2",tail="2"}, -- r143-crossroad-005
  {goal=2652,side=1,row=131,origin={-2121.39303482587,1229.850746268657,-267,154},target={-2137.313432835821,1190.049751243781,-269,149,160},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="",tail="4"}, -- r143-crossroad-006
  {goal=2652,side=2,row=131,origin={-2121.39303482587,1229.850746268657,-267,154},target={-2145.273631840796,1198.009950248756,-270,150,158},bridge={-267,154,-269,150,10516,10418,13,4216073283},head="",tail="2"}, -- r143-crossroad-010
 },
 [2652]={
  {goal=1443,side=1,row=131,origin={-2161.194029850746,1190.049751243781,-272,149},target={-2121.39303482587,1229.850746268657,-267,154,142},bridge={-269,150,-267,154,10418,10516,13,478828931},reverseScope=reverseScopes[131],head="511",tail=""}, -- r143-crossroad-007
  {goal=1443,side=1,row=131,origin={-2153.233830845771,1198.009950248756,-271,150},target={-2121.39303482587,1229.850746268657,-267,154,142},bridge={-269,150,-267,154,10418,10516,13,478828931},reverseScope=reverseScopes[131],head="11",tail=""}, -- r143-crossroad-008
  {goal=1443,side=1,row=131,origin={-2137.313432835821,1198.009950248756,-269,150},target={-2113.432835820895,1229.850746268657,-266,154,144},bridge={-269,150,-267,154,10418,10516,13,478828931},reverseScope=reverseScopes[131],head="",tail="1"}, -- r143-crossroad-009
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins near independently surveyed highland and forest
-- passages within Felwood, Moonglade, Winterspring, Feralas,
-- Desolace, and the Hinterlands. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1425]={
  {goal=1425,side=1,row=142,origin={-465.6716417910448,-3172.139303482587,-59,-399},target={-449.7512437810946,-3227.860696517413,-57,-406,318},bridge={-59,-398,-58,-404,13830,13839,7,229020119},head="3",tail="46"}, -- r145-highland-001
  {goal=1425,side=1,row=142,origin={-465.6716417910448,-3172.139303482587,-59,-399},target={-457.7114427860697,-3219.900497512438,-58,-405,320},bridge={-59,-398,-58,-404,13830,13839,7,229020119},head="3",tail="4"}, -- r145-highland-002
  {goal=1425,side=2,row=142,origin={-465.6716417910448,-3172.139303482587,-59,-399},target={-457.7114427860697,-3227.860696517413,-58,-406,322},bridge={-59,-398,-58,-404,13830,13839,7,229020119},head="3",tail="44"}, -- r145-highland-003
  {goal=1425,side=2,row=142,origin={-465.6716417910448,-3172.139303482587,-59,-399},target={-449.7512437810946,-3219.900497512438,-57,-405,318},bridge={-59,-398,-58,-404,13830,13839,7,229020119},head="3",tail="6"}, -- r145-highland-004
  {goal=1425,side=2,row=142,origin={-465.6716417910448,-3172.139303482587,-59,-399},target={-457.7114427860697,-3211.940298507463,-58,-404,318},bridge={-59,-398,-58,-404,13830,13839,7,229020119},head="3",tail=""}, -- r145-highland-005
  {goal=1425,side=1,row=143,origin={-330.3482587064677,-3713.432835820895,-42,-467},target={-314.4278606965174,-3681.592039800995,-40,-463,334},bridge={-43,-467,-44,-465,14014,13986,3,544457262},head="2",tail="5115"}, -- r145-highland-006
  {goal=1425,side=1,row=143,origin={-330.3482587064677,-3713.432835820895,-42,-467},target={-322.3880597014925,-3689.55223880597,-41,-464,336},bridge={-43,-467,-44,-465,14014,13986,3,544457262},head="2",tail="511"}, -- r145-highland-007
  {goal=1425,side=1,row=143,origin={-330.3482587064677,-3713.432835820895,-42,-467},target={-346.2686567164179,-3673.63184079602,-44,-462,328},bridge={-43,-467,-44,-465,14014,13986,3,544457262},head="2",tail="333"}, -- r145-highland-008
  {goal=1425,side=2,row=143,origin={-330.3482587064677,-3713.432835820895,-42,-467},target={-314.4278606965174,-3689.55223880597,-40,-464,334},bridge={-43,-467,-44,-465,14014,13986,3,544457262},head="2",tail="5111"}, -- r145-highland-009
  {goal=1425,side=2,row=143,origin={-330.3482587064677,-3713.432835820895,-42,-467},target={-322.3880597014925,-3681.592039800995,-41,-463,334},bridge={-43,-467,-44,-465,14014,13986,3,544457262},head="2",tail="515"}, -- r145-highland-010
  {goal=1425,side=2,row=143,origin={-330.3482587064677,-3713.432835820895,-42,-467},target={-330.3482587064677,-3689.55223880597,-42,-464,334},bridge={-43,-467,-44,-465,14014,13986,3,544457262},head="2",tail="51"}, -- r145-highland-011
  {goal=1425,side=1,row=145,origin={-131.3432835820896,-1946.268656716418,-17,-245},target={-75.62189054726369,-1978.109452736318,-10,-249,302},bridge={-16,-245,-11,-248,14293,14380,9,3119968101},head="1",tail="6"}, -- r145-highland-012
  {goal=1425,side=1,row=145,origin={-131.3432835820896,-1946.268656716418,-17,-245},target={-83.58208955223881,-1970.149253731343,-11,-248,300},bridge={-16,-245,-11,-248,14293,14380,9,3119968101},head="1",tail=""}, -- r145-highland-013
  {goal=1425,side=2,row=145,origin={-131.3432835820896,-1946.268656716418,-17,-245},target={-75.62189054726369,-1970.149253731343,-10,-248,298},bridge={-16,-245,-11,-248,14293,14380,9,3119968101},head="1",tail="1"}, -- r145-highland-014
  {goal=1425,side=1,row=146,origin={11.94029850746269,-2208.955223880597,1,-278},target={-19.90049751243781,-2256.716417910448,-3,-284,162},bridge={0,-279,-3,-282,14486,14462,9,1398257499},head="8",tail="44"}, -- r145-highland-015
  {goal=1425,side=1,row=146,origin={3.980099502487562,-2216.915422885572,0,-279},target={-19.90049751243781,-2256.716417910448,-3,-284,162},bridge={0,-279,-3,-282,14486,14462,9,1398257499},head="",tail="44"}, -- r145-highland-016
  {goal=1425,side=1,row=146,origin={11.94029850746269,-2208.955223880597,1,-278},target={-19.90049751243781,-2240.796019900497,-3,-282,160},bridge={0,-279,-3,-282,14486,14462,9,1398257499},head="8",tail=""}, -- r145-highland-017
  {goal=1425,side=2,row=146,origin={11.94029850746269,-2208.955223880597,1,-278},target={-19.90049751243781,-2248.756218905473,-3,-283,162},bridge={0,-279,-3,-282,14486,14462,9,1398257499},head="8",tail="4"}, -- r145-highland-018
  {goal=1425,side=2,row=146,origin={3.980099502487562,-2216.915422885572,0,-279},target={-19.90049751243781,-2248.756218905473,-3,-283,162},bridge={0,-279,-3,-282,14486,14462,9,1398257499},head="",tail="4"}, -- r145-highland-019
  {goal=1425,side=1,row=147,origin={394.0298507462687,-2702.487562189055,49,-340},target={441.7910447761194,-2686.567164179105,55,-338,186},bridge={50,-339,55,-340,15066,15153,11,1166560329},head="5",tail="33"}, -- r145-highland-020
  {goal=1425,side=1,row=147,origin={401.9900497512438,-2694.52736318408,50,-339},target={441.7910447761194,-2686.567164179105,55,-338,186},bridge={50,-339,55,-340,15066,15153,11,1166560329},head="",tail="33"}, -- r145-highland-021
  {goal=1425,side=1,row=147,origin={394.0298507462687,-2702.487562189055,49,-340},target={441.7910447761194,-2702.487562189055,55,-340,186},bridge={50,-339,55,-340,15066,15153,11,1166560329},head="5",tail=""}, -- r145-highland-022
  {goal=1425,side=2,row=147,origin={394.0298507462687,-2702.487562189055,49,-340},target={441.7910447761194,-2694.52736318408,55,-339,186},bridge={50,-339,55,-340,15066,15153,11,1166560329},head="5",tail="3"}, -- r145-highland-023
  {goal=1425,side=2,row=147,origin={401.9900497512438,-2694.52736318408,50,-339},target={441.7910447761194,-2694.52736318408,55,-339,186},bridge={50,-339,55,-340,15066,15153,11,1166560329},head="",tail="3"}, -- r145-highland-024
  {goal=1425,side=1,row=148,origin={473.6318407960199,-2208.955223880597,59,-278},target={449.7512437810946,-2232.835820895522,56,-281,266},bridge={59,-279,58,-283,15230,15185,3,2489141804},head="4",tail="273"}, -- r145-highland-025
  {goal=1425,side=1,row=148,origin={473.6318407960199,-2208.955223880597,59,-278},target={449.7512437810946,-2256.716417910448,56,-284,278},bridge={59,-279,58,-283,15230,15185,3,2489141804},head="4",tail="28"}, -- r145-highland-026
  {goal=1425,side=1,row=148,origin={473.6318407960199,-2208.955223880597,59,-278},target={457.7114427860697,-2264.676616915423,57,-285,280},bridge={59,-279,58,-283,15230,15185,3,2489141804},head="4",tail="84"}, -- r145-highland-027
  {goal=1425,side=2,row=148,origin={473.6318407960199,-2208.955223880597,59,-278},target={449.7512437810946,-2240.796019900497,56,-282,270},bridge={59,-279,58,-283,15230,15185,3,2489141804},head="4",tail="27"}, -- r145-highland-028
  {goal=1425,side=2,row=148,origin={473.6318407960199,-2216.915422885572,59,-279},target={449.7512437810946,-2256.716417910448,56,-284,278},bridge={59,-279,58,-283,15230,15185,3,2489141804},head="",tail="28"}, -- r145-highland-029
  {goal=1425,side=2,row=148,origin={473.6318407960199,-2216.915422885572,59,-279},target={457.7114427860697,-2264.676616915423,57,-285,280},bridge={59,-279,58,-283,15230,15185,3,2489141804},head="",tail="84"}, -- r145-highland-030
  {goal=1425,side=1,row=149,origin={473.6318407960199,-2216.915422885572,59,-279},target={441.7910447761194,-2169.154228855722,55,-273,270},bridge={59,-278,57,-272,15230,15155,6,2468340014},head="3",tail="28"}, -- r145-highland-031
  {goal=1425,side=1,row=149,origin={473.6318407960199,-2216.915422885572,59,-279},target={465.6716417910448,-2161.194029850746,58,-272,268},bridge={59,-278,57,-272,15230,15155,6,2468340014},head="3",tail="1"}, -- r145-highland-032
  {goal=1425,side=1,row=149,origin={473.6318407960199,-2216.915422885572,59,-279},target={449.7512437810946,-2161.194029850746,56,-272,272},bridge={59,-278,57,-272,15230,15155,6,2468340014},head="3",tail="2"}, -- r145-highland-033
  {goal=1425,side=2,row=149,origin={473.6318407960199,-2208.955223880597,59,-278},target={441.7910447761194,-2169.154228855722,55,-273,270},bridge={59,-278,57,-272,15230,15155,6,2468340014},head="",tail="28"}, -- r145-highland-034
  {goal=1425,side=2,row=149,origin={473.6318407960199,-2208.955223880597,59,-278},target={465.6716417910448,-2161.194029850746,58,-272,268},bridge={59,-278,57,-272,15230,15155,6,2468340014},head="",tail="1"}, -- r145-highland-035
  {goal=1425,side=2,row=149,origin={473.6318407960199,-2208.955223880597,59,-278},target={449.7512437810946,-2161.194029850746,56,-272,272},bridge={59,-278,57,-272,15230,15155,6,2468340014},head="",tail="2"}, -- r145-highland-036
  {goal=1425,side=1,row=150,origin={545.273631840796,-3092.537313432836,68,-389},target={489.5522388059701,-3124.378109452736,61,-393,198},bridge={67,-389,65,-392,15302,15196,13,3126659878},head="2",tail="2228"}, -- r145-highland-037
  {goal=1425,side=1,row=150,origin={545.273631840796,-3092.537313432836,68,-389},target={497.5124378109453,-3108.457711442786,62,-391,194},bridge={67,-389,65,-392,15302,15196,13,3126659878},head="2",tail="227"}, -- r145-highland-038
  {goal=1425,side=1,row=150,origin={545.273631840796,-3092.537313432836,68,-389},target={505.4726368159204,-3116.417910447761,63,-392,198},bridge={67,-389,65,-392,15302,15196,13,3126659878},head="2",tail="22"}, -- r145-highland-039
  {goal=1425,side=2,row=150,origin={537.3134328358209,-3092.537313432836,67,-389},target={489.5522388059701,-3124.378109452736,61,-393,198},bridge={67,-389,65,-392,15302,15196,13,3126659878},head="",tail="2228"}, -- r145-highland-040
  {goal=1425,side=2,row=150,origin={545.273631840796,-3092.537313432836,68,-389},target={497.5124378109453,-3116.417910447761,62,-392,196},bridge={67,-389,65,-392,15302,15196,13,3126659878},head="2",tail="222"}, -- r145-highland-041
  {goal=1425,side=2,row=150,origin={545.273631840796,-3092.537313432836,68,-389},target={505.4726368159204,-3108.457711442786,63,-391,196},bridge={67,-389,65,-392,15302,15196,13,3126659878},head="2",tail="27"}, -- r145-highland-042
  {goal=1425,side=1,row=151,origin={640.7960199004975,-4413.930348258707,80,-555},target={664.6766169154229,-4445.771144278607,83,-559,308},bridge={80,-556,82,-559,15563,15476,11,382042088},head="4",tail="1"}, -- r145-highland-043
  {goal=1425,side=2,row=151,origin={640.7960199004975,-4413.930348258707,80,-555},target={656.7164179104478,-4445.771144278607,82,-559,310},bridge={80,-556,82,-559,15563,15476,11,382042088},head="4",tail=""}, -- r145-highland-044
  {goal=1425,side=1,row=152,origin={768.1592039800995,-3339.303482587065,96,-420},target={831.8407960199005,-3267.661691542289,104,-411,296},bridge={96,-420,99,-413,15802,15751,9,1761574731},head="",tail="15511"}, -- r145-highland-045
  {goal=1425,side=1,row=152,origin={768.1592039800995,-3347.26368159204,96,-421},target={807.9601990049752,-3251.741293532338,101,-409,290},bridge={96,-420,99,-413,15802,15751,9,1761574731},head="3",tail="3535"}, -- r145-highland-046
  {goal=1425,side=1,row=152,origin={768.1592039800995,-3339.303482587065,96,-420},target={823.8805970149253,-3251.741293532338,103,-409,294},bridge={96,-420,99,-413,15802,15751,9,1761574731},head="",tail="5555"}, -- r145-highland-047
  {goal=1425,side=2,row=152,origin={768.1592039800995,-3347.26368159204,96,-421},target={823.8805970149253,-3267.661691542289,103,-411,294},bridge={96,-420,99,-413,15802,15751,9,1761574731},head="3",tail="1551"}, -- r145-highland-048
  {goal=1425,side=2,row=152,origin={768.1592039800995,-3339.303482587065,96,-420},target={831.8407960199005,-3259.701492537314,104,-410,294},bridge={96,-420,99,-413,15802,15751,9,1761574731},head="",tail="15515"}, -- r145-highland-049
  {goal=1425,side=2,row=152,origin={768.1592039800995,-3339.303482587065,96,-420},target={815.9203980099503,-3243.781094527363,102,-408,292},bridge={96,-420,99,-413,15802,15751,9,1761574731},head="",tail="35355"}, -- r145-highland-050
 },
 [1443]={
  {goal=1443,side=1,row=127,origin={-2216.915422885572,2535.323383084577,-279,318},target={-2264.676616915423,2543.283582089553,-285,319,30},bridge={-279,318,-280,321,10424,5422,8,992477633},head="",tail="22828"}, -- r145-highland-051
  {goal=1443,side=1,row=127,origin={-2216.915422885572,2535.323383084577,-279,318},target={-2208.955223880597,2599.004975124378,-278,326,26},bridge={-279,318,-280,321,10424,5422,8,992477633},head="",tail="55333"}, -- r145-highland-052
  {goal=1443,side=1,row=127,origin={-2216.915422885572,2535.323383084577,-279,318},target={-2256.716417910448,2551.243781094528,-284,320,26},bridge={-279,318,-280,321,10424,5422,8,992477633},head="",tail="2282"}, -- r145-highland-053
  {goal=1443,side=2,row=127,origin={-2216.915422885572,2535.323383084577,-279,318},target={-2264.676616915423,2551.243781094528,-285,320,30},bridge={-279,318,-280,321,10424,5422,8,992477633},head="",tail="22822"}, -- r145-highland-054
  {goal=1443,side=2,row=127,origin={-2216.915422885572,2535.323383084577,-279,318},target={-2208.955223880597,2591.044776119403,-278,325,26},bridge={-279,318,-280,321,10424,5422,8,992477633},head="",tail="5533"}, -- r145-highland-055
  {goal=1443,side=2,row=127,origin={-2216.915422885572,2535.323383084577,-279,318},target={-2256.716417910448,2543.283582089553,-284,319,26},bridge={-279,318,-280,321,10424,5422,8,992477633},head="",tail="2288"}, -- r145-highland-056
  {goal=1443,side=1,row=130,origin={-2169.154228855722,2933.333333333333,-273,368},target={-2224.875621890547,2949.253731343284,-280,370,214},bridge={-273,369,-276,368,10480,9817,3,1096823826},head="3",tail="2772"}, -- r145-highland-063
  {goal=1443,side=1,row=130,origin={-2169.154228855722,2933.333333333333,-273,368},target={-2208.955223880597,2965.174129353234,-278,372,214},bridge={-273,369,-276,368,10480,9817,3,1096823826},head="3",tail="3377"}, -- r145-highland-064
  {goal=1443,side=1,row=130,origin={-2169.154228855722,2941.293532338309,-273,369},target={-2224.875621890547,2965.174129353234,-280,372,210},bridge={-273,369,-276,368,10480,9817,3,1096823826},head="",tail="7777"}, -- r145-highland-065
  {goal=1443,side=2,row=130,origin={-2169.154228855722,2941.293532338309,-273,369},target={-2208.955223880597,2973.134328358209,-278,373,212},bridge={-273,369,-276,368,10480,9817,3,1096823826},head="",tail="33377"}, -- r145-highland-066
  {goal=1443,side=2,row=130,origin={-2169.154228855722,2933.333333333333,-273,368},target={-2193.034825870647,2973.134328358209,-276,373,212},bridge={-273,369,-276,368,10480,9817,3,1096823826},head="3",tail="33333"}, -- r145-highland-067
  {goal=1443,side=2,row=130,origin={-2169.154228855722,2933.333333333333,-273,368},target={-2200.995024875622,2965.174129353234,-277,372,214},bridge={-273,369,-276,368,10480,9817,3,1096823826},head="3",tail="3337"}, -- r145-highland-068
  {goal=1443,side=1,row=133,origin={-2065.671641791045,2240.796019900497,-260,281},target={-2073.63184079602,2208.955223880597,-261,277,118},bridge={-261,281,-261,278,10564,10577,2,2315870980},head="2",tail="4"}, -- r145-highland-069
  {goal=1443,side=2,row=133,origin={-2065.671641791045,2240.796019900497,-260,281},target={-2073.63184079602,2216.915422885572,-261,278,118},bridge={-261,281,-261,278,10564,10577,2,2315870980},head="2",tail=""}, -- r145-highland-070
  {goal=1443,side=1,row=134,origin={-1763.18407960199,2017.910447761194,-222,253},target={-1810.945273631841,2009.950248756219,-228,252,60},bridge={-222,253,-223,252,10763,5422,5,2774080678},head="",tail="82227"}, -- r145-highland-071
  {goal=1443,side=1,row=134,origin={-1755.223880597015,2017.910447761194,-221,253},target={-1787.064676616915,1978.109452736318,-225,248,62},bridge={-222,253,-223,252,10763,5422,5,2774080678},head="2",tail="4488"}, -- r145-highland-072
  {goal=1443,side=1,row=134,origin={-1763.18407960199,2017.910447761194,-222,253},target={-1810.945273631841,1994.029850746269,-228,250,60},bridge={-222,253,-223,252,10763,5422,5,2774080678},head="",tail="82228"}, -- r145-highland-073
  {goal=1443,side=2,row=134,origin={-1755.223880597015,2017.910447761194,-221,253},target={-1802.985074626866,2009.950248756219,-227,252,62},bridge={-222,253,-223,252,10763,5422,5,2774080678},head="2",tail="8227"}, -- r145-highland-074
  {goal=1443,side=2,row=134,origin={-1763.18407960199,2017.910447761194,-222,253},target={-1787.064676616915,1970.149253731343,-225,247,62},bridge={-222,253,-223,252,10763,5422,5,2774080678},head="",tail="44488"}, -- r145-highland-075
  {goal=1443,side=2,row=134,origin={-1755.223880597015,2017.910447761194,-221,253},target={-1802.985074626866,1994.029850746269,-227,250,62},bridge={-222,253,-223,252,10763,5422,5,2774080678},head="2",tail="8228"}, -- r145-highland-076
  {goal=1443,side=1,row=135,origin={-1707.462686567164,2702.487562189055,-215,339},target={-1707.462686567164,2614.925373134328,-215,328,116},bridge={-215,339,-217,333,10794,5422,15,3010014984},head="",tail="64446"}, -- r145-highland-077
  {goal=1443,side=1,row=135,origin={-1707.462686567164,2702.487562189055,-215,339},target={-1723.383084577114,2630.845771144279,-217,330,108},bridge={-215,339,-217,333,10794,5422,15,3010014984},head="",tail="64447"}, -- r145-highland-078
  {goal=1443,side=1,row=135,origin={-1707.462686567164,2710.44776119403,-215,340},target={-1715.422885572139,2622.885572139303,-216,329,112},bridge={-215,339,-217,333,10794,5422,15,3010014984},head="4",tail="6444"}, -- r145-highland-079
  {goal=1443,side=2,row=135,origin={-1707.462686567164,2702.487562189055,-215,339},target={-1715.422885572139,2614.925373134328,-216,328,112},bridge={-215,339,-217,333,10794,5422,15,3010014984},head="",tail="64444"}, -- r145-highland-080
  {goal=1443,side=2,row=135,origin={-1707.462686567164,2702.487562189055,-215,339},target={-1707.462686567164,2606.965174129353,-215,327,116},bridge={-215,339,-217,333,10794,5422,15,3010014984},head="",tail="644446"}, -- r145-highland-081
  {goal=1443,side=2,row=135,origin={-1707.462686567164,2710.44776119403,-215,340},target={-1723.383084577114,2630.845771144279,-217,330,108},bridge={-215,339,-217,333,10794,5422,15,3010014984},head="4",tail="64447"}, -- r145-highland-082
  {goal=1443,side=1,row=137,origin={-2200.995024875622,2790.049751243781,-277,350},target={-2137.313432835821,2805.970149253732,-269,352,160},bridge={-278,350,-269,351,10409,9817,15,3660648326},head="2",tail="3"}, -- r145-highland-083
  {goal=1443,side=1,row=137,origin={-2216.915422885572,2790.049751243781,-279,350},target={-2137.313432835821,2805.970149253732,-269,352,160},bridge={-278,350,-269,351,10409,9817,15,3660648326},head="1",tail="3"}, -- r145-highland-084
  {goal=1443,side=2,row=137,origin={-2200.995024875622,2790.049751243781,-277,350},target={-2137.313432835821,2798.009950248756,-269,351,158},bridge={-278,350,-269,351,10409,9817,15,3660648326},head="2",tail=""}, -- r145-highland-085
  {goal=1443,side=2,row=137,origin={-2216.915422885572,2790.049751243781,-279,350},target={-2137.313432835821,2798.009950248756,-269,351,158},bridge={-278,350,-269,351,10409,9817,15,3660648326},head="1",tail=""}, -- r145-highland-086
  {goal=1443,side=1,row=138,origin={-2057.71144278607,2726.36815920398,-259,342},target={-2073.63184079602,2774.129353233831,-261,348,116},bridge={-260,343,-261,346,10553,10565,3,501541346},head="7",tail="33"}, -- r145-highland-087
  {goal=1443,side=1,row=138,origin={-2057.71144278607,2726.36815920398,-259,342},target={-2057.71144278607,2758.208955223881,-259,346,120},bridge={-260,343,-261,346,10553,10565,3,501541346},head="7",tail="11"}, -- r145-highland-088
  {goal=1443,side=1,row=138,origin={-2065.671641791045,2734.328358208955,-260,343},target={-2073.63184079602,2774.129353233831,-261,348,116},bridge={-260,343,-261,346,10553,10565,3,501541346},head="",tail="33"}, -- r145-highland-089
  {goal=1443,side=2,row=138,origin={-2065.671641791045,2726.36815920398,-260,342},target={-2073.63184079602,2774.129353233831,-261,348,116},bridge={-260,343,-261,346,10553,10565,3,501541346},head="3",tail="33"}, -- r145-highland-090
  {goal=1443,side=2,row=138,origin={-2065.671641791045,2726.36815920398,-260,342},target={-2057.71144278607,2758.208955223881,-259,346,120},bridge={-260,343,-261,346,10553,10565,3,501541346},head="3",tail="11"}, -- r145-highland-091
  {goal=1443,side=2,row=138,origin={-2057.71144278607,2726.36815920398,-259,342},target={-2073.63184079602,2758.208955223881,-261,346,116},bridge={-260,343,-261,346,10553,10565,3,501541346},head="7",tail=""}, -- r145-highland-092
  {goal=1443,side=1,row=139,origin={-2057.71144278607,2726.36815920398,-259,342},target={-2073.63184079602,2686.567164179105,-261,337,62},bridge={-260,343,-265,338,10553,5422,14,256773696},head="7",tail="6111"}, -- r145-highland-093
  {goal=1443,side=1,row=139,origin={-2065.671641791045,2734.328358208955,-260,343},target={-2065.671641791045,2678.60696517413,-260,336,62},bridge={-260,343,-265,338,10553,5422,14,256773696},head="",tail="61116"}, -- r145-highland-094
  {goal=1443,side=1,row=139,origin={-2065.671641791045,2734.328358208955,-260,343},target={-2057.71144278607,2686.567164179105,-259,337,62},bridge={-260,343,-265,338,10553,5422,14,256773696},head="",tail="611111"}, -- r145-highland-095
  {goal=1443,side=2,row=139,origin={-2065.671641791045,2726.36815920398,-260,342},target={-2073.63184079602,2678.60696517413,-261,336,62},bridge={-260,343,-265,338,10553,5422,14,256773696},head="3",tail="6116"}, -- r145-highland-096
  {goal=1443,side=2,row=139,origin={-2065.671641791045,2726.36815920398,-260,342},target={-2065.671641791045,2686.567164179105,-260,337,62},bridge={-260,343,-265,338,10553,5422,14,256773696},head="3",tail="61111"}, -- r145-highland-097
  {goal=1443,side=2,row=139,origin={-2065.671641791045,2734.328358208955,-260,343},target={-2057.71144278607,2678.60696517413,-259,336,62},bridge={-260,343,-265,338,10553,5422,14,256773696},head="",tail="611116"}, -- r145-highland-098
  {goal=1443,side=1,row=140,origin={-1962.189054726368,2137.313432835821,-247,268},target={-1930.348258706468,2185.074626865672,-243,274,60},bridge={-244,268,-242,272,10654,5422,11,2940215960},head="111",tail="332"}, -- r145-highland-099
  {goal=1443,side=1,row=140,origin={-1962.189054726368,2137.313432835821,-247,268},target={-1922.388059701493,2193.034825870647,-242,275,60},bridge={-244,268,-242,272,10654,5422,11,2940215960},head="111",tail="333"}, -- r145-highland-100
  {goal=1443,side=1,row=140,origin={-1938.308457711443,2137.313432835821,-244,268},target={-1954.228855721393,2185.074626865672,-246,274,54},bridge={-244,268,-242,272,10654,5422,11,2940215960},head="",tail="332222"}, -- r145-highland-101
  {goal=1443,side=2,row=140,origin={-1954.228855721393,2137.313432835821,-246,268},target={-1938.308457711443,2185.074626865672,-244,274,58},bridge={-244,268,-242,272,10654,5422,11,2940215960},head="11",tail="3322"}, -- r145-highland-102
  {goal=1443,side=2,row=140,origin={-1954.228855721393,2137.313432835821,-246,268},target={-1930.348258706468,2193.034825870647,-243,275,58},bridge={-244,268,-242,272,10654,5422,11,2940215960},head="11",tail="3323"}, -- r145-highland-103
  {goal=1443,side=2,row=140,origin={-1954.228855721393,2137.313432835821,-246,268},target={-1922.388059701493,2200.995024875622,-242,276,56},bridge={-244,268,-242,272,10654,5422,11,2940215960},head="11",tail="3333"}, -- r145-highland-104
 },
 [1444]={
  {goal=1444,side=1,row=128,origin={-3275.621890547264,1524.378109452736,-412,191},target={-3315.422885572139,1484.577114427861,-417,186,262},bridge={-412,190,-415,190,9124,8946,2,1546061917},head="4",tail="8448"}, -- r145-highland-057
  {goal=1444,side=1,row=128,origin={-3275.621890547264,1516.417910447761,-412,190},target={-3323.383084577114,1476.616915422886,-418,185,264},bridge={-412,190,-415,190,9124,8946,2,1546061917},head="",tail="84488"}, -- r145-highland-058
  {goal=1444,side=1,row=128,origin={-3275.621890547264,1524.378109452736,-412,191},target={-3323.383084577114,1492.537313432836,-418,187,264},bridge={-412,190,-415,190,9124,8946,2,1546061917},head="4",tail="888"}, -- r145-highland-059
  {goal=1444,side=2,row=128,origin={-3275.621890547264,1516.417910447761,-412,190},target={-3315.422885572139,1476.616915422886,-417,185,264},bridge={-412,190,-415,190,9124,8946,2,1546061917},head="",tail="84484"}, -- r145-highland-060
  {goal=1444,side=2,row=128,origin={-3275.621890547264,1524.378109452736,-412,191},target={-3323.383084577114,1484.577114427861,-418,186,264},bridge={-412,190,-415,190,9124,8946,2,1546061917},head="4",tail="8488"}, -- r145-highland-061
  {goal=1444,side=2,row=128,origin={-3275.621890547264,1524.378109452736,-412,191},target={-3315.422885572139,1492.537313432836,-417,187,262},bridge={-412,190,-415,190,9124,8946,2,1546061917},head="4",tail="848"}, -- r145-highland-062
  {goal=1444,side=1,row=151,origin={-3872.636815920398,-43.78109452736319,-487,-6},target={-3856.716417910448,-75.62189054726369,-485,-10,200},bridge={-486,-7,-483,-12,8329,8339,11,911861396},head="6",tail="77"}, -- r145-highland-105
  {goal=1444,side=1,row=151,origin={-3872.636815920398,-43.78109452736319,-487,-6},target={-3840.796019900497,-107.4626865671642,-483,-14,196},bridge={-486,-7,-483,-12,8329,8339,11,911861396},head="6",tail="44"}, -- r145-highland-106
  {goal=1444,side=1,row=151,origin={-3872.636815920398,-43.78109452736319,-487,-6},target={-3848.756218905473,-83.58208955223881,-484,-11,198},bridge={-486,-7,-483,-12,8329,8339,11,911861396},head="6",tail="7"}, -- r145-highland-107
  {goal=1444,side=2,row=151,origin={-3872.636815920398,-43.78109452736319,-487,-6},target={-3848.756218905473,-75.62189054726369,-484,-10,198},bridge={-486,-7,-483,-12,8329,8339,11,911861396},head="6",tail="73"}, -- r145-highland-108
  {goal=1444,side=2,row=151,origin={-3872.636815920398,-51.74129353233831,-487,-7},target={-3840.796019900497,-107.4626865671642,-483,-14,196},bridge={-486,-7,-483,-12,8329,8339,11,911861396},head="1",tail="44"}, -- r145-highland-109
  {goal=1444,side=2,row=151,origin={-3864.676616915423,-51.74129353233831,-486,-7},target={-3856.716417910448,-75.62189054726369,-485,-10,200},bridge={-486,-7,-483,-12,8329,8339,11,911861396},head="",tail="77"}, -- r145-highland-110
  {goal=1444,side=1,row=153,origin={-4604.975124378109,-83.58208955223881,-579,-11},target={-4565.174129353234,-115.4228855721393,-574,-15,112},bridge={-576,-14,-574,-15,7318,979,7,184697282},head="441141",tail=""}, -- r145-highland-111
  {goal=1444,side=1,row=153,origin={-4604.975124378109,-99.50248756218906,-579,-13},target={-4573.134328358209,-107.4626865671642,-575,-14,116},bridge={-576,-14,-574,-15,7318,979,7,184697282},head="1141",tail="7"}, -- r145-highland-112
  {goal=1444,side=1,row=153,origin={-4612.935323383084,-91.54228855721394,-580,-12},target={-4565.174129353234,-115.4228855721393,-574,-15,112},bridge={-576,-14,-574,-15,7318,979,7,184697282},head="61141",tail=""}, -- r145-highland-113
  {goal=1444,side=2,row=153,origin={-4612.935323383084,-99.50248756218906,-580,-13},target={-4573.134328358209,-107.4626865671642,-575,-14,116},bridge={-576,-14,-574,-15,7318,979,7,184697282},head="11141",tail="7"}, -- r145-highland-114
  {goal=1444,side=2,row=153,origin={-4604.975124378109,-91.54228855721394,-579,-12},target={-4573.134328358209,-107.4626865671642,-575,-14,116},bridge={-576,-14,-574,-15,7318,979,7,184697282},head="41141",tail="7"}, -- r145-highland-115
  {goal=1444,side=2,row=153,origin={-4604.975124378109,-91.54228855721394,-579,-12},target={-4565.174129353234,-115.4228855721393,-574,-15,112},bridge={-576,-14,-574,-15,7318,979,7,184697282},head="41141",tail=""}, -- r145-highland-116
  {goal=1444,side=1,row=154,origin={-4819.900497512438,-59.70149253731343,-606,-8},target={-4867.661691542288,-59.70149253731343,-612,-8,178},bridge={-605,-5,-610,-7,6941,6332,11,4001086145},head="533",tail="28"}, -- r145-highland-117
  {goal=1444,side=1,row=154,origin={-4819.900497512438,-59.70149253731343,-606,-8},target={-4867.661691542288,-43.78109452736319,-612,-6,178},bridge={-605,-5,-610,-7,6941,6332,11,4001086145},head="533",tail="27"}, -- r145-highland-118
  {goal=1444,side=1,row=154,origin={-4819.900497512438,-59.70149253731343,-606,-8},target={-4859.701492537313,-67.66169154228857,-611,-9,178},bridge={-605,-5,-610,-7,6941,6332,11,4001086145},head="533",tail="84"}, -- r145-highland-119
  {goal=1444,side=2,row=154,origin={-4811.940298507463,-51.74129353233831,-605,-7},target={-4867.661691542288,-75.62189054726369,-612,-10,178},bridge={-605,-5,-610,-7,6941,6332,11,4001086145},head="33",tail="848"}, -- r145-highland-120
  {goal=1444,side=2,row=154,origin={-4811.940298507463,-51.74129353233831,-605,-7},target={-4851.741293532338,-75.62189054726369,-610,-10,180},bridge={-605,-5,-610,-7,6941,6332,11,4001086145},head="33",tail="846"}, -- r145-highland-121
  {goal=1444,side=2,row=154,origin={-4819.900497512438,-67.66169154228857,-606,-9},target={-4859.701492537313,-59.70149253731343,-611,-8,178},bridge={-605,-5,-610,-7,6941,6332,11,4001086145},head="3533",tail="8"}, -- r145-highland-122
  {goal=1444,side=1,row=236,origin={-5066.666666666667,1962.189054726368,-637,246},target={-5026.865671641791,2001.990049751244,-632,251,172},bridge={-637,246,-634,250,5832,6483,7,3209213454},head="",tail="15"}, -- r145-highland-234
  {goal=1444,side=1,row=236,origin={-5066.666666666667,1962.189054726368,-637,246},target={-5034.825870646766,2009.950248756219,-633,252,170},bridge={-637,246,-634,250,5832,6483,7,3209213454},head="",tail="53"}, -- r145-highland-235
  {goal=1444,side=1,row=236,origin={-5066.666666666667,1962.189054726368,-637,246},target={-5034.825870646766,1994.029850746269,-633,250,172},bridge={-637,246,-634,250,5832,6483,7,3209213454},head="",tail="1"}, -- r145-highland-236
  {goal=1444,side=2,row=236,origin={-5066.666666666667,1962.189054726368,-637,246},target={-5026.865671641791,1994.029850746269,-632,250,170},bridge={-637,246,-634,250,5832,6483,7,3209213454},head="",tail="11"}, -- r145-highland-237
  {goal=1444,side=2,row=236,origin={-5066.666666666667,1962.189054726368,-637,246},target={-5034.825870646766,2001.990049751244,-633,251,174},bridge={-637,246,-634,250,5832,6483,7,3209213454},head="",tail="5"}, -- r145-highland-238
  {goal=1444,side=2,row=236,origin={-5066.666666666667,1962.189054726368,-637,246},target={-5050.746268656717,1994.029850746269,-635,250,168},bridge={-637,246,-634,250,5832,6483,7,3209213454},head="",tail="2"}, -- r145-highland-239
  {goal=1444,side=1,row=237,origin={-5026.865671641791,2001.990049751244,-632,251},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-635,250,-638,249,6483,6551,5,4248303186},head="822",tail="2"}, -- r145-highland-240
  {goal=1444,side=1,row=237,origin={-5034.825870646766,2009.950248756219,-633,252},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-635,250,-638,249,6483,6551,5,4248303186},head="482",tail="2"}, -- r145-highland-241
  {goal=1444,side=1,row=237,origin={-5034.825870646766,1986.069651741294,-633,249},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-635,250,-638,249,6483,6551,5,4248303186},head="72",tail="2"}, -- r145-highland-242
  {goal=1444,side=2,row=237,origin={-5026.865671641791,1994.029850746269,-632,250},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-635,250,-638,249,6483,6551,5,4248303186},head="222",tail="2"}, -- r145-highland-243
  {goal=1444,side=2,row=237,origin={-5034.825870646766,2009.950248756219,-633,252},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-635,250,-638,249,6483,6551,5,4248303186},head="482",tail=""}, -- r145-highland-244
  {goal=1444,side=2,row=237,origin={-5034.825870646766,1986.069651741294,-633,249},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-635,250,-638,249,6483,6551,5,4248303186},head="72",tail=""}, -- r145-highland-245
  {goal=1444,side=1,row=239,origin={-5026.865671641791,2001.990049751244,-632,251},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-635,250,-639,249,6483,6551,10,2304906356},head="822",tail="1"}, -- r145-highland-246
  {goal=1444,side=1,row=239,origin={-5034.825870646766,1994.029850746269,-633,250},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-635,250,-639,249,6483,6551,10,2304906356},head="22",tail="1"}, -- r145-highland-247
  {goal=1444,side=2,row=239,origin={-5026.865671641791,1994.029850746269,-632,250},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-635,250,-639,249,6483,6551,10,2304906356},head="222",tail="1"}, -- r145-highland-248
  {goal=1444,side=2,row=239,origin={-5034.825870646766,2001.990049751244,-633,251},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-635,250,-639,249,6483,6551,10,2304906356},head="82",tail="1"}, -- r145-highland-249
  {goal=1444,side=2,row=239,origin={-5042.786069651742,1994.029850746269,-634,250},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-635,250,-639,249,6483,6551,10,2304906356},head="2",tail="1"}, -- r145-highland-250
  {goal=1444,side=1,row=240,origin={-5018.905472636816,1930.348258706468,-631,242},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-634,245,-638,249,5832,6551,11,872064934},head="2773",tail="2"}, -- r145-highland-251
  {goal=1444,side=1,row=240,origin={-5026.865671641791,1914.427860696517,-632,240},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-634,245,-638,249,5832,6551,11,872064934},head="73733",tail=""}, -- r145-highland-252
  {goal=1444,side=1,row=240,origin={-5010.945273631841,1946.268656716418,-630,244},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-634,245,-638,249,5832,6551,11,872064934},head="7222",tail="2"}, -- r145-highland-253
  {goal=1444,side=2,row=240,origin={-5034.825870646766,1914.427860696517,-633,240},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-634,245,-638,249,5832,6551,11,872064934},head="33733",tail=""}, -- r145-highland-254
  {goal=1444,side=2,row=240,origin={-5026.865671641791,1922.388059701493,-632,241},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-634,245,-638,249,5832,6551,11,872064934},head="23733",tail=""}, -- r145-highland-255
  {goal=1444,side=2,row=240,origin={-5010.945273631841,1954.228855721393,-630,245},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-634,245,-638,249,5832,6551,11,872064934},head="2222",tail="2"}, -- r145-highland-256
  {goal=1444,side=1,row=241,origin={-5018.905472636816,1914.427860696517,-631,240},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-634,243,-638,249,5832,6551,12,129137868},head="7237",tail="2"}, -- r145-highland-257
  {goal=1444,side=1,row=241,origin={-5010.945273631841,1954.228855721393,-630,245},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-634,243,-638,249,5832,6551,12,129137868},head="8822",tail=""}, -- r145-highland-258
  {goal=1444,side=1,row=241,origin={-5026.865671641791,1962.189054726368,-632,246},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-634,243,-638,249,5832,6551,12,129137868},head="884",tail="2"}, -- r145-highland-259
  {goal=1444,side=2,row=241,origin={-5026.865671641791,1914.427860696517,-632,240},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-634,243,-638,249,5832,6551,12,129137868},head="737",tail="2"}, -- r145-highland-260
  {goal=1444,side=2,row=241,origin={-5018.905472636816,1954.228855721393,-631,245},target={-5082.587064676617,1986.069651741294,-639,249,154},bridge={-634,243,-638,249,5832,6551,12,129137868},head="828",tail="2"}, -- r145-highland-261
  {goal=1444,side=2,row=241,origin={-5010.945273631841,1946.268656716418,-630,244},target={-5074.626865671642,1986.069651741294,-638,249,154},bridge={-634,243,-638,249,5832,6551,12,129137868},head="8222",tail=""}, -- r145-highland-262
 },
 [1448]={
  {goal=1448,side=1,row=180,origin={5950.248756218905,-1094.52736318408,747,-138},target={5886.567164179105,-1166.169154228856,739,-147,406},bridge={747,-137,743,-145,21699,5422,17,2308794173},head="3",tail="8822"}, -- r145-highland-123
  {goal=1448,side=1,row=180,origin={5950.248756218905,-1094.52736318408,747,-138},target={5902.487562189055,-1182.089552238806,741,-149,402},bridge={747,-137,743,-145,21699,5422,17,2308794173},head="3",tail="4488"}, -- r145-highland-124
  {goal=1448,side=1,row=180,origin={5950.248756218905,-1086.567164179105,747,-137},target={5886.567164179105,-1182.089552238806,739,-149,402},bridge={747,-137,743,-145,21699,5422,17,2308794173},head="",tail="8888"}, -- r145-highland-125
  {goal=1448,side=2,row=180,origin={5950.248756218905,-1086.567164179105,747,-137},target={5902.487562189055,-1190.049751243781,741,-150,402},bridge={747,-137,743,-145,21699,5422,17,2308794173},head="",tail="44488"}, -- r145-highland-126
  {goal=1448,side=2,row=180,origin={5950.248756218905,-1086.567164179105,747,-137},target={5878.606965174129,-1166.169154228856,738,-147,406},bridge={747,-137,743,-145,21699,5422,17,2308794173},head="",tail="88222"}, -- r145-highland-127
  {goal=1448,side=2,row=180,origin={5950.248756218905,-1094.52736318408,747,-138},target={5926.36815920398,-1182.089552238806,744,-149,394},bridge={747,-137,743,-145,21699,5422,17,2308794173},head="3",tail="44441"}, -- r145-highland-128
  {goal=1448,side=1,row=191,origin={6722.388059701492,-1277.611940298508,844,-161},target={6674.626865671642,-1293.532338308458,838,-163,468},bridge={844,-162,842,-163,22536,5422,5,668262481},head="4",tail="2278"}, -- r145-highland-129
  {goal=1448,side=1,row=191,origin={6722.388059701492,-1285.572139303483,844,-162},target={6666.666666666667,-1285.572139303483,837,-162,464},bridge={844,-162,842,-163,22536,5422,5,668262481},head="",tail="22722"}, -- r145-highland-130
  {goal=1448,side=1,row=191,origin={6722.388059701492,-1285.572139303483,844,-162},target={6674.626865671642,-1277.611940298508,838,-161,466},bridge={844,-162,842,-163,22536,5422,5,668262481},head="",tail="22723"}, -- r145-highland-131
  {goal=1448,side=2,row=191,origin={6722.388059701492,-1285.572139303483,844,-162},target={6666.666666666667,-1293.532338308458,837,-163,464},bridge={844,-162,842,-163,22536,5422,5,668262481},head="",tail="22728"}, -- r145-highland-132
  {goal=1448,side=2,row=191,origin={6722.388059701492,-1285.572139303483,844,-162},target={6674.626865671642,-1301.492537313433,838,-164,466},bridge={844,-162,842,-163,22536,5422,5,668262481},head="",tail="22784"}, -- r145-highland-133
  {goal=1448,side=2,row=191,origin={6722.388059701492,-1277.611940298508,844,-161},target={6674.626865671642,-1285.572139303483,838,-162,468},bridge={844,-162,842,-163,22536,5422,5,668262481},head="4",tail="2272"}, -- r145-highland-134
  {goal=1448,side=1,row=196,origin={6809.950248756219,-1205.970149253731,855,-152},target={6865.671641791045,-1229.850746268657,862,-155,382},bridge={855,-152,859,-153,22591,22638,7,3864678279},head="",tail="46415"}, -- r145-highland-151
  {goal=1448,side=1,row=196,origin={6801.990049751244,-1205.970149253731,854,-152},target={6857.71144278607,-1237.810945273632,861,-156,386},bridge={855,-152,859,-153,22591,22638,7,3864678279},head="1",tail="4641"}, -- r145-highland-152
  {goal=1448,side=1,row=196,origin={6809.950248756219,-1205.970149253731,855,-152},target={6873.63184079602,-1221.890547263682,863,-154,380},bridge={855,-152,859,-153,22591,22638,7,3864678279},head="",tail="464155"}, -- r145-highland-153
  {goal=1448,side=2,row=196,origin={6801.990049751244,-1205.970149253731,854,-152},target={6857.71144278607,-1229.850746268657,861,-155,386},bridge={855,-152,859,-153,22591,22638,7,3864678279},head="1",tail="4645"}, -- r145-highland-154
  {goal=1448,side=2,row=196,origin={6809.950248756219,-1205.970149253731,855,-152},target={6865.671641791045,-1237.810945273632,862,-156,380},bridge={855,-152,859,-153,22591,22638,7,3864678279},head="",tail="464154"}, -- r145-highland-155
  {goal=1448,side=2,row=196,origin={6809.950248756219,-1205.970149253731,855,-152},target={6873.63184079602,-1229.850746268657,863,-155,378},bridge={855,-152,859,-153,22591,22638,7,3864678279},head="",tail="464151"}, -- r145-highland-156
  {goal=1448,side=1,row=206,origin={6698.507462686567,-1818.905472636816,841,-229},target={6714.427860696517,-1890.547263681592,843,-238,550},bridge={841,-230,842,-235,22486,5422,5,517136267},head="81",tail="644"}, -- r145-highland-193
  {goal=1448,side=1,row=206,origin={6690.547263681592,-1826.865671641791,840,-230},target={6706.467661691542,-1898.507462686567,842,-239,550},bridge={841,-230,842,-235,22486,5422,5,517136267},head="1",tail="6448"}, -- r145-highland-194
  {goal=1448,side=1,row=206,origin={6690.547263681592,-1826.865671641791,840,-230},target={6738.308457711443,-1882.587064676617,846,-237,550},bridge={841,-230,842,-235,22486,5422,5,517136267},head="1",tail="6161"}, -- r145-highland-195
  {goal=1448,side=2,row=206,origin={6698.507462686567,-1826.865671641791,841,-230},target={6706.467661691542,-1906.467661691542,842,-240,550},bridge={841,-230,842,-235,22486,5422,5,517136267},head="",tail="64448"}, -- r145-highland-196
  {goal=1448,side=2,row=206,origin={6698.507462686567,-1826.865671641791,841,-230},target={6746.268656716418,-1882.587064676617,847,-237,550},bridge={841,-230,842,-235,22486,5422,5,517136267},head="",tail="61611"}, -- r145-highland-197
  {goal=1448,side=2,row=206,origin={6690.547263681592,-1826.865671641791,840,-230},target={6714.427860696517,-1898.507462686567,843,-239,548},bridge={841,-230,842,-235,22486,5422,5,517136267},head="1",tail="6444"}, -- r145-highland-198
  {goal=1448,side=1,row=231,origin={6770.149253731343,-1771.144278606965,850,-223},target={6770.149253731343,-1795.02487562189,850,-226,584},bridge={851,-223,852,-226,22578,5422,3,942420558},head="1",tail="22"}, -- r145-highland-210
  {goal=1448,side=1,row=231,origin={6770.149253731343,-1771.144278606965,850,-223},target={6801.990049751244,-1795.02487562189,854,-226,584},bridge={851,-223,852,-226,22578,5422,3,942420558},head="1",tail="11"}, -- r145-highland-211
  {goal=1448,side=1,row=231,origin={6786.069651741293,-1771.144278606965,852,-223},target={6770.149253731343,-1795.02487562189,850,-226,584},bridge={851,-223,852,-226,22578,5422,3,942420558},head="2",tail="22"}, -- r145-highland-212
  {goal=1448,side=2,row=231,origin={6786.069651741293,-1771.144278606965,852,-223},target={6801.990049751244,-1795.02487562189,854,-226,584},bridge={851,-223,852,-226,22578,5422,3,942420558},head="2",tail="11"}, -- r145-highland-213
  {goal=1448,side=2,row=231,origin={6770.149253731343,-1771.144278606965,850,-223},target={6778.109452736318,-1802.985074626866,851,-227,584},bridge={851,-223,852,-226,22578,5422,3,942420558},head="1",tail="8"}, -- r145-highland-214
  {goal=1448,side=2,row=231,origin={6786.069651741293,-1771.144278606965,852,-223},target={6778.109452736318,-1802.985074626866,851,-227,584},bridge={851,-223,852,-226,22578,5422,3,942420558},head="2",tail="8"}, -- r145-highland-215
  {goal=1448,side=1,row=233,origin={6730.348258706468,-1213.930348258707,845,-153},target={6746.268656716418,-1142.28855721393,847,-144,536},bridge={846,-149,846,-145,22537,22552,6,1335249985},head="5333",tail="5"}, -- r145-highland-216
  {goal=1448,side=1,row=233,origin={6746.268656716418,-1213.930348258707,847,-153},target={6746.268656716418,-1142.28855721393,847,-144,536},bridge={846,-149,846,-145,22537,22552,6,1335249985},head="7333",tail="5"}, -- r145-highland-217
  {goal=1448,side=1,row=233,origin={6730.348258706468,-1213.930348258707,845,-153},target={6746.268656716418,-1158.208955223881,847,-146,536},bridge={846,-149,846,-145,22537,22552,6,1335249985},head="5333",tail="6"}, -- r145-highland-218
  {goal=1448,side=2,row=233,origin={6746.268656716418,-1205.970149253731,847,-152},target={6746.268656716418,-1134.328358208955,847,-143,536},bridge={846,-149,846,-145,22537,22552,6,1335249985},head="733",tail="35"}, -- r145-highland-219
  {goal=1448,side=2,row=233,origin={6746.268656716418,-1213.930348258707,847,-153},target={6746.268656716418,-1158.208955223881,847,-146,536},bridge={846,-149,846,-145,22537,22552,6,1335249985},head="7333",tail="6"}, -- r145-highland-220
  {goal=1448,side=2,row=233,origin={6738.308457711443,-1213.930348258707,846,-153},target={6754.228855721393,-1150.248756218906,848,-145,536},bridge={846,-149,846,-145,22537,22552,6,1335249985},head="3333",tail="11"}, -- r145-highland-221
  {goal=1448,side=1,row=234,origin={6730.348258706468,-1213.930348258707,845,-153},target={6714.427860696517,-1118.407960199005,843,-141,550},bridge={846,-149,844,-140,22537,22521,14,318060607},head="5333",tail="8"}, -- r145-highland-222
  {goal=1448,side=1,row=234,origin={6746.268656716418,-1213.930348258707,847,-153},target={6714.427860696517,-1118.407960199005,843,-141,550},bridge={846,-149,844,-140,22537,22521,14,318060607},head="7333",tail="8"}, -- r145-highland-223
  {goal=1448,side=1,row=234,origin={6730.348258706468,-1213.930348258707,845,-153},target={6730.348258706468,-1102.487562189055,845,-139,552},bridge={846,-149,844,-140,22537,22521,14,318060607},head="5333",tail="5"}, -- r145-highland-224
  {goal=1448,side=2,row=234,origin={6746.268656716418,-1213.930348258707,847,-153},target={6730.348258706468,-1102.487562189055,845,-139,552},bridge={846,-149,844,-140,22537,22521,14,318060607},head="7333",tail="5"}, -- r145-highland-225
  {goal=1448,side=2,row=234,origin={6738.308457711443,-1205.970149253731,846,-152},target={6738.308457711443,-1118.407960199005,846,-141,544},bridge={846,-149,844,-140,22537,22521,14,318060607},head="333",tail="411"}, -- r145-highland-226
  {goal=1448,side=2,row=234,origin={6730.348258706468,-1213.930348258707,845,-153},target={6730.348258706468,-1110.44776119403,845,-140,550},bridge={846,-149,844,-140,22537,22521,14,318060607},head="5333",tail="1"}, -- r145-highland-227
  {goal=1448,side=1,row=235,origin={6746.268656716418,-1158.208955223881,847,-146},target={6738.308457711443,-1118.407960199005,846,-141,544},bridge={847,-143,844,-140,22552,22521,9,3588457372},head="333",tail="411"}, -- r145-highland-228
  {goal=1448,side=1,row=235,origin={6738.308457711443,-1150.248756218906,846,-145},target={6738.308457711443,-1118.407960199005,846,-141,544},bridge={847,-143,844,-140,22552,22521,9,3588457372},head="53",tail="411"}, -- r145-highland-229
  {goal=1448,side=1,row=235,origin={6754.228855721393,-1150.248756218906,848,-145},target={6738.308457711443,-1118.407960199005,846,-141,544},bridge={847,-143,844,-140,22552,22521,9,3588457372},head="73",tail="411"}, -- r145-highland-230
  {goal=1448,side=2,row=235,origin={6754.228855721393,-1158.208955223881,848,-146},target={6730.348258706468,-1118.407960199005,845,-141,548},bridge={847,-143,844,-140,22552,22521,9,3588457372},head="733",tail="41"}, -- r145-highland-231
  {goal=1448,side=2,row=235,origin={6754.228855721393,-1158.208955223881,848,-146},target={6738.308457711443,-1110.44776119403,846,-140,546},bridge={847,-143,844,-140,22552,22521,9,3588457372},head="733",tail="11"}, -- r145-highland-232
  {goal=1448,side=2,row=235,origin={6746.268656716418,-1150.248756218906,847,-145},target={6738.308457711443,-1118.407960199005,846,-141,544},bridge={847,-143,844,-140,22552,22521,9,3588457372},head="33",tail="411"}, -- r145-highland-233
 },
 [1450]={
  {goal=1450,side=1,row=198,origin={7112.437810945274,-2121.39303482587,893,-267},target={7136.318407960199,-2089.55223880597,896,-263,680},bridge={893,-266,895,-264,23010,23053,7,2726749000},head="3",tail="5"}, -- r145-highland-157
  {goal=1450,side=1,row=198,origin={7112.437810945274,-2121.39303482587,893,-267},target={7128.358208955224,-2097.512437810945,895,-264,680},bridge={893,-266,895,-264,23010,23053,7,2726749000},head="3",tail=""}, -- r145-highland-158
  {goal=1450,side=2,row=198,origin={7112.437810945274,-2113.432835820895,893,-266},target={7136.318407960199,-2089.55223880597,896,-263,680},bridge={893,-266,895,-264,23010,23053,7,2726749000},head="",tail="5"}, -- r145-highland-159
  {goal=1450,side=1,row=199,origin={7104.477611940299,-2200.995024875622,892,-277},target={7128.358208955224,-2169.154228855722,895,-273,710},bridge={892,-276,892,-275,23044,23029,2,510104750},head="3",tail="11133"}, -- r145-highland-160
  {goal=1450,side=1,row=199,origin={7104.477611940299,-2193.034825870647,892,-276},target={7144.278606965175,-2177.114427860697,897,-274,716},bridge={892,-276,892,-275,23044,23029,2,510104750},head="",tail="11151"}, -- r145-highland-161
  {goal=1450,side=1,row=199,origin={7104.477611940299,-2200.995024875622,892,-277},target={7112.437810945274,-2169.154228855722,893,-273,708},bridge={892,-276,892,-275,23044,23029,2,510104750},head="3",tail="1731"}, -- r145-highland-162
  {goal=1450,side=2,row=199,origin={7104.477611940299,-2200.995024875622,892,-277},target={7136.318407960199,-2177.114427860697,896,-274,714},bridge={892,-276,892,-275,23044,23029,2,510104750},head="3",tail="1115"}, -- r145-highland-163
  {goal=1450,side=2,row=199,origin={7104.477611940299,-2193.034825870647,892,-276},target={7120.398009950249,-2169.154228855722,894,-273,708},bridge={892,-276,892,-275,23044,23029,2,510104750},head="",tail="11137"}, -- r145-highland-164
  {goal=1450,side=2,row=199,origin={7104.477611940299,-2200.995024875622,892,-277},target={7104.477611940299,-2169.154228855722,892,-273,712},bridge={892,-276,892,-275,23044,23029,2,510104750},head="3",tail="173"}, -- r145-highland-165
  {goal=1450,side=1,row=200,origin={7160.199004975125,-2527.363184079602,899,-318},target={7160.199004975125,-2591.044776119403,899,-326,644},bridge={899,-319,897,-326,23094,23084,7,3047848992},head="4",tail="11"}, -- r145-highland-166
  {goal=1450,side=1,row=200,origin={7160.199004975125,-2527.363184079602,899,-318},target={7144.278606965175,-2591.044776119403,897,-326,642},bridge={899,-319,897,-326,23094,23084,7,3047848992},head="4",tail=""}, -- r145-highland-167
  {goal=1450,side=2,row=200,origin={7160.199004975125,-2527.363184079602,899,-318},target={7152.23880597015,-2591.044776119403,898,-326,644},bridge={899,-319,897,-326,23094,23084,7,3047848992},head="4",tail="1"}, -- r145-highland-168
  {goal=1450,side=1,row=201,origin={7231.840796019901,-2017.910447761194,908,-254},target={7231.840796019901,-2089.55223880597,908,-263,612},bridge={908,-254,908,-257,23190,23189,5,528576627},head="",tail="444444"}, -- r145-highland-169
  {goal=1450,side=1,row=201,origin={7223.880597014925,-2017.910447761194,907,-254},target={7239.800995024876,-2073.63184079602,909,-261,620},bridge={908,-254,908,-257,23190,23189,5,528576627},head="1",tail="4446"}, -- r145-highland-170
  {goal=1450,side=1,row=201,origin={7223.880597014925,-2017.910447761194,907,-254},target={7231.840796019901,-2065.671641791045,908,-260,620},bridge={908,-254,908,-257,23190,23189,5,528576627},head="1",tail="444"}, -- r145-highland-171
  {goal=1450,side=2,row=201,origin={7223.880597014925,-2017.910447761194,907,-254},target={7231.840796019901,-2081.592039800995,908,-262,616},bridge={908,-254,908,-257,23190,23189,5,528576627},head="1",tail="44444"}, -- r145-highland-172
  {goal=1450,side=2,row=201,origin={7223.880597014925,-2017.910447761194,907,-254},target={7239.800995024876,-2065.671641791045,909,-260,620},bridge={908,-254,908,-257,23190,23189,5,528576627},head="1",tail="446"}, -- r145-highland-173
  {goal=1450,side=2,row=201,origin={7223.880597014925,-2017.910447761194,907,-254},target={7231.840796019901,-2057.71144278607,908,-259,616},bridge={908,-254,908,-257,23190,23189,5,528576627},head="1",tail="44"}, -- r145-highland-174
  {goal=1450,side=1,row=202,origin={7367.164179104478,-1978.109452736318,925,-249},target={7430.845771144279,-1978.109452736318,933,-249,576},bridge={925,-250,929,-249,23347,23384,5,3593856725},head="4",tail="5116"}, -- r145-highland-175
  {goal=1450,side=1,row=202,origin={7367.164179104478,-1986.069651741294,925,-250},target={7446.766169154229,-1978.109452736318,935,-249,574},bridge={925,-250,929,-249,23347,23384,5,3593856725},head="",tail="511611"}, -- r145-highland-176
  {goal=1450,side=1,row=202,origin={7367.164179104478,-1978.109452736318,925,-249},target={7422.885572139304,-1970.149253731343,932,-248,580},bridge={925,-250,929,-249,23347,23384,5,3593856725},head="4",tail="511"}, -- r145-highland-177
  {goal=1450,side=2,row=202,origin={7367.164179104478,-1986.069651741294,925,-250},target={7438.805970149254,-1978.109452736318,934,-249,574},bridge={925,-250,929,-249,23347,23384,5,3593856725},head="",tail="51161"}, -- r145-highland-178
  {goal=1450,side=2,row=202,origin={7367.164179104478,-1978.109452736318,925,-249},target={7422.885572139304,-1978.109452736318,932,-249,580},bridge={925,-250,929,-249,23347,23384,5,3593856725},head="4",tail="516"}, -- r145-highland-179
  {goal=1450,side=2,row=202,origin={7367.164179104478,-1978.109452736318,925,-249},target={7414.925373134329,-1962.189054726368,931,-247,580},bridge={925,-250,929,-249,23347,23384,5,3593856725},head="4",tail="55"}, -- r145-highland-180
  {goal=1450,side=1,row=203,origin={8011.940298507463,-3004.97512437811,1006,-378},target={8035.820895522388,-3036.81592039801,1009,-382,606},bridge={1006,-379,1009,-378,23972,23311,5,3005176443},head="4",tail="6448"}, -- r145-highland-181
  {goal=1450,side=1,row=203,origin={8011.940298507463,-3004.97512437811,1006,-378},target={8051.741293532338,-3036.81592039801,1011,-382,606},bridge={1006,-379,1009,-378,23972,23311,5,3005176443},head="4",tail="6446"}, -- r145-highland-182
  {goal=1450,side=1,row=203,origin={8011.940298507463,-3004.97512437811,1006,-378},target={8067.661691542289,-3020.89552238806,1013,-380,606},bridge={1006,-379,1009,-378,23972,23311,5,3005176443},head="4",tail="1166"}, -- r145-highland-183
  {goal=1450,side=2,row=203,origin={8011.940298507463,-3012.935323383085,1006,-379},target={8035.820895522388,-3044.776119402985,1009,-383,606},bridge={1006,-379,1009,-378,23972,23311,5,3005176443},head="",tail="64448"}, -- r145-highland-184
  {goal=1450,side=2,row=203,origin={8011.940298507463,-3012.935323383085,1006,-379},target={8051.741293532338,-3044.776119402985,1011,-383,608},bridge={1006,-379,1009,-378,23972,23311,5,3005176443},head="",tail="64446"}, -- r145-highland-185
  {goal=1450,side=2,row=203,origin={8011.940298507463,-3012.935323383085,1006,-379},target={8075.621890547264,-3020.89552238806,1014,-380,608},bridge={1006,-379,1009,-378,23972,23311,5,3005176443},head="",tail="11166"}, -- r145-highland-186
  {goal=1450,side=1,row=204,origin={8107.462686567164,-3068.656716417911,1018,-386},target={8155.223880597016,-3108.457711442786,1024,-391,622},bridge={1018,-386,1019,-389,24112,23311,5,2202210650},head="",tail="66111"}, -- r145-highland-187
  {goal=1450,side=1,row=204,origin={8107.462686567164,-3068.656716417911,1018,-386},target={8075.621890547264,-3076.616915422886,1014,-387,618},bridge={1018,-386,1019,-389,24112,23311,5,2202210650},head="",tail="22277"}, -- r145-highland-188
  {goal=1450,side=1,row=204,origin={8107.462686567164,-3068.656716417911,1018,-386},target={8099.502487562189,-3132.338308457712,1017,-394,616},bridge={1018,-386,1019,-389,24112,23311,5,2202210650},head="",tail="44488"}, -- r145-highland-189
  {goal=1450,side=2,row=204,origin={8107.462686567164,-3068.656716417911,1018,-386},target={8131.343283582089,-3132.338308457712,1021,-394,618},bridge={1018,-386,1019,-389,24112,23311,5,2202210650},head="",tail="44466"}, -- r145-highland-190
  {goal=1450,side=2,row=204,origin={8115.422885572139,-3068.656716417911,1019,-386},target={8083.582089552239,-3108.457711442786,1015,-391,616},bridge={1018,-386,1019,-389,24112,23311,5,2202210650},head="2",tail="2288"}, -- r145-highland-191
  {goal=1450,side=2,row=204,origin={8115.422885572139,-3068.656716417911,1019,-386},target={8091.542288557214,-3116.417910447761,1016,-392,616},bridge={1018,-386,1019,-389,24112,23311,5,2202210650},head="2",tail="2488"}, -- r145-highland-192
  {goal=1450,side=1,row=230,origin={7964.179104477612,-2105.47263681592,1000,-265},target={7940.298507462687,-2169.154228855722,997,-273,496},bridge={1001,-265,999,-269,23930,23206,6,1107474441},head="1",tail="8448"}, -- r145-highland-204
  {goal=1450,side=1,row=230,origin={7964.179104477612,-2105.47263681592,1000,-265},target={7956.218905472637,-2169.154228855722,999,-273,498},bridge={1001,-265,999,-269,23930,23206,6,1107474441},head="1",tail="8446"}, -- r145-highland-205
  {goal=1450,side=1,row=230,origin={7980.099502487562,-2097.512437810945,1002,-264},target={7948.258706467662,-2169.154228855722,998,-273,498},bridge={1001,-265,999,-269,23930,23206,6,1107474441},head="8",tail="8444"}, -- r145-highland-206
  {goal=1450,side=2,row=230,origin={7972.139303482587,-2105.47263681592,1001,-265},target={7956.218905472637,-2177.114427860697,999,-274,496},bridge={1001,-265,999,-269,23930,23206,6,1107474441},head="",tail="84446"}, -- r145-highland-207
  {goal=1450,side=2,row=230,origin={7972.139303482587,-2105.47263681592,1001,-265},target={7972.139303482587,-2169.154228855722,1001,-273,498},bridge={1001,-265,999,-269,23930,23206,6,1107474441},head="",tail="8666"}, -- r145-highland-208
  {goal=1450,side=2,row=230,origin={7980.099502487562,-2097.512437810945,1002,-264},target={7932.338308457712,-2161.194029850746,996,-272,496},bridge={1001,-265,999,-269,23930,23206,6,1107474441},head="8",tail="888"}, -- r145-highland-209
 },
 [1452]={
  {goal=1452,side=1,row=192,origin={6770.149253731343,-3243.781094527363,850,-408},target={6794.029850746268,-3211.940298507463,853,-404,604},bridge={851,-408,852,-404,22547,19875,6,1762142790},head="1",tail="1"}, -- r145-highland-135
  {goal=1452,side=2,row=192,origin={6770.149253731343,-3243.781094527363,850,-408},target={6786.069651741293,-3211.940298507463,852,-404,602},bridge={851,-408,852,-404,22547,19875,6,1762142790},head="1",tail=""}, -- r145-highland-136
  {goal=1452,side=1,row=193,origin={6770.149253731343,-3243.781094527363,850,-408},target={6833.830845771145,-3156.218905472637,858,-397,616},bridge={851,-408,858,-400,22547,22634,18,3551810975},head="1",tail="333"}, -- r145-highland-137
  {goal=1452,side=1,row=193,origin={6770.149253731343,-3243.781094527363,850,-408},target={6841.79104477612,-3164.179104477612,859,-398,620},bridge={851,-408,858,-400,22547,22634,18,3551810975},head="1",tail="53"}, -- r145-highland-138
  {goal=1452,side=1,row=193,origin={6770.149253731343,-3243.781094527363,850,-408},target={6841.79104477612,-3180.099502487562,859,-400,622},bridge={851,-408,858,-400,22547,22634,18,3551810975},head="1",tail="45"}, -- r145-highland-139
  {goal=1452,side=2,row=193,origin={6770.149253731343,-3243.781094527363,850,-408},target={6833.830845771145,-3164.179104477612,858,-398,614},bridge={851,-408,858,-400,22547,22634,18,3551810975},head="1",tail="33"}, -- r145-highland-140
  {goal=1452,side=2,row=193,origin={6770.149253731343,-3243.781094527363,850,-408},target={6841.79104477612,-3188.059701492537,859,-401,622},bridge={851,-408,858,-400,22547,22634,18,3551810975},head="1",tail="41"}, -- r145-highland-141
  {goal=1452,side=2,row=193,origin={6770.149253731343,-3243.781094527363,850,-408},target={6841.79104477612,-3172.139303482587,859,-399,620},bridge={851,-408,858,-400,22547,22634,18,3551810975},head="1",tail="5"}, -- r145-highland-142
  {goal=1452,side=1,row=194,origin={6762.189054726368,-3235.820895522388,849,-407},target={6794.029850746268,-3211.940298507463,853,-404,604},bridge={850,-407,852,-404,22564,19875,7,3046347155},head="1",tail="1"}, -- r145-highland-143
  {goal=1452,side=2,row=194,origin={6762.189054726368,-3235.820895522388,849,-407},target={6786.069651741293,-3211.940298507463,852,-404,602},bridge={850,-407,852,-404,22564,19875,7,3046347155},head="1",tail=""}, -- r145-highland-144
  {goal=1452,side=1,row=195,origin={6762.189054726368,-3235.820895522388,849,-407},target={6833.830845771145,-3156.218905472637,858,-397,616},bridge={850,-407,858,-400,22564,22634,19,3695782988},head="1",tail="333"}, -- r145-highland-145
  {goal=1452,side=1,row=195,origin={6762.189054726368,-3235.820895522388,849,-407},target={6841.79104477612,-3164.179104477612,859,-398,620},bridge={850,-407,858,-400,22564,22634,19,3695782988},head="1",tail="53"}, -- r145-highland-146
  {goal=1452,side=1,row=195,origin={6762.189054726368,-3235.820895522388,849,-407},target={6841.79104477612,-3180.099502487562,859,-400,622},bridge={850,-407,858,-400,22564,22634,19,3695782988},head="1",tail="45"}, -- r145-highland-147
  {goal=1452,side=2,row=195,origin={6762.189054726368,-3235.820895522388,849,-407},target={6833.830845771145,-3164.179104477612,858,-398,614},bridge={850,-407,858,-400,22564,22634,19,3695782988},head="1",tail="33"}, -- r145-highland-148
  {goal=1452,side=2,row=195,origin={6762.189054726368,-3235.820895522388,849,-407},target={6841.79104477612,-3188.059701492537,859,-401,622},bridge={850,-407,858,-400,22564,22634,19,3695782988},head="1",tail="41"}, -- r145-highland-149
  {goal=1452,side=2,row=195,origin={6762.189054726368,-3235.820895522388,849,-407},target={6841.79104477612,-3172.139303482587,859,-399,620},bridge={850,-407,858,-400,22564,22634,19,3695782988},head="1",tail="5"}, -- r145-highland-150
  {goal=1452,side=1,row=207,origin={6913.432835820896,-3649.751243781095,868,-459},target={6905.472636815921,-3713.432835820895,867,-467,758},bridge={868,-460,868,-467,22692,19875,15,2124545957},head="4",tail="2"}, -- r145-highland-199
  {goal=1452,side=1,row=207,origin={6913.432835820896,-3649.751243781095,868,-459},target={6921.393034825871,-3713.432835820895,869,-467,756},bridge={868,-460,868,-467,22692,19875,15,2124545957},head="4",tail="1"}, -- r145-highland-200
  {goal=1452,side=1,row=207,origin={6921.393034825871,-3657.71144278607,869,-460},target={6905.472636815921,-3713.432835820895,867,-467,758},bridge={868,-460,868,-467,22692,19875,15,2124545957},head="2",tail="2"}, -- r145-highland-201
  {goal=1452,side=2,row=207,origin={6921.393034825871,-3657.71144278607,869,-460},target={6921.393034825871,-3713.432835820895,869,-467,756},bridge={868,-460,868,-467,22692,19875,15,2124545957},head="2",tail="1"}, -- r145-highland-202
  {goal=1452,side=2,row=207,origin={6913.432835820896,-3649.751243781095,868,-459},target={6913.432835820896,-3713.432835820895,868,-467,758},bridge={868,-460,868,-467,22692,19875,15,2124545957},head="4",tail=""}, -- r145-highland-203
  {goal=1452,side=1,row=242,origin={6173.134328358209,-2567.164179104478,775,-323},target={6149.253731343284,-2559.203980099503,772,-322,666},bridge={774,-319,772,-322,21867,21901,8,2754869509},head="13377",tail=""}, -- r145-highland-263
  {goal=1452,side=1,row=242,origin={6189.054726368159,-2559.203980099503,777,-322},target={6141.293532338309,-2567.164179104478,771,-323,670},bridge={774,-319,772,-322,21867,21901,8,2754869509},head="777",tail="8"}, -- r145-highland-264
  {goal=1452,side=1,row=242,origin={6197.014925373134,-2567.164179104478,778,-323},target={6149.253731343284,-2559.203980099503,772,-322,666},bridge={774,-319,772,-322,21867,21901,8,2754869509},head="7777",tail=""}, -- r145-highland-265
  {goal=1452,side=2,row=242,origin={6181.094527363184,-2567.164179104478,776,-323},target={6141.293532338309,-2567.164179104478,771,-323,670},bridge={774,-319,772,-322,21867,21901,8,2754869509},head="3377",tail="8"}, -- r145-highland-266
  {goal=1452,side=2,row=242,origin={6189.054726368159,-2543.283582089553,777,-320},target={6141.293532338309,-2567.164179104478,771,-323,670},bridge={774,-319,772,-322,21867,21901,8,2754869509},head="4277",tail="8"}, -- r145-highland-267
  {goal=1452,side=2,row=242,origin={6189.054726368159,-2567.164179104478,777,-323},target={6149.253731343284,-2559.203980099503,772,-322,666},bridge={774,-319,772,-322,21867,21901,8,2754869509},head="7377",tail=""}, -- r145-highland-268
  {goal=1452,side=1,row=243,origin={6173.134328358209,-2567.164179104478,775,-323},target={6141.293532338309,-2567.164179104478,771,-323,670},bridge={775,-320,772,-322,21867,21901,8,2536228664},head="1337",tail="8"}, -- r145-highland-269
  {goal=1452,side=1,row=243,origin={6197.014925373134,-2567.164179104478,778,-323},target={6141.293532338309,-2567.164179104478,771,-323,670},bridge={775,-320,772,-322,21867,21901,8,2536228664},head="777",tail="8"}, -- r145-highland-270
  {goal=1452,side=1,row=243,origin={6212.935323383084,-2567.164179104478,780,-323},target={6149.253731343284,-2559.203980099503,772,-322,666},bridge={775,-320,772,-322,21867,21901,8,2536228664},head="27727",tail=""}, -- r145-highland-271
  {goal=1452,side=2,row=243,origin={6189.054726368159,-2567.164179104478,777,-323},target={6141.293532338309,-2567.164179104478,771,-323,670},bridge={775,-320,772,-322,21867,21901,8,2536228664},head="737",tail="8"}, -- r145-highland-272
  {goal=1452,side=2,row=243,origin={6197.014925373134,-2559.203980099503,778,-322},target={6141.293532338309,-2567.164179104478,771,-323,670},bridge={775,-320,772,-322,21867,21901,8,2536228664},head="727",tail="8"}, -- r145-highland-273
  {goal=1452,side=2,row=243,origin={6204.975124378109,-2567.164179104478,779,-323},target={6149.253731343284,-2559.203980099503,772,-322,666},bridge={775,-320,772,-322,21867,21901,8,2536228664},head="7727",tail=""}, -- r145-highland-274
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins near independently surveyed local marsh,
-- coastal, upland and ridge paths in the seven listed outdoor charts. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1416]={
  {goal=1416,side=1,row=129,origin={234.8258706467662,-1134.328358208955,29,-143},target={202.9850746268657,-1094.52736318408,25,-138,64},bridge={29,-143,27,-141,14801,10661,14,2615404691},head="",tail="33378"}, -- r147-marsh-001
  {goal=1416,side=1,row=129,origin={234.8258706467662,-1134.328358208955,29,-143},target={202.9850746268657,-1078.606965174129,25,-136,70},bridge={29,-143,27,-141,14801,10661,14,2615404691},head="",tail="33377"}, -- r147-marsh-002
  {goal=1416,side=1,row=129,origin={234.8258706467662,-1126.36815920398,29,-142},target={218.9054726368159,-1078.606965174129,27,-136,70},bridge={29,-143,27,-141,14801,10661,14,2615404691},head="4",tail="33333"}, -- r147-marsh-003
  {goal=1416,side=2,row=129,origin={234.8258706467662,-1134.328358208955,29,-143},target={210.9452736318408,-1078.606965174129,26,-136,68},bridge={29,-143,27,-141,14801,10661,14,2615404691},head="",tail="33337"}, -- r147-marsh-004
  {goal=1416,side=2,row=129,origin={234.8258706467662,-1134.328358208955,29,-143},target={226.865671641791,-1078.606965174129,28,-136,70},bridge={29,-143,27,-141,14801,10661,14,2615404691},head="",tail="33335"}, -- r147-marsh-005
  {goal=1416,side=2,row=129,origin={234.8258706467662,-1126.36815920398,29,-142},target={218.9054726368159,-1086.567164179105,27,-137,70},bridge={29,-143,27,-141,14801,10661,14,2615404691},head="4",tail="3333"}, -- r147-marsh-006
  {goal=1416,side=1,row=130,origin={234.8258706467662,-1126.36815920398,29,-142},target={202.9850746268657,-1094.52736318408,25,-138,64},bridge={29,-143,27,-140,14801,10661,14,2678110089},head="4",tail="3378"}, -- r147-marsh-007
  {goal=1416,side=1,row=130,origin={234.8258706467662,-1126.36815920398,29,-142},target={202.9850746268657,-1078.606965174129,25,-136,70},bridge={29,-143,27,-140,14801,10661,14,2678110089},head="4",tail="3377"}, -- r147-marsh-008
  {goal=1416,side=1,row=130,origin={234.8258706467662,-1134.328358208955,29,-143},target={234.8258706467662,-1078.606965174129,29,-136,74},bridge={29,-143,27,-140,14801,10661,14,2678110089},head="",tail="33351"}, -- r147-marsh-009
  {goal=1416,side=2,row=130,origin={234.8258706467662,-1134.328358208955,29,-143},target={202.9850746268657,-1102.487562189055,25,-139,62},bridge={29,-143,27,-140,14801,10661,14,2678110089},head="",tail="33784"}, -- r147-marsh-010
  {goal=1416,side=2,row=130,origin={234.8258706467662,-1134.328358208955,29,-143},target={195.0248756218905,-1094.52736318408,24,-138,62},bridge={29,-143,27,-140,14801,10661,14,2678110089},head="",tail="33782"}, -- r147-marsh-011
  {goal=1416,side=2,row=130,origin={234.8258706467662,-1126.36815920398,29,-142},target={210.9452736318408,-1078.606965174129,26,-136,68},bridge={29,-143,27,-140,14801,10661,14,2678110089},head="4",tail="3337"}, -- r147-marsh-012
 },
 [1417]={
  {goal=1417,side=1,row=119,origin={-1476.616915422886,-1683.582089552239,-186,-212},target={-1436.81592039801,-1699.502487562189,-181,-214,48},bridge={-186,-211,-185,-212,12898,10661,7,3734679031},head="3",tail="1166"}, -- r147-marsh-013
  {goal=1417,side=1,row=119,origin={-1476.616915422886,-1683.582089552239,-186,-212},target={-1436.81592039801,-1667.661691542289,-181,-210,44},bridge={-186,-211,-185,-212,12898,10661,7,3734679031},head="3",tail="1155"}, -- r147-marsh-014
  {goal=1417,side=1,row=119,origin={-1484.577114427861,-1667.661691542289,-187,-210},target={-1444.776119402985,-1699.502487562189,-182,-214,48},bridge={-186,-211,-185,-212,12898,10661,7,3734679031},head="6",tail="1164"}, -- r147-marsh-015
  {goal=1417,side=2,row=119,origin={-1476.616915422886,-1675.621890547264,-186,-211},target={-1436.81592039801,-1659.701492537313,-181,-209,42},bridge={-186,-211,-185,-212,12898,10661,7,3734679031},head="",tail="11355"}, -- r147-marsh-016
  {goal=1417,side=2,row=119,origin={-1476.616915422886,-1675.621890547264,-186,-211},target={-1428.855721393035,-1667.661691542289,-180,-210,44},bridge={-186,-211,-185,-212,12898,10661,7,3734679031},head="",tail="11155"}, -- r147-marsh-017
  {goal=1417,side=2,row=119,origin={-1484.577114427861,-1667.661691542289,-187,-210},target={-1444.776119402985,-1667.661691542289,-182,-210,44},bridge={-186,-211,-185,-212,12898,10661,7,3734679031},head="6",tail="1135"}, -- r147-marsh-018
  {goal=1417,side=1,row=120,origin={-1476.616915422886,-1683.582089552239,-186,-212},target={-1444.776119402985,-1699.502487562189,-182,-214,48},bridge={-187,-211,-185,-212,12898,10661,11,2638018251},head="7",tail="1164"}, -- r147-marsh-019
  {goal=1417,side=1,row=120,origin={-1476.616915422886,-1683.582089552239,-186,-212},target={-1444.776119402985,-1667.661691542289,-182,-210,44},bridge={-187,-211,-185,-212,12898,10661,11,2638018251},head="7",tail="1135"}, -- r147-marsh-020
  {goal=1417,side=1,row=120,origin={-1476.616915422886,-1683.582089552239,-186,-212},target={-1436.81592039801,-1675.621890547264,-181,-211,46},bridge={-187,-211,-185,-212,12898,10661,11,2638018251},head="7",tail="1115"}, -- r147-marsh-021
  {goal=1417,side=2,row=120,origin={-1484.577114427861,-1675.621890547264,-187,-211},target={-1436.81592039801,-1659.701492537313,-181,-209,42},bridge={-187,-211,-185,-212,12898,10661,11,2638018251},head="",tail="11355"}, -- r147-marsh-022
  {goal=1417,side=2,row=120,origin={-1484.577114427861,-1675.621890547264,-187,-211},target={-1428.855721393035,-1667.661691542289,-180,-210,44},bridge={-187,-211,-185,-212,12898,10661,11,2638018251},head="",tail="11155"}, -- r147-marsh-023
  {goal=1417,side=2,row=120,origin={-1476.616915422886,-1683.582089552239,-186,-212},target={-1436.81592039801,-1691.542288557214,-181,-213,46},bridge={-187,-211,-185,-212,12898,10661,11,2638018251},head="7",tail="1116"}, -- r147-marsh-024
  {goal=1417,side=1,row=121,origin={-1404.97512437811,-1166.169154228856,-177,-147},target={-1404.97512437811,-1102.487562189055,-177,-139,36},bridge={-177,-146,-177,-143,12952,10661,12,1422519553},head="3",tail="3537"}, -- r147-marsh-025
  {goal=1417,side=1,row=121,origin={-1404.97512437811,-1166.169154228856,-177,-147},target={-1373.134328358209,-1150.248756218906,-173,-145,32},bridge={-177,-146,-177,-143,12952,10661,12,1422519553},head="3",tail="1166"}, -- r147-marsh-026
  {goal=1417,side=1,row=121,origin={-1404.97512437811,-1166.169154228856,-177,-147},target={-1373.134328358209,-1118.407960199005,-173,-141,36},bridge={-177,-146,-177,-143,12952,10661,12,1422519553},head="3",tail="1155"}, -- r147-marsh-027
  {goal=1417,side=2,row=121,origin={-1404.97512437811,-1166.169154228856,-177,-147},target={-1389.054726368159,-1102.487562189055,-175,-139,38},bridge={-177,-146,-177,-143,12952,10661,12,1422519553},head="3",tail="3535"}, -- r147-marsh-028
  {goal=1417,side=2,row=121,origin={-1412.935323383085,-1158.208955223881,-178,-146},target={-1404.97512437811,-1102.487562189055,-177,-139,36},bridge={-177,-146,-177,-143,12952,10661,12,1422519553},head="1",tail="3537"}, -- r147-marsh-029
  {goal=1417,side=2,row=121,origin={-1404.97512437811,-1166.169154228856,-177,-147},target={-1381.094527363184,-1158.208955223881,-174,-146,34},bridge={-177,-146,-177,-143,12952,10661,12,1422519553},head="3",tail="1664"}, -- r147-marsh-030
  {goal=1417,side=1,row=122,origin={-1404.97512437811,-1158.208955223881,-177,-146},target={-1381.094527363184,-1142.28855721393,-174,-144,34},bridge={-179,-145,-177,-143,12952,10661,14,186811960},head="72",tail="116"}, -- r147-marsh-031
  {goal=1417,side=1,row=122,origin={-1404.97512437811,-1158.208955223881,-177,-146},target={-1381.094527363184,-1126.36815920398,-174,-142,36},bridge={-179,-145,-177,-143,12952,10661,14,186811960},head="72",tail="115"}, -- r147-marsh-032
  {goal=1417,side=1,row=122,origin={-1404.97512437811,-1158.208955223881,-177,-146},target={-1397.014925373134,-1110.44776119403,-176,-140,38},bridge={-179,-145,-177,-143,12952,10661,14,186811960},head="72",tail="353"}, -- r147-marsh-033
  {goal=1417,side=2,row=122,origin={-1404.97512437811,-1166.169154228856,-177,-147},target={-1381.094527363184,-1134.328358208955,-174,-143,36},bridge={-179,-145,-177,-143,12952,10661,14,186811960},head="77",tail="111"}, -- r147-marsh-034
  {goal=1417,side=2,row=122,origin={-1412.935323383085,-1158.208955223881,-178,-146},target={-1373.134328358209,-1142.28855721393,-173,-144,32},bridge={-179,-145,-177,-143,12952,10661,14,186811960},head="7",tail="1116"}, -- r147-marsh-035
  {goal=1417,side=2,row=122,origin={-1412.935323383085,-1158.208955223881,-178,-146},target={-1373.134328358209,-1126.36815920398,-173,-142,36},bridge={-179,-145,-177,-143,12952,10661,14,186811960},head="7",tail="1115"}, -- r147-marsh-036
  {goal=1417,side=1,row=139,origin={-1126.36815920398,-3880.597014925373,-142,-488},target={-1142.28855721393,-3816.915422885572,-144,-480,190},bridge={-142,-489,-145,-484,13135,12246,13,651412575},head="4",tail="3353"}, -- r147-marsh-037
  {goal=1417,side=1,row=139,origin={-1126.36815920398,-3880.597014925373,-142,-488},target={-1142.28855721393,-3832.835820895522,-144,-482,188},bridge={-142,-489,-145,-484,13135,12246,13,651412575},head="4",tail="35"}, -- r147-marsh-038
  {goal=1417,side=1,row=139,origin={-1126.36815920398,-3880.597014925373,-142,-488},target={-1150.248756218906,-3840.796019900497,-145,-483,188},bridge={-142,-489,-145,-484,13135,12246,13,651412575},head="4",tail="3"}, -- r147-marsh-039
  {goal=1417,side=2,row=139,origin={-1126.36815920398,-3880.597014925373,-142,-488},target={-1142.28855721393,-3824.875621890547,-144,-481,186},bridge={-142,-489,-145,-484,13135,12246,13,651412575},head="4",tail="335"}, -- r147-marsh-040
  {goal=1417,side=2,row=139,origin={-1126.36815920398,-3880.597014925373,-142,-488},target={-1150.248756218906,-3832.835820895522,-145,-482,190},bridge={-142,-489,-145,-484,13135,12246,13,651412575},head="4",tail="33"}, -- r147-marsh-041
  {goal=1417,side=2,row=139,origin={-1126.36815920398,-3880.597014925373,-142,-488},target={-1150.248756218906,-3856.716417910448,-145,-485,190},bridge={-142,-489,-145,-484,13135,12246,13,651412575},head="4",tail="4"}, -- r147-marsh-042
  {goal=1417,side=1,row=140,origin={-855.7213930348258,-3785.074626865672,-108,-476},target={-839.8009950248756,-3761.194029850747,-106,-473,194},bridge={-108,-477,-106,-474,13351,13352,7,1796806438},head="4",tail="3"}, -- r147-marsh-043
  {goal=1417,side=2,row=140,origin={-855.7213930348258,-3785.074626865672,-108,-476},target={-839.8009950248756,-3769.154228855722,-106,-474,190},bridge={-108,-477,-106,-474,13351,13352,7,1796806438},head="4",tail=""}, -- r147-marsh-044
  {goal=1417,side=1,row=141,origin={-815.9203980099503,-2495.522388059701,-103,-314},target={-823.8805970149253,-2519.402985074627,-104,-317,120},bridge={-104,-314,-104,-316,13374,13409,7,2286944433},head="2",tail="4"}, -- r147-marsh-045
  {goal=1417,side=2,row=141,origin={-823.8805970149253,-2495.522388059701,-104,-314},target={-823.8805970149253,-2519.402985074627,-104,-317,120},bridge={-104,-314,-104,-316,13374,13409,7,2286944433},head="",tail="4"}, -- r147-marsh-046
 },
 [1424]={
  {goal=1424,side=1,row=123,origin={-258.7064676616915,298.5074626865672,-33,37},target={-202.9850746268657,322.3880597014925,-26,40,104},bridge={-32,37,-29,37,14137,10661,13,1426356567},head="1",tail="1535"}, -- r147-marsh-047
  {goal=1424,side=1,row=123,origin={-266.6666666666667,306.4676616915423,-34,38},target={-210.9452736318408,314.4278606965174,-27,39,106},bridge={-32,37,-29,37,14137,10661,13,1426356567},head="61",tail="153"}, -- r147-marsh-048
  {goal=1424,side=1,row=123,origin={-250.7462686567164,298.5074626865672,-32,37},target={-210.9452736318408,330.3482587064677,-27,41,106},bridge={-32,37,-29,37,14137,10661,13,1426356567},head="",tail="15333"}, -- r147-marsh-049
  {goal=1424,side=2,row=123,origin={-250.7462686567164,298.5074626865672,-32,37},target={-202.9850746268657,330.3482587064677,-26,41,104},bridge={-32,37,-29,37,14137,10661,13,1426356567},head="",tail="15335"}, -- r147-marsh-050
  {goal=1424,side=2,row=123,origin={-266.6666666666667,298.5074626865672,-34,37},target={-218.9054726368159,314.4278606965174,-28,39,108},bridge={-32,37,-29,37,14137,10661,13,1426356567},head="11",tail="157"}, -- r147-marsh-051
  {goal=1424,side=2,row=123,origin={-258.7064676616915,298.5074626865672,-33,37},target={-210.9452736318408,322.3880597014925,-27,40,106},bridge={-32,37,-29,37,14137,10661,13,1426356567},head="1",tail="1533"}, -- r147-marsh-052
  {goal=1424,side=1,row=124,origin={-266.6666666666667,306.4676616915423,-34,38},target={-210.9452736318408,322.3880597014925,-27,40,106},bridge={-33,37,-29,37,14137,10661,17,470315381},head="6",tail="1533"}, -- r147-marsh-053
  {goal=1424,side=1,row=124,origin={-250.7462686567164,298.5074626865672,-32,37},target={-202.9850746268657,322.3880597014925,-26,40,104},bridge={-33,37,-29,37,14137,10661,17,470315381},head="2",tail="1535"}, -- r147-marsh-054
  {goal=1424,side=1,row=124,origin={-258.7064676616915,298.5074626865672,-33,37},target={-210.9452736318408,330.3482587064677,-27,41,106},bridge={-33,37,-29,37,14137,10661,17,470315381},head="",tail="15333"}, -- r147-marsh-055
  {goal=1424,side=2,row=124,origin={-258.7064676616915,298.5074626865672,-33,37},target={-202.9850746268657,330.3482587064677,-26,41,104},bridge={-33,37,-29,37,14137,10661,17,470315381},head="",tail="15335"}, -- r147-marsh-056
  {goal=1424,side=2,row=124,origin={-266.6666666666667,298.5074626865672,-34,37},target={-210.9452736318408,322.3880597014925,-27,40,106},bridge={-33,37,-29,37,14137,10661,17,470315381},head="1",tail="1533"}, -- r147-marsh-057
  {goal=1424,side=2,row=124,origin={-250.7462686567164,298.5074626865672,-32,37},target={-210.9452736318408,322.3880597014925,-27,40,106},bridge={-33,37,-29,37,14137,10661,17,470315381},head="2",tail="1533"}, -- r147-marsh-058
  {goal=1424,side=1,row=125,origin={-266.6666666666667,298.5074626865672,-34,37},target={-202.9850746268657,322.3880597014925,-26,40,104},bridge={-32,37,-28,37,14137,10661,16,2844785734},head="11",tail="535"}, -- r147-marsh-059
  {goal=1424,side=1,row=125,origin={-250.7462686567164,298.5074626865672,-32,37},target={-195.0248756218905,338.3084577114428,-25,42,104},bridge={-32,37,-28,37,14137,10661,16,2844785734},head="",tail="53355"}, -- r147-marsh-060
  {goal=1424,side=1,row=125,origin={-250.7462686567164,298.5074626865672,-32,37},target={-187.0646766169154,330.3482587064677,-24,41,98},bridge={-32,37,-28,37,14137,10661,16,2844785734},head="",tail="53551"}, -- r147-marsh-061
  {goal=1424,side=2,row=125,origin={-266.6666666666667,306.4676616915423,-34,38},target={-202.9850746268657,322.3880597014925,-26,40,104},bridge={-32,37,-28,37,14137,10661,16,2844785734},head="61",tail="535"}, -- r147-marsh-062
  {goal=1424,side=2,row=125,origin={-258.7064676616915,298.5074626865672,-33,37},target={-195.0248756218905,330.3482587064677,-25,41,102},bridge={-32,37,-28,37,14137,10661,16,2844785734},head="1",tail="5355"}, -- r147-marsh-063
  {goal=1424,side=2,row=125,origin={-266.6666666666667,306.4676616915423,-34,38},target={-218.9054726368159,314.4278606965174,-28,39,108},bridge={-32,37,-28,37,14137,10661,16,2844785734},head="61",tail="57"}, -- r147-marsh-064
  {goal=1424,side=1,row=126,origin={11.94029850746269,-171.1442786069652,1,-22},target={-51.74129353233831,-202.9850746268657,-7,-26,134},bridge={1,-23,-3,-24,14518,10661,16,818522444},head="4",tail="2288"}, -- r147-marsh-065
  {goal=1424,side=1,row=126,origin={11.94029850746269,-171.1442786069652,1,-22},target={-51.74129353233831,-171.1442786069652,-7,-22,132},bridge={1,-23,-3,-24,14518,10661,16,818522444},head="4",tail="2277"}, -- r147-marsh-066
  {goal=1424,side=1,row=126,origin={11.94029850746269,-171.1442786069652,1,-22},target={-35.82089552238806,-218.9054726368159,-5,-28,138},bridge={1,-23,-3,-24,14518,10661,16,818522444},head="4",tail="4884"}, -- r147-marsh-067
  {goal=1424,side=2,row=126,origin={11.94029850746269,-171.1442786069652,1,-22},target={-35.82089552238806,-155.2238805970149,-5,-20,130},bridge={1,-23,-3,-24,14518,10661,16,818522444},head="4",tail="7337"}, -- r147-marsh-068
  {goal=1424,side=2,row=126,origin={11.94029850746269,-171.1442786069652,1,-22},target={-19.90049751243781,-155.2238805970149,-3,-20,130},bridge={1,-23,-3,-24,14518,10661,16,818522444},head="4",tail="7335"}, -- r147-marsh-069
  {goal=1424,side=2,row=126,origin={11.94029850746269,-179.1044776119403,1,-23},target={-59.70149253731343,-202.9850746268657,-8,-26,134},bridge={1,-23,-3,-24,14518,10661,16,818522444},head="",tail="22288"}, -- r147-marsh-070
  {goal=1424,side=1,row=127,origin={11.94029850746269,-171.1442786069652,1,-22},target={-51.74129353233831,-210.9452736318408,-7,-27,134},bridge={1,-23,-3,-25,14518,10661,16,3703399332},head="4",tail="2288"}, -- r147-marsh-071
  {goal=1424,side=1,row=127,origin={11.94029850746269,-171.1442786069652,1,-22},target={-51.74129353233831,-179.1044776119403,-7,-23,132},bridge={1,-23,-3,-25,14518,10661,16,3703399332},head="4",tail="2277"}, -- r147-marsh-072
  {goal=1424,side=1,row=127,origin={11.94029850746269,-171.1442786069652,1,-22},target={-35.82089552238806,-163.18407960199,-5,-21,130},bridge={1,-23,-3,-25,14518,10661,16,3703399332},head="4",tail="3737"}, -- r147-marsh-073
  {goal=1424,side=2,row=127,origin={11.94029850746269,-179.1044776119403,1,-23},target={-59.70149253731343,-210.9452736318408,-8,-27,134},bridge={1,-23,-3,-25,14518,10661,16,3703399332},head="",tail="22288"}, -- r147-marsh-074
  {goal=1424,side=2,row=127,origin={11.94029850746269,-179.1044776119403,1,-23},target={-59.70149253731343,-179.1044776119403,-8,-23,132},bridge={1,-23,-3,-25,14518,10661,16,3703399332},head="",tail="22277"}, -- r147-marsh-075
  {goal=1424,side=2,row=127,origin={11.94029850746269,-179.1044776119403,1,-23},target={-35.82089552238806,-155.2238805970149,-5,-20,130},bridge={1,-23,-3,-25,14518,10661,16,3703399332},head="",tail="37337"}, -- r147-marsh-076
  {goal=1424,side=1,row=128,origin={11.94029850746269,-179.1044776119403,1,-23},target={-51.74129353233831,-202.9850746268657,-7,-26,134},bridge={1,-22,-3,-24,14518,10661,19,651859738},head="3",tail="2288"}, -- r147-marsh-077
  {goal=1424,side=1,row=128,origin={11.94029850746269,-179.1044776119403,1,-23},target={-51.74129353233831,-171.1442786069652,-7,-22,132},bridge={1,-22,-3,-24,14518,10661,19,651859738},head="3",tail="2277"}, -- r147-marsh-078
  {goal=1424,side=1,row=128,origin={11.94029850746269,-179.1044776119403,1,-23},target={-35.82089552238806,-218.9054726368159,-5,-28,138},bridge={1,-22,-3,-24,14518,10661,19,651859738},head="3",tail="4884"}, -- r147-marsh-079
  {goal=1424,side=2,row=128,origin={11.94029850746269,-179.1044776119403,1,-23},target={-19.90049751243781,-155.2238805970149,-3,-20,130},bridge={1,-22,-3,-24,14518,10661,19,651859738},head="3",tail="7335"}, -- r147-marsh-080
  {goal=1424,side=2,row=128,origin={11.94029850746269,-171.1442786069652,1,-22},target={-59.70149253731343,-202.9850746268657,-8,-26,134},bridge={1,-22,-3,-24,14518,10661,19,651859738},head="",tail="22288"}, -- r147-marsh-081
  {goal=1424,side=2,row=128,origin={11.94029850746269,-171.1442786069652,1,-22},target={-59.70149253731343,-171.1442786069652,-8,-22,132},bridge={1,-22,-3,-24,14518,10661,19,651859738},head="",tail="22277"}, -- r147-marsh-082
 },
 [1434]={
  {goal=1434,side=1,row=166,origin={-11769.15422885572,-218.9054726368159,-1479,-28},target={-11824.87562189055,-226.865671641791,-1486,-29,16},bridge={-1479,-27,-1482,-27,1412,964,4,972573701},head="3",tail="2828"}, -- r147-marsh-083
  {goal=1434,side=1,row=166,origin={-11769.15422885572,-218.9054726368159,-1479,-28},target={-11824.87562189055,-210.9452736318408,-1486,-27,18},bridge={-1479,-27,-1482,-27,1412,964,4,972573701},head="3",tail="2827"}, -- r147-marsh-084
  {goal=1434,side=1,row=166,origin={-11769.15422885572,-218.9054726368159,-1479,-28},target={-11808.9552238806,-242.7860696517413,-1484,-31,18},bridge={-1479,-27,-1482,-27,1412,964,4,972573701},head="3",tail="4488"}, -- r147-marsh-085
  {goal=1434,side=2,row=166,origin={-11769.15422885572,-218.9054726368159,-1479,-28},target={-11777.1144278607,-179.1044776119403,-1480,-23,20},bridge={-1479,-27,-1482,-27,1412,964,4,972573701},head="3",tail="3355"}, -- r147-marsh-086
  {goal=1434,side=2,row=166,origin={-11769.15422885572,-210.9452736318408,-1479,-27},target={-11808.9552238806,-250.7462686567164,-1484,-32,18},bridge={-1479,-27,-1482,-27,1412,964,4,972573701},head="",tail="44488"}, -- r147-marsh-087
  {goal=1434,side=2,row=166,origin={-11769.15422885572,-210.9452736318408,-1479,-27},target={-11808.9552238806,-171.1442786069652,-1484,-22,14},bridge={-1479,-27,-1482,-27,1412,964,4,972573701},head="",tail="33377"}, -- r147-marsh-088
  {goal=1434,side=1,row=167,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11355.22388059702,-831.8407960199005,-1427,-105,162},bridge={-1426,-100,-1426,-104,1905,1893,7,345980756},head="4",tail="8"}, -- r147-marsh-089
  {goal=1434,side=1,row=167,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11355.22388059702,-815.9203980099503,-1427,-103,158},bridge={-1426,-100,-1426,-104,1905,1893,7,345980756},head="4",tail="7"}, -- r147-marsh-090
  {goal=1434,side=1,row=167,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11347.26368159204,-823.8805970149253,-1426,-104,160},bridge={-1426,-100,-1426,-104,1905,1893,7,345980756},head="4",tail=""}, -- r147-marsh-091
  {goal=1434,side=2,row=167,origin={-11347.26368159204,-784.0796019900498,-1426,-99},target={-11355.22388059702,-823.8805970149253,-1427,-104,160},bridge={-1426,-100,-1426,-104,1905,1893,7,345980756},head="4",tail="2"}, -- r147-marsh-092
  {goal=1434,side=1,row=170,origin={-11450.74626865672,-179.1044776119403,-1439,-23},target={-11395.02487562189,-107.4626865671642,-1432,-14,86},bridge={-1439,-22,-1434,-18,1705,1767,15,2442305472},head="3",tail="5533"}, -- r147-marsh-093
  {goal=1434,side=1,row=170,origin={-11450.74626865672,-171.1442786069652,-1439,-22},target={-11387.06467661692,-99.50248756218906,-1431,-13,86},bridge={-1439,-22,-1434,-18,1705,1767,15,2442305472},head="",tail="55335"}, -- r147-marsh-094
  {goal=1434,side=1,row=170,origin={-11450.74626865672,-171.1442786069652,-1439,-22},target={-11379.10447761194,-115.4228855721393,-1430,-15,84},bridge={-1439,-22,-1434,-18,1705,1767,15,2442305472},head="",tail="55356"}, -- r147-marsh-095
  {goal=1434,side=2,row=170,origin={-11458.70646766169,-179.1044776119403,-1440,-23},target={-11395.02487562189,-107.4626865671642,-1432,-14,86},bridge={-1439,-22,-1434,-18,1705,1767,15,2442305472},head="5",tail="5533"}, -- r147-marsh-096
  {goal=1434,side=2,row=170,origin={-11450.74626865672,-171.1442786069652,-1439,-22},target={-11387.06467661692,-107.4626865671642,-1431,-14,84},bridge={-1439,-22,-1434,-18,1705,1767,15,2442305472},head="",tail="5535"}, -- r147-marsh-097
  {goal=1434,side=2,row=170,origin={-11450.74626865672,-171.1442786069652,-1439,-22},target={-11387.06467661692,-91.54228855721394,-1431,-12,88},bridge={-1439,-22,-1434,-18,1705,1767,15,2442305472},head="",tail="553353"}, -- r147-marsh-098
  {goal=1434,side=1,row=174,origin={-11554.22885572139,879.6019900497513,-1452,110},target={-11570.14925373134,927.363184079602,-1454,116,46},bridge={-1455,112,-1454,114,1551,1557,7,974766131},head="277",tail="33"}, -- r147-marsh-099
  {goal=1434,side=1,row=174,origin={-11570.14925373134,887.5621890547263,-1454,111},target={-11578.10945273632,943.2835820895523,-1455,118,40},bridge={-1455,112,-1454,114,1551,1557,7,974766131},head="7",tail="3337"}, -- r147-marsh-100
  {goal=1434,side=1,row=174,origin={-11554.22885572139,871.6417910447761,-1452,109},target={-11562.18905472637,919.4029850746269,-1453,115,54},bridge={-1455,112,-1454,114,1551,1557,7,974766131},head="777",tail="5"}, -- r147-marsh-101
  {goal=1434,side=2,row=174,origin={-11562.18905472637,879.6019900497513,-1453,110},target={-11570.14925373134,935.3233830845771,-1454,117,44},bridge={-1455,112,-1454,114,1551,1557,7,974766131},head="77",tail="333"}, -- r147-marsh-102
  {goal=1434,side=2,row=174,origin={-11562.18905472637,879.6019900497513,-1453,110},target={-11554.22885572139,927.363184079602,-1452,116,56},bridge={-1455,112,-1454,114,1551,1557,7,974766131},head="77",tail="55"}, -- r147-marsh-103
  {goal=1434,side=2,row=174,origin={-11554.22885572139,871.6417910447761,-1452,109},target={-11570.14925373134,927.363184079602,-1454,116,46},bridge={-1455,112,-1454,114,1551,1557,7,974766131},head="777",tail="33"}, -- r147-marsh-104
  {goal=1434,side=1,row=175,origin={-11578.10945273632,895.5223880597015,-1455,112},target={-11657.71144278607,903.4825870646766,-1465,113,4},bridge={-1456,112,-1461,115,1551,964,14,3843500275},head="2",tail="2882"}, -- r147-marsh-105
  {goal=1434,side=1,row=175,origin={-11562.18905472637,879.6019900497513,-1453,110},target={-11641.79104477612,919.4029850746269,-1463,115,4},bridge={-1456,112,-1461,115,1551,964,14,3843500275},head="772",tail="22"}, -- r147-marsh-106
  {goal=1434,side=1,row=175,origin={-11578.10945273632,895.5223880597015,-1455,112},target={-11641.79104477612,887.5621890547263,-1463,111,4},bridge={-1456,112,-1461,115,1551,964,14,3843500275},head="2",tail="8448"}, -- r147-marsh-107
  {goal=1434,side=2,row=175,origin={-11554.22885572139,879.6019900497513,-1452,110},target={-11633.83084577114,919.4029850746269,-1462,115,6},bridge={-1456,112,-1461,115,1551,964,14,3843500275},head="2772",tail="2"}, -- r147-marsh-108
  {goal=1434,side=2,row=175,origin={-11578.10945273632,895.5223880597015,-1455,112},target={-11625.87064676617,887.5621890547263,-1461,111,4},bridge={-1456,112,-1461,115,1551,964,14,3843500275},head="2",tail="8446"}, -- r147-marsh-109
  {goal=1434,side=2,row=175,origin={-11554.22885572139,879.6019900497513,-1452,110},target={-11625.87064676617,927.363184079602,-1461,116,6},bridge={-1456,112,-1461,115,1551,964,14,3843500275},head="2772",tail="3"}, -- r147-marsh-110
  {goal=1434,side=1,row=177,origin={-11450.74626865672,401.9900497512438,-1439,50},target={-11450.74626865672,449.7512437810946,-1439,56,120},bridge={-1441,52,-1441,56,1698,1708,5,2538132355},head="77",tail="56"}, -- r147-marsh-111
  {goal=1434,side=1,row=177,origin={-11458.70646766169,417.9104477611941,-1440,52},target={-11434.82587064677,449.7512437810946,-1437,56,126},bridge={-1441,52,-1441,56,1698,1708,5,2538132355},head="2",tail="5161"}, -- r147-marsh-112
  {goal=1434,side=1,row=177,origin={-11466.66666666667,425.8706467661692,-1441,53},target={-11434.82587064677,449.7512437810946,-1437,56,126},bridge={-1441,52,-1441,56,1698,1708,5,2538132355},head="4",tail="5161"}, -- r147-marsh-113
  {goal=1434,side=2,row=177,origin={-11466.66666666667,409.9502487562189,-1441,51},target={-11434.82587064677,449.7512437810946,-1437,56,126},bridge={-1441,52,-1441,56,1698,1708,5,2538132355},head="3",tail="5161"}, -- r147-marsh-114
  {goal=1434,side=2,row=177,origin={-11450.74626865672,401.9900497512438,-1439,50},target={-11450.74626865672,457.7114427860697,-1439,57,120},bridge={-1441,52,-1441,56,1698,1708,5,2538132355},head="77",tail="51"}, -- r147-marsh-115
  {goal=1434,side=2,row=177,origin={-11450.74626865672,401.9900497512438,-1439,50},target={-11458.70646766169,449.7512437810946,-1440,56,118},bridge={-1441,52,-1441,56,1698,1708,5,2538132355},head="77",tail="54"}, -- r147-marsh-116
  {goal=1434,side=1,row=180,origin={-11562.18905472637,911.4427860696518,-1453,114},target={-11641.79104477612,911.4427860696518,-1463,114,4},bridge={-1454,115,-1461,115,1557,964,17,360140157},head="383",tail="28"}, -- r147-marsh-117
  {goal=1434,side=1,row=180,origin={-11562.18905472637,911.4427860696518,-1453,114},target={-11641.79104477612,927.363184079602,-1463,116,4},bridge={-1454,115,-1461,115,1557,964,17,360140157},head="383",tail="27"}, -- r147-marsh-118
  {goal=1434,side=1,row=180,origin={-11554.22885572139,927.363184079602,-1452,116},target={-11633.83084577114,895.5223880597015,-1462,112,4},bridge={-1454,115,-1461,115,1557,964,17,360140157},head="28",tail="844"}, -- r147-marsh-119
  {goal=1434,side=2,row=180,origin={-11570.14925373134,911.4427860696518,-1454,114},target={-11657.71144278607,903.4825870646766,-1465,113,4},bridge={-1454,115,-1461,115,1557,964,17,360140157},head="3",tail="2882"}, -- r147-marsh-120
  {goal=1434,side=2,row=180,origin={-11570.14925373134,927.363184079602,-1454,116},target={-11657.71144278607,903.4825870646766,-1465,113,4},bridge={-1454,115,-1461,115,1557,964,17,360140157},head="4",tail="2882"}, -- r147-marsh-121
  {goal=1434,side=2,row=180,origin={-11562.18905472637,911.4427860696518,-1453,114},target={-11633.83084577114,903.4825870646766,-1462,113,6},bridge={-1454,115,-1461,115,1557,964,17,360140157},head="383",tail="84"}, -- r147-marsh-122
 },
 [1435]={
  {goal=1435,side=1,row=196,origin={-10360.19900497512,-2479.601990049751,-1302,-312},target={-10376.11940298507,-2447.761194029851,-1304,-308,50},bridge={-1303,-314,-1305,-311,3056,23,3,4088345324},head="48",tail="335"}, -- r147-marsh-123
  {goal=1435,side=1,row=196,origin={-10368.1592039801,-2511.442786069652,-1303,-316},target={-10407.96019900498,-2487.562189054726,-1308,-313,36},bridge={-1303,-314,-1305,-311,3056,23,3,4088345324},head="33",tail="288"}, -- r147-marsh-124
  {goal=1435,side=1,row=196,origin={-10376.11940298507,-2511.442786069652,-1304,-316},target={-10376.11940298507,-2447.761194029851,-1304,-308,50},bridge={-1303,-314,-1305,-311,3056,23,3,4088345324},head="53",tail="335"}, -- r147-marsh-125
  {goal=1435,side=2,row=196,origin={-10368.1592039801,-2495.522388059701,-1303,-314},target={-10423.88059701493,-2487.562189054726,-1310,-313,34},bridge={-1303,-314,-1305,-311,3056,23,3,4088345324},head="",tail="28822"}, -- r147-marsh-126
  {goal=1435,side=2,row=196,origin={-10360.19900497512,-2479.601990049751,-1302,-312},target={-10400,-2455.721393034826,-1307,-309,48},bridge={-1303,-314,-1305,-311,3056,23,3,4088345324},head="48",tail="372"}, -- r147-marsh-127
  {goal=1435,side=2,row=196,origin={-10368.1592039801,-2511.442786069652,-1303,-316},target={-10400,-2495.522388059701,-1307,-314,34},bridge={-1303,-314,-1305,-311,3056,23,3,4088345324},head="33",tail="488"}, -- r147-marsh-128
  {goal=1435,side=1,row=197,origin={-10630.84577114428,-2766.169154228856,-1336,-348},target={-10567.16417910448,-2734.328358208955,-1328,-344,26},bridge={-1336,-348,-1333,-346,2723,23,11,3664123412},head="",tail="11155"}, -- r147-marsh-129
  {goal=1435,side=1,row=197,origin={-10630.84577114428,-2766.169154228856,-1336,-348},target={-10606.96517412935,-2790.049751243781,-1333,-351,30},bridge={-1336,-348,-1333,-346,2723,23,11,3664123412},head="",tail="46448"}, -- r147-marsh-130
  {goal=1435,side=1,row=197,origin={-10646.76616915423,-2766.169154228856,-1338,-348},target={-10591.0447761194,-2774.129353233831,-1331,-349,28},bridge={-1336,-348,-1333,-346,2723,23,11,3664123412},head="11",tail="466"}, -- r147-marsh-131
  {goal=1435,side=2,row=197,origin={-10630.84577114428,-2774.129353233831,-1336,-349},target={-10591.0447761194,-2782.089552238806,-1331,-350,28},bridge={-1336,-348,-1333,-346,2723,23,11,3664123412},head="3",tail="4646"}, -- r147-marsh-132
  {goal=1435,side=2,row=197,origin={-10638.80597014925,-2766.169154228856,-1337,-348},target={-10591.0447761194,-2782.089552238806,-1331,-350,28},bridge={-1336,-348,-1333,-346,2723,23,11,3664123412},head="1",tail="4646"}, -- r147-marsh-133
  {goal=1435,side=2,row=197,origin={-10646.76616915423,-2766.169154228856,-1338,-348},target={-10575.12437810945,-2750.248756218905,-1329,-346,28},bridge={-1336,-348,-1333,-346,2723,23,11,3664123412},head="11",tail="1111"}, -- r147-marsh-134
  {goal=1435,side=1,row=198,origin={-10001.99004975124,-2901.492537313433,-1257,-365},target={-9946.268656716418,-2853.731343283582,-1250,-359,104},bridge={-1256,-364,-1251,-362,3313,3365,6,4146247774},head="5",tail="557"}, -- r147-marsh-135
  {goal=1435,side=1,row=198,origin={-10009.95024875622,-2901.492537313433,-1258,-365},target={-9930.348258706468,-2869.651741293532,-1248,-361,116},bridge={-1256,-364,-1251,-362,3313,3365,6,4146247774},head="51",tail="115"}, -- r147-marsh-136
  {goal=1435,side=1,row=198,origin={-9994.029850746268,-2893.532338308458,-1256,-364},target={-9914.427860696518,-2861.691542288557,-1246,-360,122},bridge={-1256,-364,-1251,-362,3313,3365,6,4146247774},head="",tail="11515"}, -- r147-marsh-137
  {goal=1435,side=2,row=198,origin={-10001.99004975124,-2893.532338308458,-1257,-364},target={-9930.348258706468,-2853.731343283582,-1248,-359,114},bridge={-1256,-364,-1251,-362,3313,3365,6,4146247774},head="1",tail="5531"}, -- r147-marsh-138
  {goal=1435,side=2,row=198,origin={-10017.91044776119,-2909.452736318408,-1259,-366},target={-9938.308457711442,-2877.611940298507,-1249,-362,114},bridge={-1256,-364,-1251,-362,3313,3365,6,4146247774},head="551",tail="11"}, -- r147-marsh-139
  {goal=1435,side=2,row=198,origin={-10001.99004975124,-2901.492537313433,-1257,-365},target={-9922.388059701492,-2869.651741293532,-1247,-361,120},bridge={-1256,-364,-1251,-362,3313,3365,6,4146247774},head="5",tail="1151"}, -- r147-marsh-140
  {goal=1435,side=1,row=201,origin={-10463.6815920398,-4015.920398009951,-1315,-505},target={-10519.40298507463,-4031.840796019901,-1322,-507,22},bridge={-1315,-507,-1319,-509,2959,2838,6,253789339},head="44",tail="277"}, -- r147-marsh-141
  {goal=1435,side=1,row=201,origin={-10471.64179104478,-4023.880597014926,-1316,-506},target={-10503.48258706468,-4079.601990049751,-1320,-513,22},bridge={-1315,-507,-1319,-509,2959,2838,6,253789339},head="6",tail="4448"}, -- r147-marsh-142
  {goal=1435,side=1,row=201,origin={-10471.64179104478,-4023.880597014926,-1316,-506},target={-10527.3631840796,-4055.721393034826,-1323,-510,22},bridge={-1315,-507,-1319,-509,2959,2838,6,253789339},head="6",tail="2282"}, -- r147-marsh-143
  {goal=1435,side=2,row=201,origin={-10463.6815920398,-4031.840796019901,-1315,-507},target={-10535.32338308458,-4063.681592039801,-1324,-511,22},bridge={-1315,-507,-1319,-509,2959,2838,6,253789339},head="",tail="22828"}, -- r147-marsh-144
  {goal=1435,side=2,row=201,origin={-10455.72139303483,-4000,-1314,-503},target={-10503.48258706468,-4039.800995024876,-1320,-508,22},bridge={-1315,-507,-1319,-509,2959,2838,6,253789339},head="4844",tail="7"}, -- r147-marsh-145
  {goal=1435,side=2,row=201,origin={-10463.6815920398,-4031.840796019901,-1315,-507},target={-10527.3631840796,-4071.641791044776,-1323,-512,24},bridge={-1315,-507,-1319,-509,2959,2838,6,253789339},head="",tail="22884"}, -- r147-marsh-146
  {goal=1435,side=1,row=202,origin={-10200.99502487562,-2957.213930348259,-1282,-372},target={-10216.91542288557,-2901.492537313433,-1284,-365,22},bridge={-1282,-368,-1283,-365,3182,3018,7,3685163067},head="3735",tail="2"}, -- r147-marsh-147
  {goal=1435,side=1,row=202,origin={-10208.9552238806,-2933.333333333333,-1283,-369},target={-10216.91542288557,-2869.651741293532,-1284,-361,24},bridge={-1282,-368,-1283,-365,3182,3018,7,3685163067},head="5",tail="3337"}, -- r147-marsh-148
  {goal=1435,side=1,row=202,origin={-10208.9552238806,-2933.333333333333,-1283,-369},target={-10200.99502487562,-2869.651741293532,-1282,-361,22},bridge={-1282,-368,-1283,-365,3182,3018,7,3685163067},head="5",tail="3335"}, -- r147-marsh-149
  {goal=1435,side=2,row=202,origin={-10208.9552238806,-2941.293532338309,-1283,-370},target={-10216.91542288557,-2877.611940298507,-1284,-362,24},bridge={-1282,-368,-1283,-365,3182,3018,7,3685163067},head="35",tail="337"}, -- r147-marsh-150
  {goal=1435,side=2,row=202,origin={-10208.9552238806,-2941.293532338309,-1283,-370},target={-10200.99502487562,-2877.611940298507,-1282,-362,22},bridge={-1282,-368,-1283,-365,3182,3018,7,3685163067},head="35",tail="335"}, -- r147-marsh-151
  {goal=1435,side=2,row=202,origin={-10208.9552238806,-2941.293532338309,-1283,-370},target={-10232.83582089552,-2909.452736318408,-1286,-366,22},bridge={-1282,-368,-1283,-365,3182,3018,7,3685163067},head="35",tail="228"}, -- r147-marsh-152
  {goal=1435,side=1,row=203,origin={-9898.507462686568,-3816.915422885572,-1244,-480},target={-9898.507462686568,-3745.273631840796,-1244,-471,22},bridge={-1243,-476,-1243,-472,3404,23,5,3264552565},head="5333",tail="7"}, -- r147-marsh-153
  {goal=1435,side=1,row=203,origin={-9890.547263681592,-3785.074626865672,-1243,-476},target={-9850.746268656716,-3769.154228855722,-1238,-474,26},bridge={-1243,-476,-1243,-472,3404,23,5,3264552565},head="",tail="11166"}, -- r147-marsh-154
  {goal=1435,side=1,row=203,origin={-9874.626865671642,-3800.995024875622,-1241,-478},target={-9866.666666666666,-3753.233830845771,-1240,-472,24},bridge={-1243,-476,-1243,-472,3404,23,5,3264552565},head="77",tail="111"}, -- r147-marsh-155
  {goal=1435,side=2,row=203,origin={-9890.547263681592,-3785.074626865672,-1243,-476},target={-9850.746268656716,-3737.313432835821,-1238,-470,28},bridge={-1243,-476,-1243,-472,3404,23,5,3264552565},head="",tail="11155"}, -- r147-marsh-156
  {goal=1435,side=2,row=203,origin={-9890.547263681592,-3808.955223880597,-1243,-479},target={-9906.467661691542,-3753.233830845771,-1245,-472,20},bridge={-1243,-476,-1243,-472,3404,23,5,3264552565},head="333",tail="78"}, -- r147-marsh-157
  {goal=1435,side=2,row=203,origin={-9890.547263681592,-3808.955223880597,-1243,-479},target={-9874.626865671642,-3737.313432835821,-1241,-470,22},bridge={-1243,-476,-1243,-472,3404,23,5,3264552565},head="333",tail="55"}, -- r147-marsh-158
 },
 [1445]={
  {goal=1445,side=1,row=155,origin={-4843.781094527363,-4175.124378109453,-609,-525},target={-4827.860696517413,-4191.044776119403,-607,-527,234},bridge={-609,-524,-607,-523,6936,6849,12,971405230},head="3",tail="6448"}, -- r147-marsh-159
  {goal=1445,side=1,row=155,origin={-4843.781094527363,-4175.124378109453,-609,-525},target={-4811.940298507463,-4191.044776119403,-605,-527,230},bridge={-609,-524,-607,-523,6936,6849,12,971405230},head="3",tail="6446"}, -- r147-marsh-160
  {goal=1445,side=1,row=155,origin={-4843.781094527363,-4167.164179104478,-609,-524},target={-4819.900497512438,-4199.004975124378,-606,-528,228},bridge={-609,-524,-607,-523,6936,6849,12,971405230},head="",tail="64444"}, -- r147-marsh-161
  {goal=1445,side=2,row=155,origin={-4843.781094527363,-4167.164179104478,-609,-524},target={-4827.860696517413,-4199.004975124378,-607,-528,232},bridge={-609,-524,-607,-523,6936,6849,12,971405230},head="",tail="64448"}, -- r147-marsh-162
  {goal=1445,side=2,row=155,origin={-4843.781094527363,-4167.164179104478,-609,-524},target={-4811.940298507463,-4199.004975124378,-605,-528,226},bridge={-609,-524,-607,-523,6936,6849,12,971405230},head="",tail="64464"}, -- r147-marsh-163
  {goal=1445,side=2,row=155,origin={-4843.781094527363,-4175.124378109453,-609,-525},target={-4819.900497512438,-4191.044776119403,-606,-527,232},bridge={-609,-524,-607,-523,6936,6849,12,971405230},head="3",tail="6444"}, -- r147-marsh-164
  {goal=1445,side=1,row=156,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3872.636815920398,-2583.084577114428,-487,-325,182},bridge={-488,-332,-489,-329,8318,7973,3,488262486},head="2",tail="3535"}, -- r147-marsh-165
  {goal=1445,side=1,row=156,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3920.398009950249,-2614.925373134328,-493,-329,196},bridge={-488,-332,-489,-329,8318,7973,3,488262486},head="2",tail="7822"}, -- r147-marsh-166
  {goal=1445,side=1,row=156,origin={-3880.597014925373,-2638.805970149254,-488,-332},target={-3928.358208955224,-2606.965174129353,-494,-328,200},bridge={-488,-332,-489,-329,8318,7973,3,488262486},head="",tail="78227"}, -- r147-marsh-167
  {goal=1445,side=2,row=156,origin={-3880.597014925373,-2638.805970149254,-488,-332},target={-3864.676616915423,-2583.084577114428,-486,-325,182},bridge={-488,-332,-489,-329,8318,7973,3,488262486},head="",tail="35351"}, -- r147-marsh-168
  {goal=1445,side=2,row=156,origin={-3880.597014925373,-2638.805970149254,-488,-332},target={-3928.358208955224,-2614.925373134328,-494,-329,196},bridge={-488,-332,-489,-329,8318,7973,3,488262486},head="",tail="78222"}, -- r147-marsh-169
  {goal=1445,side=2,row=156,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3920.398009950249,-2606.965174129353,-493,-328,198},bridge={-488,-332,-489,-329,8318,7973,3,488262486},head="2",tail="7827"}, -- r147-marsh-170
  {goal=1445,side=1,row=157,origin={-3880.597014925373,-2638.805970149254,-488,-332},target={-3968.159203980099,-2654.726368159204,-499,-334,168},bridge={-488,-332,-498,-332,8318,8150,20,1964542502},head="",tail="48"}, -- r147-marsh-171
  {goal=1445,side=1,row=157,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3960.199004975124,-2646.766169154229,-498,-333,170},bridge={-488,-332,-498,-332,8318,8150,20,1964542502},head="2",tail="4"}, -- r147-marsh-172
  {goal=1445,side=2,row=157,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3960.199004975124,-2638.805970149254,-498,-332,174},bridge={-488,-332,-498,-332,8318,8150,20,1964542502},head="2",tail=""}, -- r147-marsh-173
  {goal=1445,side=1,row=158,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3960.199004975124,-2575.124378109453,-498,-324,226},bridge={-488,-332,-499,-325,8318,8191,14,3930906781},head="2",tail="5"}, -- r147-marsh-174
  {goal=1445,side=1,row=158,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3976.119402985075,-2583.084577114428,-500,-325,230},bridge={-488,-332,-499,-325,8318,8191,14,3930906781},head="2",tail="2"}, -- r147-marsh-175
  {goal=1445,side=2,row=158,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3968.159203980099,-2575.124378109453,-499,-324,228},bridge={-488,-332,-499,-325,8318,8191,14,3930906781},head="2",tail="3"}, -- r147-marsh-176
  {goal=1445,side=2,row=158,origin={-3872.636815920398,-2638.805970149254,-487,-332},target={-3960.199004975124,-2583.084577114428,-498,-325,226},bridge={-488,-332,-499,-325,8318,8191,14,3930906781},head="2",tail="1"}, -- r147-marsh-177
  {goal=1445,side=2,row=158,origin={-3880.597014925373,-2638.805970149254,-488,-332},target={-3976.119402985075,-2583.084577114428,-500,-325,230},bridge={-488,-332,-499,-325,8318,8191,14,3930906781},head="",tail="2"}, -- r147-marsh-178
  {goal=1445,side=1,row=165,origin={-5241.79104477612,-3617.910447761194,-659,-455},target={-5233.830845771145,-3546.268656716418,-658,-446,192},bridge={-659,-455,-658,-451,6308,6320,9,1664440832},head="",tail="33357"}, -- r147-marsh-179
  {goal=1445,side=1,row=165,origin={-5249.751243781095,-3617.910447761194,-660,-455},target={-5225.87064676617,-3554.228855721393,-657,-447,194},bridge={-659,-455,-658,-451,6308,6320,9,1664440832},head="1",tail="3335"}, -- r147-marsh-180
  {goal=1445,side=1,row=165,origin={-5241.79104477612,-3625.870646766169,-659,-456},target={-5225.87064676617,-3554.228855721393,-657,-447,194},bridge={-659,-455,-658,-451,6308,6320,9,1664440832},head="3",tail="3335"}, -- r147-marsh-181
  {goal=1445,side=2,row=165,origin={-5249.751243781095,-3617.910447761194,-660,-455},target={-5241.79104477612,-3562.189054726368,-659,-448,196},bridge={-659,-455,-658,-451,6308,6320,9,1664440832},head="1",tail="3332"}, -- r147-marsh-182
  {goal=1445,side=2,row=165,origin={-5241.79104477612,-3625.870646766169,-659,-456},target={-5241.79104477612,-3562.189054726368,-659,-448,196},bridge={-659,-455,-658,-451,6308,6320,9,1664440832},head="3",tail="3332"}, -- r147-marsh-183
  {goal=1445,side=2,row=165,origin={-5249.751243781095,-3617.910447761194,-660,-455},target={-5233.830845771145,-3546.268656716418,-658,-446,192},bridge={-659,-455,-658,-451,6308,6320,9,1664440832},head="1",tail="33357"}, -- r147-marsh-184
  {goal=1445,side=1,row=166,origin={-3793.034825870647,-2654.726368159204,-477,-334},target={-3800.995024875622,-2606.965174129353,-478,-328,150},bridge={-479,-334,-479,-331,8399,8357,2,418716227},head="22",tail="533"}, -- r147-marsh-185
  {goal=1445,side=1,row=166,origin={-3808.955223880597,-2654.726368159204,-479,-334},target={-3800.995024875622,-2591.044776119403,-478,-326,148},bridge={-479,-334,-479,-331,8399,8357,2,418716227},head="",tail="53333"}, -- r147-marsh-186
  {goal=1445,side=1,row=166,origin={-3793.034825870647,-2654.726368159204,-477,-334},target={-3793.034825870647,-2614.925373134328,-477,-329,148},bridge={-479,-334,-479,-331,8399,8357,2,418716227},head="22",tail="55"}, -- r147-marsh-187
  {goal=1445,side=2,row=166,origin={-3800.995024875622,-2654.726368159204,-478,-334},target={-3800.995024875622,-2599.004975124378,-478,-327,150},bridge={-479,-334,-479,-331,8399,8357,2,418716227},head="2",tail="5333"}, -- r147-marsh-188
  {goal=1445,side=2,row=166,origin={-3808.955223880597,-2654.726368159204,-479,-334},target={-3808.955223880597,-2583.084577114428,-479,-325,150},bridge={-479,-334,-479,-331,8399,8357,2,418716227},head="",tail="533337"}, -- r147-marsh-189
  {goal=1445,side=2,row=166,origin={-3793.034825870647,-2654.726368159204,-477,-334},target={-3793.034825870647,-2622.885572139303,-477,-330,148},bridge={-479,-334,-479,-331,8399,8357,2,418716227},head="22",tail="15"}, -- r147-marsh-190
  {goal=1445,side=1,row=169,origin={-5241.79104477612,-3721.393034825871,-659,-468},target={-5201.990049751244,-3761.194029850747,-654,-473,212},bridge={-657,-468,-654,-470,6306,6350,9,3288145582},head="11",tail="444"}, -- r147-marsh-191
  {goal=1445,side=1,row=169,origin={-5233.830845771145,-3713.432835820895,-658,-467},target={-5201.990049751244,-3761.194029850747,-654,-473,212},bridge={-657,-468,-654,-470,6306,6350,9,3288145582},head="6",tail="444"}, -- r147-marsh-192
  {goal=1445,side=1,row=169,origin={-5225.87064676617,-3721.393034825871,-657,-468},target={-5201.990049751244,-3761.194029850747,-654,-473,212},bridge={-657,-468,-654,-470,6306,6350,9,3288145582},head="",tail="444"}, -- r147-marsh-193
  {goal=1445,side=2,row=169,origin={-5233.830845771145,-3721.393034825871,-658,-468},target={-5201.990049751244,-3761.194029850747,-654,-473,212},bridge={-657,-468,-654,-470,6306,6350,9,3288145582},head="1",tail="444"}, -- r147-marsh-194
  {goal=1445,side=2,row=169,origin={-5241.79104477612,-3721.393034825871,-659,-468},target={-5201.990049751244,-3745.273631840796,-654,-471,212},bridge={-657,-468,-654,-470,6306,6350,9,3288145582},head="11",tail="4"}, -- r147-marsh-195
  {goal=1445,side=2,row=169,origin={-5233.830845771145,-3713.432835820895,-658,-467},target={-5201.990049751244,-3745.273631840796,-654,-471,212},bridge={-657,-468,-654,-470,6306,6350,9,3288145582},head="6",tail="4"}, -- r147-marsh-196
  {goal=1445,side=1,row=170,origin={-5241.79104477612,-3721.393034825871,-659,-468},target={-5209.950248756219,-3793.034825870647,-655,-477,194},bridge={-658,-468,-658,-474,6306,6319,5,247391051},head="1",tail="4661"}, -- r147-marsh-197
  {goal=1445,side=1,row=170,origin={-5225.87064676617,-3721.393034825871,-657,-468},target={-5209.950248756219,-3793.034825870647,-655,-477,194},bridge={-658,-468,-658,-474,6306,6319,5,247391051},head="2",tail="4661"}, -- r147-marsh-198
  {goal=1445,side=1,row=170,origin={-5233.830845771145,-3713.432835820895,-658,-467},target={-5209.950248756219,-3793.034825870647,-655,-477,194},bridge={-658,-468,-658,-474,6306,6319,5,247391051},head="4",tail="4661"}, -- r147-marsh-199
  {goal=1445,side=2,row=170,origin={-5233.830845771145,-3721.393034825871,-658,-468},target={-5201.990049751244,-3793.034825870647,-654,-477,198},bridge={-658,-468,-658,-474,6306,6319,5,247391051},head="",tail="46611"}, -- r147-marsh-200
  {goal=1445,side=2,row=170,origin={-5233.830845771145,-3713.432835820895,-658,-467},target={-5217.910447761195,-3793.034825870647,-656,-477,194},bridge={-658,-468,-658,-474,6306,6319,5,247391051},head="4",tail="466"}, -- r147-marsh-201
  {goal=1445,side=2,row=170,origin={-5241.79104477612,-3721.393034825871,-659,-468},target={-5217.910447761195,-3793.034825870647,-656,-477,194},bridge={-658,-468,-658,-474,6306,6319,5,247391051},head="1",tail="466"}, -- r147-marsh-202
  {goal=1445,side=1,row=181,origin={-3968.159203980099,-2575.124378109453,-499,-324},target={-3920.398009950249,-2583.084577114428,-493,-325,208},bridge={-499,-325,-496,-322,8191,7973,4,3790745401},head="4",tail="4661"}, -- r147-marsh-203
  {goal=1445,side=1,row=181,origin={-3960.199004975124,-2583.084577114428,-498,-325},target={-3920.398009950249,-2583.084577114428,-493,-325,208},bridge={-499,-325,-496,-322,8191,7973,4,3790745401},head="2",tail="4661"}, -- r147-marsh-204
  {goal=1445,side=1,row=181,origin={-3976.119402985075,-2583.084577114428,-500,-325},target={-3920.398009950249,-2583.084577114428,-493,-325,208},bridge={-499,-325,-496,-322,8191,7973,4,3790745401},head="1",tail="4661"}, -- r147-marsh-205
  {goal=1445,side=2,row=181,origin={-3968.159203980099,-2583.084577114428,-499,-325},target={-3912.437810945274,-2583.084577114428,-492,-325,206},bridge={-499,-325,-496,-322,8191,7973,4,3790745401},head="",tail="46611"}, -- r147-marsh-206
  {goal=1445,side=2,row=181,origin={-3968.159203980099,-2575.124378109453,-499,-324},target={-3928.358208955224,-2591.044776119403,-494,-326,206},bridge={-499,-325,-496,-322,8191,7973,4,3790745401},head="4",tail="4664"}, -- r147-marsh-207
  {goal=1445,side=2,row=181,origin={-3960.199004975124,-2583.084577114428,-498,-325},target={-3928.358208955224,-2591.044776119403,-494,-326,206},bridge={-499,-325,-496,-322,8191,7973,4,3790745401},head="2",tail="4664"}, -- r147-marsh-208
  {goal=1445,side=1,row=183,origin={-3976.119402985075,-2654.726368159204,-500,-334},target={-3920.398009950249,-2646.766169154229,-493,-333,182},bridge={-498,-332,-495,-332,8150,7973,2,608459992},head="153",tail="16"}, -- r147-marsh-209
  {goal=1445,side=1,row=183,origin={-3976.119402985075,-2654.726368159204,-500,-334},target={-3936.318407960199,-2654.726368159204,-495,-334,186},bridge={-498,-332,-495,-332,8150,7973,2,608459992},head="153",tail="44"}, -- r147-marsh-210
  {goal=1445,side=1,row=183,origin={-3976.119402985075,-2654.726368159204,-500,-334},target={-3928.358208955224,-2638.805970149254,-494,-332,184},bridge={-498,-332,-495,-332,8150,7973,2,608459992},head="153",tail="1"}, -- r147-marsh-211
  {goal=1445,side=2,row=183,origin={-3976.119402985075,-2654.726368159204,-500,-334},target={-3928.358208955224,-2646.766169154229,-494,-333,182},bridge={-498,-332,-495,-332,8150,7973,2,608459992},head="153",tail="6"}, -- r147-marsh-212
  {goal=1445,side=2,row=183,origin={-3968.159203980099,-2654.726368159204,-499,-334},target={-3936.318407960199,-2654.726368159204,-495,-334,186},bridge={-498,-332,-495,-332,8150,7973,2,608459992},head="53",tail="44"}, -- r147-marsh-213
  {goal=1445,side=2,row=183,origin={-3976.119402985075,-2654.726368159204,-500,-334},target={-3936.318407960199,-2638.805970149254,-495,-332,182},bridge={-498,-332,-495,-332,8150,7973,2,608459992},head="153",tail=""}, -- r147-marsh-214
  {goal=1445,side=1,row=184,origin={-3976.119402985075,-2654.726368159204,-500,-334},target={-3976.119402985075,-2622.885572139303,-500,-330,190},bridge={-498,-332,-500,-329,8150,8119,7,3036244805},head="153",tail="81"}, -- r147-marsh-215
  {goal=1445,side=1,row=184,origin={-3976.119402985075,-2654.726368159204,-500,-334},target={-3992.039800995025,-2614.925373134328,-502,-329,202},bridge={-498,-332,-500,-329,8150,8119,7,3036244805},head="153",tail="22"}, -- r147-marsh-216
  {goal=1445,side=1,row=184,origin={-3968.159203980099,-2654.726368159204,-499,-334},target={-4007.960199004975,-2614.925373134328,-504,-329,210},bridge={-498,-332,-500,-329,8150,8119,7,3036244805},head="53",tail="2222"}, -- r147-marsh-217
  {goal=1445,side=2,row=184,origin={-3968.159203980099,-2654.726368159204,-499,-334},target={-4000,-2614.925373134328,-503,-329,206},bridge={-498,-332,-500,-329,8150,8119,7,3036244805},head="53",tail="222"}, -- r147-marsh-218
  {goal=1445,side=2,row=184,origin={-3960.199004975124,-2646.766169154229,-498,-333},target={-4007.960199004975,-2614.925373134328,-504,-329,210},bridge={-498,-332,-500,-329,8150,8119,7,3036244805},head="3",tail="2222"}, -- r147-marsh-219
  {goal=1445,side=2,row=184,origin={-3976.119402985075,-2654.726368159204,-500,-334},target={-3984.07960199005,-2622.885572139303,-501,-330,194},bridge={-498,-332,-500,-329,8150,8119,7,3036244805},head="153",tail="8"}, -- r147-marsh-220
  {goal=1445,side=1,row=185,origin={-4119.402985074627,-2829.850746268657,-518,-356},target={-4079.601990049751,-2782.089552238806,-513,-350,34},bridge={-518,-351,-513,-350,7945,5422,5,3789359272},head="53733",tail=""}, -- r147-marsh-221
  {goal=1445,side=1,row=185,origin={-4111.442786069651,-2813.930348258707,-517,-354},target={-4063.681592039801,-2790.049751243781,-511,-351,34},bridge={-518,-351,-513,-350,7945,5422,5,3789359272},head="733",tail="61"}, -- r147-marsh-222
  {goal=1445,side=1,row=185,origin={-4095.522388059701,-2813.930348258707,-515,-354},target={-4079.601990049751,-2790.049751243781,-513,-351,30},bridge={-518,-351,-513,-350,7945,5422,5,3789359272},head="2773",tail="4"}, -- r147-marsh-223
  {goal=1445,side=2,row=185,origin={-4111.442786069651,-2821.890547263682,-517,-355},target={-4071.641791044776,-2790.049751243781,-512,-351,32},bridge={-518,-351,-513,-350,7945,5422,5,3789359272},head="3733",tail="6"}, -- r147-marsh-224
  {goal=1445,side=2,row=185,origin={-4087.562189054726,-2813.930348258707,-514,-354},target={-4079.601990049751,-2782.089552238806,-513,-350,34},bridge={-518,-351,-513,-350,7945,5422,5,3789359272},head="22773",tail=""}, -- r147-marsh-225
  {goal=1445,side=2,row=185,origin={-4119.402985074627,-2798.009950248756,-518,-352},target={-4047.761194029851,-2782.089552238806,-509,-350,32},bridge={-518,-351,-513,-350,7945,5422,5,3789359272},head="3",tail="6151"}, -- r147-marsh-226
 },
 [2482]={
  {goal=2482,side=1,row=176,origin={4788.059701492537,-3522.388059701493,601,-443},target={4835.820895522388,-3570.149253731343,607,-449,1152},bridge={601,-444,607,-448,20230,20307,9,3027800567},head="4",tail="4"}, -- r147-marsh-227
  {goal=2482,side=1,row=176,origin={4788.059701492537,-3522.388059701493,601,-443},target={4835.820895522388,-3554.228855721393,607,-447,1152},bridge={601,-444,607,-448,20230,20307,9,3027800567},head="4",tail="3"}, -- r147-marsh-228
  {goal=2482,side=2,row=176,origin={4788.059701492537,-3522.388059701493,601,-443},target={4835.820895522388,-3562.189054726368,607,-448,1154},bridge={601,-444,607,-448,20230,20307,9,3027800567},head="4",tail=""}, -- r147-marsh-229
  {goal=2482,side=1,row=177,origin={5130.348258706468,-2734.328358208955,644,-344},target={5178.109452736318,-2782.089552238806,650,-350,1566},bridge={645,-344,650,-347,20796,20852,13,1919460083},head="1",tail="444"}, -- r147-marsh-230
  {goal=2482,side=1,row=177,origin={5130.348258706468,-2734.328358208955,644,-344},target={5178.109452736318,-2766.169154228856,650,-348,1562},bridge={645,-344,650,-347,20796,20852,13,1919460083},head="1",tail="4"}, -- r147-marsh-231
  {goal=2482,side=2,row=177,origin={5130.348258706468,-2734.328358208955,644,-344},target={5178.109452736318,-2774.129353233831,650,-349,1562},bridge={645,-344,650,-347,20796,20852,13,1919460083},head="1",tail="44"}, -- r147-marsh-232
  {goal=2482,side=2,row=177,origin={5130.348258706468,-2734.328358208955,644,-344},target={5178.109452736318,-2758.208955223881,650,-347,1562},bridge={645,-344,650,-347,20796,20852,13,1919460083},head="1",tail=""}, -- r147-marsh-233
  {goal=2482,side=1,row=178,origin={5289.55223880597,-3785.074626865672,664,-476},target={5321.393034825871,-3800.995024875622,668,-478,1660},bridge={665,-476,667,-478,20999,21028,9,569547198},head="1",tail="1"}, -- r147-marsh-234
  {goal=2482,side=2,row=178,origin={5289.55223880597,-3785.074626865672,664,-476},target={5313.432835820896,-3800.995024875622,667,-478,1662},bridge={665,-476,667,-478,20999,21028,9,569547198},head="1",tail=""}, -- r147-marsh-235
  {goal=2482,side=1,row=179,origin={5687.562189054726,-2853.731343283582,714,-359},target={5711.442786069651,-2901.492537313433,717,-365,1586},bridge={714,-360,716,-363,21428,21441,7,574264554},head="4",tail="46"}, -- r147-marsh-236
  {goal=2482,side=1,row=179,origin={5687.562189054726,-2853.731343283582,714,-359},target={5703.482587064676,-2893.532338308458,716,-364,1588},bridge={714,-360,716,-363,21428,21441,7,574264554},head="4",tail="4"}, -- r147-marsh-237
  {goal=2482,side=2,row=179,origin={5687.562189054726,-2861.691542288557,714,-360},target={5711.442786069651,-2901.492537313433,717,-365,1586},bridge={714,-360,716,-363,21428,21441,7,574264554},head="",tail="46"}, -- r147-marsh-238
  {goal=2482,side=2,row=179,origin={5687.562189054726,-2853.731343283582,714,-359},target={5703.482587064676,-2885.572139303483,716,-363,1586},bridge={714,-360,716,-363,21428,21441,7,574264554},head="4",tail=""}, -- r147-marsh-239
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins around independently surveyed upland and coastal
-- paths in the six listed outdoor charts. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1418]={
  {goal=1418,side=1,row=88,origin={-7192.039800995025,-3156.218905472637,-904,-397},target={-7168.1592039801,-3084.577114427861,-901,-388,274},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="53",tail="533"}, -- r150-upland-093
  {goal=1418,side=1,row=88,origin={-7184.07960199005,-3148.258706467662,-903,-396},target={-7160.199004975125,-3076.616915422886,-900,-387,272},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="3",tail="5335"}, -- r150-upland-094
  {goal=1418,side=1,row=88,origin={-7200,-3180.099502487562,-905,-400},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="53533",tail=""}, -- r150-upland-095
  {goal=1418,side=2,row=88,origin={-7184.07960199005,-3140.298507462687,-903,-395},target={-7160.199004975125,-3068.656716417911,-900,-386,276},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="",tail="53353"}, -- r150-upland-096
  {goal=1418,side=2,row=88,origin={-7200,-3156.218905472637,-905,-397},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="153",tail="54"}, -- r150-upland-097
  {goal=1418,side=2,row=88,origin={-7200,-3156.218905472637,-905,-397},target={-7168.1592039801,-3092.537313432836,-901,-389,274},bridge={-903,-395,-902,-391,6736,23,17,828231633},head="153",tail="53"}, -- r150-upland-098
  {goal=1418,side=1,row=89,origin={-7192.039800995025,-3156.218905472637,-904,-397},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="53",tail="338"}, -- r150-upland-099
  {goal=1418,side=1,row=89,origin={-7200,-3164.179104477612,-905,-398},target={-7168.1592039801,-3100.497512437811,-901,-390,272},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="553",tail="33"}, -- r150-upland-100
  {goal=1418,side=1,row=89,origin={-7200,-3148.258706467662,-905,-396},target={-7168.1592039801,-3092.537313432836,-901,-389,274},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="113",tail="333"}, -- r150-upland-101
  {goal=1418,side=2,row=89,origin={-7192.039800995025,-3148.258706467662,-904,-396},target={-7168.1592039801,-3084.577114427861,-901,-388,274},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="13",tail="3333"}, -- r150-upland-102
  {goal=1418,side=2,row=89,origin={-7184.07960199005,-3156.218905472637,-903,-397},target={-7168.1592039801,-3084.577114427861,-901,-388,274},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="33",tail="3333"}, -- r150-upland-103
  {goal=1418,side=2,row=89,origin={-7207.960199004975,-3172.139303482587,-906,-399},target={-7168.1592039801,-3108.457711442786,-901,-391,270},bridge={-903,-395,-901,-392,6736,23,14,1105068116},head="5553",tail="3"}, -- r150-upland-104
  {goal=1418,side=1,row=90,origin={-7200,-3156.218905472637,-905,-397},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="153",tail="38"}, -- r150-upland-105
  {goal=1418,side=1,row=90,origin={-7192.039800995025,-3164.179104477612,-904,-398},target={-7176.119402985075,-3108.457711442786,-902,-391,276},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="533",tail="38"}, -- r150-upland-106
  {goal=1418,side=1,row=90,origin={-7200,-3164.179104477612,-905,-398},target={-7168.1592039801,-3092.537313432836,-901,-389,274},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="553",tail="33"}, -- r150-upland-107
  {goal=1418,side=2,row=90,origin={-7207.960199004975,-3164.179104477612,-906,-398},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="5153",tail="4"}, -- r150-upland-108
  {goal=1418,side=2,row=90,origin={-7207.960199004975,-3164.179104477612,-906,-398},target={-7168.1592039801,-3100.497512437811,-901,-390,272},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="5153",tail="3"}, -- r150-upland-109
  {goal=1418,side=2,row=90,origin={-7200,-3172.139303482587,-905,-399},target={-7168.1592039801,-3116.417910447761,-901,-392,270},bridge={-903,-395,-901,-391,6736,23,17,3160322464},head="5533",tail="4"}, -- r150-upland-110
  {goal=1418,side=1,row=92,origin={-7287.562189054726,-2320.398009950249,-916,-292},target={-7231.840796019901,-2320.398009950249,-909,-292,246},bridge={-913,-291,-911,-293,6774,23,26,2695290783},head="151",tail="15"}, -- r150-upland-111
  {goal=1418,side=1,row=92,origin={-7287.562189054726,-2304.477611940299,-916,-290},target={-7231.840796019901,-2320.398009950249,-909,-292,246},bridge={-913,-291,-911,-293,6774,23,26,2695290783},head="161",tail="15"}, -- r150-upland-112
  {goal=1418,side=1,row=92,origin={-7295.522388059701,-2312.437810945274,-917,-291},target={-7239.800995024876,-2328.358208955224,-910,-293,246},bridge={-913,-291,-911,-293,6774,23,26,2695290783},head="6151",tail="1"}, -- r150-upland-113
  {goal=1418,side=2,row=92,origin={-7287.562189054726,-2328.358208955224,-916,-293},target={-7231.840796019901,-2328.358208955224,-909,-293,244},bridge={-913,-291,-911,-293,6774,23,26,2695290783},head="551",tail="11"}, -- r150-upland-114
  {goal=1418,side=2,row=92,origin={-7287.562189054726,-2312.437810945274,-916,-291},target={-7231.840796019901,-2328.358208955224,-909,-293,244},bridge={-913,-291,-911,-293,6774,23,26,2695290783},head="651",tail="11"}, -- r150-upland-115
  {goal=1418,side=2,row=92,origin={-7303.482587064676,-2312.437810945274,-918,-291},target={-7247.761194029851,-2328.358208955224,-911,-293,246},bridge={-913,-291,-911,-293,6774,23,26,2695290783},head="61151",tail=""}, -- r150-upland-116
  {goal=1418,side=1,row=93,origin={-7112.437810945274,-3617.910447761194,-894,-455},target={-7072.636815920398,-3570.149253731343,-889,-449,242},bridge={-894,-455,-893,-453,7112,23,31,2627159569},head="",tail="5555"}, -- r150-upland-117
  {goal=1418,side=1,row=93,origin={-7120.398009950249,-3625.870646766169,-895,-456},target={-7080.597014925374,-3578.109452736318,-890,-450,242},bridge={-894,-455,-893,-453,7112,23,31,2627159569},head="5",tail="555"}, -- r150-upland-118
  {goal=1418,side=1,row=93,origin={-7120.398009950249,-3625.870646766169,-895,-456},target={-7080.597014925374,-3625.870646766169,-890,-456,242},bridge={-894,-455,-893,-453,7112,23,31,2627159569},head="5",tail="666"}, -- r150-upland-119
  {goal=1418,side=2,row=93,origin={-7112.437810945274,-3617.910447761194,-894,-455},target={-7072.636815920398,-3633.830845771144,-889,-457,242},bridge={-894,-455,-893,-453,7112,23,31,2627159569},head="",tail="6666"}, -- r150-upland-120
  {goal=1418,side=2,row=93,origin={-7120.398009950249,-3633.830845771144,-895,-457},target={-7080.597014925374,-3609.950248756219,-890,-454,242},bridge={-894,-455,-893,-453,7112,23,31,2627159569},head="53",tail="116"}, -- r150-upland-121
  {goal=1418,side=2,row=93,origin={-7120.398009950249,-3633.830845771144,-895,-457},target={-7080.597014925374,-3594.029850746269,-890,-452,242},bridge={-894,-455,-893,-453,7112,23,31,2627159569},head="53",tail="115"}, -- r150-upland-122
  {goal=1418,side=1,row=94,origin={-7120.398009950249,-3633.830845771144,-895,-457},target={-7088.557213930349,-3633.830845771144,-891,-457,246},bridge={-894,-455,-892,-454,7112,23,27,1126171475},head="53",tail="644"}, -- r150-upland-123
  {goal=1418,side=1,row=94,origin={-7120.398009950249,-3633.830845771144,-895,-457},target={-7072.636815920398,-3617.910447761194,-889,-455,242},bridge={-894,-455,-892,-454,7112,23,27,1126171475},head="53",tail="116"}, -- r150-upland-124
  {goal=1418,side=1,row=94,origin={-7120.398009950249,-3633.830845771144,-895,-457},target={-7072.636815920398,-3601.990049751244,-889,-453,242},bridge={-894,-455,-892,-454,7112,23,27,1126171475},head="53",tail="115"}, -- r150-upland-125
  {goal=1418,side=2,row=94,origin={-7112.437810945274,-3633.830845771144,-894,-457},target={-7080.597014925374,-3633.830845771144,-890,-457,244},bridge={-894,-455,-892,-454,7112,23,27,1126171475},head="33",tail="646"}, -- r150-upland-126
  {goal=1418,side=2,row=94,origin={-7112.437810945274,-3633.830845771144,-894,-457},target={-7072.636815920398,-3625.870646766169,-889,-456,242},bridge={-894,-455,-892,-454,7112,23,27,1126171475},head="33",tail="166"}, -- r150-upland-127
  {goal=1418,side=2,row=94,origin={-7112.437810945274,-3633.830845771144,-894,-457},target={-7072.636815920398,-3594.029850746269,-889,-452,242},bridge={-894,-455,-892,-454,7112,23,27,1126171475},head="33",tail="155"}, -- r150-upland-128
  {goal=1418,side=1,row=95,origin={-7120.398009950249,-3633.830845771144,-895,-457},target={-7088.557213930349,-3625.870646766169,-891,-456,244},bridge={-894,-455,-892,-453,7112,23,31,3882600336},head="53",tail="464"}, -- r150-upland-129
  {goal=1418,side=1,row=95,origin={-7120.398009950249,-3633.830845771144,-895,-457},target={-7072.636815920398,-3609.950248756219,-889,-454,242},bridge={-894,-455,-892,-453,7112,23,31,3882600336},head="53",tail="116"}, -- r150-upland-130
  {goal=1418,side=1,row=95,origin={-7120.398009950249,-3633.830845771144,-895,-457},target={-7072.636815920398,-3594.029850746269,-889,-452,242},bridge={-894,-455,-892,-453,7112,23,31,3882600336},head="53",tail="115"}, -- r150-upland-131
  {goal=1418,side=2,row=95,origin={-7112.437810945274,-3633.830845771144,-894,-457},target={-7080.597014925374,-3625.870646766169,-890,-456,242},bridge={-894,-455,-892,-453,7112,23,31,3882600336},head="33",tail="466"}, -- r150-upland-132
  {goal=1418,side=2,row=95,origin={-7112.437810945274,-3633.830845771144,-894,-457},target={-7072.636815920398,-3617.910447761194,-889,-455,242},bridge={-894,-455,-892,-453,7112,23,31,3882600336},head="33",tail="166"}, -- r150-upland-133
  {goal=1418,side=2,row=95,origin={-7120.398009950249,-3625.870646766169,-895,-456},target={-7088.557213930349,-3633.830845771144,-891,-457,246},bridge={-894,-455,-892,-453,7112,23,31,3882600336},head="5",tail="4644"}, -- r150-upland-134
  {goal=1418,side=1,row=96,origin={-6953.233830845771,-3896.517412935324,-874,-490},target={-6945.273631840796,-3928.358208955224,-873,-494,264},bridge={-876,-490,-875,-491,7237,23,5,1629740080},head="22",tail="466"}, -- r150-upland-135
  {goal=1418,side=1,row=96,origin={-6969.154228855721,-3888.557213930349,-876,-489},target={-6945.273631840796,-3936.318407960199,-873,-495,264},bridge={-876,-490,-875,-491,7237,23,5,1629740080},head="4",tail="4466"}, -- r150-upland-136
  {goal=1418,side=1,row=96,origin={-6953.233830845771,-3896.517412935324,-874,-490},target={-6985.074626865672,-3920.398009950249,-878,-493,266},bridge={-876,-490,-875,-491,7237,23,5,1629740080},head="22",tail="288"}, -- r150-upland-137
  {goal=1418,side=2,row=96,origin={-6961.194029850746,-3896.517412935324,-875,-490},target={-6945.273631840796,-3936.318407960199,-873,-495,264},bridge={-876,-490,-875,-491,7237,23,5,1629740080},head="2",tail="4466"}, -- r150-upland-138
  {goal=1418,side=2,row=96,origin={-6969.154228855721,-3880.597014925373,-876,-488},target={-6945.273631840796,-3928.358208955224,-873,-494,264},bridge={-876,-490,-875,-491,7237,23,5,1629740080},head="44",tail="466"}, -- r150-upland-139
  {goal=1418,side=2,row=96,origin={-6953.233830845771,-3896.517412935324,-874,-490},target={-6977.114427860697,-3928.358208955224,-877,-494,264},bridge={-876,-490,-875,-491,7237,23,5,1629740080},head="22",tail="488"}, -- r150-upland-140
  {goal=1418,side=1,row=97,origin={-6969.154228855721,-3888.557213930349,-876,-489},target={-6961.194029850746,-3936.318407960199,-875,-495,264},bridge={-875,-490,-876,-491,7237,23,5,3191072720},head="6",tail="4446"}, -- r150-upland-141
  {goal=1418,side=1,row=97,origin={-6953.233830845771,-3896.517412935324,-874,-490},target={-6953.233830845771,-3936.318407960199,-874,-495,264},bridge={-875,-490,-876,-491,7237,23,5,3191072720},head="2",tail="4466"}, -- r150-upland-142
  {goal=1418,side=1,row=97,origin={-6969.154228855721,-3880.597014925373,-876,-488},target={-6945.273631840796,-3912.437810945274,-873,-492,266},bridge={-875,-490,-876,-491,7237,23,5,3191072720},head="46",tail="116"}, -- r150-upland-143
  {goal=1418,side=2,row=97,origin={-6969.154228855721,-3896.517412935324,-876,-490},target={-6953.233830845771,-3936.318407960199,-874,-495,264},bridge={-875,-490,-876,-491,7237,23,5,3191072720},head="1",tail="4466"}, -- r150-upland-144
  {goal=1418,side=2,row=97,origin={-6969.154228855721,-3880.597014925373,-876,-488},target={-6961.194029850746,-3928.358208955224,-875,-494,264},bridge={-875,-490,-876,-491,7237,23,5,3191072720},head="46",tail="446"}, -- r150-upland-145
  {goal=1418,side=2,row=97,origin={-6969.154228855721,-3888.557213930349,-876,-489},target={-7000.995024875622,-3912.437810945274,-880,-492,266},bridge={-875,-490,-876,-491,7237,23,5,3191072720},head="6",tail="8222"}, -- r150-upland-146
  {goal=1418,side=1,row=98,origin={-6969.154228855721,-3872.636815920398,-876,-487},target={-6961.194029850746,-3904.477611940299,-875,-491,268},bridge={-875,-490,-874,-491,7237,23,5,24394265},head="8416",tail="2"}, -- r150-upland-147
  {goal=1418,side=1,row=98,origin={-6969.154228855721,-3872.636815920398,-876,-487},target={-6953.233830845771,-3912.437810945274,-874,-492,266},bridge={-875,-490,-874,-491,7237,23,5,24394265},head="8416",tail="4"}, -- r150-upland-148
  {goal=1418,side=1,row=98,origin={-6977.114427860697,-3888.557213930349,-877,-489},target={-6977.114427860697,-3912.437810945274,-877,-492,266},bridge={-875,-490,-874,-491,7237,23,5,24394265},head="16",tail="228"}, -- r150-upland-149
  {goal=1418,side=2,row=98,origin={-6977.114427860697,-3880.597014925373,-877,-488},target={-6969.154228855721,-3912.437810945274,-876,-492,266},bridge={-875,-490,-874,-491,7237,23,5,24394265},head="416",tail="28"}, -- r150-upland-150
  {goal=1418,side=2,row=98,origin={-6977.114427860697,-3880.597014925373,-877,-488},target={-6961.194029850746,-3920.398009950249,-875,-493,266},bridge={-875,-490,-874,-491,7237,23,5,24394265},head="416",tail="48"}, -- r150-upland-151
  {goal=1418,side=2,row=98,origin={-6977.114427860697,-3880.597014925373,-877,-488},target={-6945.273631840796,-3920.398009950249,-873,-493,266},bridge={-875,-490,-874,-491,7237,23,5,24394265},head="416",tail="46"}, -- r150-upland-152
  {goal=1418,side=1,row=99,origin={-6889.55223880597,-4127.363184079602,-866,-519},target={-6833.830845771145,-4111.442786069651,-859,-517,264},bridge={-865,-520,-862,-520,7368,23,13,1548307307},head="6",tail="555"}, -- r150-upland-153
  {goal=1418,side=1,row=99,origin={-6881.592039800995,-4135.323383084577,-865,-520},target={-6825.87064676617,-4103.482587064676,-858,-516,264},bridge={-865,-520,-862,-520,7368,23,13,1548307307},head="",tail="5555"}, -- r150-upland-154
  {goal=1418,side=1,row=99,origin={-6889.55223880597,-4127.363184079602,-866,-519},target={-6833.830845771145,-4159.203980099503,-859,-523,268},bridge={-865,-520,-862,-520,7368,23,13,1548307307},head="6",tail="666"}, -- r150-upland-155
  {goal=1418,side=2,row=99,origin={-6881.592039800995,-4135.323383084577,-865,-520},target={-6825.87064676617,-4167.164179104478,-858,-524,266},bridge={-865,-520,-862,-520,7368,23,13,1548307307},head="",tail="6666"}, -- r150-upland-156
  {goal=1418,side=2,row=99,origin={-6881.592039800995,-4119.402985074627,-865,-518},target={-6833.830845771145,-4151.243781094528,-859,-522,266},bridge={-865,-520,-862,-520,7368,23,13,1548307307},head="44",tail="166"}, -- r150-upland-157
  {goal=1418,side=2,row=99,origin={-6881.592039800995,-4119.402985074627,-865,-518},target={-6833.830845771145,-4119.402985074627,-859,-518,264},bridge={-865,-520,-862,-520,7368,23,13,1548307307},head="44",tail="155"}, -- r150-upland-158
  {goal=1418,side=1,row=100,origin={-6881.592039800995,-4135.323383084577,-865,-520},target={-6849.751243781095,-4127.363184079602,-861,-519,266},bridge={-865,-518,-863,-516,7368,23,29,2913646989},head="33",tail="646"}, -- r150-upland-159
  {goal=1418,side=1,row=100,origin={-6889.55223880597,-4127.363184079602,-866,-519},target={-6857.71144278607,-4135.323383084577,-862,-520,268},bridge={-865,-518,-863,-516,7368,23,29,2913646989},head="5",tail="6444"}, -- r150-upland-160
  {goal=1418,side=1,row=100,origin={-6881.592039800995,-4119.402985074627,-865,-518},target={-6849.751243781095,-4143.283582089553,-861,-521,266},bridge={-865,-518,-863,-516,7368,23,29,2913646989},head="",tail="64446"}, -- r150-upland-161
  {goal=1418,side=2,row=100,origin={-6881.592039800995,-4127.363184079602,-865,-519},target={-6849.751243781095,-4135.323383084577,-861,-520,266},bridge={-865,-518,-863,-516,7368,23,29,2913646989},head="3",tail="6446"}, -- r150-upland-162
  {goal=1418,side=2,row=100,origin={-6881.592039800995,-4135.323383084577,-865,-520},target={-6841.79104477612,-4119.402985074627,-860,-518,264},bridge={-865,-518,-863,-516,7368,23,29,2913646989},head="33",tail="166"}, -- r150-upland-163
  {goal=1418,side=2,row=100,origin={-6881.592039800995,-4119.402985074627,-865,-518},target={-6825.87064676617,-4119.402985074627,-858,-518,264},bridge={-865,-518,-863,-516,7368,23,29,2913646989},head="",tail="11166"}, -- r150-upland-164
  {goal=1418,side=1,row=101,origin={-6881.592039800995,-4119.402985074627,-865,-518},target={-6841.79104477612,-4151.243781094528,-860,-522,268},bridge={-865,-520,-862,-519,7368,23,13,936056515},head="44",tail="466"}, -- r150-upland-165
  {goal=1418,side=1,row=101,origin={-6881.592039800995,-4119.402985074627,-865,-518},target={-6833.830845771145,-4143.283582089553,-859,-521,266},bridge={-865,-520,-862,-519,7368,23,13,936056515},head="44",tail="166"}, -- r150-upland-166
  {goal=1418,side=1,row=101,origin={-6889.55223880597,-4127.363184079602,-866,-519},target={-6825.87064676617,-4135.323383084577,-858,-520,264},bridge={-865,-520,-862,-519,7368,23,13,936056515},head="6",tail="1116"}, -- r150-upland-167
  {goal=1418,side=2,row=101,origin={-6889.55223880597,-4127.363184079602,-866,-519},target={-6825.87064676617,-4119.402985074627,-858,-518,264},bridge={-865,-520,-862,-519,7368,23,13,936056515},head="6",tail="1115"}, -- r150-upland-168
  {goal=1418,side=2,row=101,origin={-6881.592039800995,-4127.363184079602,-865,-519},target={-6825.87064676617,-4143.283582089553,-858,-521,266},bridge={-865,-520,-862,-519,7368,23,13,936056515},head="4",tail="1166"}, -- r150-upland-169
  {goal=1418,side=2,row=101,origin={-6881.592039800995,-4119.402985074627,-865,-518},target={-6841.79104477612,-4103.482587064676,-860,-516,264},bridge={-865,-520,-862,-519,7368,23,13,936056515},head="44",tail="355"}, -- r150-upland-170
 },
 [1426]={
  {goal=1426,side=1,row=80,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6650.746268656717,-2845.771144278607,-836,-358,244},bridge={-833,-355,-835,-355,7676,23,9,2134354767},head="83",tail="448"}, -- r150-upland-057
  {goal=1426,side=1,row=80,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6658.706467661692,-2853.731343283582,-837,-359,244},bridge={-833,-355,-835,-355,7676,23,9,2134354767},head="3",tail="4488"}, -- r150-upland-058
  {goal=1426,side=1,row=80,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6674.626865671642,-2837.810945273632,-839,-357,242},bridge={-833,-355,-835,-355,7676,23,9,2134354767},head="3",tail="2288"}, -- r150-upland-059
  {goal=1426,side=2,row=80,origin={-6626.865671641791,-2821.890547263682,-833,-355},target={-6658.706467661692,-2861.691542288557,-837,-360,242},bridge={-833,-355,-835,-355,7676,23,9,2134354767},head="",tail="44488"}, -- r150-upland-060
  {goal=1426,side=2,row=80,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6650.746268656717,-2837.810945273632,-836,-357,244},bridge={-833,-355,-835,-355,7676,23,9,2134354767},head="383",tail="48"}, -- r150-upland-061
  {goal=1426,side=2,row=80,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6658.706467661692,-2790.049751243781,-837,-351,242},bridge={-833,-355,-835,-355,7676,23,9,2134354767},head="3",tail="3377"}, -- r150-upland-062
  {goal=1426,side=1,row=81,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6650.746268656717,-2845.771144278607,-836,-358,244},bridge={-833,-355,-835,-356,7676,23,12,3075078258},head="383",tail="48"}, -- r150-upland-063
  {goal=1426,side=1,row=81,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6658.706467661692,-2861.691542288557,-837,-360,242},bridge={-833,-355,-835,-356,7676,23,12,3075078258},head="3",tail="4488"}, -- r150-upland-064
  {goal=1426,side=1,row=81,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6658.706467661692,-2837.810945273632,-837,-357,244},bridge={-833,-355,-835,-356,7676,23,12,3075078258},head="383",tail="28"}, -- r150-upland-065
  {goal=1426,side=2,row=81,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6650.746268656717,-2853.731343283582,-836,-359,244},bridge={-833,-355,-835,-356,7676,23,12,3075078258},head="83",tail="448"}, -- r150-upland-066
  {goal=1426,side=2,row=81,origin={-6626.865671641791,-2821.890547263682,-833,-355},target={-6658.706467661692,-2869.651741293532,-837,-361,242},bridge={-833,-355,-835,-356,7676,23,12,3075078258},head="",tail="44488"}, -- r150-upland-067
  {goal=1426,side=2,row=81,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6666.666666666667,-2837.810945273632,-838,-357,244},bridge={-833,-355,-835,-356,7676,23,12,3075078258},head="83",tail="228"}, -- r150-upland-068
  {goal=1426,side=1,row=82,origin={-6626.865671641791,-2821.890547263682,-833,-355},target={-6658.706467661692,-2853.731343283582,-837,-359,244},bridge={-833,-355,-835,-354,7676,23,9,3718798127},head="",tail="44488"}, -- r150-upland-069
  {goal=1426,side=1,row=82,origin={-6626.865671641791,-2821.890547263682,-833,-355},target={-6658.706467661692,-2774.129353233831,-837,-349,242},bridge={-833,-355,-835,-354,7676,23,9,3718798127},head="",tail="33377"}, -- r150-upland-070
  {goal=1426,side=1,row=82,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6650.746268656717,-2837.810945273632,-836,-357,244},bridge={-833,-355,-835,-354,7676,23,9,3718798127},head="83",tail="448"}, -- r150-upland-071
  {goal=1426,side=2,row=82,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6650.746268656717,-2790.049751243781,-836,-351,244},bridge={-833,-355,-835,-354,7676,23,9,3718798127},head="83",tail="337"}, -- r150-upland-072
  {goal=1426,side=2,row=82,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6658.706467661692,-2845.771144278607,-837,-358,244},bridge={-833,-355,-835,-354,7676,23,9,3718798127},head="3",tail="4488"}, -- r150-upland-073
  {goal=1426,side=2,row=82,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6658.706467661692,-2782.089552238806,-837,-350,242},bridge={-833,-355,-835,-354,7676,23,9,3718798127},head="3",tail="3377"}, -- r150-upland-074
  {goal=1426,side=1,row=83,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6650.746268656717,-2853.731343283582,-836,-359,244},bridge={-833,-356,-835,-356,7676,23,12,4042967277},head="38",tail="448"}, -- r150-upland-075
  {goal=1426,side=1,row=83,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6658.706467661692,-2869.651741293532,-837,-361,242},bridge={-833,-356,-835,-356,7676,23,12,4042967277},head="",tail="44488"}, -- r150-upland-076
  {goal=1426,side=1,row=83,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6666.666666666667,-2837.810945273632,-838,-357,244},bridge={-833,-356,-835,-356,7676,23,12,4042967277},head="38",tail="228"}, -- r150-upland-077
  {goal=1426,side=2,row=83,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6650.746268656717,-2861.691542288557,-836,-360,244},bridge={-833,-356,-835,-356,7676,23,12,4042967277},head="8",tail="4448"}, -- r150-upland-078
  {goal=1426,side=2,row=83,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6674.626865671642,-2837.810945273632,-839,-357,242},bridge={-833,-356,-835,-356,7676,23,12,4042967277},head="8",tail="2228"}, -- r150-upland-079
  {goal=1426,side=2,row=83,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6682.587064676617,-2845.771144278607,-840,-358,242},bridge={-833,-356,-835,-356,7676,23,12,4042967277},head="",tail="22288"}, -- r150-upland-080
  {goal=1426,side=1,row=84,origin={-6626.865671641791,-2821.890547263682,-833,-355},target={-6674.626865671642,-2837.810945273632,-839,-357,242},bridge={-833,-356,-835,-355,7676,23,9,2448959938},head="4",tail="2288"}, -- r150-upland-081
  {goal=1426,side=1,row=84,origin={-6626.865671641791,-2821.890547263682,-833,-355},target={-6658.706467661692,-2790.049751243781,-837,-351,242},bridge={-833,-356,-835,-355,7676,23,9,2448959938},head="4",tail="3377"}, -- r150-upland-082
  {goal=1426,side=1,row=84,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6666.666666666667,-2829.850746268657,-838,-356,244},bridge={-833,-356,-835,-355,7676,23,9,2448959938},head="38",tail="228"}, -- r150-upland-083
  {goal=1426,side=2,row=84,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6682.587064676617,-2837.810945273632,-840,-357,244},bridge={-833,-356,-835,-355,7676,23,9,2448959938},head="",tail="22288"}, -- r150-upland-084
  {goal=1426,side=2,row=84,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6666.666666666667,-2813.930348258707,-838,-354,244},bridge={-833,-356,-835,-355,7676,23,9,2448959938},head="38",tail="227"}, -- r150-upland-085
  {goal=1426,side=2,row=84,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6650.746268656717,-2798.009950248756,-836,-352,244},bridge={-833,-356,-835,-355,7676,23,9,2448959938},head="38",tail="337"}, -- r150-upland-086
  {goal=1426,side=1,row=85,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6666.666666666667,-2845.771144278607,-838,-358,244},bridge={-833,-356,-835,-357,7676,23,16,2628483378},head="38",tail="228"}, -- r150-upland-087
  {goal=1426,side=1,row=85,origin={-6618.905472636816,-2829.850746268657,-832,-356},target={-6650.746268656717,-2861.691542288557,-836,-360,244},bridge={-833,-356,-835,-357,7676,23,16,2628483378},head="38",tail="448"}, -- r150-upland-088
  {goal=1426,side=1,row=85,origin={-6626.865671641791,-2821.890547263682,-833,-355},target={-6674.626865671642,-2853.731343283582,-839,-359,242},bridge={-833,-356,-835,-357,7676,23,16,2628483378},head="4",tail="2288"}, -- r150-upland-089
  {goal=1426,side=2,row=85,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6674.626865671642,-2845.771144278607,-839,-358,242},bridge={-833,-356,-835,-357,7676,23,16,2628483378},head="8",tail="2228"}, -- r150-upland-090
  {goal=1426,side=2,row=85,origin={-6618.905472636816,-2821.890547263682,-832,-355},target={-6650.746268656717,-2869.651741293532,-836,-361,244},bridge={-833,-356,-835,-357,7676,23,16,2628483378},head="8",tail="4448"}, -- r150-upland-091
  {goal=1426,side=2,row=85,origin={-6626.865671641791,-2829.850746268657,-833,-356},target={-6682.587064676617,-2853.731343283582,-840,-359,242},bridge={-833,-356,-835,-357,7676,23,16,2628483378},head="",tail="22288"}, -- r150-upland-092
 },
 [1428]={
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1842.786069651741,-1050,-232},target={-8346.268656716418,-1898.507462686567,-1049,-239,174},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="4",tail="44444"}, -- r150-upland-171
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8338.308457711442,-1890.547263681592,-1048,-238,168},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="444463"}, -- r150-upland-172
  {goal=1428,side=1,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8338.308457711442,-1906.467661691542,-1048,-240,168},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="444464"}, -- r150-upland-173
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1834.825870646766,-1050,-231},target={-8346.268656716418,-1890.547263681592,-1049,-238,174},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="44",tail="4444"}, -- r150-upland-174
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8346.268656716418,-1906.467661691542,-1049,-240,174},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="444444"}, -- r150-upland-175
  {goal=1428,side=2,row=102,origin={-8354.228855721392,-1850.746268656716,-1050,-233},target={-8338.308457711442,-1898.507462686567,-1048,-239,170},bridge={-1050,-233,-1049,-234,5351,23,9,3776806518},head="",tail="44446"}, -- r150-upland-176
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1898.507462686567,-1050,-239},target={-8330.348258706468,-1914.427860696517,-1047,-241,164},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="3",tail="4646"}, -- r150-upland-177
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1882.587064676617,-1050,-237},target={-8330.348258706468,-1914.427860696517,-1047,-241,164},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="4",tail="4646"}, -- r150-upland-178
  {goal=1428,side=1,row=103,origin={-8354.228855721392,-1898.507462686567,-1050,-239},target={-8330.348258706468,-1898.507462686567,-1047,-239,164},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="3",tail="4645"}, -- r150-upland-179
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1882.587064676617,-1050,-237},target={-8330.348258706468,-1898.507462686567,-1047,-239,164},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="4",tail="4645"}, -- r150-upland-180
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1890.547263681592,-1050,-238},target={-8330.348258706468,-1922.388059701493,-1047,-242,164},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="",tail="46446"}, -- r150-upland-181
  {goal=1428,side=2,row=103,origin={-8354.228855721392,-1890.547263681592,-1050,-238},target={-8322.388059701492,-1914.427860696517,-1046,-241,160},bridge={-1050,-238,-1049,-237,5351,23,5,3838381075},head="",tail="46416"}, -- r150-upland-182
  {goal=1428,side=1,row=104,origin={-7804.975124378109,-648.7562189054727,-981,-82},target={-7797.014925373134,-720.3980099502488,-980,-91,178},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="666",tail="8"}, -- r150-upland-183
  {goal=1428,side=1,row=104,origin={-7804.975124378109,-648.7562189054727,-981,-82},target={-7781.094527363184,-720.3980099502488,-978,-91,182},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="666",tail="6"}, -- r150-upland-184
  {goal=1428,side=1,row=104,origin={-7812.935323383084,-640.7960199004975,-982,-81},target={-7789.054726368159,-712.4378109452737,-979,-90,180},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="6666",tail=""}, -- r150-upland-185
  {goal=1428,side=2,row=104,origin={-7781.094527363184,-672.636815920398,-978,-85},target={-7749.253731343284,-728.3582089552239,-974,-92,182},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="",tail="61116"}, -- r150-upland-186
  {goal=1428,side=2,row=104,origin={-7789.054726368159,-664.6766169154229,-979,-84},target={-7757.213930348259,-720.3980099502488,-975,-91,182},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="6",tail="6111"}, -- r150-upland-187
  {goal=1428,side=2,row=104,origin={-7789.054726368159,-656.7164179104478,-979,-83},target={-7812.935323383084,-720.3980099502488,-982,-91,176},bridge={-978,-85,-979,-90,6071,23,20,401483106},head="64",tail="822"}, -- r150-upland-188
  {goal=1428,side=1,row=105,origin={-7812.935323383084,-640.7960199004975,-982,-81},target={-7773.134328358209,-720.3980099502488,-977,-91,182},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="6666",tail=""}, -- r150-upland-189
  {goal=1428,side=1,row=105,origin={-7797.014925373134,-656.7164179104478,-980,-83},target={-7797.014925373134,-720.3980099502488,-980,-91,178},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="66",tail="222"}, -- r150-upland-190
  {goal=1428,side=1,row=105,origin={-7797.014925373134,-656.7164179104478,-980,-83},target={-7749.253731343284,-720.3980099502488,-974,-91,184},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="66",tail="111"}, -- r150-upland-191
  {goal=1428,side=2,row=105,origin={-7804.975124378109,-656.7164179104478,-981,-83},target={-7789.054726368159,-720.3980099502488,-979,-91,180},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="166",tail="22"}, -- r150-upland-192
  {goal=1428,side=2,row=105,origin={-7804.975124378109,-656.7164179104478,-981,-83},target={-7757.213930348259,-720.3980099502488,-975,-91,182},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="166",tail="11"}, -- r150-upland-193
  {goal=1428,side=2,row=105,origin={-7789.054726368159,-664.6766169154229,-979,-84},target={-7741.293532338309,-728.3582089552239,-973,-92,182},bridge={-978,-85,-977,-91,6071,23,24,992278328},head="6",tail="1116"}, -- r150-upland-194
  {goal=1428,side=1,row=106,origin={-7645.771144278607,-1739.303482587065,-961,-219},target={-7669.651741293533,-1795.02487562189,-964,-226,138},bridge={-962,-220,-963,-222,6301,23,28,3125645525},head="8",tail="8444"}, -- r150-upland-195
  {goal=1428,side=1,row=106,origin={-7645.771144278607,-1739.303482587065,-961,-219},target={-7693.532338308458,-1771.144278606965,-967,-223,132},bridge={-962,-220,-963,-222,6301,23,28,3125645525},head="8",tail="2228"}, -- r150-upland-196
  {goal=1428,side=1,row=106,origin={-7645.771144278607,-1739.303482587065,-961,-219},target={-7693.532338308458,-1755.223880597015,-967,-221,134},bridge={-962,-220,-963,-222,6301,23,28,3125645525},head="8",tail="2227"}, -- r150-upland-197
  {goal=1428,side=2,row=106,origin={-7653.731343283583,-1731.343283582089,-962,-218},target={-7677.611940298508,-1787.064676616915,-965,-225,134},bridge={-962,-220,-963,-222,6301,23,28,3125645525},head="44",tail="848"}, -- r150-upland-198
  {goal=1428,side=2,row=106,origin={-7653.731343283583,-1731.343283582089,-962,-218},target={-7685.572139303483,-1779.10447761194,-966,-224,132},bridge={-962,-220,-963,-222,6301,23,28,3125645525},head="44",tail="288"}, -- r150-upland-199
  {goal=1428,side=2,row=106,origin={-7653.731343283583,-1747.26368159204,-962,-220},target={-7677.611940298508,-1802.985074626866,-965,-227,134},bridge={-962,-220,-963,-222,6301,23,28,3125645525},head="",tail="84448"}, -- r150-upland-200
  {goal=1428,side=1,row=107,origin={-7582.089552238806,-1906.467661691542,-953,-240},target={-7637.810945273632,-1922.388059701493,-960,-242,136},bridge={-953,-240,-958,-239,6315,23,24,3079475617},head="",tail="78444"}, -- r150-upland-201
  {goal=1428,side=1,row=107,origin={-7582.089552238806,-1906.467661691542,-953,-240},target={-7653.731343283583,-1866.666666666667,-962,-235,142},bridge={-953,-240,-958,-239,6315,23,24,3079475617},head="",tail="7777"}, -- r150-upland-202
  {goal=1428,side=1,row=107,origin={-7574.129353233831,-1914.427860696517,-952,-241},target={-7645.771144278607,-1874.626865671642,-961,-236,144},bridge={-953,-240,-958,-239,6315,23,24,3079475617},head="23",tail="777"}, -- r150-upland-203
  {goal=1428,side=2,row=107,origin={-7582.089552238806,-1914.427860696517,-953,-241},target={-7645.771144278607,-1866.666666666667,-961,-235,144},bridge={-953,-240,-958,-239,6315,23,24,3079475617},head="3",tail="7773"}, -- r150-upland-204
  {goal=1428,side=2,row=107,origin={-7574.129353233831,-1930.348258706468,-952,-243},target={-7637.810945273632,-1882.587064676617,-960,-237,142},bridge={-953,-240,-958,-239,6315,23,24,3079475617},head="733",tail="77"}, -- r150-upland-205
  {goal=1428,side=2,row=107,origin={-7566.169154228856,-1938.308457711443,-951,-244},target={-7629.850746268657,-1890.547263681592,-959,-238,144},bridge={-953,-240,-958,-239,6315,23,24,3079475617},head="7733",tail="7"}, -- r150-upland-206
  {goal=1428,side=1,row=108,origin={-7574.129353233831,-1922.388059701493,-952,-242},target={-7653.731343283583,-1890.547263681592,-962,-238,140},bridge={-953,-241,-958,-239,6315,23,27,2785480678},head="7",tail="7222"}, -- r150-upland-207
  {goal=1428,side=1,row=108,origin={-7582.089552238806,-1914.427860696517,-953,-241},target={-7637.810945273632,-1922.388059701493,-960,-242,136},bridge={-953,-241,-958,-239,6315,23,27,2785480678},head="",tail="78444"}, -- r150-upland-208
  {goal=1428,side=1,row=108,origin={-7550.248756218905,-1946.268656716418,-949,-245},target={-7621.890547263682,-1898.507462686567,-958,-239,146},bridge={-953,-241,-958,-239,6315,23,27,2785480678},head="7777",tail=""}, -- r150-upland-209
  {goal=1428,side=2,row=108,origin={-7582.089552238806,-1914.427860696517,-953,-241},target={-7653.731343283583,-1866.666666666667,-962,-235,142},bridge={-953,-241,-958,-239,6315,23,27,2785480678},head="",tail="7777"}, -- r150-upland-210
  {goal=1428,side=2,row=108,origin={-7558.20895522388,-1938.308457711443,-950,-244},target={-7629.850746268657,-1890.547263681592,-959,-238,144},bridge={-953,-241,-958,-239,6315,23,27,2785480678},head="777",tail="7"}, -- r150-upland-211
  {goal=1428,side=2,row=108,origin={-7574.129353233831,-1922.388059701493,-952,-242},target={-7645.771144278607,-1906.467661691542,-961,-240,138},bridge={-953,-241,-958,-239,6315,23,27,2785480678},head="7",tail="788"}, -- r150-upland-212
  {goal=1428,side=1,row=109,origin={-7558.20895522388,-1930.348258706468,-950,-243},target={-7637.810945273632,-1890.547263681592,-960,-238,140},bridge={-953,-240,-959,-238,6315,23,28,2116842523},head="2773",tail="2"}, -- r150-upland-213
  {goal=1428,side=1,row=109,origin={-7582.089552238806,-1922.388059701493,-953,-242},target={-7653.731343283583,-1906.467661691542,-962,-240,138},bridge={-953,-240,-959,-238,6315,23,28,2116842523},head="33",tail="288"}, -- r150-upland-214
  {goal=1428,side=1,row=109,origin={-7582.089552238806,-1922.388059701493,-953,-242},target={-7653.731343283583,-1874.626865671642,-962,-236,142},bridge={-953,-240,-959,-238,6315,23,28,2116842523},head="33",tail="277"}, -- r150-upland-215
  {goal=1428,side=2,row=109,origin={-7574.129353233831,-1922.388059701493,-952,-242},target={-7653.731343283583,-1898.507462686567,-962,-239,138},bridge={-953,-240,-959,-238,6315,23,28,2116842523},head="73",tail="228"}, -- r150-upland-216
  {goal=1428,side=2,row=109,origin={-7574.129353233831,-1922.388059701493,-952,-242},target={-7653.731343283583,-1882.587064676617,-962,-237,142},bridge={-953,-240,-959,-238,6315,23,28,2116842523},head="73",tail="227"}, -- r150-upland-217
  {goal=1428,side=2,row=109,origin={-7582.089552238806,-1914.427860696517,-953,-241},target={-7661.691542288558,-1874.626865671642,-963,-236,140},bridge={-953,-240,-959,-238,6315,23,28,2116842523},head="3",tail="2277"}, -- r150-upland-218
  {goal=1428,side=1,row=110,origin={-7590.049751243781,-1412.935323383085,-954,-178},target={-7613.930348258707,-1444.776119402985,-957,-182,152},bridge={-954,-180,-956,-182,6372,23,21,2991583876},head="44",tail="2"}, -- r150-upland-219
  {goal=1428,side=1,row=110,origin={-7582.089552238806,-1420.89552238806,-953,-179},target={-7613.930348258707,-1444.776119402985,-957,-182,152},bridge={-954,-180,-956,-182,6372,23,21,2991583876},head="8",tail="2"}, -- r150-upland-220
  {goal=1428,side=1,row=110,origin={-7590.049751243781,-1428.855721393035,-954,-180},target={-7613.930348258707,-1444.776119402985,-957,-182,152},bridge={-954,-180,-956,-182,6372,23,21,2991583876},head="",tail="2"}, -- r150-upland-221
  {goal=1428,side=2,row=110,origin={-7590.049751243781,-1412.935323383085,-954,-178},target={-7605.970149253732,-1444.776119402985,-956,-182,156},bridge={-954,-180,-956,-182,6372,23,21,2991583876},head="44",tail=""}, -- r150-upland-222
  {goal=1428,side=2,row=110,origin={-7582.089552238806,-1428.855721393035,-953,-180},target={-7613.930348258707,-1444.776119402985,-957,-182,152},bridge={-954,-180,-956,-182,6372,23,21,2991583876},head="2",tail="2"}, -- r150-upland-223
  {goal=1428,side=1,row=111,origin={-7582.089552238806,-1428.855721393035,-953,-180},target={-7605.970149253732,-1444.776119402985,-956,-182,156},bridge={-954,-179,-956,-182,6372,23,22,2999289586},head="7",tail=""}, -- r150-upland-224
  {goal=1428,side=1,row=111,origin={-7590.049751243781,-1420.89552238806,-954,-179},target={-7613.930348258707,-1444.776119402985,-957,-182,152},bridge={-954,-179,-956,-182,6372,23,22,2999289586},head="",tail="2"}, -- r150-upland-225
  {goal=1428,side=2,row=111,origin={-7582.089552238806,-1420.89552238806,-953,-179},target={-7605.970149253732,-1444.776119402985,-956,-182,156},bridge={-954,-179,-956,-182,6372,23,22,2999289586},head="2",tail=""}, -- r150-upland-226
 },
 [1432]={
  {goal=1432,side=1,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5528.358208955224,-2097.512437810945,-695,-264,406},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="33356"}, -- r150-upland-031
  {goal=1432,side=1,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5528.358208955224,-2081.592039800995,-695,-262,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="33355"}, -- r150-upland-032
  {goal=1432,side=1,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5576.119402985075,-2097.512437810945,-701,-264,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="32277"}, -- r150-upland-033
  {goal=1432,side=2,row=63,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5568.1592039801,-2089.55223880597,-700,-263,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="",tail="32377"}, -- r150-upland-034
  {goal=1432,side=2,row=63,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5544.278606965174,-2081.592039800995,-697,-262,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="2",tail="33333"}, -- r150-upland-035
  {goal=1432,side=2,row=63,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5576.119402985075,-2113.432835820895,-701,-266,402},bridge={-695,-269,-697,-267,9176,8287,9,1114024157},head="2",tail="32222"}, -- r150-upland-036
  {goal=1432,side=1,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5552.23880597015,-2073.63184079602,-698,-261,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="73337"}, -- r150-upland-037
  {goal=1432,side=1,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5568.1592039801,-2097.512437810945,-700,-264,402},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="7227"}, -- r150-upland-038
  {goal=1432,side=1,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5560.199004975125,-2089.55223880597,-699,-263,402},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="7237"}, -- r150-upland-039
  {goal=1432,side=2,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5560.199004975125,-2081.592039800995,-699,-262,402},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="72337"}, -- r150-upland-040
  {goal=1432,side=2,row=64,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5536.318407960199,-2073.63184079602,-696,-261,400},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="",tail="73335"}, -- r150-upland-041
  {goal=1432,side=2,row=64,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5528.358208955224,-2089.55223880597,-695,-263,402},bridge={-695,-269,-696,-266,9176,8287,14,3265115358},head="2",tail="7351"}, -- r150-upland-042
  {goal=1432,side=1,row=65,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5528.358208955224,-2097.512437810945,-695,-264,406},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="",tail="33356"}, -- r150-upland-043
  {goal=1432,side=1,row=65,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5528.358208955224,-2081.592039800995,-695,-262,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="",tail="33355"}, -- r150-upland-044
  {goal=1432,side=1,row=65,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5576.119402985075,-2097.512437810945,-701,-264,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="",tail="32277"}, -- r150-upland-045
  {goal=1432,side=2,row=65,origin={-5520.398009950249,-2137.313432835821,-694,-269},target={-5568.1592039801,-2089.55223880597,-700,-263,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="",tail="32377"}, -- r150-upland-046
  {goal=1432,side=2,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5544.278606965174,-2081.592039800995,-697,-262,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="33333"}, -- r150-upland-047
  {goal=1432,side=2,row=65,origin={-5528.358208955224,-2137.313432835821,-695,-269},target={-5576.119402985075,-2113.432835820895,-701,-266,402},bridge={-694,-269,-697,-267,9176,8287,13,4285568390},head="1",tail="32222"}, -- r150-upland-048
  {goal=1432,side=1,row=66,origin={-5440.796019900497,-2017.910447761194,-684,-254},target={-5456.716417910447,-2033.830845771144,-686,-256,408},bridge={-683,-256,-686,-255,9275,8287,14,356739815},head="64",tail="4"}, -- r150-upland-049
  {goal=1432,side=1,row=66,origin={-5432.835820895522,-2025.870646766169,-683,-255},target={-5456.716417910447,-2033.830845771144,-686,-256,408},bridge={-683,-256,-686,-255,9275,8287,14,356739815},head="4",tail="4"}, -- r150-upland-050
  {goal=1432,side=1,row=69,origin={-5440.796019900497,-2025.870646766169,-684,-255},target={-5456.716417910447,-2065.671641791045,-686,-260,400},bridge={-683,-256,-682,-259,9275,8287,14,2275670837},head="6",tail="2228"}, -- r150-upland-051
  {goal=1432,side=1,row=69,origin={-5440.796019900497,-2025.870646766169,-684,-255},target={-5400.995024875622,-2073.63184079602,-679,-261,402},bridge={-683,-256,-682,-259,9275,8287,14,2275670837},head="6",tail="4611"}, -- r150-upland-052
  {goal=1432,side=1,row=69,origin={-5440.796019900497,-2017.910447761194,-684,-254},target={-5448.756218905472,-2049.751243781095,-685,-258,404},bridge={-683,-256,-682,-259,9275,8287,14,2275670837},head="64",tail="227"}, -- r150-upland-053
  {goal=1432,side=2,row=69,origin={-5440.796019900497,-2017.910447761194,-684,-254},target={-5448.756218905472,-2065.671641791045,-685,-260,402},bridge={-683,-256,-682,-259,9275,8287,14,2275670837},head="64",tail="228"}, -- r150-upland-054
  {goal=1432,side=2,row=69,origin={-5440.796019900497,-2017.910447761194,-684,-254},target={-5408.955223880597,-2073.63184079602,-680,-261,402},bridge={-683,-256,-682,-259,9275,8287,14,2275670837},head="64",tail="461"}, -- r150-upland-055
  {goal=1432,side=2,row=69,origin={-5432.835820895522,-2025.870646766169,-683,-255},target={-5456.716417910447,-2073.63184079602,-686,-261,400},bridge={-683,-256,-682,-259,9275,8287,14,2275670837},head="4",tail="2288"}, -- r150-upland-056
 },
 [1447]={
  {goal=1447,side=1,row=73,origin={2296.517412935324,-5926.36815920398,288,-745},target={2320.398009950249,-5958.20895522388,291,-749,126},bridge={289,-745,291,-748,16092,5422,22,748480924},head="1",tail="4"}, -- r150-upland-227
  {goal=1447,side=2,row=73,origin={2304.477611940299,-5926.36815920398,289,-745},target={2312.437810945274,-5958.20895522388,290,-749,124},bridge={289,-745,291,-748,16092,5422,22,748480924},head="",tail="8"}, -- r150-upland-228
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Additional exact pins at independently surveyed Kalimdor dry shelves,
-- passes and nearby interiors. Ordinary
-- ends come from reciprocal cells of the same signed 71139 atlas; the
-- id, version, side, owner, floor, existing bridge and work limits are
-- still checked by the original exact dry-feeder solver below.
do
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    if type(bank)=="table" then
        local extends={
 [1413]={
  {goal=1413,side=1,row=110,origin={473.6318407960199,-2161.194029850746,59,-272},target={497.5124378109453,-2153.233830845771,62,-271,112},bridge={59,-270,60,-269,13167,5422,10,88801381},head="33",tail="1441"}, -- r152-interior-001
  {goal=1413,side=1,row=110,origin={473.6318407960199,-2161.194029850746,59,-272},target={505.4726368159204,-2145.273631840796,63,-270,110},bridge={59,-270,60,-269,13167,5422,10,88801381},head="33",tail="1411"}, -- r152-interior-002
  {goal=1413,side=1,row=110,origin={473.6318407960199,-2145.273631840796,59,-270},target={521.3930348258707,-2145.273631840796,65,-270,102},bridge={59,-270,60,-269,13167,5422,10,88801381},head="",tail="141111"}, -- r152-interior-003
  {goal=1413,side=2,row=110,origin={473.6318407960199,-2153.233830845771,59,-271},target={505.4726368159204,-2153.233830845771,63,-271,108},bridge={59,-270,60,-269,13167,5422,10,88801381},head="3",tail="14411"}, -- r152-interior-004
  {goal=1413,side=2,row=110,origin={473.6318407960199,-2153.233830845771,59,-271},target={513.4328358208955,-2145.273631840796,64,-270,106},bridge={59,-270,60,-269,13167,5422,10,88801381},head="3",tail="14111"}, -- r152-interior-005
  {goal=1413,side=2,row=110,origin={473.6318407960199,-2169.154228855722,59,-273},target={489.5522388059701,-2153.233830845771,61,-271,114},bridge={59,-270,60,-269,13167,5422,10,88801381},head="333",tail="144"}, -- r152-interior-006
  {goal=1413,side=1,row=111,origin={473.6318407960199,-2161.194029850746,59,-272},target={505.4726368159204,-2153.233830845771,63,-271,108},bridge={59,-271,60,-269,13167,5422,11,3660939121},head="3",tail="14411"}, -- r152-interior-007
  {goal=1413,side=1,row=111,origin={473.6318407960199,-2145.273631840796,59,-270},target={505.4726368159204,-2153.233830845771,63,-271,108},bridge={59,-271,60,-269,13167,5422,11,3660939121},head="4",tail="14411"}, -- r152-interior-008
  {goal=1413,side=1,row=111,origin={473.6318407960199,-2161.194029850746,59,-272},target={513.4328358208955,-2145.273631840796,64,-270,106},bridge={59,-271,60,-269,13167,5422,11,3660939121},head="3",tail="14111"}, -- r152-interior-009
  {goal=1413,side=2,row=111,origin={473.6318407960199,-2145.273631840796,59,-270},target={513.4328358208955,-2145.273631840796,64,-270,106},bridge={59,-271,60,-269,13167,5422,11,3660939121},head="4",tail="14111"}, -- r152-interior-010
  {goal=1413,side=2,row=111,origin={473.6318407960199,-2177.114427860697,59,-274},target={489.5522388059701,-2153.233830845771,61,-271,114},bridge={59,-271,60,-269,13167,5422,11,3660939121},head="333",tail="144"}, -- r152-interior-011
  {goal=1413,side=2,row=111,origin={473.6318407960199,-2193.034825870647,59,-276},target={489.5522388059701,-2137.313432835821,61,-269,122},bridge={59,-271,60,-269,13167,5422,11,3660939121},head="33333",tail="1"}, -- r152-interior-012
  {goal=1413,side=1,row=113,origin={959.2039800995025,-1365.174129353234,120,-172},target={887.5621890547263,-1389.054726368159,111,-175,108},bridge={116,-174,111,-176,13636,5422,27,1791250810},head="2828",tail="3"}, -- r152-interior-013
  {goal=1413,side=1,row=113,origin={959.2039800995025,-1349.253731343284,120,-170},target={887.5621890547263,-1397.014925373134,111,-176,112},bridge={116,-174,111,-176,13636,5422,27,1791250810},head="48828",tail=""}, -- r152-interior-014
  {goal=1413,side=1,row=113,origin={967.1641791044776,-1341.293532338309,121,-169},target={887.5621890547263,-1397.014925373134,111,-176,112},bridge={116,-174,111,-176,13636,5422,27,1791250810},head="848828",tail=""}, -- r152-interior-015
  {goal=1413,side=2,row=113,origin={959.2039800995025,-1357.213930348259,120,-171},target={887.5621890547263,-1397.014925373134,111,-176,112},bridge={116,-174,111,-176,13636,5422,27,1791250810},head="8828",tail=""}, -- r152-interior-016
  {goal=1413,side=2,row=113,origin={951.2437810945274,-1365.174129353234,119,-172},target={887.5621890547263,-1389.054726368159,111,-175,108},bridge={116,-174,111,-176,13636,5422,27,1791250810},head="828",tail="3"}, -- r152-interior-017
  {goal=1413,side=2,row=113,origin={967.1641791044776,-1349.253731343284,121,-170},target={887.5621890547263,-1397.014925373134,111,-176,112},bridge={116,-174,111,-176,13636,5422,27,1791250810},head="88828",tail=""}, -- r152-interior-018
  {goal=1413,side=1,row=114,origin={983.0845771144279,-1389.054726368159,123,-175},target={967.1641791044776,-1420.89552238806,121,-179,176},bridge={119,-177,121,-178,13736,5422,10,510987223},head="2828",tail="4"}, -- r152-interior-019
  {goal=1413,side=1,row=114,origin={967.1641791044776,-1397.014925373134,121,-176},target={991.044776119403,-1420.89552238806,124,-179,182},bridge={119,-177,121,-178,13736,5422,10,510987223},head="28",tail="116"}, -- r152-interior-020
  {goal=1413,side=1,row=114,origin={959.2039800995025,-1389.054726368159,120,-175},target={991.044776119403,-1420.89552238806,124,-179,182},bridge={119,-177,121,-178,13736,5422,10,510987223},head="84",tail="116"}, -- r152-interior-021
  {goal=1413,side=2,row=114,origin={959.2039800995025,-1397.014925373134,120,-176},target={999.0049751243781,-1420.89552238806,125,-179,184},bridge={119,-177,121,-178,13736,5422,10,510987223},head="8",tail="1116"}, -- r152-interior-022
  {goal=1413,side=2,row=114,origin={951.2437810945274,-1397.014925373134,119,-176},target={943.2835820895523,-1436.81592039801,118,-181,178},bridge={119,-177,121,-178,13736,5422,10,510987223},head="4",tail="4828"}, -- r152-interior-023
  {goal=1413,side=2,row=114,origin={967.1641791044776,-1397.014925373134,121,-176},target={951.2437810945274,-1428.855721393035,119,-180,178},bridge={119,-177,121,-178,13736,5422,10,510987223},head="28",tail="482"}, -- r152-interior-024
  {goal=1413,side=1,row=159,origin={-2957.213930348259,-1699.502487562189,-372,-214},target={-2877.611940298507,-1739.303482587065,-362,-219,212},bridge={-372,-214,-365,-215,9518,9504,9,335015475},head="",tail="16446"}, -- r152-interior-025
  {goal=1413,side=1,row=159,origin={-2957.213930348259,-1699.502487562189,-372,-214},target={-2885.572139303483,-1667.661691542289,-363,-210,208},bridge={-372,-214,-365,-215,9518,9504,9,335015475},head="",tail="33553"}, -- r152-interior-026
  {goal=1413,side=1,row=159,origin={-2949.253731343284,-1699.502487562189,-371,-214},target={-2869.651741293532,-1691.542288557214,-361,-213,214},bridge={-372,-214,-365,-215,9518,9504,9,335015475},head="2",tail="1155"}, -- r152-interior-027
  {goal=1413,side=2,row=159,origin={-2949.253731343284,-1699.502487562189,-371,-214},target={-2877.611940298507,-1731.343283582089,-362,-218,214},bridge={-372,-214,-365,-215,9518,9504,9,335015475},head="2",tail="1646"}, -- r152-interior-028
  {goal=1413,side=2,row=159,origin={-2949.253731343284,-1699.502487562189,-371,-214},target={-2885.572139303483,-1675.621890547264,-363,-211,208},bridge={-372,-214,-365,-215,9518,9504,9,335015475},head="2",tail="3355"}, -- r152-interior-029
  {goal=1413,side=2,row=159,origin={-2957.213930348259,-1699.502487562189,-372,-214},target={-2869.651741293532,-1675.621890547264,-361,-211,212},bridge={-372,-214,-365,-215,9518,9504,9,335015475},head="",tail="5555"}, -- r152-interior-030
  {goal=1413,side=1,row=161,origin={-2774.129353233831,-2025.870646766169,-349,-255},target={-2790.049751243781,-1978.109452736318,-351,-249,92},bridge={-349,-255,-353,-254,9713,5422,3,1562329557},head="",tail="33355"}, -- r152-interior-031
  {goal=1413,side=1,row=161,origin={-2774.129353233831,-2025.870646766169,-349,-255},target={-2845.771144278607,-2033.830845771144,-358,-256,94},bridge={-349,-255,-353,-254,9713,5422,3,1562329557},head="",tail="22288"}, -- r152-interior-032
  {goal=1413,side=1,row=161,origin={-2774.129353233831,-2025.870646766169,-349,-255},target={-2845.771144278607,-2001.990049751244,-358,-252,96},bridge={-349,-255,-353,-254,9713,5422,3,1562329557},head="",tail="22277"}, -- r152-interior-033
  {goal=1413,side=2,row=161,origin={-2766.169154228856,-2017.910447761194,-348,-254},target={-2813.930348258707,-2049.751243781095,-354,-258,100},bridge={-349,-255,-353,-254,9713,5422,3,1562329557},head="8",tail="4448"}, -- r152-interior-034
  {goal=1413,side=2,row=161,origin={-2774.129353233831,-2025.870646766169,-349,-255},target={-2821.890547263682,-2057.71144278607,-355,-259,96},bridge={-349,-255,-353,-254,9713,5422,3,1562329557},head="",tail="44488"}, -- r152-interior-035
  {goal=1413,side=2,row=161,origin={-2774.129353233831,-2025.870646766169,-349,-255},target={-2821.890547263682,-1978.109452736318,-355,-249,94},bridge={-349,-255,-353,-254,9713,5422,3,1562329557},head="",tail="33377"}, -- r152-interior-036
  {goal=1413,side=1,row=162,origin={-2742.28855721393,-2352.238805970149,-345,-296},target={-2718.407960199005,-2400,-342,-302,140},bridge={-345,-297,-343,-301,9741,9758,7,1916646844},head="4",tail="6"}, -- r152-interior-037
  {goal=1413,side=1,row=162,origin={-2742.28855721393,-2352.238805970149,-345,-296},target={-2726.36815920398,-2392.039800995025,-343,-301,136},bridge={-345,-297,-343,-301,9741,9758,7,1916646844},head="4",tail=""}, -- r152-interior-038
  {goal=1413,side=2,row=162,origin={-2742.28855721393,-2352.238805970149,-345,-296},target={-2718.407960199005,-2392.039800995025,-342,-301,134},bridge={-345,-297,-343,-301,9741,9758,7,1916646844},head="4",tail="1"}, -- r152-interior-039
  {goal=1413,side=1,row=163,origin={-2726.36815920398,-2025.870646766169,-343,-255},target={-2718.407960199005,-1986.069651741294,-342,-250,94},bridge={-343,-255,-340,-255,9759,5422,2,269609486},head="",tail="33377"}, -- r152-interior-040
  {goal=1413,side=1,row=163,origin={-2726.36815920398,-2025.870646766169,-343,-255},target={-2726.36815920398,-1994.029850746269,-343,-251,96},bridge={-343,-255,-340,-255,9759,5422,2,269609486},head="",tail="33772"}, -- r152-interior-041
  {goal=1413,side=1,row=163,origin={-2726.36815920398,-2025.870646766169,-343,-255},target={-2686.567164179105,-2065.671641791045,-338,-260,98},bridge={-343,-255,-340,-255,9759,5422,2,269609486},head="",tail="44466"}, -- r152-interior-042
  {goal=1413,side=2,row=163,origin={-2726.36815920398,-2017.910447761194,-343,-254},target={-2718.407960199005,-1994.029850746269,-342,-251,96},bridge={-343,-255,-340,-255,9759,5422,2,269609486},head="4",tail="3377"}, -- r152-interior-043
  {goal=1413,side=2,row=163,origin={-2726.36815920398,-2017.910447761194,-343,-254},target={-2686.567164179105,-2057.71144278607,-338,-259,98},bridge={-343,-255,-340,-255,9759,5422,2,269609486},head="4",tail="4466"}, -- r152-interior-044
  {goal=1413,side=2,row=163,origin={-2726.36815920398,-2025.870646766169,-343,-255},target={-2686.567164179105,-1986.069651741294,-338,-250,96},bridge={-343,-255,-340,-255,9759,5422,2,269609486},head="",tail="33355"}, -- r152-interior-045
  {goal=1413,side=1,row=164,origin={-2710.44776119403,-1779.10447761194,-341,-224},target={-2750.248756218905,-1747.26368159204,-346,-220,168},bridge={-340,-223,-342,-219,9776,9504,18,2933302260},head="5",tail="2228"}, -- r152-interior-046
  {goal=1413,side=1,row=164,origin={-2702.487562189055,-1771.144278606965,-340,-223},target={-2758.208955223881,-1755.223880597015,-347,-221,166},bridge={-340,-223,-342,-219,9776,9504,18,2933302260},head="",tail="22288"}, -- r152-interior-047
  {goal=1413,side=1,row=164,origin={-2702.487562189055,-1771.144278606965,-340,-223},target={-2758.208955223881,-1723.383084577114,-347,-217,182},bridge={-340,-223,-342,-219,9776,9504,18,2933302260},head="",tail="22772"}, -- r152-interior-048
  {goal=1413,side=2,row=164,origin={-2710.44776119403,-1779.10447761194,-341,-224},target={-2750.248756218905,-1731.343283582089,-346,-218,174},bridge={-340,-223,-342,-219,9776,9504,18,2933302260},head="5",tail="2227"}, -- r152-interior-049
  {goal=1413,side=2,row=164,origin={-2710.44776119403,-1779.10447761194,-341,-224},target={-2742.28855721393,-1723.383084577114,-345,-217,180},bridge={-340,-223,-342,-219,9776,9504,18,2933302260},head="5",tail="2237"}, -- r152-interior-050
  {goal=1413,side=2,row=164,origin={-2710.44776119403,-1779.10447761194,-341,-224},target={-2710.44776119403,-1707.462686567164,-341,-215,166},bridge={-340,-223,-342,-219,9776,9504,18,2933302260},head="5",tail="3335"}, -- r152-interior-051
  {goal=1413,side=1,row=167,origin={-3036.81592039801,-1524.378109452736,-382,-192},target={-3052.73631840796,-1500.497512437811,-384,-189,182},bridge={-384,-192,-386,-190,9349,9350,3,895567893},head="22",tail="15"}, -- r152-interior-052
  {goal=1413,side=1,row=167,origin={-3036.81592039801,-1524.378109452736,-382,-192},target={-3060.696517412935,-1508.457711442786,-385,-190,178},bridge={-384,-192,-386,-190,9349,9350,3,895567893},head="22",tail="1"}, -- r152-interior-053
  {goal=1413,side=1,row=167,origin={-3052.73631840796,-1524.378109452736,-384,-192},target={-3052.73631840796,-1500.497512437811,-384,-189,182},bridge={-384,-192,-386,-190,9349,9350,3,895567893},head="",tail="15"}, -- r152-interior-054
  {goal=1413,side=2,row=167,origin={-3044.776119402985,-1524.378109452736,-383,-192},target={-3052.73631840796,-1500.497512437811,-384,-189,182},bridge={-384,-192,-386,-190,9349,9350,3,895567893},head="2",tail="15"}, -- r152-interior-055
  {goal=1413,side=2,row=167,origin={-3036.81592039801,-1524.378109452736,-382,-192},target={-3068.656716417911,-1508.457711442786,-386,-190,180},bridge={-384,-192,-386,-190,9349,9350,3,895567893},head="22",tail=""}, -- r152-interior-056
  {goal=1413,side=1,row=168,origin={-3028.855721393035,-2423.880597014926,-381,-305},target={-3020.89552238806,-2447.761194029851,-380,-308,178},bridge={-381,-306,-379,-309,9427,9426,9,416404415},head="4",tail="7"}, -- r152-interior-057
  {goal=1413,side=1,row=168,origin={-3028.855721393035,-2423.880597014926,-381,-305},target={-3012.935323383085,-2463.681592039801,-379,-310,184},bridge={-381,-306,-379,-309,9427,9426,9,416404415},head="4",tail="4"}, -- r152-interior-058
  {goal=1413,side=1,row=168,origin={-3020.89552238806,-2431.840796019901,-380,-306},target={-3012.935323383085,-2463.681592039801,-379,-310,184},bridge={-381,-306,-379,-309,9427,9426,9,416404415},head="2",tail="4"}, -- r152-interior-059
  {goal=1413,side=2,row=168,origin={-3028.855721393035,-2423.880597014926,-381,-305},target={-3020.89552238806,-2455.721393034826,-380,-309,184},bridge={-381,-306,-379,-309,9427,9426,9,416404415},head="4",tail="2"}, -- r152-interior-060
  {goal=1413,side=2,row=168,origin={-3028.855721393035,-2423.880597014926,-381,-305},target={-3004.97512437811,-2455.721393034826,-378,-309,184},bridge={-381,-306,-379,-309,9427,9426,9,416404415},head="4",tail="1"}, -- r152-interior-061
  {goal=1413,side=2,row=168,origin={-3020.89552238806,-2431.840796019901,-380,-306},target={-3020.89552238806,-2455.721393034826,-380,-309,184},bridge={-381,-306,-379,-309,9427,9426,9,416404415},head="2",tail="2"}, -- r152-interior-062
 },
 [1442]={
  {goal=1442,side=1,row=143,origin={664.6766169154229,696.5174129353234,83,87},target={768.1592039800995,720.3980099502488,96,90,190},bridge={85,87,93,90,13411,13471,17,1126505962},head="11",tail="111"}, -- r152-interior-063
  {goal=1442,side=1,row=143,origin={664.6766169154229,696.5174129353234,83,87},target={760.1990049751244,712.4378109452737,95,89,194},bridge={85,87,93,90,13411,13471,17,1126505962},head="11",tail="16"}, -- r152-interior-064
  {goal=1442,side=1,row=143,origin={664.6766169154229,696.5174129353234,83,87},target={728.3582089552239,720.3980099502488,91,90,196},bridge={85,87,93,90,13411,13471,17,1126505962},head="11",tail="22"}, -- r152-interior-065
  {goal=1442,side=2,row=143,origin={664.6766169154229,696.5174129353234,83,87},target={760.1990049751244,720.3980099502488,95,90,192},bridge={85,87,93,90,13411,13471,17,1126505962},head="11",tail="11"}, -- r152-interior-066
  {goal=1442,side=2,row=143,origin={664.6766169154229,696.5174129353234,83,87},target={752.2388059701493,712.4378109452737,94,89,198},bridge={85,87,93,90,13411,13471,17,1126505962},head="11",tail="6"}, -- r152-interior-067
  {goal=1442,side=2,row=143,origin={664.6766169154229,696.5174129353234,83,87},target={752.2388059701493,728.3582089552239,94,91,198},bridge={85,87,93,90,13411,13471,17,1126505962},head="11",tail="5"}, -- r152-interior-068
  {goal=1442,side=1,row=144,origin={1365.174129353234,1245.771144278607,171,156},target={1373.134328358209,1205.970149253731,172,151,314},bridge={171,155,172,152,14187,14206,7,244779399},head="4",tail="4"}, -- r152-interior-069
  {goal=1442,side=2,row=144,origin={1365.174129353234,1237.810945273632,171,155},target={1373.134328358209,1205.970149253731,172,151,314},bridge={171,155,172,152,14187,14206,7,244779399},head="",tail="4"}, -- r152-interior-070
  {goal=1442,side=1,row=146,origin={1468.656716417911,1651.741293532338,184,207},target={1460.696517412935,1596.019900497512,183,200,270},bridge={185,207,185,204,14408,14277,2,3527357970},head="1",tail="4488"}, -- r152-interior-071
  {goal=1442,side=1,row=146,origin={1468.656716417911,1651.741293532338,184,207},target={1444.776119402985,1611.940298507463,181,202,264},bridge={185,207,185,204,14408,14277,2,3527357970},head="1",tail="8822"}, -- r152-interior-072
  {goal=1442,side=1,row=146,origin={1468.656716417911,1651.741293532338,184,207},target={1492.537313432836,1596.019900497512,187,200,262},bridge={185,207,185,204,14408,14277,2,3527357970},head="1",tail="4466"}, -- r152-interior-073
  {goal=1442,side=2,row=146,origin={1476.616915422886,1651.741293532338,185,207},target={1460.696517412935,1588.059701492537,183,199,268},bridge={185,207,185,204,14408,14277,2,3527357970},head="",tail="44488"}, -- r152-interior-074
  {goal=1442,side=2,row=146,origin={1476.616915422886,1651.741293532338,185,207},target={1492.537313432836,1588.059701492537,187,199,258},bridge={185,207,185,204,14408,14277,2,3527357970},head="",tail="44664"}, -- r152-interior-075
  {goal=1442,side=2,row=146,origin={1476.616915422886,1651.741293532338,185,207},target={1436.81592039801,1611.940298507463,180,202,262},bridge={185,207,185,204,14408,14277,2,3527357970},head="",tail="88222"}, -- r152-interior-076
  {goal=1442,side=1,row=147,origin={1930.348258706468,1436.81592039801,242,180},target={1874.626865671642,1468.656716417911,235,184,142},bridge={241,180,239,182,15363,14628,4,4037387790},head="2",tail="7227"}, -- r152-interior-077
  {goal=1442,side=1,row=147,origin={1930.348258706468,1436.81592039801,242,180},target={1890.547263681592,1484.577114427861,237,186,146},bridge={241,180,239,182,15363,14628,4,4037387790},head="2",tail="3737"}, -- r152-interior-078
  {goal=1442,side=1,row=147,origin={1930.348258706468,1436.81592039801,242,180},target={1890.547263681592,1436.81592039801,237,180,144},bridge={241,180,239,182,15363,14628,4,4037387790},head="2",tail="7448"}, -- r152-interior-079
  {goal=1442,side=2,row=147,origin={1922.388059701493,1436.81592039801,241,180},target={1866.666666666667,1468.656716417911,234,184,142},bridge={241,180,239,182,15363,14628,4,4037387790},head="",tail="72227"}, -- r152-interior-080
  {goal=1442,side=2,row=147,origin={1922.388059701493,1436.81592039801,241,180},target={1890.547263681592,1492.537313432836,237,187,146},bridge={241,180,239,182,15363,14628,4,4037387790},head="",tail="37337"}, -- r152-interior-081
  {goal=1442,side=2,row=147,origin={1922.388059701493,1436.81592039801,241,180},target={1890.547263681592,1428.855721393035,237,179,144},bridge={241,180,239,182,15363,14628,4,4037387790},head="",tail="74448"}, -- r152-interior-082
 },
 [1446]={
  {goal=1446,side=1,row=118,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6897.512437810946,-3522.388059701493,-867,-443,136},bridge={-861,-445,-865,-445,3663,3600,6,3822086703},head="22",tail="77"}, -- r152-interior-083
  {goal=1446,side=1,row=118,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6881.592039800995,-3522.388059701493,-865,-443,140},bridge={-861,-445,-865,-445,3663,3600,6,3822086703},head="22",tail="33"}, -- r152-interior-084
  {goal=1446,side=1,row=118,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6889.55223880597,-3530.348258706468,-866,-444,138},bridge={-861,-445,-865,-445,3663,3600,6,3822086703},head="22",tail="7"}, -- r152-interior-085
  {goal=1446,side=2,row=118,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6889.55223880597,-3522.388059701493,-866,-443,140},bridge={-861,-445,-865,-445,3663,3600,6,3822086703},head="22",tail="37"}, -- r152-interior-086
  {goal=1446,side=2,row=118,origin={-6833.830845771145,-3538.308457711443,-859,-445},target={-6881.592039800995,-3530.348258706468,-865,-444,140},bridge={-861,-445,-865,-445,3663,3600,6,3822086703},head="22",tail="3"}, -- r152-interior-087
  {goal=1446,side=2,row=118,origin={-6849.751243781095,-3538.308457711443,-861,-445},target={-6897.512437810946,-3522.388059701493,-867,-443,136},bridge={-861,-445,-865,-445,3663,3600,6,3822086703},head="",tail="77"}, -- r152-interior-088
 },
 [1449]={
  {goal=1449,side=1,row=71,origin={-6754.228855721393,-2360.199004975124,-849,-297},target={-6722.388059701492,-2384.07960199005,-845,-300,-168},bridge={-847,-297,-847,-299,3611,3829,5,58652880},head="514",tail="61"}, -- r152-interior-089
  {goal=1449,side=1,row=71,origin={-6754.228855721393,-2344.278606965174,-849,-295},target={-6722.388059701492,-2384.07960199005,-845,-300,-168},bridge={-847,-297,-847,-299,3611,3829,5,58652880},head="614",tail="61"}, -- r152-interior-090
  {goal=1449,side=1,row=71,origin={-6746.268656716418,-2336.318407960199,-848,-294},target={-6722.388059701492,-2384.07960199005,-845,-300,-168},bridge={-847,-297,-847,-299,3611,3829,5,58652880},head="464",tail="61"}, -- r152-interior-091
  {goal=1449,side=2,row=71,origin={-6746.268656716418,-2328.358208955224,-848,-293},target={-6730.348258706468,-2384.07960199005,-846,-300,-168},bridge={-847,-297,-847,-299,3611,3829,5,58652880},head="4464",tail="6"}, -- r152-interior-092
  {goal=1449,side=2,row=71,origin={-6730.348258706468,-2328.358208955224,-846,-293},target={-6738.308457711443,-2376.119402985075,-847,-299,-170},bridge={-847,-297,-847,-299,3611,3829,5,58652880},head="28464",tail=""}, -- r152-interior-093
  {goal=1449,side=2,row=71,origin={-6762.189054726368,-2360.199004975124,-850,-297},target={-6730.348258706468,-2384.07960199005,-846,-300,-168},bridge={-847,-297,-847,-299,3611,3829,5,58652880},head="5114",tail="6"}, -- r152-interior-094
  {goal=1449,side=1,row=72,origin={-6706.467661691542,-2344.278606965174,-843,-295},target={-6666.666666666667,-2312.437810945274,-838,-291,-176},bridge={-843,-294,-839,-291,3611,3922,8,4124040269},head="3",tail="1"}, -- r152-interior-095
  {goal=1449,side=2,row=72,origin={-6706.467661691542,-2344.278606965174,-843,-295},target={-6674.626865671642,-2312.437810945274,-839,-291,-176},bridge={-843,-294,-839,-291,3611,3922,8,4124040269},head="3",tail=""}, -- r152-interior-096
  {goal=1449,side=1,row=120,origin={-8171.144278606966,-1389.054726368159,-1027,-175},target={-8218.905472636816,-1428.855721393035,-1033,-180,-174},bridge={-1027,-175,-1031,-175,2336,2274,10,3185740693},head="",tail="44488"}, -- r152-interior-097
  {goal=1449,side=1,row=120,origin={-8171.144278606966,-1381.094527363184,-1027,-174},target={-8210.945273631842,-1420.89552238806,-1032,-179,-176},bridge={-1027,-175,-1031,-175,2336,2274,10,3185740693},head="4",tail="4448"}, -- r152-interior-098
  {goal=1449,side=1,row=120,origin={-8171.144278606966,-1389.054726368159,-1027,-175},target={-8210.945273631842,-1436.81592039801,-1032,-181,-176},bridge={-1027,-175,-1031,-175,2336,2274,10,3185740693},head="",tail="444484"}, -- r152-interior-099
  {goal=1449,side=2,row=120,origin={-8171.144278606966,-1389.054726368159,-1027,-175},target={-8210.945273631842,-1428.855721393035,-1032,-180,-176},bridge={-1027,-175,-1031,-175,2336,2274,10,3185740693},head="",tail="44448"}, -- r152-interior-100
  {goal=1449,side=2,row=120,origin={-8171.144278606966,-1389.054726368159,-1027,-175},target={-8218.905472636816,-1420.89552238806,-1033,-179,-176},bridge={-1027,-175,-1031,-175,2336,2274,10,3185740693},head="",tail="44482"}, -- r152-interior-101
  {goal=1449,side=2,row=120,origin={-8171.144278606966,-1381.094527363184,-1027,-174},target={-8202.985074626866,-1420.89552238806,-1031,-179,-176},bridge={-1027,-175,-1031,-175,2336,2274,10,3185740693},head="4",tail="4444"}, -- r152-interior-102
  {goal=1449,side=1,row=121,origin={-6921.393034825871,-1428.855721393035,-870,-180},target={-6921.393034825871,-1365.174129353234,-870,-172,-274},bridge={-870,-179,-871,-174,3582,2211,10,2282063498},head="3",tail="35"}, -- r152-interior-103
  {goal=1449,side=1,row=121,origin={-6921.393034825871,-1428.855721393035,-870,-180},target={-6929.353233830846,-1373.134328358209,-871,-173,-272},bridge={-870,-179,-871,-174,3582,2211,10,2282063498},head="3",tail="3"}, -- r152-interior-104
  {goal=1449,side=1,row=121,origin={-6921.393034825871,-1428.855721393035,-870,-180},target={-6929.353233830846,-1389.054726368159,-871,-175,-272},bridge={-870,-179,-871,-174,3582,2211,10,2282063498},head="3",tail="4"}, -- r152-interior-105
  {goal=1449,side=2,row=121,origin={-6921.393034825871,-1428.855721393035,-870,-180},target={-6929.353233830846,-1365.174129353234,-871,-172,-272},bridge={-870,-179,-871,-174,3582,2211,10,2282063498},head="3",tail="33"}, -- r152-interior-106
  {goal=1449,side=2,row=121,origin={-6921.393034825871,-1428.855721393035,-870,-180},target={-6929.353233830846,-1381.094527363184,-871,-174,-272},bridge={-870,-179,-871,-174,3582,2211,10,2282063498},head="3",tail=""}, -- r152-interior-107
  {goal=1449,side=1,row=122,origin={-8171.144278606966,-1190.049751243781,-1027,-150},target={-8218.905472636816,-1229.850746268657,-1033,-155,-176},bridge={-1027,-150,-1031,-150,2338,2275,10,1874996771},head="",tail="44488"}, -- r152-interior-108
  {goal=1449,side=1,row=122,origin={-8171.144278606966,-1174.129353233831,-1027,-148},target={-8202.985074626866,-1221.890547263682,-1031,-154,-176},bridge={-1027,-150,-1031,-150,2338,2275,10,1874996771},head="44",tail="4444"}, -- r152-interior-109
  {goal=1449,side=1,row=122,origin={-8171.144278606966,-1190.049751243781,-1027,-150},target={-8210.945273631842,-1237.810945273632,-1032,-156,-176},bridge={-1027,-150,-1031,-150,2338,2275,10,1874996771},head="",tail="444484"}, -- r152-interior-110
  {goal=1449,side=2,row=122,origin={-8171.144278606966,-1182.089552238806,-1027,-149},target={-8210.945273631842,-1221.890547263682,-1032,-154,-176},bridge={-1027,-150,-1031,-150,2338,2275,10,1874996771},head="4",tail="4448"}, -- r152-interior-111
  {goal=1449,side=2,row=122,origin={-8171.144278606966,-1174.129353233831,-1027,-148},target={-8202.985074626866,-1213.930348258707,-1031,-153,-176},bridge={-1027,-150,-1031,-150,2338,2275,10,1874996771},head="44",tail="444"}, -- r152-interior-112
  {goal=1449,side=2,row=122,origin={-8171.144278606966,-1190.049751243781,-1027,-150},target={-8218.905472636816,-1237.810945273632,-1033,-156,-176},bridge={-1027,-150,-1031,-150,2338,2275,10,1874996771},head="",tail="444488"}, -- r152-interior-113
  {goal=1449,side=1,row=123,origin={-7120.398009950249,-1174.129353233831,-895,-148},target={-7096.517412935324,-1213.930348258707,-892,-153,-244},bridge={-894,-148,-890,-149,3443,2211,5,3813825225},head="1",tail="4488"}, -- r152-interior-114
  {goal=1449,side=1,row=123,origin={-7120.398009950249,-1166.169154228856,-895,-147},target={-7088.557213930349,-1205.970149253731,-891,-152,-246},bridge={-894,-148,-890,-149,3443,2211,5,3813825225},head="6",tail="448"}, -- r152-interior-115
  {goal=1449,side=1,row=123,origin={-7120.398009950249,-1166.169154228856,-895,-147},target={-7080.597014925374,-1198.009950248756,-890,-151,-248},bridge={-894,-148,-890,-149,3443,2211,5,3813825225},head="6",tail="44"}, -- r152-interior-116
  {goal=1449,side=2,row=123,origin={-7120.398009950249,-1166.169154228856,-895,-147},target={-7088.557213930349,-1213.930348258707,-891,-153,-248},bridge={-894,-148,-890,-149,3443,2211,5,3813825225},head="6",tail="4484"}, -- r152-interior-117
  {goal=1449,side=2,row=123,origin={-7120.398009950249,-1166.169154228856,-895,-147},target={-7096.517412935324,-1205.970149253731,-892,-152,-242},bridge={-894,-148,-890,-149,3443,2211,5,3813825225},head="6",tail="488"}, -- r152-interior-118
  {goal=1449,side=2,row=123,origin={-7112.437810945274,-1174.129353233831,-894,-148},target={-7096.517412935324,-1213.930348258707,-892,-153,-244},bridge={-894,-148,-890,-149,3443,2211,5,3813825225},head="",tail="4488"}, -- r152-interior-119
  {goal=1449,side=1,row=124,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7621.890547263682,-2216.915422885572,-958,-279,-270},bridge={-960,-283,-960,-282,2977,2211,2,258445294},head="32",tail="355"}, -- r152-interior-120
  {goal=1449,side=1,row=124,origin={-7621.890547263682,-2248.756218905473,-958,-283},target={-7621.890547263682,-2216.915422885572,-958,-279,-270},bridge={-960,-283,-960,-282,2977,2211,2,258445294},head="22",tail="355"}, -- r152-interior-121
  {goal=1449,side=1,row=124,origin={-7637.810945273632,-2248.756218905473,-960,-283},target={-7605.970149253732,-2216.915422885572,-956,-279,-272},bridge={-960,-283,-960,-282,2977,2211,2,258445294},head="",tail="35115"}, -- r152-interior-122
  {goal=1449,side=2,row=124,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7613.930348258707,-2216.915422885572,-957,-279,-272},bridge={-960,-283,-960,-282,2977,2211,2,258445294},head="2",tail="3515"}, -- r152-interior-123
  {goal=1449,side=2,row=124,origin={-7629.850746268657,-2248.756218905473,-959,-283},target={-7653.731343283583,-2208.955223880597,-962,-278,-268},bridge={-960,-283,-960,-282,2977,2211,2,258445294},head="2",tail="3377"}, -- r152-interior-124
  {goal=1449,side=2,row=124,origin={-7629.850746268657,-2256.716417910448,-959,-284},target={-7637.810945273632,-2208.955223880597,-960,-278,-270},bridge={-960,-283,-960,-282,2977,2211,2,258445294},head="32",tail="3333"}, -- r152-interior-125
  {goal=1449,side=1,row=125,origin={-7048.756218905472,-1317.412935323383,-886,-166},target={-7056.716417910447,-1397.014925373134,-887,-176,-264},bridge={-886,-168,-886,-177,3498,2211,18,3273138258},head="44",tail="7"}, -- r152-interior-126
  {goal=1449,side=1,row=125,origin={-7048.756218905472,-1317.412935323383,-886,-166},target={-7048.756218905472,-1404.97512437811,-886,-177,-264},bridge={-886,-168,-886,-177,3498,2211,18,3273138258},head="44",tail=""}, -- r152-interior-127
  {goal=1449,side=1,row=125,origin={-7048.756218905472,-1333.333333333333,-886,-168},target={-7056.716417910447,-1397.014925373134,-887,-176,-264},bridge={-886,-168,-886,-177,3498,2211,18,3273138258},head="",tail="7"}, -- r152-interior-128
  {goal=1449,side=2,row=125,origin={-7048.756218905472,-1317.412935323383,-886,-166},target={-7056.716417910447,-1404.97512437811,-887,-177,-264},bridge={-886,-168,-886,-177,3498,2211,18,3273138258},head="44",tail="2"}, -- r152-interior-129
  {goal=1449,side=2,row=125,origin={-7048.756218905472,-1333.333333333333,-886,-168},target={-7056.716417910447,-1404.97512437811,-887,-177,-264},bridge={-886,-168,-886,-177,3498,2211,18,3273138258},head="",tail="2"}, -- r152-interior-130
  {goal=1449,side=1,row=126,origin={-8139.303482587065,-1341.293532338309,-1023,-169},target={-8059.701492537313,-1365.174129353234,-1013,-172,-270},bridge={-1022,-168,-1016,-169,2247,2211,11,2347281629},head="5",tail="666"}, -- r152-interior-131
  {goal=1449,side=1,row=126,origin={-8139.303482587065,-1341.293532338309,-1023,-169},target={-8059.701492537313,-1317.412935323383,-1013,-166,-270},bridge={-1022,-168,-1016,-169,2247,2211,11,2347281629},head="5",tail="555"}, -- r152-interior-132
  {goal=1449,side=1,row=126,origin={-8131.343283582089,-1333.333333333333,-1022,-168},target={-8051.741293532338,-1309.452736318408,-1012,-165,-270},bridge={-1022,-168,-1016,-169,2247,2211,11,2347281629},head="",tail="5555"}, -- r152-interior-133
  {goal=1449,side=2,row=126,origin={-8131.343283582089,-1333.333333333333,-1022,-168},target={-8051.741293532338,-1373.134328358209,-1012,-173,-270},bridge={-1022,-168,-1016,-169,2247,2211,11,2347281629},head="",tail="6666"}, -- r152-interior-134
  {goal=1449,side=2,row=126,origin={-8147.26368159204,-1325.373134328358,-1024,-167},target={-8075.621890547264,-1365.174129353234,-1015,-172,-270},bridge={-1022,-168,-1016,-169,2247,2211,11,2347281629},head="61",tail="464"}, -- r152-interior-135
  {goal=1449,side=2,row=126,origin={-8139.303482587065,-1333.333333333333,-1023,-168},target={-8083.582089552239,-1373.134328358209,-1016,-173,-268},bridge={-1022,-168,-1016,-169,2247,2211,11,2347281629},head="1",tail="4648"}, -- r152-interior-136
 },
 [2652]={
  {goal=2652,side=1,row=129,origin={-2551.243781094528,752.2388059701493,-321,94},target={-2551.243781094528,712.4378109452737,-321,89,134},bridge={-321,93,-321,90,9972,9986,5,4114043205},head="4",tail="4"}, -- r152-interior-137
  {goal=2652,side=2,row=129,origin={-2551.243781094528,752.2388059701493,-321,94},target={-2551.243781094528,720.3980099502488,-321,90,134},bridge={-321,93,-321,90,9972,9986,5,4114043205},head="4",tail=""}, -- r152-interior-138
  {goal=2652,side=1,row=136,origin={-2614.925373134328,656.7164179104478,-329,82},target={-2654.726368159204,688.5572139303483,-334,86,100},bridge={-328,83,-331,84,9868,5422,5,1006069144},head="5",tail="3227"}, -- r152-interior-139
  {goal=2652,side=1,row=136,origin={-2614.925373134328,656.7164179104478,-329,82},target={-2646.766169154229,696.5174129353234,-333,87,100},bridge={-328,83,-331,84,9868,5422,5,1006069144},head="5",tail="3237"}, -- r152-interior-140
  {goal=2652,side=1,row=136,origin={-2614.925373134328,656.7164179104478,-329,82},target={-2638.805970149254,704.4776119402985,-332,88,98},bridge={-328,83,-331,84,9868,5422,5,1006069144},head="5",tail="3373"}, -- r152-interior-141
  {goal=2652,side=2,row=136,origin={-2614.925373134328,648.7562189054727,-329,81},target={-2646.766169154229,688.5572139303483,-333,86,102},bridge={-328,83,-331,84,9868,5422,5,1006069144},head="35",tail="327"}, -- r152-interior-142
  {goal=2652,side=2,row=136,origin={-2614.925373134328,648.7562189054727,-329,81},target={-2638.805970149254,696.5174129353234,-332,87,102},bridge={-328,83,-331,84,9868,5422,5,1006069144},head="35",tail="337"}, -- r152-interior-143
  {goal=2652,side=2,row=136,origin={-2614.925373134328,656.7164179104478,-329,82},target={-2622.885572139303,704.4776119402985,-330,88,102},bridge={-328,83,-331,84,9868,5422,5,1006069144},head="5",tail="3335"}, -- r152-interior-144
  {goal=2652,side=1,row=142,origin={-2256.716417910448,1150.248756218906,-284,144},target={-2224.875621890547,1182.089552238806,-280,148,148},bridge={-283,145,-283,147,10367,10368,2,436400535},head="5",tail="511"}, -- r152-interior-145
  {goal=2652,side=1,row=142,origin={-2240.796019900497,1158.208955223881,-282,145},target={-2224.875621890547,1182.089552238806,-280,148,148},bridge={-283,145,-283,147,10367,10368,2,436400535},head="2",tail="511"}, -- r152-interior-146
  {goal=2652,side=1,row=142,origin={-2256.716417910448,1150.248756218906,-284,144},target={-2232.835820895522,1190.049751243781,-281,149,148},bridge={-283,145,-283,147,10367,10368,2,436400535},head="5",tail="55"}, -- r152-interior-147
  {goal=2652,side=2,row=142,origin={-2256.716417910448,1158.208955223881,-284,145},target={-2224.875621890547,1182.089552238806,-280,148,148},bridge={-283,145,-283,147,10367,10368,2,436400535},head="1",tail="511"}, -- r152-interior-148
  {goal=2652,side=2,row=142,origin={-2248.756218905473,1150.248756218906,-283,144},target={-2224.875621890547,1182.089552238806,-280,148,148},bridge={-283,145,-283,147,10367,10368,2,436400535},head="3",tail="511"}, -- r152-interior-149
  {goal=2652,side=2,row=142,origin={-2256.716417910448,1150.248756218906,-284,144},target={-2232.835820895522,1174.129353233831,-281,147,152},bridge={-283,145,-283,147,10367,10368,2,436400535},head="5",tail="56"}, -- r152-interior-150
 },
        }
        for map,rows in pairs(extends) do
            if not bank[map] then bank[map]=rows
            else
                local current=bank[map]
                for _,row in ipairs(rows) do current[#current+1]=row end
            end
        end
    end
end

-- Separately signed ordinary approaches for exact pins whose normal
-- connected-component query returned unreachable. No edge is inferred:
-- the small bounded route joins replayed reciprocal atlas steps to the
-- unchanged signed connector and retains the original user-owned point.
local function matchesReverseDryFeeder(all,domain,bridge,witness,reverse,world,side,from,to,meta)
    local scope=bridge[11]
    local charts=type(scope)=="table" and scope[1]
    local anchors=type(scope)=="table" and scope[2]
    local a=type(anchors)=="table" and #anchors==1 and anchors[1]
    if type(a)~="table" or #a~=4 then return false end
    -- Any additional direction-dependent native anchor semantics require a
    -- separate proof. Check at most five keys, even if the row is malformed.
    local k
    for i=1,5 do
        k=next(a,k)
        if k==nil then break end
        if k~=1 and k~=2 and k~=3 and k~=4 then return false end
    end
    return type(reverse)=="table" and #reverse==6 and witness.reverseScope==reverse
        and AT.NQTDB and AT.NQTDB.MapPinDryLinks==all and all[world]==domain
        and domain.build=="71139" and domain.rows[witness.row]==bridge
        and bridge[9]=="exact-pair" and not bridge[10] and (not bridge[6] or bridge[6]==side)
        and type(charts)=="table" and #charts==2
        and from.map~=to.map and reverse[1]==to.map and reverse[2]==from.map
        and charts[1]==reverse[1] and charts[2]==reverse[2]
        and a[1]==reverse[3] and a[2]==reverse[4] and a[3]==reverse[5] and a[4]==reverse[6]
        and bridge[3]==meta[1] and bridge[4]==meta[2] and bridge[1]==meta[3] and bridge[2]==meta[4]
        and bridge[7] and bridge[7][2]==meta[5] and bridge[7][1]==meta[6]
        and bridge[5] and #bridge[5]==meta[7]
end

-- A second leg is only available from an explicit native scoped record.
-- This reads the existing surveyed vertices, never inserts generic graph edges.
local function matchesDryContinuationAnchor(row,meta,scope,rev,fromMap,toMap,side)
    if type(row)~="table" or type(meta)~="table" or #meta~=8
        or type(scope)~="table" or #scope~=6 or type(rev)~="boolean"
        or row[9]~="exact-pair" or row[10] or row[6] and row[6]~=side
        or type(row[5])~="table" or #row[5]~=meta[7] or #row[5]<2 or #row[5]>32
        or type(row[7])~="table" or type(row[11])~="table" then return false end
    local maps,pairs=row[11][1],row[11][2]
    local a,b=maps,maps
    if type(maps)=="table" then
        if #maps~=2 then return false end
        a,b=maps[1],maps[2]
    end
    if a~=scope[1] or b~=scope[2] or (rev and b or a)~=fromMap or (rev and a or b)~=toMap
        or type(pairs)~="table" or #pairs~=1 then return false end
    local pair=pairs[1]
    if type(pair)~="table" or #pair~=4 or pair[1]~=scope[3] or pair[2]~=scope[4]
        or pair[3]~=scope[5] or pair[4]~=scope[6] then return false end
    local k
    for i=1,5 do
        k=next(pair,k)
        if k==nil then break end
        if k~=1 and k~=2 and k~=3 and k~=4 then return false end
    end
    local x,y,first,last=1,3,1,2
    if rev then x,y,first,last=3,1,2,1 end
    return row[x]==meta[1] and row[x+1]==meta[2] and row[y]==meta[3] and row[y+1]==meta[4]
        and row[7][first]==meta[5] and row[7][last]==meta[6]
end

local function matchesDryContinuationHash(points,rev,signed)
    local h=2166136261
    for i=1,#points do
        local p=points[rev and #points+1-i or i]
        local x,y
        if type(p)=="table" then x,y=p[1],p[2] end
        if not finite(x) or not finite(y) then return false end
        h=(h*131+floor(x*1000000+.5))%4294967296
        h=(h*131+floor(y*1000000+.5))%4294967296
    end
    return h==signed
end

local function checkedDryContinuationCell(D,i,j,group,height)
    local A,B=i-D.tx*D.cells,j-D.ty*D.cells
    local mask,z,layer,narrow=bits(D,A,B)
    return mask and not layer and not narrow and z==height and component(D,A,B)==group
end

local function exactDryPinFeeder(rows,from,to)
    if not to or not C_Map or geometryEvidenceBuild()~="71139" then return end
    local D=data(from)
    if not D or D.navigationBuild~=71139 or D.cells~=67 or not D.endpointFlags2
        or D.topologyProof~=dryFeederTopology[D.world] then return end
    local side=playerSide()
    if side~=1 and side~=2 then return end
    local world,x,y=project(from)
    local W,X,Y=project(to)
    if world~=D.world or W~=world then return end
    local function exact(a,b,c,d) return (a-c)^2+(b-d)^2<.002^2 end
    local witness
    for _,r in ipairs(rows) do
        if r.goal==to.map and r.side==side and exact(x,y,r.origin[1],r.origin[2])
            and exact(X,Y,r.target[1],r.target[2]) then witness=r;break end
    end
    if not witness then return end
    local apiMap,owner=C_Map,AT.char
    local function clean(a) return not issecretvalue or not issecretvalue(a) end
    local function outside(fn,...)
        local a=call(fn,...)
        return clean(a) and a==false
    end
    local function atlasZone(id)
        local info=call(apiMap.GetMapInfo,id)
        if not clean(info) or type(info)~="table" then return false end
        local mid,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        return finite(mid) and mid==id and finite(kind) and kind==zone and finite(parent)
            and parent==(world==0 and 1415 or 1414)
    end
    local function unblocked()
        local best=call(apiMap.GetBestMapForUnit,"player")
        return rawequal(apiMap,C_Map) and rawequal(owner,AT.char)
            and playerSide()==side and geometryEvidenceBuild()=="71139"
            and finite(best) and best==from.map and atlasZone(from.map) and atlasZone(to.map)
            and outside(IsIndoors) and outside(IsInInstance) and outside(IsSwimming)
            and outside(IsFlying) and outside(UnitOnTaxi,"player")
            and (type(IsFalling)~="function" or outside(IsFalling))
            and (type(UnitInVehicle)~="function" or outside(UnitInVehicle,"player"))
            and (type(UnitIsDeadOrGhost)~="function" or outside(UnitIsDeadOrGhost,"player"))
    end
    local function same(a,b)
        return clean(a) and clean(b) and type(a)=="table" and type(b)=="table"
            and finite(a.map) and finite(a.x) and finite(a.y)
            and finite(b.map) and finite(b.x) and finite(b.y)
            and a.map==b.map and a.x==b.x and a.y==b.y
    end
    local function pin(confirmSource)
        if confirmSource then
            local id,source=call(AT.GetWalkingNavigationID)
            if not finite(id) or id~=-1 or not clean(source) or source~="waypoint" then return end
        end
        local active,open,raw=call(AT.GetSelectedUserWaypoint)
        if not same(active,to) then return end
        if finite(raw) then
            if raw~=to.map or call(apiMap.HasUserWaypoint)~=true then return end
            local native=call(AT.GetNativeUserWaypoint)
            if not same(native,to) then return end
            return true,nil,native
        elseif clean(open) and type(open)=="table" then return true,open end
    end
    if not unblocked() then return end
    local owned,open,native=pin(true)
    if not owned then return end
    local function liveGround(h)
        local U,V,z,w=call(UnitPosition,"player")
        if not (finite(U) and finite(V) and finite(z) and finite(w) and w==world and exact(U,V,x,y) and abs(z-h)<=.8) then return false end
        local v=call(apiMap.GetPlayerMapPosition,from.map,"player")
        if not clean(v) or not v then return false end
        local u,b=call(v.GetXY,v)
        return finite(u) and finite(b) and abs(u-from.x)<=.000001 and abs(b-from.y)<=.000001
    end
    local first,last,meta=witness.origin,witness.target,witness.bridge
    local s,t=witness.head,witness.tail
    if type(s)~="string" or type(t)~="string" or #s+#t>12 then return end
    local all=AT.NQTDB and AT.NQTDB.MapPinDryLinks
    local domain=all and all[world]
    local bridge=domain and domain.build=="71139" and domain.rows[witness.row]
    if not bridge or bridge[9]~="exact-pair" or bridge[10] or bridge[6] and bridge[6]~=side
        or not bridge[7] or not bridge[5] or #bridge[5]~=meta[7] or #bridge[5]>32 then return end
    -- The older route engine has separately replayed exact native control
    -- paths for this orientation. Only a frozen reverse scope may opt in;
    -- a reversed or nearby pin alone never creates a route.
    local reverse,follow,reentry=witness.reverseScope,witness.follow,witness.reentry
    if witness.requiresReentry and not reentry then return end
    local second,more,join,firstRev,secondRev,settledRev
    if follow~=nil then
        if type(follow)~="table" or reverse~=nil or reentry~=nil or from.map==to.map
            or type(follow.row)~="number" or follow.row==witness.row
            or type(follow.join)~="string" or #s+#t+#follow.join>12
            or type(follow.heights)~="table" or #follow.heights~=4 then return end
        second,more,join=domain.rows[follow.row],follow.bridge,follow.join
        firstRev,secondRev=follow.firstRev,follow.secondRev
        if not matchesDryContinuationAnchor(bridge,meta,follow.firstScope,firstRev,from.map,to.map,side)
            or not matchesDryContinuationAnchor(second,more,follow.secondScope,secondRev,to.map,to.map,side)
            or meta[7]+more[7]>32 or meta[6]~=more[5] or meta[5]==more[6]
            or meta[5]==meta[6] or more[5]==more[6]
            or not checkedDryContinuationCell(D,meta[1],meta[2],meta[5],follow.heights[1])
            or not checkedDryContinuationCell(D,meta[3],meta[4],meta[6],follow.heights[2])
            or not checkedDryContinuationCell(D,more[1],more[2],more[5],follow.heights[3])
            or not checkedDryContinuationCell(D,more[3],more[4],more[6],follow.heights[4]) then return end
    elseif reentry~=nil then
        if reverse~=nil or from.map~=to.map or type(reentry)~="table" or witness.requiresReentry~=true then return end
        settledRev=reentry.rev
        if not matchesDryContinuationAnchor(bridge,meta,reentry.scope,settledRev,from.map,to.map,side) then return end
    elseif reverse~=nil then
        if not matchesReverseDryFeeder(all,domain,bridge,witness,reverse,world,side,from,to,meta) then return end
    elseif bridge[1]~=meta[1] or bridge[2]~=meta[2] or bridge[3]~=meta[3] or bridge[4]~=meta[4]
        or bridge[7][1]~=meta[5] or bridge[7][2]~=meta[6] then return end
    local A,B=first[3]-D.tx*D.cells,first[4]-D.ty*D.cells
    local U,V=last[3]-D.tx*D.cells,last[4]-D.ty*D.cells
    local m,h,layer,narrow=bits(D,A,B)
    local M,H,stacked,thin=bits(D,U,V)
    local hx,hy=cellCenter(D,A,B)
    local tx,ty=cellCenter(D,U,V)
    if not (m and M and not layer and not narrow and not stacked and not thin and H==last[5]
        and exact(hx,hy,x,y) and exact(tx,ty,X,Y) and liveGround(h)) then return end
    local hazards=factionHazards(world)
    if not hazards or not approachSafe(D,hazards,from,A,B) or not approachSafe(D,hazards,to,U,V)
        or cutSeparated(D,A,B,U,V) then return end
    local px,py=A,B
    local raw={}
    local function vertex(a,b)
        if not finite(a) or not finite(b) then return false end
        local tail=raw[#raw]
        if tail then
            if abs(tail[1]-a)<1e-9 and abs(tail[2]-b)<1e-9 then return true end
            -- Same exact settlement intersection, with the existing
            -- edge-padded buckets instead of scanning an entire world.
            for i=floor(math.min(tail[1],a)/TILE),floor(math.max(tail[1],a)/TILE) do
                for j=floor(math.min(tail[2],b)/TILE),floor(math.max(tail[2],b)/TILE) do
                    local guards=hazards.buckets[bucket(i,j)]
                    if guards and intersects(guards,tail[1],tail[2],a,b) then return false end
                end
            end
            -- Drop only points exactly collinear in the same direction.
            -- This changes no signed line segment or physical trace.
            while #raw>=2 do
                local pre=raw[#raw-1]
                local u,v=tail[1]-pre[1],tail[2]-pre[2]
                local x,y=a-tail[1],b-tail[2]
                if abs(u*y-v*x)>1e-9 or u*x+v*y<=0 then break end
                raw[#raw]=nil;tail=raw[#raw]
            end
        end
        raw[#raw+1]={a,b};return true
    end
    local function feeder(order,i,j,g)
        if component(D,px,py)~=g then return false end
        for k=1,#order do
            local d=order:byte(k)-48
            if not dx[d] then return false end
            local a,b=px+dx[d],py+dy[d]
            local F,_,L,N=bits(D,px,py)
            local G,_,l,n=bits(D,a,b)
            local rev=d<=4 and (d%2==1 and d+1 or d-1) or 13-d
            if not (F and G and not L and not N and not l and not n
                and floor(F/2^(d-1))%2==1 and floor(G/2^(rev-1))%2==1
                and not cutSeparated(D,px,py,a,b) and vertex(cellCenter(D,a,b))) then return false end
            px,py=a,b
        end
        -- Reciprocal ordinary edges above preserve the component.
        -- Check both ends against the frozen bridge identity.
        return px==i and py==j and component(D,i,j)==g
    end
    if not vertex(hx,hy)
        or not feeder(s,meta[1]-D.tx*D.cells,meta[2]-D.ty*D.cells,meta[5]) then return end
    local hash=2166136261
    local rows=bridge[5]
    local walkReverse=reverse or firstRev or settledRev
    for i=1,#rows do
        local p=rows[walkReverse and #rows+1-i or i]
        local a,b=p[1],p[2]
        if not vertex(a,b) then return end
        hash=(hash*131+floor(a*1000000+.5))%4294967296
        hash=(hash*131+floor(b*1000000+.5))%4294967296
    end
    if hash~=meta[8] then return end
    px,py=meta[3]-D.tx*D.cells,meta[4]-D.ty*D.cells
    local finishGroup,secondRows=meta[6]
    if not vertex(cellCenter(D,px,py)) then return end
    if follow then
        if not feeder(join,more[1]-D.tx*D.cells,more[2]-D.ty*D.cells,more[5]) then return end
        local joinHash=2166136261
        secondRows=second[5]
        for i=1,#secondRows do
            local p=secondRows[secondRev and #secondRows+1-i or i]
            local a,b=p[1],p[2]
            if not vertex(a,b) then return end
            joinHash=(joinHash*131+floor(a*1000000+.5))%4294967296
            joinHash=(joinHash*131+floor(b*1000000+.5))%4294967296
        end
        if joinHash~=more[8] then return end
        px,py=more[3]-D.tx*D.cells,more[4]-D.ty*D.cells
        if not vertex(cellCenter(D,px,py)) then return end
        finishGroup=more[6]
    end
    if not feeder(t,U,V,finishGroup) or #raw<2 or #raw>24 then return end
    local function on(chart,a,b,witnessOnly)
        local id,p=call(apiMap.GetMapPosFromWorldPos,world,call(CreateVector2D,a,b),chart)
        if not clean(id) or id~=chart or not clean(p) or not p then return end
        local u,v=call(p.GetXY,p)
        local secret=issecretvalue
        -- For plain numbers these closed bounds also reject NaN and
        -- infinity. Do not read restricted values even for this check.
        if secret and (secret(u) or secret(v)) or type(u)~="number" or type(v)~="number"
            or not (u>=0 and u<=1 and v>=0 and v<=1) or not(CreateVector2D and C_Map) then return end
        -- The admitted chart and captured finite UV are already checked.
        -- Keep the independent native forward observation from rebuilt UV;
        -- do not build a route-point table for an endpoint-only witness.
        local w,back=call(C_Map.GetWorldPosFromMapPos,chart,CreateVector2D(u,v))
        if not clean(w) or w~=world or not back or not clean(back) then return end
        local x,y=call(back.GetXY,back)
        secret=issecretvalue
        -- The signed raw XY are already finite. With a fixed finite
        -- radius no non-finite round trip can satisfy this predicate.
        if (not secret or not (secret(x) or secret(y))) and type(x)=="number" and type(y)=="number"
            and (x-a)^2+(y-b)^2<=.10^2 then
            if witnessOnly then return true end
            return {map=id,x=u,y=v}
        end
    end
    -- The prelude is bounded by 12 dry steps and 32 signed witnesses.
    -- Like the existing solver, time the native projection work itself.
    -- No extra callbacks and no partial path on a failure.
    local begin=call(debugprofilestop)
    local function inBudget()
        if not finite(begin) then return true end
        local now=call(debugprofilestop)
        return finite(now) and now>=begin and now-begin<=1.5
    end
    if not on(from.map,hx,hy,true) or not on(to.map,tx,ty,true) then return end
    local points,cumulative,yards={from},{0},0
    for i=2,#raw do
        if (i%4==0 or i==#raw) and not inBudget() then return end
        local a,b=raw[i],raw[i-1]
        yards=yards+sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
        local p=i==#raw and to or on(from.map,a[1],a[2])
            or from.map~=to.map and on(to.map,a[1],a[2])
        if not p then return end
        points[i],cumulative[i]=p,yards
    end
    if not inBudget() or not unblocked() or not liveGround(h)
        or not rawequal(factionHazards(world),hazards)
        or reverse and (not rawequal(rows,bridge[5])
            or not matchesReverseDryFeeder(all,domain,bridge,witness,reverse,world,side,from,to,meta)) then return end
    local stillOwned,nextOpen,nextNative=pin()
    if not inBudget() or not stillOwned or not rawequal(open,nextOpen) or native and not same(native,nextNative) then return end
    if reentry and (witness.reentry~=reentry or reentry.rev~=settledRev or witness.requiresReentry~=true
        or AT.NQTDB.MapPinDryLinks~=all or all[world]~=domain or domain.build~="71139"
        or domain.rows[witness.row]~=bridge or bridge[5]~=rows
        or not matchesDryContinuationAnchor(bridge,meta,reentry.scope,settledRev,from.map,to.map,side)
        or not matchesDryContinuationHash(rows,settledRev,meta[8])) then return end
    if follow and (witness.follow~=follow or follow.bridge~=more or follow.join~=join
        or AT.NQTDB.MapPinDryLinks~=all or all[world]~=domain or domain.build~="71139"
        or domain.rows[witness.row]~=bridge or domain.rows[follow.row]~=second
        or bridge[5]~=rows or second[5]~=secondRows or follow.firstRev~=firstRev or follow.secondRev~=secondRev
        or not matchesDryContinuationAnchor(bridge,meta,follow.firstScope,firstRev,from.map,to.map,side)
        or not matchesDryContinuationAnchor(second,more,follow.secondScope,secondRev,to.map,to.map,side)
        or not checkedDryContinuationCell(D,meta[3],meta[4],meta[6],follow.heights[2])
        or not checkedDryContinuationCell(D,more[1],more[2],more[5],follow.heights[3])
        or not matchesDryContinuationHash(rows,firstRev,meta[8])
        or not matchesDryContinuationHash(secondRows,secondRev,more[8])) then return end
    return {waypoints=points,cumulativeYards=cumulative,yards=yards,navVersion=api.NavVersion(),
        roadAware=false,targetIndex=1,verifiedDryFeeder=true}
end

-- Cold counterpart is an exact stock placement on the same ordinary floor,
-- not an admission rule for any other endpoint in the two charts.
local function verifyColdNativeCounterpart(rows,from,to)
    if not rows or #rows>8 or not C_Map or geometryEvidenceBuild()~="71139" then return end
    local D=data(from)
    if not D or D.navigationBuild~=71139 or not D.endpointFlags2 or D.cells~=67
        or D.topologyProof~=dryFeederTopology[D.world] then return end
    local w,a,b=project(from)
    local world,x,y=project(to)
    local side=playerSide()
    if not (world==w and w==D.world and (world==0 or world==1) and (side==1 or side==2)) then return end
    local function close(u,v,X,Y) return (u-X)^2+(v-Y)^2<.002^2 end
    local row
    for _,r in ipairs(rows) do
        if r[1]==world and r[2]==side and close(a,b,r[3],r[4]) and close(x,y,r[6],r[7]) then
            row=r;break
        end
    end
    if not row or row[8]==to.map then return end
    local maps,character=C_Map,AT.char
    local info,forward,inverse,reader,has=maps.GetMapInfo,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,
        maps.GetUserWaypoint,maps.HasUserWaypoint
    local root=world==0 and 1415 or 1414
    local hazards=factionHazards(world)
    if not hazards then return end
    local function clean(v) return not issecretvalue or not issecretvalue(v) end
    local function outside(fn,...)
        local v=call(fn,...);return clean(v) and v==false
    end
    local function same(p,q)
        return clean(p) and clean(q) and type(p)=="table" and type(q)=="table"
            and finite(p.map) and finite(p.x) and finite(p.y) and finite(q.map) and finite(q.x) and finite(q.y)
            and p.map==q.map and p.x==q.x and p.y==q.y
    end
    local function stock()
        local id,source=call(AT.GetWalkingNavigationID)
        local present=call(has)
        if not finite(id) or id~=-1 or not clean(source) or source~="waypoint"
            or not clean(present) or present~=true then return end
        local ok,p,replacement,rawChart,metadataGap,raw=pcall(AT.GetSelectedUserWaypoint)
        if not ok or not same(p,to) or replacement~=nil or rawChart~=root or metadataGap~=nil
            or not same(raw,call(AT.GetNativeUserWaypoint)) or raw.map~=root then return end
        local X,u,v=project(raw)
        if X==world and close(u,v,x,y) then return raw end
    end
    local function chart(id,kind,parent)
        local data=call(info,id)
        if not clean(data) or type(data)~="table" then return false end
        local mid,k,p=rawget(data,"mapID"),rawget(data,"mapType"),rawget(data,"parentMapID")
        return finite(mid) and mid==id and finite(k) and k==kind and finite(p) and p==parent
    end
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local continent=Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
    local function scoped(id,u,v)
        local map,vec=call(inverse,world,call(CreateVector2D,u,v),id)
        if not finite(map) or map~=id or not clean(vec) or not vec then return end
        local x,y=call(vec.GetXY,vec)
        if not (finite(x) and finite(y) and x>=0 and x<=1 and y>=0 and y<=1) then return end
        local p={map=id,x=x,y=y};local w,X,Y=project(p)
        if w==world and close(u,v,X,Y) then return p end
    end
    local function matched(p,q)
        return p and q and math.abs(p.x-q.x)<1e-7 and math.abs(p.y-q.y)<1e-7
    end
    local function guarded(expectedRaw)
        if not (rawequal(C_Map,maps) and rawequal(AT.char,character)
            and rawequal(maps.GetMapInfo,info) and rawequal(maps.GetWorldPosFromMapPos,forward)
            and rawequal(maps.GetMapPosFromWorldPos,inverse) and rawequal(maps.GetUserWaypoint,reader)
            and rawequal(maps.HasUserWaypoint,has) and playerSide()==side and geometryEvidenceBuild()=="71139"
            and rawequal(data(from),D) and rawequal(factionHazards(world),hazards)
            and outside(IsIndoors) and outside(IsInInstance) and outside(IsSwimming)
            and outside(IsFlying) and outside(UnitOnTaxi,"player")
            and (type(IsFalling)~="function" or outside(IsFalling))
            and (type(UnitInVehicle)~="function" or outside(UnitInVehicle,"player"))
            and (type(UnitIsDeadOrGhost)~="function" or outside(UnitIsDeadOrGhost,"player"))) then return end
        local live=call(maps.GetBestMapForUnit,"player")
        if not finite(live) or live~=from.map or not chart(root,continent,947)
            or not chart(from.map,zone,root) or not chart(to.map,zone,root) or not chart(row[8],zone,root) then return end
        local X,Y,z,Z=call(UnitPosition,"player")
        if not (finite(X) and finite(Y) and finite(z) and finite(Z) and Z==world
            and close(a,b,X,Y) and abs(z-row[5])<=.8) then return end
        local pos=call(maps.GetPlayerMapPosition,from.map,"player")
        if not clean(pos) or not pos then return end
        local u,v=call(pos.GetXY,pos)
        if not (finite(u) and finite(v) and abs(u-from.x)<1e-7 and abs(v-from.y)<1e-7
            and matched(scoped(from.map,a,b),from) and matched(scoped(to.map,x,y),to)
            and AT.IsRecoveredWaypointOriginGround(from,world,X,Y,z)
            and AT.IsBundledColdOutdoorPin(to,world)) then return end
        local raw=stock()
        if not raw or expectedRaw and not same(raw,expectedRaw) then return end
        local known=scoped(row[8],x,y)
        if known and AT.IsBundledColdOutdoorPin(known,world) then return known,raw end
    end
    local goal,raw=guarded()
    if not goal then return end
    local function verify(path)
        if type(path)~="table" or path.roadAware~=false or not finite(path.yards)
            or abs(path.yards-row[9])>=.002 or path.yards>350 or not path.waypoints
            or #path.waypoints~=row[10] or #path.waypoints>128 or not path.cumulativeYards
            or #path.cumulativeYards~=#path.waypoints then return false end
        local h=8831
        local function add(v) h=(h*131+floor(v*10000+.5))%2147483647 end
        for i,p in ipairs(path.waypoints) do
            local w,u,v=project(p);local cost=path.cumulativeYards[i]
            if w~=world or not finite(cost) then return false end
            add(u);add(v);add(cost)
        end
        if h~=row[11] then return false end
        local again=guarded(raw)
        return same(again,goal)
    end
    return goal,verify
end

local function walkPinnedWithDryFeeders(owner,from,to,callback,onWork)
    local bank=AT.NQTDB and AT.NQTDB.VerifiedDryPinFeeds
    local rows=bank and from and bank[from.map]
    if not rows then return walkGatewayPath(owner,from,to,callback,onWork) end
    -- Never preempt an existing route or convert a busy/wrong-floor/unsafe
    -- refusal into a signed one. This is a fallback for genuine graph misses.
    local function resolved(path,reason,...)
        if not path and reason=="unreachable" then
            local exact=exactDryPinFeeder(rows,from,to)
            if exact then return callback(exact) end
        end
        return callback(path,reason,...)
    end
    local cancel,reason=walkGatewayPath(owner,from,to,resolved,onWork)
    if not cancel and reason=="unreachable" then
        local path=exactDryPinFeeder(rows,from,to)
        if path then callback(path);return function() end end
    end
    return cancel,reason
end

local function walkPinnedStock(owner,from,to,callback,onWork)
    local proofs=AT.NQTDB and AT.NQTDB.NativeColdChartCounterparts
    local scoped=proofs and from and proofs[from.map]
    local native=scoped and to and scoped[to.map]
    if not native then return walkPinnedWithDryFeeders(owner,from,to,callback,onWork) end
    local stopped,primary,alternate
    local function fallback()
        if stopped then return false end
        local goal,valid=verifyColdNativeCounterpart(native,from,to)
        if not goal then return false end
        local done,work=false,0
        local function completed(path)
            if stopped or done then return end
            done=true
            if path and valid(path) then
                path.verifiedColdChartCounterpart=true
                callback(path)
            else callback(nil,"unreachable") end
        end
        alternate=walkGatewayPath(owner,from,goal,completed,function()
            if stopped or done then return end
            work=work+1
            if work>24 then
                if alternate then alternate() end
                completed()
            elseif onWork then onWork() end
        end)
        if alternate and work>24 then alternate() end
        return alternate~=nil or done
    end
    local function resolved(path,reason,...)
        if stopped then return end
        if not path and reason=="unreachable" and fallback() then return end
        return callback(path,reason,...)
    end
    local reason
    primary,reason=walkPinnedWithDryFeeders(owner,from,to,resolved,onWork)
    if not primary and not (reason=="unreachable" and fallback()) then return nil,reason end
    return function()
        stopped=true
        if primary then primary() end
        if alternate then alternate() end
    end,primary and reason or nil
end

local freewindWalkStages={
 [1]={x=-679,y=-319,tx=-5403.9,ty=-2411.5,low=-55,high=-37,
  path={
   [5592767]="5511",
   [5592768]="1511",
   [5596864]="511",
   [5600960]="51",
   [5600961]="11",
   [5605056]="5",
   [5605057]="1",
   [5609153]="",
   [5613249]="2",
   [5613250]="8",
   [5613251]="48",
   [5617344]="72",
   [5617345]="22",
   [5617346]="82",
   [5617347]="88",
   [5621440]="722",
   [5621441]="222",
   [5621442]="822",
   [5625535]="7722",
   [5625536]="7222",
   [5625537]="2222",
   [5625538]="8222",
   [5625539]="8822",
   [5629630]="77722",
   [5629631]="77222",
   [5629632]="72222",
   [5629633]="22222",
   [5629634]="82222",
   [5629635]="88222",
   [5629637]="6888222",
   [5629640]="6444888222",
   [5629641]="64444888222",
   [5633723]="33777722",
   [5633724]="3777722",
   [5633725]="777722",
   [5633726]="777222",
   [5633727]="772222",
   [5633728]="722222",
   [5633729]="222222",
   [5633730]="822222",
   [5633731]="882222",
   [5633732]="888222",
   [5633733]="4888222",
   [5633734]="44888222",
   [5633735]="444888222",
   [5633736]="4444888222",
   [5637816]="33733777722",
   [5637817]="3733777722",
   [5637818]="733777722",
   [5637821]="7777222",
   [5637824]="7222222",
   [5637825]="2222222",
   [5637826]="8222222",
   [5637827]="8822222",
   [5637828]="8882222",
   [5637829]="8888222",
   [5637830]="84888222",
   [5637831]="844888222",
   [5637832]="8444888222",
   [5637833]="84444888222",
   [5637834]="484444888222",
  }},
 [2]={x=-681,y=-308,tx=-5170.2,ty=-2567.3,low=84,high=95,
  path={
   [5572301]="1611111",
   [5576397]="611111",
   [5576398]="661111",
   [5580490]="55111",
   [5580491]="51111",
   [5580492]="11111",
   [5580493]="61111",
   [5580494]="66111",
   [5580497]="6446611",
   [5580498]="46446611",
   [5584586]="5511",
   [5584587]="5111",
   [5584588]="1111",
   [5584589]="6111",
   [5584590]="6611",
   [5584591]="46611",
   [5584592]="446611",
   [5588683]="511",
   [5588684]="111",
   [5588685]="611",
   [5588688]="16644",
   [5588689]="66644",
   [5588690]="666444",
   [5592778]="351",
   [5592779]="51",
   [5592780]="11",
   [5592781]="61",
   [5592784]="6644",
   [5592785]="66444",
   [5592786]="664444",
   [5592787]="6644444",
   [5596876]="1",
   [5596877]="6",
   [5596878]="64",
   [5596879]="644",
   [5596880]="6444",
   [5596881]="64444",
   [5596882]="644444",
   [5596883]="6444444",
   [5600971]="3",
   [5600972]="",
   [5600973]="4",
   [5600974]="44",
   [5600975]="444",
   [5600976]="4444",
   [5600977]="44444",
   [5600978]="444444",
   [5600979]="4444444",
   [5605070]="84",
   [5605072]="8444",
   [5605073]="84444",
   [5609169]="88444",
   [5613265]="288444",
   [5613266]="888444",
  }},
}

-- The lift's shaft and two waiting stands have vertically ambiguous packed
-- cells. A verified first leg stops on one ordinary approach, not a platform.
local function freewindApproachScope(from,goal)
    if not (from and goal and from.map==1441 and goal.map==1441 and AT.db
        and AT.db.enabled~=false and AT.db.showQuestRoute~=false and AT.db.showQuestFlightAdvice~=false) then return end
    local _,build=call(GetBuildInfo)
    local function plain(v) return not issecretvalue or not issecretvalue(v) end
    local function no(fn,...)
        local x=call(fn,...);return plain(x) and x==false
    end
    if not (plain(build) and build=="71346" and C_Map and playerSide()==2
        and no(IsIndoors) and no(IsInInstance) and no(IsSwimming) and no(IsFlying)
        and no(UnitOnTaxi,"player") and no(InCombatLockdown) and no(IsFalling)
        and (type(UnitInVehicle)~="function" or no(UnitInVehicle,"player"))
        and (type(UnitIsDeadOrGhost)~="function" or no(UnitIsDeadOrGhost,"player"))) then return end
    local active=call(C_Map.GetBestMapForUnit,"player")
    local info=call(C_Map.GetMapInfo,1441)
    if not finite(active) or active~=1441 or not plain(info) or type(info)~="table" then return end
    local id,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not finite(id) or id~=1441 or not finite(kind) or kind~=zone or not finite(parent) or parent~=1414 then return end
    local changed=call(C_Map.HasUserWaypoint)
    if not plain(changed) or changed~=true then return end
    local qu,source=call(AT.GetWalkingNavigationID)
    if not finite(qu) or qu~=-1 or not plain(source) or source~="waypoint" then return end
    local raw=call(AT.GetNativeUserWaypoint)
    if not plain(raw) or type(raw)~="table" or raw.map~=1441 or raw.x~=goal.x or raw.y~=goal.y then return end
    local w,x,y=project(from);local W,X,Y=project(goal)
    if w~=1 or W~=w then return end
    local stage
    for i,s in ipairs(freewindWalkStages) do
        -- Any exact stock pin inside the same independently signed dry
        -- destination cell can use this approach; the raw pin stays exact.
        -- Do not admit a nearby cell, stacked ledge, or another platform.
        if (s.tx-X)^2+(s.ty-Y)^2<=8^2
            and floor(s.tx/TILE*67)==floor(X/TILE*67)
            and floor(s.ty/TILE*67)==floor(Y/TILE*67) then stage=i;break end
    end
    if not stage then return end
    local spec=freewindWalkStages[stage]
    local D=data(from);if not D or D.world~=1 or D.navigationBuild~=71139 or D.cells~=67
        or D.topologyProof~=dryFeederTopology[1] or not D.endpointFlags2 then return end
    local px,py,z,live=call(UnitPosition,"player")
    if not (finite(px) and finite(py) and finite(z) and finite(live) and live==1
        and (px-x)^2+(py-y)^2<=.10^2 and z>=spec.low and z<=spec.high
        and AT.IsRecoveredWaypointOriginGround(from,1,px,py,z)
        and AT.IsBundledColdOutdoorPin(goal,1)) then return end
    local A,B=floor(x/TILE*D.cells),floor(y/TILE*D.cells)
    local order=spec.path[(A+2048)*4096+B+2048]
    if order==nil or #order>12 then return end
    local p=projectOut(1,x,y,1441)
    local q=projectOut(1,X,Y,1441)
    if not (p and q and abs(p.x-from.x)<1e-7 and abs(p.y-from.y)<1e-7
        and abs(q.x-goal.x)<1e-7 and abs(q.y-goal.y)<1e-7) then return end
    return stage,D,A,B,order,x,y,raw
end
local function freewindApproachPath(from,goal)
    local stage,D,A,B,order,_,_,raw=freewindApproachScope(from,goal)
    if not stage or #order==0 then return end
    local maps,character=C_Map,AT.char
    local h=factionHazards(1);if not h then return end
    local function exactPoint(x,y)
        local p=projectOut(1,x,y,1441)
        if not p then return end
        local world,X,Y=project(p)
        if world==1 and (x-X)^2+(y-Y)^2<=.10^2 then return p end
    end
    local p,c,dist={},{},0
    local i,j=A-D.tx*D.cells,B-D.ty*D.cells
    local x,y=cellCenter(D,i,j)
    p[1],c[1]=exactPoint(x,y),0
    if not p[1] then return end
    for k=1,#order do
        local d=order:byte(k)-48
        if not dx[d] then return end
        local I,J=i+dx[d],j+dy[d]
        local F,_,L,N=bits(D,i,j);local G,_,l,n=bits(D,I,J)
        local rev=d<=4 and (d%2==1 and d+1 or d-1) or 13-d
        if not (F and G and not L and not N and not l and not n
            and floor(F/2^(d-1))%2==1 and floor(G/2^(rev-1))%2==1) then return end
        local X,Y=cellCenter(D,I,J)
        local guards=h.buckets[bucket(floor(x/TILE),floor(y/TILE))]
        if guards and intersects(guards,x,y,X,Y) then return end
        local next=exactPoint(X,Y)
        if not next then return end
        dist=dist+costs[d]/UNIT*TILE/D.cells
        p[#p+1],c[#c+1]=next,dist
        i,j,x,y=I,J,X,Y
    end
    local spec=freewindWalkStages[stage]
    if i+D.tx*D.cells~=spec.x or j+D.ty*D.cells~=spec.y or dist>110
        or not rawequal(C_Map,maps) or not rawequal(AT.char,character) then return end
    local after,geo,U,V,again=freewindApproachScope(from,goal)
    if after~=stage or geo~=D or U~=A or V~=B or again~=order then return end
    return {waypoints=p,cumulativeYards=c,yards=dist,navVersion=api.NavVersion(),roadAware=false,targetIndex=1,
        freewindApproach={stage=stage,goal=raw,maps=maps,character=character}}
end
function AT.IsFreewindWalkStageCurrent(path,from)
    local mark=path.freewindApproach
    if not mark or not rawequal(C_Map,mark.maps) or not rawequal(AT.char,mark.character) then return false end
    if not from then return false end
    return freewindApproachScope(from,mark.goal)==mark.stage
end
function AT.GetFreewindWalkStageAt(from,goal)
    local stage,_,_,_,_,x,y=freewindApproachScope(from,goal)
    if not stage then return end
    local s=freewindWalkStages[stage]
    local A,B=(s.x+.5)*TILE/67,(s.y+.5)*TILE/67
    if (x-A)^2+(y-B)^2<=6^2 then return stage==1 and "lower" or "upper" end
end

local gromgolSignedStage={
    [1959950]="5555333333",
    [1964046]="3555333333",
    [1964047]="555333333",
    [1964048]="55533333",
    [1964049]="5553333",
    [1968141]="55333333333",
    [1968144]="55333333",
    [1968145]="5533333",
    [1968146]="553333",
    [1968147]="55333",
    [1972237]="53333333333",
    [1972238]="5333333333",
    [1972240]="53333333",
    [1972241]="5333333",
    [1972242]="533333",
    [1972243]="53333",
    [1972244]="5333",
    [1972245]="533",
    [1972246]="53",
    [1976333]="33333333333",
    [1976334]="3333333333",
    [1976335]="333333333",
    [1976336]="33333333",
    [1976337]="3333333",
    [1976338]="333333",
    [1976339]="33333",
    [1976340]="3333",
    [1976341]="333",
    [1976342]="33",
    [1976343]="3",
    [1980431]="733333333",
    [1980432]="73333333",
    [1980433]="7333333",
    [1980434]="733333",
    [1980437]="733",
    [1980438]="73",
    [1980439]="7",
    [1984527]="773333333",
    [1984528]="77333333",
    [1984530]="2733333",
    [1984533]="773",
    [1984534]="77",
    [1988622]="7773333333",
    [1976344]="",
}

-- Path 285's authored Grom'gol stop is off the ordinary ground mesh.
-- This table ends at the independently admitted mainland cell; never
-- continue to the berth, through the sea, or across the other continent.
-- Only typed outdoor charts of the northern ordinary mainland component.
-- These are final pin chart candidates, not alternate transport stops.
local gromgolGoalMaps={[1411]=true,[1440]=true,[1447]=true,[1448]=true,[1452]=true}
-- Path 301 has two independent, ordinary dry approaches to nearby
-- ground. Static rows are reciprocal in the signed world-0 atlas and
-- exclude the other adjacent platform. Neither berth is a walked endpoint.
local gromgolUndercityStages={
[1434]={goal=1420,i=-1558,j=26,walk={
    [2000913]="555333337",
    [2000914]="55533337",
    [2000925]="664",
    [2005010]="55333337",
    [2005011]="5533337",
    [2005012]="553337",
    [2005013]="55337",
    [2005014]="15337",
    [2005020]="64",
    [2005021]="644",
    [2009105]="353333337",
    [2009106]="53333337",
    [2009107]="5333337",
    [2009108]="533337",
    [2009109]="53337",
    [2009110]="5337",
    [2009115]="4",
    [2009116]="44",
    [2013203]="3333337",
    [2013204]="333337",
    [2013205]="33337",
    [2013206]="3337",
    [2013207]="337",
    [2013208]="37",
    [2013209]="7",
    [2013210]="2",
    [2013211]="8",
    [2017299]="7333337",
    [2017300]="733337",
    [2017301]="73337",
    [2017302]="7337",
    [2017303]="737",
    [2017304]="77",
    [2017305]="72",
    [2017306]="22",
    [2017307]="82",
    [2021395]="7733337",
    [2021396]="773337",
    [2021397]="77337",
    [2021398]="7737",
    [2021399]="777",
    [2021400]="772",
    [2021401]="722",
    [2021402]="222",
    [2021403]="822",
    [2025491]="7773337",
    [2025492]="777337",
    [2025493]="77737",
    [2025494]="7777",
    [2025495]="7772",
    [2025496]="7722",
    [2025497]="7222",
    [2029588]="777737",
    [2029589]="77777",
    [2029590]="77772",
    [2029591]="77722",
    [2029592]="77222",
    [2033684]="777777",
    [2033685]="777772",
    [2009114]="",
}},
[1420]={goal=1434,i=259,j=28,walk={
    [9406490]="55111111111",
    [9406491]="51111111111",
    [9406492]="11111111111",
    [9406493]="61111111111",
    [9406494]="66111111111",
    [9410584]="5555111111",
    [9410585]="1555111111",
    [9410587]="5111111111",
    [9410588]="1111111111",
    [9410589]="6111111111",
    [9410590]="6611111111",
    [9414677]="555555511",
    [9414678]="551555511",
    [9414679]="511555511",
    [9414680]="111555511",
    [9414681]="555111111",
    [9414683]="511111111",
    [9414684]="111111111",
    [9414685]="611111111",
    [9414686]="661111111",
    [9414687]="666111111",
    [9418773]="55555551",
    [9418774]="55555511",
    [9418775]="51555511",
    [9418776]="11555511",
    [9418777]="355111111",
    [9418778]="55111111",
    [9418779]="51111111",
    [9418780]="11111111",
    [9418781]="61111111",
    [9418782]="66111111",
    [9418783]="66611111",
    [9422868]="55555553",
    [9422869]="5555555",
    [9422870]="5555551",
    [9422871]="5555511",
    [9422872]="1555511",
    [9422873]="6555511",
    [9422875]="5111111",
    [9422876]="1111111",
    [9422877]="6111111",
    [9422878]="6611111",
    [9422879]="6661111",
    [9426964]="55535553",
    [9426965]="5555553",
    [9426966]="555555",
    [9426967]="555551",
    [9426968]="555511",
    [9426972]="111111",
    [9426973]="611111",
    [9426974]="661111",
    [9426975]="666111",
    [9431059]="555553333",
    [9431060]="55335553",
    [9431061]="5535553",
    [9431062]="555553",
    [9431063]="55555",
    [9431064]="55551",
    [9431065]="55511",
    [9431068]="11111",
    [9431069]="61111",
    [9431070]="66111",
    [9431071]="66611",
    [9431072]="664611",
    [9435156]="55553333",
    [9435157]="5335553",
    [9435158]="535553",
    [9435159]="55553",
    [9435160]="5555",
    [9435161]="5551",
    [9435162]="5511",
    [9435163]="5111",
    [9435164]="1111",
    [9435165]="6111",
    [9435166]="6611",
    [9435167]="64611",
    [9435168]="644611",
    [9439252]="55353333",
    [9439253]="5553333",
    [9439254]="335553",
    [9439255]="35553",
    [9439256]="5553",
    [9439257]="555",
    [9439258]="551",
    [9439259]="511",
    [9439260]="111",
    [9439261]="611",
    [9439262]="4611",
    [9439263]="44611",
    [9439264]="444611",
    [9443347]="553333333",
    [9443349]="5353333",
    [9443350]="553333",
    [9443351]="55333",
    [9443352]="5533",
    [9443353]="553",
    [9443354]="55",
    [9443355]="51",
    [9443356]="11",
    [9447444]="53333333",
    [9447445]="3353333",
    [9447446]="353333",
    [9447447]="53333",
    [9447448]="5333",
    [9447449]="533",
    [9447450]="53",
    [9447451]="5",
    [9447452]="1",
    [9451538]="3333333333",
    [9451539]="333333333",
    [9451540]="33333333",
    [9451541]="3333333",
    [9451542]="333333",
    [9451543]="33333",
    [9451544]="3333",
    [9451545]="333",
    [9451546]="33",
    [9451547]="3",
    [9455633]="73333333333",
    [9455634]="7333333333",
    [9455635]="733333333",
    [9455636]="73333333",
    [9455637]="7333333",
    [9455638]="733333",
    [9455639]="73333",
    [9455640]="7333",
    [9455641]="733",
    [9455642]="73",
    [9455643]="7",
    [9455644]="2",
    [9455645]="42",
    [9455646]="442",
    [9459729]="77333333333",
    [9459730]="7733333333",
    [9459731]="773333333",
    [9459732]="77333333",
    [9459733]="7733333",
    [9459734]="773333",
    [9459735]="77333",
    [9459736]="7733",
    [9459737]="773",
    [9459738]="77",
    [9459739]="72",
    [9459740]="22",
    [9459741]="242",
    [9459742]="842",
    [9459743]="8442",
    [9459744]="48442",
    [9463826]="7773333333",
    [9463827]="777333333",
    [9463828]="77733333",
    [9463829]="7773333",
    [9463830]="777333",
    [9463831]="77733",
    [9463832]="7773",
    [9463833]="777",
    [9463834]="772",
    [9463835]="722",
    [9463836]="222",
    [9463839]="8842",
    [9463840]="88442",
    [9467922]="7777333333",
    [9467923]="777733333",
    [9467924]="77773333",
    [9467925]="3377773",
    [9467926]="377773",
    [9467927]="77773",
    [9467928]="7777",
    [9467929]="7772",
    [9467930]="7722",
    [9467931]="7222",
    [9467932]="2222",
    [9467935]="28842",
    [9467936]="88842",
    [9472019]="777773333",
    [9472020]="73377773",
    [9472021]="3377777",
    [9472022]="377777",
    [9472023]="77777",
    [9472024]="77772",
    [9472025]="77722",
    [9472026]="77222",
    [9472027]="72222",
    [9472028]="22222",
    [9472029]="82222",
    [9472030]="482222",
    [9472031]="228842",
    [9472032]="828842",
    [9476115]="773377773",
    [9476116]="73377777",
    [9476117]="23377777",
    [9476118]="777777",
    [9476119]="777772",
    [9476120]="777722",
    [9476121]="777222",
    [9476122]="772222",
    [9476123]="722222",
    [9476124]="222222",
    [9476125]="822222",
    [9476126]="882222",
    [9476127]="8482222",
    [9480212]="723377777",
    [9480213]="32777777",
    [9480214]="2777777",
    [9480215]="2777772",
    [9480216]="7777222",
    [9480217]="7772222",
    [9480218]="7722222",
    [9480219]="7222222",
    [9480220]="2222222",
    [9480221]="8222222",
    [9480222]="8822222",
    [9480223]="8882222",
    [9451548]="",
}},
}
-- Path 302: two independent audited ground endpoints, not a route
-- between tower platforms. Every row follows exact reciprocal dry cells
-- within its own approach. Keep path 285/301 authority separate.
local orgrimmarUndercityStages={
[1411]={goal=1420,world=1,station="Undercity",master="Frezza",i=164,j=-586,walk={
    [9016758]="51111161111",
    [9016759]="11111161111",
    [9016760]="61111161111",
    [9020853]="5511161111",
    [9020854]="5111161111",
    [9020855]="1111161111",
    [9020856]="6111161111",
    [9020857]="6611161111",
    [9020858]="6661161111",
    [9024943]="551155555",
    [9024944]="511155555",
    [9024945]="111155555",
    [9024946]="611155555",
    [9024947]="661155555",
    [9024948]="33511161111",
    [9024949]="3511161111",
    [9024950]="511161111",
    [9024951]="111161111",
    [9024952]="611161111",
    [9024953]="661161111",
    [9029038]="55555555",
    [9029039]="55155555",
    [9029040]="51155555",
    [9029041]="11155555",
    [9029042]="61155555",
    [9029043]="66155555",
    [9029047]="11161111",
    [9029048]="61161111",
    [9029049]="66161111",
    [9033133]="555555533",
    [9033134]="55555553",
    [9033135]="5555555",
    [9033136]="5155555",
    [9033137]="1155555",
    [9033138]="6155555",
    [9033143]="1161111",
    [9033144]="6161111",
    [9033145]="6661111",
    [9033146]="6666111",
    [9033150]="66666664",
    [9037229]="555535533",
    [9037230]="55555533",
    [9037231]="5555553",
    [9037232]="555555",
    [9037233]="155555",
    [9037234]="655555",
    [9037239]="161111",
    [9037240]="661111",
    [9037241]="666111",
    [9037242]="666611",
    [9037243]="666661",
    [9037244]="666666",
    [9037245]="6666664",
    [9037246]="66666644",
    [9041325]="555335533",
    [9041326]="55535533",
    [9041327]="5555533",
    [9041328]="555553",
    [9041329]="55555",
    [9041335]="61111",
    [9041336]="66111",
    [9041337]="66611",
    [9041338]="66661",
    [9041339]="66666",
    [9041340]="666664",
    [9041341]="6666644",
    [9041342]="66666444",
    [9045420]="5533335533",
    [9045421]="553335533",
    [9045422]="55335533",
    [9045423]="5535533",
    [9045424]="555533",
    [9045425]="55553",
    [9045426]="5555",
    [9045430]="1111",
    [9045431]="6111",
    [9045432]="6611",
    [9045433]="6661",
    [9045434]="6666",
    [9045435]="66664",
    [9045436]="666644",
    [9045437]="6666444",
    [9049516]="3533335533",
    [9049517]="533335533",
    [9049518]="53335533",
    [9049519]="5335533",
    [9049520]="535533",
    [9049521]="55533",
    [9049522]="5553",
    [9049523]="555",
    [9049526]="111",
    [9049527]="611",
    [9049528]="661",
    [9049529]="666",
    [9049530]="6664",
    [9049531]="66644",
    [9049532]="666444",
    [9053614]="33335533",
    [9053615]="3335533",
    [9053616]="335533",
    [9053617]="35533",
    [9053618]="5533",
    [9053619]="553",
    [9053620]="55",
    [9053621]="51",
    [9053622]="11",
    [9053623]="61",
    [9053624]="66",
    [9053625]="664",
    [9053626]="6644",
    [9053627]="66444",
    [9053628]="664444",
    [9057710]="73335533",
    [9057711]="7335533",
    [9057712]="735533",
    [9057715]="533",
    [9057716]="53",
    [9057717]="5",
    [9057718]="1",
    [9057719]="6",
    [9057720]="64",
    [9057721]="644",
    [9057722]="6444",
    [9057723]="64444",
    [9061805]="773335533",
    [9061812]="33",
    [9061813]="3",
    [9061815]="4",
    [9061816]="44",
    [9061817]="444",
    [9061818]="4444",
    [9065901]="2773335533",
    [9065908]="73",
    [9065909]="7",
    [9061814]="",
}},
[1420]={goal=1411,world=0,station="Orgrimmar",master="Zapetta",i=260,j=37,walk={
    [9410597]="51111111116",
    [9410598]="11111111116",
    [9410599]="61111111116",
    [9414692]="5511111116",
    [9414693]="5111111116",
    [9414694]="1111111116",
    [9414695]="6111111116",
    [9418788]="551111116",
    [9418789]="511111116",
    [9418790]="111111116",
    [9418791]="611111116",
    [9418794]="666611116",
    [9418795]="666661116",
    [9418796]="666666116",
    [9422884]="55111116",
    [9422885]="51111116",
    [9422886]="11111116",
    [9422887]="61111116",
    [9422888]="66111116",
    [9422889]="66611116",
    [9422890]="66661116",
    [9422891]="66666116",
    [9422892]="66666616",
    [9422893]="666664616",
    [9426979]="5551116",
    [9426980]="5511116",
    [9426981]="5111116",
    [9426982]="1111116",
    [9426983]="6111116",
    [9426984]="6611116",
    [9426985]="6661116",
    [9426986]="6666116",
    [9426987]="6666616",
    [9426988]="66664616",
    [9426989]="666644616",
    [9431075]="555116",
    [9431076]="551116",
    [9431077]="511116",
    [9431078]="111116",
    [9431079]="611116",
    [9431080]="661116",
    [9431081]="666116",
    [9431082]="666616",
    [9431083]="6664616",
    [9431084]="66644616",
    [9431085]="666616444",
    [9431086]="666666444",
    [9435171]="55516",
    [9435172]="55116",
    [9435173]="51116",
    [9435174]="11116",
    [9435175]="61116",
    [9435176]="66116",
    [9435177]="66616",
    [9435178]="664616",
    [9435179]="6644616",
    [9435180]="66616444",
    [9435181]="66666444",
    [9435182]="666664444",
    [9439267]="35516",
    [9439268]="5516",
    [9439269]="5116",
    [9439270]="1116",
    [9439271]="6116",
    [9439272]="6616",
    [9439273]="64616",
    [9439274]="644616",
    [9439275]="6616444",
    [9439276]="6666444",
    [9439277]="66664444",
    [9439278]="666644444",
    [9439279]="6666444444",
    [9443365]="516",
    [9443366]="116",
    [9443367]="616",
    [9443368]="4616",
    [9443369]="44616",
    [9443370]="616444",
    [9443371]="666444",
    [9443372]="6664444",
    [9443373]="66644444",
    [9443374]="666444444",
    [9443375]="6664444444",
    [9447462]="16",
    [9447465]="16444",
    [9447466]="66444",
    [9447467]="664444",
    [9447468]="6644444",
    [9447469]="66444444",
    [9447470]="664444444",
    [9447471]="6644444444",
    [9447472]="66444444444",
    [9451558]="6",
    [9451561]="6444",
    [9451562]="64444",
    [9451563]="644444",
    [9451564]="6444444",
    [9451565]="64444444",
    [9451566]="644444444",
    [9451567]="6444444444",
    [9451568]="64444444444",
    [9455654]="4",
    [9455655]="44",
    [9455656]="444",
    [9455657]="4444",
    [9455658]="44444",
    [9455659]="444444",
    [9455660]="4444444",
    [9455661]="44444444",
    [9455662]="444444444",
    [9455663]="4444444444",
    [9455664]="44444444444",
    [9459748]="7",
    [9459749]="2",
    [9459750]="8",
    [9459751]="84",
    [9459752]="844",
    [9459753]="8444",
    [9459754]="84444",
    [9459755]="844444",
    [9459756]="8444444",
    [9459757]="84444444",
    [9459758]="844444444",
    [9459759]="8444444444",
    [9459760]="84444444444",
    [9463843]="77",
    [9463845]="22",
    [9463846]="82",
    [9463847]="88",
    [9463848]="884",
    [9463849]="8844",
    [9463850]="88444",
    [9463851]="884444",
    [9463852]="8844444",
    [9463853]="88444444",
    [9463854]="884444444",
    [9463855]="8844444444",
    [9463856]="88444444444",
    [9467939]="277",
    [9467940]="722",
    [9467941]="222",
    [9467942]="822",
    [9467943]="882",
    [9467944]="888",
    [9467945]="8884",
    [9467946]="88844",
    [9467947]="888444",
    [9467948]="8884444",
    [9467949]="88844444",
    [9467950]="888444444",
    [9467951]="8884444444",
    [9472035]="7722",
    [9472036]="7222",
    [9472037]="2222",
    [9472038]="8222",
    [9472039]="8822",
    [9472040]="8882",
    [9472041]="8888",
    [9472042]="88884",
    [9472043]="888844",
    [9472044]="8888444",
    [9472045]="88884444",
    [9472046]="888844444",
    [9472047]="8888444444",
    [9476132]="72222",
    [9476133]="22222",
    [9476134]="82222",
    [9476135]="88222",
    [9476136]="88822",
    [9476137]="88882",
    [9476138]="88888",
    [9476139]="888884",
    [9476140]="8888844",
    [9476141]="88888444",
    [9476142]="888884444",
    [9480228]="722222",
    [9480229]="222222",
    [9480230]="822222",
    [9480231]="882222",
    [9480232]="888222",
    [9480233]="888822",
    [9480234]="888882",
    [9480235]="888888",
    [9480236]="8888884",
    [9480237]="88888844",
    [9480238]="888888444",
    [9455653]="",
}},
}
local function zeppelinPortRule(from,goal)
    if not from or not goal then return end
    local earlier=gromgolUndercityStages[from.map]
    if earlier and earlier.goal==goal.map then return earlier end
    local rule=orgrimmarUndercityStages[from.map]
    if rule and rule.goal==goal.map then return rule end
end

local function briefingZeppelinScope(rule,from,goal)
    local maps,character,db=C_Map,AT.char,AT.db
    local body,worldID=UnitPosition,rule.world or 0
    if not maps or not db or db.enabled==false or db.showQuestRoute==false or db.showQuestFlightAdvice==false
        or playerSide()~=2 or geometryEvidenceBuild()~="71139" then return end
    local function no(fn,...)
        local v=call(fn,...)
        return (not issecretvalue or not issecretvalue(v)) and v==false
    end
    local function onFoot()
        return no(IsIndoors) and no(IsInInstance) and no(IsSwimming) and no(IsFlying)
            and no(UnitOnTaxi,"player") and no(InCombatLockdown) and no(IsFalling)
            and no(UnitInVehicle,"player") and no(UnitIsDeadOrGhost,"player")
    end
    if not onFoot() then return end
    local w,x,y=project(from)
    if w~=worldID then return end
    local X,Y=floor(x/TILE*67),floor(y/TILE*67)
    local order=rule.walk[(X+2048)*4096+Y+2048]
    if order==nil or #order>12 then return end
    local D=data(from)
    if not D or D.world~=worldID or D.navigationBuild~=71139 or D.cells~=67
        or D.topologyProof~=dryFeederTopology[worldID] or not D.endpointFlags2 then return end
    local roads=factionHazards(worldID)
    if not roads then return end
    local tx,ty=rule.i-D.tx*67,rule.j-D.ty*67
    local sx,sy=transform(D,from,true,true)
    if not sx or sx~=X-D.tx*67 or sy~=Y-D.ty*67 or not approachSafe(D,roads,from,sx,sy) then return end
    local mask,_,layer,narrow=bits(D,tx,ty)
    if not mask or layer or narrow then return end
    local native=call(maps.GetPlayerMapPosition,from.map,"player")
    if not native or issecretvalue and issecretvalue(native) then return end
    local a,b=call(native.GetXY,native)
    local U,V,z,world=call(body,"player")
    if not (finite(a) and finite(b) and abs(a-from.x)<=1e-7 and abs(b-from.y)<=1e-7
        and finite(U) and finite(V) and finite(z) and finite(world) and world==worldID
        and (U-x)^2+(V-y)^2<=.10^2 and call(AT.IsRecoveredWaypointOriginGround,from,worldID,U,V,z)==true) then return end
    local p=projectOut(worldID,x,y,from.map,true)
    if not p or abs(p.x-from.x)>1e-7 or abs(p.y-from.y)>1e-7 then return end
    local witness=AT.GetGromgolUndercityStageWitness
    if rule.station then witness=AT.GetOrgrimmarUndercityStageWitness end
    local raw=call(witness,from,goal)
    if not raw or issecretvalue and issecretvalue(raw) or not rawequal(maps,C_Map)
        or not rawequal(character,AT.char) or not rawequal(db,AT.db) or not rawequal(body,UnitPosition)
        or not onFoot() or call(AT.IsBundledWaypointEndpointLayered,goal)~=true then return end
    local U2,V2,z2,w2=call(body,"player")
    if not (finite(U2) and finite(V2) and finite(z2) and finite(w2) and w2==worldID
        and (U2-U)^2+(V2-V)^2<=.10^2 and abs(z2-z)<=.25) then return end
    return D,X,Y,order,raw,x,y,rule
end
local function gromgolScope(from,goal)
    local rule=zeppelinPortRule(from,goal)
    if rule then return briefingZeppelinScope(rule,from,goal) end
    if not (from and goal and from.map==1434 and gromgolGoalMaps[goal.map] and AT.db
        and AT.db.enabled~=false and AT.db.showQuestRoute~=false and AT.db.showQuestFlightAdvice~=false
        and C_Map and playerSide()==2) then return end
    local _,build=call(GetBuildInfo)
    local function plain(v) return not issecretvalue or not issecretvalue(v) end
    local function no(fn,...)
        local x=call(fn,...);return plain(x) and x==false
    end
    if not (plain(build) and build=="71346" and no(IsIndoors) and no(IsInInstance)
         and no(IsSwimming) and no(IsFlying) and no(UnitOnTaxi,"player") and no(InCombatLockdown)
         and no(IsFalling) and (type(UnitInVehicle)~="function" or no(UnitInVehicle,"player"))
         and (type(UnitIsDeadOrGhost)~="function" or no(UnitIsDeadOrGhost,"player"))) then return end
    local world,x,y=project(from)
    if world~=0 or x< -12576 or x> -12393 or y<90 or y>350 then return end
    local W,X,Y=project(goal)
    if W~=1 then return end
    local inland=goal.map~=1411 or (X-1360.9)^2+(Y+4631.3)^2>.10^2
    local active=call(C_Map.GetBestMapForUnit,"player")
    if not finite(active) or active~=1434 then return end
    local map=call(C_Map.GetMapInfo,1434)
    local dest=call(C_Map.GetMapInfo,1411)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not plain(map) or type(map)~="table" or not plain(dest) or type(dest)~="table"
        or not finite(rawget(map,"mapID")) or rawget(map,"mapID")~=1434
        or not finite(rawget(dest,"mapID")) or rawget(dest,"mapID")~=1411
        or not finite(rawget(map,"mapType")) or rawget(map,"mapType")~=zone
        or not finite(rawget(dest,"mapType")) or rawget(dest,"mapType")~=zone
        or not finite(rawget(map,"parentMapID")) or rawget(map,"parentMapID")~=1415
        or not finite(rawget(dest,"parentMapID")) or rawget(dest,"parentMapID")~=1414 then return end
    local D=data(from)
    if not D or D.world~=0 or D.navigationBuild~=71139 or D.cells~=67
        or D.topologyProof~=dryFeederTopology[0] or not D.endpointFlags2 then return end
    local i,j=floor(x/TILE*D.cells),floor(y/TILE*D.cells)
    local order=gromgolSignedStage[(i+2048)*4096+j+2048]
    if order==nil or #order>12 then return end
    local px,py,z,w=call(UnitPosition,"player")
    if not (finite(px) and finite(py) and finite(z) and finite(w) and w==0 and (x-px)^2+(y-py)^2<=.10^2
        and AT.IsRecoveredWaypointOriginGround(from,0,px,py,z)) then return end
    local p=projectOut(0,x,y,1434)
    if not p or abs(p.x-from.x)>1e-7 or abs(p.y-from.y)>1e-7 then return end
    if inland then
        -- A manual 2D pin does not supply a floor. Only allow ordinary,
        -- non-layered/non-narrow endpoints on the already mapped northern
        -- mainland, never islands, hostile sites, or inferred endpoints.
        local target=AT.NQTDB and AT.NQTDB.RouteWorlds and AT.NQTDB.RouteWorlds[1]
        if not target or target.navigationBuild~=71139 or target.cells~=67
            or target.topologyProof~=dryFeederTopology[1] or not target.endpointFlags2 then return end
        local a,b=floor(X/TILE*67-target.tx*67),floor(Y/TILE*67-target.ty*67)
        local f,_,layered,narrow=bits(target,a,b)
        local h=factionHazards(1)
        if not f or layered or narrow or component(target,a,b)~=5422 or not h
            or not approachSafe(target,h,goal,a,b) then return end
    end
    local raw=call(AT.GetGromgolStagePinWitness,goal,from,inland)
    if not plain(raw) or type(raw)~="table" then return end
    return D,i,j,order,raw,x,y
end

local function gromgolStagePath(from,goal)
    local maps,character=C_Map,AT.char
    local D,A,B,order,raw,_,_,rule=gromgolScope(from,goal)
    if not D or #order==0 then return end
    local world=D.world
    local h=factionHazards(world)
    if not h then return end
    local function exactPoint(x,y)
        local p=projectOut(world,x,y,from.map)
        if not p then return end
        local w,X,Y=project(p)
        if w==world and (x-X)^2+(y-Y)^2<=.10^2 then return p end
    end
    local i,j=A-D.tx*D.cells,B-D.ty*D.cells
    local x,y=cellCenter(D,i,j)
    local p,c,dist={exactPoint(x,y)},{0},0
    if not p[1] then return end
    for k=1,#order do
        local d=order:byte(k)-48
        if not dx[d] then return end
        local I,J=i+dx[d],j+dy[d]
        local F,_,A,B=bits(D,i,j)
        local G,_,a,b=bits(D,I,J)
        local rev=d<=4 and (d%2==1 and d+1 or d-1) or 13-d
        if not (F and G and not A and not B and not a and not b and floor(F/2^(d-1))%2==1
            and floor(G/2^(rev-1))%2==1) then return end
        local X,Y=cellCenter(D,I,J)
        local next=not intersects(h.rows,x,y,X,Y) and exactPoint(X,Y)
        if not next then return end
        dist=dist+costs[d]/UNIT*TILE/D.cells
        p[#p+1],c[#c+1]=next,dist
        i,j,x,y=I,J,X,Y
    end
    if i+D.tx*D.cells~=(rule and rule.i or -1566) or j+D.ty*D.cells~=(rule and rule.j or 24) or dist>95
        or not rawequal(maps,C_Map) or not rawequal(character,AT.char) then return end
    local d,a,b,again=gromgolScope(from,goal)
    if d~=D or a~=A or b~=B or again~=order then return end
    return {waypoints=p,cumulativeYards=c,yards=dist,navVersion=api.NavVersion(),roadAware=false,targetIndex=1,
        gromgolApproach={goal=raw,maps=maps,character=character,source=rule and from.map or nil,
            atlas=rule and D or nil,tiles=rule and D.tiles or nil}}
end

function AT.IsGromgolWalkStageCurrent(path,from)
    local mark=path.gromgolApproach
    if not (mark and from and rawequal(mark.maps,C_Map) and rawequal(mark.character,AT.char)) then return false end
    local atlas=gromgolScope(from,mark.goal)
    return atlas~=nil and (not mark.atlas or rawequal(atlas,mark.atlas) and rawequal(atlas.tiles,mark.tiles))
end

function AT.IsAtGromgolWalkStage(from,goal)
    local d,_,_,_,_,x,y,rule=gromgolScope(from,goal)
    if not d then return false end
    local A,B=((rule and rule.i or -1566)+.5)*TILE/67,((rule and rule.j or 24)+.5)*TILE/67
    return (x-A)^2+(y-B)^2<=6^2,rule and (rule.station or (rule.goal==1420 and "Undercity" or "Grom'gol")),
        rule and rule.master
end

-- SPF 1.51.1 GPL-3.0-or-later derived terrain: World 1 tile 1185,
-- exact raw cell/layer pairs (4028/0,4095/1,4162/1,4229/1,4296/0).
-- Only its four explicitly reciprocal dry links, with no clearance flags.
-- Layer 1 is LOWER here; the packed base at these three positions is not
-- this walk. Never add those positions to the ordinary cell graph.
local coastArcPaths=setmetatable({},{__mode="k"})
local function coastCellKey(a,b)
    return (a+2048)*4096+b+2048
end
-- Independently decoded base ground on the existing packed approaches:
-- type 2 stacked base with the other raw dry floor at least 16 yd away;
-- type 3 vetted narrow centerline with no second floor. Do not enable
-- any of these as a start or destination. The three lower lane cells
-- are deliberately absent; the pre-existing higher edges are not used.
local durotarTransit={
    [8594851]={14,2},
    [8594852]={14,3},
    [8598946]={14,3},
    [8603041]={20,2},
    [8619426]={34,3},
    [8623522]={34,3},
    [8627619]={34,3},
    [8578471]={12,3},
    [8578472]={12,3},
    [8578473]={12,3},
    [8586663]={14,3},
    [8586664]={12,2},
    [8586665]={12,2},
    [8586666]={12,2},
    [8586667]={10,2},
    [8590757]={14,2},
    [8594861]={10,2},
    [8598957]={10,2},
    [8603053]={10,2},
    [8603055]={10,2},
    [8607151]={10,2},
    [8611245]={10,2},
    [8611246]={10,2},
    [8615341]={8,2},
    [8615342]={10,2},
    [8619437]={8,2},
    [8619438]={8,3},
    [8623533]={8,2},
    [8627629]={8,2},
    [8631725]={6,2},
    [8660397]={0,2},
    [8664493]={-2,2},
}
-- Directed component-distance filter, generated independently on exactly
-- this scoped typed graph and Horde guard. It can only reject expensive
-- dead ends before A*; each route is still solved/revalidated normally.
local durotarAdmission={
    [1]={
        [33]={-622,"A7xA7QA6vA6OA5tA5MA4rA5MA5tA6OA6vA7+---------------------------------AjqAjJAioAiHAhm---------------AksAlNAluAm9AoN"},
        [34]={-622,"A6hA6AA5fA4+A4dA38A3bA38A4dA4+---------------------------------------AiaAh5AhYAg3AgWAg3------------AjcAj9AlNAmc"},
        [35]={-622,"A5SA4xA4QA3vA3OA2tA2MA2tA3OA3v---------------------------------------AhKAgpAgIAfoAfH---------------AiMAjc"},
        [36]={-622,"A4CA3hA3AA2fA1+A1dA08A1dA1+------------------------------------------Af7AfaAe5AeYAd3AeYAe5---Af7AgcAhr"},
        [37]={-622,"A3hA2RA1wA1PA0uA0NAzsA0N---------------------------------------------AerAeKAdpAdIAcnAdIAdpAeKAerAf7"},
        [38]={-622,"A3AA1wA0hA0AAzfAy+AydAy+---------------------------------------------AdcAc7Aca---AbYAb5AcaAc7"},
        [39]={-622,"A2fA1PA0AAywAyPAxuAxN------------------------------------------------AcMAbrAbKAapAaIAapAbK"},
        [40]={-622,"A1+A0uAzfAyPAxAAwfAv+---------------------------------------------------AabAZ6AZaAY5AZaAap"},
        [41]={-622,"A1dA0NAy+AxuAwfAvPAuu---------------------------------------------------AZMAYrAYKAXp"},
        [42]={-622,"A08AzsAydAxNAv+AuuAteAs9---------------------------------------------AZMAX8AXbAW6AWZAW6"},
        [43]={-622,"A0bAzLAx8AwsAvdAuNAs9Aru---------------------------------------------AYrAXbAWMAVrAVKAVr"},
        [44]={-621,"Azs------Au8AtsAsdArNAp9Aou---------------------------AaOAY+AYdAY+AZM------AUbAT6AUbAU8"},
        [45]={-618,"AubAtLAr8AqsApcAoNAm9------------------------AZtAYdAXO------------ATMASrATM"},
        [46]={-618,"At6AsqArbAqLAo7AnsAmcAlNAj9---------------------------------AS+ASdAR8ARbAR8"},
        [47]={-618,"AtZAsJAq6ApqAoaAnLAl7AksAjcAiM------------------------------ASdARNAQsAQL"},
        [48]={-616,"AqZApJAn5AmqAlaAkLAi7AhrAgcAfMAd9Adc---AYKAW6---------------APdAO8APd"},
        [49]={-616,"Ap4AooAnYAmJAk5AjqAiaAhKAf7AerAdcAcM---------------------------ANsAONAOu"},
        [50]={-617,"AqmApXAoHAm3AloAkYAjJAh5AgpAfaAeKAc7---------------------------------AM9ANeAN/"},
        [51]={-618,"AsXArHAp4AooAnYAmJAk5AjqAiaAhKAf7Aer------------------------------------ALuAMPAMw"},
        [52]={-619,"AuHAs4AroAqZApJAn5AmqAlaAkLAi7AhrAgc---------------------------------------AKe"},
        [53]={-622,"AzZ------AuoAtZAsJAq6ApqAoaAnLAl7AksAjcAiMAhr------------------------------------AIuAJP"},
        [54]={-622,"Ay4AxpAwZAvJAt6AsqArbAqLAo7AnsAmcAlNAj9AjcAi7AkL"},
        [55]={-622,"AzZAyKAw6AvqAubAtLAr8AqsApcAoNAm9AluAlNAksAkLAks"},
        [56]={-622,"Az6AyrAxbAwLAu8AtsAsdArNAp9AouAneAm9AmcAl7AlaAl7"},
        [57]={-622,"A0bAzLAx8AwsAvdAuNAs9AruAqeApPAou------AnLAmqAnL"},
        [58]={-622,"A08AzsAydAxNAv+AuuAteAsPAq/AqeAp9Aqe---AoaAn5AoaAo7"},
        [59]={-622,"A1dA0NAy+AxuAwfAvPAt/AswAsPAruArNAru---ApqApJApqAqLAqs"},
        [60]={-620,"AzfAyPAxAAvwAugAt/AteAs9Asd------Aq6AqZAq6ArbAr8---------------------------AAA"},
        [61]={-620,"A0AAywAxhAwRAvwAvPAuuAuNAts------AsJAroAsJAsqAtL"},
        [62]={-619,"AzRAyCAxhAxAAwfAv+AvdAu8------AtZAs4AtZAt6Aub"},
        [63]={-618,"AzRAywAyPAxuAxNAwsAwLAwZAvJAuoAuHAuoAvJAvq"},
        [64]={-618,"A0hA0AAzfAy+---Ax8Axb------------Av4AwZAw6"},
        [65]={-619,"A2RA1wA1PA0u"},
    },
    [2]={
        [64]={-595,"AAA"},
        [65]={-595,"ABQ"},
        [68]={-595,"AE/"},
        [69]={-595,"AGP"},
        [70]={-595,"AHe"},
        [71]={-596,"AJPAIu"},
        [72]={-595,"AJ9"},
    },
}
-- Teldrassil coast, World 1 tile 1979 raw ordinal trace:
-- 1055/0 -> 1056/1 -> 1057/1 -> 1058/0, all three explicitly reciprocal.
-- The two terminal controls are still transit-only: no native raw pin
-- or player origin becomes an endpoint on either stacked control.
local teldrassilTransit={
    [12830822]={0,3},
    [12830823]={4,3},
    [12830825]={6,2},
    [12834917]={2,3},
    [12839012]={2,3},
    [12839015]={16,3},
    [12839017]={24,3},
    [12839029]={0,3},
    [12843107]={0,3},
    [12843111]={22,2},
    [12843112]={24,2},
    [12843113]={26,3},
    [12843114]={24,3},
    [12843115]={22,3},
    [12843124]={4,3},
    [12843125]={4,2},
    [12843128]={4,2},
    [12843129]={2,3},
    [12843130]={0,3},
    [12847203]={4,3},
    [12847204]={12,3},
    [12847205]={20,3},
    [12847206]={26,2},
    [12847207]={30,3},
    [12847208]={34,3},
    [12847209]={34,3},
    [12847210]={34,3},
    [12847218]={2,3},
    [12847219]={6,3},
    [12847220]={8,3},
    [12847221]={8,2},
    [12847227]={6,3},
    [12851298]={0,3},
    [12851303]={38,2},
    [12851304]={42,2},
    [12851305]={42,3},
    [12851306]={40,3},
    [12851313]={2,3},
    [12851314]={6,3},
    [12851317]={10,2},
    [12851322]={8,3},
    [12851323]={6,3},
    [12851325]={2,3},
    [12851331]={0,3},
    [12855399]={46,2},
    [12855400]={50,2},
    [12855401]={48,3},
    [12855402]={46,3},
    [12855411]={18,3},
    [12855412]={16,2},
    [12855413]={14,2},
    [12855415]={12,2},
    [12855419]={10,3},
    [12855422]={4,3},
    [12855423]={0,3},
    [12855427]={2,3},
    [12859495]={52,3},
    [12859498]={54,3},
    [12859508]={16,2},
    [12859511]={14,2},
    [12859515]={12,3},
    [12859516]={12,3},
    [12859517]={10,3},
    [12859520]={2,3},
    [12859521]={0,3},
    [12859522]={2,3},
    [12859523]={6,3},
    [12863591]={56,3},
    [12863594]={60,3},
    [12863606]={14,2},
    [12863613]={14,2},
    [12867687]={60,2},
    [12867690]={66,2},
    [12867700]={14,2},
    [12867702]={14,3},
    [12867703]={14,3},
    [12867706]={12,3},
    [12867709]={14,2},
    [12867710]={14,3},
    [12871787]={68,3},
    [12871794]={16,2},
    [12871807]={12,3},
    [12871810]={14,3},
    [12875880]={74,3},
    [12875883]={74,3},
    [12875889]={20,2},
    [12875890]={20,2},
    [12875904]={12,3},
    [12875906]={16,3},
    [12879976]={78,3},
    [12879985]={26,2},
    [12879994]={12,3},
    [12879999]={12,3},
    [12880002]={18,2},
    [12884072]={82,2},
    [12884082]={26,3},
    [12884084]={22,3},
    [12884085]={22,3},
    [12884090]={14,3},
    [12884091]={12,3},
    [12884094]={12,3},
    [12884098]={20,2},
    [12888168]={86,2},
    [12888172]={86,2},
    [12888178]={32,3},
    [12888182]={24,3},
    [12888185]={20,3},
    [12888186]={14,2},
    [12888187]={12,3},
    [12888188]={12,3},
    [12888189]={14,3},
    [12888194]={24,2},
    [12892268]={90,3},
    [12892274]={36,3},
    [12892276]={30,3},
    [12892277]={28,3},
    [12892278]={26,2},
    [12892281]={26,3},
    [12892283]={14,3},
    [12892284]={12,3},
    [12892286]={14,3},
    [12892287]={18,3},
    [12896370]={40,2},
    [12896372]={32,3},
    [12896374]={28,3},
    [12896380]={14,2},
    [12896381]={14,3},
    [12896382]={16,2},
    [12896383]={22,3},
    [12896385]={28,3},
    [12900466]={44,2},
    [12900467]={38,3},
    [12900469]={32,3},
    [12900470]={32,3},
    [12900474]={28,2},
    [12900479]={26,3},
    [12900481]={32,2},
    [12904563]={42,3},
    [12904573]={28,3},
    [12904574]={28,3},
    [12904575]={30,3},
    [12904576]={32,3},
    [12908659]={44,2},
    [12908666]={32,3},
    [12908669]={32,3},
    [12908671]={32,3},
    [12908672]={36,3},
    [12912760]={30,3},
    [12912761]={30,3},
    [12912762]={32,3},
    [12912763]={32,3},
    [12912765]={32,3},
    [12912766]={34,3},
    [12912767]={38,3},
    [12916852]={44,2},
    [12916857]={30,3},
    [12916858]={30,3},
    [12916859]={32,3},
    [12916861]={34,3},
    [12916862]={36,3},
    [12916863]={42,3},
    [12920949]={40,2},
    [12920952]={32,3},
    [12920954]={32,3},
    [12920955]={32,3},
    [12920956]={34,3},
    [12925045]={44,2},
    [12925054]={44,2},
    [12929142]={44,2},
    [12929149]={44,2},
    [12933239]={48,2},
    [12933240]={44,2},
    [12933244]={48,2},
}
local teldrassilAdmission={
    [1]={
        [1089]={115,"ADiADB"},
    },
    [2]={
        [1088]={120,"ABQABxADB"},
        [1089]={120,"ACgADB"},
        [1090]={120,"ADvAEQAEx---AGiAHx"},
        [1091]={120,"AE/AFgAGB---------AJiAKy"},
        [1092]={119,"AGvAGPAGvAHQ---------AKDALTAMiANyAPB"},
        [1093]={117,"AJw------AHeAH/---------------AL0ANDAOTAPi"},
        [1094]={115,"AMwALgAKRAJwAJPAIuAJP"},
        [1095]={115,"ANRAMBALgAK/AKeAJ9AKe"},
        [1096]={114,"APBANyANRAMwAMPALuALNALu------------------AQDAQk"},
        [1097]={115,"APB------ANeAM9AMdAM9---------------AR0ARTAR0"},
        [1098]={115,"AQR---------AONANs---------------AS+ATEASjATE"},
        [1099]={115,"ARh---------APdAO8---------------------ATyAUT"},
        [1100]={115,"ASw---------AQsAQLAQs------------------AVC"},
        [1101]={116,"AUh------AR8ARbAR8------------------AWR"},
        [1102]={116,"AVdAUNATsATMASrATMATsAUNAVd"},
        [1103]={116,"AWtAVdAU8AUbAT6AUb---AVd"},
        [1104]={116,"AX8AWtAWMAVr"},
        [1105]={117,"AX8AXbAW6"},
        [1106]={118,"AYrAYK---------------AbrAbd"},
        [1107]={118,"AZ6AZaAZ6AabAZ6AabAbrAc7"},
        [1108]={119,"AapAbKAbrAbKAbrAc7"},
        [1109]={121,"Ac7AcaAc7"},
    },
}
local function coastEntry(D,side,x,y)
    local row=D[side][x]
    if not row then return end
    local n=(y-row[1])*3+1
    local t=row[2]
    if n<1 or n+2>#t then return end
    local a,b,c=t:byte(n,n+2)
    if digits[a] and digits[b] and digits[c] then return (digits[a]*64+digits[b])*64+digits[c] end
end
local function coastTransitChecker(typed)
    return function(D,i,j)
        local mask,z,layer,narrow=bits(D,i,j)
        if not mask then return end
        if not layer and not narrow then return mask end
        local a=typed[coastCellKey(i+D.tx*67,j+D.ty*67)]
        if a and a[1]==z and (a[2]==2 and layer or a[2]==3 and narrow and not layer) then return mask end
    end
end
local coastArcRules={
    [1411]={chart=1411,side=2,first=5422,last=13221,radius=175,tag="durotarFloorArc",
        positions={{60,-595,6},{61,-595,8},{62,-595,8},{63,-595,6},{64,-595,2}},
        admission=durotarAdmission,typed=durotarTransit,walkCell=coastTransitChecker(durotarTransit)},
    [1438]={chart=1438,side=1,first=24468,last=24423,radius=180,tag="teldrassilFloorArc",typedEnds=true,
        positions={{1087,117,4},{1087,118,8},{1087,119,8},{1087,120,4}},
        admission=teldrassilAdmission,typed=teldrassilTransit,walkCell=coastTransitChecker(teldrassilTransit)},
}
-- For the two already signed coastal walks, a real stock Kalimdor
-- pin may describe the same endpoint on its continent chart. Require
-- native hit testing AND both inverses, not a containing rectangle.
-- This changes pin identity only; no extra floor or terrain is admitted.
local function coastOverviewMatches(mark)
    local maps,raw,to=mark.maps,mark.raw,mark.overviewGoal
    local db,D=AT.NQTDB,mark.atlas
    local plane=db and (db.RouteWorlds and db.RouteWorlds[1] or db.RouteTiles)
    if not rawequal(plane,D) or not rawequal(D.tiles,mark.tiles)
        or D.topologyProof~=dryFeederTopology[1] or not rawequal(db.DryComponents,mark.components)
        or not rawequal(factionHazards(1),mark.settlements) then return false end
    if not rawequal(mark.hit,maps.GetMapInfoAtPosition) or not rawequal(mark.city,maps.IsCityMap)
        or type(mark.hit)~="function" or raw.map~=1414 or to.map~=mark.rule.chart then return false end
    local function clean(v) return not issecretvalue or not issecretvalue(v) end
    local function typed(row,id,kind,parent)
        return clean(row) and type(row)=="table"
            and finite(rawget(row,"mapID")) and rawget(row,"mapID")==id
            and finite(rawget(row,"mapType")) and rawget(row,"mapType")==kind
            and (not parent or finite(rawget(row,"parentMapID")) and rawget(row,"parentMapID")==parent)
    end
    local kinds=Enum and Enum.UIMapType
    local root=call(mark.info,1414)
    local city,localCity=call(mark.city,1414),call(mark.city,to.map)
    if not typed(root,1414,kinds and kinds.Continent or 2,947)
        or not (clean(city) and clean(localCity) and city==false and localCity==false)
        or not typed(call(mark.hit,1414,raw.x,raw.y),to.map,kinds and kinds.Zone or 3) then return false end
    local W,X,Y=project(raw)
    local w,x,y=project(to)
    if W~=1 or w~=1 or (X-x)^2+(Y-y)^2>.10^2 then return false end
    local v=CreateVector2D(X,Y)
    local function matches(point,id,pos)
        if not finite(id) or id~=point.map or not clean(pos) or not pos then return false end
        local a,b=call(pos.GetXY,pos)
        return finite(a) and finite(b) and a>=0 and a<=1 and b>=0 and b<=1 and (a~=0 or b~=0)
            and abs(a-point.x)<=1e-7 and abs(b-point.y)<=1e-7
    end
    return matches(to,call(mark.inverse,1,v))
        and matches(to,call(mark.inverse,1,v,to.map))
        and matches(raw,call(mark.inverse,1,v,1414))
end
local function coastArcState(mark)
    local maps=mark.maps
    if not rawequal(maps,C_Map) or not rawequal(mark.character,AT.char)
        or not rawequal(mark.db,AT.db) or AT.db.enabled==false or AT.db.showQuestRoute==false
        or not rawequal(mark.read,maps.GetUserWaypoint) or not rawequal(mark.position,maps.GetPlayerMapPosition)
        or not rawequal(mark.forward,maps.GetWorldPosFromMapPos) or not rawequal(mark.inverse,maps.GetMapPosFromWorldPos)
        or not rawequal(mark.info,maps.GetMapInfo) or not rawequal(mark.body,UnitPosition)
        or not rawequal(mark.has,maps.HasUserWaypoint) or not rawequal(mark.best,maps.GetBestMapForUnit)
        or geometryEvidenceBuild()~="71139" or playerSide()~=mark.rule.side then return end
    local function outside(f,...)
        local z=call(f,...)
        return (not issecretvalue or not issecretvalue(z)) and z==false
    end
    if not (outside(IsIndoors) and outside(IsInInstance) and outside(IsSwimming)
        and outside(IsFlying) and outside(UnitOnTaxi,"player") and outside(UnitInVehicle,"player")
        and outside(IsFalling) and outside(UnitIsDeadOrGhost,"player") and outside(InCombatLockdown)) then return end
    local m=call(maps.GetBestMapForUnit,"player")
    local id,kind=call(AT.GetWalkingNavigationID)
    local selected=call(AT.GetNativeUserWaypoint)
    local present=call(mark.has)
    local function clean(v) return not issecretvalue or not issecretvalue(v) end
    local raw=mark.raw
    local info=call(mark.info,mark.rule.chart)
    local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if not (finite(m) and m==mark.rule.chart and finite(id) and id==-1 and clean(kind) and kind=="waypoint"
        and clean(present) and present==true and clean(selected) and type(selected)=="table"
        and finite(selected.map) and finite(selected.x) and finite(selected.y)
        and selected.map==raw.map and selected.x==raw.x and selected.y==raw.y
        and clean(info) and type(info)=="table" and finite(info.mapID) and info.mapID==mark.rule.chart
        and finite(info.mapType) and info.mapType==zone
        and finite(info.parentMapID) and info.parentMapID==1414) then return end
    return not mark.overviewGoal or coastOverviewMatches(mark)
end
local function coastArcPose(mark,point)
    if not coastArcState(mark) then return end
    local X,Y,z,w=call(mark.body,"player")
    if not (finite(w) and w==1 and finite(X) and finite(Y) and finite(z)) then return end
    local mapPose=call(mark.position,mark.rule.chart,"player")
    if not mapPose or issecretvalue and issecretvalue(mapPose) then return end
    local a,b=call(mapPose.GetXY,mapPose)
    if not (finite(a) and finite(b) and a>=0 and a<=1 and b>=0 and b<=1) then return end
    if point and (point.map~=mark.rule.chart or abs(a-point.x)>1e-7 or abs(b-point.y)>1e-7) then return end
    local p=point or {map=mark.rule.chart,x=a,y=b}
    local world,x,y=project(p)
    if not (world==w and (x-X)^2+(y-Y)^2<=.10^2) then return end
    return p,X,Y,z
end
function AT.IsCertifiedCoastArcCurrent(path,point)
    local mark=coastArcPaths[path]
    if not mark then return false end
    local p,x,y,z=coastArcPose(mark,point)
    if not p then return false end
    local D=mark.atlas
    local A,B=floor(x/TILE*67),floor(y/TILE*67)
    local floor=mark.floors[coastCellKey(A,B)]
    if floor then
        -- Retention only, never sample a new start or draw a connector.
        -- Use native XY/Z along either of this exact trace vertex's
        -- signed edges and forbid the competing stacked floor.
        if z<floor.low or z>floor.high then return false end
        local function on(other)
            if not other then return false end
            local U,V=other[1]-floor.x,other[2]-floor.y
            local E,F=x-floor.x,y-floor.y
            local length=U*U+V*V
            if length<=.001 then return false end
            local u=math.max(0,math.min(1,(E*U+F*V)/length))
            return (E-u*U)^2+(F-u*V)^2<=.90^2
        end
        return on(floor.before) or on(floor.after)
    end
    return call(AT.IsRecoveredWaypointOriginGround,p,1,x,y,z)==true
end
local function certifiedCoastCrossing(rule,from,to,callback,onWork)
    if playerSide()~=rule.side or geometryEvidenceBuild()~="71139" then return end
    local D=data(from)
    if not D or D.world~=1 or D.cells~=67 or D.navigationBuild~=71139 or not D.endpointFlags2
        or D.topologyProof~=dryFeederTopology[1] then return end
    local side=factionHazards(1)
    if not side then return end
    local ox,oy=D.tx*67,D.ty*67
    local positions=rule.positions
    local firstPos,lastPos=positions[1],positions[#positions]
    local a,b,e,f=firstPos[1]-ox,firstPos[2]-oy,lastPos[1]-ox,lastPos[2]-oy
    local u,v=cellCenter(D,a,b)
    local U,V=cellCenter(D,e,f)
    local w,x,y=project(from)
    local world,X,Y=project(to)
    if w~=1 or world~=1 or abs(x-u)>rule.radius or abs(y-v)>rule.radius
        or abs(X-U)>rule.radius or abs(Y-V)>rule.radius then return end
    local A,B,I,J=floor(x/TILE*67),floor(y/TILE*67),floor(X/TILE*67),floor(Y/TILE*67)
    local s,g=coastEntry(rule.admission,1,A,B),coastEntry(rule.admission,2,I,J)
    if not s or not g then s,g=coastEntry(rule.admission,2,A,B),coastEntry(rule.admission,1,I,J) end
    if not s or not g or s+g+math.ceil((#positions-1)*TILE/67*10)>4200 then return end
    local sx,sy=transform(D,from,true,true)
    local tx,ty=transform(D,to,false)
    if not sx or not tx then return end
    local function dry(i,j)
        local mask,z,l,n=bits(D,i,j)
        return mask and not l and not n and z
    end
    local function terminal(i,j,z)
        if not rule.typedEnds then return dry(i,j)==z end
        local m,h,l,n=bits(D,i,j)
        return m and h==z and l and not n and rule.walkCell(D,i,j)
    end
    if not terminal(a,b,firstPos[3]) or not terminal(e,f,lastPos[3]) or not dry(sx,sy) or not dry(tx,ty)
        or not approachSafe(D,side,from,sx,sy) or not approachSafe(D,side,to,tx,ty)
        or cutSeparated(D,sx,sy,tx,ty) then return end
    local first,last=component(D,a,b),component(D,e,f)
    local src,dst=component(D,sx,sy),component(D,tx,ty)
    if first~=rule.first or last~=rule.last then return end
    if not (src==first and dst==last or src==last and dst==first) then return end
    local authority=directProjectionOwner(D,from,to)
    local stock,overview=to,false
    if not authority then
        stock=call(AT.GetNativeUserWaypoint)
        if not stock or issecretvalue and issecretvalue(stock) or type(stock)~="table"
            or not (finite(stock.map) and stock.map==1414 and finite(stock.x) and finite(stock.y)) then return end
        overview=true
    end
    local maps=C_Map
    local mark={maps=maps,db=AT.db,character=AT.char,atlas=D,rule=rule,raw={map=stock.map,x=stock.x,y=stock.y},
        read=maps.GetUserWaypoint,position=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,
        inverse=maps.GetMapPosFromWorldPos,info=maps.GetMapInfo,body=UnitPosition,
        has=maps.HasUserWaypoint,best=maps.GetBestMapForUnit}
    if overview then
        mark.overviewGoal={map=to.map,x=to.x,y=to.y}
        mark.hit,mark.city=maps.GetMapInfoAtPosition,maps.IsCityMap
        mark.tiles,mark.components,mark.settlements=D.tiles,AT.NQTDB.DryComponents,side
    end
    local p,px,py,pz=coastArcPose(mark,from)
    if not p then return end
    if overview then
        -- The live player agrees with the scoped original chart and dry
        -- start, independently of the destination's continent proof.
        local pos=projectOut(1,x,y,from.map,true)
        if not pos or abs(pos.x-from.x)>1e-7 or abs(pos.y-from.y)>1e-7
            or call(AT.IsRecoveredWaypointOriginGround,p,1,px,py,pz)~=true then return end
    end
    local fwd=src==first
    local stride=D.ny*D.cells
    local ai,bi=a*stride+b,e*stride+f
    if not fwd then ai,bi=bi,ai end
    local segments,traversed={},{}
    local prev=fwd and firstPos or lastPos
    local prevX,prevY=cellCenter(D,prev[1]-ox,prev[2]-oy)
    local count=#positions-1
    for k=1,count do
        local q=positions[fwd and k+1 or count+1-k]
        local qx,qy=cellCenter(D,q[1]-ox,q[2]-oy)
        if abs(q[1]-prev[1])+abs(q[2]-prev[2])~=1
            or intersects(side.rows,prevX,prevY,qx,qy) then return end
        if k<count then segments[k]={qx,qy,k*UNIT};traversed[k]={qx,qy,q[3]} end
        prevX,prevY,prev=qx,qy,q
    end
    local contours={[ai]={{bi,count*UNIT,segments}},walkCell=rule.walkCell}
    return beginPath(D,sx,sy,tx,ty,from,{to},function(path,reason)
        if not path then return callback(nil,"unreachable") end
        local pose,px,py,z=coastArcPose(mark)
        if not pose or (px-x)^2+(py-y)^2>12^2 or authority and not authority() or not rawequal(side,factionHazards(1))
            or call(AT.IsRecoveredWaypointOriginGround,pose,1,px,py,z)~=true
            or #path.waypoints>128 or path.yards>420 then
            return callback(nil,"unreachable")
        end
        local k,poses=1,{}
        for _,q in ipairs(path.waypoints) do
            local w,x,y=project(q)
            if w~=1 then return callback(nil,"unreachable") end
            local a=traversed[k]
            local A,B=floor(x/TILE*67),floor(y/TILE*67)
            local m,h,layer,narrow=bits(D,A-ox,B-oy)
            local typed=rule.typed[coastCellKey(A,B)]
            local z,proof
            if a and (x-a[1])^2+(y-a[2])^2<=.01^2 then
                z,proof=a[3],true
                k=k+1
            elseif m and (layer or narrow) then
                if not typed or typed[1]~=h then return callback(nil,"unreachable") end
                z,proof=h,true
            elseif m then z=h end
            if not z then return callback(nil,"unreachable") end
            poses[#poses+1]={x,y,z,proof,A,B}
        end
        if k~=count then return callback(nil,"unreachable") end
        mark.floors={}
        for i,p in ipairs(poses) do if p[4] then
            local prev,next=poses[i-1],poses[i+1]
            -- Maintain the measured compatible height band between
            -- adjacent source samples, not an assigned player Z.
            local z=p[3]
            local lo=math.max(z-4,math.min(z,prev and prev[3] or z,next and next[3] or z)-1)
            local hi=math.min(z+4,math.max(z,prev and prev[3] or z,next and next[3] or z)+1)
            mark.floors[coastCellKey(p[5],p[6])]={x=p[1],y=p[2],low=lo,high=hi,before=prev,after=next}
        end end
        path[rule.tag]=true
        coastArcPaths[path]=mark
        return callback(path)
    end,nil,onWork,contours,nil,nil,3500,true)
end

function api.WalkPinnedPath(owner,from,to,callback,onWork)
    if from and from.surveyedNarrowOrigin then
        local W,X,Y=project(from)
        local _,_,z=call(UnitPosition,"player")
        if call(AT.IsRecoveredSurveyedPinOrigin,from,W,X,Y,z,to)~=true then return nil,"projection" end
        local exact=surveyedLeg(from,to,false,true,nil,nil,true)
        if not exact or call(AT.IsRecoveredSurveyedPinOrigin,from,W,X,Y,z,to)~=true then return nil,"projection" end
        exact.surveyedNarrowOrigin,exact.surveyedNarrowTarget=from,to
        callback(exact);return function()end
    end
    local rule=from and to and from.map==to.map and coastArcRules[from.map]
    if rule then
        local stopped,job=false,nil
        local function resolved(path,why,...)
            if stopped then return end
            if path or why~="unreachable" then return callback(path,why,...) end
            local bridge=certifiedCoastCrossing(rule,from,to,callback,onWork)
            if bridge then job=bridge;return end
            return callback(nil,why,...)
        end
        local normal,why=walkPinnedStock(owner,from,to,resolved,onWork)
        if not normal and why=="unreachable" then normal=certifiedCoastCrossing(rule,from,to,callback,onWork) end
        if not normal then return nil,why end
        job=job or normal
        return function() stopped=true;if job then job() end end
    end
    local port=zeppelinPortRule(from,to)
    if from and to and ((from.map==1434 and gromgolGoalMaps[to.map]) or port) then
        local function resolved(path,why,...)
            if not path and why=="offmesh" then
                local partial=gromgolStagePath(from,to)
                if partial then return callback(partial) end
            end
            return callback(path,why,...)
        end
        local cancel,why=walkPinnedStock(owner,from,to,resolved,onWork)
        if not cancel and why=="offmesh" then
            local partial=gromgolStagePath(from,to)
            if partial then callback(partial);return function()end end
        end
        return cancel,why
    end
    if not (from and to and from.map==1441 and to.map==1441) then
        return walkPinnedStock(owner,from,to,callback,onWork)
    end
    local function resolved(path,why,...)
        if not path and why=="unreachable" then
            local partial=freewindApproachPath(from,to)
            if partial then return callback(partial) end
        end
        return callback(path,why,...)
    end
    local cancel,why=walkPinnedStock(owner,from,to,resolved,onWork)
    if not cancel and why=="unreachable" then
        local partial=freewindApproachPath(from,to)
        if partial then callback(partial);return function()end end
    end
    return cancel,why
end

-- Narrow reuse of the signed Tanaris shore crossing for the confirmed
-- Dock Worker credit endpoint. Never enable arbitrary pin overlays for quests.
function api.IsTanarisCoastObjective(from,to)
    local function plain(v) return not issecretvalue or not issecretvalue(v) end
    local indoors,instance=call(IsIndoors),call(IsInInstance)
    if not (from and to and from.map==1446 and to.map==1446
        and plain(indoors) and plain(instance) and indoors==false and instance==false) then return false end
    local side=playerSide()
    if side~=1 and side~=2 then return false end
    local world,x,y=project(to)
    if not (world==1 and finite(x) and finite(y) and (x+7970.8)^2+(y+5189.6)^2<=.25^2) then return false end
    local q=C_QuestLog
    if not q then return false end
    local held,ready=call(q.IsOnQuest,8366),call(q.ReadyForTurnIn,8366)
    if not (plain(held) and plain(ready) and held==true and ready==false) then return false end
    local live=call(q.GetQuestObjectives,8366)
    if not plain(live) or type(live)~="table" then return false end
    local count=0
    for _,o in ipairs(live) do
        if not plain(o) or type(o)~="table" then return false end
        local kind,mob,record,alt,required,done=o.type,o.npcID,o.objectiveID,o.objectiveId,o.numRequired,o.finished
        if not (plain(kind) and plain(mob) and plain(record) and plain(alt) and plain(required) and plain(done)) then return false end
        if kind=="monster" and (mob==7855 or record==383490 or alt==383490) then
            if required~=10 or done~=false or (mob~=nil and mob~=7855)
                or (record~=nil and record~=383490) or (alt~=nil and alt~=383490) then return false end
            count=count+1
        end
    end
    return count==1
end

function api.WalkTanarisCoastObjective(owner,from,to,callback,onWork)
    if not api.IsTanarisCoastObjective(from,to) then return nil,"unreachable" end
    return walkGatewayPath(owner,from,to,function(path,why)
        if not api.IsTanarisCoastObjective(from,to) then callback(nil,"unreachable");return end
        callback(path,why)
    end,onWork,true)
end

-- Compare only a real selected quest's one exact native zone waypoint
-- against ordinary alternatives. The signed arc must have its own phase,
-- build, faction and occupied-floor proof; no generic pin/turn-in reuse.
local function typedNativeAlternative(origin,targets,shorterThan)
    if #targets<2 or #targets>8 then return end
    local quest,source=call(AT.GetWalkingNavigationID)
    if not finite(quest) or quest<=0 or issecretvalue and issecretvalue(source)
        or (source~="selected" and source~="hud" and source~="watched" and source~="order" and source~="nearby")
        or not C_QuestLog or not (exactItemSurveySpecs[quest] or exactSurveyVariants[quest]) then return end
    local map=origin.map
    local x,y=call(C_QuestLog.GetNextWaypointForMap,quest,map)
    if not finite(x) or not finite(y) or x<0 or x>1 or y<0 or y>1 or (x==0 and y==0) then return end
    for i,target in ipairs(targets) do
        if target.map==map and abs(target.x-x)<1e-7 and abs(target.y-y)<1e-7 then
            local world,a,b=project(origin)
            if not (finite(world) and finite(a) and finite(b)) then return end
            if shorterThan then
                -- Skip reconstruction when the direct distance alone is
                -- already too long to beat the existing admitted walk.
                local other,u,v=project(target)
                if not (other==world and finite(u) and finite(v)
                    and (u-a)^2+(v-b)^2<shorterThan^2) then return end
            end
            local path=surveyedLeg(origin,target,false,false,true,true)
            if path and (not shorterThan or path.yards<shorterThan)
                and (path.questSurveyPhase=="exact-objective-survey" or path.questSurveyPhase=="exact-item-survey") then
                path.questSurveyNativeGoal={map=map,x=target.x,y=target.y}
                if AT.IsQuestSurveyPhaseCurrent(path) then
                    local _,_,z=call(UnitPosition,"player")
                    if not finite(z) then return end
                    path.targetIndex=i
                    path.signedAlternative={side=playerSide(),map=map,world=world,worldX=a,worldY=b,z=z}
                    return path,i
                end
            end
            break
        end
    end
end

function api.WalkBestPath(_,from,targets,callback,onWork)
    local D,sx,sy,witness=startCell(from)
    if not sx then return nil,"offmesh" end
    if #targets>256 then return nil,"budget" end
    local h=factionHazards(D.world)
    if not approachSafe(D,h,from,sx,sy) then return nil,"hostile_settlement" end
    local hostileTarget
    local goals,seen,i,cancel,stopped,projectable={},{},0
    local stride=D.ny*D.cells
    local retries=0
    local function complete(route,why)
        if stopped then return end
        -- Existing endpoint/stopping precision differs between a coarse cell
        -- and an exact survey. Only replace a successful route with a clear
        -- >=16 yard advantage, and never retry projection or search budgets.
        local limit=route and finite(route.yards) and route.yards-16 or nil
        if (limit and limit>0) or not route and (why=="offmesh" or why=="unreachable") then
            local exact=typedNativeAlternative(from,targets,limit)
            if exact then callback(exact);return end
        end
        callback(route,why)
    end
    -- A distant alternative can disable a signed local contour for all goals.
    -- Compare one independently eligible singleton but do not introduce its
    -- contour into the shared solve or change the caller's destination index.
    local function preferLocalSingleton(route)
        if not route or #goals<2 or #goals>4 then return false end
        local choice
        for _,g in ipairs(goals) do
            local dx,dy=g[1]-sx,g[2]-sy
            local bound=sqrt(dx*dx+dy*dy)*(TILE/D.cells)
            if bound<route.yards and not differentComponent(D,sx,sy,g[1],g[2])
                and localContours(D,sx,sy,g[1],g[2]) then
                if choice then return false end
                choice=g
            end
        end
        if not choice then return false end
        cancel=beginPath(D,sx,sy,choice[1],choice[2],from,{targets[choice[3]]},function(candidate)
            if stopped then return end
            if candidate and candidate.yards<route.yards then
                candidate.targetIndex=choice[3]
                complete(candidate)
            else complete(route) end
        end,nil,onWork,nil,nil,witness,6000)
        return true
    end
    local function plan()
        if stopped then return end
        cancel=beginPath(D,sx,sy,nil,nil,from,targets,function(route,why,winner)
            -- A chart can fail for one objective site only. Re-run the actual
            -- graph search without that site, keeping original target indices.
            -- Do not retry budgets, unknown failures, or a cancelled request.
            if not route and why=="projection" and winner and #goals>1 and retries<2 then
                for j,g in ipairs(goals) do
                    if g[3]==winner then
                        table.remove(goals,j);retries=retries+1
                        C_Timer.After(0,plan);return
                    end
                end
            end
            if not preferLocalSingleton(route) then complete(route,why) end
        end,goals,onWork,nil,nil,witness)
    end
    local function collect()
        if stopped then return end
        if onWork then onWork() end
        for _=1,12 do
            i=i+1
            local target=targets[i]
            if not target then
                if #goals==0 then complete(nil,projectable and "unreachable" or hostileTarget and "hostile_settlement" or "offmesh");return end
                plan()
                return
            end
            local x,y=transform(D,target,false)
            if x and (not approachSafe(D,h,target,x,y) or cutSeparated(D,sx,sy,x,y)) then hostileTarget=true
            elseif x then
                projectable=true
                local cell=x*stride+y
                -- Multiple pins in one terrain cell share one graph destination.
                -- Retain the first caller index (the previous exact tie behavior).
                if not seen[cell] then
                    seen[cell]=true
                    if connectedOrBridged(D,sx,sy,x,y) then goals[#goals+1]={x,y,i} end
                end
            end
        end
        C_Timer.After(0,collect)
    end
    C_Timer.After(0,collect)
    return function() stopped=true;if cancel then cancel() end end
end
-- Only use a nearby dry endpoint when the original pin has no usable cell.
-- This gives directions to an approach, never an unverified final crossing.

-- Only an exact, recorded, non-roaming hand-in may use these proof-backed dry anchors.
local function certifiedTurnInAnchor(D,target,x,y)
    local all=AT.NQTDB and AT.NQTDB.Q1CertifiedTurnInAnchors
    if not all or D.cells~=67 or D.navigationBuild~=71139 or not D.endpointFlags2 then return end
    local build=geometryEvidenceBuild()
    if build~="71139" then return end
    local id,source=call(AT.GetWalkingNavigationID)
    if not finite(id) or source=="waypoint" or source=="guide" or call(AT.IsQuestTurnInNavigation,id)~=true then return end
    local r=all[id]
    if not r or r[1]~=target.map or (x-r[2])^2+(y-r[3])^2>.65^2 then return end
    local f=call(UnitFactionGroup,"player")
    if r[5]~=0 and (f=="Alliance" and 1 or f=="Horde" and 2 or 0)~=r[5] then return end
    local rows=AT.ObservedQuestTurnIns and AT.ObservedQuestTurnIns[id]
    if not rows or #rows~=1 then return end
    local o=rows[1]
    if o[1]~=target.map or o[4]~=1 or o[5]~=r[4] or o[6]~=r[5] then return end
    local w,ox,oy=project({map=o[1],x=o[2],y=o[3]})
    if w~=D.world or (ox-r[2])^2+(oy-r[3])^2>.65^2 then return end
    local step=TILE/D.cells
    local i,j=floor(r[6]/step-D.tx*D.cells),floor(r[7]/step-D.ty*D.cells)
    local m,_,layer,narrow=bits(D,i,j)
    if not m or layer or narrow then return end
    local h=factionHazards(D.world)
    if h then
        for ax=floor(math.min(x,r[6])/TILE),floor(math.max(x,r[6])/TILE) do
            for ay=floor(math.min(y,r[7])/TILE),floor(math.max(y,r[7])/TILE) do
                local field=h.buckets[bucket(ax,ay)]
                if field and intersects(field,x,y,r[6],r[7]) then return end
            end
        end
    end
    return i,j
end

function api.WalkApproachPath(_,from,targets,callback,onWork)
    local D,sx,sy,witness=startCell(from)
    if not sx then return nil,"offmesh" end
    local h=factionHazards(D.world)
    if not approachSafe(D,h,from,sx,sy) then return nil,"hostile_settlement" end
    local hostileTarget
    local goals,seen,index,cancel,stopped={},{},0
    local step=TILE/D.cells
    local stride=D.ny*D.cells
    local function collect()
        if stopped then return end
        if onWork then onWork() end
        for _=1,8 do
            index=index+1
            local target=index<=256 and targets[index]
            if not target then
                if #goals==0 then callback(nil,hostileTarget and "hostile_settlement" or "offmesh");return end
                cancel=beginPath(D,sx,sy,nil,nil,from,targets,function(route,why)
                    if route then route.nearbyApproach=true end
                    callback(route,why)
                end,goals,onWork,nil,nil,witness)
                return
            end
            local world,x,y=project(target)
            if world==D.world then
                local X,Y=floor(x/step-D.tx*D.cells),floor(y/step-D.ty*D.cells)
                local mask,_,stacked,narrow=bits(D,X,Y)
                local initial=#goals
                if not stacked and (not mask or narrow) then
                    local closest={}
                    for i=X-2,X+2 do for j=Y-2,Y+2 do
                        local cx,cy=(D.tx*D.cells+i+.5)*step,(D.ty*D.cells+j+.5)*step
                        local d=(x-cx)^2+(y-cy)^2
                        if d<=16^2 then
                            local m,_,layer,only=bits(D,i,j)
                            if m and not layer and not only and connectedOrBridged(D,sx,sy,i,j)
                                and approachSafe(D,h,target,i,j) then
                                if cutSeparated(D,sx,sy,i,j) then hostileTarget=true
                                else closest[#closest+1]={i,j,d} end
                            end
                        end
                    end end
                    table.sort(closest,function(a,b)
                        if a[3]~=b[3] then return a[3]<b[3] end
                        if a[1]~=b[1] then return a[1]<b[1] end
                        return a[2]<b[2]
                    end)
                    for _,p in ipairs(closest) do
                        if #goals>=256 or p[3]>(sqrt(closest[1][3])+step/2)^2 then break end
                        local k=p[1]*stride+p[2]
                        if not seen[k] then seen[k]=true;goals[#goals+1]={p[1],p[2],index} end
                    end
                end
                if not stacked and #goals==initial and #goals<256 then
                    local i,j=certifiedTurnInAnchor(D,target,x,y)
                    if i and connectedOrBridged(D,sx,sy,i,j) and approachSafe(D,h,target,i,j) then
                        if cutSeparated(D,sx,sy,i,j) then hostileTarget=true
                        else local k=i*stride+j; if not seen[k] then seen[k]=true;goals[#goals+1]={i,j,index} end end
                    end
                end
            end
        end
        C_Timer.After(0,collect)
    end
    C_Timer.After(0,collect)
    return function() stopped=true;if cancel then cancel() end end
end
local function eligible(origin)
    local D=data(origin)
    if not D or not C_Timer or type(C_Timer.After)~="function" or not C_Map or not C_Map.GetMapPosFromWorldPos then return end
    local build=geometryEvidenceBuild()
    if not (build=="71037" or build=="71139") then return end
    if call(IsInInstance)==true or call(IsSwimming)==true
        or call(IsFlying)==true or call(UnitOnTaxi,"player")==true then return end
    return D
end
-- A replacement world sample is accepted only over conservative packed
-- dry terrain at the player's actual height. Do not grant layered cells,
-- unsigned narrow ledges, or unsupported versions a new origin.
function AT.IsRecoveredWaypointOriginGround(point,world,x,y,z)
    local D=eligible(point)
    local build=geometryEvidenceBuild()
    if not (D and D.world==world and D.endpointFlags2 and finite(z)
        and D.navigationBuild==tonumber(build)) then return false end
    local X,Y=floor(x/TILE*D.cells-D.tx*D.cells),floor(y/TILE*D.cells-D.ty*D.cells)
    local mask,h,layered,narrow=bits(D,X,Y)
    if not mask or layered or narrow or abs(z-h)>5 then return false end
    local blocked=factionHazards(world)
    return blocked~=nil and not intersects(blocked.buckets[bucket(floor(x/TILE),floor(y/TILE))] or {},x,y,x,y)
end

-- This witness records only a packed ordinary dry component. It does not
-- draw or extend any route, or make either objective usable by itself.
function AT.GetAutomaticDryAlternativeWitness(from,primary,alternate,world,x,y,z)
    if (world~=0 and world~=1) or from.map~=primary.map or from.map~=alternate.map
        or call(IsIndoors)~=false or call(IsInInstance)~=false then return end
    local D,owner,side=eligible(from),C_Map,playerSide()
    if not (D and D.world==world and D.navigationBuild==71139 and D.cells==67 and D.endpointFlags2
        and D.topologyProof==dryFeederTopology[world] and geometryEvidenceBuild()=="71139"
        and (side==1 or side==2)) then return end
    local hazards=factionHazards(world)
    if not hazards then return end
    local step=TILE/D.cells
    local function componentAt(p,X,Y,Z)
        local i,j=floor(X/step-D.tx*D.cells),floor(Y/step-D.ty*D.cells)
        local mask,h,layered,narrow=bits(D,i,j)
        if mask and not layered and not narrow and (Z==nil or abs(Z-h)<=2)
            and approachSafe(D,hazards,p,i,j) then return component(D,i,j),i,j end
    end
    local w,X,Y=project(from)
    local a,ax,ay=project(primary)
    local b,bx,by=project(alternate)
    if w~=world or a~=world or b~=world or (X-x)^2+(Y-y)^2>.02^2 then return end
    local origin,i,j=componentAt(from,x,y,z)
    local rejected=componentAt(primary,ax,ay)
    local possible,I,J=componentAt(alternate,bx,by)
    if not (origin and rejected and rejected~=origin and origin==possible and not cutSeparated(D,i,j,I,J)) then return end
    local map=from.map
    return function(w,x,y,z)
        if w~=world or not (finite(x) and finite(y) and finite(z))
            or not rawequal(C_Map,owner) or not rawequal(data(from),D) or playerSide()~=side
            or call(owner.GetBestMapForUnit,"player")~=map
            or call(IsIndoors)~=false or call(IsInInstance)~=false
            or call(IsSwimming)==true or call(IsFlying)==true or call(UnitOnTaxi,"player")==true
            or call(UnitInVehicle,"player")==true then return false end
        local p=projectOut(w,x,y,map)
        if not p then return false end
        local w,X,Y=project(p)
        if w~=world or (X-x)^2+(Y-y)^2>.02^2 then return false end
        local group,i,j=componentAt(p,x,y,z)
        return group==origin and not cutSeparated(D,i,j,I,J)
    end
end

-- Re-check an existing short signed segment's reciprocal ordinary ground.
-- No point, edge or fallback route is produced here.
function AT.IsReciprocalWaypointSeamStep(origin,world,x,y,z,X,Y,H)
    if (world~=0 and world~=1) or geometryEvidenceBuild()~="71139"
        or not (finite(x) and finite(y) and finite(z) and finite(X) and finite(Y) and finite(H)) then return false end
    local D=eligible(origin)
    local side=playerSide()
    if not (D and D.world==world and D.navigationBuild==71139 and D.cells==67 and D.endpointFlags2
        and D.topologyProof==dryFeederTopology[world] and (side==1 or side==2)) then return false end
    local len=(x-X)^2+(y-Y)^2
    if len<=.10^2 or len>18^2 or abs(z-H)>=8 then return false end
    local h=factionHazards(world)
    if not h or intersects(h.rows,x,y,X,Y) then return false end
    local step=TILE/D.cells
    local function cell(u,v)return floor(u/step)-D.tx*D.cells,floor(v/step)-D.ty*D.cells end
    local i,j=cell(x,y)
    local I,J=cell(X,Y)
    if i==I and j==J then return false end
    local group=component(D,i,j)
    local function surface(a,b)
        if not group or component(D,a,b)~=group then return end
        local mask,height,layered,narrow=bits(D,a,b)
        if mask and not layered and not narrow then return mask,height end
    end
    local mask,h0=surface(i,j)
    if not mask or abs(z-h0)>2 then return false end
    local vx,vy=X-x,Y-y
    local sx,sy=vx>=0 and 1 or -1,vy>=0 and 1 or -1
    local function crossing(p,v,n,off,sign)
        if v==0 then return math.huge end
        return ((n+off*D.cells+(sign>0 and 1 or 0))*step-p)/v
    end
    for _=1,2 do
        local tx,ty=crossing(x,vx,i,D.tx,sx),crossing(y,vy,j,D.ty,sy)
        if math.min(tx,ty)>1+1e-7 then return false end
        local a,b=i,j
        if tx<=ty+1e-7 then a=a+sx end
        if ty<=tx+1e-7 then b=b+sy end
        local other,h1=surface(a,b)
        if not other or abs(h1-h0)>=8 or cutSeparated(D,i,j,a,b) then return false end
        local k
        for d=1,8 do if i+dx[d]==a and j+dy[d]==b then k=d;break end end
        if not k then return false end
        local reverse=k<=4 and (k%2==1 and k+1 or k-1) or 13-k
        if floor(mask/2^(k-1))%2~=1 or floor(other/2^(reverse-1))%2~=1 then return false end
        -- A grid-corner tie must not bypass an adjacent blocked or
        -- layered supporting surface.
        if k>4 and (not surface(a,j) or not surface(i,b)) then return false end
        if a==I and b==J then return abs(H-h1)<=2 end
        i,j,mask,h0=a,b,other,h1
    end
    return false
end

-- Check that the independent stock point and its original raw overview
-- really name the same signed ordinary cell; neither sample opens a floor.
function AT.IsBundledRawStockWaypointCell(point,world,rawX,rawY)
    local D=data(point)
    if not D or D.world~=world or D.cells~=67 or D.topologyProof~=dryFeederTopology[world]
        or not finite(rawX) or not finite(rawY) then return false end
    local X,Y=transform(D,point,false)
    return X==floor(rawX/TILE*D.cells-D.tx*D.cells) and Y==floor(rawY/TILE*D.cells-D.ty*D.cells)
        and AT.IsBundledColdOutdoorPin(point,world)==true
end

-- A physically corroborated single-layer narrow stand can rejoin only
-- its already surveyed, directional stock-pin route. This is never a
-- general allowance for another platform, close-by destination, or floor.
function AT.IsRecoveredSurveyedPinOrigin(origin,world,x,y,z,target)
    local maps,character,settings=C_Map,AT.char,AT.db
    local side=playerSide()
    if (world~=0 and world~=1) or not maps or not settings or settings.enabled==false
        or settings.showQuestRoute==false or (side~=1 and side~=2) or geometryEvidenceBuild()~="71139"
        or not (finite(x) and finite(y) and finite(z)) then return end
    local read,has,best,info,city,pose,forward,inverse=maps.GetUserWaypoint,maps.HasUserWaypoint,
        maps.GetBestMapForUnit,maps.GetMapInfo,maps.IsCityMap,maps.GetPlayerMapPosition,
        maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos
    local body=UnitPosition
    local kind=Enum and Enum.UIMapType
    local root=world==0 and 1415 or 1414
    local function off(fn,...)
        local v=call(fn,...)
        return (not issecretvalue or not issecretvalue(v)) and v==false
    end
    local function status()
        return rawequal(C_Map,maps) and rawequal(AT.char,character) and rawequal(AT.db,settings)
            and settings.enabled~=false and settings.showQuestRoute~=false
            and rawequal(read,maps.GetUserWaypoint) and rawequal(has,maps.HasUserWaypoint)
            and rawequal(best,maps.GetBestMapForUnit) and rawequal(info,maps.GetMapInfo)
            and rawequal(city,maps.IsCityMap) and rawequal(pose,maps.GetPlayerMapPosition)
            and rawequal(forward,maps.GetWorldPosFromMapPos) and rawequal(inverse,maps.GetMapPosFromWorldPos)
            and rawequal(body,UnitPosition) and side==playerSide() and geometryEvidenceBuild()=="71139"
            and call(best,"player")==origin.map and call(has)==true
            and off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying)
            and off(UnitOnTaxi,"player") and off(IsFalling) and off(UnitInVehicle,"player")
            and off(UnitIsDeadOrGhost,"player") and off(InCombatLockdown)
    end
    if not status() then return end
    local function typed(id,t,parent)
        local r=call(info,id)
        return type(r)=="table" and (not issecretvalue or not issecretvalue(r))
            and finite(rawget(r,"mapID")) and rawget(r,"mapID")==id
            and finite(rawget(r,"mapType")) and rawget(r,"mapType")==t
            and finite(rawget(r,"parentMapID")) and rawget(r,"parentMapID")==parent
    end
    local function currentPin()
        local nav,source=call(AT.GetWalkingNavigationID)
        if not finite(nav) or nav~=-1 or issecretvalue and issecretvalue(source) or source~="waypoint" then return end
        local raw=call(AT.GetNativeUserWaypoint)
        if type(raw)~="table" or issecretvalue and issecretvalue(raw)
            or not (finite(raw.map) and finite(raw.x) and finite(raw.y))
            or call(AT.IsActiveTownServiceWaypoint,raw)==true then return end
        local selected,owner,chart=call(AT.GetSelectedUserWaypoint)
        if owner~=nil or not finite(chart) or chart~=raw.map or type(selected)~="table"
            or issecretvalue and issecretvalue(selected)
            or not (finite(selected.map) and finite(selected.x) and finite(selected.y))
            or selected.map~=raw.map or selected.x~=raw.x or selected.y~=raw.y then return end
        return raw
    end
    local function exactBody()
        local X,Y,Z,W=call(body,"player")
        return finite(W) and W==world and finite(X) and finite(Y) and finite(Z)
            and (X-x)^2+(Y-y)^2<=.02^2 and abs(Z-z)<=.20
    end
    local function stockBlank()
        local ok,v=pcall(pose,origin.map,"player")
        if not ok or issecretvalue and issecretvalue(v) then return end
        if v==nil then return true end
        local a,b=call(v.GetXY,v)
        return finite(a) and finite(b) and a==0 and b==0
    end
    local D=eligible(origin)
    if not D or D.world~=world or D.navigationBuild~=71139 or D.cells~=67
        or not D.endpointFlags2 or D.topologyProof~=dryFeederTopology[world] then return end
    local w,X,Y=project(origin)
    if w~=world or (X-x)^2+(Y-y)^2>.02^2 then return end
    local i,j=floor(x/TILE*67)-D.tx*67,floor(y/TILE*67)-D.ty*67
    local mask,h,layer,narrow=bits(D,i,j)
    if not mask or layer or not narrow or abs(z-h)>5 then return end
    local goal=currentPin()
    local zone=kind and kind.Zone or 3
    if not goal or target and (target.map~=goal.map or target.x~=goal.x or target.y~=goal.y)
        or not typed(root,kind and kind.Continent or 2,947)
        or not typed(origin.map,zone,root) or not typed(goal.map,zone,root)
        or not off(city,origin.map) or not off(city,goal.map) or not stockBlank() or not exactBody() then return end
    local q,p=transform(D,goal,false)
    local guards=factionHazards(world)
    if not q or not guards or not approachSafe(D,guards,goal,q,p)
        or not surveyedLeg(origin,goal,true,true,nil,nil,true) then return end
    local current=currentPin()
    return current and current.map==goal.map and current.x==goal.x and current.y==goal.y and status() and exactBody()
end

-- Dry origin evidence for Zephras transfer advice only, never a new
-- routing capability or a substitute faction-hazard map for world 2991.
-- Race, native progression, live map identity and motion are separately
-- checked by the synchronous Skycutter selector.
function AT.IsZephrasSkycutterGround(point,x,y,z)
    if not point or point.map~=2521 or not (finite(x) and finite(y) and finite(z)) then return false end
    local D=AT.NQTDB and AT.NQTDB.RouteTiles
    if not (D and D.world==2991 and D.endpointFlags2 and D.navigationBuild==71139
        and geometryEvidenceBuild()=="71139") then return false end
    local world,a,b=project(point)
    if world~=2991 or (a-x)^2+(b-y)^2>.50^2 then return false end
    local X,Y=floor(x/TILE*D.cells-D.tx*D.cells),floor(y/TILE*D.cells-D.ty*D.cells)
    local mask,h,layered,narrow=bits(D,X,Y)
    return mask~=nil and not layered and not narrow and abs(z-h)<=3
end

function AT.GetBundledWalkingAPI(origin,snapshot,goal,pinTarget)
    local D=eligible(origin)
    if origin and origin.surveyedNarrowOrigin then
        if D and goal and pinTarget and surveyedLeg(origin,goal,true,true,nil,nil,true) then return api end
        return
    end
    -- Layered targets remain invalid. An exact measured origin may use
    -- its dedicated connector only while the current floor is proved.
    if D and transform(D,origin,not snapshot,true) then return api end
    if D and goal and (surveyedLeg(origin,goal,true,pinTarget) or thorkCanonicalApproach(origin,goal,true,pinTarget)) then return api end
    if D and snapshot then
        local _,_,witness=q1Origin(D,origin,true,true)
        if witness and witness[8]=="measured-floor" then return api end
    end
end
-- Read-only proof for retrying an unchanged manual pin after an independently
-- observed change of ordinary ground within the same chart. This authorizes
-- only another normal solve, never a link between the two regions.
function api.ObservePinnedDrySurface(failure,from,to)
    local previous=failure.from
    if not (from and to and previous and from.map==to.map and from.map==previous.map) then return end
    local D=eligible(from)
    if not(D and (D.world==0 or D.world==1) and D.navigationBuild==71139
        and D.topologyProof==dryFeederTopology[D.world] and D.cells==67 and D.endpointFlags2) then return end
    local w,map,owner,side=D.world,from.map,C_Map,playerSide()
    if side==0 or side~=failure.faction then return end
    local bounds=factionHazards(w)
    if not bounds then return end
    local step=TILE/D.cells
    local function ordinary(x,y,z)
        local i,j=floor(x/step-D.tx*D.cells),floor(y/step-D.ty*D.cells)
        local mask,h,layered,narrow=bits(D,i,j)
        if not mask or layered or narrow or z~=nil and abs(h-z)>.8 then return end
        return component(D,i,j),i,j
    end
    local function chart()
        if not rawequal(owner,C_Map) or geometryEvidenceBuild()~="71139"
            or not rawequal(data(from),D) or playerSide()~=side then return false end
        local indoor,instance=call(IsIndoors),call(IsInInstance)
        if issecretvalue and (issecretvalue(indoor) or issecretvalue(instance)) then return false end
        if indoor~=false or instance~=false or not eligible(from) then return false end
        local info=call(owner.GetMapInfo,map)
        if not info or issecretvalue and issecretvalue(info) or type(info)~="table" then return false end
        local id,kind,parent=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"parentMapID")
        local zone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
        local liveMap=call(owner.GetBestMapForUnit,"player")
        return finite(id) and id==map and finite(kind) and kind==zone and finite(parent)
            and parent==(w==0 and 1415 or 1414) and finite(liveMap) and liveMap==map
    end
    local function observe(p,x,y)
        local inverse=projectOut(w,x,y,map)
        if not inverse or abs(inverse.x-p.x)>.000001 or abs(inverse.y-p.y)>.000001 then return false end
        local world,X,Y=project(inverse)
        return world==w and (X-x)^2+(Y-y)^2<=.02^2
    end
    local function live()
        local position=call(owner.GetPlayerMapPosition,map,"player")
        if not position or issecretvalue and issecretvalue(position) then return end
        local u,v=call(position.GetXY,position)
        if not(finite(u) and finite(v) and u>=0 and u<=1 and v>=0 and v<=1) then return end
        local point={map=map,x=u,y=v}
        local world,x,y=project(point)
        if world~=w then return end
        local px,py,pz,pw=call(UnitPosition,"player")
        if not (finite(px) and finite(py) and finite(pz) and finite(pw) and pw==w
            and (px-x)^2+(py-y)^2<=.02^2) then return end
        return point,x,y,pz
    end
    if not chart() or not finite(failure.originZ) or failure.originWorld~=w
        or not finite(failure.originWorldX) or not finite(failure.originWorldY) then return end
    local ow,ox,oy=project(previous)
    local nw,nx,ny=project(from)
    local gw,gx,gy=project(to)
    if ow~=w or nw~=w or gw~=w or (ox-failure.originWorldX)^2+(oy-failure.originWorldY)^2>.02^2 then return end
    local delta=(nx-ox)^2+(ny-oy)^2
    if delta<=4^2 or delta>24^2 then return end
    local p,x,y,z=live()
    if not p or (x-nx)^2+(y-ny)^2>.02^2 or abs(z-failure.originZ)>=8 then return end
    local a,ax,ay=ordinary(ox,oy,failure.originZ)
    local b,bx,by=ordinary(nx,ny,z)
    local c,cx,cy=ordinary(gx,gy)
    if not (a and b and c and a~=b and b==c and not cutSeparated(D,bx,by,cx,cy)
        and approachSafe(D,bounds,previous,ax,ay) and approachSafe(D,bounds,from,bx,by)
        and approachSafe(D,bounds,to,cx,cy)
        and observe(previous,ox,oy) and observe(p,x,y) and observe(to,gx,gy)) then return end
    return function()
        -- Missing or contradictory native state during cooperative work cannot
        -- publish the recovered route from a different floor or surface.
        if not chart() then return false end
        local p,x,y,z=live()
        if not p then return false end
        local group,X,Y=ordinary(x,y,z)
        return group==b and X==bx and Y==by and observe(p,x,y) and observe(to,gx,gy)
            and approachSafe(D,bounds,p,X,Y)
    end
end

-- A rejected coarse origin can still have a small set of independently
-- witnessed walks. Compare only these exact targets, never unsigned joins.
function AT.GetBundledSignedObjectiveAlternative(origin,targets)
    if #targets<2 or #targets>8 then return end
    local build=geometryEvidenceBuild()
    if (issecretvalue and issecretvalue(build)) or build~="71139" or not eligible(origin) then return end
    local _,_,z=call(UnitPosition,"player")
    if not finite(z) then return end
    local best,index
    if #targets<=4 then
        for i,target in ipairs(targets) do
            if target.map==origin.map then
                local path=surveyedLeg(origin,target,false,false,true)
                if path and (not best or path.yards<best.yards) then best,index=path,i end
            end
        end
    end
    if not best or best.yards>16 then
        local exact,i=typedNativeAlternative(origin,targets,best and best.yards-16 or nil)
        if exact then return exact,targets[i] end
    end
    if best then
        best.targetIndex=index
        local world,x,y=project(origin)
        if not (finite(world) and finite(x) and finite(y)) then return end
        best.signedAlternative={side=playerSide(),map=origin.map,world=world,worldX=x,worldY=y,z=z}
        return best,targets[index]
    end
end

function AT.IsBundledSignedObjectiveAlternativeCurrent(path,from)
    local witness=path.signedAlternative
    local build=geometryEvidenceBuild()
    local indoors,instance=call(IsIndoors),call(IsInInstance)
    if (issecretvalue and (issecretvalue(build) or issecretvalue(indoors) or issecretvalue(instance)))
        or build~="71139" or indoors~=false or instance~=false or not eligible(from)
        or playerSide()~=witness.side or from.map~=witness.map then return false end
    local world,x,y=project(from)
    if not (finite(world) and finite(x) and finite(y)) or world~=witness.world then return false end
    -- Ignore map-coordinate jitter while still on the signed origin floor.
    -- Do not apply the origin height once the player has started the leg.
    if (x-witness.worldX)^2+(y-witness.worldY)^2<=.5^2 then
        local px,py,z,liveWorld=call(UnitPosition,"player")
        return finite(liveWorld) and liveWorld==world and finite(px) and finite(py)
            and (px-x)^2+(py-y)^2<=.5^2 and finite(z) and abs(z-witness.z)<=2
    end
    return true
end

-- A 2D click on a known stacked/transit-only cell cannot prove the
-- requested floor. The native arrival watcher must not infer it from XY.
function AT.IsBundledWaypointEndpointLayered(point)
    local build=geometryEvidenceBuild()
    if (issecretvalue and issecretvalue(build)) or build~="71139" then return false end
    local info=C_Map and call(C_Map.GetMapInfo,point.map)
    if (issecretvalue and issecretvalue(info)) or type(info)~="table" or not finite(info.mapType)
        or info.mapType~=(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) then return false end
    local w,x,y=project(point)
    local worlds=AT.NQTDB and AT.NQTDB.RouteWorlds
    local D=worlds and w and worlds[w]
    if not D or not D.endpointFlags2 or D.navigationBuild~=71139 then return false end
    local X,Y=floor(x/TILE*D.cells-D.tx*D.cells),floor(y/TILE*D.cells-D.ty*D.cells)
    local mask,_,layered=bits(D,X,Y)
    return mask~=nil and layered==true
end

function AT.CanCarryBundledCenterline(origin)
    local D=eligible(origin)
    if not D or not D.endpointFlags2 then return false end
    local w,x,y=project(origin)
    if w~=D.world then return false end
    local X,Y=floor(x/TILE*D.cells-D.tx*D.cells),floor(y/TILE*D.cells-D.ty*D.cells)
    local mask,z,stacked,narrow=bits(D,X,Y)
    if not mask or stacked or not narrow then return false end
    return confirmOrigin(w,x,y,z,origin.map)
end


-- Keep the route only if the player really traversed the locally proved
-- prefix. Going past it at another height cannot approve the exit, and
-- re-entry is checked afresh even after a legitimate exit.
local measuredFloorExited=setmetatable({},{__mode="k"})
function AT.IsMeasuredFloorOriginCurrent(path, point)
    local r=path and path.measuredFloorOrigin
    if not r then return true end
    local side=call(UnitFactionGroup,"player")
    local build=geometryEvidenceBuild()
    if (issecretvalue and (issecretvalue(side) or issecretvalue(build))) or side~="Alliance" or build~="71139" then return false end
    local q,kind=call(AT.GetWalkingNavigationID)
    if not finite(q) or q<=0 or kind=="guide" or kind=="waypoint"
        or call(AT.IsQuestTurnInNavigation,q)~=true then return false end
    local rows=AT.NQTDB and AT.NQTDB.Q1WitnessOrigins
    rows=rows and rows[q*2+1]
    local found=false
    for _,v in ipairs(rows or {}) do if v==r then found=true;break end end
    if not found then return false end
    local w,x,y=project(point)
    if not (finite(w) and finite(x) and finite(y)) or point.map~=r[1] then return false end
    if (x-r[2])^2+(y-r[3])^2>15^2 then return measuredFloorExited[path]==true end
    local px,py,pz,pw=call(UnitPosition,"player")
    local heightOK=finite(px) and finite(py) and finite(pz) and finite(pw) and pw==w and pz~=0
        and abs(pz-r[4])<=.8 and (px-x)^2+(py-y)^2<=.5^2
    if heightOK and (x-r[5])^2+(y-r[6])^2<=2^2 then measuredFloorExited[path]=true end
    return heightOK
end



-- Preserve the exact existing long crossing and region constraints.
-- Additional pin targets only on independently replayed reciprocal Arathi
-- terminal cells. Both charts must round-trip and the actual body must
-- match the signed outdoor floor; keep the same asynchronous solver.
do
    local db=AT.NQTDB
    local domain=db and db.MapPinDryLinks and db.MapPinDryLinks[0]
    if domain and domain.build=="71139" then
        local layout={
            [136]={-6,-301,-3,-303,14435,5},
            [137]={12,-237,16,-244,14630,27},
            [138]={32,-311,30,-314,14838,9},
        }
        local extra={
 {136,1,{
  {-43.7810945273632,-2392.03980099502,-927.363184079602,-3068.656716417911,originFloors={152,50},exactChartRoundTrip=true,terminalTail="333355",reverseTerminalWitness=true}, -- r108-ha-001
  {-43.7810945273632,-2392.03980099502,-943.2835820895523,-3076.616915422886,originFloors={152,50},exactChartRoundTrip=true,terminalTail="33333",reverseTerminalWitness=true}, -- r108-ha-002
  {-43.7810945273632,-2392.03980099502,-911.4427860696518,-3100.497512437811,originFloors={152,50},exactChartRoundTrip=true,terminalTail="1155",reverseTerminalWitness=true}, -- r108-ha-003
  {-43.7810945273632,-2392.03980099502,-935.3233830845771,-3092.537313432836,originFloors={152,50},exactChartRoundTrip=true,terminalTail="335",reverseTerminalWitness=true}, -- r108-ha-004
 }},
 {136,2,{
  {-43.7810945273632,-2392.03980099502,-927.363184079602,-3108.457711442786,originFloors={152,50},exactChartRoundTrip=true,terminalTail="15",reverseTerminalWitness=true}, -- r108-ha-005
 }},
 {137,1,{
  {99.5024875621891,-1882.58706467662,-927.363184079602,-3068.656716417911,originFloors={192,50},exactChartRoundTrip=true,terminalTail="333355",reverseTerminalWitness=true}, -- r108-ha-006
  {99.5024875621891,-1882.58706467662,-943.2835820895523,-3076.616915422886,originFloors={192,50},exactChartRoundTrip=true,terminalTail="33333",reverseTerminalWitness=true}, -- r108-ha-007
  {99.5024875621891,-1882.58706467662,-911.4427860696518,-3100.497512437811,originFloors={192,50},exactChartRoundTrip=true,terminalTail="1155",reverseTerminalWitness=true}, -- r108-ha-008
  {99.5024875621891,-1882.58706467662,-935.3233830845771,-3092.537313432836,originFloors={192,50},exactChartRoundTrip=true,terminalTail="335",reverseTerminalWitness=true}, -- r108-ha-009
 }},
 {137,2,{
  {99.5024875621891,-1882.58706467662,-927.363184079602,-3108.457711442786,originFloors={192,50},exactChartRoundTrip=true,terminalTail="15",reverseTerminalWitness=true}, -- r108-ha-010
 }},
 {138,1,{
  {258.706467661692,-2471.64179104478,-927.363184079602,-3068.656716417911,originFloors={170,50},exactChartRoundTrip=true,terminalTail="333355",reverseTerminalWitness=true}, -- r108-ha-011
  {258.706467661692,-2471.64179104478,-943.2835820895523,-3076.616915422886,originFloors={170,50},exactChartRoundTrip=true,terminalTail="33333",reverseTerminalWitness=true}, -- r108-ha-012
  {258.706467661692,-2471.64179104478,-911.4427860696518,-3100.497512437811,originFloors={170,50},exactChartRoundTrip=true,terminalTail="1155",reverseTerminalWitness=true}, -- r108-ha-013
  {258.706467661692,-2471.64179104478,-935.3233830845771,-3092.537313432836,originFloors={170,50},exactChartRoundTrip=true,terminalTail="335",reverseTerminalWitness=true}, -- r108-ha-014
 }},
 {138,2,{
  {258.706467661692,-2471.64179104478,-927.363184079602,-3108.457711442786,originFloors={170,50},exactChartRoundTrip=true,terminalTail="15",reverseTerminalWitness=true}, -- r108-ha-015
 }},
        }
        for _,entry in ipairs(extra) do
            local source,expected=domain.rows[entry[1]],layout[entry[1]]
            local scope=source and source[11]
            if scope and scope[1][1]==1425 and scope[1][2]==1417 and #scope[2]==1
                and source[1]==expected[1] and source[2]==expected[2]
                and source[3]==expected[3] and source[4]==expected[4]
                and source[7][1]==expected[5] and source[7][2]==10661
                and #source[5]==expected[6] and source[6]==nil
                and source[9]=="exact-pair" and source[10]==nil then
                domain.rows[#domain.rows+1]={source[1],source[2],source[3],source[4],
                    source[5],entry[2],source[7],source[8],source[9],nil,{scope[1],entry[3]}}
            end
        end
    end
end
