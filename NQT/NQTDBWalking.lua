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
 local _,build=call(GetBuildInfo);if build~="71139" then return end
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
    local _,build=call(GetBuildInfo)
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
local function search(D,sx,sy,tx,ty,callback,estimateOnly,goals,onWork,skipContours,validated,visitCap)
    local W=D.ny*D.cells
    local h=factionHazards(D.world)
    local contours,needsBridge
    if validated then contours,needsBridge=validated,not validated.nativePinExact
    elseif not skipContours then contours,needsBridge=localContours(D,sx,sy,tx,ty,goals) end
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
    local function heuristic(x,y,afterGate)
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
        return max(lowerBound(x,y),geometric)
    end
    local source=encode(sx,sy)
    local g,parents,heap,queued={[source]=0},{},{},{}
    local function better(f,c,b) return f<b[3] or (f==b[3] and c>b[2]) end
    local function push(k,c,f)
        -- Each queued cell has one heap row. Improving a tentative route
        -- decreases its key in place rather than keeping stale entries
        -- that later consume the frame and visit budgets.
        local i=queued[k] or #heap+1
        local entry=heap[i]
        if entry then entry[2],entry[3]=c,f else entry={k,c,f} end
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
    local initial=heuristic(sx,sy)
    -- A long route in a proven connected component can need more search.
    -- Keep the original frame budget, and never extend a speculative search.
    if limit==KNOWN_CONNECTED_VISITS and initial/UNIT*TILE/D.cells>=3000 then
        limit=DISTANT_CONNECTED_VISITS
    end
    if visitCap then limit=math.min(limit,visitCap) end
    push(source,0,initial)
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
                    if (old==nil or v<old) and bits(D,X,Y) then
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
                            push(nextKey,v,v+heuristic(X,Y,afterGate))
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
local function projectOut(world,x,y,hint)
    local map,p=call(C_Map.GetMapPosFromWorldPos,world,CreateVector2D(x,y),hint)
    if not finite(map) or map<1 or not p or issecretvalue and issecretvalue(p) then
        return nil,true -- The chart did not produce readable coordinates.
    end
    -- A client may ignore a projection hint. Handle that result only through
    -- the native-chart path below, which verifies the chart is outdoors.
    if hint and map~=hint then return end
    local u,v=call(p.GetXY,p)
    if not(finite(u) and finite(v) and u>=0 and u<=1 and v>=0 and v<=1) then return end
    local result={map=map,x=u,y=v}
    local w,rx,ry=project(result)
    if w==world and (rx-x)^2+(ry-y)^2<=1 then return result end
    if w==nil then return nil,true end -- Forward transform is not ready either.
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
local function beginPath(D,sx,sy,tx,ty,from,targets,callback,goals,onWork,verifiedContours,compress,witnessOrigin,visitCap)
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
        local function projectBatch()
            if stopped then return end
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
                    callback({waypoints=points,yards=yards,cumulativeYards=cumulativeYards,navVersion=api.NavVersion(),roadAware=false,targetIndex=winner,measuredFloorOrigin=rc and rc[8]=="measured-floor" and rc or nil})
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
                local point=projectOut(D.world,x,y,lastHint)
                if not point then
                    for _,hint in ipairs(candidates) do
                        if hint~=lastHint then
                            point=projectOut(D.world,x,y,hint)
                            if point then lastHint=hint;break end
                        end
                    end
                end
                local mayLoad
                if not point then
                    -- A path may pass through an outdoor chart other than
                    -- the start, destination or an available parent. Ask
                    -- the client for that chart and verify its round trip.
                    local native,pending=projectOut(D.world,x,y,nil)
                    local info=native and call(C_Map.GetMapInfo,native.map)
                    mayLoad=pending or native and (not issecretvalue or not issecretvalue(info)) and info==nil
                    if native and (not issecretvalue or not issecretvalue(info)) and type(info)=="table" then
                        local kind=info.mapType
                        if finite(kind) and kind==(Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3) then
                            point,lastHint=native,native.map
                        end
                    end
                end
                if not point then
                    -- A later chart may be populating. Preserve the verified
                    -- terrain and prefix while it settles; never paper over
                    -- known invalid/out-of-world charts or retry indefinitely.
                    if mayLoad and attempts<2 and totalRetries<8 then
                        attempts,totalRetries=attempts+1,totalRetries+1
                        C_Timer.After(.12*attempts,projectBatch)
                    else callback(nil,"projection",winner) end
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
    end,false,goals,onWork,nil,verifiedContours,visitCap)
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
local function exactItemPending(expectedQuest,goal,item,required,requireRemaining)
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
            if found or issecretvalue and (issecretvalue(o.type) or issecretvalue(o.finished))
                or o.type~="item" or o.finished~=false or not finite(o.itemID) or o.itemID~=item
                or not finite(o.numRequired) or o.numRequired~=required
                or requireRemaining and (not finite(o.numFulfilled) or o.numFulfilled<0 or o.numFulfilled>=required) then return false end
            found=true
        end
    end
    return found
