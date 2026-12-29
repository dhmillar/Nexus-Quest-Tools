-- SPDX-License-Identifier: GPL-3.0-or-later
-- Independent NQT layered route search. All links are reciprocal dry source
-- landings; live position, floor, quest ownership and faction are read-only.
local _,AT=...
local floor,sqrt,abs,min=math.floor,math.sqrt,math.abs,math.min
local TILE,N=1600/3,67
local dx,dy={1,-1,0,0,1,1,-1,-1},{0,0,1,-1,1,-1,1,-1}
local opp={2,1,4,3,8,7,6,5}
local digit={}
do local a="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/" for i=1,#a do digit[a:byte(i)]=i-1 end end
local function num(s,p,n) local r=0 for i=p,p+n-1 do local d=digit[s:byte(i)];if not d then return end;r=r*64+d end;return r end
local function clean(v) return not issecretvalue or not issecretvalue(v) end
local function finite(v) return clean(v) and type(v)=="number" and v==v and abs(v)<math.huge end
local function call(f,...) if type(f)=="function" then local ok,a,b,c,d=pcall(f,...);if ok and clean(a) and clean(b) and clean(c) and clean(d) then return a,b,c,d end end end
local function pointOK(p) return clean(p) and type(p)=="table" and finite(p.map) and finite(p.x) and finite(p.y) and p.x>=0 and p.x<=1 and p.y>=0 and p.y<=1 and (p.x~=0 or p.y~=0) end
local function has(m,d) return floor(m/2^(d-1))%2==1 end
local function project(p)
    if not pointOK(p) or not CreateVector2D or not C_Map then return end
    local w,v=call(C_Map.GetWorldPosFromMapPos,p.map,CreateVector2D(p.x,p.y))
    local x,y=call(v and v.GetXY,v)
    if finite(w) and finite(x) and finite(y) then return w,x,y end
end
local function inverse(w,x,y,map)
    local id,v=call(C_Map and C_Map.GetMapPosFromWorldPos,w,CreateVector2D(x,y),map)
    if id~=map then return end
    local u,t=call(v and v.GetXY,v)
    local p={map=id,x=u,y=t}
    local W,X,Y=project(p)
    if W==w and (X-x)^2+(Y-y)^2<=1 then return p end
end
-- Layered chains can cross an intervening outdoor zone that is outside
-- both endpoint charts. Trust only the client's native chart choice, with
-- ordinary zone/continent metadata and an independent same-world round trip.
local function ordinaryRouteChart(id)
    local info=call(C_Map and C_Map.GetMapInfo,id)
    return clean(info) and type(info)=="table" and clean(info.mapType)
        and (info.mapType==2 or info.mapType==3) and clean(info.mapID)
        and (info.mapID==nil or info.mapID==id) or false
end
local function nativeRouteChart(w,x,y)
    local id,v=call(C_Map and C_Map.GetMapPosFromWorldPos,w,CreateVector2D(x,y))
    if not finite(id) or id<=0 or id~=floor(id) then return end
    if not ordinaryRouteChart(id) then return end
    local u,t=call(v and v.GetXY,v)
    local W,X,Y=project({map=id,x=u,y=t})
    if W~=w or (X-x)^2+(Y-y)^2>1 then return end
    return inverse(w,x,y,id)
end
local function worldOK()
    local v,b=call(GetBuildInfo)
    return v=="1.60.1" and (tonumber(b)==71542 or tonumber(b)==71619)
