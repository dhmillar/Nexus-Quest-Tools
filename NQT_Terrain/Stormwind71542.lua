-- Exact 71542 Stormwind subset of the existing NQT tile. No external provider.
local _,AT=...
local nodes,stacked,terrain
local map,step=1453,1600/201
-- Nav0 header, x-major tile number, one-based packed keys.
local k,ny=315-1,23
local baseX,baseY=(-30+math.floor(k/ny))*67,(-14+k%ny)*67
local lease,held,busy
local abs,sqrt,floor=math.abs,math.sqrt,math.floor
local function readable(v)
    return type(issecretvalue)=="function" and issecretvalue(v)==false
end
local function normal(n)
    return readable(n) and type(n)=="number" and n==n and abs(n)<1e12
end
local function requireTrue(ok,why)
    if not ok then error(why or "sw_chart",0) end
end
local function xy(pos,uv)
    requireTrue(readable(pos) and pos~=nil)
    local a,b=pos:GetXY()
    requireTrue(normal(a) and normal(b) and (not uv or a>0 and a<1 and b>0 and b<1))
    return a,b
end
local function distance(x,y) return sqrt(x*x+y*y) end
local function center(i)
    return (floor(i/67)+baseX+.5)*step,(i%67+baseY+.5)*step
end
local function cell(x,y)
    local a,b=floor(x/step)-baseX,floor(y/step)-baseY
    requireTrue(a>=0 and a<67 and b>=0 and b<67,"sw_range")
    local i=a*67+b
    requireTrue(not stacked[i],"sw_floor")
    requireTrue(nodes[i],"sw_blocked")
    return i
end
local api={"GetBestMapForUnit","GetMapInfo","IsCityMap","GetMapWorldSize","GetPlayerMapPosition","GetWorldPosFromMapPos",
    "GetMapPosFromWorldPos","GetUserWaypoint","HasUserWaypoint"}
local globals={"issecretvalue","CreateVector2D","GetBuildInfo","GetTime","UnitPosition","UnitFactionGroup","IsIndoors",
    "IsInInstance","IsSwimming","IsFlying","IsFalling","UnitOnTaxi","UnitInVehicle","UnitIsDeadOrGhost","InCombatLockdown"}
local readers={"GetWalkingNavigationID","GetSelectedUserWaypoint","GetSignedOverviewPinEpoch","IsFactionWalkSegmentSafe",
    "GetBundledWalkingAPI","GetFocusedQuestWalkingPath","GetWaypointPlayerCoordinates","GetWalkingTravelSuspension",
    "DecodeStormwind315","WalkSW71542","CheckSW71542","RevokeStationaryNativePinHold","GetNativeUserWaypoint",
    "DoesPublishedWaypointMatch","RenderWorldQuestRoute","RefreshQuestRoute"}
-- TownServices binds once during addon loading. A persisted pin alone
-- cannot grant a route, nor can a local service or another pin producer.
local merchantReader
function AT.BindSWMerchant(reader)
    if not merchantReader and type(reader)=="function" then merchantReader=reader end
    AT.BindSWMerchant=nil
end
local function bind(t,first)
    local function check(obj,keys)
        for _,key in ipairs(keys) do
            if first then t[key]=obj[key] end
            requireTrue(type(t[key])=="function" and rawequal(t[key],obj[key]),"sw_stale")
        end
    end
    requireTrue(rawequal(t.maps,C_Map) and rawequal(t.char,AT.char) and rawequal(t.db,AT.db)
        and rawequal(t.atlas,AT.NQTDB) and t.atlas and t.hazards and rawequal(t.hazards,t.atlas.FactionSettlementHazards)
        and t.regions and rawequal(t.regions,t.hazards[0]) and #t.regions>0
        and rawequal(t.road,AT.GetRoadWalkingAPI)
        and t.char and rawequal(t.service,t.char.townServicePin) and t.db and t.db.enabled~=false and t.db.showQuestRoute~=false
        and OpenMap==nil and OpenMapAPI==nil and MapWiseAPI==nil,"sw_stale")
    if t.service~=nil or merchantReader and merchantReader() then
        requireTrue(t.quest==-1 and type(t.merchant)=="function" and rawequal(t.merchant,merchantReader()),"sw_stale")
        local x,y,z,u,v=t.merchant(t.service,t.epoch)
        requireTrue(normal(x) and normal(y) and normal(z) and normal(u) and normal(v),"sw_stale")
        t.mu,t.mv=u,v
        t.mx,t.my,t.mz=x,y,z
    end
    requireTrue(terrain and t.key==terrain.key and rawequal(t.terrain,terrain) and terrain.current(),"sw_stale")
    check(C_Map,api)
    check(_G,globals)
    check(AT,readers)
    local now=t.GetTime()
    requireTrue(normal(now) and now>=t.last and now<t.at+120,"sw_stale")
    t.last=now