end
function AT.IsQuestSurveyPhaseCurrent(path)
    local phase=path.questSurveyPhase
    if phase~="northshire-bandana" and phase~="gelkis-shard" then return false end
    local _,build=call(GetBuildInfo)
    local indoors,instance=call(IsIndoors),call(IsInInstance)
    if (issecretvalue and (issecretvalue(build) or issecretvalue(indoors) or issecretvalue(instance)))
        or build~="71139" or indoors~=false or instance~=false then return false end
    local side=playerSide()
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
local function surveyedLeg(from,to,checkOnly,pinTarget,objectiveAlternative)
    local r=from and to and AT.NQTDB and AT.NQTDB.NativeSurveyLegs and AT.NQTDB.NativeSurveyLegs[from.map]
    if from and to and playerSide()==2 and AT.NQTDB and AT.NQTDB.HordeNativeSurveyLegs then r=AT.NQTDB.HordeNativeSurveyLegs[from.map] or r end
    if not r or playerSide()~=r.side then return end
    local _,build=call(GetBuildInfo)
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
    for n=1,#r.legs+(restart and 1 or 0) do
        local leg=r.legs[n] or restart
        local selendra=not pinTarget and selendraReadyPin(r,from,leg)
        local halloran=not pinTarget and halloranReadyPin(r,from,leg)
        local sunchaser=not pinTarget and sunchaserReadyPin(r,from,leg)
        local readyPin=selendra or halloran or sunchaser
        local gelkis=not pinTarget and not objectiveAlternative and I==6939 and J==9207 and gelkisShardPin(r,from,to,leg)
        local bandana=not pinTarget and not objectiveAlternative and from.map==1429 and willemBandanaPin(r,from,to,leg)
        if (not leg.pinOnly or pinTarget or readyPin or gelkis or bandana) and (not leg.questOnly or not pinTarget)
            and (not objectiveAlternative or not (leg.returnQuest or readyPin)) then
        local a,b=leg[1],leg[2]
        local member=leg[4][i*16384+j]
        local rev,first,expectedZ,midX,midY,tail
        for n=1,2 do
            local reverse=n==2;local src,dst=reverse and b or a, reverse and a or b
            local sourceMap,targetMap
            if leg.maps then sourceMap=leg.maps[reverse and 2 or 1];targetMap=leg.maps[reverse and 1 or 2] end
            local charts=(sourceMap and from.map==sourceMap and to.map==targetMap) or (not sourceMap and from.map==to.map)
            local exact=I==dst[1] and J==dst[2] and (X-dst[4])^2+(Y-dst[5])^2<=.2^2
            local chain
            if not exact and pinTarget and leg.pinPads then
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
                if i==src[1] and j==src[2] and (x-src[4])^2+(y-src[5])^2<=.2^2 then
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
            if not(finite(px) and finite(py) and finite(z) and finite(world) and world==w and (px-x)^2+(py-y)^2<.02^2 and abs(z-expectedZ)<=2) then return end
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
            return {waypoints=p,cumulativeYards=c,yards=d,navVersion=api.NavVersion(),roadAware=false,targetIndex=1,questSurveyPhase=bandana and "northshire-bandana" or gelkis and "gelkis-shard" or nil,
                questSurveySide=gelkis and r.side or nil}
        end
        end
    end
end


