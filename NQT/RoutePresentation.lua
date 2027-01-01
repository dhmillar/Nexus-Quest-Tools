-- Independent physical display generation. Planner and painter state are
-- never the authority to retire a native front. A generation owns two
-- addon-created layers; renderers may write only to a hidden draft.
local _,AT=...
local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end
local function number(v)
    return ordinary(v) and type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function read(f,...)
    if not ordinary(f) or type(f)~="function" then return end
    local ok,a,b,c,d,e=pcall(f,...)
    if not ok or not (ordinary(a) and ordinary(b) and ordinary(c) and ordinary(d) and ordinary(e)) then return end
    return a,b,c,d,e
end
local function yes(f,...)
    return read(f,...)==true
end
local function off(f,...)
    return read(f,...)==false
end
local function owned(o,parent)
    if not ordinary(o) or not o or not ordinary(parent) or not parent then return false end
    if o.IsForbidden~=nil and not off(o.IsForbidden,o) then return false end
    if o.CanBeAccessedInContext~=nil and not yes(o.CanBeAccessedInContext,o) then return false end
    return off(o.IsProtected,o) and read(o.GetParent,o)==parent
end
local function positive(v) return number(v) and v>0 end
local function point(r,f,anchor,host,x,y)
    local p,h,a,b=read(f,r)
    return p==anchor and h==host and number(a) and number(b)
        and math.abs(a-x)<=.001 and math.abs(b-y)<=.001
end
local function nativeLayer(surface,visible)
    local layer,host=surface.layer,surface.host
    if not owned(layer,host) then return false end
    if visible then
        return yes(host.IsVisible,host) and yes(layer.IsShown,layer) and yes(layer.IsVisible,layer)
            and positive(read(layer.GetEffectiveAlpha,layer)) and positive(read(layer.GetEffectiveScale,layer))
    end
    return off(layer.IsShown,layer)
end
-- Expected points come from the actual signed/clipped projection. This
-- validates physical native anchors, not a previously cached line count.
-- Each run is contiguous; clipping may legitimately create separate runs.
local function physical(surface,visible,retained)
    if not surface then return false end
    local layout=retained and surface.retainedLayout or surface.layout
    if not nativeLayer(surface,visible) or not yes(layout,surface,visible) then return false end
    local used,prior=0,nil
    local seen={}
    if type(surface.strokes)~="table" or #surface.strokes<1 or #surface.strokes>2048 then return false end
    for i,s in ipairs(surface.strokes) do
        local line=s.region
        if seen[line] then return false end;seen[line]=true
        local width=read(line.GetThickness,line)
        if not (owned(line,surface.layer) and number(s.x) and number(s.y) and number(s.u) and number(s.v)
            and positive(s.width) and (s.x~=s.u or s.y~=s.v)
            and (s.anchor=="CENTER" or s.anchor=="TOPLEFT")
            and s.anchorHost==surface.anchorHost
            and point(line,line.GetStartPoint,s.anchor,s.anchorHost,s.x,s.y)
            and point(line,line.GetEndPoint,s.anchor,s.anchorHost,s.u,s.v)
            and number(width) and math.abs(width-s.width)<=.001
            and positive(read(line.GetAlpha,line)) and yes(line.IsShown,line)) then return false end
        local known,alpha=read(AT.ReadRouteLineVertexAlpha,line)
        if known~=true or (alpha~=nil and not positive(alpha)) then return false end
        -- SimpleLine has no Frame:GetEffectiveAlpha. Effective visibility
        -- is the native Region flag, own alpha, and actual Frame ancestor.
        if visible and not yes(line.IsVisible,line) then return false end
        if prior and prior.run==s.run
            and (math.abs(prior.u-s.x)>.001 or math.abs(prior.v-s.y)>.001) then return false end
        prior=s;used=i
    end
    if used<1 then return false end
    for _,r in ipairs(surface.extra or {}) do
        if seen[r] or not owned(r,surface.layer) then return false end
        seen[r]=true
        -- Only the renderer's exact native decoration receipt may certify
        -- glow/pin/caption state. No coordinator-side native geometry repair.
        if not yes(surface.extraCurrent,surface,r,visible) then return false end
    end
    return yes(layout,surface,visible) and nativeLayer(surface,visible)
