-- Passive leveling-zone arrival model. This does not produce a route,
-- select a waypoint, unlock travel, read taxi secrets, or imply a pickup.
-- The quest XP/time census remains untouched. Compare a one-time approach
-- using native ordinary chart coordinates, a recorded eligible start and
-- a walking-speed baseline; actual terrain, mounts, ships and taxis vary.
local _,AT=...
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function read(f,...)
    if not ordinary(f) or type(f)~="function" then return end
    local ok,a,b,c,d=pcall(f,...)
    if ok then
        if not ordinary(a) then a=nil end;if not ordinary(b) then b=nil end
        if not ordinary(c) then c=nil end;if not ordinary(d) then d=nil end
        return a,b,c,d
    end
end
local function field(t,k)
    if ordinary(t) and (type(t)=="table" or type(t)=="userdata") then return read(function()return t[k]end) end
end
local function number(v) return ordinary(v) and type(v)=="number" and v==v and math.abs(v)<1000000 end
local function id(v) return number(v) and v>0 and v%1==0 end
local function coord(v) return number(v) and v>0 and v<1 end
local function xy(v) return read(function()if v then return v:GetXY() end end) end
local function chart(maps,map)
    local info=read(maps.GetMapInfo,map)
    return id(map) and field(info,"mapID")==map and field(info,"mapType")==3 and id(field(info,"parentMapID"))
end
local function physical(maps,map,x,y)
    if not (coord(x) and coord(y)) then return end
    local pos=read(CreateVector2D,x,y)
    if not pos then return end
    local world,v=read(maps.GetWorldPosFromMapPos,map,pos)
    local wx,wy=xy(v)
    if not (number(world) and world>=0 and world%1==0 and number(wx) and number(wy)
        and (wx~=0 or wy~=0)) then return end
    local exact,check=read(maps.GetMapPosFromWorldPos,world,v,map)
    local gx,gy=xy(check)
    if exact~=map or not (coord(gx) and coord(gy)) or math.abs(gx-x)>.000001 or math.abs(gy-y)>.000001 then return end
    return world,wx,wy
end
local function origin(s)
    local maps,stamp=C_Map,s and s.levelingOfferIdentity
    if not (maps and s and stamp and stamp.owner==AT.char and s.historyLoaded==true
        and read(AT.IsLevelingTop10SnapshotEligible,s)==true and id(s.currentMap)
        and s.currentMap==s.rawPlayerMap and stamp.rawMapID==s.rawPlayerMap
        and s.currentPlaceID=="zone:"..s.currentMap
        and read(maps.GetBestMapForUnit,"player")==s.currentMap
        and read(IsInInstance)==false and read(UnitOnTaxi,"player")==false
        and read(IsFlying)~=true and read(IsSwimming)~=true and read(UnitIsDeadOrGhost,"player")~=true
        and chart(maps,s.currentMap)) then return end
    local x,y=xy(read(maps.GetPlayerMapPosition,s.currentMap,"player"))
    local world,wx,wy=physical(maps,s.currentMap,x,y)
    local px,py,pz,pw=read(UnitPosition,"player")
    if world==nil or pw~=world or not (number(px) and number(py) and number(pz))
        or (px-wx)^2+(py-wy)^2>4
        or maps~=C_Map or read(maps.GetBestMapForUnit,"player")~=s.currentMap then return end
    return {map=s.currentMap,world=world,x=wx,y=wy,maps=maps,
        side=stamp.faction=="Alliance" and 1 or 2}
end
local cache=setmetatable({},{__mode="k"})
local function cached(stats,maps,side)
    local c=cache[stats]
    if not c or c.maps~=maps or c.side~=side or c.forward~=maps.GetWorldPosFromMapPos
        or c.inverse~=maps.GetMapPosFromWorldPos then
        c={maps=maps,side=side,forward=maps.GetWorldPosFromMapPos,inverse=maps.GetMapPosFromWorldPos,zones={}}
        cache[stats]=c
    end
    return c