function api.WalkPath(_,from,to,callback,onWork,pinTarget)
    local leg=surveyedLeg(from,to,false,pinTarget);if leg then callback(leg);return function()end end
    local D,sx,sy,witness=startCell(from)
    local tx,ty=transform(D,to,false)
    if not(sx and tx) then return nil,"offmesh" end
    local h=factionHazards(D.world)
    if not approachSafe(D,h,from,sx,sy) or not approachSafe(D,h,to,tx,ty) then return nil,"hostile_settlement" end
    if cutSeparated(D,sx,sy,tx,ty) then return nil,"hostile_settlement" end
    local ok,contours=exactConnection(D,sx,sy,tx,ty)
    if not ok then return nil,"unreachable" end
    return beginPath(D,sx,sy,tx,ty,from,{to},callback,nil,onWork,contours,nil,witness)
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
            and component(D,sx,sy)==r[3] and component(D,tx,ty)==r[3] then return true end
    end
    return false
end

local function solveReversePin(D,from,to,sx,sy,tx,ty,callback,onWork)
    local stopped,job=false,nil
    job=beginPath(D,tx,ty,sx,sy,to,{from},function(path,why)
        if stopped then return end
        if not path then
            -- This proved orientation is a preference only. If its search
            -- now exhausts a budget, preserve the normal caller's attempt.
            if why=="budget" then job=beginPath(D,sx,sy,tx,ty,from,{to},callback,nil,onWork)
            else callback(nil,why) end
            return
        end
        local n=#path.waypoints
        local points,costs={},{}
        local function copy()
            if stopped then return end
            if onWork then onWork() end
            for _=1,64 do
                if n<1 then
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
    end,nil,onWork)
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
            if finite(u) and finite(v) and finite(U) and finite(V)
                and ((forward and exact(x,y,u,v) and exact(X,Y,U,V))
                or (reverse and exact(x,y,U,V) and exact(X,Y,u,v))) then return true end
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

