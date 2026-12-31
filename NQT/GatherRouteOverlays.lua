-- Independent opt-in herbalism route overlays. See GatherRouteData.lua for
-- source geometry. No object feed, quest route bank, or routing solver used.
local _, AT = ...
local driver, world, mini
local worldBanks=setmetatable({}, {__mode="k"})
local miniBanks=setmetatable({}, {__mode="k"})
local period, dash, gap = .15, 9, 6
local abs, sqrt, min, max, floor = math.abs,math.sqrt,math.min,math.max,math.floor
local function ordinary(v) return not issecretvalue or not issecretvalue(v) end
local function finite(v)
    return ordinary(v) and type(v)=="number" and v==v and abs(v)<math.huge
end
local function read(f,...)
    if not ordinary(f) or type(f)~="function" then return end
    local ok,a,b=pcall(f,...)
    if ok and ordinary(a) and ordinary(b) then return a,b end
end
local function member(o,k)
    if not ordinary(o) or not o then return end
    local ok,v=pcall(function() return o[k] end)
    if ok and ordinary(v) then return v end
end
local function get(o,k,...)
    return read(member(o,k),o,...)
end
local function usable(o)
    if not ordinary(o) or not o then return false end
    for k,wanted in pairs({IsForbidden=false,CanBeAccessedInContext=true,IsAnchoringRestricted=false}) do
        local f=member(o,k)
        if f and read(f,o)~=wanted then return false end
    end
    return true
end
local function allowed()
    return AT.db and AT.db.enabled==true and AT.db.gathererRouteOverlays==true
end
local function hide(bank)
    if bank and bank.visible then bank.frame:Hide();bank.visible=false end
end
local function show(bank)
    if not bank.visible then bank.frame:Show();bank.visible=true end
end
local function bankFor(bank,host,banks)
    if bank and bank.host==host then return bank end
    hide(bank)
    if banks[host] then return banks[host] end
    -- Each native map has a stable own canvas; don't relocate a previously
    -- created frame to an unverified host.
    local f=CreateFrame("Frame",nil,host)
    f:SetAllPoints(host)
    f:EnableMouse(false)
    local level=get(host,"GetFrameLevel")
    if finite(level) then f:SetFrameLevel(level+8) end
    f:Hide()
    local result={host=host,frame=f,lines={},used=0}
    banks[host]=result
    return result
end
local function line(bank,i,x,y,X,Y,anchor,thickness)
    -- Only our private line regions are modified. Existing lines stay shown
    -- when their endpoints move; the world/quest painter never sees them.
    local r=bank.lines[i]
    if not r then
        r=bank.frame:CreateLine(nil,"OVERLAY")
        r:Hide()
        r:SetColorTexture(.30,1,.40,.95)
        bank.lines[i]=r
    end
    if r.nqtHerbThickness~=thickness then r:SetThickness(thickness);r.nqtHerbThickness=thickness end
    r:SetStartPoint(anchor,bank.frame,x,y)
    r:SetEndPoint(anchor,bank.frame,X,Y)
    if i>bank.used then r:Show() end
end
local function finish(bank,used)
    for i=used+1,bank.used do bank.lines[i]:Hide() end
    bank.used=used
    if used>0 then show(bank) else hide(bank) end
end
-- Parameter interval for a line segment inside the displayed native minimap.
-- For custom mixed masks use the conservative inscribed disk: no spill
-- outside the visible texture. Square maps receive their full rectangle.
local function clip(x,y,X,Y,rx,ry,square)
    local dx,dy=X-x,Y-y
    if square then
        local lo,hi=0,1
        for axis=1,2 do
            local a,d,r=x,dx,rx
            if axis==2 then a,d,r=y,dy,ry end
            if abs(d)<1e-7 then if abs(a)>r then return end
            else
                local p,q=(-r-a)/d,(r-a)/d
                lo=max(lo,min(p,q));hi=min(hi,max(p,q))
                if hi<=lo then return end
            end
        end
        return lo,hi
    end
    local r=min(rx,ry)
    local a=dx*dx+dy*dy
    if a<1e-8 then return end
    local b=2*(x*dx+y*dy)
    local c=x*x+y*y-r*r
    local d=b*b-4*a*c
    if d<=0 then return end
    d=sqrt(d)
    local lo,hi=max(0,(-b-d)/(2*a)),min(1,(-b+d)/(2*a))
    if hi>lo then return lo,hi end
