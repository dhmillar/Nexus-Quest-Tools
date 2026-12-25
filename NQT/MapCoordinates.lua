local _, AT = ...
local label, driver, labelView, labelParent, background, labelText, styled, driverReady

local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end

local function read(fn, ...)
    if not ordinary(fn) or type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and ordinary(a) and ordinary(b) then return a, b end
end

local function write(fn,...)
    if not ordinary(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and ordinary(result) and result~=false
end

local function lookup(frame, key)
    return frame[key]
end

local function member(frame, key)
    if not ordinary(frame) then return false end
    local kind = type(frame)
    if kind ~= "table" and kind ~= "userdata" then return false end
    local ok, value = pcall(lookup, frame, key)
    if ok and ordinary(value) then return true, value end
    return false
end

local function frameRead(frame, key, ...)
    local ok, fn = member(frame, key)
    if ok then return read(fn, frame, ...) end
end

local function frameWrite(frame,key,...)
    local ok,fn=member(frame,key)
    return ok and write(fn,frame,...)
end

local function allows(frame, key, expected)
    local ok, fn = member(frame, key)
    return ok and (fn == nil or read(fn, frame) == expected)
end

local function readable(frame)
    return allows(frame, "IsForbidden", false)
        and allows(frame, "CanBeAccessedInContext", true)
        and allows(frame, "IsAnchoringRestricted", false)
end

local function fraction(n)
    return type(n) == "number" and n >= 0 and n <= 1
end

local function hide()
    return not label or frameWrite(label,"Hide")
end

local function object(value)
    return ordinary(value) and (type(value)=="table" or type(value)=="userdata")
end

local function ensureLabel(view)
    if not label then
        local created=read(CreateFrame,"Frame",nil,view)
        if not object(created) then return false end
        label=created;labelParent=view
    end
    if not styled then
        if not hide() then return false end
        if not frameWrite(label,"SetSize",112,19) or not frameWrite(label,"EnableMouse",false) then return false end
        if not object(background) then background=frameRead(label,"CreateTexture",nil,"BACKGROUND") end
        if not object(background) or not frameWrite(background,"SetAllPoints") or not frameWrite(background,"SetColorTexture",.08,.056,.036,.88) then return false end
        if not object(labelText) then labelText=frameRead(label,"CreateFontString",nil,"OVERLAY","GameFontNormalSmall") end
        if not object(labelText) or not frameWrite(labelText,"SetPoint","CENTER") then return false end
        styled=true
    end
    if labelView~=view then
        if not hide() then return false end
        if labelParent~=view then
            if not frameWrite(label,"SetParent",view) then return false end
            labelParent=view
        end
        local level=frameRead(view,"GetFrameLevel")
        if type(level)~="number" or level~=level or level<0 or level==math.huge then return false end
        if not frameWrite(label,"ClearAllPoints") or not frameWrite(label,"SetPoint","BOTTOM",view,"BOTTOM",0,5)
            or not frameWrite(label,"SetFrameLevel",level+35) then return false end
        labelView=view
    end
    return true
end

local function update(map)
    if read(AT.IsOpenMapPadSurfaceActive) == true
        or read(AT.IsOpenMapDungeonSurfaceActive) == true then
        hide()
        return
    end
    local ok, stitched = member(OpenMapAPI, "IsStitched")
    if ok and read(stitched) == true then hide(); return end

    local found, view = member(map, "ScrollContainer")
    if not found or not readable(view) or frameRead(view, "IsMouseOver") ~= true then hide(); return end
    local x, y = frameRead(view, "GetNormalizedCursorPosition")
    if not fraction(x) or not fraction(y) or (x == 0 and y == 0) then hide(); return end

    if not ensureLabel(view) then hide();return end
    if not frameWrite(labelText,"SetText",("Cursor: %.1f, %.1f"):format(x*100,y*100))
        or not frameWrite(label,"Show") then hide() end
end

local owner
local watched=setmetatable({},{__mode="k"})
local listening,updating,elapsed={},nil,0
local recoveryWanted, cleanupPending
local recoveryEvents={"ADDON_LOADED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD"}
local function enabled()
    return AT.db and AT.db.enabled~=false
end
local function stop()
    if updating then updating=nil;frameWrite(driver,"SetScript","OnUpdate",nil) end
    elapsed=0
    return hide()
end
local function tick(_,dt)
    if not updating then return end
    if not enabled() then AT.RefreshMapCoordinates();return end
    elapsed=elapsed+dt
    if elapsed<.35 then return end
    elapsed=0
    local map=WorldMapFrame
    if not ordinary(map) or owner~=map or not readable(map)
        or frameRead(map,"IsVisible")~=true then
        AT.RefreshMapCoordinates()
        return
    end
    update(map)
end
local function bind(map)
    if not readable(map) then return false end
    local ok,hook=member(map,"HookScript")
    if not ok or type(hook)~="function" then return false end
    local entry=watched[map]
    if not entry then entry={};watched[map]=entry end
    if not entry.show then
        local function shown(self)
            if entry.show==shown and enabled() and ordinary(WorldMapFrame) and self==WorldMapFrame then AT.RefreshMapCoordinates() end
        end
        if write(hook,map,"OnShow",shown) then entry.show=shown end
    end
    if not entry.hide then
        local function hidden(self)
            if entry.hide==hidden and self==owner then stop() end
        end
        if write(hook,map,"OnHide",hidden) then entry.hide=hidden end
    end
    return entry.show and entry.hide
end
local function watchLateHost(want)
    recoveryWanted=want
    for _,event in ipairs(recoveryEvents) do
        if want and not listening[event] then
            if frameWrite(driver,"RegisterEvent",event) then listening[event]=true end
        elseif not want and listening[event] then
            if frameWrite(driver,"UnregisterEvent",event) then listening[event]=nil end
        end
    end
end

function AT.RefreshMapCoordinates()
    if not enabled() then
        if driver then
            -- A temporarily inaccessible own visual is not a completed
            -- shutdown. No update job remains; only the narrow lifecycle
            -- observer may retire that exact pending cleanup later.
            cleanupPending=not stop()
            watchLateHost(cleanupPending)
        end
        owner=nil
        return
    end
    cleanupPending=nil
    local map=WorldMapFrame
    local bound=bind(map)
    if not driver then local created=read(CreateFrame,"Frame");if object(created) then driver=created end end
    if not driver then return end
    if not driverReady then
        driverReady=frameWrite(driver,"SetScript","OnEvent",function(_,event,addon)
            if not recoveryWanted or not listening[event] or (not enabled() and not cleanupPending) then return end
            if cleanupPending or event~="ADDON_LOADED" or addon=="Blizzard_WorldMap" or readable(WorldMapFrame) then AT.RefreshMapCoordinates() end
        end)
    end
    -- An existing but temporarily restricted root, or a native hook that
    -- rejected registration, must recover like a lazily loaded map. No
    -- polling watcher is active until both exact native hooks are accepted.
    watchLateHost(not bound or not driverReady)
    if not bound or not driverReady then owner=nil;stop();return end
    owner=map
    if frameRead(map,"IsVisible")~=true then stop();return end
    if not updating then
        elapsed=0
        updating=frameWrite(driver,"SetScript","OnUpdate",tick)
        if not updating then watchLateHost(true);hide();return end
    end
    update(map)
end

function AT.InitMapCoordinates()
    if CreateFrame then AT.RefreshMapCoordinates() end
end