local function walkGatewayPath(owner,from,to,callback,onWork,coastObjective)
    if not coastObjective then
        local leg=surveyedLeg(from,to,false,true);if leg then callback(leg);return function()end end
    end
    local D=data(from)
    local db=AT.NQTDB and AT.NQTDB.MapPinDryLinks
    local domain=D and db and db[D.world]
    local _,build=call(GetBuildInfo)
    local worldProof=domain and type(domain.charts)=="table" and from and to and domain.build==build
        and D.navigationBuild==tonumber(build) and D.cells==67 and D.endpointFlags2
    local domainOK=worldProof and domain.charts[from.map] and domain.charts[to.map]
    local scopedDomainRow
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
            if (not sameUnlisted or type(scope)=="table" and scope[1]==from.map and scope[3]=="same-chart-witness")
                and matchesPinWitness(r,D,from,to,side) then
                scopedDomainRow=r
                domainOK=true
                break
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
    if not (domainOK or allowReverse or allowRelay or same or shortcut) then return api.WalkPath(owner,from,to,callback,onWork,true) end
    local saved=verified[from]
    local _,sx,sy=startCell(from)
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
    if shortcut then
        local contours=nativePinContour(D,sx,sy,tx,ty,from,to,shortcut,shortcutRow,shortcutBack,shortcutEndcap)
        if contours then return beginPath(D,sx,sy,tx,ty,from,{to},callback,nil,onWork,contours) end
    end
    if allowReverse and reverseWitness(D,from,to,sx,sy,tx,ty,build) then
        local h=factionHazards(D.world)
        if not approachSafe(D,h,from,sx,sy) or not approachSafe(D,h,to,tx,ty)
            or cutSeparated(D,sx,sy,tx,ty) then return nil,"hostile_settlement" end
        return solveReversePin(D,from,to,sx,sy,tx,ty,callback,onWork)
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
    local function edge(src,dst,A,B,X,Y,raw,reverse)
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
        graph[src][#graph[src]+1]={dst,A,B,X,Y,path}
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
        local matchesPinScope=r[11]==nil or matchesPinWitness(r,D,from,to,side)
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
            edge(g[1],g[2],x,y,X,Y,r[5],false)
            edge(g[2],g[1],X,Y,x,y,r[5],true)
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
    local cancelled,sub,section=false,nil,1
    local points,cumulative={},{}
    local distance=0
    local hint=mapCandidates(from,to)
    local function append(p,cost)
        if #points>0 and cost<=cumulative[#cumulative]+.00001 then return end
        points[#points+1]=p
        cumulative[#cumulative+1]=cost
    end
    local function fail(reason)
        if not cancelled then callback(nil,reason) end
    end
    local function nextSection()
        if cancelled then return end
        local r=chain[section]
        local x,y=r and r[2] or tx,r and r[3] or ty
        if cutSeparated(D,sx,sy,x,y) then fail("hostile_settlement");return end
        sub=beginPath(D,sx,sy,x,y,from,{to},function(path,why)
            if cancelled then return end
            if not path then fail(why);return end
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
                        local out
                        for _,m in ipairs(hint) do
                            out=projectOut(D.world,v[1],v[2],m)
                            if out then break end
                        end
                        if not out then fail("projection");return end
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


function api.WalkPinnedPath(owner,from,to,callback,onWork)
    return walkGatewayPath(owner,from,to,callback,onWork)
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
                callback(candidate)
            else callback(route) end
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
            if not preferLocalSingleton(route) then callback(route,why) end
        end,goals,onWork,nil,nil,witness)
    end
    local function collect()
        if stopped then return end
        if onWork then onWork() end
        for _=1,12 do
            i=i+1
            local target=targets[i]
            if not target then
                if #goals==0 then callback(nil,projectable and "unreachable" or hostileTarget and "hostile_settlement" or "offmesh");return end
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
    local _,build=call(GetBuildInfo)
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
    local _,build=call(GetBuildInfo)
    if not (build=="71037" or build=="71139") then return end
    if call(IsInInstance)==true or call(IsSwimming)==true
        or call(IsFlying)==true or call(UnitOnTaxi,"player")==true then return end
    return D
end
function AT.GetBundledWalkingAPI(origin,snapshot,goal,pinTarget)
    local D=eligible(origin)
    -- Layered targets remain invalid. An exact measured origin may use
    -- its dedicated connector only while the current floor is proved.
    if D and transform(D,origin,not snapshot,true) then return api end
    if D and goal and surveyedLeg(origin,goal,true,pinTarget) then return api end
    if D and snapshot then
        local _,_,witness=q1Origin(D,origin,true,true)
        if witness and witness[8]=="measured-floor" then return api end
    end
end
-- A rejected coarse origin can still have a small set of independently
-- witnessed walks. Compare only these exact targets, never unsigned joins.
function AT.GetBundledSignedObjectiveAlternative(origin,targets)
    if #targets<2 or #targets>4 then return end
    local _,build=call(GetBuildInfo)
    if (issecretvalue and issecretvalue(build)) or build~="71139" or not eligible(origin) then return end
    local _,_,z=call(UnitPosition,"player")
    if not finite(z) then return end
    local best,index
    for i,target in ipairs(targets) do
        if target.map==origin.map then
            local path=surveyedLeg(origin,target,false,false,true)
            if path and (not best or path.yards<best.yards) then best,index=path,i end
        end
    end
    if best then
        best.targetIndex=index
        best.signedAlternative={side=playerSide(),map=origin.map,x=origin.x,y=origin.y,z=z}
        return best,targets[index]
    end
end

function AT.IsBundledSignedObjectiveAlternativeCurrent(path,from)
    local witness=path.signedAlternative
    local _,build=call(GetBuildInfo)
    local indoors,instance=call(IsIndoors),call(IsInInstance)
    if (issecretvalue and (issecretvalue(build) or issecretvalue(indoors) or issecretvalue(instance)))
        or build~="71139" or indoors~=false or instance~=false or not eligible(from)
        or playerSide()~=witness.side or from.map~=witness.map then return false end
    if from.x==witness.x and from.y==witness.y then
        local _,_,z=call(UnitPosition,"player")
        return finite(z) and abs(z-witness.z)<=2
    end
    return true
end

-- A 2D click on a known stacked/transit-only cell cannot prove the
-- requested floor. The native arrival watcher must not infer it from XY.
function AT.IsBundledWaypointEndpointLayered(point)
    local _,build=call(GetBuildInfo)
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
    local _,build=call(GetBuildInfo)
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