end
local function startPoints(z,s,side,map)
    local points,seen={},{}
    local function add(x,y)
        if not (coord(x) and coord(y)) then return end
        local k=x..":"..y
        if not seen[k] then seen[k]=true;points[#points+1]={x=x,y=y} end
    end
    -- Only roots that can contribute to the current optimal budget.
    -- A later, held, dungeon-exclusive or locked follow-up is not a
    -- credible starting location for a remote questing recommendation.
    local defs=AT.ForeverLevelGuideQuests or {}
    local sources={AT.LevelGuideQuestGivers or {},AT.LevelGuideMoreOffers or {},AT.NQTDB and AT.NQTDB.Starts or {}}
    for q,r in pairs(z.forecastByID or {}) do
        local d=defs[q]
        if id(q) and r.id==q and r.now==true and not (r.held or r.locked or r.dungeon)
            and r.sourceMap==map and d and d[9]==r.name and d[2]==r.level and d[1]==r.min then
            local opposed={}
            for _,src in ipairs(sources) do
                for _,g in ipairs(src[q] or {}) do
                    if g[1]==map and g[4]==3-side and id(g[5]) then opposed[g[5]]=true end
                end
            end
            for _,src in ipairs(sources) do
                for _,g in ipairs(src[q] or {}) do
                    if g[1]==map and id(g[5]) and type(g[6])=="string" and g[6]~=""
                        and (g[4]==side or g[4]==0 and not opposed[g[5]])
                        and (g[7]==nil or g[7]==0 or g[7]==1) then add(g[2],g[3]) end
                end
            end
        end
    end
    -- A current native map offer may have no bundled NPC record. It must
    -- be an exact current, eligible root of this same forecast.
    for _,p in ipairs(s.places or {}) do
        if p.map==map and p.kind=="zone" and p.id=="zone:"..map then
            for _,q in ipairs(p.quests or {}) do
                local r=z.forecastByID and z.forecastByID[q.id]
                local v=q.journeyNativePickupPoint
                if r and r.now==true and not (r.held or r.locked or r.dungeon) and q.name==r.name and q.level==r.level
                    and q.confirmed and q.status=="Pick up" and not q.held and q.top10Eligible==true
                    and v and v.nativeStart==true and v.map==map
                    and q.journeyOffers and q.journeyOffers[p.id]=="map_offer" then add(v.x,v.y) end
            end
            break
        end
    end
    return points
end
local function destination(c,z,s,map)
    local a=c.zones[map]
    if a~=nil then return a end
    local m=c.maps
    if not chart(m,map) then return end
    local world=physical(m,map,.5,.5)
    if world==nil then return end
    a={world=world,points={}}
    c.zones[map]=a
    return a
end
local function projectPoints(c,a,z,s,map)
    -- Cache positive native world transforms, not temporarily unavailable
    -- map data. Drop incomplete point collections on a later refresh.
    if a.complete then return end
    local points=startPoints(z,s,c.side,map)
    local complete=true
    local list={}
    for _,p in ipairs(points) do
        local world,x,y=physical(c.maps,map,p.x,p.y)
        if world==a.world then list[#list+1]={x=x,y=y}
        else complete=false end
    end
    a.points=list;a.complete=complete
end
local function clear(o)
    o.arrivalStatus,o.arrivalMinutes,o.arrivalRate,o.arrivalRankRate=nil,nil,nil,nil
end
function AT.RefreshLevelingZoneArrivalEstimates(stats,s,gap)
    if type(stats)~="table" then return end
    for _,z in pairs(stats) do if z.optimal then clear(z.optimal) end end
    local src=origin(s)
    if not src then return end
    local c=cached(stats,src.maps,src.side)
    for _,z in pairs(stats) do
        local o,map=z.optimal,z.place and z.place.map
        if o and id(map) and number(o.xpHour) and o.xpHour>0 and number(o.minutes) and o.minutes>0
            and number(o.xp) and o.xp>0 then
            local status,minutes
            if map==src.map then status,minutes="here",0
            else
                local a=destination(c,z,s,map)
                if a and a.world~=src.world then status="transfer"
                elseif a then
                    projectPoints(c,a,z,s,map)
                    local shortest
                    for _,v in ipairs(a.points) do
                        local d=(v.x-src.x)^2+(v.y-src.y)^2
                        if not shortest or d<shortest then shortest=d end
                    end
                    if shortest and a.complete then
                        -- Straight-line yards / nominal 7 yd/s. Not a path
                        -- or guaranteed ETA. Do not predict across worlds.
                        status,minutes="approach",math.sqrt(shortest)/420
                    else status="unknown" end
                else status="unknown" end
            end
            o.arrivalStatus=status
            if minutes~=nil then
                o.arrivalMinutes=minutes
                o.arrivalRate=math.floor(o.xp*60/(o.minutes+minutes)+.5)
                -- Ranking uses the next-level horizon rather than
                -- amortizing the commute over many future hours.
                local horizon=number(gap) and gap>0 and math.min(gap,o.xp) or o.xp
                local horizonTime=o.minutes*horizon/o.xp
                o.arrivalRankRate=horizon*60/(horizonTime+minutes)
            end
        end
    end
end
function AT.LevelingArrivalRateForRank(o)
    if not o then return end
    if o.arrivalStatus then return o.arrivalRate and (o.rankScore or o.arrivalRankRate) end
    return o.xpHour
end
