local _, AT = ...
local label, driver, labelView

local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end

local function read(fn, ...)
    if not ordinary(fn) or type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and ordinary(a) and ordinary(b) then return a, b end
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
    if label then label:Hide() end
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

    if labelView ~= view then
        local level = frameRead(view, "GetFrameLevel")
        if type(level) ~= "number" or level ~= level or level < 0 or level == math.huge then hide(); return end
        if label then
            hide()
            label:SetParent(view)
            label:ClearAllPoints()
        else
            label = CreateFrame("Frame", nil, view)
            label:SetSize(112, 19)
            label:EnableMouse(false)
            local bg = label:CreateTexture(nil, "BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(.08, .056, .036, .88)
            label.text = label:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            label.text:SetPoint("CENTER")
        end
        label:SetPoint("BOTTOM", view, "BOTTOM", 0, 5)
        label:SetFrameLevel(level+35)
        labelView = view
    end
    label.text:SetText(("Cursor: %.1f, %.1f"):format(x*100, y*100))
    label:Show()
end

local owner
local watched=setmetatable({},{__mode="k"})
local listening,updating,elapsed
local function enabled()
    return AT.db and AT.db.enabled~=false
end
local function stop()
    if updating then driver:SetScript("OnUpdate",nil);updating=nil end
    elapsed=0
    hide()
end
local function tick(_,dt)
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
        entry.show=pcall(hook,map,"OnShow",function(self)
            if enabled() and ordinary(WorldMapFrame) and self==WorldMapFrame then AT.RefreshMapCoordinates() end
        end)
    end
    if not entry.hide then
        entry.hide=pcall(hook,map,"OnHide",function(self)
            if self==owner then stop() end
        end)
    end
    return entry.show and entry.hide
end
local function watchLateHost(want)
    if listening==want then return end
    listening=want
    if want then driver:RegisterEvent("ADDON_LOADED")
    else driver:UnregisterEvent("ADDON_LOADED") end
end

function AT.RefreshMapCoordinates()
    if not enabled() then
        if driver then watchLateHost(false);stop() end
        owner=nil
        return
    end
    local map=WorldMapFrame
    local waiting=ordinary(map) and map==nil
    local bound=bind(map)
    if not driver and (waiting or bound) then
        driver=CreateFrame("Frame")
        driver:SetScript("OnEvent",function(_,event,addon)
            if event=="ADDON_LOADED" and enabled()
                and (addon=="Blizzard_WorldMap" or readable(WorldMapFrame)) then AT.RefreshMapCoordinates() end
        end)
    end
    if not driver then return end
    watchLateHost(waiting)
    if not bound then owner=nil;stop();return end
    owner=map
    if frameRead(map,"IsVisible")~=true then stop();return end
    if not updating then
        elapsed=0
        updating=true
        driver:SetScript("OnUpdate",tick)
    end
    update(map)
end

function AT.InitMapCoordinates()
    if CreateFrame then AT.RefreshMapCoordinates() end
end
