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
    local x,y,z,w=call(UnitPosition,"player")
    if not(finite(x) and finite(y) and (w==0 or w==1)) then return end
    -- Stock UnitPosition may return a zero placeholder for elevation. Never
    -- use zero (or missing/protected Z) as evidence for a physical floor.
    if not finite(z) or z==0 then z=nil end
    local D=AT.NQTCaveWorlds and AT.NQTCaveWorlds[w]
    local raw=call(C_Map and C_Map.GetBestMapForUnit,"player")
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
    local native=call(C_Map.GetPlayerMapPosition,raw,"player")
    local u,v=call(native and native.GetXY,native)
    local W,X,Y=project({map=raw,x=u,y=v})
    if finite(W) and (W~=w or (X-x)^2+(Y-y)^2>1) then return end
    return D,x,y,z,w,side,raw,map,origin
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
local baseCache,baseRing,baseRingPos={}, {},0
local function rows(D,i,j)
    if i<0 or j<0 or i>=D.nx*N or j>=D.ny*N then return end
    local c=(i%N)*N+j%N
    local k=floor(i/N)*D.ny+floor(j/N)+1
    local t=tileCell(D,k,c)
    if t then return t end
    local key=D.world*100000000+k*5000+c
    local old=baseCache[key]
    if old then return old.rows end
    local m,z
    if D.baseReader then m,z=D.baseReader(i,j) else m,z=call(AT.ReadNQTCaveBaseNode,D.world,i,j) end
    local r=m and finite(z) and {{layer=0,z=z,mask=m,advisory=0,extra={},ox=.5,oy=.5}} or nil
    baseRingPos=baseRingPos%8192+1
    local prior=baseRing[baseRingPos]
    if prior then baseCache[prior]=nil end
    baseRing[baseRingPos]=key;baseCache[key]={rows=r}
    return r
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
local function snap(D,x,y,z,scope)
    local i,j=indices(D,x,y)
    -- First ascertain the physical cell. With no trustworthy vertical
    -- datum, a cold start is permitted only on one represented surface.
    local here=rows(D,i,j) or {}
    if z==nil then
        if #here==1 then return node(D,i,j,here[1].layer) end
        local prev=previousPose
        if not prev or prev.D~=D or prev.scope~=scope or not finite(prev.at) then return end
        local now=call(GetTime)
        if not finite(now) or now<prev.at or now-prev.at>2 or (x-prev.x)^2+(y-prev.y)^2>14^2 then return end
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
local function remember(D,x,y,scope,n)
    if n then previousPose={D=D,x=x,y=y,scope=scope,node=n,at=call(GetTime)}
    else previousPose=nil end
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
    -- Current Forever observations locate Goldtooth inside Fargodeep Mine;
    -- the current source has two surfaces at this location, only one cave.
    [87]={map=1429,points={{.4171,.7803}},items={[981]=true}},
    [765]={map=1412,points={{.6033,.5009},{.6061,.4983},{.6066,.4986},{.608,.4974},{.6082,.4969},{.6097,.4951}},items={[4819]=true}},
    -- All three referenced pages are inside the Venture Co. Mine. This
    -- area witness selects a unique cave floor only, never the lowest floor.
    [98424]={map=1412,area={.578,.470,.635,.545},items={[281035]=true,[281036]=true,[281037]=true},objectives={[673494]=true,[673496]=true,[673497]=true}}
}
local function boundCave(quest,source,p)
    local r=floorBindings[quest]
    if not r or p.map~=r.map or source=="turn-in" or source=="nearby-turn-in" or source=="guide" or source=="waypoint" or call(AT.IsQuestTurnInNavigation,quest)==true then return false end
    local Q=C_QuestLog
    if call(Q and Q.IsOnQuest,quest)~=true then return false end
    local list=call(Q.GetQuestObjectives,quest)
    if type(list)~="table" or #list==0 then return false end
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
local function retireActiveGeneric()
    if active and active.generic then active.cancelled=true;active=nil end
end
local function same(a,b) return a and b and a.D==b.D and a.quest==b.quest and a.source==b.source and a.side==b.side and a.world==b.world and a.map==b.map and a.key==b.key and a.character==b.character and a.settings==b.settings
    and a.guid==b.guid and a.maps==b.maps and a.log==b.log and a.stock==b.stock and a.nav==b.nav end
