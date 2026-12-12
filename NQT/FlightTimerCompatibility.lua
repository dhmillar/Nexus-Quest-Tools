local _, AT = ...

-- Keep presentation separate from the other addon's flight tracking.
-- Names are exact upstream display frames; do not discover frames by keywords.
local adapters = {
    { "InFlight", "InFlightBar", "StatusBar" },
    { "ForeverFlightTimer", "ForeverFlightTimerFrame", "Frame" },
    { "OnFlight", "OnFlightTimerFrame", "Frame", true },
}
local fields = {
    { "IsMouseClickEnabled", "SetMouseClickEnabled", false, "boolean" },
    { "IsMouseMotionEnabled", "SetMouseMotionEnabled", false, "boolean" },
    { "GetAlpha", "SetAlpha", 0, "number" },
}

local leases, regen, regenPending = {}, nil, false

local function plain(value)
    return not issecretvalue or not issecretvalue(value)
end

local function read(fn, ...)
    if not plain(fn) or type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and plain(value) then return value end
end

local function method(object, key)
    if not plain(object) or type(object) ~= "table" then return end
    local ok, value = pcall(function() return object[key] end)
    if ok and plain(value) and type(value) == "function" then return value end
end

local function get(object, key)
    return read(method(object, key), object)
end

local function exactObject(frame, adapter)
    return get(frame, "GetName") == adapter[2]
       and get(frame, "GetObjectType") == adapter[3]
end

local function canWrite(frame)
    return read(InCombatLockdown) == false
       and get(frame, "IsForbidden") == false
       and get(frame, "IsProtected") == false
end

local function loaded(name)
    local check = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return read(check, name) == true
end

local function localCountdown(frame, adapter)
    if not adapter[4] then return true end
    -- Shared/preview indicators are not the player's own flight timer.
    local current = get(_G.OnFlight, "GetCurrentFlight")
    if type(current) ~= "table" then return false end
    local displayed = read(function() return frame.displayedFlight end)
    return type(displayed) == "table" and rawequal(displayed, current)
end

local function fieldValue(frame, field)
    local value = get(frame, field[1])
    if type(value) ~= field[4] then return end
    if field[4] == "number" and not (value >= 0 and value <= 1) then return end
    return value
end

local function write(frame, field, value)
    local setter = method(frame, field[2])
    if not setter or not canWrite(frame) then return false end
    local ok = pcall(setter, frame, value)
    return ok
end

local function restore(frame, lease)
    if not canWrite(frame) then return end
    if not exactObject(frame, lease.adapter) then
        leases[frame] = nil
        return
    end
    -- Restore alpha only while it is still ours; a foreign change wins.
    for i = #fields, 1, -1 do
        local prior, field = lease[i], fields[i]
        if prior ~= nil then
            local value = fieldValue(frame, field)
            if value ~= nil and (value ~= field[3]
                or (write(frame, field, prior) and fieldValue(frame, field) == prior)) then
                lease[i] = nil
            end
        end
    end
    if lease[1] == nil and lease[2] == nil and lease[3] == nil then
        leases[frame] = nil
    end
end

local function mask(frame, adapter)
    if not canWrite(frame) then return end
    local values = {}
    for i, field in ipairs(fields) do
        values[i] = fieldValue(frame, field)
        if values[i] == nil or not method(frame, field[2]) then return end
    end
    local lease = leases[frame]
    if not lease then
        -- A timer that is already transparent is not ours to make interactive later.
        if values[3] == 0 then return end
        lease = { adapter = adapter }
        leases[frame] = lease
    end
    -- Getters remain plain and no hidden hitbox is left behind if an input write fails.
    for i, field in ipairs(fields) do
        local now = fieldValue(frame, field)
        if now == nil then
            restore(frame, lease)
            return
        end
        if now ~= field[3] then
            lease[i] = now
            if not write(frame, field, field[3]) then
                restore(frame, lease)
                return
            end
            if fieldValue(frame, field) ~= field[3] then
                restore(frame, lease)
                return
            end
        end
    end
end

local function setRestoreWake(needed)
    if regenPending == needed then return end
    if needed then
        if not regen then
            regen = read(CreateFrame, "Frame")
            if not regen then return end
            regen:SetScript("OnEvent", function()
                AT.UpdateTaxiTimerCompatibility(false)
            end)
        end
        regen:RegisterEvent("PLAYER_REGEN_ENABLED")
        regenPending = true
    elseif regen then
        regen:UnregisterEvent("PLAYER_REGEN_ENABLED")
        regenPending = false
    end
end

function AT.UpdateTaxiTimerCompatibility(active)
    local ownsDisplay = plain(active) and active == true and read(UnitOnTaxi, "player") == true
    if not ownsDisplay and not next(leases) then return end
    local keep
    if ownsDisplay then
        keep = {}
        for _, adapter in ipairs(adapters) do
            local frame = _G[adapter[2]]
            if loaded(adapter[1]) and exactObject(frame, adapter)
                and get(frame, "IsShown") == true and localCountdown(frame, adapter) then
                keep[frame] = true
                mask(frame, adapter)
            end
        end
    end
    local restorePending = false
    for frame, lease in pairs(leases) do
        if not keep or not keep[frame] then
            restore(frame, lease)
            restorePending = restorePending or leases[frame] ~= nil
        end
    end
    setRestoreWake(restorePending and read(InCombatLockdown) == true)
end