end
-- Stable dash phase starts at the guide's path endpoint and accumulates
-- along its actual arc length. Clip first, then emit only visible portions,
-- without generating or allocating all of a zone's offscreen dashes.
local function emit(bank,used,x,y,X,Y,length,phase,lo,hi,anchor,thickness)
    if not lo or length<=.0001 then return used end
    local unit=bank.dashUnit or 1
    local step=(dash+gap)*unit
    local start=phase+length*lo
    local stop=phase+length*hi
    local p=floor(start/step)*step
    while p<stop do
        local a,b=max(p,start),min(p+dash*unit,stop)
        if b-a>.12 then
            local t,u=(a-phase)/length,(b-phase)/length
            used=used+1
            line(bank,used,x+(X-x)*t,y+(Y-y)*t,x+(X-x)*u,y+(Y-y)*u,anchor,thickness)
        end
        p=p+step
    end
    return used
end
local function routes(map)
    if finite(map) and AT.GatherRouteData then return AT.GatherRouteData[map] end
end
local function worldUpdate()
    local m=WorldMapFrame
    if not usable(m) or get(m,"IsVisible")~=true then hide(world);return end
    local id=get(m,"GetMapID")
    local data=routes(id)
    local host=get(m,"GetCanvas")
    if not data or not usable(host) or get(host,"IsVisible")~=true then hide(world);return end
    local w,h=get(host,"GetWidth"),get(host,"GetHeight")
    if not (finite(w) and finite(h) and w>30 and h>30 and w<20000 and h<20000) then hide(world);return end
    world=bankFor(world,host,worldBanks)
    if world.id==id and world.w==w and world.h==h then
        if world.used>0 then show(world) end
        return
    end
    if world.id~=id then hide(world) end
    world.dashUnit=max(1,w/1002,h/668)
    local used=0
    for _,path in ipairs(data) do
        local phase=0
        for i=1,#path-2,2 do
            local x,y=path[i]*w,-path[i+1]*h
            local X,Y=path[i+2]*w,-path[i+3]*h
            local length=sqrt((X-x)^2+(Y-y)^2)
            used=emit(world,used,x,y,X,Y,length,phase,0,1,"TOPLEFT",2.5)
            phase=phase+length
        end
    end
    world.id,world.w,world.h=id,w,h
    finish(world,used)
end
-- When native size is ordinarily absent, verify a cardinal outdoor chart
-- using three public map-to-world samples and the native inverse at center.
-- Never use fallback on a protected/error/secret result. This is the same
-- north/west axis convention used by NQT's native minimap projection.
local metricCache, metricMiss
local function mapSize(id)
    local getter=C_Map.GetMapWorldSize
    if not ordinary(getter) then return end
    if type(getter)=="function" then
        local ok,w,h=pcall(getter,id)
        if not ok or not ordinary(w) or not ordinary(h) then return end
        if finite(w) and finite(h) and w>0 and h>0 then return w,h end
        if w~=nil or h~=nil then return end
    end
    local forward,inverse,vector=C_Map.GetWorldPosFromMapPos,C_Map.GetMapPosFromWorldPos,CreateVector2D
    if not ordinary(forward) or not ordinary(inverse) or not ordinary(vector)
        or type(forward)~="function" or type(inverse)~="function" or type(vector)~="function" then return end
    if metricCache and metricCache.id==id and metricCache.forward==forward and metricCache.inverse==inverse
        and metricCache.vector==vector then return metricCache.w,metricCache.h end
    local now=read(GetTime)
    if finite(now) and metricMiss and metricMiss.id==id and now<metricMiss.retry then return end
    if finite(now) then metricMiss={id=id,retry=now+2} end
    local function sample(u,v)
        local p=read(vector,u,v)
        if not p then return end
        local world,point=read(forward,id,p)
        local x,y=get(point,"GetXY")
        if finite(world) and finite(x) and finite(y) then return world,x,y end
    end
    local world,a,b=sample(.25,.25)
    local wx,c,d=sample(.75,.25)
    local wy,e,f=sample(.25,.75)
    if not (world and wx==world and wy==world and abs(c-a)<.05 and abs(f-b)<.05
        and d<b-1 and e<a-1) then return end
    local w,h=2*(b-d),2*(a-e)
    local mid=read(vector,(c+e)*.5,(d+f)*.5)
    if not mid then return end
    local map,point=read(inverse,world,mid,id)
    local x,y=get(point,"GetXY")
    if map~=id or not finite(x) or not finite(y) or abs(x-.5)*w>.5 or abs(y-.5)*h>.5 then return end
    metricCache={id=id,forward=forward,inverse=inverse,vector=vector,w=w,h=h}
    return w,h