local function owns(ctx)
    local q,s=call(AT.GetWalkingNavigationID)
    return not ctx.cancelled and q==ctx.quest and s==ctx.source and worldOK() and AT.char==ctx.character and AT.db==ctx.settings
        and type(ctx.guid)=="string" and ctx.guid~="" and ctx.guid==call(UnitGUID,"player") and ctx.maps==C_Map and ctx.log==C_QuestLog and ctx.stock==C_SuperTrack
        and ctx.nav==AT.GetWalkingNavigationID and call(UnitFactionGroup,"player")==ctx.side
        and call(IsInInstance)==false and call(AT.GetWalkingTravelSuspension)==nil
end
local function targetCurrent(ctx)
    if not owns(ctx) then return false end
    if ctx.transitKey then return call(AT.IsIntegratedTransitGoalCurrent,ctx.quest,ctx.source,ctx.selected,ctx.transitKey,ctx.transitJob)==true end
    if ctx.generic then
        local _,transit=call(AT.GetIntegratedTransitGoal,ctx.quest,ctx.source)
        if transit then return false end
    end
    if ctx.snapshot then return call(ctx.snapshot.current)==true end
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
local function scanGeneric(ctx)
    local D,p=ctx.D,ctx.original
    local w,x,y=project(p)
    if w~=D.world then return {} end
    local si,sj=indices(D,x-150,y-150);local ei,ej=indices(D,x+150,y+150)
    local near,count={},0
    for i=si,ei do for j=sj,ej do
        local rr=rows(D,i,j)
        if rr and #rr==1 and not rr[1].blocked and not rr[1].cave then
            local r=rr[1];local X,Y=pos(D,i,j,r);local d=(X-x)^2+(Y-y)^2
            if d<=150^2 and D.edgePolicy(X,Y,X,Y) and (#near<8 or d<near[#near].gap) then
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
        if count%24==0 or (now and ctx.sliceStart and now-ctx.sliceStart>=.9) then coroutine.yield() end
    end end
    return near
end
local function solve(ctx)
    if ctx.generic then
        ctx.goals=scanGeneric(ctx)
        if #ctx.goals==0 then return nil,"approach_unavailable" end
    end
    local heap,best,parent,nodes,advisory={}, {},{},{},{}
    local start,D=ctx.start,ctx.D
    local goals,goalIDs=ctx.goals,{}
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
        else ctx.selected=target.point;ctx.approach=target.approach end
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
local function captureGenericFast(ctx)
    local p=ctx.original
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
        if map==p.map and x==p.x and y==p.y then ctx.fastQuest={Q=Q,read=read} end
    end
end
local function chartBodyMatches(w,x,y,map)
    local native=call(C_Map and C_Map.GetPlayerMapPosition,map,"player")
    local u,v=call(native and native.GetXY,native)
    local W,X,Y=project({map=map,x=u,y=v})
    return W==w and (X-x)^2+(Y-y)^2<=1
end
local function genericSliceCurrent(ctx,forceSnapshot)
    -- A not-yet-published route can only start on the same physically
    -- witnessed graph cell. Do not retain solve work across motion,
    -- map transitions or contradictory body altitude.
    local x,y,z,w=call(UnitPosition,"player")
    if w~=ctx.world or not finite(x) or not finite(y)
        or call(C_Map and C_Map.GetBestMapForUnit,"player")~=ctx.map or call(IsIndoors)~=false then return false end
    local i,j=indices(ctx.D,x,y)
    if i~=ctx.start.i or j~=ctx.start.j or finite(z) and z~=0 and abs(z-ctx.start.z)>3
        or not chartBodyMatches(w,x,y,ctx.map) then return false end
    local p=ctx.original
    if ctx.fastPin then
        local f=ctx.fastPin
        if AT.GetNativeUserWaypoint~=f.read or AT.GetSignedOverviewPinEpoch~=f.epoch then return false end
        local q=call(f.read);local owner,revision=call(f.epoch)
        if not pointOK(q) or q.map~=p.map or q.x~=p.x or q.y~=p.y
            or owner~=f.owner or revision~=f.revision then return false end
    elseif ctx.fastQuest then
        local f=ctx.fastQuest
        if C_QuestLog~=f.Q or f.Q.GetNextWaypoint~=f.read or call(AT.IsQuestTurnInNavigation,ctx.quest)==true then return false end
        local map,x,y=call(f.read,ctx.quest)
        if map~=p.map or x~=p.x or y~=p.y then return false end
    end
    ctx.guardSlice=(ctx.guardSlice or 0)+1
    if forceSnapshot or not ctx.fastPin and not ctx.fastQuest or ctx.guardSlice%8==1 then return targetCurrent(ctx) end
    return true
end
local function schedule(ctx)
    if not (C_Timer and C_Timer.After) then return end
    active=ctx;ctx.co=coroutine.create(function()return solve(ctx) end)
    if ctx.generic then captureGenericFast(ctx) end
    local function tick()
        if active~=ctx or not owns(ctx) or ctx.generic and not genericSliceCurrent(ctx) then
            if active==ctx then
                if ctx.generic then retireActiveGeneric() else active=nil end
            end
            return
        end
        ctx.sliceStart=call(debugprofilestop)
        local ok,path,layers=coroutine.resume(ctx.co)
        if not ok or coroutine.status(ctx.co)=="dead" then
            active=nil
            local current
            -- Recheck the body/chart and full native owner at commit,
            -- including the final slice after any deferred callbacks.
            if ctx.generic then current=genericSliceCurrent(ctx,true) else current=targetCurrent(ctx) end
            if ok and path and current then ctx.nodes=path;ctx.ordinary=not layers and not ctx.transitKey and not ctx.generic;done=ctx;failed=nil
            elseif not ctx.generic or current then
                ctx.failure=ok and type(layers)=="string" and layers or "position";failed=ctx
            else ctx.cancelled=true end
        else C_Timer.After(0,tick) end
    end
    C_Timer.After(0,tick)
end
-- Keep the solved reciprocal node chain immutable. Running between two
-- consecutive, already certified edges is not a new route job: trim its
-- consumed prefix from the exact physical sample, including diagonal
-- cell boundaries that may not snap to either endpoint.
local function progress(ctx,start,x,y,z)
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
local function suffix(ctx,start,x,y,z)
    local pose=progress(ctx,start,x,y,z)
    if not pose then return end
    local index=pose.index
    local cached=ctx.cachedGeometry
    if not cached or cached.index~=index then
        local points,cost={},{};local yards=0
        for i=index,#ctx.nodes do
            local n=ctx.nodes[i]
            local p=inverse(ctx.world,n.x,n.y,ctx.map) or inverse(ctx.world,n.x,n.y,ctx.selected.map)
            if not p then return end
            if i>index then yards=yards+dist(ctx.nodes[i-1],n) end
            p.z=n.z;p.layer=n.layer;p.advisoryFromPrevious=i>index and n.advisoryFromPrevious or nil
            points[#points+1]=p;cost[#cost+1]=yards
        end
        cached={index=index,waypoints=points,cumulativeYards=cost,yards=yards}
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
        roadAware=false,caveLayered=true,caveApproach=ctx.approach,transitLeg=ctx.transitKey~=nil,
        navVersion="NQT-current-layer-71542",caveContext=ctx,firstNode=ctx.nodes[index].id,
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
local function sameNativeMarker(ctx,snapshot)
    local prior=exactNative(ctx)
    local p=snapshot and #snapshot.candidates==1 and snapshot.candidates[1]
    if not ctx.guid or call(UnitGUID,"player")~=ctx.guid or not prior or not p
        or ctx.maps~=C_Map or ctx.log~=C_QuestLog or ctx.stock~=C_SuperTrack or ctx.nav~=AT.GetWalkingNavigationID
        or snapshot.phase~=ctx.snapshot.phase or snapshot.chart~=ctx.snapshot.chart or snapshot.map~=ctx.snapshot.map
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
local function nativeGap(ctx,snapshot)
    local p=exactNative(ctx)
    if not p or snapshot and snapshot.phase~=ctx.snapshot.phase then return false end
    if ctx.source=="waypoint" then
        local owner,epoch=call(AT.GetSignedOverviewPinEpoch)
        return ctx.pinOwner~=nil and owner==ctx.pinOwner and epoch==ctx.pinEpoch
            and call(C_Map.HasUserWaypoint)==true and call(AT.GetNativeUserWaypoint)==nil
    end
    local Q=C_QuestLog
    if not Q or call(Q.IsOnQuest,ctx.quest)~=true or call(AT.IsQuestTurnInNavigation,ctx.quest)==true
        or call(AT.IsCompletedNativeQuestObjectivePoint,ctx.quest,p.map,p.x,p.y)==true then return false end
    local m,x,y=call(Q.GetNextWaypoint,ctx.quest)
    local X,Y=call(Q.GetNextWaypointForMap,ctx.quest,p.map)
    return not pointOK({map=m,x=x,y=y}) and not pointOK({map=p.map,x=X,y=Y})
end
-- Re-resolve the selected cell against current objective/floor facts
-- before reusing the route. A native marker can retain the same XY
-- across a credited item, child chart or explicit lower-floor change.
local function resolveRouteGoal(D,quest,source,p,map,transit)
    local bound=boundCave(quest,source,p)
    if not bound and p.map~=map then
        local W,X,Y=project(p);local q=W==D.world and inverse(W,X,Y,map)
        if q then bound=boundCave(quest,source,q) end
    end
    local nativeInfo=finite(p.nativeChart) and call(C_Map.GetMapInfo,p.nativeChart)
    if nativeInfo and nativeInfo.mapType==5 and type(nativeInfo.name)=="string" then
        local n=nativeInfo.name:lower()
        if n:find("mine",1,true) or n:find("cave",1,true) or n:find("cavern",1,true) or n:find("hive",1,true) then bound=true end
    end
    local g,c=goal(D,p,bound,transit and finite(p.z) and p.z or nil)
    return g,c,bound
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
    if not pointOK(p) or p.map~=map or p.nativeChart~=nil or p.approach==true
        or boundCave(quest,source,p) then return end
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
    approachReceipt={snapshot=snapshot,requestID=snapshot.requestID,map=map,world=w,
        side=side,quest=quest,source=source,start=start.id,character=AT.char,settings=AT.db,context=prospect.context}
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
function AT.GetCaveQuestWalkingData(quest,source)
    approachProspect=nil
    if source~="selected" and source~="hud" and source~="watched" and source~="nearby" and source~="order" and source~="turn-in" and source~="nearby-turn-in" and source~="waypoint" and source~="guide" then retireActiveGeneric();return end
    local D,x,y,z,w,side,raw,map,origin=sample()
    if not D then
        local old=done
        local X,Y,Z,W=call(UnitPosition,"player")
        local chart=call(C_Map and C_Map.GetBestMapForUnit,"player")
        local now=call(GetTime)
        local native=finite(chart) and call(C_Map.GetPlayerMapPosition,chart,"player")
        local u,v=call(native and native.GetXY,native)
        local NW,NX,NY=project({map=chart,x=u,y=v})
        local conflict=finite(W) and finite(NW) and (NW~=W or finite(X) and finite(Y) and (X-NX)^2+(Y-NY)^2>1)
        if not conflict and old and old.quest==quest and old.source==source and owns(old) and finite(now)
            and (not finite(W) or W==old.world) and (not finite(chart) or chart==old.raw or chart==old.map)
            and call(IsIndoors)~=true and call(IsSwimming)~=true and call(IsFlying)~=true
            and call(UnitOnTaxi,"player")~=true and call(UnitInVehicle,"player")~=true then
            old.poseGapAt=old.poseGapAt or now
            if now>=old.poseGapAt and now-old.poseGapAt<=1.8 then
                retireActiveGeneric();active=nil
                if not old.ordinary then return true,nil,nil,nil,"position" end
                return
            end
        end
        retireActiveGeneric();active,done,failed,previousPose,approachReceipt=nil,nil,nil,nil,nil;return
    end
    local guid=call(UnitGUID,"player")
    if type(guid)~="string" or guid=="" then
        retireActiveGeneric();active,done,failed,previousPose,approachReceipt=nil,nil,nil,nil,nil
        return true,origin,nil,nil,"loading",raw
    end
    local inside=call(IsIndoors)==true or raw~=map
    local target,transit,transitKey,transitJob=call(AT.GetIntegratedTransitGoal,quest,source)
    if transit then AT.CancelGenericQuestApproach() end
    if transit and not target then return true,origin,nil,nil,"transit_boarding",raw end
    local snapshot=not transit and call(AT.CaptureActiveNavigationTarget,map)
    if not transit and inside and (not snapshot or not snapshot.candidates or #snapshot.candidates==0) then snapshot=interiorNative(quest,source,raw,map) end
    local scope=side..":"..tostring(AT.char)..":"..map
    local start=snap(D,x,y,z,scope)
    remember(D,x,y,scope,start)
    if active and active.generic and (not sameScope(active,D,quest,source,w,side,map)
        or not start or start.id~=active.start.id or not snapshot
        or snapshot.requestID~=active.snapshot.requestID
        or not bodyConcordant(w,x,y,map,raw) or call(snapshot.current)~=true) then retireActiveGeneric() end
    local old=done
    if sameScope(old,D,quest,source,w,side,map) then
        old.poseGapAt=nil
        local transitMatch=transit and old.transitKey==transitKey and old.transitJob==transitJob
        local current=transitMatch or not transit and not old.transitKey and snapshot and old.snapshot
            and snapshot.requestID==old.snapshot.requestID and targetCurrent(old)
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
            elseif nativeGap(old,snapshot) then
                local now=call(GetTime)
                if finite(now) then
                    old.nativeGapAt=old.nativeGapAt or now
                    -- Without positive new native coordinates or an
                    -- observed completed/changed objective, even a longer
                    -- absence cannot promote a historical backup location.
                    -- Retain only the private chain, not its pixels.
                    active=nil
                    local brief=now>=old.nativeGapAt and now-old.nativeGapAt<=1.8
                    return true,origin,nil,old.selected,brief and "loading" or "objective_missing",raw
                end
            end
        end
        if current and targetCurrent(old) then
            local last=old.nodes and old.nodes[#old.nodes]
            local live
            if old.generic and bodyConcordant(w,x,y,map,raw) and not transit then
                live=goal(D,old.genericStand,false,old.genericStand.z,true)
                if live and (live.r.cave or #rows(D,live.i,live.j)~=1) then live=nil end
            elseif not old.generic then live=resolveRouteGoal(D,quest,source,old.selected,map,transit) end
            local exactFloor=last and live and live.id==last.id and live.x==last.x and live.y==last.y
                and live.z==last.z and D.edgePolicy(live.x,live.y,live.x,live.y)
            if not exactFloor then current=false;done=nil end
        end
        if current and targetCurrent(old) then
            old.nativeGapAt=nil
            local path=suffix(old,start,x,y,z)
            if path then
                if active and active~=old and same(active,old) then active=nil end
                if old.ordinary then return end
                return true,origin,path,old.selected,nil,raw
            end
            -- No connecting segment is invented. Keep the certified chain
            -- privately while a genuine off-corridor position replans.
            if not start then return true,origin,nil,old.selected,"position",raw end
        else done=nil end
    elseif old then done=nil end
    local actual,targets
    if transit and target then actual,targets=quest,{target}
    elseif snapshot and snapshot.id==quest and snapshot.source==source then actual,targets=snapshot.id,snapshot.candidates
    elseif source~="guide" and source~="waypoint" then actual,targets=call(AT.GetFocusedQuestRouteTargets,map) end
    if actual~=quest or type(targets)~="table" then retireActiveGeneric();return inside and true or nil,origin,nil,nil,"interior" end
    if #targets>64 then retireActiveGeneric();return inside and true or nil,origin,nil,nil,"budget",raw end
    if not start then retireActiveGeneric();return inside and true or nil,origin,nil,nil,"position" end
    local goals,keys={},{}
    local cave,ambiguous=false,false
    local first
    local function add(list,approach)
        for i,p in ipairs(list or {}) do
            if i>64 then break end
            if pointOK(p) then
                first=first or p
                local g,c,bound=resolveRouteGoal(D,quest,source,p,map,transit)
                cave=cave or c or bound
                ambiguous=ambiguous or (not g and (c or bound))
                if g and dist(start,g)<=(transit and 10000 or 2500) then
                    goals[#goals+1]={node=g,point=p,approach=approach or p.approach}
                    keys[#keys+1]=p.map..":"..p.x..":"..p.y..":"..g.id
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
        if not same(active,genericCtx) then receipt.context=genericCtx;schedule(genericCtx) end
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
    local ctx={D=D,world=w,side=side,map=map,raw=raw,quest=quest,source=source,start=start,goals=goals,selected=goals[1].point,key=key,goalKey=goalKey,snapshot=snapshot,transitKey=transitKey,transitJob=transitJob,character=AT.char,settings=AT.db,pinOwner=pinOwner,pinEpoch=pinEpoch,
        guid=guid,maps=C_Map,log=C_QuestLog,stock=C_SuperTrack,nav=AT.GetWalkingNavigationID,
        nativeRead=C_QuestLog and C_QuestLog.GetNextWaypoint,nativeScoped=C_QuestLog and C_QuestLog.GetNextWaypointForMap,
        waypointRead=C_Map and C_Map.GetUserWaypoint,hasPin=C_Map and C_Map.HasUserWaypoint}
    if same(done,ctx) then
        local path=targetCurrent(done) and suffix(done,start,x,y,z)
        if path then
            if not done.generic then approachReceipt=nil end
            if done.ordinary then return end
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
    local ctx=path and path.caveContext
    if not ctx or not owns(ctx) then return false end
    local D,x,y,z,w,side,raw,map=sample()
    if D~=ctx.D or w~=ctx.world or side~=ctx.side or map~=ctx.map then return false end
    local pose=path.caveProgress
    if ctx.generic and (done~=ctx or not bodyConcordant(w,x,y,map,raw)) then return false end
    if pose then
        return done==ctx and (x-pose.x)^2+(y-pose.y)^2<=.10^2 and z==pose.z and targetCurrent(ctx) or false
    end
    local scope=side..":"..tostring(AT.char)..":"..map
    local start=snap(D,x,y,z,scope)
    if ctx.generic and (done~=ctx or not bodyConcordant(w,x,y,map,raw) or not start or start.r.cave) then return false end
    return start and start.id==path.firstNode and targetCurrent(ctx) or false
end

-- Multi-destination static ground cost provider for the transit planner.
-- It reads the exact same graph, but never promotes a hypothetical hub into
-- live player position, never publishes geometry and never writes a waypoint.
function AT.RequestTransitGroundCosts(from,targets,callback,stillCurrent)
    if not worldOK() or not pointOK(from) or type(targets)~="table"
        or type(callback)~="function" or not (C_Timer and C_Timer.After) then return end
    local w,x,y=project(from)
    local D=w and AT.NQTCaveWorlds and AT.NQTCaveWorlds[w]
    local side=call(UnitFactionGroup,"player")
    if not D or (side~="Alliance" and side~="Horde") then callback({});return end
    local base,policy=call(AT.GetCaveWorldReaders,w)
    if not base or not policy then callback({});return end
    D.baseReader,D.edgePolicy=base,policy
    local start=goal(D,from,false,finite(from.z) and from.z or nil,true)
    -- The actual origin may be an overlapping bridge or cave floor.
    local live,X,Y,Z,W,_,_,M,origin=sample()
    if live==D and origin and origin.map==from.map and abs(origin.x-from.x)<1e-7 and abs(origin.y-from.y)<1e-7 then
        start=snap(D,X,Y,Z,side..":"..tostring(AT.char)..":"..M)
    end
    if not start or not policy(start.x,start.y,start.x,start.y) then callback({});return end
    local pending,result,remaining={}, {},0
    local lx,ly,lz,hx,hy,hz
    for i,p in ipairs(targets) do
        if i>120 then break end
        local W=project(p)
        if finite(W) and W~=w then result[i]=false
        elseif W==w then
            local n=goal(D,p,false,finite(p.z) and p.z or nil,true)
            if n and policy(n.x,n.y,n.x,n.y) then
                if n.id==start.id then result[i]=0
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
    if remaining==0 then callback(result);return end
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
    local cancelled,visits=false,0
    local startedAt=call(GetTime)
    local function current()
        return not cancelled and worldOK() and call(UnitFactionGroup,"player")==side
            and (not stillCurrent or call(stillCurrent)==true)
    end
    local function tick()
        if not current() then return end
        local now=call(GetTime)
        -- A speculative high-level query cannot occupy unlimited frames.
        -- Unfinished target slots remain unknown, never false unreachable.
        if finite(now) and finite(startedAt) and now>=startedAt and now-startedAt>=3 then callback(result);return end
        -- Give a player-visible route priority over hypothetical transit
        -- estimates, so simultaneous job slices do not multiply frame time.
        if active then C_Timer.After(.05,tick);return end
        local began=call(debugprofilestop)
        for work=1,80 do
            if remaining==0 then callback(result);return end
            if #heap==0 then
                for _,g in pairs(pending) do for _,i in ipairs(g.indices) do result[i]=false end end
                callback(result);return
            end
            if visits>=100000 then callback(result);return end -- unknown, never false
            local e=pop(heap);local a=e.node
            if best[a.id]==e.g then
                visits=visits+1
                local g=pending[a.id]
                if g then
                    for _,i in ipairs(g.indices) do result[i]=e.g end
                    pending[a.id]=nil;remaining=remaining-1
                end
                local function step(d,l)
                    local b=node(D,a.i+dx[d],a.j+dy[d],l)
                    if not b or not edge(b.r,opp[d],a.layer) or not policy(a.x,a.y,b.x,b.y) then return end
                    local cost=e.g+dist(a,b)
                    if not best[b.id] or cost<best[b.id] then
                        best[b.id]=cost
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
function AT.RequestTransportApproachCandidates(anchor,radius,callback,stillCurrent)
    if not worldOK() or not pointOK(anchor) or not finite(radius) or radius<=0 or type(callback)~="function"
        or not (C_Timer and C_Timer.After) then return end
    radius=min(150,radius)
    local w,x,y=project(anchor)
    local D=w and AT.NQTCaveWorlds and AT.NQTCaveWorlds[w]
    local side=call(UnitFactionGroup,"player")
    local base,policy
    if D then base,policy=call(AT.GetCaveWorldReaders,w) end
    if not D or not base or not policy or (side~="Horde" and side~="Alliance") then callback({});return end
    D.baseReader,D.edgePolicy=base,policy
    local si,sj=indices(D,x-radius,y-radius);local ei,ej=indices(D,x+radius,y+radius)
    local I,J=si,sj
    local result,keep={},8
    local cancelled
    local function current() return not cancelled and worldOK() and call(UnitFactionGroup,"player")==side
        and (not stillCurrent or call(stillCurrent)==true)
    end
    local function add(p,d)
        local at=#result+1
        while at>1 and d<result[at-1].distanceSquared do result[at]=result[at-1];at=at-1 end
        result[at]={point=p,distanceSquared=d}
        if #result>keep then result[keep+1]=nil end
    end
    local function tick()
        if not current() then return end
        if active then C_Timer.After(.05,tick);return end
        local began=call(debugprofilestop)
        for n=1,24 do
            if I>ei then
                local out={};for i,e in ipairs(result) do out[i]=e.point end
                callback(out);return
            end
            local rr=rows(D,I,J)
            -- No arbitrary choice among coincident floors. A signed stand
            -- with known source altitude can be supplied separately by the
            -- transit catalog; generic candidates must be unambiguous.
            if rr and #rr==1 and not rr[1].blocked and not rr[1].cave then
                local r=rr[1];local X,Y=pos(D,I,J,r);local d=(X-x)^2+(Y-y)^2
                if d<=radius^2 and policy(X,Y,X,Y) and (#result<keep or d<result[#result].distanceSquared) then
                    local p=inverse(w,X,Y,anchor.map)
                    if p then p.z,p.layer,p.name,p.approachOnly=r.z,r.layer,(type(anchor.name)=="string" and anchor.name or "Transit").." approach",true;add(p,d) end
                end
            end
            J=J+1;if J>ej then J=sj;I=I+1 end
            local now=call(debugprofilestop)
            if began and now and now-began>=.9 then break end
        end
        C_Timer.After(0,tick)
    end
    C_Timer.After(0,tick)
    return function()cancelled=true end
end