end
local function sample()
    if not worldOK() or call(IsInInstance)~=false or call(AT.GetWalkingTravelSuspension)~=nil
        or call(UnitIsDeadOrGhost,"player")~=false or call(IsFalling)~=false
        or call(IsSwimming)~=false or call(IsFlying)~=false or call(UnitOnTaxi,"player")~=false or call(UnitInVehicle,"player")~=false then return end
    local side=call(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" then return end
    local bodyReader=UnitPosition
    local x,y,z,w=call(bodyReader,"player")
    if not(finite(x) and finite(y) and (w==0 or w==1)) then return end
    -- Stock UnitPosition may return a zero placeholder for elevation. Never
    -- use zero (or missing/protected Z) as evidence for a physical floor.
    if not finite(z) or z==0 then z=nil end
    local D=AT.NQTCaveWorlds and AT.NQTCaveWorlds[w]
    local maps=C_Map
    local best=maps and maps.GetBestMapForUnit
    local ok,raw=pcall(best,"player")
    if not ok or not clean(raw) then return end
    if raw==nil then
        -- Do not conflate a missing native chart with a denied or secret
        -- read. Only the former can witness a bounded private cave hold.
        return nil,nil,nil,nil,nil,nil,nil,nil,nil,
            {maps=maps,best=best,body=bodyReader,position=maps.GetPlayerMapPosition,
                x=x,y=y,z=z,world=w}
    end
    local map=raw
    for _=1,5 do
        if not finite(map) then return end
        local info=call(C_Map.GetMapInfo,map)
        if not info then return end
        if info.mapType==3 then break end
        if info.mapType~=4 and info.mapType~=5 then return end
        map=info.parentMapID
    end
    if not D or not finite(map) then return end
    if AT.GetCaveWorldReaders then D.baseReader,D.edgePolicy=call(AT.GetCaveWorldReaders,w) end
    if not D.baseReader or not D.edgePolicy then return end
    local info=call(C_Map.GetMapInfo,map)
    if not info or info.mapType~=3 then return end
    local origin=inverse(w,x,y,map)
    if not origin then return end
    local readOK,native=pcall(C_Map.GetPlayerMapPosition,raw,"player")
    if not readOK or not clean(native) then native=nil end
    local u,v=call(native and native.GetXY,native)
    local W,X,Y=project({map=raw,x=u,y=v})
    if finite(W) and (W~=w or (X-x)^2+(Y-y)^2>1) then return end
    local positiveXY=readOK and finite(W) and W==w and finite(X) and finite(Y)
        and (X-x)^2+(Y-y)^2<=.20^2
    return D,x,y,z,w,side,raw,map,origin,nil,positiveXY
end
-- Sparse group offsets address a cell directly without decoding a
-- complete 100KB+ tile. Only the requested cell's surfaces are unpacked.
-- A bounded ring avoids all-world table allocation or an LRU scan.
local cellCache,ring,ringPos={}, {},0
local function tileCell(D,k,c)
    local s,idx=D.tiles[k],D.index and D.index[k]
    if not s or not idx then return end
    local key=D.world*100000000+k*5000+c
    local old=cellCache[key]
    if old and old.source==s then return old.rows end
    local p=num(idx,floor(c/32)*4+1,4)
    if not p or p==0 then return end
    local r={}
    while p<=#s do
        local C=num(s,p,3)
        if not C or C>c then break end
        local f,n=num(s,p+6,1),num(s,p+11,1)
        if not n then return end
        if C<c then p=p+12+2*n+(has(f,4) and 2 or 0)
        else
            local l,z,m,a=num(s,p+3,1),num(s,p+4,2),num(s,p+7,2),num(s,p+9,2)
            local extra={};p=p+12
            for _=1,n do local d,L=num(s,p,1),num(s,p+1,1);if not d or not L then return end;extra[#extra+1]={d%8+1,L,d>=8};p=p+2 end
            local ox,oy=.5,.5
            if has(f,4) then ox,oy=(num(s,p,1)+.5)/64,(num(s,p+1,1)+.5)/64;p=p+2 end
            r[#r+1]={layer=l,z=z-2048,mask=m,advisory=a,extra=extra,cave=has(f,1),blocked=has(f,2) or has(f,3),ox=ox,oy=oy,overlay=true}
        end
    end
    if #r==0 then r=nil end
    ringPos=ringPos%8192+1
    local prior=ring[ringPos]
    if prior then cellCache[prior]=nil end
    ring[ringPos]=key;cellCache[key]={rows=r,source=s}
    return r
end
local function indices(D,x,y) return floor((x/TILE-D.tx)*N),floor((y/TILE-D.ty)*N) end
local function pos(D,i,j,r) return (D.tx+(i+r.ox)/N)*TILE,(D.ty+(j+r.oy)/N)*TILE end
-- The factory returns new read/edge closures on ordinary samples.
-- Sign their immutable source tables, not those ephemeral closures.
local function terrainSources(D)
    local atlas=AT.NQTDB
    local worlds=atlas and atlas.Current71542Worlds
    return AT.GetCaveWorldReaders,atlas,worlds and worlds[D.world],atlas and atlas.FactionSettlementHazards
end
local baseCache,baseRing,baseRingPos={}, {},0
local baseFactory,baseAtlas,baseWorlds
local function baseEpoch(D)
    local factory,atlas,world=terrainSources(D)
    if factory~=baseFactory or atlas~=baseAtlas or not baseWorlds then
        baseCache,baseRing,baseRingPos={}, {},0
        baseFactory,baseAtlas,baseWorlds=factory,atlas,{}
    end
    local previous=baseWorlds[D.world]
    if previous and previous.value~=world then
        baseCache,baseRing,baseRingPos={}, {},0
    end
    if not previous or previous.value~=world then baseWorlds[D.world]={value=world} end
end
local function rows(D,i,j)
    if i<0 or j<0 or i>=D.nx*N or j>=D.ny*N then return end
    local c=(i%N)*N+j%N
    local k=floor(i/N)*D.ny+floor(j/N)+1
    local t=tileCell(D,k,c)
    if t then return t end
    -- A base-cell receipt may not survive a genuinely replaced reader
    -- or source table. Stable fresh closures still reuse cached cells.
    baseEpoch(D)
    local key=D.world*100000000+k*5000+c
    local old=baseCache[key]
    if old~=nil then return old or nil end
    local m,z
    if D.baseReader then m,z=D.baseReader(i,j) else m,z=call(AT.ReadNQTCaveBaseNode,D.world,i,j) end
    local r=m and finite(z) and {{layer=0,z=z,mask=m,advisory=0,extra={},ox=.5,oy=.5}} or nil
    baseRingPos=baseRingPos%8192+1
    local prior=baseRing[baseRingPos]
    if prior then baseCache[prior]=nil end
    baseRing[baseRingPos]=key;baseCache[key]=r or false
    return r
end
-- Zephras' strict ordinary walking graph intentionally omits these 98
-- independently signed layered cells. The separate sparse mask supplies
-- only a negative native-pin ambiguity witness; it cannot select a
-- floor, construct a route, or add an edge to either graph.
local zephrasStackedCell,zephrasStackedCurrent=(function()
    local SOURCE_SHA="7a50126f8157ef7af9870ef6ab30a1250570cd033c7a9763b7c45e003f6dfd65"
    local RAW_SHA="96b784a50b248102b7be3c154a091b2dade4c527908dd86bc717b84d472e45f6"
    local WORLD,MAP,TX,TY,NX,NY,COUNT=2991,2521,2,0,7,6,98
    local data=AT.NQTZephrasStackedArrival
    local atlas=AT.NQTDB
    local function field(t,k)
        if clean(t) and type(t)=="table" then
            local v=rawget(t,k)
            if clean(v) then return v end
        end
    end
    local graph=field(atlas,"Zephras71542")
    local index=field(atlas,"ZephrasTransit71542")
    local function meta(t)
        return field(t,"world")==WORLD and field(t,"navigationBuild")==71542 and field(t,"cells")==N
            and field(t,"tx")==TX and field(t,"ty")==TY and field(t,"nx")==NX and field(t,"ny")==NY
    end
    local function maskMeta()
        return meta(data) and field(data,"map")==MAP and field(data,"build")==71619
            and field(data,"sourceSHA")==SOURCE_SHA and field(data,"rawSourceSHA")==RAW_SHA
            and field(data,"count")==COUNT
    end
    local function strings(rows)
        if not clean(rows) or type(rows)~="table" then return end
        local out,n={},0
        for k,v in pairs(rows) do
            if not finite(k) or k~=floor(k) or k<1 or k>NX*NY or not clean(v) or type(v)~="string" then return end
            out[k]=v;n=n+1
        end
        if n==25 then return out end
    end
    local tiles,components=field(graph,"tiles"),field(index,"components")
    local tileReceipt,componentReceipt
    if meta(graph) and field(graph,"codec")=="nq1" and field(graph,"endpointFlags2")==true
        and meta(index) and field(index,"sourceSHA")==SOURCE_SHA then
        tileReceipt,componentReceipt=strings(tiles),strings(components)
    end
    local rows=field(data,"rows")
    local cells,ranges,rowCount,seen={}, {},0,0
    local built=maskMeta() and clean(rows) and type(rows)=="table" and tileReceipt and componentReceipt
    if built then
        for i,line in pairs(rows) do
            if not finite(i) or i~=floor(i) or i<0 or i>=NX*N or not clean(line) or type(line)~="table"
                or #line<2 or #line%2~=0 then built=false;break end
            local v={source=line,n=#line,values={}}
            local n=0
            for k,x in pairs(line) do
                if not finite(k) or k~=floor(k) or k<1 or k>#line or not finite(x)
                    or x~=floor(x) or x<0 or x>=NY*N then built=false;break end
                v.values[k]=x;n=n+1
            end
            if not built or n~=#line then built=false;break end
            local previous=-1
            for k=1,#line,2 do
                local lo,hi=v.values[k],v.values[k+1]
                if not lo or not hi or lo>hi or lo<=previous then built=false;break end
                for j=lo,hi do cells[i*NY*N+j]=true;seen=seen+1 end
                previous=hi
            end
            if not built then break end
            ranges[i]=v;rowCount=rowCount+1
        end
        built=built and seen==COUNT
    end
    local function sameStrings(rows,receipt)
        if not receipt or not clean(rows) or type(rows)~="table" then return false end
        local n=0
        for k,v in pairs(rows) do
            if not finite(k) or not clean(v) or receipt[k]~=v then return false end
            n=n+1
        end
        return n==25
    end
    local function current()
        local version,build=call(GetBuildInfo)
        -- Mask evidence was source-checked for the exact current 71619
        -- client. Legacy island behavior remains unchanged.
        if not built or version~="1.60.1" or tonumber(build)~=71619
            or AT.NQTZephrasStackedArrival~=data or field(data,"rows")~=rows or not maskMeta()
            or AT.NQTDB~=atlas or field(atlas,"Zephras71542")~=graph
            or field(atlas,"ZephrasTransit71542")~=index or not meta(graph) or not meta(index)
            or field(graph,"codec")~="nq1" or field(graph,"endpointFlags2")~=true
            or field(index,"sourceSHA")~=SOURCE_SHA or field(graph,"tiles")~=tiles
            or field(index,"components")~=components or not sameStrings(tiles,tileReceipt)
            or not sameStrings(components,componentReceipt) then return false end
        local count=0
        for i,line in pairs(rows) do
            if not finite(i) or not clean(line) or type(line)~="table" then return false end
            local r=ranges[i]
            if not r or line~=r.source or #line~=r.n then return false end
            local n=0
            for k,v in pairs(line) do
                if not finite(k) or not finite(v) or r.values[k]~=v then return false end
                n=n+1
            end
            if n~=r.n then return false end
            count=count+1
        end
        return count==rowCount
    end
    local function read(x,y)
        if not built or not finite(x) or not finite(y) then return false end
        local i,j=floor((x/TILE-TX)*N),floor((y/TILE-TY)*N)
        if i<0 or j<0 or i>=NX*N or j>=NY*N or not cells[i*NY*N+j] then return false end
        return current()
    end
    return read,current
end)()
-- A native 2D pin in a currently represented stacked source cell
-- cannot select a physical floor. This is a negative arrival veto only:
-- it does not resolve a destination, approve a path or clear a marker.
-- Inspect the pinned overlay's distinct traversable floors, so a
-- transiently missing Z or a stale ordinary distance cannot erase a
-- user's ambiguous native pin. A sole traversable dry deck remains
-- eligible for the established independent arrival checks.
function AT.IsCurrentLayeredWaypointArrivalAmbiguous(point)
    if not worldOK() or not pointOK(point) then return false end
    local maps,read=C_Map,AT.GetNativeUserWaypoint
    if not maps or type(read)~="function" then return false end
    local get,forward,infoReader=maps.GetUserWaypoint,maps.GetWorldPosFromMapPos,maps.GetMapInfo
    local best,playerPosition,body=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,UnitPosition
    local raw=call(read)
    if not pointOK(raw) then return false end
    local info=call(infoReader,point.map)
    if type(info)~="table" or not clean(info.mapType) or info.mapType~=3
        or not clean(info.mapID) or info.mapID~=nil and info.mapID~=point.map then return false end
    local w,x,y=project(point)
    local parent=clean(info.parentMapID) and info.parentMapID
    local knownWorld=point.map==2521 and parent==947 and 2991 or parent==1414 and 1 or parent==1415 and 0
    local exact=raw.map==point.map and raw.x==point.x and raw.y==point.y
    if not exact then
        -- Only a native world/continent overview pin may have a distinct
        -- positively resolved zone coordinate. A different placement on
        -- the very same native zone is never the same owner, even if
        -- the two world projections are less than one yard apart.
        if raw.map==point.map then return false end
        local overview=call(infoReader,raw.map)
        if type(overview)~="table" or not clean(overview.mapType)
            or (overview.mapType~=1 and overview.mapType~=2)
            or not clean(overview.mapID) or overview.mapID~=nil and overview.mapID~=raw.map then return false end
        local W,X,Y=project(raw)
        if not finite(w) or W~=w or (x-X)^2+(y-Y)^2>1 then return false end
    end
    local epoch=AT.GetSignedOverviewPinEpoch
    local owner,revision=call(epoch)
    local zephrasWitness=false
    local function current()
        if C_Map~=maps or AT.GetNativeUserWaypoint~=read or maps.GetUserWaypoint~=get
            or maps.GetWorldPosFromMapPos~=forward or maps.GetMapInfo~=infoReader
            or maps.GetBestMapForUnit~=best or maps.GetPlayerMapPosition~=playerPosition
            or UnitPosition~=body or AT.GetSignedOverviewPinEpoch~=epoch or not worldOK()
            or zephrasWitness and not zephrasStackedCurrent() then return false end
        local pin=call(read)
        local O,R=call(epoch)
        return pointOK(pin) and pin.map==raw.map and pin.x==raw.x and pin.y==raw.y
            and O==owner and R==revision
    end
    local function sourceFloors(W,X,Y)
        -- A positively typed chart/world contradiction cannot select a
        -- coincidental cell from another source world. Zephras has only
        -- the independently certified negative sparse mask, not a new
        -- layered destination or any actual walking geometry.
        if finite(knownWorld) and W~=knownWorld then return false end
        if point.map==2521 then
            if knownWorld==2991 and W==2991 and zephrasStackedCell(X,Y) then zephrasWitness=true;return true end
            return false
        end
        if W==2991 then return false end
        local D=finite(W) and AT.NQTCaveWorlds and AT.NQTCaveWorlds[W]
        if not D or D.world~=W or D.cells~=N or not finite(X) or not finite(Y) then return false end
        local i,j=indices(D,X,Y)
        if i<0 or j<0 or i>=D.nx*N or j>=D.ny*N then return false end
        local c=(i%N)*N+j%N
        local k=floor(i/N)*D.ny+floor(j/N)+1
        local rr=tileCell(D,k,c)
        -- Two distinct traversable source layers AND heights. Mere
        -- same-floor duplicates or blocked-only competing records do
        -- not justify withholding a genuine unique dry arrival.
        local count,sole=0,nil
        for a,r in ipairs(rr or {}) do
            if not r.blocked and finite(r.layer) and finite(r.z) then
                count=count+1;sole=r
                for b=a+1,#rr do
                    local t=rr[b]
                    if not t.blocked and finite(t.layer) and finite(t.z) and r.layer~=t.layer and r.z~=t.z then return true end
                end
            end
        end
        if count==1 and sole.layer>0 and not sole.cave then return false,sole,D,i,j end
        return false
    end
    -- A sole raised dry deck is not ambiguous. Preserve its established
    -- arrival only when the actual current physical height and source
    -- cell agree; an unknown/protected/zero Z cannot prove the deck.
    -- Return a separate negative, never a positive route/arrival permit.
    local function heightVeto(r,D,i,j,W,X,Y)
        if not r then return false end
        local proved=false
        if type(body)=="function" and call(best,"player")==point.map then
            local ok,A,B,Z,V=pcall(body,"player")
            local q=call(playerPosition,point.map,"player")
            local u,v=call(q and q.GetXY,q)
            if ok and finite(A) and finite(B) and finite(Z) and Z~=0 and finite(V) and V==W
                and finite(u) and finite(v) and abs(Z-r.z)<=3 and (A-X)^2+(B-Y)^2<=8^2 then
                local m,n=indices(D,A,B)
                local U,T,J=project({map=point.map,x=u,y=v})
                if m==i and n==j and (U==W and (T-A)^2+(J-B)^2<=1
                    or U==nil and abs(u-point.x)<=1e-7 and abs(v-point.y)<=1e-7 and (A-X)^2+(B-Y)^2<=1) then
                    proved=true
                end
            end
        end
        -- A provider/placement change during an admitted raised-floor
        -- check is an unproved arrival, not an excuse to accept stale XY.
        return not proved or not current()
    end
    local function ambiguityVeto()
        if current() then return true,false end
        -- Do not assert an old floor after its native receipt changed,
        -- but withhold this arrival pulse until the new owner stabilizes.
        return false,true
    end
    local ambiguous,raised,D,i,j=sourceFloors(w,x,y)
    if ambiguous then return ambiguityVeto() end
    if raised then return false,heightVeto(raised,D,i,j,w,x,y) end
    -- During a native forward-transform gap, an actual public body at
    -- the exact same native XY on its positively typed zone/continent
    -- may negatively witness the stack. Never project a different pin
    -- using only a coincident chart or an unavailable body world.
    if not exact or call(best,"player")~=point.map or not clean(info.parentMapID) then return false end
    local expected=knownWorld
    if not finite(expected) then return false end
    if expected~=2991 then
        local pinfo=call(infoReader,parent)
        if type(pinfo)~="table" or not clean(pinfo.mapType) or pinfo.mapType~=2
            or not clean(pinfo.mapID) or pinfo.mapID~=nil and pinfo.mapID~=parent then return false end
    elseif point.map~=2521 or parent~=947 then return false end
    local q=call(playerPosition,point.map,"player")
    local u,v=call(q and q.GetXY,q)
    if not finite(u) or not finite(v) or abs(u-point.x)>1e-7 or abs(v-point.y)>1e-7 then return false end
    if type(body)~="function" then return false end
    local ok,X,Y,_,W=pcall(body,"player")
    -- Altitude is deliberately unused; only readable horizontal
    -- coordinates and the native continent/world can veto arrival.
    if not ok or not finite(W) or W~=expected then return false end
    local layered,r,D,i,j=sourceFloors(W,X,Y)
    -- The coincident-body witness substitutes only for a projection
    -- gap. A positive but disagreeing projection cannot be overwritten
    -- by body coincidence to claim the source target's floor. Still
    -- withhold this arrival if the independent current body is on a
    -- known affected cell: a contradiction is not proof of clearance.
    if (layered or r) and finite(w) then return false,true end
    if layered then return ambiguityVeto() end
    if r then return false,heightVeto(r,D,i,j,W,X,Y) end
    return false
end
local function id(D,i,j,l) return (i*D.ny*N+j)*64+l end
local function node(D,i,j,l)
    for _,r in ipairs(rows(D,i,j) or {}) do if r.layer==l and not r.blocked then
        if not r.node then
            local x,y=pos(D,i,j,r)
            r.node={id=id(D,i,j,l),i=i,j=j,layer=l,x=x,y=y,z=r.z,r=r}
        end
        return r.node
    end end
end
local function edge(r,d,l)
    if l==0 and has(r.mask,d) then return true,has(r.advisory or 0,d) end
    for _,v in ipairs(r.extra) do if v[1]==d and v[2]==l then return true,v[3] end end
end
local function dist(a,b) return sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2) end
local previousPose
-- A continuity receipt belongs only to the native body/provider that
-- established it. Subsequent ambiguous samples may move along reciprocal
-- edges, but cannot renew the independent vertical/unique-floor witness.
local function poseProviderCurrent(p)
    local maps=C_Map
    return p and clean(maps) and type(maps)=="table" and rawequal(p.maps,maps)
        and rawequal(p.body,UnitPosition) and p.guid==call(UnitGUID,"player")
        and type(p.guid)=="string" and p.guid~=""
        and rawequal(p.character,AT.char) and rawequal(p.settings,AT.db) and rawequal(p.atlas,AT.NQTDB)
        and rawequal(p.reader,AT.GetCaveWorldReaders)
        and rawequal(p.best,maps.GetBestMapForUnit) and rawequal(p.position,maps.GetPlayerMapPosition)
        and rawequal(p.forward,maps.GetWorldPosFromMapPos) and rawequal(p.inverse,maps.GetMapPosFromWorldPos)
        and rawequal(p.info,maps.GetMapInfo) and p.raw==call(p.best,"player")
end
local function snap(D,x,y,z,scope)
    local i,j=indices(D,x,y)
    -- First ascertain the physical cell. With no trustworthy vertical
    -- datum, a cold start is permitted only on one represented surface.
    local here=rows(D,i,j) or {}
    if z==nil then
        if #here==1 then return node(D,i,j,here[1].layer) end
        local prev=previousPose
        if not prev or prev.D~=D or prev.scope~=scope or not finite(prev.at)
            or not finite(prev.provedAt) or not poseProviderCurrent(prev) then return end
        local now=call(GetTime)
        if not finite(now) or now<prev.at or now<prev.provedAt or now-prev.at>2
            or now-prev.provedAt>2 or (x-prev.x)^2+(y-prev.y)^2>14^2 then return end
        local a=prev.node
        if a.i==i and a.j==j then
            -- Same cell and no vertical evidence cannot prove a jump
            -- between overlapping floors; retain only same observed node.
            return node(D,i,j,a.layer)
        end
        local d
        for k=1,8 do if i-a.i==dx[k] and j-a.j==dy[k] then d=k;break end end
        if not d then return end
        local best
        for _,r in ipairs(here) do
            if not r.blocked and edge(a.r,d,r.layer) and edge(r,opp[d],a.layer) then
                if best then return end
                best=node(D,i,j,r.layer)
            end
        end
        return best
    end
    local best,score,other
    for I=i,i do for J=j,j do for _,r in ipairs(rows(D,I,J) or {}) do
        local X,Y=pos(D,I,J,r);local h=(X-x)^2+(Y-y)^2
        if h<=6^2 and abs(r.z-z)<=3 then
            local v=h+(r.z-z)^2
            if not score or v<score then other=score;score=v;best=node(D,I,J,r.layer)
            elseif not other or v<other then other=v end
        end
    end end end
    if best and (not other or other-score>0.25) then return best end
end
local function remember(D,x,y,z,scope,n,raw,guid)
    if not n then previousPose=nil;return end
    local now=call(GetTime)
    local i,j=indices(D,x,y)
    local prior=previousPose
    -- A direct readable height or a uniquely represented surface can
    -- establish a new observation. An overlapping cell with no height
    -- only carries the previous observation; its age must keep increasing.
    local provedAt
    if finite(z) or #(rows(D,i,j) or {})==1 then provedAt=now
    elseif prior and prior.D==D and prior.scope==scope and poseProviderCurrent(prior) then
        provedAt=prior.provedAt
    end
    local maps=C_Map
    if not clean(maps) or type(maps)~="table" or call(maps.GetBestMapForUnit,"player")~=raw
        or call(UnitGUID,"player")~=guid then previousPose=nil;return end
    previousPose={D=D,x=x,y=y,scope=scope,node=n,at=now,provedAt=provedAt,raw=raw,
        maps=maps,body=UnitPosition,guid=guid,character=AT.char,settings=AT.db,
        atlas=AT.NQTDB,reader=AT.GetCaveWorldReaders,best=maps.GetBestMapForUnit,
        position=maps.GetPlayerMapPosition,forward=maps.GetWorldPosFromMapPos,
        inverse=maps.GetMapPosFromWorldPos,info=maps.GetMapInfo}
end
-- A two-dimensional outdoor pin cannot select a lower coincident floor.
-- A unique cave surface can; a native interior chart can disambiguate a
-- unique traversable subterranean surface. Other ambiguity remains unknown.
local function goal(D,p,indoorChart,sourceZ,staticUnique)
    local w,x,y=project(p);if w~=D.world then return end
    local i,j=indices(D,x,y);local all=rows(D,i,j) or {}
    local cave,ground,possible,n=0,0,nil,0
    for _,r in ipairs(all) do
        n=n+1
        if r.cave then cave=cave+1 else ground=ground+1 end
        if not r.blocked and (not indoorChart or r.cave) and (not sourceZ or abs(r.z-sourceZ)<=3) then
            if possible then possible=false elseif possible==nil then possible=r end
        end
    end
    if staticUnique and not sourceZ and n~=1 then return nil,cave>0 end
    if cave>0 and not indoorChart and not sourceZ and n~=1 then return nil,true end
    if possible and type(possible)=="table" then
        return node(D,i,j,possible.layer),cave>0
    end
    return nil,cave>0 or indoorChart
end
-- Source-backed floor bindings are quest + current objective + exact
-- objective-coordinate scoped. New evidence can populate this table without
-- modifying the solver. This first record is a documented subterranean item:
-- Forever quest 10, item 8593/object 144053, Tanaris 56.0/71.2.
local floorBindings={
    [10]={map=1446,points={{.5596,.7124},{.56,.7116},{.56,.7121},{.56,.712}},items={[8593]=true},objectives={[380049]=true}},
    -- Rethban Gauntlet: exact 71619 quest 1699, singleton event 385494
    -- / AreaTrigger 482, unphased world 0 sphere (radius 12). The source
    -- cell contains cave Z140 and unrelated outdoor Z222. Only a native
    -- unfinished objective and a unique dry cave node physically inside
    -- the sphere grant routing; no trigger completion is ever inferred.
    -- Data from Efficient Games (https://efficient.games), CC BY 4.0, filtered exact quest/objective IDs.
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/quests.enUS.json
    -- Quest export SHA-256 9dd84094ea7ad4b9d9e1ab779e3b4811ce177de8e8ce80f1652b0bf6a928df9b.
    -- https://wago.tools/db2/AreaTrigger/csv?build=1.60.1.71619
    -- exact CSV SHA-256 c42305d819d250a0003159458f458c17f0720ae1561194fdc1283d7e530f8a8e.
    [1699]={map=1433,trigger={id=482,objective=385494,world=0,cave=true,
        x=-8932.7802734375,y=-1986.4000244141,z=139.9049987793,radius=12}},
    -- The Missing Diplomat (Sentry Point): singleton event 385516 /
    -- trigger 1667, current world 1 unphased radius 9 sphere on the
    -- lower exterior deck. The same XY has source Z18, Z29 and Z53.
    -- Only the lower deck lies inside the physical event sphere.
    -- Same exact attributed current quest and AreaTrigger exports.
    [1265]={map=1445,trigger={id=1667,objective=385516,world=1,cave=false,
        x=-3464.7099609375,y=-4120.9301757812,z=17.0986995697,radius=9}},
    -- Gol'dir (#503): current 71619 two-objective Horde quest, item
    -- 3704/380595 and unphased world-0 AreaTrigger 178/385481. The
    -- native event XY cell has three stacked surfaces; its upper
    -- represented stand is outside the existing radius-minus-one
    -- margin, but the unique adjacent signed dry stand is inside.
    -- The stored center is an actual terrain node, not a guessed path.
    -- Current exact quest/trigger exports as above; faction and the
    -- inn's upper-floor location also documented by the Forever record:
    -- https://www.wowhead.com/forever/quest=503/goldir
    -- https://questing.wiki/wow-forever/quests/503/
    [503]={map=1416,trigger={id=178,objective=385481,world=0,cave=false,
        x=683.77099609375,y=-912.14398193359,z=174.5,radius=5,
        completedItem={id=3704,objective=380595},side="Horde",
        anchor={i=2096,j=823,layer=0,z=172,x=684.7636815920396,y=-914.6144278606964}}},
    -- The Algaz Gauntlet (#455): the exact current native final event
    -- is an unphased world-0 AreaTrigger sphere 175/385480. The marker
    -- cell has two dry floors Z44 and Z60. Only the former matches the
    -- documented event's exact Z46.0143 within the existing 3-yard
    -- explicit-height selection rule. Both kill objectives must be
    -- positively completed; their other native markers are unchanged.
    -- Exact current quest and AreaTrigger exports above; Alliance:
    -- https://questing.wiki/wow-forever/quests/455/
    [455]={map=1437,trigger={id=175,objective=385480,world=0,cave=false,
        x=-4086.3601074219,y=-2610.9499511719,z=46.01430130005,radius=20,
        completedKills={{id=2103,objective=380271,count=8},{id=2102,objective=380272,count=6}},
        side="Alliance",heightTolerance=3}},
    -- The Affray (#1719), current 71619 Warrior / both factions:
    -- exact final event 385495 / unphased AreaTrigger 522, radius 4.
    -- The native marker cell's ordinary dry node is outside the event
    -- sphere, but its signed reciprocal diagonal to the next dry node
    -- passes well inside. Publish that existing edge only in the exact
    -- still-unfinished event phase; never infer quest credit.
    -- Current attributed quest/AreaTrigger exports above; class/side:
    -- https://questing.wiki/wow-forever/quests/1719/
    -- captured class page SHA-256 9759943b2dbd2ca10fe137b7fd1982445250a19107b80b1b529bcd2d244a9777.
    [1719]={map=1413,trigger={id=522,objective=385495,world=1,cave=false,
        x=-1679.3000488281,y=-4328.9599609375,z=2.58591008186,radius=4,
        completedKills={{id=6238,objective=381588,count=1}},side="Both",
        terminalEdge={class="WARRIOR",classID=1,direction=8,
            a={i=1397,j=595,layer=0,z=4,x=-1675.6218905472642,y=-4326.36815920398},
            b={i=1396,j=594,layer=0,z=4,x=-1683.5820895522395,y=-4334.328358208956}}}},

    -- Seal of Ascension (#4743): exact 71619 native singleton item
    -- 12324/objective 383672, source Emberstrife NPC 10321. Current
    -- player-recorded NPC observation and objective gain are separate
    -- coordinate receipts inside Emberstrife's Den. The source terrain
    -- has a unique cave layer below coincident mountain surfaces.
    -- These are NOT generated destinations, spawn or drop claims.
    -- Data from Efficient Games (https://efficient.games), CC BY 4.0:
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/creatures.json
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/objectives.json
    -- https://www.wowhead.com/forever/quest=4743/seal-of-ascension
    -- https://www.wowhead.com/forever/quest=6570/emberstrife
    [4743]={map=1445,points={{.5693,.8733},{.5714,.8698}},items={[12324]=true},
        currentSingle={12324,383672},currentOnly=true,nativeSingleton=true},
    -- Exact 71619 Uldaman exterior excavation cave receipts. Current
    -- pinned object details and loot windows identify each chest and
    -- its item; independent objective gain records agree at native XY.
    -- These are observed loot-window positions, not inferred spawns.
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/loot.json
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/object_details.enUS.json
    [709]={map=1418,points={{.3925,.1855}},items={[4631]=true},currentSingle={4631,380371},currentOnly=true,strictSingleton=true,
        stockSingleton={side="Both",title="Solution to Doom",itemName="Tablet of Ryun'eh"}},
    [1360]={map=1418,points={{.3556,.2344}},items={[8027]=true},currentSingle={8027,381404},currentOnly=true,strictSingleton=true,
        stockSingleton={side="Alliance",title="Reclaimed Treasures",itemName="Krom Stoutarm's Treasure"}},
    -- Jarl Needs Eyes (#1206): the exact current quest-bound Darkmist
    -- Lurker 4377 and Silkspinner 4379 loot windows for item 5884,
    -- objective gain and NPC observations agree at 32.94,22.66.
    -- Darkmist Lurkers are found in Darkmist Cavern. This precise cell
    -- has Z54 and Z59 surface layers and exactly one dry Z39 cave layer.
    -- Outside spider locations and unrelated marker positions retain
    -- ordinary policy. This source is not a new destination or a drop
    -- rate estimate. Data from Efficient Games (CC BY 4.0):
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/loot.json
    -- https://github.com/JIVESCORP/eg-link-output-wowf/blob/d342e7acbd9e20495b244eaaf2feb331f4a72f53/data/wowf/1.60.1.71619/objectives.json
    -- https://warcraft.wiki.gg/wiki/Darkmist_Lurker
    [1206]={map=1445,points={{.3294,.2266}},items={[5884]=true},currentSingle={5884,381381},currentOnly=true,
        stockSingleton={side="Both",title="Jarl Needs Eyes",itemName="Unpopped Darkmist Eye"},
        countedSingleton={count=40,world=1,anchor={i=1252,j=799,layer=1,z=39}}},
    -- Current Forever observations locate Goldtooth inside Fargodeep Mine;
    -- the current source has two surfaces at this location, only one cave.
    -- Exact 71619 quest packets: Goldtooth item 981/objective
    -- 380146 and Supervisor Fizsprocket item 4819/objective 380482.
    -- Their existing coordinate receipts are unchanged.
    [87]={map=1429,points={{.4171,.7803}},items={[981]=true},currentSingle={981,380146},
        stockSingleton={side="Alliance",title="Goldtooth",itemName="Bernice's Necklace"}},
    [765]={map=1412,points={{.6033,.5009},{.6061,.4983},{.6066,.4986},{.608,.4974},{.6082,.4969},{.6097,.4951}},items={[4819]=true},currentSingle={4819,380482},
        stockSingleton={side="Horde",title="Supervisor Fizsprocket",itemName="Fizsprocket's Clipboard"}},
    -- All three referenced pages are inside the Venture Co. Mine. This
    -- area witness selects a unique cave floor only, never the lowest floor.
    -- Legacy broad mine receipt is retained for 71542 only. The exact
    -- 71619 quest packet has new objective IDs and three individual
    -- pages. Public Forever observations independently give their
    -- rounded positions; the graph may choose only a unique cave layer
    -- inside the relevant small native marker box.
    -- https://www.wowhead.com/forever/quest=98424/fizsprockets-notes
    -- https://www.magicgameworld.com/wow-forever-fizsprockets-notes-three-page-locations-mulgore/
    -- https://everlookdb.com/quest/98424/fizsprockets-notes
    [98424]={map=1412,area={.578,.470,.635,.545},items={[281035]=true,[281036]=true,[281037]=true},objectives={[673494]=true,[673496]=true,[673497]=true},
        currentBoxes={{281035,477614,.5855,.4725,.5865,.4735},
            {281036,477615,.6165,.4725,.6175,.4735},
            {281037,477616,.5895,.4635,.5905,.4645}},
        stockMulti={title="Fizsprocket's Notes",races={[2]="Horde",[5]="Horde",[6]="Horde",[8]="Horde",[96]="Horde"},
            names={"Shredder Operation Instructions","Barrens Operations Best Practices",'One "Gerenzo", of Stonetalon'}}},
    -- Current 71619 native quest rows identify the three distinct relic
    -- objectives. Public in-game observations locate their containers
    -- inside Stormrage Barrow Den. Boxes only identify the matching
    -- native objective's floor; they are NOT generated destinations.
    -- https://foreverdb.net/quest/98404-the-great-windborne-cat-spirit
    -- https://foreverdb.net/quest/98396-the-great-cat-spirit
    -- https://foreverquestlog.com/objects/672821/
    -- https://foreverquestlog.com/objects/673094/
    -- https://warcrafthub.com/forever/quest/98404-the-great-windborne-cat-spirit
    [98342]={map=1450,relics={{280502,477441,.7235,.6575,.7245,.6615},{280679,477497,.7515,.6715,.7535,.6735},{280680,477498,.7435,.6535,.7445,.6545}},
        stockMulti={title="The Great Cat Spirit",class="DRUID",races={[6]="Horde"},
            names={"Relic of the Fang","Relic of the Claw","Relic of the Silent Shadow"}}},
    [98396]={map=1450,relics={{280502,477548,.7235,.6575,.7245,.6615},{280679,477549,.7515,.6715,.7535,.6735},{280680,477550,.7435,.6535,.7445,.6545}},
        stockMulti={title="The Great Cat Spirit",class="DRUID",races={[4]="Alliance"},
            names={"Relic of the Fang","Relic of the Claw","Relic of the Silent Shadow"}}},
    [98404]={map=1450,relics={{280502,477555,.7235,.6575,.7245,.6615},{280679,477556,.7515,.6715,.7535,.6735},{280680,477557,.7435,.6535,.7445,.6545}},
        stockMulti={title="The Great Windborne Cat Spirit",class="DRUID",races={[95]="Alliance",[96]="Horde"},
            names={"Relic of the Fang","Relic of the Claw","Relic of the Silent Shadow"}}}
}
local function exactReceiptPoint(r,p)
    if not r or p.map~=r.map then return false end
    for _,v in ipairs(r.points or {}) do
        if abs(p.x-v[1])<=.00015 and abs(p.y-v[2])<=.00015 then return true end
    end
    return false
end
local function strictInteriorReceipt(p)
    return pointOK(p) and clean(p.evidence) and p.evidence=="native-interior-objective"
        and finite(p.nativeChart) and p.nativeChart==p.map and finite(p.nativeX) and p.nativeX==p.x
        and finite(p.nativeY) and p.nativeY==p.y
end
local function floorReceiptPoint(r,p)
    if not r or not pointOK(p) then return end
    if p.map==r.map then return p end
    -- Only the actual native interior reader signs the raw chart
    -- coordinate. Walk the native chart ancestry, then require the
    -- existing sub-yard physical round trip into the documented zone.
    if not strictInteriorReceipt(p) then return end
    local id=p.map
    local matched=false
    for _=1,5 do
        local info=call(C_Map and C_Map.GetMapInfo,id)
        if type(info)~="table" or not clean(info.mapType) or not clean(info.mapID)
            or info.mapID~=nil and info.mapID~=id then return end
        if id==r.map then matched=info.mapType==3;break end
        if info.mapType~=4 and info.mapType~=5 or not finite(info.parentMapID)
            or info.parentMapID==id then return end
        id=info.parentMapID
    end
    if not matched then return end
    local w,x,y=project(p)
    if not finite(w) then return end
    local q=inverse(w,x,y,r.map)
    if q then q.evidence=p.evidence;return q end
end
-- The mixed Algaz quest can also have ordinary kill markers inside
-- the event sphere. Only the positively completed, exact kill rows
-- grant the special event-floor scope. All other phases remain under
-- the pre-existing native walking policy.
local function completedEventKills(t,list)
    if not t or not t.completedKills or not clean(list) or type(list)~="table" then return false end
    local expected=#t.completedKills+1
    if #list~=expected then return false end
    for k in pairs(list) do
        if not clean(k) or type(k)~="number" or k%1~=0 or k<1 or k>expected then return false end
    end
    local side=call(UnitFactionGroup,"player")
    if not clean(side) or (side~=t.side and not (t.terminalEdge and t.side=="Both"
        and (side=="Alliance" or side=="Horde"))) then return false end
    if t.terminalEdge then
        local _,class,classID=call(UnitClass,"player")
        if not clean(class) or class~=t.terminalEdge.class or not finite(classID)
            or classID~=t.terminalEdge.classID then return false end
    end
    for index,identity in ipairs(t.completedKills) do
        local prior=list[index]
        if not clean(prior) or type(prior)~="table" then return false end
        local done,kind,have,need=rawget(prior,"finished"),rawget(prior,"type"),
            rawget(prior,"numFulfilled"),rawget(prior,"numRequired")
        if not (clean(done) and clean(kind) and clean(have) and clean(need)
            and done==true and kind=="monster" and have==identity.count and need==identity.count) then return false end
        for _,field in ipairs({"objectiveID","objectiveId","objectiveType","typeID","typeId",
            "creatureID","creatureId","monsterID","monsterId","objectID","objectId"}) do
            local v=rawget(prior,field)
            local value=(field=="objectiveID" or field=="objectiveId") and identity.objective
                or (field=="objectiveType" or field=="typeID" or field=="typeId") and 0 or identity.id
            if not clean(v) or v~=nil and v~=value then return false end
        end
    end
    return true
end
local function currentCaveObjectiveScope(quest,source,p)
    local r=floorBindings[quest]
    if not r or not (r.currentBoxes or r.relics or r.currentSingle or r.trigger) then return false end
    if not pointOK(p) or source=="turn-in" or source=="nearby-turn-in"
        or source=="guide" or source=="waypoint"
        or call(AT.IsQuestTurnInNavigation,quest)==true then return false end
    local version,build=call(GetBuildInfo)
    if version~="1.60.1" or tonumber(build)~=71619 then return false end
    -- Every native objective in these multi-item quests has its own
    -- marker box. A raw, signed interior marker also needs its exact
    -- native parent/receipt; a generic "cave" chart name cannot authorize
    -- the wrong parent, a completed objective, or an unrelated item.
    if r.trigger and (r.trigger.completedItem or r.trigger.completedKills) then
        -- Mixed quests also have legitimate native item or kill
        -- objectives. Scope the special event-floor rule only to the
        -- actual signed event sphere; their other native markers keep
        -- the normal route policy while the event is incomplete.
        local q=floorReceiptPoint(r,p)
        local t=r.trigger
        if not q then return false end
        if t.completedKills and not completedEventKills(t,call(C_QuestLog and C_QuestLog.GetQuestObjectives,quest)) then return false end
        local w,x,y=project(q)
        if t.terminalEdge then
            -- The terminal crossing belongs to this exact native zone
            -- marker, not a different objective somewhere in its area.
            return p.map==r.map and p.evidence=="native-objective"
                and call(C_Map and C_Map.GetBestMapForUnit,"player")==r.map
                and w==t.world and (x-t.x)^2+(y-t.y)^2<=.05^2
        end
        return w==t.world and (x-t.x)^2+(y-t.y)^2<=t.radius^2
    end
    if r.currentOnly then
        -- A new exact singleton floor receipt authorizes only its own
        -- native observed points, even on a signed interior chart.
        -- Unrelated native targets retain the ordinary route policy.
        local q=floorReceiptPoint(r,p)
        return q and exactReceiptPoint(r,q) or false
    end
    if r.trigger or strictInteriorReceipt(p) then return true end
    if r.currentBoxes or r.relics then return p.map==r.map end
    return exactReceiptPoint(r,p)
end
-- These two starter quests have no class-specific requirement in
-- their exact current packets. Still require ordinary positive class
-- identity and reject any contradictory native class-catalog result.
-- The optional-ID fallback additionally needs exact English title,
-- current held log identity and the documented faction. Explicit-ID
-- routes retain the existing behavior and locale support.
local function starterStockCaption(witness,item)
    local text=rawget(item,"text")
    if not clean(text) or type(text)~="string" then return false end
    text=text:match("^%s*(.-)%s*$")
    -- Stock captions can place their ordinary count before or after the
    -- exact English item name. Do not accept substring matches or a
    -- different item merely because the count is also one.
    local name=witness.itemName
    return text==name or text==("0/1 "..name) or text==(name..": 0/1")
        or text==(name.." (0/1)") or text==(name.." 0/1")
end
local function starterStockIdentity(r,quest,Q)
    local witness=r.stockSingleton
    if not witness or not Q then return false end
    local locale=call(GetLocale)
    if locale~="enUS" and locale~="enGB" then return false end
    if call(UnitFactionGroup,"player")~=witness.side or call(Q.GetTitleForQuestID,quest)~=witness.title then return false end
    local index=call(Q.GetLogIndexForQuestID,quest)
    local info=finite(index) and index>0 and call(Q.GetInfo,index)
    if not clean(info) or type(info)~="table" then return false end
    local logID=rawget(info,"questID")
    if not finite(logID) or logID~=quest then return false end
    local title,header,finished=rawget(info,"title"),rawget(info,"isHeader"),rawget(info,"isComplete")
    if not clean(title) or not clean(header) or not clean(finished)
        or title~=nil and title~=witness.title or header==true or finished==true or finished==1 or finished==-1
        or call(Q.IsFailed,quest)==true or call(Q.IsQuestDisabledForSession,quest)==true then return false end
    local _,class,id=call(UnitClass,"player")
    if type(class)~="string" or class=="" or not finite(id) or id<=0 or id%1~=0 then return false end
    if C_CreatureInfo and type(C_CreatureInfo.GetClassInfo)=="function" then
        local row=call(C_CreatureInfo.GetClassInfo,id)
        if not clean(row) or type(row)~="table" or not clean(rawget(row,"classFile"))
            or not finite(rawget(row,"classID")) or row.classFile~=class or row.classID~=id then return false end
    elseif type(GetClassInfo)=="function" then
        local _,token,number=call(GetClassInfo,id)
        if token~=class or number~=id then return false end
    else return false end
    return true
end
-- Current three-item quest packets independently identify each native
-- storage slot, item caption, objective ID and existing marker box.
-- Only the exact selected stock row can authorize its own unique floor.
local function multiStockIdentity(r,quest,Q,bindings,match,list)
    local witness=r.stockMulti
    if not witness or not clean(list) or #list~=3 then return false end
    for k in pairs(list) do if not clean(k) or type(k)~="number" or k%1~=0 or k<1 or k>3 then return false end end
    local _,raceToken,race=call(UnitRace,"player")
    local side=finite(race) and witness.races[race]
    if not side or type(raceToken)~="string" or raceToken=="" then return false end
    local raceInfo=call(C_CreatureInfo and C_CreatureInfo.GetRaceInfo,race)
    if not clean(raceInfo) or type(raceInfo)~="table" or not clean(rawget(raceInfo,"clientFileString"))
        or not finite(rawget(raceInfo,"raceID")) or raceInfo.clientFileString~=raceToken or raceInfo.raceID~=race then return false end
    if not starterStockIdentity({stockSingleton={side=side,title=witness.title}},quest,Q) then return false end
    local _,class=call(UnitClass,"player")
    if witness.class and class~=witness.class then return false end
    local matched=false
    for i,item in ipairs(list) do
        local expected=bindings[i]
        if not expected or not clean(item) or type(item)~="table" then return false end
        local finished,kind,have,need=rawget(item,"finished"),rawget(item,"type"),rawget(item,"numFulfilled"),rawget(item,"numRequired")
        if not (clean(finished) and clean(kind) and clean(have) and clean(need)
            and type(finished)=="boolean" and kind=="item" and need==1 and have==(finished and 1 or 0)) then return false end
        local name=witness.names[i]
        local caption=rawget(item,"text")
        if not clean(caption) or type(caption)~="string" then return false end
        caption=caption:match("^%s*(.-)%s*$")
        local count=finished and "1/1" or "0/1"
        if caption~=name and caption~=count.." "..name and caption~=name..": "..count
            and caption~=name.." ("..count..")" and caption~=name.." "..count then return false end
        for _,field in ipairs({"objectiveID","objectiveId","objectiveType","typeID","typeId","itemID","itemId","objectID","objectId"}) do
            local v=rawget(item,field)
            local value=(field=="objectiveID" or field=="objectiveId") and expected[2]
                or (field=="objectiveType" or field=="typeID" or field=="typeId") and 1 or expected[1]
            if not clean(v) or v~=nil and v~=value then return false end
        end
        if expected==match then
            if finished then return false end
            matched=true
        end
    end
    return matched
end
local function boundCave(quest,source,p)
    local r=floorBindings[quest]
    if not r or source=="turn-in" or source=="nearby-turn-in" or source=="guide" or source=="waypoint" or call(AT.IsQuestTurnInNavigation,quest)==true then return false end
    if r.trigger or r.currentOnly then
        local version,build=call(GetBuildInfo)
        if version~="1.60.1" or tonumber(build)~=71619 then return false end
    end
    if p.map~=r.map then
        local version,build=call(GetBuildInfo)
        if version~="1.60.1" or tonumber(build)~=71619 or not (r.currentBoxes or r.relics or r.currentSingle or r.trigger) then return false end
        p=floorReceiptPoint(r,p)
        if not p then return false end
    end
    local Q=C_QuestLog
    if call(Q and Q.IsOnQuest,quest)~=true then return false end
    local list=call(Q.GetQuestObjectives,quest)
    if not clean(list) or type(list)~="table" or #list==0 then return false end
    if r.trigger then
        local t=r.trigger
        if not clean(p.evidence) or (p.evidence~="native-objective" and p.evidence~="native-child-objective"
            and p.evidence~="native-interior-objective" and p.evidence~="native-parent-objective") then return false end
        local w,x,y=project(p)
        if w~=t.world or (x-t.x)^2+(y-t.y)^2>t.radius^2 then return false end
        if t.terminalEdge then
            if p.map~=r.map or p.evidence~="native-objective" or (x-t.x)^2+(y-t.y)^2>.05^2
                or call(C_Map and C_Map.GetBestMapForUnit,"player")~=r.map
                or call(Q.ReadyForTurnIn,quest)~=false or call(Q.IsComplete,quest)~=false
                or call(Q.IsFailed,quest)~=false or call(Q.IsQuestDisabledForSession,quest)~=false
                or call(AT.IsQuestTurnInNavigation,quest)~=false
                or call(AT.IsCompletedNativeQuestObjectivePoint,quest,p.map,p.x,p.y)~=false
                or (source~="selected" and source~="nearby" and source~="hud" and source~="order" and source~="watched") then return false end
            local id,kind=call(AT.GetWalkingNavigationID)
            local map,u,v=call(Q.GetNextWaypoint,quest)
            local U,V=call(Q.GetNextWaypointForMap,quest,r.map)
            if id~=quest or kind~=source or map~=r.map or u~=p.x or v~=p.y or U~=p.x or V~=p.y then return false end
        end
        -- The exact singleton or source-documented mixed layout is
        -- required. Stock IDs and objectiveType are optional, but if
        -- present must agree. Never infer the event from another
        -- objective, a credit or catalog pin.
        local expected=t.completedItem and 2 or t.completedKills and (#t.completedKills+1) or 1
        if #list~=expected then return false end
        for k in pairs(list) do
            if not clean(k) or type(k)~="number" or k%1~=0 or k<1 or k>expected then return false end
        end
        if t.completedItem then
            local side=call(UnitFactionGroup,"player")
            if not clean(side) or side~=t.side then return false end
            local prior=list[1]
            if not clean(prior) or type(prior)~="table" then return false end
            local done,kind,have,need=rawget(prior,"finished"),rawget(prior,"type"),
                rawget(prior,"numFulfilled"),rawget(prior,"numRequired")
            if not (clean(done) and clean(kind) and clean(have) and clean(need)
                and done==true and kind=="item" and have==1 and need==1) then return false end
            for _,field in ipairs({"objectiveID","objectiveId","objectiveType","typeID","typeId",
                "itemID","itemId","objectID","objectId"}) do
                local v=rawget(prior,field)
                local value=(field=="objectiveID" or field=="objectiveId") and t.completedItem.objective
                    or (field=="objectiveType" or field=="typeID" or field=="typeId") and 1 or t.completedItem.id
                if not clean(v) or v~=nil and v~=value then return false end
            end
        end
        if t.completedKills and not completedEventKills(t,list) then return false end
        local item=list[expected]
        if not clean(item) or type(item)~="table" then return false end
        local finished,kind,have,need=rawget(item,"finished"),rawget(item,"type"),
            rawget(item,"numFulfilled"),rawget(item,"numRequired")
        if not (clean(finished) and clean(kind) and clean(have) and clean(need)
            and finished==false and (kind=="event" or kind=="areaTrigger") and have==0 and need==1) then return false end
        for _,field in ipairs({"objectiveID","objectiveId","objectiveType","typeID","typeId",
            "areaTriggerID","areaTriggerId","objectID","objectId"}) do
            local v=rawget(item,field)
            local expected=(field=="objectiveID" or field=="objectiveId") and t.objective
                or (field=="objectiveType" or field=="typeID" or field=="typeId") and 10 or t.id
            if not clean(v) or v~=nil and v~=expected then return false end
        end
        return true
    end
    local bindings=r.relics
    if r.currentBoxes then
        local version,build=call(GetBuildInfo)
        if version~="1.60.1" or (tonumber(build)~=71619 and tonumber(build)~=71542) then return false end
        if tonumber(build)==71619 then bindings=r.currentBoxes end
    end
    local single
    if r.currentSingle then
        local version,build=call(GetBuildInfo)
        if version=="1.60.1" and tonumber(build)==71619 then
            if not exactReceiptPoint(r,p) then return false end
            single=r.currentSingle
        end
    end
    if bindings or single then
        local version,build=call(GetBuildInfo)
        if version~="1.60.1" or tonumber(build)~=71619
            or not clean(p.evidence) or (p.evidence~="native-objective" and p.evidence~="native-child-objective"
                and p.evidence~="native-interior-objective" and p.evidence~="native-parent-objective") then return false end
        local match=single
        if bindings then
            for _,a in ipairs(bindings) do
                if p.x>=a[3] and p.y>=a[4] and p.x<=a[5] and p.y<=a[6] then
                    if match then return false end
                    match=a
                end
            end
        end
        if not match then return false end
        -- Preserve original explicit-ID support. Only when the receipt's
        -- own ordered native row omits both standard IDs do we require
        -- the complete exact three-row stock identity.
        if bindings and r.stockMulti then
            for i,a in ipairs(bindings) do
                if a==match then
                    local item=rawget(list,i)
                    if clean(item) and type(item)=="table" then
                        local id,oid=rawget(item,"itemID"),rawget(item,"objectiveID")
                        if clean(id) and clean(oid) and id==nil and oid==nil then
                            return multiStockIdentity(r,quest,Q,bindings,match,list)
                        end
                    end
                end
            end
        end
        -- A repeated collection objective is not a one-item starter.
        -- This exact 40-eye singleton accepts partial native progress,
        -- only the observed source point, and exact held stock identity.
        if single and r.countedSingleton then
            if #list~=1 then return false end
            for k in pairs(list) do if not clean(k) or k~=1 then return false end end
            local item=list[1]
            if not clean(item) or type(item)~="table" then return false end
            local side=call(UnitFactionGroup,"player")
            if side~="Alliance" and side~="Horde" then return false end
            local witness=r.stockSingleton
            if not starterStockIdentity({stockSingleton={side=side,title=witness.title}},quest,Q) then return false end
            local done,kind,have,need,text=rawget(item,"finished"),rawget(item,"type"),
                rawget(item,"numFulfilled"),rawget(item,"numRequired"),rawget(item,"text")
            if not clean(done) or not clean(kind) or done~=false or kind~="item" or not finite(have) or have%1~=0 or have<0
                or not finite(need) or need~=r.countedSingleton.count or have>=need
                or not clean(text) or type(text)~="string" then return false end
            text=text:match("^%s*(.-)%s*$")
            local name,count=witness.itemName,tostring(have).."/"..tostring(need)
            if text~=name and text~=count.." "..name and text~=name..": "..count
                and text~=name.." ("..count..")" and text~=name.." "..count then return false end
            for _,field in ipairs({"objectiveID","objectiveId","objectiveType","typeID","typeId",
                "itemID","itemId","objectID","objectId"}) do
                local value=(field=="objectiveID" or field=="objectiveId") and match[2]
                    or (field=="objectiveType" or field=="typeID" or field=="typeId") and 1 or match[1]
                local v=rawget(item,field)
                if not clean(v) or v~=nil and v~=value then return false end
            end
            return true
        end
        local stockShape
        -- New source receipts require exact ordinary held identity for
        -- both explicit-ID and stock singleton observations. Never let
        -- a contradictory title, side or caption sign the lower floor.
        if single and r.strictSingleton then
            if not clean(list) or #list~=1 or not clean(list[1]) or type(list[1])~="table" then return false end
            local identity=r
            if r.stockSingleton.side=="Both" then
                local side=call(UnitFactionGroup,"player")
                if side~="Alliance" and side~="Horde" then return false end
                identity={stockSingleton={side=side,title=r.stockSingleton.title}}
            end
            if not starterStockIdentity(identity,quest,Q) or not starterStockCaption(r.stockSingleton,list[1]) then return false end
            stockShape=true
        elseif single and r.stockSingleton and clean(list) and #list==1 and clean(list[1]) and type(list[1])=="table" then
            local a,b=rawget(list[1],"itemID"),rawget(list[1],"objectiveID")
            stockShape=clean(a) and clean(b) and a==nil and b==nil
            if stockShape and (not starterStockIdentity(r,quest,Q)
                or not starterStockCaption(r.stockSingleton,list[1])) then return false end
        end
        if single and (r.nativeSingleton or stockShape) then
            -- Native QuestObjectiveInfo may omit both ID fields. Only
            -- this exact current, source-identified singleton quest,
            -- actual observed marker and complete native shape can
            -- authorize the floor when those optional IDs are absent.
            if not clean(list) or #list~=1 then return false end
            for k in pairs(list) do if not clean(k) or k~=1 then return false end end
            local item=list[1]
            if not clean(item) or type(item)~="table" then return false end
            local done,kind,have,need=rawget(item,"finished"),rawget(item,"type"),
                rawget(item,"numFulfilled"),rawget(item,"numRequired")
            if not (clean(done) and clean(kind) and clean(have) and clean(need)
                and done==false and kind=="item" and have==0 and need==1) then return false end
            for _,field in ipairs({"objectiveID","objectiveId","objectiveType","typeID","typeId",
                "itemID","itemId","objectID","objectId"}) do
                local v=rawget(item,field)
                local value=(field=="objectiveID" or field=="objectiveId") and match[2]
                    or (field=="objectiveType" or field=="typeID" or field=="typeId") and 1 or match[1]
                if not clean(v) or v~=nil and v~=value then return false end
            end
            return true
        end
        -- Bind each target to its OWN unfinished objective. A different
        -- pending relic cannot authorize the previous completed marker.
        local pending,seen=false,false
        for _,item in ipairs(list) do
            if not clean(item) or type(item)~="table" then return false end
            local finished,kind,itemID,objectiveID,have,need=rawget(item,"finished"),rawget(item,"type"),
                rawget(item,"itemID"),rawget(item,"objectiveID"),rawget(item,"numFulfilled"),rawget(item,"numRequired")
            if not (clean(finished) and clean(kind) and clean(itemID) and clean(objectiveID) and clean(have) and clean(need)) then return false end
            if itemID==match[1] or objectiveID==match[2] then
                if seen then return false end
                seen=true
                if itemID~=nil and itemID~=match[1] or objectiveID~=nil and objectiveID~=match[2]
                    or kind~="item" or finished~=false or have~=0 or need~=1 then return false end
                pending=true
            end
        end
        return pending
    end
    local pending
    for _,item in ipairs(list) do
        if not clean(item) or type(item)~="table" then return false end
        local finished,kind,itemID,objectiveID,have,need=rawget(item,"finished"),rawget(item,"type"),rawget(item,"itemID"),rawget(item,"objectiveID"),rawget(item,"numFulfilled"),rawget(item,"numRequired")
        if clean(finished) and clean(kind) and clean(itemID) and clean(objectiveID)
            and finished==false and kind=="item" and (r.items[itemID] or r.objectives and r.objectives[objectiveID])
            and finite(have) and finite(need) and have<need then pending=true end
    end
    if not pending then return false end
    if r.area and p.x>=r.area[1] and p.y>=r.area[2] and p.x<=r.area[3] and p.y<=r.area[4] then return true end
    for _,v in ipairs(r.points or {}) do if abs(p.x-v[1])<=.00015 and abs(p.y-v[2])<=.00015 then return true end end
    return false
end
local active,done,failed,approachReceipt,approachProspect
local markerGap={}
local function retireActiveGeneric()
    if active and active.generic then active.cancelled=true;active=nil end
end
local function stampTerrain(ctx)
    ctx.terrainFactory,ctx.terrainAtlas,ctx.terrainBase,ctx.terrainHazards=terrainSources(ctx.D)
    ctx.terrainTiles,ctx.terrainIndex=ctx.D.tiles,ctx.D.index
    -- Native pose providers are part of the private chart-gap receipt.
    -- Ordinary active geometry keeps its existing projection revalidation.
    ctx.chartReader,ctx.positionReader,ctx.bodyReader=C_Map and C_Map.GetBestMapForUnit,
        C_Map and C_Map.GetPlayerMapPosition,UnitPosition
    local Q=C_QuestLog
    ctx.questObjectiveReader,ctx.questHeldReader=Q and Q.GetQuestObjectives,Q and Q.IsOnQuest
    ctx.questTurnReader,ctx.questCompletedReader=AT.IsQuestTurnInNavigation,AT.IsCompletedNativeQuestObjectivePoint
    ctx.transitReader=AT.GetIntegratedTransitGoal
end
-- Cached provider phase only. Never inspect native body, layer or owner
-- as a side effect of a route diagnostic.
function AT.GetRouteDiagnosticCaveState()
    local ctx=done or active or failed
    return done and (active and "published+pending" or done.cached and "published" or "solved") or active and "pending" or failed and "failed" or "none",
        ctx and ctx.quest,ctx and ctx.markerGapActive==true
end

local function terrainCurrent(ctx)
    local factory,atlas,base,hazards=terrainSources(ctx.D)
    return ctx.terrainFactory==factory and ctx.terrainAtlas==atlas and ctx.terrainBase==base
        and ctx.terrainHazards==hazards and AT.NQTCaveWorlds and AT.NQTCaveWorlds[ctx.world]==ctx.D
        and ctx.terrainTiles==ctx.D.tiles and ctx.terrainIndex==ctx.D.index
end
local function same(a,b) return a and b and a.D==b.D and a.quest==b.quest and a.source==b.source and a.side==b.side and a.world==b.world and a.map==b.map and a.key==b.key and a.character==b.character and a.settings==b.settings
    and a.guid==b.guid and a.maps==b.maps and a.log==b.log and a.stock==b.stock and a.nav==b.nav
    and a.terrainFactory==b.terrainFactory and a.terrainAtlas==b.terrainAtlas and a.terrainBase==b.terrainBase
    and a.terrainHazards==b.terrainHazards and a.terrainTiles==b.terrainTiles and a.terrainIndex==b.terrainIndex end
local function owns(ctx)
    local q,s=call(AT.GetWalkingNavigationID)
    return not ctx.cancelled and terrainCurrent(ctx) and q==ctx.quest and s==ctx.source and worldOK() and AT.char==ctx.character and AT.db==ctx.settings
        and type(ctx.guid)=="string" and ctx.guid~="" and ctx.guid==call(UnitGUID,"player") and ctx.maps==C_Map and ctx.log==C_QuestLog and ctx.stock==C_SuperTrack
        and ctx.nav==AT.GetWalkingNavigationID and call(UnitFactionGroup,"player")==ctx.side
        and call(IsInInstance)==false and call(AT.GetWalkingTravelSuspension)==nil
end
-- Prove the exact two existing signed dry vertices and their reciprocal
-- non-advisory source edge. The edge itself, not either endpoint or an
-- interpolated new target, physically intersects the authored event.
local function terminalEventEdge(D,quest,source,p)
    local r=floorBindings[quest]
    local t=r and r.trigger
    local e=t and t.terminalEdge
    if not e or not D or D.world~=t.world or not currentCaveObjectiveScope(quest,source,p)
        or not boundCave(quest,source,p) then return end
    local base,policy=D.baseReader,D.edgePolicy
    local function exact(spec)
        local all=rows(D,spec.i,spec.j)
        if not all or #all~=1 then return end
        local n=node(D,spec.i,spec.j,spec.layer)
        local mask,h=call(base,spec.i,spec.j)
        if n and not n.r.cave and not n.r.blocked and not n.r.overlay
            and finite(mask) and mask>0 and finite(h) and h==spec.z
            and n.z==spec.z and abs(n.x-spec.x)<.000001 and abs(n.y-spec.y)<.000001 then return n,mask end
    end
    local a,am=exact(e.a);local b,bm=exact(e.b)
    local d=e.direction;local reverse=opp[d]
    if not a or not b or b.i-a.i~=dx[d] or b.j-a.j~=dy[d]
        or not has(am,d) or not has(bm,reverse) then return end
    local f,advisory=edge(a.r,d,b.layer)
    local g,back=edge(b.r,reverse,a.layer)
    if not f or not g or advisory or back
        or call(policy,a.x,a.y,b.x,b.y)~=true
        or call(policy,b.x,b.y,a.x,a.y)~=true then return end
    local X,Y,Z=b.x-a.x,b.y-a.y,b.z-a.z
    local length=X*X+Y*Y+Z*Z
    if length<=0 then return end
    local fraction=((t.x-a.x)*X+(t.y-a.y)*Y+(t.z-a.z)*Z)/length
    if fraction<=0 or fraction>=1 then return end
    if (a.x+fraction*X-t.x)^2+(a.y+fraction*Y-t.y)^2+(a.z+fraction*Z-t.z)^2>(t.radius-1)^2 then return end
    if not boundCave(quest,source,p) or not rawequal(D.baseReader,base) or not rawequal(D.edgePolicy,policy) then return end
    return a,b
end
local function terminalEventChain(ctx,a,b)
    local t=ctx and ctx.eventTerminal
    local path=ctx and ctx.nodes
    if not (t and path and #path>=2 and a and b and a.id==t.a and b.id==t.b) then return false end
    local first,last=path[#path-1],path[#path]
    if not t.appended then first,last=last,first end
    return first.id==a.id and last.id==b.id and first.x==a.x and first.y==a.y and first.z==a.z
        and last.x==b.x and last.y==b.y and last.z==b.z
end
local function terminalEventCurrent(ctx)
    if not ctx or ctx.cancelled or active~=ctx and done~=ctx then return false end
    local a,b=terminalEventEdge(ctx.D,ctx.quest,ctx.source,ctx.selected)
    return not ctx.cancelled and (active==ctx or done==ctx)
        and terminalEventChain(ctx,a,b)
end
local function targetCurrent(ctx)
    if not owns(ctx) or ctx.eventTerminal and ctx.nodes and not terminalEventCurrent(ctx) then return false end
    if ctx.transitKey then return call(AT.IsIntegratedTransitGoalCurrent,ctx.quest,ctx.source,ctx.selected,ctx.transitKey,ctx.transitJob)==true end
    -- A previously published mixed event-floor route must remain
    -- signed by that phase even when the current kill scope disappears.
    -- Otherwise an old renderer could mistake ordinary kill routing
    -- authority for permission to retain the old event floor.
    if ctx.eventKillScope then
        local trigger=floorBindings[ctx.quest] and floorBindings[ctx.quest].trigger
        if not completedEventKills(trigger,call(C_QuestLog and C_QuestLog.GetQuestObjectives,ctx.quest)) then return false end
    end
    local trigger=floorBindings[ctx.quest] and floorBindings[ctx.quest].trigger
    if not (trigger and trigger.terminalEdge and not ctx.eventTerminal)
        and (ctx.eventKillBound or ctx.nativeItemBound or currentCaveObjectiveScope(ctx.quest,ctx.source,ctx.selected))
        and not boundCave(ctx.quest,ctx.source,ctx.selected) then return false end
    if ctx.generic then
        local _,transit=call(AT.GetIntegratedTransitGoal,ctx.quest,ctx.source)
        if transit then return false end
    end
    if ctx.snapshot then return ctx.markerGapActive and markerGap.current(ctx)==true or call(ctx.snapshot.current)==true end
    local id,list=call(AT.GetFocusedQuestRouteTargets,ctx.map)
    if id~=ctx.quest or type(list)~="table" then return false end
    for _,p in ipairs(list) do if pointOK(p) and p.map==ctx.selected.map and p.x==ctx.selected.x and p.y==ctx.selected.y then return true end end
    return false
end
local function push(h,e)
    local i=#h+1
    while i>1 do local p=floor(i/2);if h[p].f<=e.f then break end;h[i]=h[p];i=p end
    h[i]=e
end
local function pop(h)
    local a,e=h[1],table.remove(h)
    if #h==0 then return a end
    local i=1
    while i*2<=#h do local j=i*2;if h[j+1] and h[j+1].f<h[j].f then j=j+1 end;if h[j].f>=e.f then break end;h[i]=h[j];i=j end
    h[i]=e;return a
end
-- Bounded, source-backed dry stands (same outdoor chart). Candidate
-- order is geometric separation from the untouched native target, not
-- a guessed entrance/floor. A higher-rank stand can win only after the
-- solver exhaustively rules out every closer retained stand.
-- The source-audited connectivity index is a conservative supergraph:
-- it includes all real reciprocal edges, collapses layers and ignores
-- faction exclusions. Different positive labels exclude a walking
-- connection; equality never proves a path or selects a floor.
local coarseFactory=AT.GetNQTCaveConnectivityReader
local exactFactory=AT.GetNQTCaveLayerConnectivityReader
local sharedFactory=AT.GetNQTCaveConnectivityReaders
local function coarseConnectivityReader(D)
    local reader
    if type(sharedFactory)=="function" then
        if AT.GetNQTCaveConnectivityReaders~=sharedFactory then return end
        reader=call(sharedFactory,D.world)
    elseif type(coarseFactory)=="function" and AT.GetNQTCaveConnectivityReader==coarseFactory then
        reader=call(coarseFactory,D.world)
    end
    if type(reader)=="function" then return reader end
end
local function componentAt(reader,i,j,layer)
    if not reader then return end
    local id=call(reader,i,j,layer)
    if finite(id) and id>0 and id==floor(id) then return id end
end
local function component(reader,n)
    if n then return componentAt(reader,n.i,n.j,n.layer) end
end
local function exactReceipt(r)
    if not r.layerAttempted then
        r.layerAttempted=true
        local reader=call(r.layerFactory)
        if type(reader)=="function" then
            r.layer, r.layerID=reader,component(reader,r.start)
        end
    end
    return r.layer,r.layerID
end
local function connectivityReceipt(D,start,prior)
    local coarse,factory
    if type(sharedFactory)=="function" then
        -- The shared proof owns both source label spaces. A denied or
        -- replaced guard cannot be bypassed with a separately acquired
        -- potentially incompatible or untrusted provider.
        if AT.GetNQTCaveConnectivityReaders==sharedFactory then
            coarse,factory=call(sharedFactory,D.world)
        end
        if type(coarse)~="function" then coarse,factory=nil,nil end
    else
        coarse=coarseConnectivityReader(D)
        if type(exactFactory)=="function" and AT.GetNQTCaveLayerConnectivityReader==exactFactory then
            factory=function()return call(exactFactory,D.world)end
        end
    end
    local r={cell=coarse,cellID=component(coarse,start),layerFactory=factory,start=start}
    if prior then
        if prior.cellID and r.cellID~=prior.cellID then return end
        r.cellUsed=prior.cellUsed==true
        -- A previously excluded exact-layer candidate remains excluded
        -- only if the independently guarded exact source receipt can be
        -- reacquired in the SAME layer label space. Never compare a
        -- layer label to a coarse cell label after a cooperative yield.
        if prior.layerUsed then
            local reader,id=exactReceipt(r)
            if not reader or id~=prior.layerID then return end
            r.layerUsed=true
        end
    end
    return r
end
local function differentCell(r,i,j,layer)
    if not r then return false end
    local id=componentAt(r.cell,i,j,layer)
    if r.cellID and id and id~=r.cellID then r.cellUsed=true;return true end
    -- Only the coarse-equal/unknown pair needs a finer source proof.
    local reader,source=exactReceipt(r)
    local target=source and componentAt(reader,i,j,layer)
    if source and target and source~=target then r.layerUsed=true;return true end
    return false
end
local function separated(r,n)
    return n and differentCell(r,n.i,n.j,n.layer) or false
end
local function receiptCurrent(D,r)
    if not r or not (r.cellUsed or r.layerUsed) then return true end
    return connectivityReceipt(D,r.start,r)~=nil
end
local function scanGeneric(ctx)
    local D,p=ctx.D,ctx.original
    local w,x,y=project(p)
    if w~=D.world then return {} end
    local si,sj=indices(D,x-150,y-150);local ei,ej=indices(D,x+150,y+150)
    local near,count={},0
    local receipt=connectivityReceipt(D,ctx.start)
    -- Source receipt acquisition is separately bounded; do not consume
    -- the entire scan slice before its first candidate when the exact
    -- layer reader guard takes close to a millisecond.
    local scanStart=call(debugprofilestop)
    for i=si,ei do for j=sj,ej do
        local rr=rows(D,i,j)
        if rr and #rr==1 and not rr[1].blocked and not rr[1].cave then
            local r=rr[1];local X,Y=pos(D,i,j,r);local d=(X-x)^2+(Y-y)^2
            -- The nearest eight must not be consumed by cells already
            -- positively disconnected from this exact current start.
            -- Static superset equality does NOT prove reachability.
            if d<=150^2 and not differentCell(receipt,i,j,r.layer)
                and D.edgePolicy(X,Y,X,Y) and (#near<8 or d<near[#near].gap) then
                local q=inverse(w,X,Y,p.map)
                local n=q and node(D,i,j,r.layer)
                if n then
                    q.z,q.layer,q.approachOnly=r.z,r.layer,true
                    local at=#near+1
                    while at>1 and d<near[at-1].gap do near[at]=near[at-1];at=at-1 end
                    near[at]={node=n,point=q,approach=true,gap=d}
                    if #near>8 then near[9]=nil end
                end
            end
        end
        count=count+1
        local now=call(debugprofilestop)
        if count%24==0 or (now and scanStart and now-scanStart>=.65) then
            coroutine.yield()
            receipt=connectivityReceipt(D,ctx.start,receipt)
            if not receipt then ctx.indexProofLost=true;return {} end
            scanStart=call(debugprofilestop)
        end
    end end
    ctx.scanReceipt=receipt
    return near
end
local function solve(ctx)
    if ctx.generic then
        ctx.goals=scanGeneric(ctx)
        if #ctx.goals==0 then return nil,"approach_unavailable" end
    end
    local heap,best,parent,nodes,advisory={}, {},{},{},{}
    local start,D=ctx.start,ctx.D
    local receipt=connectivityReceipt(D,start)
    ctx.componentReceipt=receipt
    local goals,goalIDs={},{}
    for _,g in ipairs(ctx.goals) do
        if not separated(receipt,g.node) then goals[#goals+1]=g end
    end
    if #goals==0 then return nil,"unreachable" end
    local lx,ly,lz,hx,hy,hz
    for i,g in ipairs(goals) do
        local n=g.node
        if not goalIDs[n.id] then goalIDs[n.id]=g;g.rank=i end
        lx,ly,lz=lx and min(lx,n.x) or n.x,ly and min(ly,n.y) or n.y,lz and min(lz,n.z) or n.z
        hx,hy,hz=hx and math.max(hx,n.x) or n.x,hy and math.max(hy,n.y) or n.y,hz and math.max(hz,n.z) or n.z
    end
    local function h(v)
        if #goals<=8 then local d=math.huge;for _,g in ipairs(goals) do d=min(d,dist(v,g.node)) end;return d end
        -- An enclosing box is an admissible lower bound for every exact
        -- candidate and independent of candidate order or count.
        local x=math.max(0,lx-v.x,v.x-hx);local y=math.max(0,ly-v.y,v.y-hy);local z=math.max(0,lz-v.z,v.z-hz)
        return sqrt(x*x+y*y+z*z)
    end
    best[start.id]=0;nodes[start.id]=start;push(heap,{node=start,g=0,f=h(start)})
    local function reconstruct(a)
        local target=goalIDs[a.id]
        if ctx.generic then ctx.genericStand=target.point;ctx.approach=true
        else
            ctx.selected=target.point;ctx.approach=target.approach
            ctx.eventKillBound=target.eventKillBound
            ctx.eventKillScope=target.eventKillBound
            ctx.nativeItemBound=target.nativeItemBound
        end
        local reverse={};local k=a.id
        while k do reverse[#reverse+1]=nodes[k];k=parent[k] end
        local r={};local layered=false
        for i=#reverse,1,-1 do
            local raw=reverse[i];local v={id=raw.id,i=raw.i,j=raw.j,layer=raw.layer,x=raw.x,y=raw.y,z=raw.z,r=raw.r,advisoryFromPrevious=advisory[raw.id]==true};r[#r+1]=v
            if v.layer>0 or v.r.cave or v.advisoryFromPrevious or v.r.ox~=.5 or v.r.oy~=.5 then layered=true end
            if v.r.overlay and not layered then
                local m=call(AT.ReadNQTCaveBaseNode,D.world,v.i,v.j)
                local next=reverse[i-1]
                if next then
                    for d=1,8 do if next.i-v.i==dx[d] and next.j-v.j==dy[d] and (not m or not has(m,d)) then layered=true end end
                end
            end
        end
        if target.eventTerminal then
            local b=target.eventTerminal
            local a=r[#r]
            if not a or a.id~=target.node.id then return nil,"position" end
            local prev=r[#r-1]
            local appended=not prev or prev.id~=b.id
            if appended then
                for _,v in ipairs(r) do if v.id==b.id then return nil,"position" end end
                r[#r+1]={id=b.id,i=b.i,j=b.j,layer=b.layer,x=b.x,y=b.y,z=b.z,r=b.r,advisoryFromPrevious=false}
            end
            ctx.eventTerminal={a=a.id,b=b.id,appended=appended}
            layered=true
        end
        return r,layered
    end
    local reached,reachedRank
    local count=0
    while #heap>0 and count<100000 do
        local e=pop(heap);local a=e.node
        if e.g==best[a.id] then
            if goalIDs[a.id] then
                local rank=goalIDs[a.id].rank
                if not ctx.generic or rank==1 then return reconstruct(a) end
                if not reachedRank or rank<reachedRank then reached,reachedRank=a,rank end
            end
            count=count+1
            local function step(d,l)
                local b=node(D,a.i+dx[d],a.j+dy[d],l)
                if not b then return end
                local rev,uncertainBack=edge(b.r,opp[d],a.layer)
                local fwd,uncertain=edge(a.r,d,l)
                if not rev or not fwd or not D.edgePolicy(a.x,a.y,b.x,b.y) then return end
                local g=e.g+dist(a,b)
                if not best[b.id] or g<best[b.id] then best[b.id]=g;parent[b.id]=a.id;nodes[b.id]=b;advisory[b.id]=uncertain or uncertainBack;push(heap,{node=b,g=g,f=g+h(b)}) end
            end
            for d=1,8 do if has(a.r.mask,d) then step(d,0) end end
            for _,v in ipairs(a.r.extra) do step(v[1],v[2]) end
            if count%1==0 then
                local now=call(debugprofilestop)
                if count%40==0 or (now and ctx.sliceStart and now-ctx.sliceStart>=.9) then coroutine.yield() end
            end
        end
    end
    if ctx.generic and reached and #heap==0 then return reconstruct(reached) end
    return nil,#heap>0 and "budget" or "unreachable"
end
-- Direct native coordinates are a cheap per-slice negative witness;
-- the full exact snapshot still revalidates periodically and before
-- commit. Resolved/projected targets without a direct witness use the
-- full snapshot every slice rather than inferring their raw coordinate.
local function captureNativeFast(ctx,p,allowScoped)
    if not p then return end
    if ctx.source=="waypoint" and p.evidence=="native-pin" then
        local read,epoch=AT.GetNativeUserWaypoint,AT.GetSignedOverviewPinEpoch
        local a=call(read)
        local owner,revision=call(epoch)
        if pointOK(a) and a.map==p.map and a.x==p.x and a.y==p.y and owner and finite(revision) then
            ctx.fastPin={read=read,epoch=epoch,owner=owner,revision=revision}
        end
    elseif p.evidence=="native-objective" then
        local Q=C_QuestLog;local read=Q and Q.GetNextWaypoint
        local map,x,y=call(read,ctx.quest)
        if map==p.map and x==p.x and y==p.y then ctx.fastQuest={Q=Q,read=read}
        elseif allowScoped and p.map==ctx.map and not pointOK({map=map,x=x,y=y}) then
            local u,v=call(Q and Q.GetNextWaypointForMap,ctx.quest,p.map)
            if u==p.x and v==p.y then ctx.fastQuest={Q=Q,read=read} end
        end
        if allowScoped and ctx.fastQuest then
            local u,v=call(Q and Q.GetNextWaypointForMap,ctx.quest,ctx.map)
            if pointOK({map=ctx.map,x=u,y=v}) then ctx.fastQuest.localScoped={x=u,y=v} end
        end
    end
end
local function chartBodyMatches(w,x,y,map)
    local native=call(C_Map and C_Map.GetPlayerMapPosition,map,"player")
    local u,v=call(native and native.GetXY,native)
    local W,X,Y=project({map=map,x=u,y=v})
    return W==w and (X-x)^2+(Y-y)^2<=1
end
-- Offmesh native targets with no represented source cell can retain a
-- private approach scan during short, positively witnessed reciprocal
-- dry-floor movement. This is NOT a new path connector: the final body
-- still has to fit the resulting certified path before any publication.
local function offmeshTargetCurrent(ctx)
    if not ctx.motionOffmesh or not ctx.original then return false end
    local W,X,Y=project(ctx.original)
    if W~=ctx.world or not ctx.D.edgePolicy(X,Y,X,Y) then return false end
    local i,j=indices(ctx.D,X,Y)
    local rr=rows(ctx.D,i,j)
    return not rr or #rr==0
end
local function genericMotionNode(ctx,x,y,z)
    if not offmeshTargetCurrent(ctx) or (x-ctx.start.x)^2+(y-ctx.start.y)^2>36^2
        or call(IsFalling)~=false or call(IsSwimming)~=false or call(IsFlying)~=false
        or call(UnitOnTaxi,"player")~=false or call(UnitInVehicle,"player")~=false
        or call(UnitIsDeadOrGhost,"player")~=false then return end
    local i,j=indices(ctx.D,x,y)
    local rr=rows(ctx.D,i,j)
    if not rr or #rr==0 then return end
    if not finite(z) or z==0 then
        if #rr~=1 then return end
        z=nil
    end
    local n=snap(ctx.D,x,y,z,nil)
    if not n or n.r.cave or n.r.blocked or dist(ctx.start,n)>30
        or not ctx.D.edgePolicy(n.x,n.y,n.x,n.y) then return end
    local previous=ctx.motionNode or ctx.start
    if previous.id~=n.id then
        local a=node(ctx.D,previous.i,previous.j,previous.layer)
        local direction
        for k=1,8 do if n.i-previous.i==dx[k] and n.j-previous.j==dy[k] then direction=k;break end end
        if not (a and a.x==previous.x and a.y==previous.y and a.z==previous.z and direction
            and edge(a.r,direction,n.layer) and edge(n.r,opp[direction],a.layer)
            and ctx.D.edgePolicy(a.x,a.y,n.x,n.y)
            and ctx.D.edgePolicy(n.x,n.y,a.x,a.y)) then return end
    end
    ctx.motionNode=n
    return n,z
end
local progress
local function genericSliceCurrent(ctx,forceSnapshot)
    -- Exact represented-target failures remain bound to their original
    -- start. Only a source-empty offmesh target may keep its private scan
    -- through positively witnessed short dry-floor motion.
    local x,y,z,w=call(UnitPosition,"player")
    if w~=ctx.world or not finite(x) or not finite(y)
        or call(C_Map and C_Map.GetBestMapForUnit,"player")~=ctx.map or call(IsIndoors)~=false then return false end
    local i,j=indices(ctx.D,x,y)
    if not chartBodyMatches(w,x,y,ctx.map) then return false end
    if ctx.motionOffmesh then
        if not genericMotionNode(ctx,x,y,z) then return false end
    elseif i~=ctx.start.i or j~=ctx.start.j or finite(z) and z~=0 and abs(z-ctx.start.z)>3 then return false end
    local p=ctx.original
    if ctx.fastPin then
        local f=ctx.fastPin
        if AT.GetNativeUserWaypoint~=f.read or AT.GetSignedOverviewPinEpoch~=f.epoch
            or C_Map.GetUserWaypoint~=ctx.waypointRead or C_Map.HasUserWaypoint~=ctx.hasPin then return false end
        local q=call(f.read);local owner,revision=call(f.epoch)
        if not pointOK(q) or q.map~=p.map or q.x~=p.x or q.y~=p.y
            or owner~=f.owner or revision~=f.revision then return false end
    elseif ctx.fastQuest then
        local f=ctx.fastQuest
        if C_QuestLog~=f.Q or f.Q.GetNextWaypoint~=f.read or f.Q.GetNextWaypointForMap~=ctx.nativeScoped
            or call(AT.IsQuestTurnInNavigation,ctx.quest)==true then return false end
        local map,x,y=call(f.read,ctx.quest)
        local A,B=call(f.Q.GetNextWaypointForMap,ctx.quest,ctx.map)
        if pointOK({map=ctx.map,x=A,y=B}) and (A~=p.x or B~=p.y)
            and (not f.localScoped or A~=f.localScoped.x or B~=f.localScoped.y) then return false end
        if map~=p.map or x~=p.x or y~=p.y then return false end
    end
    ctx.guardSlice=(ctx.guardSlice or 0)+1
    if forceSnapshot or not ctx.fastPin and not ctx.fastQuest or ctx.guardSlice%8==1 then return targetCurrent(ctx) end
    return true
end
-- A normal pending terrain job can legitimately start while the player
-- walks a few cells along the future chain. Unlike generic approach
-- discovery, do not require the exact starting cell. Retire promptly
-- only on positive incompatible native marker/provider/body evidence;
-- the complete snapshot and physical context are checked before commit.
local function normalSliceCurrent(ctx,forceSnapshot)
    local x,y,z,w=call(UnitPosition,"player")
    local raw=call(C_Map and C_Map.GetBestMapForUnit,"player")
    if finite(w) and w~=ctx.world or finite(raw) and raw~=ctx.raw then return false end
    local falling=call(IsFalling)
    if call(UnitIsDeadOrGhost,"player")==true or call(IsSwimming)==true
        or call(IsFlying)==true or call(UnitOnTaxi,"player")==true or call(UnitInVehicle,"player")==true then return false end
    if w==ctx.world and finite(x) and finite(y) then
        -- Existing refresh permits 30 yards between snapped cells; allow
        -- the physical sample its documented six-yard snap radius.
        if (x-ctx.start.x)^2+(y-ctx.start.y)^2>36^2 then return false end
        local i,j=indices(ctx.D,x,y)
        -- A brief ordinary jump is not a proved new floor. A completed
        -- job still requires a grounded sample before publication.
        if falling~=true and i==ctx.start.i and j==ctx.start.j and finite(z) and z~=0 and abs(z-ctx.start.z)>3 then return false end
        if finite(raw) then
            local native=call(C_Map.GetPlayerMapPosition,raw,"player")
            local u,v=call(native and native.GetXY,native)
            local W,X,Y=project({map=raw,x=u,y=v})
            if finite(W) and (W~=w or (X-x)^2+(Y-y)^2>1) then return false end
        end
    end
    if forceSnapshot then
        local D,_,_,_,W,side,chart,map=sample()
        if D~=ctx.D or W~=ctx.world or side~=ctx.side or chart~=ctx.raw or map~=ctx.map then return false end
    end
    if ctx.transitKey then return targetCurrent(ctx) end
    local p=ctx.pendingNative
    if ctx.pendingNativeScope then
        if ctx.source=="waypoint" then
            if C_Map.GetUserWaypoint~=ctx.waypointRead or C_Map.HasUserWaypoint~=ctx.hasPin then return false end
        else
            if not C_QuestLog or C_QuestLog.GetNextWaypoint~=ctx.nativeRead
                or C_QuestLog.GetNextWaypointForMap~=ctx.nativeScoped then return false end
        end
    end
    if ctx.fastPin then
        local f=ctx.fastPin
        if AT.GetNativeUserWaypoint~=f.read or AT.GetSignedOverviewPinEpoch~=f.epoch
            or C_Map.GetUserWaypoint~=ctx.waypointRead or C_Map.HasUserWaypoint~=ctx.hasPin then return false end
        local owner,revision=call(f.epoch)
        if owner~=f.owner or revision~=f.revision then return false end
        local q=call(f.read)
        if pointOK(q) and (q.map~=p.map or q.x~=p.x or q.y~=p.y) then return false end
    elseif ctx.fastQuest then
        local f=ctx.fastQuest
        if C_QuestLog~=f.Q or f.Q.GetNextWaypoint~=f.read or f.Q.GetNextWaypointForMap~=ctx.nativeScoped
            or call(AT.IsQuestTurnInNavigation,ctx.quest)==true then return false end
        local map,u,v=call(f.read,ctx.quest)
        local A,B=call(f.Q.GetNextWaypointForMap,ctx.quest,ctx.map)
        -- A newly observed distinct local native objective invalidates
        -- the old singleton candidate set even if its global point still
        -- exists. An unchanged previously observed (but inadmissible)
        -- raw scope is not a new contradiction or a source of authority.
        if pointOK({map=ctx.map,x=A,y=B}) and (ctx.map~=p.map or A~=p.x or B~=p.y)
            and (not f.localScoped or A~=f.localScoped.x or B~=f.localScoped.y) then return false end
        if pointOK({map=map,x=u,y=v}) then
            if map~=p.map or u~=p.x or v~=p.y then return false end
        else
            -- A positive prior scoped replacement wins during a missing
            -- global marker; no historical coordinate is inferred from nil.
            if ctx.map~=p.map then A,B=call(f.Q.GetNextWaypointForMap,ctx.quest,p.map) end
            if pointOK({map=p.map,x=A,y=B}) and (A~=p.x or B~=p.y) then return false end
        end
    end
    ctx.guardSlice=(ctx.guardSlice or 0)+1
    if forceSnapshot or ctx.guardSlice%8==1 then return targetCurrent(ctx) end
    return true
end
local function schedule(ctx)
    if not (C_Timer and C_Timer.After) then return end
    active=ctx;ctx.co=coroutine.create(function()return solve(ctx) end)
    if ctx.generic then
        captureNativeFast(ctx,ctx.original)
        local f=ctx.fastQuest
        if f then
            local u,v=call(f.Q.GetNextWaypointForMap,ctx.quest,ctx.map)
            if pointOK({map=ctx.map,x=u,y=v}) then f.localScoped={x=u,y=v} end
        end
    else
        local list=ctx.snapshot and ctx.snapshot.candidates or {}
        for _,q in ipairs(list) do
            if q.evidence=="native-objective" or q.evidence=="native-child-objective"
                or q.evidence=="native-pin" or q.evidence=="openmap-pin" then ctx.pendingNativeScope=true;break end
        end
        local p=#list==1 and list[1]
        if p and (p.evidence=="native-objective" or p.evidence=="native-pin") then
            ctx.pendingNative=p;captureNativeFast(ctx,p,true)
        end
    end
    local function tick()
        if active~=ctx or not owns(ctx) or ctx.generic and not genericSliceCurrent(ctx)
            or not ctx.generic and not normalSliceCurrent(ctx) then
            if active==ctx then
                if ctx.generic then retireActiveGeneric() else ctx.cancelled=true;active=nil end
            end
            return
        end
        -- Native readers may synchronously retire or supersede a pending
        -- route. Do not resume a job which no longer owns the live slot.
        if active~=ctx or ctx.cancelled then return end
        ctx.sliceStart=call(debugprofilestop)
        if active~=ctx or ctx.cancelled then return end
        local ok,path,layers=coroutine.resume(ctx.co)
        if active~=ctx or ctx.cancelled then return end
        if not ok or coroutine.status(ctx.co)=="dead" then
            -- Keep the pending receipt owned through final native checks.
            -- Cache release must still be able to cancel this exact job;
            -- a newer job started by a nested callback must win.
            local current
            -- Recheck the body/chart and full native owner at commit,
            -- including the final slice after any deferred callbacks.
            if ctx.generic then current=genericSliceCurrent(ctx,true) else current=normalSliceCurrent(ctx,true) end
            if active~=ctx or ctx.cancelled then return end
            -- An exact negative exclusion from a prior source slice must
            -- still be valid at publication. Discard the job privately
            -- if its graph receipt was withdrawn; do not cache a false
            -- unreachable or claim a path selected with stale exclusions.
            if ctx.indexProofLost or not receiptCurrent(ctx.D,ctx.scanReceipt)
                or not receiptCurrent(ctx.D,ctx.componentReceipt) then
                if active==ctx then active=nil end
                ctx.cancelled=true;return
            end
            if current and ctx.generic and ctx.motionOffmesh and ctx.motionNode and ctx.motionNode.id~=ctx.start.id then
                -- The original search began at a different certified
                -- cell. Publish only if the *actual* body is already on
                -- the solved immutable chain; no fabricated connector.
                local x,y,z,w=call(UnitPosition,"player")
                local n,Z
                if finite(x) and finite(y) and w==ctx.world and chartBodyMatches(w,x,y,ctx.map) then
                    n,Z=genericMotionNode(ctx,x,y,z)
                end
                if n and ok and path then
                    ctx.nodes=path
                    local pose=progress(ctx,n,x,y,Z)
                    if pose then ctx.progress=pose else current=false end
                else current=false end
            end
            if active~=ctx or ctx.cancelled then return end
            if ok and path and current then
                ctx.nodes=path
                if ctx.eventTerminal and not terminalEventCurrent(ctx) then
                    if active==ctx then active=nil;ctx.cancelled=true end
                    return
                end
                if active~=ctx or ctx.cancelled then return end
                -- A ground-level event can still have additional floors
                -- at its exact native endpoint. Keep the physical source
                -- chain rather than passing it back to a 2-D planner.
                local trigger=floorBindings[ctx.quest] and floorBindings[ctx.quest].trigger
                local scoped=trigger and (not trigger.terminalEdge or ctx.eventTerminal)
                    and currentCaveObjectiveScope(ctx.quest,ctx.source,ctx.selected)
                if active~=ctx or ctx.cancelled then return end
                ctx.ordinary=not layers and not ctx.transitKey and not ctx.generic and not scoped
                active=nil;done=ctx;failed=nil
            elseif current then
                active=nil;ctx.failure=ok and type(layers)=="string" and layers or "position";failed=ctx
            else active=nil;ctx.cancelled=true end
        else C_Timer.After(0,tick) end
    end
    C_Timer.After(0,tick)
end
-- Keep the solved reciprocal node chain immutable. Running between two
-- consecutive, already certified edges is not a new route job: trim its
-- consumed prefix from the exact physical sample, including diagonal
-- cell boundaries that may not snap to either endpoint.
progress=function(ctx,start,x,y,z)
    local nodes=ctx.nodes
    if not nodes or #nodes==0 then return end
    if not ctx.pathIndex then
        ctx.pathIndex={}
        for i,n in ipairs(nodes) do ctx.pathIndex[n.id]=i end
    end
    local j=start and ctx.pathIndex[start.id]
    local now=call(GetTime)
    local prev=ctx.progress
    local recent=prev and finite(now) and finite(prev.at) and now>=prev.at and now-prev.at<=2.5
        and (x-prev.x)^2+(y-prev.y)^2<=20^2
    local candidates={}
    if j then candidates[j-1]=true;candidates[j]=true end
    -- A diagonal midpoint can inhabit a different cell. Admit only the
    -- recent ordered trace, with readable Z and verified actual fit.
    if recent and finite(z) then for i=prev.index-1,prev.index+2 do candidates[i]=true end end
    local best,fit,tie
    for i in pairs(candidates) do
        if i>=1 and i<#nodes then
            local a,b=nodes[i],nodes[i+1]
            local direction
            for d=1,8 do if b.i-a.i==dx[d] and b.j-a.j==dy[d] then direction=d;break end end
            local A=node(ctx.D,a.i,a.j,a.layer);local B=node(ctx.D,b.i,b.j,b.layer)
            local adjacent=direction and A and B and A.id==a.id and B.id==b.id
                and A.x==a.x and A.y==a.y and A.z==a.z and B.x==b.x and B.y==b.y and B.z==b.z
                and edge(A.r,direction,B.layer) and edge(B.r,opp[direction],A.layer)
                and ctx.D.edgePolicy(A.x,A.y,B.x,B.y)
            local anchored=j==i or j==i+1
            if adjacent and (anchored or recent and finite(z)) then
                local dX,dY,dZ=b.x-a.x,b.y-a.y,b.z-a.z
                local l=dX*dX+dY*dY
                if l>0 then
                    local f=((x-a.x)*dX+(y-a.y)*dY)/l
                    if anchored or f>=-.0001 and f<=1.0001 then
                        f=math.max(0,math.min(1,f))
                        local horizontal=(x-a.x-f*dX)^2+(y-a.y-f*dY)^2
                        local vertical=finite(z) and (z-a.z-f*dZ)^2 or 0
                        local tolerance=anchored and 3.5 or 1.25
                        if horizontal<=tolerance^2 and (not finite(z) or vertical<=2.5^2) then
                            local score=horizontal+vertical
                            local k,part=i,f
                            if part>=.999999 then k,part=i+1,0 elseif part<.000001 then part=0 end
                            local along=k+part
                            local continuity=recent and abs(along-(prev.index+prev.fraction)) or 0
                            if not fit or score<fit-1e-8 or abs(score-fit)<=1e-8 and continuity<(tie or math.huge) then
                                best={index=k,fraction=part,x=x,y=y,z=z,at=now}
                                fit,tie=score,continuity
                            end
                        end
                    end
                end
            end
        end
    end
    -- A uniquely snapped exact node remains a valid start when standing
    -- at its center or reversing direction; do not add a fabricated lead.
    if not best and j then
        local n=nodes[j]
        if (x-n.x)^2+(y-n.y)^2<=1^2 and (not finite(z) or abs(z-n.z)<=3) then
            best={index=j,fraction=0,x=x,y=y,z=z,at=now}
        end
    end
    return best
end
-- A stored intermediate chart point is only a serialization of a known
-- immutable world-space terrain vertex. Native mapping can later return
-- contradictory same-world coordinates; never let either renderer move
-- the certified graph geometry. Share verification within one native
-- frame, including the actual map provider identities.
local function thirdGeometryCurrent(ctx,geometry)
    local proof=geometry and geometry.thirdProof
    if not proof then return true end
    local now=call(GetTime)
    local maps=C_Map
    local fwd,info=maps and maps.GetWorldPosFromMapPos,maps and maps.GetMapInfo
    if finite(now) and geometry.proofAt==now and geometry.proofMaps==maps
        and geometry.proofForward==fwd and geometry.proofInfo==info then return true end
    local charts={}
    for _,p in ipairs(proof) do
        local q,n=p.point,p.node
        if not charts[q.map] then
            if not ordinaryRouteChart(q.map) then return false end
            charts[q.map]=true
        end
        local W,X,Y=project(q)
        if W~=ctx.world or (X-n.x)^2+(Y-n.y)^2>1 then return false end
    end
    -- Native callbacks can replace readers before the last checked
    -- vertex returns. The whole proof must belong to the same epoch.
    if C_Map~=maps or maps.GetWorldPosFromMapPos~=fwd or maps.GetMapInfo~=info
        or maps.GetMapPosFromWorldPos~=geometry.projectionInverse then return false end
    geometry.proofAt,geometry.proofMaps,geometry.proofForward,geometry.proofInfo=now,maps,fwd,info
    return true
end
-- The immutable node chain is independent of native map projection.
-- A provider replacement invalidates the serialized chart coordinates,
-- not the solved terrain. Re-serialize that suffix once against the
-- current inverse/forward readers; stable providers add no vertex scan.
local function sameProjectionProvider(g)
    local maps=C_Map
    return g and maps and maps==g.projectionMaps
        and maps.GetWorldPosFromMapPos==g.projectionForward
        and maps.GetMapPosFromWorldPos==g.projectionInverse
        and maps.GetMapInfo==g.projectionInfo and CreateVector2D==g.projectionVector
end
local function suffix(ctx,start,x,y,z)
    local pose=progress(ctx,start,x,y,z)
    if not pose then return end
    local index=pose.index
    local cached=ctx.cachedGeometry
    if cached and not sameProjectionProvider(cached) then
        ctx.cachedGeometry,ctx.cached=nil,nil;cached=nil
    end
    if cached and not thirdGeometryCurrent(ctx,cached) then
        ctx.cachedGeometry,ctx.cached=nil,nil
        return nil,"projection"
    end
    if not cached or cached.index~=index then
        -- Trimming changes the first source node, not the certified
        -- remaining graph. Reuse a previously serialized ordinary
        -- tail point only when its current native forward projection
        -- STILL matches the same immutable source vertex. This avoids
        -- repeating the inverse transform for every remaining vertex.
        -- Third-chart proof has separate per-frame rules; never borrow
        -- one of those receipts across a newly serialized suffix.
        local prior=cached and not cached.thirdProof and cached
        local points,cost={},{};local yards=0
        local maps=C_Map
        if not maps then return nil,"projection" end
        local projection={projectionMaps=maps,projectionForward=maps.GetWorldPosFromMapPos,
            projectionInverse=maps.GetMapPosFromWorldPos,projectionInfo=maps.GetMapInfo,projectionVector=CreateVector2D}
        local thirdProof
        for i=index,#ctx.nodes do
            local n=ctx.nodes[i]
            local p
            local old=prior and i>=prior.index and prior.waypoints[i-prior.index+1]
            if pointOK(old) and (old.map==ctx.map or old.map==ctx.selected.map) then
                local W,X,Y=project(old)
                if W==ctx.world and (X-n.x)^2+(Y-n.y)^2<=1 then
                    -- Published snapshots are immutable. A newly exposed
                    -- head must not inherit the previous segment's dots.
                    p={map=old.map,x=old.x,y=old.y}
                end
            end
            p=p or inverse(ctx.world,n.x,n.y,ctx.map) or inverse(ctx.world,n.x,n.y,ctx.selected.map)
            if not p then
                p=nativeRouteChart(ctx.world,n.x,n.y)
                if p then thirdProof=thirdProof or {};thirdProof[#thirdProof+1]={point=p,node=n} end
            end
            if not p then return nil,"projection" end
            if i>index then yards=yards+dist(ctx.nodes[i-1],n) end
            p.z=n.z;p.layer=n.layer;p.advisoryFromPrevious=i>index and n.advisoryFromPrevious or nil
            points[#points+1]=p;cost[#cost+1]=yards
        end
        if not sameProjectionProvider(projection) then return nil,"projection" end
        cached=projection
        cached.index,cached.waypoints,cached.cumulativeYards,cached.yards,cached.thirdProof=index,points,cost,yards,thirdProof
        if thirdProof then
            cached.proofAt,cached.proofMaps=call(GetTime),C_Map
            cached.proofForward,cached.proofInfo=C_Map.GetWorldPosFromMapPos,C_Map.GetMapInfo
        end
        ctx.cachedGeometry=cached
    end
    local path=ctx.cached
    local old=path and path.caveProgress
    if old and old.index==index and old.fraction==pose.fraction and old.x==x and old.y==y and old.z==z then
        ctx.progress=pose;return path
    end
    local firstCost=cached.cumulativeYards[2] or 0
    ctx.progress=pose
    ctx.cached={waypoints=cached.waypoints,cumulativeYards=cached.cumulativeYards,yards=cached.yards,
        caveRemainingYards=math.max(0,cached.yards-firstCost*pose.fraction),caveProgress=pose,
        thirdChartLayered=cached.thirdProof~=nil,
        roadAware=false,caveLayered=true,caveApproach=ctx.approach,transitLeg=ctx.transitKey~=nil,
        navVersion="NQT-current-layer-71542",caveContext=ctx,caveGeometry=cached,firstNode=ctx.nodes[index].id,
        genericApproach=ctx.generic==true,approachStand=ctx.genericStand,approachTarget=ctx.generic and ctx.original or nil}
    return ctx.cached
end
-- Native target recovery when the existing outdoor candidate census has
-- intentionally declined an actual interior chart. Same live owner, phase
-- and exact native reading must survive the read and the route commit.
local function interiorNative(quest,source,raw,parent)
    local Q=C_QuestLog
    local function read()
        local id,kind=call(AT.GetWalkingNavigationID)
        if id~=quest or kind~=source or call(IsInInstance)~=false
            or call(C_Map.GetBestMapForUnit,"player")~=raw then return end
        if source=="guide" then
            local q,m,x,y=call(AT.GetLevelGuideRoutePoint)
            if q==quest and pointOK({map=m,x=x,y=y}) then return {map=m,x=x,y=y,evidence="guide-native"} end
        elseif source=="waypoint" then
            local p,guard,key=call(AT.CaptureNavigationWaypointOwner)
            if pointOK(p) and type(guard)=="function" and call(guard)==true then return p,guard,key end
        elseif Q and call(Q.IsOnQuest,quest)==true then
            local turnIn=call(AT.IsQuestTurnInNavigation,quest)==true
            if turnIn then
                if call(Q.ReadyForTurnIn,quest)~=true then return end
                local m,x,y=call(AT.GetQuestTurnInPoint,quest,parent)
                if pointOK({map=m,x=x,y=y}) then return {map=m,x=x,y=y,evidence="native-ready-floor"},nil,nil,true end
            else
                local m,x,y=call(Q.GetNextWaypoint,quest)
                local p={map=m,x=x,y=y,evidence="native-interior-objective"}
                if not pointOK(p) then
                    x,y=call(Q.GetNextWaypointForMap,quest,raw);p={map=raw,x=x,y=y,evidence="native-interior-objective"}
                end
                if not pointOK(p) then
                    x,y=call(Q.GetNextWaypointForMap,quest,parent);p={map=parent,x=x,y=y,evidence="native-parent-objective"}
                end
                if pointOK(p) and call(AT.IsCompletedNativeQuestObjectivePoint,quest,p.map,p.x,p.y)~=true then
                    local W,X,Y=project(p)
                    if finite(W) and inverse(W,X,Y,parent) then
                        local info=call(C_Map.GetMapInfo,p.map)
                        if info and (info.mapType==4 or info.mapType==5) then p.nativeChart,p.nativeX,p.nativeY=p.map,p.x,p.y end
                        return p,nil,nil,false
                    end
                end
            end
        end
    end
    local p,guard,key,turnIn=read()
    if not p then return end
    local function current()
        if guard and call(guard)~=true then return false end
        local v,_,k,ready=read()
        return pointOK(v) and v.map==p.map and v.x==p.x and v.y==p.y and k==key and ready==turnIn or false
    end
    if not current() then return end
    return {id=quest,source=source,candidates={p},approaches={},requestID="interior:"..quest..":"..source..":"..p.map..":"..p.x..":"..p.y..":"..tostring(key or "")..":"..tostring(turnIn),
        current=current}
end
local function sameScope(ctx,D,quest,source,w,side,map)
    return ctx and ctx.D==D and ctx.quest==quest and ctx.source==source and ctx.world==w and ctx.side==side
        and ctx.map==map and ctx.character==AT.char and ctx.settings==AT.db and owns(ctx)
end
local function exactNative(ctx)
    local s=ctx and ctx.snapshot
    local p=s and #s.candidates==1 and s.candidates[1]
    return p and (p.evidence=="native-objective" or p.evidence=="native-pin") and p
end
local function sameNativeMarker(ctx,snapshot,chartTransition)
    local prior=exactNative(ctx)
    local p=snapshot and #snapshot.candidates==1 and snapshot.candidates[1]
    if not ctx.guid or call(UnitGUID,"player")~=ctx.guid or not prior or not p
        or ctx.maps~=C_Map or ctx.log~=C_QuestLog or ctx.stock~=C_SuperTrack or ctx.nav~=AT.GetWalkingNavigationID
        or snapshot.phase~=ctx.snapshot.phase
        or not chartTransition and (snapshot.chart~=ctx.snapshot.chart or snapshot.map~=ctx.snapshot.map)
        or p.evidence~=prior.evidence
        or p.map~=prior.map or p.x~=prior.x or p.y~=prior.y or p.nativeChart~=prior.nativeChart
        or call(snapshot.current)~=true then return false end
    if ctx.source=="waypoint" then
        local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
        return ctx.pinOwner~=nil and owner==ctx.pinOwner and epoch==ctx.pinEpoch
            and C_Map.GetUserWaypoint==ctx.waypointRead and C_Map.HasUserWaypoint==ctx.hasPin
    end
    return C_QuestLog and C_QuestLog.GetNextWaypoint==ctx.nativeRead
        and C_QuestLog.GetNextWaypointForMap==ctx.nativeScoped
end
-- A native read gap may keep only the private solved chain. It must
-- never hide a positive replacement native destination, or survive a
-- changed provider/owner/phase. An unchanged prior scoped marker is
-- partial continuity, not a current authoritative snapshot to paint.
local function nativeGap(ctx,snapshot,map)
    local p=exactNative(ctx)
    if not p or snapshot and (snapshot.phase~=ctx.snapshot.phase
        or snapshot.id~=ctx.quest or snapshot.source~=ctx.source) then return false end
    for _,q in ipairs(snapshot and snapshot.candidates or {}) do
        if q.evidence=="native-objective" or q.evidence=="native-child-objective"
            or q.evidence=="native-pin" or q.evidence=="openmap-pin" then
            if q.evidence~=p.evidence or q.map~=p.map or q.x~=p.x or q.y~=p.y
                or q.nativeChart~=p.nativeChart or q.nativeX~=p.nativeX or q.nativeY~=p.nativeY then return false end
        end
    end
    if ctx.source=="waypoint" then
        local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
        return ctx.pinOwner~=nil and owner==ctx.pinOwner and epoch==ctx.pinEpoch
            and C_Map.GetUserWaypoint==ctx.waypointRead and C_Map.HasUserWaypoint==ctx.hasPin
            and call(C_Map.HasUserWaypoint)==true and call(AT.GetNativeUserWaypoint)==nil
    end
    local Q=C_QuestLog
    if not Q or Q.GetNextWaypoint~=ctx.nativeRead or Q.GetNextWaypointForMap~=ctx.nativeScoped
        or call(Q.IsOnQuest,ctx.quest)~=true or call(AT.IsQuestTurnInNavigation,ctx.quest)==true
        or call(AT.IsCompletedNativeQuestObjectivePoint,ctx.quest,p.map,p.x,p.y)==true then return false end
    local m,x,y=call(Q.GetNextWaypoint,ctx.quest)
    if pointOK({map=m,x=x,y=y}) then return false end
    local X,Y=call(Q.GetNextWaypointForMap,ctx.quest,p.map)
    if pointOK({map=p.map,x=X,y=Y}) and (X~=p.x or Y~=p.y) then return false end
    if map~=p.map then
        local u,v=call(Q.GetNextWaypointForMap,ctx.quest,map)
        if pointOK({map=map,x=u,y=v}) then return false end
    end
    return true
end
-- Re-resolve the selected cell against current objective/floor facts
-- before reusing the route. A native marker can retain the same XY
-- across a credited item, child chart or explicit lower-floor change.
local function resolveRouteGoal(D,quest,source,p,map,transit)
    local sourceTrigger=floorBindings[quest] and floorBindings[quest].trigger
    local trigger=not transit and sourceTrigger
    local terminal=sourceTrigger and sourceTrigger.terminalEdge
    if terminal and not transit then
        local a,b=terminalEventEdge(D,quest,source,p)
        if a then return a,false,true,b end
        -- This is an additional ordinary dry crossing, not a general
        -- floor binding. Without the exact source receipt, use only the
        -- previously supported ordinary native goal logic. Never append
        -- an edge, or infer event phase/credit from this fallback.
    end
    local bound=not terminal and boundCave(quest,source,p) or false
    -- A completed or unrelated page cannot authorize even a unique
    -- cave deck at the stale marker. Hold rather than route to it.
    if not terminal and not transit and currentCaveObjectiveScope(quest,source,p) and not bound then return nil,true,true end
    if not terminal and not bound and p.map~=map then
        local W,X,Y=project(p);local q=W==D.world and inverse(W,X,Y,map)
        if q then bound=boundCave(quest,source,q) end
    end
    local nativeInfo=finite(p.nativeChart) and call(C_Map.GetMapInfo,p.nativeChart)
    if nativeInfo and nativeInfo.mapType==5 and type(nativeInfo.name)=="string" then
        local n=nativeInfo.name:lower()
        if n:find("mine",1,true) or n:find("cave",1,true) or n:find("cavern",1,true) or n:find("hive",1,true) then bound=true end
    end
    if trigger and not terminal and currentCaveObjectiveScope(quest,source,p) then
        -- A matching XY marker is not proof of the physical event floor.
        -- Select a unique represented dry stand of the signed surface
        -- class in that same native marker cell and 3-D sphere. Do not
        -- search another cell, add a fake lead, or choose the nearest
        -- of two still-eligible floors.
        local w,x,y=project(p)
        if not bound or w~=trigger.world or D.world~=trigger.world then return nil,true,true end
        local i,j=indices(D,x,y)
        local sourceAnchor=trigger.anchor
        if sourceAnchor then
            -- This exception is only the signed exact Gol'dir source
            -- stand. Recheck the whole small sphere, including adjacent
            -- cells; a second eligible stand or changed physical node is
            -- a conflict rather than a reason to choose another floor.
            local ti,tj=indices(D,trigger.x,trigger.y)
            if abs(i-ti)>1 or abs(j-tj)>1 then return nil,true,true end
            local found
            for I=ti-1,ti+1 do for J=tj-1,tj+1 do
                for _,r in ipairs(rows(D,I,J) or {}) do
                    if not r.blocked then
                        local candidate=node(D,I,J,r.layer)
                        if candidate and (candidate.x-trigger.x)^2+(candidate.y-trigger.y)^2+(candidate.z-trigger.z)^2
                            <=(trigger.radius-1)^2 then
                            if found then return nil,true,true end
                            found=candidate
                        end
                    end
                end
            end end
            if not found or found.i~=sourceAnchor.i or found.j~=sourceAnchor.j or found.layer~=sourceAnchor.layer
                or found.z~=sourceAnchor.z or (found.r.cave==true)~=trigger.cave
                or abs(found.x-sourceAnchor.x)>.000001 or abs(found.y-sourceAnchor.y)>.000001 then return nil,true,true end
            return found,trigger.cave,true
        end
        local found
        for _,r in ipairs(rows(D,i,j) or {}) do
            if not r.blocked and (r.cave==true)==trigger.cave
                and (not trigger.heightTolerance or abs(r.z-trigger.z)<=trigger.heightTolerance) then
                local candidate=node(D,i,j,r.layer)
                if candidate and (candidate.x-trigger.x)^2+(candidate.y-trigger.y)^2+(candidate.z-trigger.z)^2
                    <=(trigger.radius-1)^2 then
                    if found then return nil,true,true end
                    found=candidate
                end
            end
        end
        if not found then return nil,true,true end
        return found,trigger.cave,true
    end
    local g,c=goal(D,p,bound,transit and finite(p.z) and p.z or nil)
    local counted=not transit and floorBindings[quest] and floorBindings[quest].countedSingleton
    if counted and currentCaveObjectiveScope(quest,source,p) then
        local a=counted.anchor
        if not bound or not g or D.world~=counted.world or not g.r.cave
            or g.i~=a.i or g.j~=a.j or g.layer~=a.layer or g.z~=a.z then return nil,true,true end
    end
    return g,c,bound
end
-- The native marker can be temporarily unavailable while the *existing*
-- signed layered chain is still positively owned and situated. This
-- receipt cannot authorize a new solve or any other floor/destination.
markerGap.ownerIdentityFields={"objectiveId","itemID","itemId","npcID","npcId","creatureID","creatureId","monsterID","objectID","objectId","gameObjectID","gameObjectId","id","ID"}
function markerGap.rows(log,q,prior,multi)
    if not (clean(log) and type(log)=="table") then return end
    local read,ready,complete=rawget(log,"GetQuestObjectives"),rawget(log,"ReadyForTurnIn"),rawget(log,"IsComplete")
    if not (clean(read) and type(read)=="function" and clean(ready) and type(ready)=="function"
        and clean(complete) and type(complete)=="function") then return end
    local r,c=call(ready,q),call(complete,q)
    if r~=false or c~=false then return end
    local rows=call(read,q)
    if not (clean(rows) and type(rows)=="table" and #rows>=1 and #rows<=32)
        or prior and #prior~=#rows then return end
    local out=not prior and {} or nil
    local unfinished=0
    for k in pairs(rows) do if not finite(k) or k%1~=0 or k<1 or k>#rows then return end end
    for i=1,#rows do
        local row=rows[i]
        if not clean(row) or type(row)~="table" then return end
        local typ,text,finished,have,need,objective,kind=rawget(row,"type"),rawget(row,"text"),
            rawget(row,"finished"),rawget(row,"numFulfilled"),rawget(row,"numRequired"),
            rawget(row,"objectiveID"),rawget(row,"objectiveType")
        if not (clean(typ) and type(typ)=="string" and clean(text) and type(text)=="string" and text~=""
            and clean(finished) and type(finished)=="boolean" and finite(have) and finite(need)
            and have>=0 and need>=1 and have<=need and clean(objective) and clean(kind))
            or objective~=nil and not finite(objective) or kind~=nil and not finite(kind) then return end
        if not finished then if have>=need then return end;unfinished=unfinished+1 end
        if prior then
            local p=prior[i]
            if typ~=p[1] or text~=p[2] or finished~=p[3] or have~=p[4] or need~=p[5]
                or objective~=p[6] or kind~=p[7] then return end
        else out[i]={typ,text,finished,have,need,objective,kind} end
        if multi then
            -- Exact native row identity, including the source entity keys
            -- used to associate a previously positive multi-objective marker.
            local p=prior and prior[i] or out[i]
            for k,name in ipairs(markerGap.ownerIdentityFields)do
                local v=rawget(row,name)
                if not clean(v) or v~=nil and not finite(v) then return end
                if prior then if p[7+k]~=v then return end else p[7+k]=v end
            end
        end
    end
    if unfinished==1 or multi and unfinished>0 then return prior or out,unfinished end
end
function markerGap.native(ctx,blank,either)
    local p=exactNative(ctx)
    local Q=C_QuestLog
    if not (p and ctx.selected and p.evidence=="native-objective" and p.map==ctx.map
        and p.map==ctx.selected.map and p.x==ctx.selected.x and p.y==ctx.selected.y
        and clean(Q) and type(Q)=="table" and Q==ctx.log
        and rawequal(rawget(Q,"GetNextWaypoint"),ctx.nativeRead) and rawequal(rawget(Q,"GetNextWaypointForMap"),ctx.nativeScoped)
        and clean(ctx.nativeRead) and type(ctx.nativeRead)=="function"
        and clean(ctx.nativeScoped) and type(ctx.nativeScoped)=="function"
        and rawequal(rawget(Q,"IsOnQuest"),ctx.questHeldReader) and call(ctx.questHeldReader,ctx.quest)==true
        and AT.IsQuestTurnInNavigation==ctx.questTurnReader and call(AT.IsQuestTurnInNavigation,ctx.quest)==false
        and AT.IsCompletedNativeQuestObjectivePoint==ctx.questCompletedReader
        and call(AT.IsCompletedNativeQuestObjectivePoint,ctx.quest,p.map,p.x,p.y)==false) then return false end
    local ok,m,x,y=pcall(ctx.nativeRead,ctx.quest)
    local scoped,u,v=pcall(ctx.nativeScoped,ctx.quest,p.map)
    if not (ok and scoped and clean(m) and clean(x) and clean(y) and clean(u) and clean(v)) then return false end
    if blank or either and m==nil and x==nil and y==nil and u==nil and v==nil then
        return m==nil and x==nil and y==nil and u==nil and v==nil
    end
    return m==p.map and x==p.x and y==p.y and u==p.x and v==p.y
end
function markerGap.scope(ctx,structuralOnly)
    local v,b=call(GetBuildInfo)
    return ctx and done==ctx and not ctx.cancelled and (ctx.source=="selected" or ctx.source=="nearby" or ctx.source=="hud" or ctx.source=="order" or ctx.source=="watched")
        and not active and v=="1.60.1" and (b=="71619" or b==71619)
        and not (ctx.ordinary or ctx.generic or ctx.transitKey or ctx.approach or ctx.eventKillScope)
        and ctx.map==ctx.raw and ctx.snapshot and ctx.snapshot.map==ctx.map and ctx.snapshot.chart==ctx.raw
        and ctx.snapshot.phase=="objective" and ctx.cached and ctx.cached.caveLayered
        and ctx.cachedGeometry and not ctx.cachedGeometry.thirdProof
        and sameProjectionProvider(ctx.cachedGeometry) and C_Map==ctx.maps
        and clean(C_Map) and type(C_Map)=="table" and clean(C_QuestLog) and type(C_QuestLog)=="table"
        and rawequal(rawget(C_Map,"GetBestMapForUnit"),ctx.chartReader)
        and rawequal(rawget(C_Map,"GetPlayerMapPosition"),ctx.positionReader)
        and UnitPosition==ctx.bodyReader and rawequal(rawget(C_QuestLog,"GetQuestObjectives"),ctx.questObjectiveReader)
        and rawequal(AT.GetIntegratedTransitGoal,ctx.transitReader)
        and (structuralOnly or owns(ctx) and call(ctx.chartReader,"player")==ctx.raw)
end
function markerGap.capture(ctx,z,positiveXY)
    if not finite(z) or z==0 or positiveXY~=true or not markerGap.scope(ctx,true) then return end
    local now=call(GetTime)
    if not finite(now) then return end
    local r=ctx.markerReceipt
    if r and now>=r.at and now-r.at<.50 and not ctx.markerGapActive then return end
    if call(ctx.snapshot.current)~=true then return end
    local rows=call(markerGap.rows,ctx.log,ctx.quest)
    if not rows or done~=ctx or not markerGap.scope(ctx) or not markerGap.native(ctx,false) then return end
    ctx.markerReceipt={at=now,rows=rows,ready=rawget(ctx.log,"ReadyForTurnIn"),complete=rawget(ctx.log,"IsComplete"),
        forward=rawget(ctx.maps,"GetWorldPosFromMapPos"),inverse=rawget(ctx.maps,"GetMapPosFromWorldPos"),
        info=rawget(ctx.maps,"GetMapInfo"),vector=CreateVector2D}
    ctx.markerGapActive=nil
end
function markerGap.current(ctx)
    local r=ctx and ctx.markerReceipt
    if not (ctx and ctx.markerGapActive and r and markerGap.scope(ctx,true)
        and rawequal(rawget(ctx.log,"ReadyForTurnIn"),r.ready) and rawequal(rawget(ctx.log,"IsComplete"),r.complete)
        and rawequal(rawget(ctx.maps,"GetWorldPosFromMapPos"),r.forward)
        and rawequal(rawget(ctx.maps,"GetMapPosFromWorldPos"),r.inverse)
        and rawequal(rawget(ctx.maps,"GetMapInfo"),r.info) and CreateVector2D==r.vector) then return false end
    local now=call(GetTime)
    if not finite(now) or now<r.at or not markerGap.native(ctx,true)
        or call(markerGap.rows,ctx.log,ctx.quest,r.rows)~=r.rows then return false end
    if ctx.transitReader then
        local ok,a,b=pcall(ctx.transitReader,ctx.quest,ctx.source)
        if not ok or not clean(a) or not clean(b) or b~=nil and b~=false then return false end
    end
    local x,y,z,w=call(ctx.bodyReader,"player")
    return finite(x) and finite(y) and finite(z) and z~=0 and w==ctx.world
        and done==ctx and markerGap.scope(ctx) and markerGap.native(ctx,true)
end
function markerGap.arm(ctx,snapshot,map,raw,z,positiveXY)
    if not finite(z) or z==0 or positiveXY~=true or raw~=map or map~=ctx.map or not markerGap.scope(ctx,true)
        or not ctx.markerReceipt or snapshot and (snapshot.id~=ctx.quest or snapshot.source~=ctx.source
            or snapshot.phase~=ctx.snapshot.phase or snapshot.map~=ctx.map or snapshot.chart~=ctx.raw) then return false end
    ctx.markerGapActive=true
    -- The caller immediately runs the normal exact terminal floor
    -- re-resolution and subsequent live target check before suffix.
    -- Do not repeat either before that adjacent checked branch.
    if not markerGap.current(ctx) then ctx.markerGapActive=nil;return false end
    return true
end

-- Fallback is allowed only after the normal exact-route owner reports
-- offmesh/unreachable for this exact native destination. Neither a broad
-- objective area, a different floor, a budget expiry, nor travel planning
-- supplies authority to invent an approach to an arbitrary point.
local function bodyConcordant(w,x,y,map,raw)
    if raw~=map or call(IsIndoors)~=false or call(IsInInstance)~=false then return false end
    return chartBodyMatches(w,x,y,map)
end
local function genericTarget(snapshot,D,quest,source,start,map,raw,x,y)
    if not snapshot or type(snapshot.current)~="function" or call(snapshot.current)~=true
        or snapshot.id~=quest or snapshot.source~=source or #snapshot.candidates~=1
        or #(snapshot.approaches or {})>0 or not bodyConcordant(D.world,x,y,map,raw)
        or not start or start.r.cave or not D.edgePolicy(start.x,start.y,start.x,start.y) then return end
    local startRows=rows(D,start.i,start.j)
    if not startRows or #startRows~=1 or startRows[1].blocked then return end
    local p=snapshot.candidates[1]
    local trigger=floorBindings[quest] and floorBindings[quest].trigger
    if not pointOK(p) or p.map~=map or p.nativeChart~=nil or p.approach==true
        or not (trigger and trigger.terminalEdge) and boundCave(quest,source,p) then return end
    if snapshot.phase=="pin" then
        if p.evidence~="native-pin" and p.evidence~="openmap-pin" then return end
    elseif snapshot.phase=="objective" then
        if p.evidence~="native-objective" or call(AT.IsQuestTurnInNavigation,quest)==true then return end
    else return end
    local w,X,Y=project(p)
    if w~=D.world or (X-x)^2+(Y-y)^2>2500^2 or not D.edgePolicy(X,Y,X,Y) then return end
    local i,j=indices(D,X,Y);local all=rows(D,i,j) or {}
    if #all>1 or (#all==1 and all[1].cave) then return end
    return p
end
function AT.NoteGenericApproachFailure(quest,source,selected,reason)
    local prospect=approachProspect
    -- A missing legacy provider is not a disconnect by itself. It can
    -- only follow a same-owner exact layered *exhaustive* unreachable
    -- result, never an unknown/budget result.
    if reason~="offmesh" and reason~="unreachable" and not (reason=="provider_missing"
        and prospect and prospect.exhaustiveLayered==true) then return end
    if not prospect or prospect.quest~=quest or prospect.source~=source
        or not prospect.context or not owns(prospect.context) or call(prospect.snapshot.current)~=true then return end
    local D,x,y,z,w,side,raw,map,origin=sample()
    if not D then return end
    local _,transit=call(AT.GetIntegratedTransitGoal,quest,source)
    if transit then return end
    local snapshot=call(AT.CaptureActiveNavigationTarget,map)
    local start=snap(D,x,y,z,side..":"..tostring(AT.char)..":"..map)
    local p=genericTarget(snapshot,D,quest,source,start,map,raw,x,y)
    if not p or snapshot.requestID~=prospect.snapshot.requestID or start.id~=prospect.start
        or p.map~=prospect.point.map or p.x~=prospect.point.x or p.y~=prospect.point.y then return end
    -- A failed legacy provider may omit its selected point altogether.
    -- The exact candidate snapshot captured just before that read is the
    -- only alternate authority, and must still match after the read.
    if selected~=nil and (not pointOK(selected) or p.map~=selected.map or p.x~=selected.x or p.y~=selected.y) then return end
    local W,X,Y=project(p)
    local empty=false
    if reason=="offmesh" and W==w then
        local i,j=indices(D,X,Y)
        local rr=rows(D,i,j)
        empty=not rr or #rr==0
    end
    approachReceipt={snapshot=snapshot,requestID=snapshot.requestID,map=map,world=w,
        side=side,quest=quest,source=source,start=start.id,character=AT.char,settings=AT.db,context=prospect.context,
        motionOffmesh=empty}
end
-- A same-zone target with no source-admitted static floor cannot acquire
-- an exact walking arrival by adding a taxi journey. Avoid the redundant
-- continent-scale search only while this exact outdoor failure receipt is
-- current. An already owned transit or a represented exact dry target
-- always retains its normal transit comparison/route.
function AT.DeferGenericApproachTransit(quest,source)
    local a,r=approachProspect,approachReceipt
    if not a or not r or a.quest~=quest or a.source~=source or r.quest~=quest or r.source~=source
        or not owns(r.context) or not owns(a.context) or r.requestID~=a.snapshot.requestID or call(a.snapshot.current)~=true or call(r.snapshot.current)~=true then return false end
    local _,transit=call(AT.GetIntegratedTransitGoal,quest,source)
    if transit then return false end
    local D,x,y,z,w,side,raw,map=sample()
    if not D or side~=r.side or w~=r.world or map~=r.map or AT.char~=r.character or AT.db~=r.settings then return false end
    local start=snap(D,x,y,z,side..":"..tostring(AT.char)..":"..map)
    local p=genericTarget(a.snapshot,D,quest,source,start,map,raw,x,y)
    if not p or p.map~=a.point.map or p.x~=a.point.x or p.y~=a.point.y then return false end
    return goal(D,p,false,nil,true)==nil
end
-- Never turn an approximate dry stand (even one within the stock
-- proximity threshold) into evidence that the native pin was reached.
-- Exact current native placement and owner are still the authority.
function AT.IsGenericApproachPinOutstanding(point)
    if not pointOK(point) then return false end
    local r=approachReceipt
    if not r or r.source~="waypoint" or not owns(r.context) or call(r.snapshot.current)~=true then return false end
    local original=r.snapshot.candidates[1]
    if not pointOK(original) or original.map~=point.map or original.x~=point.x or original.y~=point.y then return false end
    local _,transit=call(AT.GetIntegratedTransitGoal,r.quest,r.source)
    if transit then return false end
    local D,x,y,z,w,side,raw,map=sample()
    if not D or w~=r.world or map~=r.map or side~=r.side or not bodyConcordant(w,x,y,map,raw) then return true end
    local start=snap(D,x,y,z,side..":"..tostring(AT.char)..":"..map)
    if not start then return true end
    if done and done.generic and done.snapshot.requestID==r.requestID and targetCurrent(done)
        and progress(done,start,x,y,z) then return true end
    -- A new body component may later have a full exact path to the same
    -- native point; the earlier failed start cannot veto that resolution.
    return start.id==r.start
end
function AT.CancelGenericQuestApproach()
    retireActiveGeneric()
    if done and done.generic then done.cancelled=true;done=nil end
    if failed and failed.generic then failed.cancelled=true;failed=nil end
    approachReceipt,approachProspect=nil,nil
end
-- The independently signed Zephras graph supplies its own strict dry
-- path and live progress proof. Keep its committed geometry separate from
-- the mainland layered cache; the native quest remains the route owner.
local zephrasState,zephrasEpoch=nil,0
local function clearZephras()
    local z=zephrasState;zephrasState=nil
    zephrasEpoch=zephrasEpoch+1
    if z and type(z.cancel)=="function" then call(z.cancel) end
end
-- Drop only cold decoded cells on a confirmed party-instance transition.
-- Retain recent hits (including negative lookups) for a quick exit. Jobs,
-- signed data, receipts, node graphs and both render banks stay untouched.
function AT.TrimDungeonCaveCells()
    if active or (#ring<=2048 and #baseRing<=2048) or not worldOK() then return end
    local inside,kind=call(IsInInstance)
    if inside~=true or kind~="party" or call(InCombatLockdown)~=false or active then return end
    local function compact(cache,order,last)
        if #order<=2048 then return cache,order,last end
        local keep,keys={},{}
        for age=1023,0,-1 do
            local key=order[(last-1-age)%8192+1]
            if key and cache[key]~=nil and keep[key]==nil then
                keep[key]=cache[key]
                keys[#keys+1]=key
            end
        end
        return keep,keys,#keys
    end
    cellCache,ring,ringPos=compact(cellCache,ring,ringPos)
    baseCache,baseRing,baseRingPos=compact(baseCache,baseRing,baseRingPos)
end
-- Called once when walking guidance is deliberately suspended for a
-- confirmed taxi ride or switched off. The immutable packed graph remains
-- available; no solved geometry or decoded local cells need survive it.
function AT.ReleaseCaveWalkingCaches()
    if active then active.cancelled=true end
    if done then done.cancelled=true end
    if failed then failed.cancelled=true end
    active,done,failed,previousPose,approachReceipt,approachProspect=nil,nil,nil,nil,nil,nil
    cellCache,ring,ringPos={}, {},0
    baseCache,baseRing,baseRingPos={}, {},0
    clearZephras()
end
local function zephrasOwner(z)
    return zephrasState==z and call(AT.GetWalkingNavigationID)==z.quest
        and worldOK() and call(UnitGUID,"player")==z.guid and C_Map==z.maps
        and AT.char==z.character and AT.db==z.settings
        and call(AT.IsIntegratedTransitGoalCurrent,z.quest,z.source,z.stand,z.key,z.job)==true
        and zephrasState==z
end
local function copyZephrasGeometry(path,stand)
    if not clean(path) or type(path)~="table" or not clean(path.waypoints) or type(path.waypoints)~="table"
        or not clean(path.cumulativeYards) or type(path.cumulativeYards)~="table" or not finite(path.yards)
        or #path.waypoints==0 or #path.waypoints>512 or #path.waypoints~=#path.cumulativeYards then return end
    local points,costs={},{}
    for i,p in ipairs(path.waypoints) do
        local c=path.cumulativeYards[i]
        if not pointOK(p) or p.map~=2521 or not finite(c) or i==1 and c~=0
            or i>1 and (c<=costs[i-1] or c-costs[i-1]>12) then return end
        points[i]={map=p.map,x=p.x,y=p.y};costs[i]=c
    end
    local last=points[#points]
    if not last or abs(last.x-stand.x)>.000001 or abs(last.y-stand.y)>.000001
        or abs(costs[#costs]-path.yards)>.0001 then return end
    return points,costs
end
local function zephrasInterrupted() return true,nil,nil,nil,"loading",2521 end
local function retireZephras(epoch)
    if epoch~=zephrasEpoch then return end
    clearZephras()
    if epoch+1==zephrasEpoch then return zephrasEpoch end
end
local function zephrasRead(quest,source)
    -- Native reads can synchronously replace the integrated journey. An
    -- outer read may neither erase nor publish over the newer receipt.
    local epoch=zephrasEpoch
    local map=call(C_Map and C_Map.GetBestMapForUnit,"player")
    if epoch~=zephrasEpoch then
        local replacement=zephrasState
        if map~=2521 or not replacement or replacement.quest~=quest or replacement.source~=source then
            return zephrasInterrupted()
        end
        epoch=zephrasEpoch
    end
    if map~=2521 then epoch=retireZephras(epoch);if not epoch then return zephrasInterrupted() end;return end
    local ok,stand,owned,key,job,reason=pcall(AT.GetIntegratedTransitGoal or function()end,quest,source)
    if epoch~=zephrasEpoch then return zephrasInterrupted() end
    if not ok or not clean(owned) or owned~=true then epoch=retireZephras(epoch);if not epoch then return zephrasInterrupted() end;return end
    local P=call(C_Map.GetPlayerMapPosition,2521,"player")
    local u,v=call(P and P.GetXY,P)
    local origin={map=2521,x=u,y=v}
    local guid=call(UnitGUID,"player")
    local W,x,y=project(origin)
    local X,Y,Z,w=call(UnitPosition,"player")
    if epoch~=zephrasEpoch then return zephrasInterrupted() end
    if not pointOK(origin) or W~=2991 or w~=W or not finite(X) or not finite(Y)
        or not finite(Z) or (x-X)^2+(y-Y)^2>1 or type(guid)~="string" or guid==""
        or call(AT.GetWalkingTravelSuspension)~=nil or call(IsInInstance)~=false then
        if epoch~=zephrasEpoch then return zephrasInterrupted() end
        return true,nil,nil,nil,"position",2521
    end
    if epoch~=zephrasEpoch then return zephrasInterrupted() end
    if not stand then
        if reason~="loading" then epoch=retireZephras(epoch);if not epoch then return zephrasInterrupted() end end
        return true,origin,nil,nil,reason=="loading" and "loading" or "transit_boarding",2521
    end
    if not pointOK(stand) or stand.map~=2521 or type(key)~="string" or not finite(job) then
        epoch=retireZephras(epoch);if not epoch then return zephrasInterrupted() end;return true,origin,nil,nil,"loading",2521
    end
    local z=zephrasState
    if z then
        local owned=zephrasOwner(z)
        if epoch~=zephrasEpoch then return zephrasInterrupted() end
        if not owned then epoch=retireZephras(epoch);if not epoch then return zephrasInterrupted() end;z=nil end
    end
    if z and z.path then
        local pose,progressReason=call(AT.GetZephrasTransitPathProgress,z.path,z.index)
        if epoch~=zephrasEpoch then return zephrasInterrupted() end
        local i,f=type(pose)=="table" and pose.index,type(pose)=="table" and pose.fraction
        local points,costs=z.points,z.costs
        if finite(i) and i%1==0 and i>=1 and i<=#points and finite(f) and f>=0 and f<=1
            and finite(pose.x) and finite(pose.y) and finite(pose.z)
            and (pose.x-X)^2+(pose.y-Y)^2<=.10^2 and abs(pose.z-Z)<=.10
            and call(AT.IsZephrasTransitApproachPathCurrent,z.path)==true then
            if epoch~=zephrasEpoch then return zephrasInterrupted() end
            if not z.cachedGeometry or z.index~=i then
                local suffix,total={},{};local base=costs[i]
                for n=i,#points do suffix[#suffix+1]=points[n];total[#total+1]=costs[n]-base end
                z.cachedGeometry={waypoints=suffix,cumulativeYards=total,yards=total[#total]}
            end
            z.index=i
            local g=z.cachedGeometry
            local remaining=math.max(0,g.yards-(g.cumulativeYards[2] or 0)*f)
            local p=z.cached
            if not p or p.waypoints~=g.waypoints or p.caveProgress.x~=pose.x or p.caveProgress.y~=pose.y
                or p.caveProgress.z~=pose.z or p.caveProgress.fraction~=f then
                p={waypoints=g.waypoints,cumulativeYards=g.cumulativeYards,yards=g.yards,caveRemainingYards=remaining,
                    caveProgress=pose,roadAware=false,caveLayered=true,transitLeg=true,caveApproach=true,
                    zephrasSourcePath=z.path,zephrasContext=z}
                z.cached=p
            end
            return true,origin,p,stand,nil,2521
        end
        -- A transient or ambiguous reading cannot admit new geometry. Keep
        -- the prior receipt privately; only a positively off-path dry pose
        -- authorizes a fresh strict solve. Never show a bearing instead.
        if epoch~=zephrasEpoch then return zephrasInterrupted() end
        if progressReason~="offpath" then return true,origin,nil,stand,"loading",2521 end
        epoch=retireZephras(epoch);if not epoch then return zephrasInterrupted() end;z=nil
    end
    local retryAttempt=0
    if z and z.failed then
        local now=call(GetTime)
        if epoch~=zephrasEpoch then return zephrasInterrupted() end
        if (X-z.startX)^2+(Y-z.startY)^2>12^2 then
            epoch=retireZephras(epoch);if not epoch then return zephrasInterrupted() end;z=nil
        elseif z.retryAt and finite(now) and now>=z.retryAt then
            retryAttempt=z.attempts or 0
            epoch=retireZephras(epoch);if not epoch then return zephrasInterrupted() end;z=nil
        end
    end
    if not z then
        z={quest=quest,source=source,stand=stand,key=key,job=job,guid=guid,maps=C_Map,
            character=AT.char,settings=AT.db,startX=X,startY=Y,attempts=retryAttempt+1}
        zephrasState=z;zephrasEpoch=zephrasEpoch+1;epoch=zephrasEpoch
        local function fail(why)
            z.failed=why or "loading"
            local now=call(GetTime)
            if zephrasState~=z then return end
            -- A transient native pose/provider refusal is not exhaustive
            -- unreachability. Retry only while the exact owner and current
            -- body are positively readable, with increasing delay and
            -- a hard frequency cap. Expensive path failures remain
            -- terminal until real displacement or target replacement.
            if finite(now) and (z.failed=="loading" or z.failed=="position_unknown" or z.failed=="position"
                or (z.failed=="stale" or z.failed=="projection") and z.attempts<=3) then
                local delay=min(15,.5*2^min(5,z.attempts-1))
                if z.failed=="projection" then delay=math.max(2,delay) end
                z.retryAt=now+delay
            end
        end
        local request=AT.RequestZephrasTransitApproachPath
        if type(request)=="function" then
            local reply=false
            local function current()return zephrasOwner(z) end
            local function complete(path,why)
                if reply then return end
                reply=true;z.cancel=nil
                if not current() then return end
                local points,costs=copyZephrasGeometry(path,stand)
                local verified=points and call(AT.IsZephrasTransitApproachPathCurrent,path)==true
                if zephrasState~=z then return end
                if verified then z.path,z.points,z.costs=path,points,costs
                else fail(why or (path and "projection" or "loading")) end
            end
            local ok,cancel=pcall(request,origin,stand,complete,current)
            if epoch~=zephrasEpoch then
                if ok and not reply and type(cancel)=="function" then call(cancel) end
                return zephrasInterrupted()
            end
            if not ok then complete(nil,"loading") elseif not reply then
                if type(cancel)=="function" then z.cancel=cancel else complete(nil,"loading") end
            end
        else fail("loading") end
    end
    if epoch~=zephrasEpoch then return zephrasInterrupted() end
    return true,origin,nil,stand,z.failed or "planning",2521
end
-- While a real cave chart momentarily fails to return a best map, keep
-- only the already-certified chain. No map/waypoint, path, position or
-- renderer output survives this receipt until the native chart returns.
-- A fresh chain is NOT admitted through this branch.
local function holdIndoorChartGap(ctx,receipt,quest,source,now)
    local version,build=call(GetBuildInfo)
    if version~="1.60.1" or tonumber(build)~=71619 then return false end
    if not (ctx and receipt and done==ctx and not (ctx.ordinary or ctx.generic or ctx.transitKey)
        and ctx.quest==quest and ctx.source==source and ctx.raw==ctx.map and finite(ctx.map)
        and AT.db and AT.db.enabled~=false and AT.db.showQuestRoute~=false
        and ctx.snapshot and ctx.snapshot.phase=="objective" and ctx.snapshot.chart==ctx.raw
        and ctx.snapshot.map==ctx.map and owns(ctx) and finite(now)
        and ctx.maps==receipt.maps and rawequal(C_Map,receipt.maps)
        and ctx.chartReader==receipt.best and receipt.best==C_Map.GetBestMapForUnit
        and ctx.positionReader==receipt.position and receipt.position==C_Map.GetPlayerMapPosition
        and ctx.bodyReader==receipt.body and receipt.body==UnitPosition
        and sameProjectionProvider(ctx.cachedGeometry)
        and call(IsIndoors)==true and call(IsInInstance)==false and call(IsFalling)==false
        and call(IsSwimming)==false and call(IsFlying)==false and call(UnitOnTaxi,"player")==false
        and call(UnitInVehicle,"player")==false and call(UnitIsDeadOrGhost,"player")==false) then return false end
    if ctx.poseGapAt and (now<ctx.poseGapAt or now-ctx.poseGapAt>1.8) then return false end
    local p=exactNative(ctx)
    local Q=C_QuestLog
    local function target()
        if not (p and p.evidence=="native-objective" and p.map==ctx.map and p.nativeChart==nil
            and pointOK(ctx.selected) and ctx.selected.map==p.map and ctx.selected.x==p.x and ctx.selected.y==p.y
            and Q and ctx.log==Q and Q.GetNextWaypoint==ctx.nativeRead
            and Q.GetNextWaypointForMap==ctx.nativeScoped and Q.GetQuestObjectives==ctx.questObjectiveReader
            and Q.IsOnQuest==ctx.questHeldReader and AT.IsQuestTurnInNavigation==ctx.questTurnReader
            and AT.IsCompletedNativeQuestObjectivePoint==ctx.questCompletedReader
            and AT.GetIntegratedTransitGoal==ctx.transitReader
            and call(Q.IsOnQuest,quest)==true and call(AT.IsQuestTurnInNavigation,quest)==false
            and call(AT.IsCompletedNativeQuestObjectivePoint,quest,p.map,p.x,p.y)==false) then return false end
        local m,u,v=call(Q.GetNextWaypoint,quest)
        local a,b=call(Q.GetNextWaypointForMap,quest,p.map)
        return pointOK({map=m,x=u,y=v}) and m==p.map and u==p.x and v==p.y
            and finite(a) and finite(b) and a==u and b==v
    end
    if not target() then return false end
    if type(AT.GetIntegratedTransitGoal)=="function" then
        local ok,a,b=pcall(AT.GetIntegratedTransitGoal,quest,source)
        if not ok or not clean(a) or not clean(b) or a~=nil or b~=nil and b~=false then return false end
    end
    local X,Y,Z,W=call(receipt.body,"player")
    local prev=ctx.progress
    if not (W==ctx.world and receipt.world==W and finite(X) and finite(Y) and finite(Z) and Z~=0
        and finite(receipt.x) and finite(receipt.y) and finite(receipt.z)
        and (X-receipt.x)^2+(Y-receipt.y)^2<=.10^2 and abs(Z-receipt.z)<=.10
        and prev and finite(prev.at) and now>=prev.at and now-prev.at<=2.5
        and (X-prev.x)^2+(Y-prev.y)^2<=20^2
        and chartBodyMatches(W,X,Y,ctx.raw) and inverse(W,X,Y,ctx.raw)) then return false end
    local start=snap(ctx.D,X,Y,Z,ctx.side..":"..tostring(AT.char)..":"..ctx.map)
    local pose=start and start.r.cave and progress(ctx,start,X,Y,Z)
    if not pose then return false end
    local last=ctx.nodes and ctx.nodes[#ctx.nodes]
    local goal=resolveRouteGoal(ctx.D,quest,source,ctx.selected,ctx.map,false)
    if not (last and goal and last.id==goal.id and last.x==goal.x and last.y==goal.y and last.z==goal.z
        and ctx.D.edgePolicy(goal.x,goal.y,goal.x,goal.y) and owns(ctx) and target()
        and sameProjectionProvider(ctx.cachedGeometry) and rawequal(C_Map,receipt.maps)
        and receipt.best==C_Map.GetBestMapForUnit and receipt.position==C_Map.GetPlayerMapPosition
        and receipt.body==UnitPosition) then return false end
    local ok,raw=pcall(receipt.best,"player")
    if not ok or not clean(raw) or raw~=nil then return false end
    local a,b,c,d=call(receipt.body,"player")
    if not (finite(a) and finite(b) and finite(c) and d==W and a==X and b==Y and c==Z
        and rawequal(C_Map,receipt.maps) and receipt.best==C_Map.GetBestMapForUnit
        and receipt.position==C_Map.GetPlayerMapPosition and receipt.body==UnitPosition
        and call(IsIndoors)==true and call(IsInInstance)==false and call(IsFalling)==false
        and call(IsSwimming)==false and call(IsFlying)==false and call(UnitOnTaxi,"player")==false
        and call(UnitInVehicle,"player")==false and call(UnitIsDeadOrGhost,"player")==false) then return false end
    local started=ctx.poseGapAt or now
    local finished=call(GetTime)
    if not (finite(finished) and finished>=started and finished-started<=1.8
        and owns(ctx) and target() and done==ctx) then return false end
    ctx.poseGapAt=started
    ctx.progress=pose
    return true
end

function AT.GetCaveQuestWalkingData(quest,source)
    local handled,a,b,c,d,e=zephrasRead(quest,source)
    if handled then return handled,a,b,c,d,e end
    approachProspect=nil
    if source~="selected" and source~="hud" and source~="watched" and source~="nearby" and source~="order" and source~="turn-in" and source~="nearby-turn-in" and source~="waypoint" and source~="guide" then retireActiveGeneric();return end
    local entryActive,entryDone=active,done
    local D,x,y,z,w,side,raw,map,origin,chartGap,positiveXY=sample()
    if active~=entryActive or done~=entryDone then return true,nil,nil,nil,"position" end
    if not D then
        local old=done
        if chartGap and old then
            local held=holdIndoorChartGap(old,chartGap,quest,source,call(GetTime))
            -- A native read can retire or replace the prior scope while
            -- this stack is still sampling it. Never discard a newer job
            -- or authorize a retired path after that late event.
            if done~=old or active~=entryActive then return true,nil,nil,nil,"position" end
            if held then
                retireActiveGeneric();active=nil
                return true,nil,nil,nil,"position"
            end
        end
        local X,Y,Z,W=call(UnitPosition,"player")
        local chart=call(C_Map and C_Map.GetBestMapForUnit,"player")
        local now=call(GetTime)
        local native=finite(chart) and call(C_Map.GetPlayerMapPosition,chart,"player")
        local u,v=call(native and native.GetXY,native)
        local NW,NX,NY=project({map=chart,x=u,y=v})
        local conflict=finite(W) and finite(NW) and (NW~=W or finite(X) and finite(Y) and (X-NX)^2+(Y-NY)^2>1)
        -- A routine jump may overlap ordinary renderer refreshes while
        -- the actual terrain solve is still pending. Keep that private
        -- job only for a brief, positively concordant airborne sample;
        -- never paint a path/bearing or commit until grounded again.
        local pending=active
        if pending and not pending.generic and pending.quest==quest and pending.source==source
            and call(IsFalling)==true and owns(pending) and finite(now)
            and W==pending.world and chart==pending.raw and finite(X) and finite(Y)
            and NW==W and finite(NX) and finite(NY) and not conflict
            and (X-pending.start.x)^2+(Y-pending.start.y)^2<=36^2
            and normalSliceCurrent(pending) and targetCurrent(pending) then
            pending.airborneAt=pending.airborneAt or now
            if now>=pending.airborneAt and now-pending.airborneAt<=1.8 then
                return true,nil,nil,nil,"position",chart
            end
        end
        if not conflict and old and old.quest==quest and old.source==source and owns(old) and finite(now)
            and (not finite(W) or W==old.world) and (not finite(chart) or chart==old.raw or chart==old.map)
            and call(IsIndoors)~=true and call(IsSwimming)~=true and call(IsFlying)~=true
            and call(UnitOnTaxi,"player")~=true and call(UnitInVehicle,"player")~=true then
            old.poseGapAt=old.poseGapAt or now
            if now>=old.poseGapAt and now-old.poseGapAt<=1.8 then
                if done~=entryDone or active~=entryActive then return true,nil,nil,nil,"position" end
                retireActiveGeneric();active=nil
                if not old.ordinary then return true,nil,nil,nil,"position" end
                return
            end
        end
        if done~=entryDone or active~=entryActive then return true,nil,nil,nil,"position" end
        retireActiveGeneric();active,done,failed,previousPose,approachReceipt=nil,nil,nil,nil,nil;return
    end
    if active then active.airborneAt=nil end
    local guid=call(UnitGUID,"player")
    if type(guid)~="string" or guid=="" then
        retireActiveGeneric();active,done,failed,previousPose,approachReceipt=nil,nil,nil,nil,nil
        return true,origin,nil,nil,"loading",raw
    end
    local inside=call(IsIndoors)==true or raw~=map
    local target,transit,transitKey,transitJob,transitReason
    if type(AT.GetIntegratedTransitGoal)=="function" then
        local ok,a,b,c,d,e=pcall(AT.GetIntegratedTransitGoal,quest,source)
        if ok and clean(a) and clean(b) and clean(c) and clean(d) and clean(e) then
            target,transit,transitKey,transitJob,transitReason=a,b,c,d,e
        end
    end
    if transit then AT.CancelGenericQuestApproach() end
    if transit and not target then return true,origin,nil,nil,transitReason=="loading" and "loading" or "transit_boarding",raw end
    local snapshot=not transit and call(AT.CaptureActiveNavigationTarget,map)
    if not transit and inside and (not snapshot or not snapshot.candidates or #snapshot.candidates==0) then snapshot=interiorNative(quest,source,raw,map) end
    local scope=side..":"..tostring(AT.char)..":"..map
    local start=snap(D,x,y,z,scope)
    remember(D,x,y,z,scope,start,raw,guid)
    local pendingApproach=active and active.generic and active.motionOffmesh and not transit and not inside
        and sameScope(active,D,quest,source,w,side,map) and snapshot and active.snapshot
        and snapshot.requestID==active.snapshot.requestID and genericSliceCurrent(active,true) and active
    if pendingApproach then
        -- The pending approach retains its original exact failure
        -- receipt; short movement cannot silently switch the native pin or
        -- grant completion of the unmapped target.
        approachProspect={quest=quest,source=source,snapshot=active.snapshot,start=active.start.id,
            point=active.original,context=active}
    end
    if not pendingApproach and active and active.generic and (active.motionOffmesh or not sameScope(active,D,quest,source,w,side,map)
        or not start or start.id~=active.start.id or not snapshot
        or snapshot.requestID~=active.snapshot.requestID
        or not bodyConcordant(w,x,y,map,raw) or call(snapshot.current)~=true) then retireActiveGeneric() end
    local old=done
    -- A native outdoor chart seam is not itself a terrain failure. Carry
    -- only the exact owner and unchanged marker/transfer across a newly
    -- observed ordinary native chart, and only when the physical body
    -- positively fits the already-certified chain. Never carry a generic
    -- approximation, interior alias, or missing target authority.
    if old and old.map~=map and old.raw==old.map and raw==map and not old.generic and not old.ordinary
        and sameScope(old,D,quest,source,w,side,old.map) and bodyConcordant(w,x,y,map,raw)
        and finite(z) then
        local pose=progress(old,start,x,y,z)
        if pose then
            local transfer=transit and old.transitKey==transitKey and old.transitJob==transitJob
                and targetCurrent(old)
            local priorNative=not transit and not old.transitKey and old.snapshot
                and old.snapshot.map==old.map and old.snapshot.chart==old.raw
            local native=priorNative and snapshot
                and snapshot.map==map and snapshot.chart==raw and sameNativeMarker(old,snapshot,true)
            if transfer or native then
                old.map,old.raw=map,raw
                if native then old.snapshot=snapshot;old.key=tostring(snapshot.requestID)..old.goalKey end
                old.cached,old.cachedGeometry=nil,nil
                retireActiveGeneric();active=nil
            elseif priorNative then
                -- Native POIs can briefly disappear at the same instant
                -- as a real chart seam. Keep only the private chain while
                -- its exact owner/provider and certified body progress
                -- survive. A positive new scoped native marker always
                -- wins; a recorded backup never replaces this gap.
                local now=call(GetTime)
                if finite(now) and nativeGap(old,snapshot,map) then
                    old.nativeGapAt=old.nativeGapAt or now;old.poseGapAt=nil;old.progress=pose
                    retireActiveGeneric();active=nil
                    local brief=now>=old.nativeGapAt and now-old.nativeGapAt<=1.8
                    return true,origin,nil,old.selected,brief and "loading" or "objective_missing",raw
                end
            end
        end
    end
    if sameScope(old,D,quest,source,w,side,map) then
        old.poseGapAt=nil
        local transitMatch=transit and old.transitKey==transitKey and old.transitJob==transitJob
        local current=transitMatch or not transit and not old.transitKey and snapshot and old.snapshot
            and snapshot.requestID==old.snapshot.requestID and targetCurrent(old)
        -- The unchanged native-request branch has already performed
        -- the full owner/target receipt check immediately above. No
        -- native call or yield occurs between that proof and the floor
        -- check. Recovered snapshots and transit still need their check.
        local checked=current and not transitMatch
        if not current and not transit and not old.transitKey then
            if sameNativeMarker(old,snapshot) then
                -- A positively restored exact native marker may reuse
                -- its certified chain; no geometry was painted during
                -- the missing authority. Placement/phase still match.
                old.snapshot=snapshot
                old.key=tostring(snapshot.requestID)..old.goalKey
                old.nativeGapAt=nil;current=true
                if old.generic and approachReceipt and approachReceipt.context==old then
                    approachReceipt.snapshot=snapshot;approachReceipt.requestID=snapshot.requestID
                end
            elseif nativeGap(old,snapshot,map) then
                local now=call(GetTime)
                if finite(now) then
                    old.nativeGapAt=old.nativeGapAt or now
                    if markerGap.arm(old,snapshot,map,raw,z,positiveXY) then
                        -- The same committed signed chain can be trimmed
                        -- through fresh exact physical floor/projection proof.
                        current,checked=true,true
                    else
                        old.markerGapActive=nil
                        active=nil
                        local brief=now>=old.nativeGapAt and now-old.nativeGapAt<=1.8
                        return true,origin,nil,old.selected,brief and "loading" or "objective_missing",raw
                    end
                end
            end
        end
        if current and not checked then current=targetCurrent(old) end
        -- A refused owner receipt must not merely skip floor validation
        -- and then reuse a suffix if a later native read succeeds.
        if current then
            local last=old.nodes and old.nodes[#old.nodes]
            local live,tail
            if old.generic and bodyConcordant(w,x,y,map,raw) and not transit then
                live=goal(D,old.genericStand,false,old.genericStand.z,true)
                if live and (live.r.cave or #rows(D,live.i,live.j)~=1) then live=nil end
            elseif not old.generic then
                local cave,bound
                live,cave,bound,tail=resolveRouteGoal(D,quest,source,old.selected,map,transit)
            end
            local exactFloor
            if tail or old.eventTerminal then
                exactFloor=terminalEventChain(old,live,tail)
            else
                exactFloor=last and live and live.id==last.id and live.x==last.x and live.y==last.y
                    and live.z==last.z and D.edgePolicy(live.x,live.y,live.x,live.y)
            end
            if not exactFloor then current=false;done=nil end
        end
        if current and targetCurrent(old) then
            if not old.markerGapActive then old.nativeGapAt=nil end
            local path,wait=suffix(old,start,x,y,z)
            if wait=="projection" then
                -- The exact owner, terminal floor and current physical
                -- position on the chain are already proved. A chart
                -- conversion gap is not a terrain failure; do not solve
                -- the same chain again or paint unverifiable geometry.
                if active and active~=old and same(active,old) then active=nil end
                if old.ordinary then return end
                return true,origin,nil,old.selected,"projection",raw
            end
            if path then
                if active and active~=old and same(active,old) then active=nil end
                if old.ordinary then return end
                if not old.markerGapActive or markerGap.native(old,false) then markerGap.capture(old,z,positiveXY) end
                return true,origin,path,old.selected,nil,raw
            end
            -- No connecting segment is invented. Keep the certified chain
            -- privately while a genuine off-corridor position replans.
            if not start then return true,origin,nil,old.selected,"position",raw end
        else done=nil end
    elseif old then done=nil end
    -- A currently usable committed suffix has priority over any private
    -- replan. Otherwise hold the eligible offmesh scan instead of
    -- replacing its exact origin with each newly observed source cell.
    if pendingApproach and active==pendingApproach then
        return true,origin,nil,active.original,"planning",raw
    end
    local actual,targets
    if transit and target then actual,targets=quest,{target}
    elseif snapshot and snapshot.id==quest and snapshot.source==source then actual,targets=snapshot.id,snapshot.candidates
    elseif source~="guide" and source~="waypoint" then actual,targets=call(AT.GetFocusedQuestRouteTargets,map) end
    if actual~=quest or type(targets)~="table" then retireActiveGeneric();return inside and true or nil,origin,nil,nil,"interior" end
    if #targets>64 then retireActiveGeneric();return inside and true or nil,origin,nil,nil,"budget",raw end
    if not start then retireActiveGeneric();return inside and true or nil,origin,nil,nil,"position" end
    local goals,keys={},{}
    local eventKillScope
    local cave,ambiguous=false,false
    local first
    local function add(list,approach)
        for i,p in ipairs(list or {}) do
            if i>64 then break end
            if pointOK(p) then
                first=first or p
                local g,c,bound,terminal=resolveRouteGoal(D,quest,source,p,map,transit)
                cave=cave or c or bound
                ambiguous=ambiguous or (not g and (c or bound))
                if g and dist(start,g)<=(transit and 10000 or 2500) then
                    local t=floorBindings[quest] and floorBindings[quest].trigger
                    local eventKillBound=not transit and t and t.completedKills
                        and (not t.terminalEdge or terminal)
                        and currentCaveObjectiveScope(quest,source,p)==true or nil
                    if eventKillBound then eventKillScope=true end
                    local item=floorBindings[quest]
                    local nativeItemBound=not transit and item and (item.currentOnly or item.stockSingleton or item.stockMulti) and bound
                        and currentCaveObjectiveScope(quest,source,p)==true or nil
                    goals[#goals+1]={node=g,point=p,approach=approach or p.approach,eventKillBound=eventKillBound,nativeItemBound=nativeItemBound,eventTerminal=terminal}
                    keys[#keys+1]=p.map..":"..p.x..":"..p.y..":"..g.id..(terminal and ":edge:"..terminal.id or "")
                end
            end
        end
    end
    add(targets,false)
    -- Recorded approach candidates are not equivalent to the objective.
    -- Use them only when no eligible exact goal survived the floor checks.
    if #goals==0 and snapshot and not ambiguous and #(snapshot.approaches or {})<=64 then add(snapshot.approaches,true) end
    local generic=not transit and not inside and not cave and not ambiguous
        and genericTarget(snapshot,D,quest,source,start,map,raw,x,y)
    -- Check an existing candidate before scheduling another normal solve.
    -- The receipt is bound to the exact native snapshot and original
    -- start cell; progress along a committed approach remains a suffix.
    local genericCtx
    local pinOwner,pinEpoch
    if source=="waypoint" then pinOwner,pinEpoch=call(AT.GetSignedOverviewPinEpoch) end
    if generic then
        approachProspect={quest=quest,source=source,snapshot=snapshot,start=start.id,point=generic}
        genericCtx={D=D,world=w,side=side,map=map,quest=quest,source=source,start=start,
            goals={},selected=generic,original=generic,generic=true,
            key=tostring(snapshot.requestID)..":generic:"..generic.map..":"..generic.x..":"..generic.y,
            snapshot=snapshot,character=AT.char,settings=AT.db,raw=raw,
            goalKey=":generic:"..generic.map..":"..generic.x..":"..generic.y,
            guid=guid,maps=C_Map,log=C_QuestLog,stock=C_SuperTrack,nav=AT.GetWalkingNavigationID,
            pinOwner=pinOwner,pinEpoch=pinEpoch,
            nativeRead=C_QuestLog and C_QuestLog.GetNextWaypoint,nativeScoped=C_QuestLog and C_QuestLog.GetNextWaypointForMap,
            waypointRead=C_Map and C_Map.GetUserWaypoint,hasPin=C_Map and C_Map.HasUserWaypoint}
        stampTerrain(genericCtx)
        approachProspect.context=genericCtx
        if same(done,genericCtx) then
            local path=targetCurrent(done) and suffix(done,start,x,y,z)
            if path then retireActiveGeneric();return true,origin,path,done.selected,nil,raw end
            if not targetCurrent(done) then done=nil end
        end
        if same(active,genericCtx) and active.start.id==start.id then return true,origin,nil,generic,"planning",raw end
    end
    if active and active.generic and (not same(active,genericCtx) or active.start.id~=start.id) then retireActiveGeneric() end
    local receipt=genericCtx and approachReceipt
    local canOffer=receipt and receipt.requestID==snapshot.requestID and receipt.quest==quest and receipt.source==source
        and receipt.side==side and receipt.world==w and receipt.map==map and receipt.start==start.id
        and receipt.character==AT.char and receipt.settings==AT.db and owns(receipt.context) and call(receipt.snapshot.current)==true
    local function offer()
        if not canOffer then return end
        if same(failed,genericCtx) and failed.start.id==start.id then return end
        if not same(active,genericCtx) then
            genericCtx.motionOffmesh=receipt.motionOffmesh==true
            receipt.context=genericCtx;schedule(genericCtx)
        end
        return true,origin,nil,generic,"planning",raw
    end
    if #goals==0 then
        local handled,o,path,p,reason,chart=offer()
        if handled then return handled,o,path,p,reason,chart end
        return (inside or cave or transit) and true or nil,origin,nil,first,(ambiguous and "floor_unknown" or "interior")
    end
    -- If a candidate is an explicitly supported cave objective, never
    -- silently substitute a different surface when its layer is ambiguous.
    if ambiguous and cave and not inside then
        local anyCave=false;for _,g in ipairs(goals) do if g.node.r.cave then anyCave=true;break end end
        if not anyCave then return true,origin,nil,first,"floor_unknown",raw end
    end
    table.sort(keys)
    local goalKey=table.concat(keys,"|")
    local key=(snapshot and tostring(snapshot.requestID) or transitKey and tostring(transitKey)..":"..tostring(transitJob) or "")..goalKey
    local ctx={D=D,world=w,side=side,map=map,raw=raw,quest=quest,source=source,start=start,goals=goals,selected=goals[1].point,key=key,goalKey=goalKey,snapshot=snapshot,eventKillScope=eventKillScope,eventKillBound=goals[1].eventKillBound,nativeItemBound=goals[1].nativeItemBound,transitKey=transitKey,transitJob=transitJob,character=AT.char,settings=AT.db,pinOwner=pinOwner,pinEpoch=pinEpoch,
        guid=guid,maps=C_Map,log=C_QuestLog,stock=C_SuperTrack,nav=AT.GetWalkingNavigationID,
        nativeRead=C_QuestLog and C_QuestLog.GetNextWaypoint,nativeScoped=C_QuestLog and C_QuestLog.GetNextWaypointForMap,
        waypointRead=C_Map and C_Map.GetUserWaypoint,hasPin=C_Map and C_Map.HasUserWaypoint}
    stampTerrain(ctx)
    if transit and quest==-1 and source=="waypoint" and transitKey and not active and not done
        and #goals==1 and type(AT.TakeFixedLiftPreparedDryPath)=="function" then
        local take=AT.TakeFixedLiftPreparedDryPath
        local prepared=call(take,transitKey,transitJob,ctx.selected)
        local nodes=type(prepared)=="function" and call(prepared,ctx)
        if nodes and type(nodes)=="table" and #nodes>0 and not active and not done
            and AT.TakeFixedLiftPreparedDryPath==take and owns(ctx) and targetCurrent(ctx)
            and not active and not done then
            ctx.nodes=nodes;ctx.approach=goals[1].approach;ctx.ordinary=false
            done=ctx;failed=nil
            local path=suffix(done,start,x,y,z)
            if path and done==ctx and targetCurrent(ctx) and done==ctx then
                approachReceipt=nil
                return true,origin,path,ctx.selected,nil,raw
            end
            if done==ctx then done=nil end
        end
    end
    if same(done,ctx) then
        local path=targetCurrent(done) and suffix(done,start,x,y,z)
        if path then
            if not done.generic then approachReceipt=nil end
            if done.ordinary then return end
            if not done.markerGapActive or markerGap.native(done,false) then markerGap.capture(done,z,positiveXY) end
            return true,origin,path,done.selected,nil,raw
        end
        if not (done and targetCurrent(done)) then done=nil end
    end
    if same(failed,ctx) and failed.start.id==start.id then
        if failed.failure=="unreachable" then
            if genericCtx and approachProspect then approachProspect.exhaustiveLayered=true end
            local handled,o,path,p,reason,chart=offer()
            if handled then return handled,o,path,p,reason,chart end
        end
        return (inside or cave or transit) and true or nil,origin,nil,first,failed.failure or "unreachable"
    end
    if genericCtx and same(failed,genericCtx) and failed.start.id==start.id then
        return nil,origin,nil,first,failed.failure or "unreachable",raw
    end
    if not same(active,ctx) or dist(active.start,start)>30
        or active.start.layer~=start.layer and abs(active.start.z-start.z)>=8 then schedule(ctx) end
    return (inside or cave or transit or same(done,ctx) and not done.ordinary) and true or nil,origin,nil,first,"planning",raw
end
function AT.IsCavePathCurrent(path)
    if path and path.zephrasSourcePath then
        local z=path.zephrasContext
        if not z or not zephrasOwner(z) or z.cached~=path
            or call(AT.IsZephrasTransitApproachPathCurrent,path.zephrasSourcePath)~=true then return false end
        local X,Y,Z,W=call(UnitPosition,"player")
        local pose=path.caveProgress
        return finite(X) and finite(Y) and finite(Z) and W==2991 and pose
            and finite(pose.x) and finite(pose.y) and finite(pose.z)
            and (X-pose.x)^2+(Y-pose.y)^2<=.10^2 and abs(Z-pose.z)<=.10
            and zephrasState==z and z.cached==path or false
    end
    local ctx=path and path.caveContext
    if not ctx or not owns(ctx) then return false end
    local D,x,y,z,w,side,raw,map,_,_,positiveXY=sample()
    if D~=ctx.D or w~=ctx.world or side~=ctx.side or map~=ctx.map then return false end
    if ctx.markerGapActive and (not finite(z) or z==0 or raw~=ctx.raw or positiveXY~=true) then return false end
    local pose=path.caveProgress
    -- A provider can change after the suffix was serialized but before
    -- either canvas validates the published path. Reject only that stale
    -- geometry; the next refresh may safely re-serialize the same nodes.
    if pose and not sameProjectionProvider(path.caveGeometry) then return false end
    if path.thirdChartLayered then
        if ctx.cached~=path or not ctx.cachedGeometry or not ctx.cachedGeometry.thirdProof
            or not thirdGeometryCurrent(ctx,ctx.cachedGeometry) then return false end
    end
    if ctx.generic and (done~=ctx or not bodyConcordant(w,x,y,map,raw)) then return false end
    if pose then
        if done~=ctx then return false end
        local horizontal=(x-pose.x)^2+(y-pose.y)^2
        if horizontal>.10^2 then return false end
        if not finite(z) then
            -- A canvas can validate a cached path without another planner
            -- sample. Do not let equal nil heights bypass the bounded
            -- continuity receipt or admit a different overlapping layer.
            local scope=side..":"..tostring(AT.char)..":"..map
            local start=snap(D,x,y,nil,scope)
            local live=start and progress(ctx,start,x,y,nil)
            if not live or live.index~=pose.index or abs(live.fraction-pose.fraction)>.01 then return false end
        end
        if z~=pose.z then
            -- Native body reads in one paint pass can advance by a few
            -- millimeters along a signed slope. Require an ordinary
            -- current XYZ and the same exact reciprocal source edge;
            -- no newly selected floor or extrapolated connector.
            if ctx.cached~=path or not finite(z) or not finite(pose.z)
                or horizontal+(z-pose.z)^2>.10^2 then return false end
            if ctx.source=="waypoint" then
                if C_Map.GetUserWaypoint~=ctx.waypointRead or C_Map.HasUserWaypoint~=ctx.hasPin then return false end
            elseif not ctx.transitKey and (not C_QuestLog or C_QuestLog.GetNextWaypoint~=ctx.nativeRead
                or C_QuestLog.GetNextWaypointForMap~=ctx.nativeScoped) then return false end
            local live=progress(ctx,nil,x,y,z)
            if not live or live.index~=pose.index then return false end
        end
        if not targetCurrent(ctx) or not sameProjectionProvider(path.caveGeometry) then return false end
        if ctx.eventTerminal and (done~=ctx or ctx.cached~=path or not owns(ctx)
            or done~=ctx or ctx.cached~=path) then return false end
        if ctx.markerGapActive then
            local X,Y,Z,W=call(ctx.bodyReader,"player")
            if not (finite(X) and finite(Y) and finite(Z) and finite(pose.z) and W==ctx.world
                and (X-pose.x)^2+(Y-pose.y)^2+(Z-pose.z)^2<=.10^2 and done==ctx
                and ctx.cached==path and call(ctx.chartReader,"player")==ctx.raw) then return false end
        end
        return true
    end
    local scope=side..":"..tostring(AT.char)..":"..map
    local start=snap(D,x,y,z,scope)
    if ctx.generic and (done~=ctx or not bodyConcordant(w,x,y,map,raw) or not start or start.r.cave) then return false end
    return start and start.id==path.firstNode and targetCurrent(ctx) or false
end

-- Immutable display-only receipt captured solely after the ordinary native
-- objective chain and exact current physical layer have been validated.
-- This can outlive solver retirement; it cannot publish or advance a path.
function AT.CapturePersistentCaveDisplayInk(path,quest,source,goal)
    local ctx=path and path.caveContext
    local r=ctx and ctx.markerReceipt
    local g=path and path.caveGeometry
    local pose=path and path.caveProgress
    local pin=source=="waypoint" and quest==-1
    local native=ctx and exactNative(ctx)
    local pinEpoch=AT.GetSignedOverviewPinEpoch
    local hasPin=ctx and ctx.hasPin
    local rawPin=ctx and ctx.waypointRead
    local fixed,muter,fixedPin
    local fixedProvider=AT.CaptureFixedLiftApproachInk
    if pin and ctx and ctx.transitKey and ctx.pinOwner and finite(ctx.pinEpoch)
        and ctx.map==ctx.raw and ctx.maps==C_Map
        and C_Map.GetUserWaypoint==rawPin and C_Map.HasUserWaypoint==hasPin and call(hasPin)==true
        and path.transitLeg==true and not ctx.generic then
        local raw=call(rawPin)
        if clean(raw) and type(raw)=="table" and finite(raw.uiMapID) and clean(raw.position) and raw.position then
            local u,v=call(raw.position.GetXY,raw.position)
            if finite(u) and finite(v) then
                local p={map=raw.uiMapID,x=u,y=v}
                if pointOK(p) then
                    fixedPin=p
                    fixed,muter=call(fixedProvider,ctx.transitKey,ctx.transitJob,goal,fixedPin)
                end
            end
        end
        if type(fixed)~="function" or type(muter)~="function" or call(IsIndoors)~=false then fixed,muter,fixedPin=nil,nil,nil end
    end
    if not (ctx and g and pose and (fixed or pin and native and native.evidence=="native-pin"
        and ctx.snapshot.phase=="pin" and ctx.snapshot.chart==ctx.raw and ctx.snapshot.map==ctx.map
        and ctx.map==ctx.raw and ctx.pinOwner and finite(ctx.pinEpoch)
        and not (ctx.ordinary or ctx.generic or ctx.transitKey or ctx.approach or ctx.eventKillScope)
        or not pin and r and markerGap.scope(ctx,true))
        and ctx.cached==path and ctx.quest==quest and ctx.source==source
        and pointOK(goal) and goal.map==ctx.map and ctx.selected
        and goal.x==ctx.selected.x and goal.y==ctx.selected.y
        and not (path.thirdChartLayered or path.genericApproach or not fixed and (path.transitLeg or path.caveApproach)
            or path.zephrasSourcePath or ctx.eventTerminal)
        and finite(pose.x) and finite(pose.y) and finite(pose.z) and pose.z~=0
        and call(AT.IsCavePathCurrent,path)==true) then return end
    local map,u,v=goal.map,goal.x,goal.y
    local standZ=fixed and goal.z or nil
    if fixed and (not finite(standZ) or ctx.selected.z~=standZ) then return end
    local points,costs,yards=path.waypoints,path.cumulativeYards,path.yards
    local x,y,z=pose.x,pose.y,pose.z
    local nodes=ctx.nodes
    local indoor=call(IsIndoors)
    local indoorIndex
    -- The indoor flag may legitimately change while following this
    -- already signed chain across its entrance. During a missing body
    -- sample, native XY can witness only a compatible old chain location,
    -- never a new floor or route. Index old source cells once, lazily.
    local function entranceMatches(wanted,bodyX,bodyY)
        if type(wanted)~="boolean" or rawequal(nodes,ctx.nodes)~=true then return false end
        if wanted==indoor then return true end
        local ok,vec=pcall(ctx.positionReader,ctx.map,"player")
        if not ok or not clean(vec) or not vec then return false end
        local U,V=call(vec.GetXY,vec)
        local p={map=ctx.map,x=U,y=V}
        local W,X,Y=project(p)
        if W~=ctx.world or not finite(X) or not finite(Y)
            or finite(bodyX) and finite(bodyY) and (bodyX-X)^2+(bodyY-Y)^2>1 then return false end
        local back=inverse(W,X,Y,ctx.map)
        if not back or abs(back.x-U)>.000001 or abs(back.y-V)>.000001 then return false end
        if not indoorIndex then
            local index={}
            for k=math.max(1,pose.index-1),#nodes do
                local n=nodes[k]
                local key=n.i..":"..n.j
                local list=index[key] or {};index[key]=list;list[#list+1]=k
            end
            indoorIndex=index
        end
        local i,j=indices(ctx.D,X,Y)
        local function matchesNode(n)
            return n and n.r and (n.r.cave==true)==wanted
                and (X-n.x)^2+(Y-n.y)^2<=1.25^2
        end
        local function matchesEdge(a,b)
            if not (a and b and a.r and b.r and ((a.r.cave==true)==wanted or (b.r.cave==true)==wanted)) then return false end
            local d
            for k=1,8 do if b.i-a.i==dx[k] and b.j-a.j==dy[k] then d=k;break end end
            if not d then return false end
            local forward,advisory=edge(a.r,d,b.layer)
            local reverse,backward=edge(b.r,opp[d],a.layer)
            if not forward or not reverse or advisory or backward then return false end
            local A,B=b.x-a.x,b.y-a.y
            local l=A*A+B*B
            if l<=0 then return false end
            local f=(A*(X-a.x)+B*(Y-a.y))/l
            return f>=0 and f<=1 and (X-a.x-A*f)^2+(Y-a.y-B*f)^2<=1.25^2
        end
        for di=-1,1 do for dj=-1,1 do
            local list=indoorIndex[(i+di)..":"..(j+dj)]
            if list then for _,k in ipairs(list)do
                if matchesNode(nodes[k]) or matchesEdge(nodes[k],nodes[k+1])
                    or k>1 and matchesEdge(nodes[k-1],nodes[k]) then return true end
            end end
        end end
        return false
    end
    local version,build=call(GetBuildInfo)
    local nav=AT.GetWalkingNavigationID
    local current=AT.IsCavePathCurrent
    local provider=AT.CapturePersistentCaveDisplayInk
    local function targetCurrentOnly()
        if pin then
            if fixed and AT.CaptureFixedLiftApproachInk~=fixedProvider then return false end
            local targetMap,targetX,targetY=map,u,v
            if fixed then targetMap,targetX,targetY=fixedPin.map,fixedPin.x,fixedPin.y end
            if not (AT.GetSignedOverviewPinEpoch==pinEpoch and C_Map.HasUserWaypoint==hasPin
                and C_Map.GetUserWaypoint==rawPin and call(hasPin)==true) then return false end
            local owner,epoch=call(pinEpoch)
            local ok,raw=pcall(rawPin)
            if not (clean(owner) and rawequal(owner,ctx.pinOwner) and finite(epoch) and epoch==ctx.pinEpoch
                and ok and clean(raw) and type(raw)=="table" and finite(raw.uiMapID) and raw.uiMapID==targetMap
                and clean(raw.position) and raw.position) then return false end
            local a,b=call(raw.position.GetXY,raw.position)
            local currentOwner,currentEpoch=call(pinEpoch)
            return finite(a) and finite(b) and a==targetX and b==targetY
                and clean(currentOwner) and rawequal(currentOwner,owner) and finite(currentEpoch)
                and currentEpoch==epoch and call(hasPin)==true
                and (not fixed or AT.CaptureFixedLiftApproachInk==fixedProvider and call(fixed)==true)
        end
        return rawequal(rawget(ctx.log,"GetQuestObjectives"),ctx.questObjectiveReader)
            and rawequal(rawget(ctx.log,"ReadyForTurnIn"),r.ready)
            and rawequal(rawget(ctx.log,"IsComplete"),r.complete)
            and call(markerGap.rows,ctx.log,quest,r.rows)==r.rows
            and markerGap.native(ctx,false,true)
    end
    if type(indoor)~="boolean" or version~="1.60.1" or build~="71619" and build~=71619 then return end
    if not targetCurrentOnly() then return end
    return function(candidate,id,kind,target)
        if not (candidate==path and id==quest and kind==source
            and pointOK(target) and target.map==map and target.x==u and target.y==v
            and ctx.selected and ctx.selected.map==map and ctx.selected.x==u and ctx.selected.y==v
            and (not fixed or target.z==standZ and ctx.selected.z==standZ)
            and path.caveContext==ctx and path.caveGeometry==g and rawequal(path.waypoints,points)
            and rawequal(path.cumulativeYards,costs) and path.yards==yards
            and path.caveProgress==pose and pose.x==x and pose.y==y and pose.z==z
            and path.navVersion=="NQT-current-layer-71542" and terrainCurrent(ctx)
            and sameProjectionProvider(g) and worldOK() and AT.char==ctx.character and AT.db==ctx.settings
            and AT.GetWalkingNavigationID==nav and AT.IsCavePathCurrent==current
            and AT.CapturePersistentCaveDisplayInk==provider
            and ctx.maps==C_Map and ctx.log==C_QuestLog and ctx.stock==C_SuperTrack
            and call(UnitGUID,"player")==ctx.guid and call(UnitFactionGroup,"player")==ctx.side
            and call(IsInInstance)==false and call(AT.GetWalkingTravelSuspension)==nil
            and UnitPosition==ctx.bodyReader and AT.GetIntegratedTransitGoal==ctx.transitReader
            and rawequal(rawget(ctx.maps,"GetBestMapForUnit"),ctx.chartReader)
            and rawequal(rawget(ctx.maps,"GetPlayerMapPosition"),ctx.positionReader)
            and targetCurrentOnly()) then return false end
        if ctx.transitReader and not fixed then
            local ok,a,b=pcall(ctx.transitReader,quest,source)
            if not ok or not clean(a) or not clean(b) or b~=nil and b~=false then return false end
        end
        local ok,raw=pcall(ctx.chartReader,"player")
        if not ok or not clean(raw) or raw~=nil and raw~=map then return false end
        local body,X,Y,Z,W=pcall(ctx.bodyReader,"player")
        if not body or not clean(X) or not clean(Y) or not clean(Z) or not clean(W)
            or X~=nil and not finite(X) or Y~=nil and not finite(Y) or Z~=nil and not finite(Z)
            or W~=nil and (not finite(W) or W~=ctx.world) then return false end
        local wanted=call(IsIndoors)
        if fixed and wanted~=false or not entranceMatches(wanted,X,Y) then return false end
        if fixed then
            -- A readable displacement during unknown elevation is new
            -- physical evidence, unlike a clean missing old pose. Do not
            -- keep the previous departure ink across that uncertainty.
            if finite(X) and finite(Y) and (X-x)^2+(Y-y)^2>.10^2 then return false end
            local ok,stock=pcall(ctx.positionReader,ctx.map,"player")
            if not ok or not clean(stock) then return false end
            if stock~=nil then
                local U,V=call(stock.GetXY,stock)
                if not finite(U) or not finite(V) then return false end
                local W,A,B=project({map=ctx.map,x=U,y=V})
                if W~=ctx.world or not finite(A) or not finite(B) or (A-x)^2+(B-y)^2>1 then return false end
            end
        end
        -- Existing pixels are not a claim about an unreadable current
        -- layer. A new positive physical pose must match the old signed
        -- pose before freezing; otherwise only a fresh route can draw.
        if finite(Z) and Z~=0 and abs(Z-z)>.10 then return false end
        if finite(X) and finite(Y) and finite(Z) and Z~=0 and finite(W)
            and ((X-x)^2+(Y-y)^2+(Z-z)^2>.10^2) then return false end
        return terrainCurrent(ctx) and sameProjectionProvider(g)
            and AT.char==ctx.character and AT.db==ctx.settings
            and targetCurrentOnly() and call(IsIndoors)==wanted
    end,fixedPin,muter
end

-- A measured Nearby owner can temporarily withdraw its public ID when
-- native proximity cannot be measured. Keep only the existing signed
-- layered ink, independently of planner publication, until the exact
-- ordinary rank/quest/target/body proof returns or truly changes.
function AT.CaptureCommittedLayeredRouteInk(path,quest,source,goal,owner,ownerCurrent)
    local ctx=path and path.caveContext
    local g=path and path.caveGeometry
    local pose=path and path.caveProgress
    local pin=source=="waypoint" and quest==-1
    local recorded=ctx and ctx.selected and ctx.selected.evidence=="recorded-objective"
    if not ((pin or source=="selected" or source=="nearby" or source=="watched" or source=="hud" or source=="order")
        and type(owner)=="function" and type(ownerCurrent)=="function"
        and ctx and g and pose and done==ctx and not active and not ctx.cancelled
        and ctx.cached==path and ctx.quest==quest and ctx.source==source
        and ctx.snapshot and ctx.snapshot.phase==(pin and "pin" or "objective") and ctx.snapshot.chart==ctx.raw
        and ctx.snapshot.map==ctx.map and ctx.raw==ctx.map and pointOK(goal) and goal.map==ctx.map
        and ctx.selected and ctx.selected.map==goal.map and ctx.selected.x==goal.x and ctx.selected.y==goal.y
        and not (ctx.ordinary or ctx.generic or ctx.transitKey or ctx.approach or ctx.eventTerminal or ctx.eventKillScope
            or path.thirdChartLayered or path.genericApproach or path.caveApproach or path.transitLeg or path.zephrasSourcePath)
        and finite(pose.x) and finite(pose.y) and finite(pose.z) and pose.z~=0
        and finite(g.index) and ctx.pathIndex and ctx.nodes and #ctx.nodes>=2
        and call(owner)==true and call(AT.IsCavePathCurrent,path)==true) then return end
    local version,build=call(GetBuildInfo)
    if version~="1.60.1" or build~="71619" and build~=71619 then return end
    local log,maps=ctx.log,ctx.maps
    local map,u,v=goal.map,goal.x,goal.y
    local general,scoped,held=ctx.nativeRead,ctx.nativeScoped,ctx.questHeldReader
    local pinEpoch,hasPin,rawPin=AT.GetSignedOverviewPinEpoch,ctx.hasPin,ctx.waypointRead
    local pinNative=pin and exactNative(ctx)
    if pin and not (pinNative and pinNative.evidence=="native-pin" and pinNative.map==map and pinNative.x==u and pinNative.y==v
        and ctx.pinOwner and finite(ctx.pinEpoch) and type(pinEpoch)=="function" and type(hasPin)=="function" and type(rawPin)=="function") then return end
    -- The selected signed endpoint was actually the same native marker
    -- at publication. A broader DB-only approximation gives no receipt.
    local classify=AT.ClassifyRouteObjectiveMarker
    local function stockMarker()
        if AT.ClassifyRouteObjectiveMarker~=classify or type(classify)~="function" then return end
        local ok,m,x,y=pcall(general,quest)
        local read,a,b=pcall(scoped,quest,map)
        return call(classify,map,u,v,ok,m,x,y,read,a,b)
    end
    if not pin and (type(general)~="function" or type(scoped)~="function") then return end
    local function marker()
        if pin then
            if AT.GetSignedOverviewPinEpoch~=pinEpoch or maps.HasUserWaypoint~=hasPin or maps.GetUserWaypoint~=rawPin
                or call(hasPin)~=true then return end
            local owner,epoch=call(pinEpoch)
            local ok,p=pcall(rawPin)
            if not (clean(owner) and rawequal(owner,ctx.pinOwner) and finite(epoch) and epoch==ctx.pinEpoch
                and ok and clean(p) and type(p)=="table" and finite(p.uiMapID) and p.uiMapID==map
                and clean(p.position) and p.position) then return end
            local x,y=call(p.position.GetXY,p.position)
            local owner2,epoch2=call(pinEpoch)
            if finite(x) and finite(y) and x==u and y==v and clean(owner2) and rawequal(owner2,owner)
                and finite(epoch2) and epoch2==epoch and call(hasPin)==true then return "current" end
            return
        end
        local kind=stockMarker()
        if kind=="current" or kind=="empty" then return kind end
    end
    local witnessed=marker()
    if not witnessed or not recorded and witnessed~="current" then return end
    local rowsReceipt,unfinished
    if pin then rowsReceipt,unfinished={},0 else rowsReceipt,unfinished=markerGap.rows(log,quest,nil,true) end
    if not rowsReceipt then return end
    local readRows,ready,complete=log.GetQuestObjectives,log.ReadyForTurnIn,log.IsComplete
    local observed=AT.GetObservedQuestObjectiveSpots
    local db=AT.NQTDB
    local sourceRows=db and {db.ObjectiveSpots,db.ObjectPickupApproaches,db.TargetedItemApproaches,db.ExactDuplicateApproaches,db.ExactObjectiveRouteFaction}
    local function sourcesCurrent()
        return AT.GetObservedQuestObjectiveSpots==observed and AT.NQTDB==db and db
            and db.ObjectiveSpots==sourceRows[1] and db.ObjectPickupApproaches==sourceRows[2]
            and db.TargetedItemApproaches==sourceRows[3] and db.ExactDuplicateApproaches==sourceRows[4]
            and db.ExactObjectiveRouteFaction==sourceRows[5]
    end
    local associated=false
    if (recorded or unfinished>1) and type(observed)=="function" and sourceRows then
        -- A clean blank multi-objective marker may only retain a prior
        -- native point when exact current typed objective evidence binds
        -- it to a single unfinished slot, with no competing nearby slot.
        local W,X,Y=project(goal)
        local _,_,bySlot=call(observed,quest,map,false,true,true,call(readRows,quest))
        local match,conflict,nearby
        if W==ctx.world and finite(X) and finite(Y) and clean(bySlot) and type(bySlot)=="table" and sourcesCurrent() then
            for i,points in pairs(bySlot)do
                if not finite(i) or i<1 or i>#rowsReceipt or not clean(points) or type(points)~="table" then conflict=true;break end
                for _,p in ipairs(points)do
                    if not clean(p) or type(p)~="table" then conflict=true;break end
                    local w,x,y=project({map=rawget(p,1),x=rawget(p,2),y=rawget(p,3)})
                    if w==W and finite(x) and finite(y) then
                        local d=(x-X)^2+(y-Y)^2
                        if d<=.25^2 and rowsReceipt[i][3]==false then
                            if match and match~=i then conflict=true end
                            match=i
                        end
                        if d<=8^2 and rowsReceipt[i][3]==false then
                            if nearby and nearby~=i then conflict=true end
                            nearby=i
                        end
                    end
                end
            end
        end
        associated=match~=nil and nearby==match and not conflict
        if markerGap.rows(log,quest,rowsReceipt,true)~=rowsReceipt or marker()~=witnessed then return end
    end
    -- A recorded objective requires independent current typed association
    -- even when its only unfinished row has no native waypoint at all.
    -- Native rows and exact source provider are never inferred from the
    -- solver's selected coordinate alone.
    if recorded and (not associated or not sourcesCurrent()) then return end
    local points,costs,yards,nodes,index=path.waypoints,path.cumulativeYards,path.yards,ctx.nodes,ctx.pathIndex
    local last=nodes[#nodes]
    local native=AT.GetWalkingNavigationID
    local terrain=ctx.D
    local mapsInfo,hit=maps.GetMapInfo,maps.GetMapInfoAtPosition
    local prior={x=pose.x,y=pose.y,z=pose.z,index=pose.index,fraction=pose.fraction,at=call(GetTime)}
    local private={D=ctx.D,nodes=nodes,pathIndex=index,progress=prior}
    local cachedIndex=g.index
    local function sameRows()
        return pin or log.GetQuestObjectives==readRows and log.ReadyForTurnIn==ready and log.IsComplete==complete
            and markerGap.rows(log,quest,rowsReceipt,true)==rowsReceipt
    end
    local function current()
        local V,B=call(GetBuildInfo)
        if not (V==version and B==build and ctx.D==terrain
            and ctx.nodes==nodes and ctx.pathIndex==index
            and path.waypoints==points and path.cumulativeYards==costs and path.yards==yards
            and path.caveContext==ctx and path.caveGeometry==g and terrainCurrent(ctx) and sameProjectionProvider(g)
            and ctx.character==AT.char and ctx.settings==AT.db and C_Map==maps and C_QuestLog==log and C_SuperTrack==ctx.stock
            and AT.GetWalkingNavigationID==native and UnitPosition==ctx.bodyReader and AT.GetIntegratedTransitGoal==ctx.transitReader
            and maps.GetBestMapForUnit==ctx.chartReader and maps.GetPlayerMapPosition==ctx.positionReader
            and maps.GetMapInfo==mapsInfo and maps.GetMapInfoAtPosition==hit
            and call(UnitGUID,"player")==ctx.guid and call(UnitFactionGroup,"player")==ctx.side
            and (pin or log.GetNextWaypoint==general and log.GetNextWaypointForMap==scoped and log.IsOnQuest==held
                and call(held,quest)==true and call(AT.IsQuestTurnInNavigation,quest)==false
                and call(AT.IsCompletedNativeQuestObjectivePoint,quest,map,u,v)==false)
            and call(ownerCurrent)==true and sameRows()) then return false end
        local m=marker()
        if recorded and (not associated or not sourcesCurrent()) then return false end
        if m~="current" and not (m=="empty"
            and (recorded or unfinished==1 or associated and sourcesCurrent())) then return false end
        if ctx.transitReader then
            local ok,a,b=pcall(ctx.transitReader,quest,source)
            if not ok or not clean(a) or not clean(b) or b~=nil and b~=false then return false end
        end
        local q=node(ctx.D,last.i,last.j,last.layer)
        return q and q.id==last.id and q.x==last.x and q.y==last.y and q.z==last.z
            and not q.r.blocked and terrainCurrent(ctx) and call(ownerCurrent)==true
    end
    return function(commit,expectedIndex,expectedFraction)
        if not current() then return end
        local D,x,y,z,w,side,raw,chart,origin,gap=sample()
        local chartMissing=false
        if not D and gap then
            -- The ordinary clean native chart gap does not authorize a
            -- planner chart. Reconstruct only the presentation position
            -- on this exact previously committed signed route, using a
            -- positive native body, same original provider identity, and
            -- the independent native parent-zone hit checked below.
            if not (gap.maps==maps and gap.best==ctx.chartReader and gap.body==ctx.bodyReader
                and gap.position==ctx.positionReader and finite(gap.x) and finite(gap.y)
                and finite(gap.z) and gap.z~=0 and gap.world==ctx.world) then return end
            side=call(UnitFactionGroup,"player")
            if side~=ctx.side then return end
            D,x,y,z,w=terrain,gap.x,gap.y,gap.z,gap.world
            D.baseReader,D.edgePolicy=call(AT.GetCaveWorldReaders,w)
            if type(D.baseReader)~="function" or type(D.edgePolicy)~="function" then return end
            origin=inverse(w,x,y,map)
            chart,chartMissing=map,true
        end
        if not (D==ctx.D and finite(x) and finite(y) and finite(z) and z~=0 and w==ctx.world and side==ctx.side
            and (raw==map or chartMissing and raw==nil) and chart==map and pointOK(origin) and origin.map==map) then return end
        -- Reject refused/opaque scoped XY even though sample() can retain
        -- an ordinary body-derived chart point. A positive stock echo
        -- must independently agree with the same physical body.
        local ok,stock=pcall(ctx.positionReader,map,"player")
        if not ok or not clean(stock) or chartMissing and stock==nil then return end
        if stock then
            local a,b=call(stock.GetXY,stock)
            local W,X,Y=project({map=map,x=a,y=b})
            if W~=w or not finite(X) or not finite(Y) or (X-x)^2+(Y-y)^2>1 then return end
        end
        local parent=w==0 and 1415 or 1414
        local m=call(mapsInfo,map);local parentPoint=inverse(w,x,y,parent)
        local parentHit=parentPoint and call(hit,parent,parentPoint.x,parentPoint.y)
        local function chartMatches(row)
            if not clean(row) or type(row)~="table" then return false end
            local id,kind,p=rawget(row,"mapID"),rawget(row,"mapType"),rawget(row,"parentMapID")
            return finite(id) and id==map and finite(kind) and kind==3 and finite(p) and p==parent
        end
        if not chartMatches(m) or not chartMatches(parentHit) then return end
        local previous=private.progress
        local now=call(GetTime)
        if not finite(now) or not finite(previous.at) or now<previous.at
            or (x-previous.x)^2+(y-previous.y)^2>20^2 then return end
        local start=snap(D,x,y,z,nil)
        if not start then
            -- A diagonal inter-cell sample can still fit the existing
            -- reciprocal edge, but never choose among plausible floors.
            local i,j=indices(D,x,y)
            local possible=0
            for _,r in ipairs(rows(D,i,j)or {})do
                local X,Y=pos(D,i,j,r)
                if (X-x)^2+(Y-y)^2<=6^2 and abs(r.z-z)<=3 then possible=possible+1 end
            end
            if possible>0 then return end
        end
        local p=progress(private,start,x,y,z)
        if not p or p.index<cachedIndex or p.index>=#nodes then return end
        local r=p.index-cachedIndex+1
        if r<1 or r>=#points or not finite(p.fraction) or p.fraction<0 or p.fraction>1 then return end
        if not current() then return end
        local X,Y,Z,W=call(ctx.bodyReader,"player")
        local chartOK,rawNow=pcall(ctx.chartReader,"player")
        if X~=x or Y~=y or Z~=z or W~=w or not chartOK or not clean(rawNow) or rawNow~=raw
            or ctx.D~=terrain or ctx.nodes~=nodes or not terrainCurrent(ctx) then return end
        if chartMissing then
            if not chartMatches(call(mapsInfo,map))
                or not chartMatches(call(hit,parent,parentPoint.x,parentPoint.y))
                or call(ownerCurrent)~=true then return end
            -- Native parent hit and owner callbacks can re-enter client
            -- state. Do not stage any ink from a pose that was current
            -- only before those final positive chart reads.
            local read,raw2=pcall(ctx.chartReader,"player")
            local A,B,C,W2=call(ctx.bodyReader,"player")
            if not read or not clean(raw2) or raw2~=raw or A~=x or B~=y or C~=z or W2~=w
                or ctx.D~=terrain or ctx.nodes~=nodes or not terrainCurrent(ctx) then return end
        end
        if commit then
            if r~=expectedIndex or p.fraction~=expectedFraction then return end
            private.progress=p
        end
        return origin,r,p.fraction
    end
end

function AT.CaptureLayeredNearbyOwnerGapInk(path,quest,source,goal,owner,unmeasured)
    if source~="nearby" then return end
    return AT.CaptureCommittedLayeredRouteInk(path,quest,source,goal,owner,unmeasured)
end

-- Multi-destination static ground cost provider for the transit planner.
-- It reads the exact same graph, but never promotes a hypothetical hub into
-- live player position, never publishes geometry and never writes a waypoint.
-- A static cost endpoint is evidence only when the native chart
-- projects and independently reads back the SAME normalized point.
-- A contradictory chart/world is unknown, not a zero cost, traversable
-- alternate floor, or evidence that two valid worlds are disconnected.
local function foreignCostChart(id)
    local row=call(C_Map and C_Map.GetMapInfo,id)
    local actual=clean(row) and type(row)=="table" and rawget(row,"mapID")
    return finite(actual) and actual~=id
end
local function costEndpoint(p,w,x,y)
    if not pointOK(p) then return end
    if w==nil then w,x,y=project(p) end
    if not finite(w) or not finite(x) or not finite(y) or foreignCostChart(p.map) then return end
    local q=inverse(w,x,y,p.map)
    if not q or abs(q.x-p.x)>.00001 or abs(q.y-p.y)>.00001 or foreignCostChart(p.map) then return end
    return {point={map=p.map,x=p.x,y=p.y},world=w,x=x,y=y}
end
local function requestTransitGroundCosts(from,targets,callback,stillCurrent,reverse,preferred,preparePath,strictPath)
    if not worldOK() or not pointOK(from) or type(targets)~="table"
        or type(callback)~="function" or not (C_Timer and C_Timer.After) then return end
    local maps=C_Map
    local function providerReceipt()
        return maps and {forward=maps.GetWorldPosFromMapPos,readback=maps.GetMapPosFromWorldPos,info=maps.GetMapInfo}
    end
    local function providersCurrent(r)
        return C_Map==maps and r and maps.GetWorldPosFromMapPos==r.forward
            and maps.GetMapPosFromWorldPos==r.readback and maps.GetMapInfo==r.info
    end
    local admittedProviders=providerReceipt()
    local w,x,y=project(from)
    if w==2991 then
        if reverse then callback({});return end
        local helper=AT.RequestZephrasTransitGroundCosts
        if type(helper)=="function" then return helper(from,targets,callback,stillCurrent) end
        callback({});return
    end
    local D=w and AT.NQTCaveWorlds and AT.NQTCaveWorlds[w]
    local side=call(UnitFactionGroup,"player")
    local guid,character,settings=call(UnitGUID,"player"),AT.char,AT.db
    local cancelled=false
    local function current()
        return not cancelled and worldOK() and call(UnitFactionGroup,"player")==side
            and call(UnitGUID,"player")==guid and AT.char==character and AT.db==settings and C_Map==maps
            and (not stillCurrent or call(stillCurrent)==true)
    end
    if stillCurrent and call(stillCurrent)~=true then return end
    if not D or (side~="Alliance" and side~="Horde") or type(guid)~="string" or guid=="" then callback({});return end
    local originReceipt=costEndpoint(from,w,x,y)
    if not originReceipt or not providersCurrent(admittedProviders) then if current() then callback({}) end;return end
    -- A forward current-player origin cannot masquerade as a hypothetical
    -- dry point just because sample() rejected a positively contradictory
    -- chart. Match the exact native map point both before and after an
    -- ordinary physical-body read, through the same live readers. Missing
    -- or protected body data grants no new conflict or floor authority.
    local function currentBodyConflict()
        if reverse then return false end
        local best,position,body=maps.GetBestMapForUnit,maps.GetPlayerMapPosition,UnitPosition
        local function matchingPoint()
            local map=call(best,"player")
            if map~=from.map then return false end
            local p=call(position,map,"player")
            local u,v=call(p and p.GetXY,p)
            return finite(u) and finite(v) and abs(u-from.x)<1e-7 and abs(v-from.y)<1e-7
        end
        if not matchingPoint() then return false end
        local X,Y,_,W=call(body,"player")
        if not finite(X) or not finite(Y) or not finite(W) or not matchingPoint()
            or C_Map~=maps or maps.GetBestMapForUnit~=best or maps.GetPlayerMapPosition~=position
            or UnitPosition~=body then return false end
        return W~=originReceipt.world or (X-originReceipt.x)^2+(Y-originReceipt.y)^2>1
    end
    if currentBodyConflict() or not providersCurrent(admittedProviders) then if current() then callback({}) end;return end
    local base,policy=call(AT.GetCaveWorldReaders,w)
    if not base or not policy then callback({});return end
    D.baseReader,D.edgePolicy=base,policy
    local function sourceGoal(p,endpoint)
        local n=goal(D,p,false,finite(p.z) and p.z or nil,true)
        local i,j=indices(D,endpoint.x,endpoint.y)
        return n and n.i==i and n.j==j and n or nil
    end
    local start=sourceGoal(from,originReceipt)
    -- The actual origin may be an overlapping bridge or cave floor.
    local live,X,Y,Z,W,_,_,M,origin=sample()
    if live==D and origin and origin.map==from.map and abs(origin.x-from.x)<1e-7 and abs(origin.y-from.y)<1e-7 then
        start=snap(D,X,Y,Z,side..":"..tostring(AT.char)..":"..M)
    end
    if not start or not policy(start.x,start.y,start.x,start.y) then callback({});return end
    local preparation=preparePath==true and not reverse and not preferred and w==1
        and #targets<=8 and live==D and origin and origin.map==from.map
        and finite(X) and finite(Y) and finite(Z) and Z~=0 and W==w
        and abs(origin.x-from.x)<1e-7 and abs(origin.y-from.y)<1e-7
        and call(maps.GetBestMapForUnit,"player")==from.map and bodyConcordant(w,X,Y,from.map,from.map)
        and not start.r.cave and not start.r.blocked
    local parents,parentCount,preparedTargets=preparation and {},0,preparation and {} or nil
    local prepFactory,prepAtlas,prepBase,prepHazards,prepTiles,prepIndex
    if preparation then
        prepFactory,prepAtlas,prepBase,prepHazards=terrainSources(D)
        prepTiles,prepIndex=D.tiles,D.index
    end
    local pending,result,remaining={}, {},0
    local endpoints={}
    local receipt=connectivityReceipt(D,start)
    local function endpointCurrent(r)
        local q=r and costEndpoint(r.point)
        if not q or q.world~=r.world or (q.x-r.x)^2+(q.y-r.y)^2>1 then return false end
        if r.world==w then
            local i,j=indices(D,r.x,r.y)
            local I,J=indices(D,q.x,q.y)
            if i~=I or j~=J then return false end
        end
        return true
    end
    local prepareCurrent,choosePrepared
    if preparation then
    prepareCurrent=function()
        if not current() or not preparation or not providersCurrent(admittedProviders)
            or not AT.NQTCaveWorlds or AT.NQTCaveWorlds[w]~=D or D.tiles~=prepTiles or D.index~=prepIndex then return false end
        local f,a,b,h=terrainSources(D)
        return f==prepFactory and a==prepAtlas and b==prepBase and h==prepHazards
    end
    local function materialize(chain)
        if not prepareCurrent() or #chain<1 or #chain>512 then return end
        local liveBase,livePolicy=call(prepFactory,w)
        if type(liveBase)~="function" or type(livePolicy)~="function" then return end
        D.baseReader,D.edgePolicy=liveBase,livePolicy
        local nodes={}
        for i,k in ipairs(chain) do
            local l=k%64;local cell=floor(k/64);local j=cell%(D.ny*N);local x=floor(cell/(D.ny*N))
            local n=node(D,x,j,l)
            if not n or n.id~=k or n.r.blocked or n.r.cave then return end
            local a=nodes[i-1]
            if a then
                local direction
                for q=1,8 do if n.i-a.i==dx[q] and n.j-a.j==dy[q] then direction=q;break end end
                if not direction then return end
                local f,uncertain=edge(a.r,direction,n.layer)
                local b,back=edge(n.r,opp[direction],a.layer)
                -- Numeric cost evidence alone does not authorize a path.
                -- Require the same exact reciprocal non-advisory dry edge
                -- and current directional faction policy as the solver.
                if not f or not b or uncertain or back or not livePolicy(a.x,a.y,n.x,n.y) then return end
            end
            nodes[i]={id=n.id,i=n.i,j=n.j,layer=n.layer,x=n.x,y=n.y,z=n.z,r=n.r,advisoryFromPrevious=false}
        end
        if prepareCurrent() then return nodes end
    end
    choosePrepared=function(index)
        local history=parents;parents=nil
        local endID=preparedTargets and preparedTargets[index];preparedTargets=nil
        if not history or not finite(endID) or not finite(result[index]) or not endpointCurrent(endpoints[index])
            or not receiptCurrent(D,receipt) or not prepareCurrent() then return end
        local reversed,seen={},{}
        local k=endID
        while k and #reversed<512 and not seen[k] do
            reversed[#reversed+1]=k;seen[k]=true
            if k==start.id then break end
            k=history[k]
        end
        if reversed[#reversed]~=start.id then return end
        local chain={};for i=#reversed,1,-1 do chain[#chain+1]=reversed[i] end
        -- Check the selected chain now and again on actual transit
        -- publication; only IDs, not all speculative candidate geometry,
        -- survive between those two exact current native receipts.
        if not materialize(chain) then return end
        local initialID,finalID=start.id,endID
        local used=false
        return function(ctx)
            if used then return end;used=true
            if not (ctx and ctx.quest==-1 and ctx.source=="waypoint" and ctx.transitKey
                and ctx.D==D and ctx.world==w and ctx.raw==from.map and ctx.map==from.map
                and ctx.start and ctx.start.id==initialID and #ctx.goals==1 and ctx.goals[1].node.id==finalID
                and owns(ctx) and targetCurrent(ctx) and prepareCurrent()) then return end
            local nodes=materialize(chain)
            if nodes and owns(ctx) and targetCurrent(ctx) and prepareCurrent() then return nodes end
        end
    end
    end
    local function deliver()
        if not current() then return end
        -- The source-world search is independent of native projection.
        -- Equivalent replacement readers are allowed only after the
        -- same endpoints read back under one stable current epoch.
        local provedProviders=providerReceipt()
        if not endpointCurrent(originReceipt) or not receiptCurrent(D,receipt) then
            if current() then callback({}) end;return
        end
        -- Recheck only completed result slots once, not each search
        -- slice. A lost individual endpoint does not invalidate other
        -- independently proven targets in this same query.
        for i in pairs(result) do if not endpointCurrent(endpoints[i]) then result[i]=nil end end
        if current() then
            if providersCurrent(provedProviders) then
                if parents and prepareCurrent() then callback(result,choosePrepared) else callback(result) end
            else callback({}) end
        end
    end
    local lx,ly,lz,hx,hy,hz
    for i,p in ipairs(targets) do
        if i>120 then break end
        local endpoint=costEndpoint(p)
        endpoints[i]=endpoint
        local W=endpoint and endpoint.world
        if finite(W) and W~=w then result[i]=false
        elseif W==w then
            local n=sourceGoal(p,endpoint)
            if n and policy(n.x,n.y,n.x,n.y) then
                if n.id==start.id then result[i]=0;if preparedTargets then preparedTargets[i]=start.id end
                elseif separated(receipt,n) then result[i]=false
                else
                    local g=pending[n.id]
                    if not g then
                        g={node=n,indices={}};pending[n.id]=g;remaining=remaining+1
                        lx,ly,lz=lx and min(lx,n.x) or n.x,ly and min(ly,n.y) or n.y,lz and min(lz,n.z) or n.z
                        hx,hy,hz=hx and math.max(hx,n.x) or n.x,hy and math.max(hy,n.y) or n.y,hz and math.max(hz,n.z) or n.z
                    end
                    g.indices[#g.indices+1]=i
                end
            end
        end
    end
    if not providersCurrent(admittedProviders) then if current() then callback({}) end;return end
    -- A local arrival stand is only a feasibility witness within the
    -- exact berth radius; no optimal or final walking route is displayed.
    -- Once any reverse source path is proven, avoid the remaining budget
    -- on unmodeled coincident deck floors. Track this in O(1) per visit.
    local preferredFound=false
    if preferred then
        for i=1,math.min(120,#targets) do
            if finite(result[i]) then preferredFound=true;break end
        end
    end
    if remaining==0 or preferredFound then deliver();return end
    local heap,best={}, {[start.id]=0}
    local function lower(n)
        if remaining<=8 then
            local v=math.huge
            for _,g in pairs(pending) do v=min(v,dist(n,g.node)) end
            return v
        end
        local x=math.max(0,lx-n.x,n.x-hx);local y=math.max(0,ly-n.y,n.y-hy);local z=math.max(0,lz-n.z,n.z-hz)
        return sqrt(x*x+y*y+z*z)
    end
    push(heap,{node=start,g=0,f=lower(start)})
    local visits=0
    local startedAt=call(GetTime)
    local function tick()
        if not current() then return end
        local now=call(GetTime)
        -- A speculative high-level query cannot occupy unlimited frames.
        -- Unfinished target slots remain unknown, never false unreachable.
        if finite(now) and finite(startedAt) and now>=startedAt and now-startedAt>=3 then deliver();return end
        -- Give a player-visible route priority over hypothetical transit
        -- estimates, so simultaneous job slices do not multiply frame time.
        if active then C_Timer.After(.05,tick);return end
        local began=call(debugprofilestop)
        for work=1,80 do
            if remaining==0 or preferredFound then deliver();return end
            if #heap==0 then
                for _,g in pairs(pending) do for _,i in ipairs(g.indices) do result[i]=false end end
                deliver();return
            end
            if visits>=100000 then deliver();return end -- unknown, never false
            local e=pop(heap);local a=e.node
            if best[a.id]==e.g then
                visits=visits+1
                local g=pending[a.id]
                if g then
                    for _,i in ipairs(g.indices) do result[i]=e.g;if preparedTargets then preparedTargets[i]=a.id end end
                    pending[a.id]=nil;remaining=remaining-1
                    if preferred then preferredFound=true end
                end
                if preferredFound then deliver();return end
                local function step(d,l)
                    local b=node(D,a.i+dx[d],a.j+dy[d],l)
                    if not b or not edge(b.r,opp[d],a.layer) then return end
                    if preparation and strictPath==true then
                        local f,u=edge(a.r,d,l);local g,v=edge(b.r,opp[d],a.layer)
                        if not f or not g or u or v or a.r.cave or b.r.cave or a.r.blocked or b.r.blocked then return end
                    end
                    -- Arrival queries start at the exact native destination
                    -- and traverse reciprocal graph edges backwards. Test
                    -- the *forward* stand-to-destination faction policy
                    -- in reversed argument order; never assume symmetry.
                    if reverse and not policy(b.x,b.y,a.x,a.y)
                        or not reverse and not policy(a.x,a.y,b.x,b.y) then return end
                    local cost=e.g+dist(a,b)
                    if not best[b.id] or cost<best[b.id] then
                        best[b.id]=cost
                        if parents then
                            if parents[b.id]==nil then parentCount=parentCount+1 end
                            if parentCount>8192 then parents,preparedTargets=nil,nil
                            else parents[b.id]=a.id end
                        end
                        push(heap,{node=b,g=cost,f=cost+lower(b)})
                    end
                end
                if remaining>0 then
                    for d=1,8 do if has(a.r.mask,d) then step(d,0) end end
                    for _,v in ipairs(a.r.extra) do step(v[1],v[2]) end
                end
            end
            local now=work%4==0 and call(debugprofilestop)
            if now and began and now-began>=.95 then break end
        end
        C_Timer.After(0,tick)
    end
    C_Timer.After(0,tick)
    return function()cancelled=true end
end
function AT.RequestTransitGroundCosts(from,targets,callback,stillCurrent,preparePath,strictPath)
    return requestTransitGroundCosts(from,targets,callback,stillCurrent,false,false,preparePath,strictPath)
end
-- One ranked reverse query proves the actual *forward* path cost from
-- each possible local arrival stand to the unchanged native destination.
-- Keep ordinary public ground cost semantics and external custom
-- directional providers unchanged.
function AT.RequestTransitArrivalCosts(goal,stands,callback,stillCurrent)
    return requestTransitGroundCosts(goal,stands,callback,stillCurrent,true,true)
end

-- An exact transport stand may sit on a signed raised platform above
-- an explicitly blocked lower record. It is still a unique *walkable*
-- dry floor if every other record is blocked. Never choose between two
-- traversable floors, even if one is subterranean.
local function uniqueTransportSurface(rr)
    local found
    for _,r in ipairs(rr or {}) do
        if not r.blocked then
            if found or r.cave then return end
            found=r
        end
    end
    return found
end

-- A projected nearby boarding coordinate is not proof of standing on
-- its source dry floor. End an approach only at the same independently
-- selected exact source node, live chart/body, height, and faction policy.
-- Exact native taxi-node footprint only: no nearest-cell guess. A
-- known taxi directory point may be serialized as its one represented
-- dry source cell, preserving the actual native booking endpoint separately.
function AT.GetTransitTaxiDryStand(point,withExactComponent)
    if not worldOK() or not pointOK(point) or not ordinaryRouteChart(point.map) then return end
    local info=call(C_Map.GetMapInfo,point.map)
    if not info or info.mapType~=3 then return end
    local side=call(UnitFactionGroup,"player")
    if side~="Alliance" and side~="Horde" then return end
    local w,x,y=project(point)
    local D=w and AT.NQTCaveWorlds and AT.NQTCaveWorlds[w]
    if not D then return end
    local base,policy=call(AT.GetCaveWorldReaders,w)
    if type(base)~="function" or type(policy)~="function" then return end
    D.baseReader,D.edgePolicy=base,policy
    local n=goal(D,point,false,nil,true)
    if not n or n.r.cave or not D.edgePolicy(n.x,n.y,n.x,n.y)
        or (n.x-x)^2+(n.y-y)^2>12^2 then return end
    local result=inverse(w,n.x,n.y,point.map)
    if not result then return end
    result.z,result.layer,result.name,result.id=n.z,n.layer,point.name,point.id
    -- Same-chart lift approaches need independent proof that both ends
    -- are on the signed exact (not layer-collapsed) component. The normal
    -- taxi/portal dry resolver does not pay for this optional label.
    if withExactComponent==true then
        local receipt=connectivityReceipt(D,n)
        local reader,id=exactReceipt(receipt)
        if not reader or not finite(id) then return end
        result.component=id
    end
    return result
end

function AT.IsTransitDryStandReached(stand)
    if not pointOK(stand) then return false end
    local D,x,y,z,w,side,raw,map=sample()
    if not D or raw~=map or map~=stand.map or not bodyConcordant(w,x,y,map,raw) then return false end
    local W,X,Y=project(stand)
    if W~=w or not finite(X) or not finite(Y) or (X-x)^2+(Y-y)^2>2^2 then return false end
    local target=goal(D,stand,false,finite(stand.z) and stand.z or nil,true)
    if not target then return false end
    -- Native zero altitude can be a placeholder. Never infer a floor
    -- from it, except when the exact dry target is itself height zero,
    -- the entire represented cell has only that source floor, and a
    -- second actual native body read positively returns concordant zero.
    if not finite(z) then
        local bx,by,bz,bw=call(UnitPosition,"player")
        local rr=rows(D,target.i,target.j)
        if bz~=0 or target.z~=0 or not rr or #rr~=1 or bw~=w
            or not finite(bx) or not finite(by) or (bx-x)^2+(by-y)^2>.10^2 then return false end
        z=0
    end
    local actual=snap(D,x,y,z,side..":"..tostring(AT.char)..":"..map)
    if not target or not actual or target.id~=actual.id or target.r.cave or actual.r.cave
        or finite(stand.z) and abs(target.z-stand.z)>.01
        or finite(stand.layer) and target.layer~=stand.layer
        or abs(z-target.z)>3 then return false end
    return D.edgePolicy(target.x,target.y,target.x,target.y)==true
end

-- The actual dry approach can cross a signed layered walkway before
-- reaching the unambiguous lift vicinity. Do not suspend the same
-- journey merely because that already-proven intermediate cell is not
-- itself a permissible taxi/transport landing. This grants no new
-- endpoint or floor transition and is valid only on the current path.
function AT.IsSameChartLiftWalkingPose(stand,routeKey,jobID)
    local ctx=done
    if not ctx or not ctx.transitKey or ctx.transitKey~=routeKey or ctx.transitJob~=jobID
        or not pointOK(stand) or not pointOK(ctx.selected) or ctx.selected.map~=stand.map
        or ctx.selected.x~=stand.x or ctx.selected.y~=stand.y or ctx.selected.z~=stand.z
        or ctx.selected.layer~=stand.layer or not owns(ctx) or not targetCurrent(ctx)
        or ctx.cachedGeometry and not sameProjectionProvider(ctx.cachedGeometry) then return false end
    local D,x,y,z,w,side,raw,map=sample()
    if D~=ctx.D or w~=ctx.world or side~=ctx.side or raw~=map or map~=stand.map
        or not finite(z) or z==0 or not bodyConcordant(w,x,y,map,raw) then return false end
    local start=snap(D,x,y,z,side..":"..tostring(AT.char)..":"..map)
    if not start or not D.edgePolicy(start.x,start.y,start.x,start.y) then return false end
    local p=progress(ctx,start,x,y,z)
    return p~=nil and owns(ctx) and targetCurrent(ctx) or false
end

-- A same-world bounded public transport approach may retire/replan
-- when the actual physical body is positively on its exact sourced dry
-- arrival stand. This observes location, never an inferred boat ride.
function AT.IsTransitApproachPositionChanged(board,land,anchor,sameChartLift)
    if not pointOK(board) or not pointOK(land) or not pointOK(anchor)
        or call(IsIndoors)~=false then return false end
    local D,x,y,z,w,side,raw,map=sample()
    if not D or raw~=map or map~=land.map or not chartBodyMatches(w,x,y,map) then return false end
    local actual=snap(D,x,y,z,side..":"..tostring(AT.char)..":"..map)
    local target=goal(D,land,false,finite(land.z) and land.z or nil,true)
    if not actual or not target then return false end
    local ar,tr=rows(D,actual.i,actual.j),rows(D,target.i,target.j)
    -- The Freewind ends share one chart and may overlap horizontally.
    -- Unknown, zero or protected altitude is never a new floor receipt.
    if sameChartLift==true and (board.map~=land.map or not finite(z) or z==0
        or not finite(board.z) or not finite(land.z) or not finite(board.layer) or not finite(land.layer)) then return false end
    -- Zero placeholder or absent native height cannot positively attest
    -- a raised arrival. Permit explicit zero only on the one represented
    -- exact dry zero-height source floor with concordant native reread.
    if not finite(z) then
        local bx,by,bz,bw=call(UnitPosition,"player")
        if bz~=0 or actual.z~=0 or not ar or #ar~=1 or bw~=w
            or not finite(bx) or not finite(by) or (bx-x)^2+(by-y)^2>.10^2 then return false end
        z=0
    end
    local a,t=uniqueTransportSurface(ar),uniqueTransportSurface(tr)
    -- A signed ordinary stand can omit height only when its exact
    -- represented source cell has one surface (goal staticUnique).
    -- Raised arrivals require positive explicit source/layer and body Z.
    if not a or not t or a.layer~=actual.layer or t.layer~=target.layer
        or #ar>1 and not finite(z) or #tr>1 and not finite(land.z)
        or finite(land.z) and abs(target.z-land.z)>.01
        or finite(land.layer) and target.layer~=land.layer then return false end
    if not D.edgePolicy(actual.x,actual.y,actual.x,actual.y) then return false end
    if sameChartLift~=true and actual.id==target.id then return true end
    local from=goal(D,board,false,finite(board.z) and board.z or nil,true)
    local rr=from and rows(D,from.i,from.j)
    local f=uniqueTransportSurface(rr)
    if not f or f.layer~=from.layer or finite(board.layer) and board.layer~=from.layer then return false end
    local W,X,Y=project(anchor)
    if not from or W~=w or (X-x)^2+(Y-y)^2>150^2 then return false end
    if sameChartLift==true then
        if abs(z-actual.z)>3 or abs(from.z-board.z)>.01 or abs(target.z-land.z)>.01
            or not D.edgePolicy(from.x,from.y,from.x,from.y) then return false end
        local receipt=connectivityReceipt(D,actual)
        local reader,actualID=exactReceipt(receipt)
        local fromID=component(reader,from)
        return finite(actualID) and finite(fromID) and actualID~=fromID
            and actualID==component(reader,target) or false
    end
    -- This is only a new-shore location receipt, not a walking
    -- connection. Retain the former coarse region witness here; finer
    -- graph disconnection does not invalidate a positively observed body
    -- in a distinct arrival region near the signed berth.
    local reader=coarseConnectivityReader(D)
    local actualID,fromID=component(reader,actual),component(reader,from)
    return actualID~=nil and actualID==component(reader,target)
        and fromID~=nil and fromID~=actualID or false
end

-- A bearing is only a direction to a marker, never a walking path. Even
-- that advisory is withheld when the current native body positively
-- contradicts the represented surface or a cold overlapping floor cannot
-- be established.
function AT.CanShowLayeredDirectionOnly()
    -- An ordinary native map projection disagrees positively with a
    -- readable physical world/position: neither a route nor a bearing
    -- may survive this contradictory origin.
    local raw=call(C_Map and C_Map.GetBestMapForUnit,"player")
    local p=finite(raw) and call(C_Map.GetPlayerMapPosition,raw,"player")
    local u,v=call(p and p.GetXY,p)
    local W,X,Y=project({map=raw,x=u,y=v})
    local x,y,z,w=call(UnitPosition,"player")
    if finite(W) and finite(w) and W~=w then return false end
    if finite(W) and W==w and finite(X) and finite(Y) and finite(x) and finite(y) then
        if (x-X)^2+(y-Y)^2>1^2 or not inverse(W,x,y,raw) then return false end
    end
    local D,X0,Y0,Z0,_,side,_,map=sample()
    if not D then return true end -- other supported providers retain their own gates
    local n=snap(D,X0,Y0,Z0,side..":"..tostring(AT.char)..":"..map)
    return n~=nil
end

-- An unmapped vehicle anchor is not a walking cell. Supply a bounded,
-- source-proven list of nearby dry approach stands; the journey planner
-- must separately solve actual walking costs and mark the remaining
-- boarding/arrival gap. No nearest point may become the vehicle anchor.
function AT.RequestTransportApproachCandidates(anchor,radius,callback,stillCurrent,reference,reserveOrdinary)
    if not worldOK() or not pointOK(anchor) or not finite(radius) or radius<=0 or type(callback)~="function"
        or not (C_Timer and C_Timer.After) then return end
    radius=min(150,radius)
    local w,x,y=project(anchor)
    if w==2991 then
        local helper=AT.RequestZephrasTransitApproachCandidates
        if type(helper)=="function" then return helper(anchor,radius,callback,stillCurrent) end
        callback({});return
    end
    local D=w and AT.NQTCaveWorlds and AT.NQTCaveWorlds[w]
    local side=call(UnitFactionGroup,"player")
    local guid,character,settings,maps=call(UnitGUID,"player"),AT.char,AT.db,C_Map
    if stillCurrent and call(stillCurrent)~=true then return end
    local base,policy
    if D then base,policy=call(AT.GetCaveWorldReaders,w) end
    if not D or not base or not policy or (side~="Horde" and side~="Alliance") or type(guid)~="string" or guid=="" then callback({});return end
    D.baseReader,D.edgePolicy=base,policy
    -- Optional known walking origin (board) or exact remote goal (arrival).
    -- Resolve only an independently admitted source floor. A positive
    -- different static component excludes this candidate; neither an
    -- absent label nor a same label proves a path.
    local ref,refReceipt
    if pointOK(reference) then
        local W,X,Y=project(reference)
        local round=W==w and inverse(w,X,Y,reference.map)
        if round and abs(round.x-reference.x)<=.00001 and abs(round.y-reference.y)<=.00001 then
            ref=goal(D,reference,false,finite(reference.z) and reference.z or nil,true)
            local live,U,V,Z,_,_,_,M,origin=sample()
            if live==D and origin and origin.map==reference.map and abs(origin.x-reference.x)<1e-7 and abs(origin.y-reference.y)<1e-7 then
                ref=snap(D,U,V,Z,side..":"..tostring(AT.char)..":"..M)
            end
            if ref and policy(ref.x,ref.y,ref.x,ref.y) then refReceipt=connectivityReceipt(D,ref) end
        end
    end
    local si,sj=indices(D,x-radius,y-radius);local ei,ej=indices(D,x+radius,y+radius)
    local I,J=si,sj
    local result,excluded,ordinary,keep={},{},{},8
    local cancelled
    local function current() return not cancelled and worldOK() and call(UnitFactionGroup,"player")==side
        and call(UnitGUID,"player")==guid and AT.char==character and AT.db==settings and C_Map==maps
        and (not stillCurrent or call(stillCurrent)==true)
    end
    local function add(list,p,d)
        local at=#list+1
        while at>1 and d<list[at-1].distanceSquared do list[at]=list[at-1];at=at-1 end
        list[at]={point=p,distanceSquared=d}
        if #list>keep then list[keep+1]=nil end
    end
    local function tick()
        if not current() then return end
        if active then C_Timer.After(.05,tick);return end
        if refReceipt then
            refReceipt=connectivityReceipt(D,ref,refReceipt)
            if not refReceipt then callback({});return end
        end
        local began=call(debugprofilestop)
        for n=1,24 do
            if I>ei then
                if not receiptCurrent(D,refReceipt) then callback({});return end
                -- If every source candidate was positively disconnected,
                -- retain a bounded excluded sample for the independent
                -- ground provider to return false. This is essential for
                -- proving other directions nonviable rather than treating
                -- an empty candidate array as unknown evidence.
                local list=#result>0 and result or excluded
                local out={};for i,e in ipairs(list) do out[i]=e.point end
                local backup
                if reserveOrdinary==true then
                    backup={};for i,e in ipairs(ordinary) do backup[i]=e.point end
                end
                callback(out,backup);return
            end
            local rr=rows(D,I,J)
            -- A single source-admitted nonblocked dry floor is explicit
            -- altitude/layer evidence, including raised dock overlays.
            -- The generic arbitrary quest-pin scanner remains stricter.
            local r=uniqueTransportSurface(rr)
            if r then
                local X,Y=pos(D,I,J,r);local d=(X-x)^2+(Y-y)^2
                if d<=radius^2 and policy(X,Y,X,Y) then
                    local list=differentCell(refReceipt,I,J,r.layer) and excluded or result
                    local primary=#list<keep or d<list[#list].distanceSquared
                    -- The supergraph may collapse a raised deck and an
                    -- ordinary shore that are not actually connected.
                    -- Preserve a separate bounded tier of original
                    -- one-record dry cells for the planner only.
                    local backup=reserveOrdinary==true and list==result and #rr==1
                        and (#ordinary<keep or d<ordinary[#ordinary].distanceSquared)
                    if primary or backup then
                        local p=inverse(w,X,Y,anchor.map)
                        if p then
                            p.z,p.layer,p.name,p.approachOnly=r.z,r.layer,(type(anchor.name)=="string" and anchor.name or "Transit").." approach",true
                            if primary then add(list,p,d) end
                            if backup then add(ordinary,p,d) end
                        end
                    end
                end
            end
            J=J+1;if J>ej then J=sj;I=I+1 end
            local now=call(debugprofilestop)
            if began and now and now-began>=.65 then break end
        end
        C_Timer.After(0,tick)
    end
    C_Timer.After(0,tick)
    return function()cancelled=true end
end
