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

-- Our own cursor label must acknowledge native writes before a cached
-- parent, anchor or visibility can be reused. Older hosts without a
-- getter retain the ordinary accepted setter receipt.
local function matches(frame,key,expected,...)
    local ok,fn=member(frame,key)
    if not ok then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local got,value=pcall(fn,frame,...)
    return got and ordinary(value) and value==expected
end
local function sizeMatches(frame,w,h)
    local ok,fn=member(frame,"GetSize")
    if not ok then return false end
    if fn==nil then return true end
    local a,b=read(fn,frame)
    return a==w and b==h
end
local function anchorMatches(frame,view)
    local ok,fn=member(frame,"GetPoint")
    local numberOK,n=member(frame,"GetNumPoints")
    if not ok or not numberOK then return false end
    if fn==nil and n==nil then return true end
    if type(fn)~="function" or read(n,frame)~=1 then return false end
    local got,p,parent,q,x,y=pcall(fn,frame,1)
    return got and ordinary(p) and ordinary(parent) and ordinary(q) and ordinary(x) and ordinary(y)
        and p=="BOTTOM" and parent==view and q=="BOTTOM" and x==0 and y==5
end
local function hide()
    if not label then return true end
    if frameRead(label,"IsShown")==false then return true end
    return frameWrite(label,"Hide") and matches(label,"IsShown",false)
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
        if not frameWrite(label,"SetSize",112,19) or not sizeMatches(label,112,19)
            or not frameWrite(label,"EnableMouse",false) or not matches(label,"IsMouseEnabled",false) then return false end
        if not object(background) then background=frameRead(label,"CreateTexture",nil,"BACKGROUND") end
        if not object(background) or not frameWrite(background,"SetAllPoints") or not frameWrite(background,"SetColorTexture",.08,.056,.036,.88) then return false end
        if not object(labelText) then labelText=frameRead(label,"CreateFontString",nil,"OVERLAY","GameFontNormalSmall") end
        if not object(labelText) or not frameWrite(labelText,"SetPoint","CENTER") then return false end
        styled=true
    end
    local level=frameRead(view,"GetFrameLevel")
    if type(level)~="number" or level~=level or level<0 or level==math.huge then return false end
    if labelView~=view or not matches(label,"GetParent",view) or not anchorMatches(label,view)
        or not matches(label,"GetFrameLevel",level+35) then
        if not hide() then return false end
        if labelParent~=view or not matches(label,"GetParent",view) then
            if not frameWrite(label,"SetParent",view) or not matches(label,"GetParent",view) then return false end
            labelParent=view
        end
        if not frameWrite(label,"ClearAllPoints") or not frameWrite(label,"SetPoint","BOTTOM",view,"BOTTOM",0,5)
            or not anchorMatches(label,view) or not frameWrite(label,"SetFrameLevel",level+35)
            or not matches(label,"GetFrameLevel",level+35) then return false end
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
    local text=("Cursor: %.1f, %.1f"):format(x*100,y*100)
    if frameRead(labelText,"GetText")~=text then
        if not frameWrite(labelText,"SetText",text) or not matches(labelText,"GetText",text) then hide();return end
    end
    if not frameWrite(label,"Show") or not matches(label,"IsShown",true) then hide() end
end

local owner
local watched=setmetatable({},{__mode="k"})
local listening,updating,elapsed={},nil,0
local recoveryWanted, cleanupPending, updateCleanupPending
local watchLateHost
local recoveryEvents={"ADDON_LOADED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD"}
local function enabled()
    return AT.db and AT.db.enabled~=false
end
local function stop()
    if updating or updateCleanupPending or frameRead(driver,"GetScript","OnUpdate")~=nil then
        updating=nil
        updateCleanupPending=not (frameWrite(driver,"SetScript","OnUpdate",nil)
            and matches(driver,"GetScript",nil,"OnUpdate"))
    end
    elapsed=0
    local hidden=hide()
    return hidden and not updateCleanupPending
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
            if entry.hide==hidden and self==owner and not stop() then watchLateHost(true) end
        end
        if write(hook,map,"OnHide",hidden) then entry.hide=hidden end
    end
    return entry.show and entry.hide
end
watchLateHost=function(want)
    recoveryWanted=want
    for _,event in ipairs(recoveryEvents) do
        if want and not listening[event] then
            if frameWrite(driver,"RegisterEvent",event) and matches(driver,"IsEventRegistered",true,event) then listening[event]=true end
        elseif not want and listening[event] then
            if frameWrite(driver,"UnregisterEvent",event) and matches(driver,"IsEventRegistered",false,event) then listening[event]=nil end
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
        local function onEvent(_,event,addon)
            if not recoveryWanted or not listening[event] or (not enabled() and not cleanupPending) then return end
            if cleanupPending or event~="ADDON_LOADED" or addon=="Blizzard_WorldMap" or readable(WorldMapFrame) then AT.RefreshMapCoordinates() end
        end
        driverReady=frameWrite(driver,"SetScript","OnEvent",onEvent) and matches(driver,"GetScript",onEvent,"OnEvent")
    end
    -- An existing but temporarily restricted root, or a native hook that
    -- rejected registration, must recover like a lazily loaded map. No
    -- polling watcher is active until both exact native hooks are accepted.
    watchLateHost(not bound or not driverReady)
    if not bound or not driverReady then owner=nil;stop();return end
    owner=map
    if frameRead(map,"IsVisible")~=true then if not stop() then watchLateHost(true) end;return end
    if not updating then
        elapsed=0
        updating=frameWrite(driver,"SetScript","OnUpdate",tick) and matches(driver,"GetScript",tick,"OnUpdate")
        if not updating then watchLateHost(true);hide();return end
        updateCleanupPending=nil
    end
    update(map)
end

function AT.InitMapCoordinates()
    if CreateFrame then AT.RefreshMapCoordinates() end
end
