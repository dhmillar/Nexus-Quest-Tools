local _, AT = ...
local active, driver
local tracked, drawn = {}, {}
local widgets = setmetatable({}, {__mode = "k"})
local events = {
    "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_THREAT_LIST_UPDATE",
    "UNIT_THREAT_SITUATION_UPDATE", "UNIT_FLAGS", "PLAYER_TARGET_CHANGED",
    "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD",
}

local function plain(value)
    return type(issecretvalue) ~= "function" or not issecretvalue(value)
end

local function read(fn, ...)
    if not plain(fn) or type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and plain(value) then return value end
end

local function field(object, key)
    if not plain(object) then return end
    local kind = type(object)
    if kind ~= "table" and kind ~= "userdata" then return end
    return read(function() return object[key] end)
end

local function method(object, key, ...)
    return read(field(object, key), object, ...)
end

local function token(unit)
    return plain(unit) and type(unit) == "string" and unit:match("^nameplate%d+$") ~= nil
end

local function plateFor(unit)
    return read(C_NamePlate and C_NamePlate.GetNamePlateForUnit, unit, false)
end

local function boundUnit(plate)
    return method(plate, "GetUnit") or field(plate, "unitToken")
        or field(plate, "namePlateUnitToken") or field(field(plate, "UnitFrame"), "unit")
end

local function readable(frame)
    return method(frame, "IsForbidden") == false
        and (not field(frame, "CanBeAccessedInContext") or method(frame, "CanBeAccessedInContext") == true)
        and (not field(frame, "IsVisible") or method(frame, "IsVisible") == true)
end

local function anchorable(frame)
    return readable(frame) and (not field(frame, "IsAnchoringRestricted")
        or method(frame, "IsAnchoringRestricted") == false)
end

local function leftAnchors(plate)
    -- Forever's stock unit frame is pooled and the displayed bar isn't the
    -- outer click rectangle. Prefer the current stock bar, never an old one.
    local unitFrame = field(plate, "UnitFrame")
    local bars = field(unitFrame, "HealthBarsContainer")
    local hp = field(bars, "healthBar") or field(unitFrame, "healthBar")
    return anchorable(hp) and hp or nil, anchorable(bars) and bars or nil,
        anchorable(plate) and plate or nil
end

local function labelWrite(label, setter, ...)
    local fn = field(label, setter)
    if type(fn) ~= "function" then return false end
    return pcall(fn, label, ...)
end

local function hide(unit)
    local widget = drawn[unit]
    if widget then
        drawn[unit] = nil
        if widget.owner == unit then
            widget.owner, widget.value = nil, nil
            method(widget.label, "Hide")
        end
    end
end

local function percent(unit)
    if read(UnitExists, unit) ~= true or read(UnitCanAttack, "player", unit) ~= true
        or read(UnitIsPlayer, unit) ~= false or read(UnitIsDeadOrGhost, unit) ~= false then return end
    local fn = UnitDetailedThreatSituation
    if not plain(fn) or type(fn) ~= "function" then return end
    local ok, tanking, status, scaled = pcall(fn, "player", unit)
    if not ok then return end
    local secretTanking, secretScaled = not plain(tanking), not plain(scaled)
    if not secretTanking and tanking ~= false then return end
    if plain(status) and (type(status) ~= "number" or (status ~= 0 and status ~= 1)) then return end
    if not secretScaled and (type(scaled) ~= "number" or scaled ~= scaled or scaled < 0 or scaled == math.huge) then return end
    if secretTanking or secretScaled then
        -- These values travel only to Blizzard's native AllowedWhenTainted
        -- widget sinks. Never read them back, store them, format in Lua, use
        -- them for decisions, or query an alias to obtain a plain value.
        return "native", tanking, scaled
    end
    return "plain", math.floor(math.min(100, scaled) + 0.5)
end

local function makeWidget(plate)
    -- An NQT-only layer is above the stock unit frame instead of sharing the
    -- outer nameplate level. The same plate still owns movement and visibility.
    local holder = read(CreateFrame, "Frame", nil, plate)
    if holder and (method(holder, "IsForbidden") == true
        or (field(holder, "CanBeAccessedInContext") and method(holder, "CanBeAccessedInContext") ~= true)) then return end
    local label = method(holder or plate, "CreateFontString", nil, "OVERLAY", "GameFontHighlightSmall")
    if not label then return end
    local font = read(function() return STANDARD_TEXT_FONT end)
    if type(font) == "string" then method(label, "SetFont", font, 12, "OUTLINE") end
    method(label, "SetJustifyH", "RIGHT")
    method(label, "Hide")
    local widget = {label = label, holder = holder}
    widgets[plate] = widget
    return widget
end

local function dock(widget, anchor, plate)
    if widget.anchor == anchor then return true end
    local label, holder = widget.label, widget.holder
    if holder then
        local rootLevel = method(plate, "GetFrameLevel")
        local barLevel = method(anchor, "GetFrameLevel")
        if type(rootLevel) == "number" and type(barLevel) == "number" then
            method(holder, "SetFrameLevel", math.max(rootLevel, barLevel) + 4)
        end
    end
    widget.anchor = nil
    method(label, "ClearAllPoints")
    if not labelWrite(label, "SetPoint", "RIGHT", anchor, "LEFT", -5, 0) then return false end
    widget.anchor = anchor
    return true
end

