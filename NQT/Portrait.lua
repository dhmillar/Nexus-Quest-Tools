local _, AT = ...
local buttonGroups = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button",
    "MultiBar6Button", "MultiBar7Button",
}
local portraits, scheduled = {}, nil
local watcher,observing,syncLifecycle
local fireCat = "Interface\\AddOns\\NQT\\MinimapAT.tga"
local questionMark = "interface\\icons\\inv_misc_questionmark"

local function isQuestionMark(value)
    if issecretvalue and issecretvalue(value) then return false end
    if value == 134400 then return true end
    return type(value) == "string" and value:lower():gsub("/","\\"):gsub("%.blp$",""):gsub("%.tga$","")==questionMark
end

local function needsFireCat(button, icon)
    if icon.GetTexture then
        local ok, value = pcall(icon.GetTexture, icon)
        if ok and (not issecretvalue or not issecretvalue(value)) and value~=nil then
            return isQuestionMark(value)
        end
    end
    if GetActionTexture then
        local ok, value = pcall(GetActionTexture, button.action)
        return ok and isQuestionMark(value)
    end
    return false
end

local function ordinary(value)
    return not issecretvalue or not issecretvalue(value)
end

local function matchingTarget(name)
    if not (name and UnitName and UnitCanAttack and UnitIsPlayer) then return false end
    local ok, matches = pcall(function()
        local current = UnitName("target")
        local hostile = UnitCanAttack("player", "target")
        local player = UnitIsPlayer("target")
        return ordinary(current) and ordinary(hostile) and ordinary(player) and
            current == name and hostile and not player
    end)
    return ok and matches
end

local function slotHasOurMacro(button)
    local slot = button.action
    if not ordinary(slot) or type(slot) ~= "number" or slot < 1 then return false end
    local actionType, id = GetActionInfo(slot)
    return ordinary(actionType) and ordinary(id) and actionType == "macro" and type(id) == "number"
        and AT.IsOwnTargetMacro(id)
end

local function hideAll()
    for _, portrait in pairs(portraits) do
        -- SetAlpha on an existing visual texture is not a protected frame mutation.
        portrait.texture:SetAlpha(0)
    end
end

local function enabled()
    return AT.db and AT.db.enabled~=false
end

function AT.RefreshPortrait()
    if syncLifecycle then syncLifecycle() end
    if not enabled() then hideAll();return end
    if InCombatLockdown() then return end
    if not (GetActionInfo and AT.IsOwnTargetMacro) then return end
    local name = AT.GetTargetName()
    local takePortrait = SetPortraitTexture and matchingTarget(name)
    local displayID = name and SetPortraitTextureFromCreatureDisplayID and AT.GetQuestMobDisplayID
        and AT.GetQuestMobDisplayID(name)
    if not ordinary(displayID) or type(displayID)~="number" or displayID<=0 or displayID%1~=0 then displayID=nil end
    for _, prefix in ipairs(buttonGroups) do
        for index = 1, 12 do
            local button = _G[prefix .. index]
            if button then
                local portrait = portraits[button]
                if slotHasOurMacro(button) then
                    local icon = button.icon or button.Icon
                    local fallback = icon and needsFireCat(button, icon)
                    if not portrait and icon and (takePortrait or displayID or fallback) then
                        local texture = button:CreateTexture(nil, "ARTWORK", nil, 7)
                        texture:SetAllPoints(icon)
                        texture:SetAlpha(0)
                        portrait = { texture=texture }
                        portraits[button] = portrait
                    end
                    if portrait then
                        if portrait.name and portrait.name ~= name then
                            portrait.name,portrait.fireCat = nil,false
                            portrait.texture:SetTexture(nil)
                        end
                        if takePortrait then
                            local ok = pcall(SetPortraitTexture, portrait.texture, "target", true)
                            if ok then portrait.name,portrait.fireCat = name,false end
                        end
                        -- A verified creature display needs no live unit.
                        if displayID and not portrait.name then
                            portrait.texture:SetTexture(nil)
                            portrait.fireCat=false
                            local ok,result=pcall(SetPortraitTextureFromCreatureDisplayID,portrait.texture,displayID)
                            if ok and result~=false then portrait.name=name end
                        end
                        if not portrait.name then
                            if fallback and not portrait.fireCat then
                                portrait.texture:SetTexture(fireCat)
                            elseif not fallback and portrait.fireCat then
                                portrait.texture:SetTexture(nil)
                            end
                            portrait.fireCat = fallback and true or false
                        end
                        portrait.texture:SetAlpha((portrait.name or portrait.fireCat) and 1 or 0)
                    end
                elseif portrait then
                    if portrait.name or portrait.fireCat then
                        portrait.name,portrait.fireCat = nil,false
                        portrait.texture:SetTexture(nil)
                    end
                    portrait.texture:SetAlpha(0)
                end
            end
        end
    end
end

local function cancelPending()
    local job=scheduled
    scheduled=nil
    if job and job.timer and job.timer.Cancel then pcall(job.timer.Cancel,job.timer) end
end
local function queue()
    if not enabled() or InCombatLockdown() or scheduled then return end
    local job={}
    scheduled=job
    local function run()
        if scheduled~=job then return end
        scheduled=nil
        if enabled() then AT.RefreshPortrait() end
    end
    if C_Timer and C_Timer.NewTimer then job.timer=C_Timer.NewTimer(0,run)
    elseif C_Timer and C_Timer.After then C_Timer.After(0,run)
    else run() end
end

local barChanges = {
    ACTIONBAR_SLOT_CHANGED=true, ACTIONBAR_PAGE_CHANGED=true, UPDATE_BONUS_ACTIONBAR=true,
    UPDATE_MACROS=true, UPDATE_SHAPESHIFT_FORM=true, UPDATE_OVERRIDE_ACTIONBAR=true,
    UPDATE_VEHICLE_ACTIONBAR=true, UPDATE_POSSESS_BAR=true,
}
local events={
    "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "UNIT_PORTRAIT_UPDATE", "UNIT_MODEL_CHANGED",
    "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_MACROS",
    "UPDATE_SHAPESHIFT_FORM", "UPDATE_OVERRIDE_ACTIONBAR", "UPDATE_VEHICLE_ACTIONBAR", "UPDATE_POSSESS_BAR",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
}
syncLifecycle=function()
    if not watcher then return end
    local want=enabled() and true or false
    if observing==want then return end
    observing=want
    for _,event in ipairs(events) do
        pcall(want and watcher.RegisterEvent or watcher.UnregisterEvent,watcher,event)
    end
    if not want then cancelPending() end
end

function AT.InitPortrait()
    if watcher then return end
    watcher=CreateFrame("Frame")
    watcher:SetScript("OnEvent",function(_,event,unit)
        if not enabled() then AT.RefreshPortrait();return end
        if InCombatLockdown() then
            if barChanges[event] then hideAll() end
            return
        end
        if (event=="UNIT_PORTRAIT_UPDATE" or event=="UNIT_MODEL_CHANGED")
            and (not ordinary(unit) or (unit and unit~="target")) then return end
        queue()
    end)
    syncLifecycle()
    queue()
end
