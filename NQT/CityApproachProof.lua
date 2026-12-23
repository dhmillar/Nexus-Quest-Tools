-- SPDX-License-Identifier: GPL-3.0-or-later
-- Read-only grounded-city approach proof. Display-only, no waypoint mutation
-- or route/arrival authority.
local _,AT=...
local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end
local function finite(v)
    return ordinary(v) and type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if not ok or not ordinary(a) or not ordinary(b) or not ordinary(c) or not ordinary(d) then return end
    return a,b,c,d
end
local function field(t,k)
    if ordinary(t) and type(t)=="table" then
        local v=rawget(t,k)
        if ordinary(v) then return v end
    end
end
local function xy(v)
    if not ordinary(v) or v==nil then return end
    local a,b=call(function()return v:GetXY()end)
    if finite(a) and finite(b) then return a,b end
end
local function pos(t,map,x,y)
    local m,a,b=field(t,"map"),field(t,"x"),field(t,"y")
    return finite(m) and finite(a) and finite(b) and m==map and a==x and b==y
end
local function supported()
    local v,b=call(GetBuildInfo)
    return v=="1.60.1" and (b=="71542" or b==71542 or b=="71619" or b==71619)
end
local function grounded()
    local function off(fn,...)return call(fn,...)==false end
    return off(IsIndoors) and off(IsInInstance) and off(IsSwimming) and off(IsFlying)
        and off(UnitOnTaxi,"player") and off(UnitInVehicle,"player")
        and off(UnitIsDeadOrGhost,"player") and off(IsFalling)
        and call(UnitFactionGroup,"player")=="Alliance"
end
-- The exact 71542 and 71619 UiMapAssignment rows are byte-identical.
-- Use this bound only after independent native round-trip agreement.
local XMAX,YMAX,W,H=10238.31640625,2938.3627929688,1058.3332519532,705.7294921875
local function staticUV(x,y)
    return (YMAX-y)/W,(XMAX-x)/H
end
local function mapUV(maps,x,y)
    local v=call(CreateVector2D,x,y)
    if not v then return end
    local m,p=call(maps.GetMapPosFromWorldPos,1,v,1457)
    local u,w=xy(p)
    if m~=1457 or not finite(u) or not finite(w) or u<0 or u>1 or w<0 or w>1 then return end
    local a,b=staticUV(x,y)
    if math.abs(u-a)>.000002 or math.abs(w-b)>.000002 then return end
    return u,w
end
local function mapWorld(maps,v)
    local world,point=call(maps.GetWorldPosFromMapPos,1457,v)
    local x,y=xy(point)
    if world==1 and finite(x) and finite(y) then return x,y end
end
local function body(maps)
    if not supported() or not grounded() or call(maps.GetBestMapForUnit,"player")~=1457 then return end
    local info=call(maps.GetMapInfo,1457)
    if field(info,"mapID")~=1457 or field(info,"mapType")~=3 or field(info,"parentMapID")~=1414 then return end
    local x,y,z,w=call(UnitPosition,"player")
    if w~=1 or not finite(x) or not finite(y) or not finite(z) then return end
    local pos=call(maps.GetPlayerMapPosition,1457,"player")
    local u,v=xy(pos)
    if not finite(u) or not finite(v) or u<=0 or u>=1 or v<=0 or v>=1 then return end
    local a,b=mapWorld(maps,pos)
    local U,V=mapUV(maps,x,y)
    if not finite(a) or not finite(b) or not finite(U) or not finite(V)
        or (a-x)^2+(b-y)^2>.20^2 or math.abs(U-u)>.000002 or math.abs(V-v)>.000002 then return end
    return {x=x,y=y,z=z,u=u,v=v}
