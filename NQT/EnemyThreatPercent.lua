local _, AT = ...
local active, driver, preview, previewPending
local tracked, drawn = {}, {}
local pendingLayout, layoutScheduled = {}, false
local waitingLateLayout, activeLateLayout = {}, nil
local lateNative, lateNativeQueue, lateNativeTimer, updateInitialLayout = {}, {}, nil, nil
local widgets = setmetatable({}, {__mode = "k"})
local events = {
    "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_THREAT_LIST_UPDATE",
    "UNIT_THREAT_SITUATION_UPDATE", "UNIT_FLAGS", "UNIT_HEALTH", "PLAYER_TARGET_CHANGED",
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

local function ordinaryField(o,k)
    if not plain(o) or (type(o)~="table" and type(o)~="userdata") then return nil,false end
    local ok,v=pcall(function()return o[k]end)
    if not ok or not plain(v) then return nil,false end
    return v,true
end
local function boundUnit(plate)
    local getter,known=ordinaryField(plate,"GetUnit")
    if not known then return nil,"unknown" end
    if getter~=nil then
        if type(getter)~="function" then return nil,"unknown" end
        local u=read(getter,plate)
        if token(u) then return u,"native" end
        return nil,"unknown"
    end
    -- Historical ordinary absence of GetUnit can still expose coherent
    -- stock public token fields. A current unreadable method is never
    -- authority to borrow old fields from a pooled native frame.
    local found
    local function witness(o,k)
        local u,readable=ordinaryField(o,k)
        if not readable then return false end
        if u==nil then return true end
        if not token(u) or found and found~=u then return false end
        found=u;return true
    end
    if not witness(plate,"unitToken") or not witness(plate,"namePlateUnitToken") then return nil,"conflict" end
    local frame,readable=ordinaryField(plate,"UnitFrame")
    if not readable or frame~=nil and not witness(frame,"unit") then return nil,"conflict" end
    return found,found and "legacy-bound" or "legacy-missing"
end

-- An ordinary missing older method is distinct from an inaccessible
-- current method/return. Never borrow a stale visible anchor from the
-- latter. Native IsForbidden remains a mandatory positive receipt.
local function optionalReceipt(frame,key,expected)
    local fn,known=ordinaryField(frame,key)
    return known and (fn==nil or type(fn)=="function" and read(fn,frame)==expected)
end
local function accessible(frame)
    return method(frame, "IsForbidden") == false
        and optionalReceipt(frame,"CanBeAccessedInContext",true)
end

local function visible(frame)
    return optionalReceipt(frame,"IsVisible",true)
end

local function readable(frame)
    return accessible(frame) and visible(frame)
end

local function anchorable(frame)
    return readable(frame) and optionalReceipt(frame,"IsAnchoringRestricted",false)
end

local function activePlaterFrame(plate)
    local frame = field(plate, "unitFramePlater")
    if not frame or field(plate, "unitFrame") ~= frame then return end
    local loaded = field(C_AddOns, "IsAddOnLoaded") or IsAddOnLoaded
    if read(loaded, "Plater") == true then return frame end
end

local function platerStockParts(plate, custom, unit)
    -- Plater v664 can leave its custom actor allocated while deliberately
    -- showing the Blizzard bar. Require its own visible anchor to identify
    -- that exact live stock bar; a hidden/pending custom alone is not proof.
    if not accessible(custom) or field(custom, "PlateFrame") ~= plate
        or field(custom, "PlaterOnScreen") ~= false
        or method(custom, "IsShown") ~= false then return end
    local stock = field(plate, "UnitFrame")
    if not readable(stock) or method(stock, "GetParent") ~= plate
        or field(stock, "unit") ~= unit then return end
    local bars = field(stock, "HealthBarsContainer")
    local hp = field(bars, "healthBar")
    if not readable(bars) or method(bars, "GetParent") ~= stock
        or not anchorable(hp) or field(stock, "healthBar") ~= hp
        or method(hp, "IsVisible") ~= true or method(hp, "GetParent") ~= bars then return end
    return hp, field(plate, "PlaterAnchorFrame")
end

local function platerStockBar(plate, custom, unit)
    local hp, witness = platerStockParts(plate, custom, unit)
    if hp and readable(witness) and method(witness, "IsVisible") == true
        and method(witness, "GetParent") == hp then return hp end
end

local function plateLayout(plate, unit)
    local custom = activePlaterFrame(plate)
    if custom then
        local stockBar = platerStockBar(plate, custom, unit)
        if stockBar then return plate, "plater_stock", stockBar end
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
    local outer=anchorable(plate) and plate or nil
    local template=field(plate,"unitFrameTemplate")
    local currentDriver=NamePlateDriverFrame
    local nativeShape=template=="NamePlateUnitFrameTemplate"
        or plain(currentDriver) and currentDriver~=nil and field(plate,"driverFrame")==currentDriver
    local function attached(region,parent)
        if nativeShape then return method(region,"GetParent")==parent end
        return optionalReceipt(region,"GetParent",parent)
    end
    local unitFrame,stockKnown=ordinaryField(plate,"UnitFrame")
    if not stockKnown or not readable(unitFrame) or not attached(unitFrame,plate) then
        return plate,"stock",nil,nil,outer
    end
    local child,childKnown=ordinaryField(unitFrame,"unit")
    if not childKnown or child~=unit and (nativeShape or child~=nil) then return plate,"stock",nil,nil,outer end
    local bars,barsKnown=ordinaryField(unitFrame,"HealthBarsContainer")
    if not barsKnown or bars~=nil and (not readable(bars) or not attached(bars,unitFrame)) then
        return plate,"stock",nil,nil,outer
    end
    local hp,hpKnown
    if bars then
        hp,hpKnown=ordinaryField(bars,"healthBar")
    else
        hp,hpKnown=ordinaryField(unitFrame,"healthBar")
        if hpKnown and hp==nil then hp,hpKnown=ordinaryField(unitFrame,"HealthBar") end
    end
    return plate,"stock",hpKnown and anchorable(hp) and attached(hp,bars or unitFrame) and hp or nil,
        anchorable(bars) and bars or nil,outer
end

local function labelWrite(label, setter, ...)
    local fn = field(label, setter)
    if type(fn) ~= "function" then return false end
    local ok,result=pcall(fn,label,...)
    return ok and plain(result) and result~=false
end

-- Only ordinary public text can be read back. Opaque current native
-- threat percentages are sent directly to the supported formatting sink
-- and never read or compared as numbers/text.
local function publicTextMatches(label,expected)
    local ok,getter=pcall(function()return label.GetText end)
    if not ok or not plain(getter) then return false end
    if getter==nil then return true end -- genuinely older ordinary surface
    if type(getter)~="function" then return false end
    local readOK,value=pcall(getter,label)
    return readOK and plain(value) and type(value)=="string" and value==expected
end
local function writePublicText(label,value)
    return labelWrite(label,"SetText",value) and publicTextMatches(label,value)
end
local function pointMatches(layout,point,relative,relativePoint,x,y)
    local ok,getter=pcall(function()return layout.GetPoint end)
    if not ok or not plain(getter) then return false end
    if getter==nil then return true end
    if type(getter)~="function" then return false end
    local readOK,a,b,c,dx,dy=pcall(getter,layout,1)
    return readOK and plain(a) and plain(b) and plain(c) and plain(dx) and plain(dy)
        and a==point and rawequal(b,relative) and c==relativePoint
        and type(dx)=="number" and type(dy)=="number" and math.abs(dx-x)<.001 and math.abs(dy-y)<.001
end
local function showLabel(label)
    if method(label,"IsShown")==true then return true end
    if not labelWrite(label,"Show") then return false end
    local ok,getter=pcall(function()return label.IsShown end)
    if not ok or not plain(getter) then return false end
    return getter==nil or type(getter)=="function" and read(getter,label)==true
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

local function percent(unit, plainOnly)
    local valid, reason = eligible(unit)
    if not valid then return nil, reason end
    local fn = UnitDetailedThreatSituation
    if not plain(fn) or type(fn) ~= "function" then return nil, "threat_api_missing" end
    local ok, _, _, scaled = pcall(fn, "player", unit)
    if not ok then return nil, "threat_api_refused" end
    -- The native scaled value is authoritative before, during, and after
    -- holding aggro. The accompanying state fields never gate the number.
    if not plain(scaled) then
        if plainOnly then return nil, "untyped_percentage" end
        -- Send the opaque scaled number only to the native text sink.
        return "native", scaled
    end
    if scaled == nil then return nil, "no_native_entry" end
    if type(scaled) ~= "number" or scaled ~= scaled or scaled < 0 or scaled == math.huge then
        return nil, "invalid_percentage"
    end
    return "plain", math.floor(scaled + 0.5)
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
    if holder and (not labelWrite(label,"SetPoint","RIGHT",holder,"RIGHT",0,0)
        or not pointMatches(label,"RIGHT",holder,"RIGHT",0,0)) then return end
    local widget = {label = label, holder = holder, preview = isPreview == true}
    if not isPreview then widgets[parent] = widget end
    return widget
end

local function dock(widget, anchor, plate)
    local layout = widget.holder or widget.label
    local y=widget.preview and 16 or 0
    if widget.anchor==anchor and pointMatches(layout,"RIGHT",anchor,"LEFT",-5,y) then return true end
    widget.anchor=nil
    if not labelWrite(layout,"ClearAllPoints")
        or not labelWrite(layout,"SetPoint","RIGHT",anchor,"LEFT",-5,y)
        or not pointMatches(layout,"RIGHT",anchor,"LEFT",-5,y) then return false end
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

local function forgetLateLayout(unit)
    waitingLateLayout[unit] = nil
    if activeLateLayout then activeLateLayout[unit] = nil end
end

local function retireLateNativeOwner(unit)
    lateNative[unit],pendingLayout[unit],tracked[unit]=nil,nil,nil
    forgetLateLayout(unit)
    hide(unit)
end

local function update(unit, plainOnly)
    if not active or not token(unit) or not tracked[unit] then return "untracked" end
    local plate = plateFor(unit)
    if not plate then hide(unit); return "plate_missing" end
    if not accessible(plate) then hide(unit); return "plate_inaccessible" end
    local actual,binding = boundUnit(plate)
    local late = lateNative[unit]
    if late then
        if read(UnitGUID, unit) ~= late.guid or late.bound and late.bound ~= plate
            or late.observed and late.observed~=plate then
            retireLateNativeOwner(unit);return "plate_recycled"
        end
        -- A recovered native allocation must positively belong to this
        -- exact unit; an undocumented or pooled old binding is not enough.
        if actual and actual~=unit or binding=="conflict" then
            retireLateNativeOwner(unit);return "plate_recycled"
        end
        if actual ~= unit then hide(unit); return "plate_pending_binding" end
    end
    if actual and actual~=unit or binding=="conflict" then hide(unit);return "plate_recycled" end
    if binding=="unknown" then hide(unit);return "plate_pending_binding" end
    local parent, source, hp, bars, outer = plateLayout(plate, unit)
    if not parent then hide(unit); return source end
    forgetLateLayout(unit)
    lateNative[unit] = nil
    if not hp and not bars and not outer then hide(unit); return "no_writable_anchor", source end
    local mode, value = percent(unit, plainOnly)
    if not mode then hide(unit); return value, source end
    local widget = widgets[parent] or makeWidget(parent, false, source ~= "stock")
    if not widget then hide(unit); return "widget_unavailable", source end
    if not layout(widget, parent, hp, bars, outer) then hide(unit); return "anchor_refused", source end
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
        if not labelWrite(label, "SetFormattedText", "%.0f%%", value) then
            hide(unit); return "format_refused", source
        end
    else
        widget.native = nil
        if value ~= widget.value or not publicTextMatches(label,value.."%") then
            if not writePublicText(label,value.."%") then hide(unit); return "text_refused", source end
            widget.value = value
            if value >= 90 then
                method(label, "SetTextColor", 1, 0.73, 0.34)
            else
                method(label, "SetTextColor", 1, 0.96, 0.88)
            end
        end
    end
    if widget.holder and not showLabel(widget.holder) or not showLabel(label) then
        hide(unit); return "show_refused", source
    end
    return mode == "native" and "submitted_native" or "submitted", source
end

local function collectLateStock(unit, plate)
    if not accessible(plate) or boundUnit(plate) ~= unit or not eligible(unit) then return end
    local custom = activePlaterFrame(plate)
    if not custom then return end
    local hp, witness = platerStockParts(plate, custom, unit)
    if not hp or not accessible(witness) then return end
    local shown = method(witness, "IsShown")
    local owner = method(witness, "GetParent")
    if owner ~= plate and (not UIParent or owner ~= UIParent) then return end
    local hiddenPlater, plainRecovery
    if shown ~= true then
        -- v664 can reuse a names-only witness without showing it on removal.
        -- Allow that same detached object into the existing one-shot check.
        -- The client still has to show and dock it to this exact stock bar.
        if shown ~= false or not UIParent or owner ~= UIParent then return end
        local renderer = Plater
        local version = field(renderer, "versionString")
        if version ~= "Plater-v664-Forever" then return end
        local ok, version, build = pcall(GetBuildInfo)
        if not ok or not plain(build) then return end
        if build ~= "71346" then
            if build ~= "71542" or not plain(version) or version ~= "1.60.1" then return end
            -- Only this recovery needs the ordinary readable percentage.
            -- Keep all existing native-sink paths unchanged.
            plainRecovery = true
        end
        hiddenPlater = renderer
    end
    waitingLateLayout[unit] = {plate = plate, custom = custom, bar = hp, witness = witness,
        hiddenPlater = hiddenPlater, plainRecovery = plainRecovery}
end

local function scheduleLateStock(after)
    if activeLateLayout or not next(waitingLateLayout) then return end
    local batch = waitingLateLayout
    activeLateLayout, waitingLateLayout = batch, {}
    -- Plater v664's deliberate stock branch docks its visible witness after
    -- 0.10s. A coalesced pass 0.12s later can verify that exact binding
    -- instead of waiting indefinitely for another native threat event.
    local accepted,premature
    local ok,result=pcall(after, .12, function()
        if accepted==nil then premature=true;return end
        if not accepted or activeLateLayout ~= batch then return end
        activeLateLayout = nil
        if not active then return end
        for unit, expected in pairs(batch) do
            local plate = expected.plate
            if tracked[unit] and plateFor(unit) == plate and accessible(plate)
                and boundUnit(plate) == unit and activePlaterFrame(plate) == expected.custom
                and field(plate, "PlaterAnchorFrame") == expected.witness
                and (not expected.hiddenPlater or plain(Plater) and rawequal(Plater, expected.hiddenPlater)
                    and field(Plater, "versionString") == "Plater-v664-Forever")
                and platerStockBar(plate, expected.custom, unit) == expected.bar then
                update(unit, expected.plainRecovery)
            end
        end
        scheduleLateStock(after)
    end)
    accepted=ok and not premature and plain(result) and result~=false
    if not accepted and activeLateLayout==batch then
        activeLateLayout=nil
        -- Preserve only the still-pending original exact records. A later
        -- native layout event can retry; an obsolete rejected callback cannot.
        for unit,expected in pairs(batch)do
            if not waitingLateLayout[unit] then waitingLateLayout[unit]=expected end
        end
    end
end

-- A native ADD event can precede frame allocation, including when a
-- crowded encounter creates enemies at once. Recover only the original
-- public enemy GUID with its exact readable native binding, on one bounded
-- shared timer. No native threat value or Plater art is fabricated.
local function nativeTime()
    local now=read(GetTime)
    if type(now)=="number" and now>=0 and now<math.huge then return now end
end
local function scheduleLateNative()
    if lateNativeTimer or not next(lateNative) then return end
    local after=field(C_Timer,"After")
    if type(after)~="function" then lateNative,lateNativeQueue={},{};return end
    local receipt={}
    lateNativeTimer=receipt
    local accepted,premature
    local ok,result=pcall(after,.25,function()
        if accepted==nil then premature=true;return end
        if not accepted or lateNativeTimer~=receipt then return end
        lateNativeTimer=nil
        if not active then return end
        local now=nativeTime()
        local batch,limit=lateNativeQueue,64
        lateNativeQueue={}
        -- Bound native work and holder allocs in each frame. Untouched
        -- entries go first on the next shared pass, so none starve.
        for i=limit+1,#batch do
            local e=batch[i]
            if lateNative[e.unit]==e then lateNativeQueue[#lateNativeQueue+1]=e end
        end
        for i=1,math.min(#batch,limit) do
            local expected=batch[i]
            local unit=expected.unit
            if lateNative[unit]~=expected then
                -- Removed/replaced while this batch was queued.
            elseif read(UnitGUID,unit)~=expected.guid then
                retireLateNativeOwner(unit)
            elseif not now or now>expected.expires or not tracked[unit] or not eligible(unit) then
                lateNative[unit],pendingLayout[unit]=nil,nil
                forgetLateLayout(unit)
            else
                local plate=plateFor(unit)
                if expected.bound and expected.bound~=plate or expected.observed and expected.observed~=plate then
                    retireLateNativeOwner(unit)
                elseif plate and not accessible(plate) then
                    -- Never retry an inaccessible native object.
                    lateNative[unit],pendingLayout[unit]=nil,nil
                    forgetLateLayout(unit)
                elseif plate and (not expected.bound or expected.bindingWait) and visible(plate) then
                    local exact,binding=boundUnit(plate)
                    if exact and exact~=unit or binding=="conflict" then
                        retireLateNativeOwner(unit)
                    elseif exact==unit then
                        expected.bound=plate;expected.bindingWait=nil
                        -- Run the exact stock/Plater ADD layout; only a
                        -- newly cold binding can rearm this same receipt.
                        updateInitialLayout(unit,plate)
                    end
                end
            end
            if lateNative[unit]==expected then lateNativeQueue[#lateNativeQueue+1]=expected end
        end
        scheduleLateNative()
    end)
    accepted=ok and not premature and plain(result) and result~=false
    if not accepted and lateNativeTimer==receipt then
        lateNativeTimer=nil
        local queue={}
        for _,entry in ipairs(lateNativeQueue)do
            if lateNative[entry.unit]==entry then queue[#queue+1]=entry end
        end
        lateNativeQueue=queue
    end
end
local function queueLateNative(unit,observed)
    local now,guid=nativeTime(),read(UnitGUID,unit)
    if not (now and type(guid)=="string" and #guid<=128
        and (guid:match("^Creature%-") or guid:match("^Vehicle%-") or guid:match("^Pet%-"))
        and eligible(unit)) then return end
    local old=lateNative[unit]
    if old and old.guid==guid and (not observed or not old.observed or old.observed==observed) then
        old.observed=old.observed or observed
        if observed then old.bindingWait=true end
        scheduleLateNative() -- only a current native ADD can retry the refused receipt
        return -- never renew an existing deadline
    end
    local entry={unit=unit,guid=guid,observed=observed,bindingWait=observed~=nil,expires=now+6}
    lateNative[unit]=entry;lateNativeQueue[#lateNativeQueue+1]=entry
    scheduleLateNative()
end

updateInitialLayout=function(unit, plate)
    forgetLateLayout(unit)
    pendingLayout[unit] = nil
    local result = update(unit)
    if result=="plate_missing" or result=="plate_pending_binding" then
        queueLateNative(unit,result=="plate_pending_binding" and plate or nil);return
    end
    if result ~= "plater_pending" or not eligible(unit) then return end
    local after = field(C_Timer, "After")
    if type(after) ~= "function" then return end
    -- Plater can finish its own ADD handler later in the same dispatch.
    -- Recheck exact still-visible bindings once after it, never poll.
    pendingLayout[unit] = plate
    if layoutScheduled then return end
    local receipt,accepted,premature={},nil,nil
    layoutScheduled = receipt
    local ok,result=pcall(after, 0, function()
        if accepted==nil then premature=true;return end
        if not accepted or layoutScheduled~=receipt then return end
        local batch = pendingLayout
        pendingLayout, layoutScheduled = {}, false
        if not active then return end
        for nameplate, expected in pairs(batch) do
            if tracked[nameplate] and plateFor(nameplate) == expected
                and update(nameplate) == "plater_pending" then
                collectLateStock(nameplate, expected)
            end
        end
        scheduleLateStock(after)
    end)
    accepted=ok and not premature and plain(result) and result~=false
    if not accepted and layoutScheduled==receipt then layoutScheduled=nil end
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

local function clearDockRefusals(widget)
    widget.refusedHP, widget.refusedBars, widget.refusedOuter = nil, nil, nil
end

local function resetDocks(widget)
    if widget then
        widget.anchor = nil
        clearDockRefusals(widget)
    end
end

local function clearPreview()
    if not preview then return end
    method(preview.widget.label, "Hide")
    method(preview.widget.holder, "Hide")
    if previewPending==preview then previewPending=nil end
    preview = nil
end

local function clear()
    clearPreview()
    for unit in pairs(drawn) do hide(unit) end
    for _, widget in pairs(widgets) do resetDocks(widget) end
    tracked, pendingLayout, waitingLateLayout = {}, {}, {}
    lateNative,lateNativeQueue,lateNativeTimer={},{},nil
    layoutScheduled,activeLateLayout=nil,nil
end

local function seedVisible()
    local listing = read(C_NamePlate and C_NamePlate.GetNamePlates)
    local fallback = type(listing) ~= "table"
    if not fallback then
        for _, plate in ipairs(listing) do
            local unit,binding = boundUnit(plate)
            if token(unit) and plateFor(unit)==plate then tracked[unit]=true
            elseif binding=="legacy-missing" then fallback=true end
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
    for unit in pairs(tracked) do updateInitialLayout(unit, plateFor(unit)) end
end

-- The corpse display may obtain ordinary positive death evidence on its
-- existing bounded delayed-health recovery after the last threat event.
-- Retire only the already-drawn exact addon label, never native artwork.
function AT.HideEnemyThreatForCorpse(unit,plate,guid)
    if not active or not token(unit) or not drawn[unit] or plateFor(unit)~=plate
        or not readable(plate) or boundUnit(plate)~=unit
        or type(guid)~="string" or read(UnitGUID,unit)~=guid
        or read(UnitIsDeadOrGhost,unit)~=true then return end
    hide(unit)
end

local function healthDeath(unit)
    if token(unit) then
        -- Health traffic for live/undrawn units never requests a threat
        -- percentage or allocates a widget.
        if drawn[unit] and read(UnitIsDeadOrGhost,unit)==true then hide(unit) end
    elseif plain(unit) and (unit=="target" or unit=="mouseover" or unit=="softinteract")
        and read(UnitIsDeadOrGhost,unit)==true then
        local p=plateFor(unit)
        local exact=boundUnit(p)
        if token(exact) and drawn[exact] and readable(p) and plateFor(exact)==p
            and read(UnitIsUnit,unit,exact)==true and read(UnitIsDeadOrGhost,exact)==true then hide(exact) end
    end
end

local function process(_, event, unit)
    if not active then return end
    if event == "NAME_PLATE_UNIT_ADDED" then
        if token(unit) then
            hide(unit)
            local plate = plateFor(unit)
            local previous=lateNative[unit]
            if previous and (read(UnitGUID,unit)~=previous.guid or previous.bound and previous.bound~=plate
                or previous.observed and previous.observed~=plate) then
                -- Only a real native ADD may establish a new owner after
                -- the discarded late ticket. Preserve same-GUID deadline.
                retireLateNativeOwner(unit)
            end
            if preview and preview.plate == plate and preview.unit ~= unit then clearPreview() end
            resetDocks(widgets[plate])
            resetDocks(widgets[activePlaterFrame(plate)])
            tracked[unit] = true
            updateInitialLayout(unit, plate)
        end
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if token(unit) then
            hide(unit)
            tracked[unit], pendingLayout[unit], lateNative[unit] = nil, nil, nil
            forgetLateLayout(unit)
            if preview and preview.unit == unit then clearPreview() end
        end
    elseif event == "PLAYER_LEAVING_WORLD" then
        clear()
    elseif event == "PLAYER_ENTERING_WORLD" then
        clear(); seedVisible()
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        -- A pending placement can become writable at a real combat boundary.
        -- Preserve successful docks and never retry on each unit update.
        for _, widget in pairs(widgets) do
            if not widget.anchor then clearDockRefusals(widget) end
        end
        updateTracked()
    elseif event == "UNIT_HEALTH" then
        healthDeath(unit)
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
    plate_pending_binding = "WoW has not exposed a current enemy nameplate binding.",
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
    no_native_entry = "WoW did not supply your threat percentage for this enemy; the label stays blank.",
    invalid_percentage = "WoW did not report a valid percentage.",
    format_refused = "WoW rejected the native percentage text.",
    text_refused = "The nameplate declined the text update.",
    show_refused = "The nameplate declined the display update.",
    submitted = "Number submitted on the selected enemy nameplate.",
    submitted_native = "WoW supplied a display-only percentage. NQT sent it directly to the nameplate.",
}

local previewWidgets = setmetatable({}, {__mode = "k"})
local function previewPlate(unit, plate)
    if previewPending then return false, "busy" end
    if not field(C_Timer, "After") or not accessible(plate) or not eligible(unit) then return false end
    local actual,binding=boundUnit(plate)
    if binding=="unknown" or binding=="conflict" or token(actual) and actual~=unit then return false end
    clearPreview()
    local parent, source, hp, bars, outer = plateLayout(plate, unit)
    if not parent or not hp and not bars and not outer then return false end
    local widget = previewWidgets[parent] or makeWidget(parent, true, source ~= "stock")
    if not widget then return false end
    previewWidgets[parent] = widget
    resetDocks(widget)
    if not layout(widget, parent, hp, bars, outer)
        or not writePublicText(widget.label,"THREAT TEST") then return false end
    if widget.holder and not showLabel(widget.holder) then return false end
    if not showLabel(widget.label) then method(widget.holder,"Hide");return false end
    local record={unit=unit,plate=plate,widget=widget}
    preview,previewPending=record,record
    local accepted,premature,consumed
    local ok,result=pcall(C_Timer.After,4,function()
        if accepted==nil then premature=true;return end
        if not accepted or consumed or previewPending~=record then return end
        consumed=true;previewPending=nil
        if preview==record then clearPreview() end
    end)
    accepted=ok and plain(result) and result~=false and not premature
    if not accepted then
        if previewPending==record then previewPending=nil end
        if preview==record then clearPreview() end
        return false
    end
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
            local unit,binding=boundUnit(plate)
            local custom=activePlaterFrame(plate)
            if binding=="legacy-missing" and not token(unit) and field(custom,"PlateFrame")==plate then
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
        .. (source == "plater" and " Display: Plater."
            or source == "plater_stock" and " Display: Blizzard bar (Plater active)." or "")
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
