local _, AT = ...
local active, driver
local tracked, drawn, ownerByPlate = {}, {}, {}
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
    return read(C_NamePlate and C_NamePlate.GetNamePlateForUnit, unit)
end

local function readable(plate)
    return method(plate, "IsForbidden") == false
        and (not field(plate, "CanBeAccessedInContext") or method(plate, "CanBeAccessedInContext") == true)
        and (not field(plate, "IsAnchoringRestricted") or method(plate, "IsAnchoringRestricted") == false)
        and (not field(plate, "IsVisible") or method(plate, "IsVisible") == true)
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
    -- The client may withhold these in restricted encounters. Do not turn missing
    -- threat into 0%, read another actor's threat, or infer it from plate colors.
    if not ok or not plain(tanking) or not plain(status) or not plain(scaled)
        or tanking ~= false or type(status) ~= "number" or (status ~= 0 and status ~= 1)
        or type(scaled) ~= "number" or scaled ~= scaled or scaled < 0 or scaled == math.huge then return end
    return math.floor(math.min(100, scaled) + 0.5)
end

local function makeWidget(plate)
    -- Draw only our own text on supported visible enemy plates, never restyle
    -- the stock bar, change nameplate CVars, or set protected attributes.
    local label = method(plate, "CreateFontString", nil, "OVERLAY", "GameFontHighlightSmall")
    if not label then return end
    local font = read(function() return STANDARD_TEXT_FONT end)
    if type(font) == "string" then method(label, "SetFont", font, 12, "OUTLINE") end
    method(label, "SetJustifyH", "RIGHT")
    method(label, "Hide")
    local setPoint = field(label, "SetPoint")
    if type(setPoint) ~= "function" or not pcall(setPoint, label, "RIGHT", plate, "LEFT", -5, 0) then return end
    local widget = {label = label}
    widgets[plate] = widget
    return widget
end

local function update(unit)
    if not active or not token(unit) or not tracked[unit] then return end
    local previous, plate = tracked[unit], plateFor(unit)
    if previous ~= plate and ownerByPlate[previous] == unit then ownerByPlate[previous] = nil end
    tracked[unit] = plate or true
    if plate then ownerByPlate[plate] = unit end
    local value = readable(plate) and percent(unit)
    if value == nil or value == false then hide(unit); return end
    local widget = widgets[plate] or makeWidget(plate)
    if not widget then hide(unit); return end
    if drawn[unit] and drawn[unit] ~= widget then hide(unit) end
    if widget.owner ~= unit then
        if widget.owner then drawn[widget.owner] = nil end
        widget.owner, widget.value = unit, nil
    end
    drawn[unit] = widget
    if value ~= widget.value then
        widget.value = value
        method(widget.label, "SetText", value .. "%")
        if value >= 90 then
            method(widget.label, "SetTextColor", 1, 0.73, 0.34)
        else
            method(widget.label, "SetTextColor", 1, 0.96, 0.88)
        end
    end
    if method(widget.label, "IsShown") ~= true then method(widget.label, "Show") end
end

local function clear()
    for unit in pairs(drawn) do hide(unit) end
    tracked, ownerByPlate = {}, {}
end

local function seedVisible()
    local listing = read(C_NamePlate and C_NamePlate.GetNamePlates)
    local fallback = type(listing) ~= "table"
    if not fallback then
        for _, plate in ipairs(listing) do
            local unit = field(plate, "namePlateUnitToken") or field(field(plate, "UnitFrame"), "unit")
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
    for unit in pairs(tracked) do update(unit) end
end

local function process(_, event, unit)
    if not active then return end
    if event == "NAME_PLATE_UNIT_ADDED" then
        if token(unit) then hide(unit); tracked[unit] = true; update(unit) end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if token(unit) then
            hide(unit)
            local p = tracked[unit]
            if p and ownerByPlate[p] == unit then ownerByPlate[p] = nil end
            tracked[unit] = nil
        end
    elseif event == "PLAYER_LEAVING_WORLD" then
        clear()
    elseif event == "PLAYER_ENTERING_WORLD" then
        clear(); seedVisible()
    elseif token(unit) then
        update(unit)
    elseif plain(unit) and unit == "player" then
        -- Aggregate player/alias threat events carry no per-mob token.
        -- Update only plates we already track, with no per-frame ticker.
        for seen in pairs(tracked) do update(seen) end
    elseif event == "PLAYER_TARGET_CHANGED" or (plain(unit) and type(unit) == "string") then
        local plate = plateFor(event == "PLAYER_TARGET_CHANGED" and "target" or unit)
        local owner = plate and ownerByPlate[plate]
        if owner then update(owner) end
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