end
local function receipt(id,owner)
    local graph,maps,settings,character=AT.CityApproachProofData,C_Map,AT.db,AT.char
    local goal=graph and graph.anchors[id]
    if not goal or not ordinary(owner) or type(owner)~="table" or not maps or not settings or not character
        or settings.enabled==false or settings.showQuestRoute~=true
        or field(owner,"name")~=goal.name or not pos(owner,1457,goal.x,goal.y) then return end
    local read,confirmed,nav,selected=AT.GetTownServiceWaypoint,AT.GetConfirmedTownServiceNativeWaypoint,
        AT.GetWalkingNavigationID,AT.GetSelectedUserWaypoint
    local pinRead,pinHas=maps.GetUserWaypoint,maps.HasUserWaypoint
    local poseRead,worldRead,mapRead,positionRead=UnitPosition,maps.GetWorldPosFromMapPos,maps.GetMapPosFromWorldPos,maps.GetPlayerMapPosition
    local best,info,build,vec=maps.GetBestMapForUnit,maps.GetMapInfo,GetBuildInfo,CreateVector2D
    local function current()
        if not (AT.CityApproachProofData==graph and C_Map==maps and AT.db==settings and AT.char==character
            and settings.enabled~=false and settings.showQuestRoute==true
            and AT.GetTownServiceWaypoint==read and AT.GetConfirmedTownServiceNativeWaypoint==confirmed
            and AT.GetWalkingNavigationID==nav and AT.GetSelectedUserWaypoint==selected
            and maps.GetUserWaypoint==pinRead and maps.HasUserWaypoint==pinHas
            and UnitPosition==poseRead and maps.GetWorldPosFromMapPos==worldRead and maps.GetMapPosFromWorldPos==mapRead
            and maps.GetPlayerMapPosition==positionRead and maps.GetBestMapForUnit==best and maps.GetMapInfo==info
            and GetBuildInfo==build and CreateVector2D==vec and supported() and grounded()) then return false end
        if call(pinHas)~=true or not rawequal(call(read),owner) or not rawequal(call(confirmed),owner)
            or field(owner,"name")~=goal.name or not pos(owner,1457,goal.x,goal.y) then return false end
        local q,kind=call(nav)
        if q~=-1 or kind~="waypoint" or not pos(call(selected),1457,goal.x,goal.y) then return false end
        local p=call(pinRead)
        local a,b=xy(field(p,"position"))
        return field(p,"uiMapID")==1457 and finite(a) and finite(b) and a==goal.x and b==goal.y
    end
    if current() then return current,goal,graph,maps end
end
local function originNode(graph,pose)
    local x,y=math.floor(pose.x/graph.step),math.floor(pose.y/graph.step)
    local zlist=graph.surfaces[x..":"..y]
    if not zlist then return end
    local height,matches=nil,0
    for _,z in ipairs(zlist) do
        if math.abs(pose.z-z)<=1 then height,matches=z,matches+1 end
    end
    -- An unreadable or ambiguously close competing surface is never chosen
    -- by XY alone, even if its alternative has no eligible route.
    if matches~=1 then return end
    local found
    for i,row in ipairs(graph.nodes) do
        if row[1]==x and row[2]==y and row[3]==height then
            if found then return end
            found=i
        end
    end
    if not found then return end
    -- The caller must additionally prove a centered or exact signed
    -- centerline start; this lookup alone cannot authorize an edge.
    return found
end
local function edgeCost(graph,a,b)
    local x,y=graph.nodes[a],graph.nodes[b]
    if not x or not y then return end
    local dx,dy,dz=x[1]-y[1],x[2]-y[2],x[3]-y[3]
    if math.abs(dx)+math.abs(dy)~=1 or math.abs(dz)>4 then return end
    local reciprocal
    for _,n in ipairs(y[5])do if n==a then reciprocal=true;break end end
    if not reciprocal then return end
    return math.sqrt(graph.step^2+dz^2)
end
local function route(graph,start,goal)
    -- Small, bounded Dijkstra: edge weights include signed height changes;
    -- heap is deliberately private to this invocation.
    local distance,previous,heap={[start]=0},{},{{start,0}}
    local function push(node,value)
        local at=#heap+1
        while at>1 do
            local parent=math.floor(at/2)
            if heap[parent][2]<=value then break end
            heap[at]=heap[parent];at=parent
        end
        heap[at]={node,value}
    end
    local function pop()
        local first,last=heap[1],table.remove(heap)
        if #heap>0 then
            local at=1
            while at*2<=#heap do
                local i=at*2
                if i<#heap and heap[i+1][2]<heap[i][2] then i=i+1 end
                if heap[i][2]>=last[2] then break end
                heap[at]=heap[i];at=i
            end
            heap[at]=last
        end
        return first[1],first[2]
    end
    local visits=0
    while #heap>0 do
        local a,cost=pop()
        if distance[a]==cost then
            visits=visits+1
            if visits>#graph.nodes then return end
            if a==goal then
                local chain={}
                while a do table.insert(chain,1,a);a=previous[a] end
                return chain,cost
            end
            for _,b in ipairs(graph.nodes[a][5]) do
                local step=edgeCost(graph,a,b)
                if step then
                    local v=step+cost
                    if not distance[b] or v<distance[b] then distance[b],previous[b]=v,a;push(b,v) end
                end
            end
        end
    end