local function tryDock(widget, plate, anchor, rejected)
    if not anchor then widget[rejected] = nil; return false end
    if widget[rejected] == anchor then return false end
    widget[rejected] = nil
    if dock(widget, anchor, plate) then return true end
    -- The setter can refuse even an apparently accessible stock child.
    -- Don't retry that refused anchor on every threat event.
    widget[rejected] = anchor
    return false
end

local function update(unit)
    if not active or not token(unit) or not tracked[unit] then return end
    local plate = plateFor(unit)
    if not readable(plate) then hide(unit); return end
    local actual = boundUnit(plate)
    if token(actual) and actual ~= unit then hide(unit); return end
    local hp, bars, outer = leftAnchors(plate)
    if not hp and not bars and not outer then hide(unit); return end
    local mode, value, rawScaled = percent(unit)
    if not mode then hide(unit); return end
    local widget = widgets[plate] or makeWidget(plate)
    if not widget or not (tryDock(widget, plate, hp, "refusedHP")
        or tryDock(widget, plate, bars, "refusedBars")
        or tryDock(widget, plate, outer, "refusedOuter")) then hide(unit); return end
    if drawn[unit] and drawn[unit] ~= widget then hide(unit) end
    if widget.owner ~= unit then
        if widget.owner then drawn[widget.owner] = nil end
        widget.owner, widget.value = unit, nil
    end
    local label = widget.label
    drawn[unit] = widget
    if mode == "native" then
        if not widget.native then method(label, "SetTextColor", 1, 0.96, 0.88) end
        widget.value, widget.native = nil, true
        if type(field(label, "SetAlphaFromBoolean")) ~= "function"
            or not labelWrite(label, "SetFormattedText", "%.0f%%", rawScaled)
            or not labelWrite(label, "SetAlphaFromBoolean", value, 0, 1) then
            hide(unit); return
        end
    else
        if widget.native then
            if not labelWrite(label, "SetAlpha", 1) then hide(unit); return end
            widget.native = nil
        end
        if value ~= widget.value then
            if not labelWrite(label, "SetText", value .. "%") then hide(unit); return end
            widget.value = value
            if value >= 90 then
                method(label, "SetTextColor", 1, 0.73, 0.34)
            else
                method(label, "SetTextColor", 1, 0.96, 0.88)
            end
        end
    end
    if method(label, "IsShown") ~= true then method(label, "Show") end
end

local function updateTracked()
    for unit in pairs(tracked) do update(unit) end
end

local function updateAlias(alias)
    -- C_NamePlate.GetNamePlateForUnit takes a nameplate token. Event aliases
    -- only identify the mob; they never change the native threat query.
    for unit in pairs(tracked) do
        if read(UnitIsUnit, alias, unit) == true then update(unit); return end
    end
    -- Nil/secret/unavailable identity is not a negative observation; refresh
    -- only the established visible candidates on this actual threat event.
    updateTracked()
end

local function resetDocks(widget)
    if widget then widget.refusedHP, widget.refusedBars, widget.refusedOuter = nil, nil, nil end
end

local function clear()
    for unit in pairs(drawn) do hide(unit) end
    for _, widget in pairs(widgets) do resetDocks(widget) end
    tracked = {}
end

local function seedVisible()
    local listing = read(C_NamePlate and C_NamePlate.GetNamePlates)
    local fallback = type(listing) ~= "table"
    if not fallback then
        for _, plate in ipairs(listing) do
            local unit = boundUnit(plate)
            if token(unit) and plateFor(unit) == plate then tracked[unit] = true
            else fallback = true end
        end
    end
    -- Older plates do not expose their token on the frame. Only enumerate at
    -- enable or entering the world, not every threat event.
    if fallback then
        for i = 1, 40 do
            local unit = "nameplate" .. i
            if not tracked[unit] and plateFor(unit) then tracked[unit] = true end
        end
    end
    updateTracked()
end

local function process(_, event, unit)
    if not active then return end
    if event == "NAME_PLATE_UNIT_ADDED" then
        if token(unit) then
            hide(unit)
            resetDocks(widgets[plateFor(unit)])
            tracked[unit] = true
            update(unit)
        end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if token(unit) then
            hide(unit)
            tracked[unit] = nil
        end
    elseif event == "PLAYER_LEAVING_WORLD" then
        clear()
    elseif event == "PLAYER_ENTERING_WORLD" then
        clear(); seedVisible()
    elseif token(unit) then
        update(unit)
    elseif event == "PLAYER_TARGET_CHANGED" then
        updateAlias("target")
    elseif plain(unit) and type(unit) == "string" and unit ~= "player" then
        updateAlias(unit)
    elseif event == "UNIT_THREAT_LIST_UPDATE" or event == "UNIT_THREAT_SITUATION_UPDATE" then
        updateTracked()
    end
end

function AT.RefreshEnemyThreatPercent()
    local wanted = AT.db and AT.db.enabled ~= false and AT.db.enemyThreatPercent == true
        and type(UnitDetailedThreatSituation) == "function" and C_NamePlate and true or false
    if wanted == (active == true) then return end
    active = wanted
    if wanted then
        if not driver then
            driver = CreateFrame("Frame")
            driver:SetScript("OnEvent", process)
        end
        for _, event in ipairs(events) do driver:RegisterEvent(event) end
        seedVisible()
    elseif driver then
        for _, event in ipairs(events) do driver:UnregisterEvent(event) end
        clear()
    end
end