end
local function noAlias(a,b)
    if not a or not b then return true end
    if a.layer==b.layer or a.strokes==b.strokes then return false end
    local seen={}
    for _,s in ipairs(a.strokes) do seen[s.region]=true end
    for _,r in ipairs(a.extra or {}) do seen[r]=true end
    for _,s in ipairs(b.strokes) do if seen[s.region] then return false end end
    for _,r in ipairs(b.extra or {}) do if seen[r] then return false end end
    return true
end
local function localHide(surface)
    if not surface or not owned(surface.layer,surface.host) then return false end
    local layer=surface.layer
    if off(layer.IsShown,layer) then return true end
    if not yes(layer.IsShown,layer) then return false end
    -- Recheck actual native parent immediately before a local own hide.
    if not owned(layer,surface.host) or type(layer.Hide)~="function" then return false end
    local ok,result=pcall(layer.Hide,layer)
    return ok and ordinary(result) and result~=false and owned(layer,surface.host) and off(layer.IsShown,layer)
end
local function reveal(surface,retained)
    if not physical(surface,false,retained) or not owned(surface.layer,surface.host) then return false end
    local layer=surface.layer
    if type(layer.Show)~="function" then return false end
    local ok,result=pcall(layer.Show,layer)
    return ok and ordinary(result) and result~=false and physical(surface,true,retained)
end
local function snapshotSurface(s)
    if not s then return end
    local out={layer=s.layer,host=s.host,anchorHost=s.anchorHost,layout=s.layout,retainedLayout=s.retainedLayout,extraCurrent=s.extraCurrent,strokes={},extra={}}
    for i,a in ipairs(s.strokes) do
        out.strokes[i]={region=a.region,anchor=a.anchor,anchorHost=a.anchorHost,x=a.x,y=a.y,u=a.u,v=a.v,width=a.width,run=a.run}
    end
    for i,r in ipairs(s.extra or {}) do out.extra[i]=r end
    return out
end
local function snapshotReceipt(r,mini,world,generation)
    return {mini=snapshotSurface(mini),world=snapshotSurface(world),current=r.current,
        compatible=r.compatible,generation=generation}
