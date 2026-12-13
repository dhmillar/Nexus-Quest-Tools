local _, AT = ...
local active, driver, preview, previewPending
local tracked, drawn = {}, {}
local widgets = setmetatable({}, {__mode = "k"})
local events = {
    "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_THREAT_LIST_UPDATE",
    "UNIT_THREAT_SITUATION_UPDATE", "UNIT_FLAGS", "PLAYER_TARGET_CHANGED",
    "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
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

local function accessible(frame)
    return method(frame, "IsForbidden") == false
        and (not field(frame, "CanBeAccessedInContext") or method(frame, "CanBeAccessedInContext") == true)
end

local function visible(frame)
    return not field(frame, "IsVisible") or method(frame, "IsVisible") == true
end

local function readable(frame)
    return accessible(frame) and visible(frame)
end

local function anchorable(frame)
    return readable(frame) and (not field(frame, "IsAnchoringRestricted")
        or method(frame, "IsAnchoringRestricted") == false)
end

local function activePlaterFrame(plate)
    local frame = field(plate, "unitFramePlater")
    if not frame or field(plate, "unitFrame") ~= frame then return end
    local loaded = field(C_AddOns, "IsAddOnLoaded") or IsAddOnLoaded
    if read(loaded, "Plater") == true then return frame end
end

local function plateLayout(plate, unit)
    local custom = activePlaterFrame(plate)
    if custom then
        -- Plater v664 exposes the active native unit token and direct
        -- ownership in both directions. Never borrow a pooled old actor,
        -- an editor preview, or a detached Blizzard region as its bar.
        local hp = field(custom, "healthBar")
        if field(custom, "PlateFrame") ~= plate
            or field(custom, "namePlateUnitToken") ~= unit
            or field(custom, "PlaterOnScreen") ~= true or not readable(custom)
            or field(hp, "unitFrame") ~= custom or field(hp, "PlateFrame") ~= plate
            or not readable(hp) then return nil, "plater_pending" end
        local ownAnchor = field(plate, "PlaterAnchorFrame")
        if method(ownAnchor, "GetParent") ~= hp or not anchorable(ownAnchor) then ownAnchor = nil end
        return custom, "plater", anchorable(hp) and hp or nil, ownAnchor,
            anchorable(custom) and custom or nil
    end

    if not visible(plate) then return nil, "plate_hidden" end
    -- Forever's stock unit frame is pooled and the displayed bar isn't the
    -- outer click rectangle. Prefer the current stock bar, never an old one.
    local unitFrame = field(plate, "UnitFrame")
    local bars = field(unitFrame, "HealthBarsContainer")
    local hp = field(bars, "healthBar") or field(unitFrame, "healthBar") or field(unitFrame, "HealthBar")
    return plate, "stock", anchorable(hp) and hp or nil, anchorable(bars) and bars or nil,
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
            method(widget.holder, "Hide")
        end
    end
end

local function eligible(unit)
    if read(UnitExists, unit) ~= true then return false, "unit_missing" end
    if read(UnitCanAttack, "player", unit) ~= true then return false, "not_attackable" end
    if read(UnitIsPlayer, unit) ~= false then return false, "not_npc" end
    if read(UnitIsDeadOrGhost, unit) ~= false then return false, "not_alive" end
    return true
end

local function percent(unit)
    local valid, reason = eligible(unit)
    if not valid then return nil, reason end
    local fn = UnitDetailedThreatSituation
    if not plain(fn) or type(fn) ~= "function" then return nil, "threat_api_missing" end
    local ok, tanking, status, scaled = pcall(fn, "player", unit)
    if not ok then return nil, "threat_api_refused" end
    local hiddenTanking, hiddenStatus, hiddenScaled = not plain(tanking), not plain(status), not plain(scaled)
    if not hiddenTanking and tanking == true then return nil, "holding_aggro" end
    if not hiddenStatus and type(status) == "number" and (status == 2 or status == 3) then
        return nil, "holding_aggro"
    end
    if not hiddenStatus and status ~= nil and status ~= 0 and status ~= 1 then
        return nil, "invalid_state"
    end
    if not hiddenScaled then
        if scaled == nil then return nil, "no_native_entry" end
        if type(scaled) ~= "number" or scaled ~= scaled or scaled < 0 or scaled == math.huge then
            return nil, "invalid_percentage"
        end
    end
    local nonTanking = (not hiddenTanking and tanking == false)
        or (not hiddenStatus and (status == 0 or status == 1))
    if nonTanking then
        if hiddenScaled then return "native_text", scaled end
        return "plain", math.floor(math.min(100, scaled) + 0.5)
    end
    if hiddenTanking then
        -- These opaque values may be passed only to documented native
        -- display sinks. No Lua formatting, comparisons, or storage.
        return "native_gate", scaled, tanking
    end
    return nil, "no_aggro_state"
end

local function makeWidget(parent, isPreview, requireHolder)
    local holder = read(CreateFrame, "Frame", nil, parent)
    local layout = holder and field(holder, "SetSize") and field(holder, "SetPoint")
    if holder and ((field(holder, "IsForbidden") and method(holder, "IsForbidden") ~= false)
        or (field(holder, "CanBeAccessedInContext") and method(holder, "CanBeAccessedInContext") ~= true)) then return end
    if layout then
        if not labelWrite(holder, "SetSize", isPreview and 100 or 36, 18)
            or not labelWrite(holder, "SetFrameStrata", "HIGH") then return end
        method(holder, "EnableMouse", false)
        method(holder, "Hide")
    elseif requireHolder then
        return
    else
        holder = nil
    end
    local label = method(holder or parent, "CreateFontString", nil, "OVERLAY", "GameFontHighlightSmall")
    if not label then return end
    local font = read(function() return STANDARD_TEXT_FONT end)
    if type(font) == "string" then method(label, "SetFont", font, 12, "OUTLINE") end
    method(label, "SetJustifyH", "RIGHT")
    method(label, "Hide")
    if holder and not labelWrite(label, "SetPoint", "RIGHT", holder, "RIGHT", 0, 0) then return end
    local widget = {label = label, holder = holder, preview = isPreview == true}
    if not isPreview then widgets[parent] = widget end
    return widget
end

local function dock(widget, anchor, plate)
    if widget.anchor == anchor then return true end
    local layout = widget.holder or widget.label
    widget.anchor = nil
    method(layout, "ClearAllPoints")
    if not labelWrite(layout, "SetPoint", "RIGHT", anchor, "LEFT", -5, widget.preview and 16 or 0) then return false end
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

local function layout(widget, plate, hp, bars, outer)
    return tryDock(widget, plate, hp, "refusedHP")
        or tryDock(widget, plate, bars, "refusedBars")
        or tryDock(widget, plate, outer, "refusedOuter")
end

local function update(unit)
    if not active or not token(unit) or not tracked[unit] then return "untracked" end
    local plate = plateFor(unit)
    if not plate then hide(unit); return "plate_missing" end
    if not accessible(plate) then hide(unit); return "plate_inaccessible" end
    local actual = boundUnit(plate)
    if token(actual) and actual ~= unit then hide(unit); return "plate_recycled" end
    local parent, source, hp, bars, outer = plateLayout(plate, unit)
    if not parent then hide(unit); return source end
    if not hp and not bars and not outer then hide(unit); return "no_writable_anchor", source end
    local mode, value, rawTanking = percent(unit)
    if not mode then hide(unit); return value, source end
    local widget = widgets[parent] or makeWidget(parent, false, source == "plater")
    if not widget then hide(unit); return "widget_unavailable", source end
    if not layout(widget, parent, hp, bars, outer) then hide(unit); return "anchor_refused", source end
    if drawn[unit] and drawn[unit] ~= widget then hide(unit) end
    if widget.owner ~= unit then
        if widget.owner then drawn[widget.owner] = nil end
        widget.owner, widget.value = unit, nil
    end
    local label = widget.label
    drawn[unit] = widget
    if mode ~= "native_gate" and widget.gated then
        if not labelWrite(label, "SetAlpha", 1) then hide(unit); return "alpha_refused" end
        widget.gated = nil
    end
    if mode == "native_text" or mode == "native_gate" then
        if mode == "native_gate" and type(field(label, "SetAlphaFromBoolean")) ~= "function" then
            hide(unit); return "alpha_unavailable"
        end
        if not widget.native then method(label, "SetTextColor", 1, 0.96, 0.88) end
        widget.value, widget.native = nil, true
        if not labelWrite(label, "SetFormattedText", "%.0f%%", value) then
            hide(unit); return "format_refused"
        end
        if mode == "native_gate" then
            widget.gated = true
            if not labelWrite(label, "SetAlphaFromBoolean", rawTanking, 0, 1) then
                hide(unit); return "alpha_refused"
            end
        end
    else
        widget.native = nil
        if value ~= widget.value then
            if not labelWrite(label, "SetText", value .. "%") then hide(unit); return "text_refused" end
            widget.value = value
            if value >= 90 then
                method(label, "SetTextColor", 1, 0.73, 0.34)
            else
                method(label, "SetTextColor", 1, 0.96, 0.88)
            end
        end
    end
    if widget.holder and method(widget.holder, "IsShown") ~= true then
        if not labelWrite(widget.holder, "Show") then hide(unit); return "show_refused" end
    end
    if method(label, "IsShown") ~= true and not labelWrite(label, "Show") then
        hide(unit); return "show_refused"
    end
    return mode == "native_gate" and "native_gated" or "submitted", source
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
    if widget then
        widget.anchor, widget.refusedHP, widget.refusedBars, widget.refusedOuter = nil, nil, nil, nil
    end
end

local function clearPreview()
    if not preview then return end
    method(preview.widget.label, "Hide")
    method(preview.widget.holder, "Hide")
    preview = nil
end

local function clear()
    clearPreview()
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
            local plate = plateFor(unit)
            if preview and preview.plate == plate and preview.unit ~= unit then clearPreview() end
            resetDocks(widgets[plate])
            resetDocks(widgets[activePlaterFrame(plate)])
            tracked[unit] = true
            update(unit)
        end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if token(unit) then
            hide(unit)
            tracked[unit] = nil
            if preview and preview.unit == unit then clearPreview() end
        end
    elseif event == "PLAYER_LEAVING_WORLD" then
        clear()
    elseif event == "PLAYER_ENTERING_WORLD" then
        clear(); seedVisible()
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        updateTracked()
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


local diagnosticText = {
    untracked = "The selected nameplate is not tracked.",
    plate_missing = "The selected enemy has no exposed nameplate.",
    plate_inaccessible = "WoW did not allow addon access to this nameplate.",
    plate_hidden = "This nameplate is hidden.",
    plate_recycled = "This nameplate was reassigned to a different unit.",
    plater_pending = "Plater did not expose an active health bar bound to this enemy.",
    no_writable_anchor = "No accessible attachment point on this nameplate.",
    anchor_refused = "WoW rejected the nameplate attachment.",
    widget_unavailable = "Could not create the display on this nameplate.",
    unit_missing = "The enemy unit is no longer available.",
    not_attackable = "The client does not report an attackable enemy.",
    not_npc = "The client did not confirm a non-player enemy.",
    not_alive = "The client did not confirm a living enemy.",
    threat_api_missing = "WoW's detailed threat API is unavailable.",
    threat_api_refused = "WoW rejected the detailed threat request.",
    no_native_entry = "WoW reported no percentage for you on this enemy. Damage it while another player or pet holds aggro.",
    holding_aggro = "You are holding aggro. The percentage is hidden by design.",
    invalid_state = "WoW did not report a valid threat state.",
    invalid_percentage = "WoW did not report a valid percentage.",
    no_aggro_state = "WoW did not report whether you are holding aggro.",
    alpha_unavailable = "WoW's native aggro display gate is unavailable.",
    alpha_refused = "WoW rejected the native aggro display gate.",
    format_refused = "WoW rejected the native percentage text.",
    text_refused = "The nameplate declined the text update.",
    show_refused = "The nameplate declined the display update.",
    native_gated = "Number submitted to WoW. Its native gate may still hide it while you hold aggro.",
    submitted = "Number submitted on the selected enemy nameplate.",
}

local previewWidgets = setmetatable({}, {__mode = "k"})
local function previewPlate(unit, plate)
    if previewPending then return false, "busy" end
    if not field(C_Timer, "After") or not accessible(plate) or not eligible(unit) then return false end
    local actual = boundUnit(plate)
    if token(actual) and actual ~= unit then return false end
    clearPreview()
    local parent, source, hp, bars, outer = plateLayout(plate, unit)
    if not parent or not hp and not bars and not outer then return false end
    local widget = previewWidgets[parent] or makeWidget(parent, true, source == "plater")
    if not widget then return false end
    previewWidgets[parent] = widget
    resetDocks(widget)
    if not layout(widget, parent, hp, bars, outer)
        or not labelWrite(widget.label, "SetText", "THREAT TEST") then return false end
    if widget.holder and not labelWrite(widget.holder, "Show") then return false end
    if not labelWrite(widget.label, "Show") then method(widget.holder, "Hide"); return false end
    local record = { unit = unit, plate = plate, widget = widget }
    preview, previewPending = record, true
    if not pcall(C_Timer.After, 4, function()
        previewPending = nil
        if preview == record then clearPreview() end
    end) then previewPending = nil; clearPreview(); return false end
    return true
end

function AT.DiagnoseEnemyThreatPercent(argument)
    argument = argument or ""
    -- Local, opt-in, one-shot. No threat values or enemy identity are printed,
    -- and the player's current target is used solely to pick a nameplate token.
    if argument ~= "" and argument ~= "preview" then
        AT.Say("Use /nqt threatcheck or /nqt threatcheck preview.")
        return
    end
    if not AT.db or AT.db.enabled == false or AT.db.enemyThreatPercent ~= true then
        AT.Say("Enemy Threat % is off. Turn it on in NQT > Nameplates.")
        return
    end
    if not active then
        AT.Say("Enemy Threat % has not started. WoW's nameplate or threat APIs may be missing.")
        return
    end
    local selected
    for unit in pairs(tracked) do
        if read(UnitIsUnit, "target", unit) == true then selected = unit; break end
    end
    if not selected then
        -- A plain client-supplied target plate can identify the exact source
        -- while UnitIsUnit is unavailable. Never query threat using target.
        local plate = read(C_NamePlate and C_NamePlate.GetNamePlateForUnit, "target")
        if accessible(plate) then
            local unit = boundUnit(plate)
            local custom = activePlaterFrame(plate)
            if not token(unit) and field(custom, "PlateFrame") == plate then
                unit = field(custom, "namePlateUnitToken")
            end
            if token(unit) and plateFor(unit) == plate then selected = unit end
        end
    end
    local alreadyTracked = selected ~= nil and tracked[selected] == true
    if not selected then
        local shown = read(C_NamePlate and C_NamePlate.GetNamePlates)
        if type(shown) == "table" then
            local checked = 0
            for _, plate in pairs(shown) do
                local unit = boundUnit(plate)
                if token(unit) and read(UnitIsUnit, "target", unit) == true
                    and plateFor(unit) == plate then selected = unit; break end
                checked = checked + 1
                if checked >= 64 then break end
            end
        end
    end
    if not selected then
        AT.Say("Enemy Threat %: no matching visible target plate. Target a living enemy with its nameplate on screen.")
        return
    end
    tracked[selected] = true
    local reason, source = update(selected)
    AT.Say("Enemy Threat %: " .. (diagnosticText[reason] or "Display not available.")
        .. (source == "plater" and " Display: Plater." or "")
        .. (alreadyTracked and "" or " This plate was not tracked until the check."))
    if argument == "preview" then
        local success, state = previewPlate(selected, plateFor(selected))
        if success then
            AT.Say("THREAT TEST should appear above-left of that enemy for four seconds; it is not a threat reading.")
        elseif state == "busy" then
            AT.Say("Wait for the previous test marker to expire before starting another.")
        else
            AT.Say("The test marker could not be attached to that enemy.")
        end
    end
end
