local _, AT = ...
local math_min, math_max, math_floor = math.min, math.max, math.floor

local function number(v)
    if issecretvalue and issecretvalue(v) then return nil end
    if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then return v end
end

local function percent(value, maximum)
    value, maximum = number(value), number(maximum)
    if not value or not maximum or maximum <= 0 then return nil end
    if value <= 0 then return 0 end
    if value >= maximum then return 100 end
    return math_min(99, math_floor(value / maximum * 100 + 0.5))
end

local watchVisibility
local function findXPBar(bar, identified)
    if not bar or (not identified and not bar.isExpBar) or not bar.IsVisible then return end
    watchVisibility(bar)
    if not bar:IsVisible() then return end
    local layer = bar.OverlayFrame or bar
    local native = layer.Text or bar.TextString
    if not native and bar == MainMenuExpBar then native = MainMenuExpBarText end
    if not native and bar.StatusBar then native = bar.StatusBar.TextString end
    if native and native.GetAlpha and native.SetAlpha and layer.CreateFontString then
        return bar, layer, native
    end
end

local managerBarKeys = {"bars", "barFrames"}
local function xpTarget(manager)
    if manager then
        local enum = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
        local index = enum and enum.Experience
        for _, container in ipairs(manager.barContainers or {}) do
            local shown = container.GetShownBar and container:GetShownBar()
            local a,b,c = findXPBar(shown)
            if a then return a,b,c end
            if index and container.bars then
                a,b,c = findXPBar(container.bars[index],true)
                if a then return a,b,c end
            end
        end
        for _, key in ipairs(managerBarKeys) do
            local bars = manager[key]
            if bars then
                if index then
                    local a,b,c = findXPBar(bars[index],true)
                    if a then return a,b,c end
                end
                for _, bar in pairs(bars) do
                    local a,b,c = findXPBar(bar)
                    if a then return a,b,c end
                end
            end
        end
        if manager.GetChildren then
            local children = {manager:GetChildren()}
            for _, frame in ipairs(children) do
                local a,b,c = findXPBar(frame)
                if a then return a,b,c end
                if frame.GetChildren then
                    for _, bar in ipairs({frame:GetChildren()}) do
                        a,b,c = findXPBar(bar)
                        if a then return a,b,c end
                    end
                end
            end
        end
    end
    local a,b,c = findXPBar(MainMenuExpBar,true)
    if a then return a,b,c end
    return findXPBar(ExpBar,true)
end

local labels = setmetatable({}, {__mode="k"})
local anchors = setmetatable({}, {__mode="k"})
local paint = setmetatable({}, {__mode="k"})
local editedNative, originalAlpha, shownLabel
local pending, layoutPending
-- Blizzard's 71619 layout handler calls UpdateSystems through a secure
-- range. Never rebuild or reanchor our native presentation in that stack.
local function queueLayoutRefresh()
    if layoutPending or not (C_Timer and C_Timer.After) then return end
    if not editedNative and not (AT.db and AT.db.enabled~=false and AT.db.playerXPPercent) then return end
    layoutPending=true
    C_Timer.After(.1,function()
        layoutPending=nil
        AT.RefreshPlayerXPBar()
    end)
end
local function queueRefresh()
    if pending or layoutPending or not AT.db or not AT.db.playerXPPercent or AT.db.enabled == false then return end
    if not C_Timer or not C_Timer.After then return end
    local ticket={}
    pending=ticket
    C_Timer.After(0, function()
        if pending~=ticket then return end
        pending=nil
        AT.RefreshPlayerXPBar()
    end)
end

local visibilityHooks = setmetatable({}, {__mode="k"})
watchVisibility=function(bar)
    if visibilityHooks[bar] or not bar.HookScript then return end
    visibilityHooks[bar]=true
    bar:HookScript("OnShow",queueRefresh)
    bar:HookScript("OnHide",queueRefresh)
end

local methodHooks = setmetatable({}, {__mode="k"})
local function after(owner,method)
    if not hooksecurefunc or not owner or type(owner[method])~="function" then return end
    local hooked=methodHooks[owner]
    if not hooked then hooked={}; methodHooks[owner]=hooked end
    if not hooked[method] then
        hooksecurefunc(owner,method,queueRefresh)
        hooked[method]=true
    end
end

local function restore()
    if shownLabel then shownLabel:Hide() end
    if editedNative then
        -- Do not undo a newer alpha owned by another addon.
        if number(editedNative:GetAlpha()) == 0 then editedNative:SetAlpha(originalAlpha) end
    end
    editedNative, originalAlpha, shownLabel = nil, nil, nil
end

local liveEvents = {"PLAYER_ENTERING_WORLD","PLAYER_XP_UPDATE","PLAYER_LEVEL_UP",
    "PLAYER_MAX_LEVEL_UPDATE","QUEST_TURNED_IN","EDIT_MODE_LAYOUTS_UPDATED","CVAR_UPDATE","ADDON_LOADED"}
