-- Independent opt-in herbalism route overlays. See GatherRouteData.lua for
-- source geometry. No object feed, quest route bank, or routing solver used.
local _, AT = ...
local driver, world, mini
local overlayEpoch=0
local updating,refreshPending=false,false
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
local function settingsAllowed()
    return AT.db and AT.db.enabled==true and AT.db.gathererRouteOverlays==true
end
local function contextAllowed(fresh)
    return not AT.IsTerrainWorldAllowed or AT.IsTerrainWorldAllowed(fresh)==true
end
local function allowed()
    return settingsAllowed() and contextAllowed()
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
-- OpenMap v0.8.19.2 (API 7) can make the stock scroll child transparent
-- while its visible stitched or controller map takes over. Read only its
-- exposed map/projection functions; never change the map or another addon's
-- frame, alpha, settings, or pins. A successful overlay has its own bank.
local function readMany(f,...)
    if not ordinary(f) or type(f)~="function" then return end
    local ok,a,b,c,d,e=pcall(f,...)
    if ok and ordinary(a) and ordinary(b) and ordinary(c) and ordinary(d) and ordinary(e) then
        return a,b,c,d,e
    end
end
local function shownSurface(host)
    if not usable(host) or get(host,"IsVisible")~=true then return false end
    local getter=member(host,"GetEffectiveAlpha") or member(host,"GetAlpha")
    if getter then
        local a=read(getter,host)
        if not finite(a) or a<=0 then return false end
    end
    return true
end
local function worldSurface(m,id)
    local host=get(m,"GetCanvas")
    local port=member(m,"ScrollContainer")
    local api=OpenMapAPI
    if ordinary(api) and type(api)=="table" and member(api,"major")==1 then
        local mod=get(OpenMap,"GetModule","worldmap",true)
        if read(member(mod,"DungeonViewShown"))==true then return end
        local version=member(api,"version")
        local showing
        if finite(version) and version>=6 then showing=read(member(api,"Showing")) end
        local art=read(member(api,"ArtTopLevel"))
        if showing=="pad" then
            local pad,chart=readMany(member(api,"GetPadMap"))
            if shownSurface(pad) and finite(art) and ordinary(chart) and chart~=nil then
                return pad,get(pad,"GetParent"),"pad",api,art,nil,chart
            end
            return
        end
        local stitched=showing=="stitched" or (showing==nil and read(member(api,"IsStitched"))==true)
        if stitched then
            if read(member(mod,"OwnViewOn"))==true then
                local own,scale,pinLevel,strata=readMany(member(mod,"OwnCanvas"))
                if shownSurface(own) and finite(scale) and scale>0 and finite(pinLevel)
                    and type(strata)=="string" and finite(art) then
                    return own,get(own,"GetParent") or port,"stitched",api,art,pinLevel,id,strata
                end
                -- Positive alternate ownership is not permission to paint
                -- a transparent stock canvas during the handoff.
                return
            end
            if shownSurface(host) and finite(art) then
                return host,port,"stitched",api,art,nil,id
            end
            return
        end
        if read(member(mod,"PadViewShown"))==true or read(member(mod,"OwnViewOn"))==true then return end
    end
    if shownSurface(host) then return host,port,"stock",nil,nil,nil,id end
end
-- Quest visuals use the very same read-only visible surface receipt, even
-- if the independent Gatherer checkbox is disabled. No frame is created here.
function AT.GetNQTVisibleWorldMapSurface(map,id)
    if not usable(map) or get(map,"IsVisible")~=true then return end
    local actual=get(map,"GetMapID")
    if not finite(actual) or actual~=id then return end
    return worldSurface(map,id)
end
local function rectClip(x,y,X,Y,l,b,r,t)
    local lo,hi=0,1
    for axis=1,2 do
        local a,d,mn,mx=x,X-x,l,r
        if axis==2 then a,d,mn,mx=y,Y-y,b,t end
        if abs(d)<1e-7 then
            if a<mn or a>mx then return end
        else
            local p,q=(mn-a)/d,(mx-a)/d
            lo=max(lo,min(p,q));hi=min(hi,max(p,q))
            if hi<=lo then return end
        end
    end
    return lo,hi