end
function AT.NewRoutePhysicalFront()
    local self={}
    local generation,front,draft,retired=0,nil,nil,{}
    -- One unretired failure per generation blocks acquiring another draft.
    -- Native allocations remain the bounded producer pool's responsibility.
    local function dispose(s)
        if not s then return true end
        if localHide(s) then return true end
        retired[#retired+1]=s
        return false
    end
    function self:drain()
        for i=#retired,1,-1 do
            if localHide(retired[i]) then table.remove(retired,i) end
        end
        return #retired==0
    end
    function self:isFront(layer)
        return front and (front.mini and front.mini.layer==layer or front.world and front.world.layer==layer) or false
    end
    function self:serial() return generation end
    function self:hasRetired() return #retired>0 end
    function self:adopt(receipt,retained)
        if front or draft or not receipt or not yes(receipt.current,receipt)
            or retained and not yes(receipt.priorSigned,receipt)
            or not physical(receipt.mini,true,retained) or not physical(receipt.world,true,retained)
            or not noAlias(receipt.mini,receipt.world) or not yes(receipt.current,receipt) then return false end
        generation=generation+1
        front=snapshotReceipt(receipt,receipt.mini,receipt.world,generation)
        return true
    end
    function self:begin(receipt)
        if draft or #retired>0 or not receipt or not yes(receipt.current,receipt) then return false end
        if front and not yes(front.compatible,front) then return false,"old front requires explicit revocation" end
        if front and (not noAlias(front.mini,receipt.mini) or not noAlias(front.world,receipt.world)
            or not noAlias(front.mini,receipt.world) or not noAlias(front.world,receipt.mini)) then return false end
        if not noAlias(receipt.mini,receipt.world) then return false end
        if not (receipt.mini and nativeLayer(receipt.mini,false) or not receipt.mini and front and front.mini
            and yes(receipt.reuseMini,receipt,front.mini)) then return false end
        if not (receipt.world and nativeLayer(receipt.world,false)
            or not receipt.world and front and front.world and yes(receipt.reuseWorld,receipt,front.world)
            or not receipt.world and yes(receipt.closed,receipt)
                and (not front or not front.world or off(front.world.layer.IsVisible,front.world.layer))) then return false end
        generation=generation+1
        draft=receipt
        return true
    end
    -- Producer writes only to a reserved, locally hidden, addon-owned
    -- draft. Never return a writable front frame or region.
    function self:canWrite(surface,region)
        if not (draft and (surface==draft.mini or surface==draft.world)
            and nativeLayer(surface,false) and not self:isFront(surface.layer)
            and yes(draft.current,draft)) then return false end
        return region==surface.layer or owned(region,surface.layer)
    end
    function self:abort()
        local d=draft
        if not d then return true end
        draft=nil
        local a=dispose(d.mini);local b=dispose(d.world)
        return a and b
    end
    function self:commit()
        local d,prior=draft,front
        if not d then return false end
        local mini=d.mini or prior and prior.mini
        local reuseWorld=not d.world and prior and prior.world and yes(d.reuseWorld,d,prior.world)
        local world=d.world or reuseWorld and prior.world or nil
        local function oldCompatible()
            return not prior or yes(prior.compatible,prior) and physical(prior.mini,true,true)
                and (prior.world and physical(prior.world,true,true)
                    or prior.world and yes(d.closed,d) and off(prior.world.layer.IsVisible,prior.world.layer)
                    or not prior.world)
        end
        local function current()
            return draft==d and front==prior and yes(d.current,d)
                and (not prior or yes(prior.compatible,prior))
                and (d.mini~=nil or yes(d.reuseMini,d,mini))
                and (d.world~=nil or world and yes(d.reuseWorld,d,world)
                    or not world and yes(d.closed,d)
                        and (not prior or not prior.world or off(prior.world.layer.IsVisible,prior.world.layer)))
        end
        local function newVisible()
            return current() and physical(mini,true)
                and (world and physical(world,true) or not world and yes(d.closed,d)) and current()
        end
        if not current() or not oldCompatible() or prior and
            (not noAlias(prior.mini,d.mini) or not noAlias(prior.world,d.world)
                or not noAlias(prior.mini,d.world) or not noAlias(prior.world,d.mini))
            or not physical(mini,d.mini==nil) or world and not physical(world,d.world==nil) then self:abort();return false end
        if d.mini and (not reveal(d.mini) or not current()) then self:abort();return false end
        if d.world and (not reveal(d.world) or not current()) then self:abort();return false end
        if not newVisible() or not oldCompatible() then self:abort();return false end
        local removed,failed={},{}
        local function restorePrior()
            if prior and yes(prior.compatible,prior) then
                for _,s in ipairs(removed) do if physical(s,false,true) and yes(prior.compatible,prior) then reveal(s,true) end end
            end
            self:abort()
            return false
        end
        local function retireOne(s)
            if not s or s==mini or s==world then return true end
            if not newVisible() then return false end
            if localHide(s) then removed[#removed+1]=s else failed[#failed+1]=s end
            return newVisible()
        end
        -- Verify both actual complete new visible surfaces at every old
        -- layer retirement; callbacks may revoke the latest owner.
        if prior and (not retireOne(prior.mini) or not retireOne(prior.world)) then return restorePrior() end
        if not newVisible() then return restorePrior() end
        front=snapshotReceipt(d,mini,world,generation);draft=nil
        for _,s in ipairs(failed) do retired[#retired+1]=s end
        return true
    end
    function self:retire(reason,authority)
        if reason~="disabled" and reason~="arrival" and reason~="taxi"
            and reason~="owner-retired" and reason~="incompatible" then return false end
        if not yes(authority,reason,front) then return false end
        self:abort()
        local f=front
        if f and not yes(authority,reason,f) then return false end
        front=nil
        if not f then return true end
        local a=dispose(f.mini);local b=dispose(f.world)
        return a and b
    end
    return self
end