local events, listening
local function watchEvents(wanted)
    if wanted == (listening ~= nil) then return end
    if wanted then
        listening = {}
        for _, event in ipairs(liveEvents) do
            local ok, registered = pcall(events.RegisterEvent,events,event)
            if ok and registered ~= false then listening[#listening+1] = event end
        end
    else
        local previous = listening
        listening = nil
        for _, event in ipairs(previous) do events:UnregisterEvent(event) end
    end
end

function AT.RefreshPlayerXPBar()
    local db = AT.db
    local wanted = not not (db and db.enabled ~= false and db.playerXPPercent)
    watchEvents(wanted)
    if layoutPending then return end
    local edit=EditModeManagerFrame
    if edit and type(edit.IsEditModeActive)=="function" then
        local ok,active=pcall(edit.IsEditModeActive,edit)
        if not ok or issecretvalue and issecretvalue(active) then return end
        if active==true then restore();return end
    end
    if not wanted or not UnitXP or not UnitXPMax then
        pending=nil
        restore()
        return
    end
    local manager = StatusTrackingBarManager
    after(manager,"UpdateBarsShown")
    -- The manager starts a fade. The new bar can appear long after the
    -- manager hook and the XP event, with no second notification.
    for _, container in ipairs(manager and manager.barContainers or {}) do
        after(container,"ApplyPendingBarToShow")
    end
    local bar, layer, native = xpTarget(manager)
    -- Keep the native visibility hooks armed, but don't sample XP until
    -- there is a current XP text region to render.
    if not bar then restore();return end
    local shownPercent = percent(UnitXP("player"), UnitXPMax("player"))
    if not shownPercent then restore();return end
    local label = labels[layer]
    if not label then
        label = layer:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall",7)
        label:Hide()
        labels[layer] = label
    end
    if anchors[label]~=native then
        if anchors[label] then label:ClearAllPoints() end
        label:SetPoint("CENTER",native,"CENTER",0,0)
        anchors[label]=native
    end
    local size = math_max(8,math_min(28,math_floor((number(db.playerXPPercentSize) or 12)+0.5)))
    local font = native.GetFont and native:GetFont() or STANDARD_TEXT_FONT
    if issecretvalue and issecretvalue(font) or type(font)~="string" or font=="" then
        restore();return
    end
    local state=paint[label]
    if not state then state={};paint[label]=state end
    if state.font~=font or state.size~=size then
        if label:SetFont(font,size,"OUTLINE")==false then restore();return end
        state.font,state.size=font,size
    end
    local nativeAlpha=number(native:GetAlpha())
    if nativeAlpha==nil then restore();return end
    if editedNative~=native then
        restore()
        editedNative,originalAlpha=native,nativeAlpha
    elseif nativeAlpha~=0 then originalAlpha=nativeAlpha end
    -- Stock can replace the overlay layer while keeping the same text
    -- region. Retire our old label without releasing that region's lease.
    if shownLabel and shownLabel~=label then shownLabel:Hide() end
    if state.percent~=shownPercent then
        label:SetText(shownPercent .. "%")
        state.percent=shownPercent
    end
    if nativeAlpha~=0 then native:SetAlpha(0) end
    if shownLabel~=label or not label.IsShown or not label:IsShown() then label:Show() end
    shownLabel=label
end

events=CreateFrame("Frame")
-- Bootstrap saved enabled settings independently of the Options window.
pcall(events.RegisterEvent,events,"PLAYER_LOGIN")
events:SetScript("OnEvent", function(_,event,arg)
    if event == "PLAYER_LOGIN" then events:UnregisterEvent(event) end
    if event == "PLAYER_XP_UPDATE" and arg and arg ~= "player" then return end
    if event == "CVAR_UPDATE" and type(arg)=="string" and arg:lower()~="xpbartext" then return end
    if event == "ADDON_LOADED" and arg ~= "Blizzard_ActionBar" and arg ~= "Blizzard_StatusTrackingBar" then return end
    if event == "EDIT_MODE_LAYOUTS_UPDATED" then queueLayoutRefresh();return end
    AT.RefreshPlayerXPBar()
    queueRefresh()
end)

-- Observe the native lifecycle without registering a custom system, changing
-- saved layouts, touching Questie, or calling protected Edit Mode methods.
if EventRegistry and type(EventRegistry.RegisterCallback)=="function" then
    pcall(EventRegistry.RegisterCallback,EventRegistry,"EditMode.Enter",queueLayoutRefresh,events)
    pcall(EventRegistry.RegisterCallback,EventRegistry,"EditMode.Exit",queueLayoutRefresh,events)
end