end
-- A flat, signed centerline segment can also prove a moving body.
-- No lateral connector is ever painted. The exact projected position
-- starts the line; an arbitrary off-center body remains unsupported.
local function projectedStart(graph,start,pose,target)
    local a=graph.nodes[start]
    local x,y=(a[1]+.5)*graph.step,(a[2]+.5)*graph.step
    if (pose.x-x)^2+(pose.y-y)^2<=.65^2 then
        local path,cost=route(graph,start,target)
        return path,cost
    end
    local best,bestCost,point
    for _,nextID in ipairs(a[5])do
        local b=graph.nodes[nextID]
        local cost=edgeCost(graph,start,nextID)
        if cost and a[3]==b[3] and math.abs(pose.z-a[3])<=.25 then
            local dx,dy=(b[1]-a[1])*graph.step,(b[2]-a[2])*graph.step
            local t=((pose.x-x)*dx+(pose.y-y)*dy)/(graph.step^2)
            local u,v=x+t*dx,y+t*dy
            if t>0 and t<=.5 and (pose.x-u)^2+(pose.y-v)^2<=.15^2 then
                for _,choice in ipairs({{start,t},{nextID,1-t}})do
                    local path,yards=route(graph,choice[1],target)
                    if path then
                        local distance=yards+choice[2]*cost
                        if not bestCost or distance<bestCost then
                            best,bestCost,point=path,distance,{worldX=u,worldY=v,z=a[3],layer=a[4]}
                        end
                    end
                end
            end
        end
    end
    return best,bestCost,point
end
-- A visual receipt never replaces the regular planner or its ownership.
function AT.PlanVerifiedCityApproach(serviceID,owner)
    if not finite(serviceID) then return nil,"unsupported service" end
    local current,goal,graph,maps=receipt(serviceID,owner)
    if not current then return nil,"no verified service owner" end
    local p=body(maps)
    if not p or not current() then return nil,"position or floor unavailable" end
    local start=originNode(graph,p)
    if not start then return nil,"no verified centered floor" end
    local chain,yards,first=projectedStart(graph,start,p,goal.node)
    if not chain or not current() then return nil,"no verified approach path" end
    local points={}
    if first then
        local u,v=mapUV(maps,first.worldX,first.worldY)
        if not finite(u) or not finite(v) then return nil,"projection unavailable" end
        first.map,first.x,first.y=1457,u,v
        points[1]=first
    end
    for _,id in ipairs(chain)do
        local r=graph.nodes[id]
        local x,y=(r[1]+.5)*graph.step,(r[2]+.5)*graph.step
        local u,v=mapUV(maps,x,y)
        if not finite(u) or not finite(v) then return nil,"projection unavailable" end
        points[#points+1]={map=1457,x=u,y=v,worldX=x,worldY=y,z=r[3],layer=r[4]}
    end
    local function stillCurrent()
        local q=body(maps)
        return q~=nil and current() and (q.x-p.x)^2+(q.y-p.y)^2<=.20^2 and math.abs(q.z-p.z)<=.25
    end
    if not stillCurrent() then return nil,"owner or floor changed" end
    return {points=points,yards=yards,origin={map=1457,x=p.u,y=p.v},width=W,height=H,serviceID=serviceID,status="approach_only",quality=goal.quality,
        navVersion=graph.version,arrivalAllowed=false,finalConnectorVerified=false,current=stillCurrent}
end

-- Match the actual service owner, not a manually coincident pin.
function AT.MatchCityApproachOwner(owner)
    local graph=AT.CityApproachProofData
    if not graph or not ordinary(owner) or type(owner)~="table" then return end
    for id,a in pairs(graph.anchors) do
        if field(owner,"name")==a.name and pos(owner,1457,a.x,a.y) then return id end
    end
end
-- A catalog position is not an interaction floor. This guard remains
-- independent of whether an approach is currently visible or solvable.
function AT.IsCityApproachArrivalUnverified(owner)
    if AT.MatchCityApproachOwner(owner)~=nil then return true end
    -- A 2D native pin on positively verified stacked static geometry
    -- cannot certify the requested layer; deny arrival but add no route.
    -- On an unknown build this imported current geometry is not evidence.
    if not supported() or field(owner,"map")~=1457 then return false end
    local u,v=field(owner,"x"),field(owner,"y")
    if not finite(u) or not finite(v) or u<0 or u>1 or v<0 or v>1 then return false end
    local graph=AT.CityApproachProofData
    local cells=graph and graph.layeredArrivalCells
    if not cells then return false end
    local gx=math.floor((XMAX-v*H)/graph.step)
    local gy=math.floor((YMAX-u*W)/graph.step)
    local runs=cells[gx]
    if runs then
        for i=1,#runs,2 do
            if gy>=runs[i] and gy<=runs[i+1] then return true end
        end
    end
    return false
end