end
-- Forever 71542 UiMap 1453 is a Zone under 1415. Its exported flags are
-- zero. The native city query is a separate, non-nullable boolean.
local function stormwind(t)
    local best=t.GetBestMapForUnit("player")
    if not normal(best) or best~=map then return false end
    local info=t.GetMapInfo(map)
    if not readable(info) or type(info)~="table" then return false end
    local id,kind,flags=rawget(info,"mapID"),rawget(info,"mapType"),rawget(info,"flags")
    local parent,name=rawget(info,"parentMapID"),rawget(info,"name")
    if not (normal(id) and id==map and normal(kind) and kind>=0 and kind<=6 and kind%1==0
        and normal(parent) and parent==1415
        and readable(name) and type(name)=="string" and name~=""
        and normal(flags) and flags>=0 and flags<2^22 and flags%1==0) then return false end
    local city=t.IsCityMap(map)
    if not readable(city) or type(city)~="boolean" then return false end
    if not (kind==3 and kind==Enum.UIMapType.Zone
        and Enum.UIMapFlag.IsCityMap==1048576 and Enum.UIMapFlag.NoWorldPositions==128
        and floor(flags/128)%2==0
        and (flags==0 or city and floor(flags/1048576)%2==1)) then return false end
    if t.mapFlags~=nil then
        return t.mapFlags==flags and t.city==city and t.mapName==name
    end
    t.mapFlags,t.city,t.mapName=flags,city,name
    return true
end
local function context(t)
    local version,build=t.GetBuildInfo()
    requireTrue(version=="1.60.1" and (build=="71542" or build==71542) and t.UnitFactionGroup("player")=="Alliance"
        and t.IsIndoors()==false and t.IsInInstance()==false and t.IsSwimming()==false and t.IsFlying()==false
        and t.IsFalling()==false and t.UnitOnTaxi("player")==false and t.UnitInVehicle("player")==false
        and t.UnitIsDeadOrGhost("player")==false and t.InCombatLockdown()==false
        and not t.GetWalkingTravelSuspension(),"sw_stale")
    requireTrue(stormwind(t),"sw_stale")
end
local function forward(t,u,v)
    local world,p=t.GetWorldPosFromMapPos(map,t.CreateVector2D(u,v))
    requireTrue(normal(world) and world==0)
    return xy(p)
end
local function inverse(t,x,y)
    local id,p=t.GetMapPosFromWorldPos(0,t.CreateVector2D(x,y),map)
    requireTrue(normal(id) and id==map)
    return xy(p,true)
end
local function chart(t,u,v)
    local x,y=forward(t,u,v)
    local a,b=inverse(t,x,y)
    local err=math.max(distance(x-t.north+v*t.h,y-t.west+u*t.w),distance((a-u)*t.w,(b-v)*t.h))
    t.residue=math.max(t.residue,err)
    requireTrue(err<=.08)
    return x,y
end
-- UiMapAssignment 46763, world 0. Use the independently measured chart.
-- The rounded public bounds only veto inconsistent native measurements.
local function confirmAssignment(t)
    if t.mapFlags~=0 then return end
    local x,y=chart(t,.25,.25)
    local north,west=x+.25*t.h,y+.25*t.w
    requireTrue(abs(north+7995.83)<=.08 and abs(west-1722.92)<=.08
        and abs(north-t.h+9154.17)<=.08 and abs(west-t.w+14.584)<=.08
        and abs(t.w-1737.504)<=.08 and abs(t.h-1158.34)<=.08,"sw_chart")
    chart(t,.42,.44)