end

local function minimapUpdate()
    local host=Minimap
    if not usable(host) or get(host,"IsVisible")~=true or not C_Map then hide(mini);return end
    local instance=read(IsInInstance)
    if instance~=false then hide(mini);return end
    local id=read(C_Map.GetBestMapForUnit,"player")
    local data=routes(id)
    -- Outdoor named subcharts (e.g. villages) may report a child UI map.
    -- Only a native parent chain and a valid player position on that exact
    -- chart can authorize display; never use an assumed nearby zone.
    for _=1,4 do
        if data or not finite(id) then break end
        local info=read(C_Map.GetMapInfo,id)
        local parent=member(info,"parentMapID")
        if not finite(parent) or parent<=0 or parent==id then break end
        id=parent; data=routes(id)
    end
    if not data then hide(mini);return end
    local pos=read(C_Map.GetPlayerMapPosition,id,"player")
    local px,py=get(pos,"GetXY")
    if not(finite(px) and finite(py) and px>=0 and py>=0 and px<=1 and py<=1 and (px~=0 or py~=0)) then
        if mini and mini.id~=id then hide(mini) end
        return -- ordinary position temporarily missing: keep last same-chart ink
    end
    local w,h=get(host,"GetWidth"),get(host,"GetHeight")
    local yards=read(C_Minimap and C_Minimap.GetViewRadius)
    local zw,zh=mapSize(id)
    if not(finite(w) and finite(h) and min(w,h)>36 and max(w,h)<2000
      and finite(yards) and yards>0 and finite(zw) and finite(zh) and zw>0 and zh>0) then
        if mini and mini.id~=id then hide(mini) end
        return
    end
    local rot=read((C_CVar and C_CVar.GetCVarBool) or GetCVarBool,"rotateMinimap")
    if type(rot)~="boolean" then hide(mini);return end
    local facing=0
    if rot then
        facing=read(GetPlayerFacing)
        if not finite(facing) then if mini and mini.id~=id then hide(mini) end;return end
    end
    local square=read(GetMinimapShape)=="SQUARE"
    mini=bankFor(mini,host,miniBanks)
    local scale=min(w,h)*.5/yards
    if mini.id==id and mini.x==px and mini.y==py and mini.w==w and mini.h==h and mini.radius==yards
       and mini.zw==zw and mini.zh==zh and mini.facing==facing and mini.square==square then
        if mini.used>0 then show(mini) end;return
    end
    if mini.id~=id then hide(mini) end
    local cosine,sine=math.cos(facing),math.sin(facing)
    local rx,ry=w*.5-2,h*.5-2
    local used=0
    for _,path in ipairs(data) do
        local phase=0
        for i=1,#path-2,2 do
            local e,n=(path[i]-px)*zw,(py-path[i+1])*zh
            local E,N=(path[i+2]-px)*zw,(py-path[i+3])*zh
            local x,y=(e*cosine+n*sine)*scale,(-e*sine+n*cosine)*scale
            local X,Y=(E*cosine+N*sine)*scale,(-E*sine+N*cosine)*scale
            local length=sqrt((X-x)^2+(Y-y)^2)
            -- Bounding-box rejection before clipping.
            if max(x,X)>=-rx and min(x,X)<=rx and max(y,Y)>=-ry and min(y,Y)<=ry then
                local lo,hi=clip(x,y,X,Y,rx,ry,square)
                used=emit(mini,used,x,y,X,Y,length,phase,lo,hi,"CENTER",2)
            end
            phase=phase+length
        end
    end
    mini.id,mini.x,mini.y,mini.w,mini.h,mini.radius,mini.zw,mini.zh,mini.facing,mini.square=id,px,py,w,h,yards,zw,zh,facing,square
    finish(mini,used)
end
local elapsed=0
local function update(_,dt)
    if not allowed() then AT.RefreshGathererRouteOverlays();return end
    elapsed=elapsed+dt
    if elapsed<period then return end
    elapsed=0
    worldUpdate()
    minimapUpdate()
end
function AT.RefreshGathererRouteOverlays()
    if not driver then return end
    if allowed() then
        elapsed=0
        driver:SetScript("OnUpdate",update)
        worldUpdate();minimapUpdate()
    else
        driver:SetScript("OnUpdate",nil)
        hide(world);hide(mini)
    end
end
function AT.InitGathererRouteOverlays()
    if driver then return end
    driver=CreateFrame("Frame")
    AT.RefreshGathererRouteOverlays()
end