end
local function viewport(host,port,w,h,kind)
    if kind=="stock" then return 0,-h,w,0 end
    if not shownSurface(port) then return end
    local hl,hb,hw,hh=readMany(member(host,"GetRect"),host)
    local pl,pb,pw,ph=readMany(member(port,"GetRect"),port)
    local hs,ps=get(host,"GetEffectiveScale"),get(port,"GetEffectiveScale")
    if not (finite(hl) and finite(hb) and finite(hw) and finite(hh) and hw>0 and hh>0
        and finite(pl) and finite(pb) and finite(pw) and finite(ph) and pw>0 and ph>0
        and finite(hs) and hs>0 and finite(ps) and ps>0) then return end
    local l,r=pl*ps/hs-hl,(pl+pw)*ps/hs-hl
    local b,t=pb*ps/hs-(hb+hh),(pb+ph)*ps/hs-(hb+hh)
    -- The stitched canvas extends beyond its native chart rectangle. Do not
    -- clip it to 0..1; clip only to the actual on-screen viewport.
    if kind=="pad" then l,b,r,t=max(0,l),max(-h,b),min(w,r),min(0,t) end
    if l<r and b<t then return l,b,r,t end
end
-- Same measured viewport contract for independent annotated quest pins.
function AT.GetNQTVisibleWorldMapViewport(host,port,w,h,kind)
    return viewport(host,port,w,h,kind)