end
local function body(t,from)
    local u,v=xy(t.GetPlayerMapPosition(map,"player"),true)
    local x,y,z,world=t.UnitPosition("player")
    requireTrue(normal(x) and normal(y) and normal(z) and normal(world) and world==0,"sw_floor")
    local a,b=chart(t,u,v)
    local pu,pv=inverse(t,x,y)
    t.bodyError=math.max(distance(x-a,y-b),distance((pu-u)*t.w,(pv-v)*t.h))
    requireTrue(t.bodyError<=.12 and (not from or from.map==map and distance((from.x-u)*t.w,(from.y-v)*t.h)<=.12))
    return x,y,z,u,v
end
local function calibrate(t)
    bind(t,true)
    context(t)
    t.w,t.h=t.GetMapWorldSize(map)
    requireTrue(normal(t.w) and normal(t.h) and t.w>100 and t.h>100)
    local a,b=forward(t,.25,.25)
    t.north,t.west=a+.25*t.h,b+.25*t.w
    chart(t,.25,.25)
    chart(t,.75,.25)
    chart(t,.25,.75)
    chart(t,.42,.44)
    bind(t)
end
function AT.StopSW71542() held,lease=nil,nil end
function AT.RevokeSW71542()
    AT.StopSW71542()
    nodes,stacked,terrain=nil,nil,nil
    if AT.WithdrawSW71542 then AT.WithdrawSW71542() end
end

