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

local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and ordinary(value) then return value end
end
local function write(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and ordinary(result) and result~=false
end
local function unlocked() return read(InCombatLockdown)==false end
local function matchingTarget(name)
    if type(name)~="string" or name=="" then return false end
    return read(UnitName,"target")==name and read(UnitCanAttack,"player","target")==true
        and read(UnitIsPlayer,"target")==false and read(UnitPlayerControlled,"target")==false
        and read(UnitIsDeadOrGhost,"target")==false
end

local function slotHasOurMacro(button)
    if type(button.IsForbidden)=="function" and read(button.IsForbidden,button)~=false then return false end
    local slot = button.action
    if not ordinary(slot) or type(slot) ~= "number" or slot < 1 or slot%1~=0 then return false end
    local ok,actionType,id=pcall(GetActionInfo,slot)
    return ok and ordinary(actionType) and ordinary(id) and actionType=="macro" and type(id)=="number"
        and read(AT.IsOwnTargetMacro,id)==true
end

local function hideAll()
    for _, portrait in pairs(portraits) do
        -- SetAlpha on an existing visual texture is not a protected frame mutation.
        write(portrait.texture.SetAlpha,portrait.texture,0)
    end
end

local function enabled()
    return AT.db and AT.db.enabled~=false
end

function AT.RefreshPortrait()
    if syncLifecycle then syncLifecycle() end
    if not enabled() then hideAll();return end
    if not unlocked() then return end
    if not (GetActionInfo and AT.IsOwnTargetMacro) then return end
    local name = read(AT.GetTargetName)
    if type(name)~="string" then name=nil end
    local takePortrait = SetPortraitTexture and matchingTarget(name)
    local displayID = name and SetPortraitTextureFromCreatureDisplayID and AT.GetQuestMobDisplayID
        and read(AT.GetQuestMobDisplayID,name)
    if not ordinary(displayID) or type(displayID)~="number" or displayID<=0 or displayID%1~=0 then displayID=nil end
    for _, prefix in ipairs(buttonGroups) do
        for index = 1, 12 do
            local button = _G[prefix .. index]
            if button then
                local portrait = portraits[button]
                if slotHasOurMacro(button) then
                    local icon=read(function()return button.icon or button.Icon end)
                    local fallback = icon and needsFireCat(button, icon)
                    if not portrait and icon and (takePortrait or displayID or fallback) and unlocked() then
                        local texture=read(button.CreateTexture,button,nil,"ARTWORK",nil,7)
                        if texture then
                            write(texture.SetAlpha,texture,0)
                            portrait={texture=texture}
                            portraits[button]=portrait
                        end
                    end
                    if portrait and portrait.icon~=icon and icon and unlocked() then
                        -- Reuse our own region if native icon layout is briefly unavailable.
                        if write(portrait.texture.SetAllPoints,portrait.texture,icon) then portrait.icon=icon end
                    end
                    if portrait and portrait.icon==icon and icon then
                        if portrait.name and portrait.name ~= name then
                            portrait.name,portrait.fireCat = nil,false
                            write(portrait.texture.SetTexture,portrait.texture,nil)
                        end
                        if takePortrait then
                            if write(SetPortraitTexture,portrait.texture,"target",true) then portrait.name,portrait.fireCat=name,false end
                        end
                        -- A verified creature display needs no live unit.
                        if displayID and not portrait.name then
                            write(portrait.texture.SetTexture,portrait.texture,nil)
                            portrait.fireCat=false
                            if write(SetPortraitTextureFromCreatureDisplayID,portrait.texture,displayID) then portrait.name=name end
                        end
                        if not portrait.name then
                            if fallback and not portrait.fireCat then
                                portrait.fireCat=write(portrait.texture.SetTexture,portrait.texture,fireCat)
                            elseif not fallback and portrait.fireCat then
                                write(portrait.texture.SetTexture,portrait.texture,nil)
                                portrait.fireCat=false
                            end
                        end
                        write(portrait.texture.SetAlpha,portrait.texture,(portrait.name or portrait.fireCat) and 1 or 0)
                    elseif portrait then write(portrait.texture.SetAlpha,portrait.texture,0) end
                elseif portrait then
                    if portrait.name or portrait.fireCat then
                        portrait.name,portrait.fireCat = nil,false
                        write(portrait.texture.SetTexture,portrait.texture,nil)
                    end
                    write(portrait.texture.SetAlpha,portrait.texture,0)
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
    if not enabled() or not unlocked() or scheduled then return end
    local job={}
    scheduled=job
    local function run()
        if scheduled~=job then return end
        scheduled=nil
        if enabled() then AT.RefreshPortrait() end
    end
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local ticket={};job.attempt=ticket
        local arming,premature=true,false
        local ok,result=pcall(fn,0,function()
            if arming then premature=true;return end
            if scheduled==job and job.attempt==ticket then run() end
        end)
        arming=false
        if ok and ordinary(result) and result~=false and not premature then
            if not needsCancel then return true end
            local got,cancel=pcall(function()return result and result.Cancel end)
            if got and type(cancel)=="function" then job.timer=result;return true end
        end
        job.attempt=nil
        return false
    end
    if not C_Timer or not C_Timer.NewTimer and not C_Timer.After then run()
    elseif not arm(C_Timer.NewTimer,true) and not arm(C_Timer.After,false) and scheduled==job then
        scheduled=nil
    end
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
        if event=="PLAYER_REGEN_DISABLED" or not unlocked() then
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