end
local function projectWorld(bank,kind,api,id,chart)
    if kind=="stock" then return routes(id) end
    local forward=member(api,"WorldFromMap")
    local inverse=member(api,"MapFromWorld")
    if type(forward)~="function" or (kind=="stitched" and type(inverse)~="function") then return end
    -- Cache the exact route transformation while the visible host projection
    -- is unchanged. MapFromWorld accepts ordinary normalized world coordinates
    -- beyond the host zone. Unsupported charts never produce guessed paths.
    if bank.projectKind==kind and bank.projectAPI==api and bank.projectID==id
        and bank.projectChart==chart and bank.projectForward==forward and bank.projectInverse==inverse
        and bank.projectData then return bank.projectData end
    local data={ranges={}}
    for src,paths in pairs(AT.GatherRouteData or {}) do
        for _,path in ipairs(paths) do
            local result,valid={},true
            if kind=="stitched" and src==chart then
                -- OwnCanvas is explicitly measured as the current native host
                -- chart's rectangle. Its same-chart points require no projection.
                result=path
            else
            for i=1,#path-1,2 do
                local u,v=read(forward,src,path[i],path[i+1])
                if finite(u) and finite(v) and kind=="stitched" then u,v=read(inverse,chart,u,v) end
                if not (finite(u) and finite(v) and abs(u)<100 and abs(v)<100) then valid=false;break end
                result[#result+1]=u;result[#result+1]=v
            end
            end
            if valid and #result>=4 then
                data[#data+1]=result
                data.ranges[#data]=AT.GatherRouteSkillRanges and AT.GatherRouteSkillRanges[src]
            end
        end
    end
    if #data==0 then return end -- retry normally if its projection is loading
    bank.projectKind,bank.projectAPI,bank.projectID,bank.projectChart=kind,api,id,chart
    bank.projectForward,bank.projectInverse,bank.projectData=forward,inverse,data
    return data
end
local function worldLabel(bank,i,text,x,y,current)
    if not bank.labels then bank.labels={} end
    local label=bank.labels[i]
    local ok,painted=pcall(function()
        local function step(fn,...)
            if current and not current() then return false end
            fn(...)
            return not current or current()
        end
        if not label then
            if current and not current() or type(member(bank.frame,"CreateFontString"))~="function" then return end
            label=bank.frame:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
            bank.labels[i]=label
            if not label or current and not current() then return false end
        end
        if not step(label.SetTextColor,label,.79,1,.66,1)
            or not step(label.SetShadowColor,label,0,0,0,1)
            or not step(label.SetShadowOffset,label,1,-1)
            or not step(label.ClearAllPoints,label)
            or not step(label.SetPoint,label,"BOTTOMLEFT",bank.frame,"TOPLEFT",x+4,y+4)
            or not step(label.SetText,label,"Herbalism "..text)
            or not step(label.Show,label) then return false end
        return true
    end)
    -- An optional label failing native placement must not withdraw the
    -- route stroke the user already confirmed working in OpenMap.
    if (not ok or not painted) and label then pcall(label.Hide,label) end
    return ok and painted==true and label~=nil
end
-- Retry only failed optional labels on the same verified surface and
-- geometry. Do not rebuild the already committed route dashes.
local function labelReceipt(bank,m,id,host,port,kind,api,chart,data,w,h,l,b,r,t)
    return {bank=bank,map=m,id=id,host=host,port=port,kind=kind,api=api,chart=chart,data=data,
        forward=member(api,"WorldFromMap"),inverse=member(api,"MapFromWorld"),w=w,h=h,l=l,b=b,r=r,t=t,epoch=overlayEpoch}
end
local function currentLabelSurface(q)
    local m=WorldMapFrame
    if not allowed() or world~=q.bank or overlayEpoch~=q.epoch or m~=q.map or not usable(m)
        or get(m,"IsVisible")~=true or get(m,"GetMapID")~=q.id then return false end
    local host,port,kind,api,_,_,chart=worldSurface(m,q.id)
    if host~=q.host or port~=q.port or kind~=q.kind or api~=q.api or chart~=q.chart
        or get(host,"GetWidth")~=q.w or get(host,"GetHeight")~=q.h then return false end
    if kind=="stock" then
        if routes(q.id)~=q.data then return false end
    elseif q.bank.projectData~=q.data or q.forward~=member(api,"WorldFromMap")
        or q.inverse~=member(api,"MapFromWorld") then return false end
    local l,b,r,t=viewport(host,port,q.w,q.h,kind)
    return l==q.l and b==q.b and r==q.r and t==q.t
end
local function retryWorldLabels(bank)
    local pending=bank.pendingLabels
    if not pending then return end
    bank.labelRetryTicks=(bank.labelRetryTicks or 0)+1
    if bank.labelRetryTicks<4 then return end
    bank.labelRetryTicks=0
    local map=bank.labelMap
    local receipt=labelReceipt(bank,map,bank.id,bank.host,bank.labelPort,bank.kind,bank.labelAPI,bank.labelChart,bank.data,bank.w,bank.h,bank.l,bank.b,bank.r,bank.t)
    receipt.forward,receipt.inverse=bank.labelForward,bank.labelInverse
    for i,row in pairs(pending) do
        local function current()return bank.pendingLabels==pending and pending[i]==row and currentLabelSurface(receipt) end
        if not current() then break end
        row.attempts=row.attempts+1
        if worldLabel(bank,i,row.text,row.x,row.y,current) or row.attempts>=4 then pending[i]=nil end
    end
    if bank.pendingLabels==pending and not next(pending) then bank.pendingLabels=nil end
end
local function worldUpdate()
    local m=WorldMapFrame
    if not usable(m) or get(m,"IsVisible")~=true then hide(world);return end
    local id=get(m,"GetMapID")
    if not finite(id) then hide(world);return end
    local host,port,kind,api,art,pinLevel,chart,strata=worldSurface(m,id)
    if not host then hide(world);return end
    local w,h=get(host,"GetWidth"),get(host,"GetHeight")
    if not (finite(w) and finite(h) and w>30 and h>30 and w<20000 and h<20000) then
        -- Keep the same verified chart's bank during an ordinary transient
        -- layout gap. Do not preserve stale ink on a different surface.
        if not (world and world.id==id and world.host==host and world.kind==kind) then hide(world) end
        return
    end
    if kind=="stock" and not routes(id) then hide(world);return end
    local l,b,r,t=viewport(host,port,w,h,kind)
    if not l then
        if not (world and world.id==id and world.host==host and world.kind==kind) then hide(world) end
        return
    end
    world=bankFor(world,host,worldBanks)
    local data=projectWorld(world,kind,api,id,chart)
    if not data then hide(world);return end
    -- This receipt is independent of geometry caching: asynchronously
    -- rebuilt map art may move above the overlay without changing size.
    local base=get(host,"GetFrameLevel")
    if finite(base) then
        local level=base+15
        if finite(art) then level=max(level,art+2) end
        if finite(pinLevel) then level=max(level,pinLevel-1) end
        level=min(level,9900)
        if get(world.frame,"GetFrameLevel")~=level then world.frame:SetFrameLevel(level) end
    end
    if strata and type(member(world.frame,"SetFrameStrata"))=="function"
        and get(world.frame,"GetFrameStrata")~=strata then world.frame:SetFrameStrata(strata) end
    if world.id==id and world.kind==kind and world.data==data and world.w==w and world.h==h
        and world.l==l and world.b==b and world.r==r and world.t==t
        and world.labelMap==m and world.labelPort==port and world.labelAPI==api and world.labelChart==chart then
        if world.used>0 then
            -- A real Show receipt, not a cached Lua boolean only.
            if get(world.frame,"IsShown")==false then world.visible=false end
            show(world)
            retryWorldLabels(world)
        end
        return
    end
    if world.id~=id or world.kind~=kind then hide(world) end
    world.dashUnit=max(1,w/1002,h/668)
    local used,labelCount=0,0
    local labelPlaced={}
    local receipt=labelReceipt(world,m,id,host,port,kind,api,chart,data,w,h,l,b,r,t)
    local function current()return currentLabelSurface(receipt) end
    local function interrupted()
        world.used=max(world.used,used);world.data=nil;world.pendingLabels=nil
        local nowMap=WorldMapFrame
        if not allowed() or nowMap~=m or not usable(nowMap) or get(nowMap,"IsVisible")~=true then hide(world);return end
        local nowID=get(nowMap,"GetMapID")
        if nowID~=id then hide(world);return end
        local nowHost,_,nowKind=worldSurface(nowMap,nowID)
        if nowHost~=host or nowKind~=kind then hide(world) end
    end
    world.pendingLabels=nil;world.labelRetryTicks=0
    for pathIndex,path in ipairs(data) do
        local phase=0
        local candidateX,candidateY,candidateScore
        local range=(data.ranges and data.ranges[pathIndex]) or (AT.GatherRouteSkillRanges and AT.GatherRouteSkillRanges[id])
        for i=1,#path-2,2 do
            local x,y=path[i]*w,-path[i+1]*h
            local X,Y=path[i+2]*w,-path[i+3]*h
            local length=sqrt((X-x)^2+(Y-y)^2)
            local lo,hi=rectClip(x,y,X,Y,l,b,r,t)
            used=emit(world,used,x,y,X,Y,length,phase,lo,hi,"TOPLEFT",2.5)
            if range and lo and hi and length>0 then
                local q=(lo+hi)*.5
                local cx,cy=x+(X-x)*q,y+(Y-y)*q
                local score=abs(i-(#path-2)*.5)
                local free=cx>=l+4 and cx<=r-55 and cy>=b+6 and cy<=t-13
                for _,p in ipairs(labelPlaced) do
                    if abs(cx-p[1])<85 and abs(cy-p[2])<16 then free=false;break end
                end
                if free and (not candidateScore or score<candidateScore) then candidateX,candidateY,candidateScore=cx,cy,score end
            end
            phase=phase+length
        end
        if candidateX then
            labelCount=labelCount+1;labelPlaced[labelCount]={candidateX,candidateY}
            if not worldLabel(world,labelCount,range,candidateX,candidateY,current) then
                if not current() then interrupted();return end
                world.pendingLabels=world.pendingLabels or {}
                world.pendingLabels[labelCount]={text=range,x=candidateX,y=candidateY,attempts=0}
            end
            if not current() then interrupted();return end
        end
    end
    for i=labelCount+1,#(world.labels or {}) do pcall(world.labels[i].Hide,world.labels[i]) end
    if not current() then interrupted();return end
    world.id,world.kind,world.data,world.w,world.h=id,kind,data,w,h
    world.l,world.b,world.r,world.t=l,b,r,t
    world.labelMap,world.labelPort,world.labelAPI,world.labelChart=m,port,api,chart
    world.labelForward,world.labelInverse=receipt.forward,receipt.inverse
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
-- Native/alternate map host can become restricted between its read and the
-- private line write. A world-only error must never stop the minimap update.
local function safeWorldUpdate()
    local ok=pcall(worldUpdate)
    if not ok then
        if world then world.data=nil end -- retry the next permitted paint
        pcall(hide,world)
    end
end
-- A native label write may synchronously wake the option or map owner.
-- Coalesce a new positive refresh rather than letting a nested paint reuse
-- the very same line bank or font region while its outer write is active.
local function paintBoth()
    if updating then refreshPending=true;return end
    updating=true
    local ok,err=pcall(function()
        for _=1,2 do
            refreshPending=false
            if not allowed() then break end
            safeWorldUpdate()
            if allowed() and not refreshPending then minimapUpdate() end
            if not refreshPending then break end
        end
    end)
    updating=false
    if not ok then error(err) end
end
local elapsed=0
local contextPaused,watching,contextRepair=false,false,false
local cleanupWake,cleanupBudget,shutdown=nil,0,false
local function ownBank(bank)
    if not bank then return true end
    return usable(bank.frame) and usable(bank.host)
        and get(bank.frame,"GetParent")==bank.host
        and get(bank.frame,"IsProtected")==false
end
local function ownContents(bank)
    if not ownBank(bank) then return false end
    if not bank then return true end
    for _,r in ipairs(bank.lines) do
        if not usable(r) or get(r,"GetParent")~=bank.frame or get(r,"IsProtected")~=false then return false end
    end
    for _,r in ipairs(bank.labels or {}) do
        if not usable(r) or get(r,"GetParent")~=bank.frame or get(r,"IsProtected")~=false then return false end
    end
    return true
end
-- Only the verified original addon frame is hidden. No child setter is
-- needed, even if a native line or label temporarily has another parent.
local function hideOwn(bank)
    if not bank or not bank.visible then return true,false end
    if not ownBank(bank) then return false,false end
    read(member(bank.frame,"Hide"),bank.frame)
    if ownBank(bank) and get(bank.frame,"IsShown")==false then
        bank.visible=false;return true,false
    end
    return false,ownBank(bank)
end
local function observeCleanup()
    if watching or shutdown then return end
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_MAP_CHANGED","ZONE_CHANGED_NEW_AREA","PLAYER_LOGOUT"}) do
        driver:RegisterEvent(event)
    end
    watching=true
end
local function stopCleanup()
    cleanupWake,cleanupBudget=nil,0
end
local function unwatch()
    if watching then driver:UnregisterAllEvents();watching=false end
end
local function cleanupOnly(rearm)
    if shutdown then return end
    local a,ar=hideOwn(world)
    local b,br=hideOwn(mini)
    if a and b then
        stopCleanup()
        if not settingsAllowed() then unwatch() end
        return
    end
    observeCleanup()
    -- Foreign/unknown ownership never starts a timer. A native Hide
    -- refusal on our own original frame gets only a bounded retry burst.
    if rearm and not cleanupWake then cleanupBudget=3 end
    if not (ar or br) or cleanupWake or cleanupBudget<=0 then return end
    local timer=C_Timer
    if not ordinary(timer) or type(timer)~="table" or not ordinary(timer.After)
        or type(timer.After)~="function" then return end
    local token={}
    cleanupWake=token;cleanupBudget=cleanupBudget-1
    local ok,result=pcall(timer.After,.6,function()
        if cleanupWake~=token or shutdown then return end
        cleanupWake=nil
        cleanupOnly(false)
    end)
    if (not ok or not ordinary(result) or result==false) and cleanupWake==token then cleanupWake=nil end
end
local function suspendContext()
    if contextPaused then
        -- A real lifecycle event can return a previously foreign/refused
        -- owned layer while still indoors; retry only the overdue hide.
        cleanupOnly(true);return
    end
    contextPaused,contextRepair=true,true;overlayEpoch=overlayEpoch+1;refreshPending=false
    driver:SetScript("OnUpdate",nil)
    cleanupOnly(true)
end
local function update(_,dt)
    if not settingsAllowed() then AT.RefreshGathererRouteOverlays();return end
    elapsed=elapsed+dt
    if elapsed<period then return end
    elapsed=0
    if not contextAllowed() then suspendContext();return end
    -- Do not paint or force a formerly owned frame with a changed native
    -- parent. Resume normal rendering once the exact parent reappears.
    if contextRepair then
        if not ownContents(world) or not ownContents(mini) then return end
        contextRepair=false
    end
    paintBoth()
end
function AT.RefreshGathererOverlayTerrainLifecycle(_,event)
    if not driver or shutdown then return end
    if event=="PLAYER_LOGOUT" then
        shutdown=true;stopCleanup();unwatch()
        driver:SetScript("OnUpdate",nil);return
    end
    if not settingsAllowed() then
        if contextRepair then cleanupOnly(true) end
        return
    end
    if not contextAllowed(true) then suspendContext();return end
    if contextPaused then
        stopCleanup()
        contextPaused=false;overlayEpoch=overlayEpoch+1;elapsed=0
        driver:SetScript("OnUpdate",update)
        if ownContents(world) and ownContents(mini) then contextRepair=false;paintBoth() end
    end
end
function AT.RefreshGathererRouteOverlays()
    if not driver or shutdown then return end
    overlayEpoch=overlayEpoch+1
    if settingsAllowed() then
        observeCleanup()
        if not contextAllowed(true) then suspendContext();return end
        stopCleanup();contextPaused=false;elapsed=0
        driver:SetScript("OnUpdate",update)
        if not contextRepair or ownContents(world) and ownContents(mini) then contextRepair=false;paintBoth() end
    else
        refreshPending=false
        contextPaused,contextRepair=false,true
        driver:SetScript("OnUpdate",nil)
        -- A settings click can precede the native zone/instance observer.
        -- Every disable uses the same original-owner cleanup, independent
        -- of whether the prior context-pause receipt was installed.
        cleanupOnly(true)
    end
end
function AT.InitGathererRouteOverlays()
    if driver then return end
    driver=CreateFrame("Frame")
    driver:SetScript("OnEvent",AT.RefreshGathererOverlayTerrainLifecycle)
    AT.RefreshGathererRouteOverlays()
end