-- Offline verification compared every eligible directed edge, height and
-- endpoint to build 71542. These checks identify only the existing NQT
-- input, which remains in its original attributed world data file.
local function loadReleased315()
    if terrain then requireTrue(terrain.current(),"sw_stale");return end
    local atlas=AT.NQTDB
    local worlds=atlas.RouteWorlds
    local D=worlds[0]
    local tiles=D.tiles
    local packed=tiles[315]
    local decode=AT.DecodeStormwind315
    local function current()
        return rawequal(atlas,AT.NQTDB) and rawequal(worlds,atlas.RouteWorlds) and rawequal(D,worlds[0])
            and rawequal(tiles,D.tiles) and packed==tiles[315] and rawequal(decode,AT.DecodeStormwind315)
            and D.world==0 and D.codec=="nq1" and D.navigationBuild==71139 and D.cells==67
            and D.nx==42 and D.ny==23 and D.tx==-30 and D.ty==-14
            and D.endpointFlags2==true and D.layerTransit==true and D.centerline==true
    end
    requireTrue(current() and type(packed)=="string" and #packed==14010,"sw_stale")
    -- Fast corruption checks on first use. stage.py pins the whole input ZIP.
    local a,b=0,0
    for i=1,#packed do
        local c=packed:byte(i)
        a,b=(a*131+c)%2147483647,(b*257+c)%2147483647
    end
    requireTrue(a==1666118785 and b==104210735,"sw_stale")
    local bytes=decode(D,packed)
    requireTrue(type(bytes)=="string" and #bytes==4489*3 and current(),"sw_stale")
    a,b=0,0
    for i=1,#bytes do
        local c=bytes:byte(i)
        a,b=(a*131+c)%2147483647,(b*257+c)%2147483647
    end
    requireTrue(a==225459096 and b==167750303,"sw_stale")
    local points,layers={},{}
    local count=0
    for i=0,4488 do
        local mask,l,h=bytes:byte(i*3+1,i*3+3)
        if mask>0 then
            local value=l+256*h
            if value>=32768 then value=value-65536 end
            if value%2==1 then layers[i]=true
            elseif value%4==0 then
                points[i]={value/2,mask}
                count=count+1
            end
        end
    end
    requireTrue(count==1182,"sw_stale")
    nodes,stacked,terrain=points,layers,{current=current}
end

-- Added local charts. One tile per solve. No off-tile neighbor access.
local extra={[314]={-8910,-8540,310,533,7932,1927945895,1092297258,382071160,341479537,"111111111111111111111111111111111111111111111111111111111111111111111111111111111",261},[338]={-8533,-8220,534,870,10296,2103921048,1469425998,1662412415,1574613197,"111111111111111111111111111111111111111111111111111111111111111111111111111111111",448}}
local stamp="NQT-71542-local-194f61fc3d2fb31bbba2b227b5e84d43c80e2f25c78286770df164a6176eb64f"
local function inside(r,x,y,inset)
    return x>=r[1]+inset and x<=r[2]-inset and y>=r[3]+inset and y<=r[4]-inset
end
local function chartFits(t)
    return abs(t.w-1737.5)<=.1 and abs(t.h-1158.34)<=.1
        and abs(t.north+7995.83)<=.1 and abs(t.west-1722.92)<=.1
        and abs(t.north-t.h+9154.17)<=.1 and abs(t.west-t.w+14.584)<=.1
end
local function sector(x,y)
    local tx,ty=floor(x/step/67),floor(y/step/67)
    requireTrue(tx>=-30 and tx<12 and ty>=-14 and ty<9,"sw_range")
    local key=(tx+30)*23+(ty+14)+1
    local r=extra[key]
    requireTrue(key==315 or (r and inside(r,x,y,0)),"sw_range")
    return key,tx,ty,r
end
local function loadTile(t)
    local x,y,z,world=UnitPosition("player")
    requireTrue(normal(x) and normal(y) and normal(z) and normal(world) and world==0,"sw_floor")
    local key,tx,ty,r=sector(x,y)
    if terrain and terrain.key~=key then nodes,stacked,terrain=nil,nil,nil end
    t.key=key
    if key==315 then
        baseX,baseY=-17*67,67
        loadReleased315()
        terrain.key=315
        t.revision="NQT-71542-0-315-2133"
        return
    end
    t.revision=stamp.."-"..key
    if terrain then requireTrue(terrain.current(),"sw_stale");return end
    local atlas=AT.NQTDB
    local worlds=atlas.RouteWorlds
    local D=worlds[0]
    local tiles=D.tiles
    local packed=tiles[key]
    local decode=AT.DecodeStormwindLocal
    local function current()
        return rawequal(atlas,AT.NQTDB) and rawequal(worlds,atlas.RouteWorlds) and rawequal(D,worlds[0])
            and rawequal(tiles,D.tiles) and packed==tiles[key] and rawequal(decode,AT.DecodeStormwindLocal)
            and D.world==0 and D.codec=="nq1" and D.navigationBuild==71139 and D.cells==67
            and D.nx==42 and D.ny==23 and D.tx==-30 and D.ty==-14
            and D.endpointFlags2==true and D.layerTransit==true and D.centerline==true
    end
    local function matches(data,a,b)
        local p,q=0,0
        for i=1,#data do
            local c=data:byte(i)
            p,q=(p*131+c)%2147483647,(q*257+c)%2147483647
        end
        return p==a and q==b
    end
    requireTrue(current() and type(packed)=="string" and #packed==r[5]
        and matches(packed,r[6],r[7]),"sw_stale")
    local bytes=decode(D,key,packed)
    requireTrue(type(bytes)=="string" and #bytes==4489*3 and current()
        and matches(bytes,r[8],r[9]),"sw_stale")
    local points,layers,count={},{},0
    baseX,baseY=tx*67,ty*67
    for i=0,4488 do
        local mask,l,h=bytes:byte(i*3+1,i*3+3)
        if mask>0 then
            local v=l+256*h
            if v>=32768 then v=v-65536 end
            local block=floor(i/67/8)*9+floor(i%67/8)+1
            local a,b=center(i)
            if v%2==1 then layers[i]=true
            elseif v%4==0 and r[10]:byte(block)==49 and inside(r,a,b,4) then
                points[i]={v/2,mask}
                count=count+1
            end
        end
    end
    requireTrue(count==r[11] and current(),"sw_stale")
    nodes,stacked,terrain=points,layers,{current=current,key=key}
end

local questKeys={"GetNextWaypointForMap","GetNextWaypoint","IsOnQuest","ReadyForTurnIn","IsFailed","GetQuestObjectives"}
local guideReader=AT.ReadGuideObjectiveFocus
local orderReader=AT.ReadOrderObjectiveFocus
local function guideOwner(id,kind)
    if kind=="order" and orderReader and rawequal(orderReader,AT.ReadOrderObjectiveFocus) then
        return (orderReader(id))
    end
    if kind=="hud" and guideReader and rawequal(guideReader,AT.ReadGuideObjectiveFocus) then
        return (guideReader(id))
    end
    return nil
end
local function objective(t,id,kind)
    local q,s=t.log,t.stock
    local owner,e=t.GetSignedOverviewPinEpoch()
    requireTrue(id==t.quest and owner==nil and e==t.epoch
        and (not t.guide and kind=="selected" or t.guide and rawequal(t.guide,guideOwner(id,kind)))
        and rawequal(q,C_QuestLog) and rawequal(s,C_SuperTrack)
        and rawequal(t.tracking,s.IsSuperTrackingQuest) and rawequal(t.selected,s.GetSuperTrackedQuestID)
        and rawequal(t.retired,AT.IsCompletedNativeQuestObjectivePoint)
        and rawequal(t.targets,AT.GetFocusedQuestRouteTargets)
        and rawequal(t.source,AT.GetQuestNavigationID)
        and t.HasUserWaypoint()==false and t.GetUserWaypoint()==nil,"sw_stale")
    for _,key in ipairs(questKeys) do requireTrue(rawequal(t[key],q[key]),"sw_stale") end
    requireTrue(t.selected()==id and t.tracking()==true and t.IsOnQuest(id)==true
        and t.ReadyForTurnIn(id)==false and t.IsFailed(id)==false,"objective_missing")
    local m,u,v=t.GetNextWaypoint(id)
    local x,y=t.GetNextWaypointForMap(id,map)
    requireTrue(normal(m) and m==map and normal(u) and normal(v) and normal(x) and normal(y)
        and u>0 and u<1 and v>0 and v<1 and x==u and y==v
        and t.retired(id,map,u,v)==false,"objective_missing")
    local rows=t.GetQuestObjectives(id)
    requireTrue(readable(rows) and type(rows)=="table" and #rows==1,"objective_missing")
    local item=rows[1]
    requireTrue(readable(item) and type(item)=="table" and readable(item.finished) and item.finished==false and readable(item.type)
        and type(item.type)=="string" and normal(item.numFulfilled) and normal(item.numRequired)
        and item.numFulfilled>=0 and item.numFulfilled<item.numRequired,"objective_missing")
    if t.kind then
        requireTrue(t.kind==item.type and t.done==item.numFulfilled and t.total==item.numRequired
            and t.u==u and t.v==v,"sw_stale")
    else
        t.kind,t.done,t.total,t.u,t.v=item.type,item.numFulfilled,item.numRequired,u,v
    end
    return nil,e,u,v
end
local function ownership(t,r)
    local id,kind=t.GetWalkingNavigationID()
    if t.quest>0 then return objective(t,id,kind) end
    local p,open,raw=t.GetSelectedUserWaypoint()
    local owner,e=t.GetSignedOverviewPinEpoch()
    local q=owner and owner.placement
    local has=t.HasUserWaypoint()
    requireTrue(id==-1 and kind=="waypoint" and open==nil and raw==map and p and p.map==map
        and normal(p.x) and normal(p.y) and q and owner.epoch==e and e==t.epoch and e>0
        and rawequal(owner.maps,t.maps) and rawequal(owner.owner,t.char)
        and rawequal(owner.get,t.GetUserWaypoint) and rawequal(owner.has,t.HasUserWaypoint)
        and q.map==map and q.x==p.x and q.y==p.y and readable(has) and has==true,"sw_pin")
    local native=t.GetUserWaypoint()
    requireTrue(readable(native) and type(native)=="table" and normal(native.uiMapID),"sw_pin")
    local u,v=xy(native.position,true)
    requireTrue(native.uiMapID==map and u==p.x and v==p.y and (not r or rawequal(owner,r.owner)
        and e==r.e and u==r.u and v==r.v),"sw_pin")
    if t.service then requireTrue(t.mu==u and t.mv==v,"sw_pin") end
    return owner,e,u,v
end
local delta={-67,67,1,-1,68,-68,66,-66}
local bit={2,1,4,8,16,128,32,64}
local back={2,1,4,3,6,5,8,7}
local cornerX,cornerY={[5]=2,[6]=1,[7]=2,[8]=1},{[5]=3,[6]=4,[7]=4,[8]=3}
local function linked(i,k)
    local a=nodes[i]
    local j=i+delta[k]
    local b=nodes[j]
    if not (a and b and abs(i%67-j%67)<=1 and abs(a[1]-b[1])<=2) then return false end
    if floor(a[2]/bit[k])%2~=1 or floor(b[2]/bit[back[k]])%2~=1 then return false end
    if k<=4 or terrain.key==315 and a[2]==255 and b[2]==255 then return true end
    -- Additional diagonals have a reciprocal diagonal AND all four
    -- cardinal sides. Both complete sets were checked against 71542.
    local p,q=cornerX[k],cornerY[k]
    return linked(i,p) and linked(i,q) and linked(j,back[p]) and linked(j,back[q])
end
-- Clip only along a recorded reciprocal segment. Never draw a lateral connector.
local function endpoint(i,x,y,player,manual)
    local X,Y=center(i)
    local tol=player and .65 or .12
    local centerGap=distance(x-X,y-Y)
    if centerGap<=(manual and .01 or tol) then return {X,Y,nodes[i][1]},centerGap end
    local hit,best,gap,second=nil,nil,centerGap,math.huge
    for k,d in ipairs(delta) do
        local j=i+d
        if linked(i,k) then
            local a,b=center(j)
            local f=((x-X)*(a-X)+(y-Y)*(b-Y))/(step*step*(k>4 and 2 or 1))
            local px,py=X+f*(a-X),Y+f*(b-Y)
            if f>0 and f<=.5 then
                local off=distance(x-px,y-py)
                if off<=tol then
                    requireTrue(not hit,"sw_blocked")
                    hit={px,py,nodes[i][1]+f*(nodes[j][1]-nodes[i][1]),other=j}
                end
                if manual and off<gap then
                    second,gap=gap,off
                    best={px,py,nodes[i][1]+f*(nodes[j][1]-nodes[i][1]),other=j}
                elseif manual and off<second then second=off end
            end
        end
    end
    if hit then
        local residual=distance(x-hit[1],y-hit[2])
        if not manual or residual<=.01 then return hit,residual end
    end
    requireTrue(not player,"sw_floor")
    -- Only a native manual pin can request an approach. Require a unique
    -- closest incident half-edge, well inside this same cell. The gap has
    -- no clearance proof and is never a segment, walking cost or arrival.
    requireTrue(manual and best and gap<=3.5 and second-gap>.16
        and math.max(abs(x-X),abs(y-Y))<step/2-.16,"sw_blocked")
    return best,gap
end
local function vertex(t,x,y)
    local u,v=inverse(t,x,y)
    local a,b=chart(t,u,v)
    requireTrue(distance(x-a,y-b)<=.08)
    return {map=map,x=u,y=v}
end
local function solve(t,start,goal,owner,e,u,v,first,last)
    local queue,prev,depth={start},{[start]=false},{[start]=0}
    -- Same FIFO order and dequeue cap. One edge changes each grid axis by at most one.
    local limit,gx,gy=24,floor(goal/67),goal%67
    requireTrue(abs(floor(start/67)-gx)<=limit and abs(start%67-gy)<=limit,"sw_range")
    for n=1,192 do
        local i=queue[n]
        if not i or prev[goal] then break end
        local left=limit-depth[i]
        if depth[i]<12 or (left>0 and abs(floor(i/67)-gx)<=left and abs(i%67-gy)<=left) then
            for k,d in ipairs(delta) do
                local j=i+d
                if prev[j]==nil and linked(i,k) then
                    prev[j],depth[j]=i,depth[i]+1
                    queue[#queue+1]=j
                end
            end
        end
    end
    requireTrue(prev[goal],"sw_range")
    local ids,i={},goal
    while i do table.insert(ids,1,i); i=prev[i] end
    local path={sw71542=true,swQuest=t.quest,navVersion=t.revision,waypoints={},cumulativeYards={},roadAware=false,yards=0}
    local exact={}
    for n,j in ipairs(ids) do
        local x,y=center(j)
        exact[n]={x,y,nodes[j][1]}
    end
    if first.other==ids[2] then exact[1]=first
    elseif first.other then table.insert(exact,1,first) end
    if last.other==ids[#ids-1] then exact[#exact]=last
    elseif last.other then exact[#exact+1]=last end
    for n,a in ipairs(exact) do
        local p=vertex(t,a[1],a[2])
        if n>1 then
            local b=exact[n-1]
            a.len=distance(a[1]-b[1],a[2]-b[2])
            requireTrue(a.len>.01 and a.len<=step*sqrt(2)+.001,"sw_range")
            path.yards=path.yards+a.len
        end
        path.waypoints[n],path.cumulativeYards[n]=p,path.yards
        a.x,a.y,a.cost=p.x,p.y,path.yards
    end
    return {owner=owner,e=e,u=u,v=v,path=path,exact=exact,goal=goal}
end
local function verify(t,r,x,y,z,project)
    local path=r.path
    requireTrue(path.sw71542==true and path.swQuest==t.quest and path.roadAware==false
        and path.navVersion==t.revision and #path.waypoints==#r.exact
        and path.swApproach==r.approach
        and #path.cumulativeYards==#r.exact and path.yards==r.exact[#r.exact].cost,"sw_stale")
    local fit=false
    for n,a in ipairs(r.exact) do
        local p=path.waypoints[n]
        requireTrue(p.map==map and p.x==a.x and p.y==a.y and path.cumulativeYards[n]==a.cost,"sw_stale")
        if project then
            local ax,ay=chart(t,p.x,p.y)
            requireTrue(distance(a[1]-ax,a[2]-ay)<=.08)
        end
        if n>1 then
            local prev=r.exact[n-1]
            local X,Y=prev[1],prev[2]
            local A,B=a[1],a[2]
            local f=math.max(0,math.min(1,((x-X)*(A-X)+(y-Y)*(B-Y))/(a.len*a.len)))
            if distance(x-X-f*(A-X),y-Y-f*(B-Y))<=.65
                and abs(z-prev[3]-f*(a[3]-prev[3]))<=1.5 then fit=true end
            if project then requireTrue(t.IsFactionWalkSegmentSafe(path.waypoints[n-1],p)==true,"sw_blocked") end
        end
    end
    requireTrue(fit,"sw_floor")
end
local function read(from,w,h,expected,target)
    local t=lease
    bind(t)
    context(t)
    local owner,e,u,v=ownership(t,held)
    requireTrue(not target or target.map==map and u==target.x and v==target.y,"sw_stale")
    local W,H=t.GetMapWorldSize(map)
    requireTrue(normal(W) and normal(H) and W==t.w and H==t.h and (not from or w==W and h==H))
    confirmAssignment(t)
    if t.key~=315 then requireTrue(chartFits(t),"sw_chart") end
    local x,y,z=body(t,from)
    local px,py=chart(t,u,v)
    -- A footprint identifies coverage only. Never load a second graph or join tiles.
    if not held and chartFits(t) then
        requireTrue(sector(x,y)==t.key,"sw_range")
        requireTrue(sector(px,py)==t.key,"sw_sector")
    elseif t.key~=315 then
        local r=extra[t.key]
        requireTrue(r and inside(r,x,y,0) and inside(r,px,py,0),"sw_range")
    end
    local goal=cell(px,py)
    local start=cell(x,y)
    local r=held
    if expected then requireTrue(r and r.path==expected,"sw_stale") end
    if not r then
        local last,gap=endpoint(goal,px,py,false,t.quest==-1)
        local first=endpoint(start,x,y,true)
        requireTrue(abs(z-first[3])<=1.5,"sw_floor")
        if start==goal then return nil,nil,"sw_local" end
        r=solve(t,start,goal,owner,e,u,v,first,last)
        if t.quest==-1 and gap>.01 then
            r.approach=gap
            r.path.swApproach=gap
        end
        r.px,r.py=px,py
    end
    local endpt=r.exact[#r.exact]
    if t.service then
        requireTrue(distance(t.mx-px,t.my-py)<=.12 and abs(t.mz-endpt[3])<=1.5,"sw_floor")
    end
    requireTrue(r.goal==goal and r.px==px and r.py==py
        and distance(px-endpt[1],py-endpt[2])<=(r.approach or .12),"sw_blocked")
    if from then
        requireTrue(t.IsFactionWalkSegmentSafe(r.path.waypoints[#r.exact],target)==true
            and (held or t.IsFactionWalkSegmentSafe(from,r.path.waypoints[1])==true),"sw_blocked")
    end
    verify(t,r,x,y,z,not expected)
    ownership(t,r)
    requireTrue(stormwind(t),"sw_stale")
    bind(t)
    local current,epoch=t.GetSignedOverviewPinEpoch()
    requireTrue(rawequal(current,r.owner) and epoch==e and lease==t and (not expected or held==r),"sw_stale")
    held=r
    return r.path,{map=map,x=u,y=v},"routed"
end
local function begin(quest,epoch)
    local t={maps=C_Map,char=AT.char,db=AT.db,atlas=AT.NQTDB,road=AT.GetRoadWalkingAPI,residue=0,
        at=GetTime(),quest=quest,epoch=epoch}
    t.service=t.char and t.char.townServicePin
    if t.service~=nil and merchantReader then t.merchant=merchantReader() end
    t.last,t.hazards=t.at,t.atlas.FactionSettlementHazards
    t.regions=t.hazards and t.hazards[0]
    if quest>0 then
        t.log,t.stock=C_QuestLog,C_SuperTrack
        t.tracking,t.selected=t.stock.IsSuperTrackingQuest,t.stock.GetSuperTrackedQuestID
        t.retired,t.targets,t.source=AT.IsCompletedNativeQuestObjectivePoint,AT.GetFocusedQuestRouteTargets,AT.GetQuestNavigationID
        for _,key in ipairs(questKeys) do t[key]=t.log[key] end
    end
    loadTile(t)
    t.terrain=terrain
    calibrate(t)
    lease=t
end
local function offer(quest,from,w,h,target)
    local version,build=GetBuildInfo()
    if version~="1.60.1" or (build~="71542" and build~=71542) then AT.StopSW71542();return false end
    local id,kind=AT.GetWalkingNavigationID()
    local guide=quest>0 and guideOwner(id,kind)
    if id~=quest or not (quest==-1 and kind=="waypoint" or quest>0 and (kind=="selected" or guide)) then return false end
    local owner,e=AT.GetSignedOverviewPinEpoch()
    if quest==-1 and not (owner and owner.placement and owner.epoch==e and e>0) then
        AT.StopSW71542()
        return true,nil,nil,"sw_pin"
    end
    if not lease then begin(quest,e);lease.guide=guide end
    requireTrue(lease.quest==quest and lease.epoch==e,"sw_stale")
    return true,read(from,w,h,nil,target)
end
local function failed(why)
    AT.StopSW71542()
    if why=="sw_floor" or why=="sw_blocked" or why=="sw_range" or why=="sw_pin" or why=="sw_stale"
        or why=="sw_sector" or why=="objective_missing" then return why end
    return "sw_chart"
end
function AT.WalkSW71542(quest,from,w,h,target)
    if AT.IsTerrainWorkAllowed and AT.IsTerrainWorkAllowed()~=true then return end
    if busy then return true,nil,nil,"sw_stale" end
    busy=true
    local ok,handled,path,goal,reason=pcall(offer,quest,from,w,h,target)
    busy=nil
    if not ok then return true,nil,nil,failed(handled) end
    return handled,path,goal,reason
end
function AT.CheckSW71542(path,id)
    if AT.IsTerrainWorkAllowed and AT.IsTerrainWorkAllowed()~=true then return end
    if busy or id~=map or not held or not lease or held.path~=path then return false end
    busy=true
    local ok,value=pcall(read,nil,nil,nil,path)
    busy=nil
    if not ok or value~=path then AT.StopSW71542();return false end
    return true
end
