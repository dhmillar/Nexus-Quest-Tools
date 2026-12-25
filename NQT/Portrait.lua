local _, AT = ...
local buttonGroups = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button",
    "MultiBar6Button", "MultiBar7Button",
}
local portraits, scheduled = {}, nil
local watcher,observerHandler,observing,syncLifecycle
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
local function field(object,key)
    if not ordinary(object) or object==nil then return end
    return read(function()return object[key]end)
end
local function call(object,key,...)
    return read(field(object,key),object,...)
end
local function accessible(object)
    return object~=nil and ordinary(object) and call(object,"IsForbidden")==false
end
local function nativeParent(object,parent)
    return accessible(object) and call(object,"GetParent")==parent
end
local function buttonWritable(button)
    return unlocked() and accessible(button) and call(button,"CanChangeProtectedState")==true
end
local function ownAlpha(texture,value)
    if not accessible(texture) then return false end
    if call(texture,"GetAlpha")==value then return true end
    return write(field(texture,"SetAlpha"),texture,value) and call(texture,"GetAlpha")==value
end
local function anchored(texture,button,icon)
    if not nativeParent(texture,button) or not nativeParent(icon,button) or call(texture,"GetNumPoints")~=2 then return false end
    local method=field(texture,"GetPoint")
    if type(method)~="function" then return false end
    local points={}
    for i=1,2 do
        local ok,point,relative,relativePoint,x,y=pcall(method,texture,i)
        if not ok or not ordinary(point) or not ordinary(relative) or not ordinary(relativePoint)
            or not ordinary(x) or not ordinary(y) or relative~=icon or point~=relativePoint or x~=0 or y~=0
            or (point~="TOPLEFT" and point~="BOTTOMRIGHT") or points[point] then return false end
        points[point]=true
    end
    return true
end
local function normalizedPath(value)
    if type(value)~="string" or value=="" then return end
    return value:lower():gsub("/","\\"):gsub("%.tga$",""):gsub("%.blp$","")
end
local function fallbackReady(texture)
    local observed=normalizedPath(call(texture,"GetTextureFilePath")) or normalizedPath(call(texture,"GetTexture"))
    return observed~=nil and observed==normalizedPath(fireCat)
end

-- Native generated portraits are not necessarily file-backed. Learn
-- whether this very region/provider has exposed an ordinary image witness;
-- do not require a FileDataID or fabricate a blank inference for a
-- legitimately unobservable generated-texture provider.
local function textureWitness(texture)
    local ordinaryEmpty=false
    for _,key in ipairs({"GetTexture","GetTextureFilePath","GetTextureFileID","GetAtlas"}) do
        local fn=field(texture,key)
        if type(fn)=="function" then
            local ok,value=pcall(fn,texture)
            if ok and ordinary(value) then
                if type(value)=="string" and value~="" or type(value)=="number" and value>0 and value<math.huge then
                    return key..":"..tostring(value),true
                end
                if value==nil or value==0 or value=="" then ordinaryEmpty=true end
            end
        end
    end
    return nil,ordinaryEmpty
end
local function clearTexture(portrait)
    if not accessible(portrait.texture) then return end
    local before=textureWitness(portrait.texture)
    write(field(portrait.texture,"SetTexture"),portrait.texture,nil)
    local after,empty=textureWitness(portrait.texture)
    if after then portrait.clearBlocked=after
    elseif before and not empty then portrait.clearBlocked=before
    elseif empty then portrait.clearBlocked=nil end
end
local function generatedDraw(portrait,provider,fn,...)
    if not write(fn,portrait.texture,...) then return false end
    local witness,empty=textureWitness(portrait.texture)
    portrait.generatedObserved=portrait.generatedObserved or {}
    if witness then
        if portrait.clearBlocked and witness==portrait.clearBlocked then return false end
        portrait.generatedObserved[provider]=true
        portrait.clearBlocked=nil
        return true
    end
    if portrait.clearBlocked or portrait.generatedObserved[provider] and empty then return false end
    -- Keep the existing void native generated portrait contract when
    -- this provider never exposes a public file/atlas witness.
    return not portrait.generatedObserved[provider]
end
local function matchingTarget(name)
    if type(name)~="string" or name=="" then return false end
    return read(UnitName,"target")==name and read(UnitCanAttack,"player","target")==true
        and read(UnitIsPlayer,"target")==false and read(UnitPlayerControlled,"target")==false
        and read(UnitIsDeadOrGhost,"target")==false
end

local function slotHasOurMacro(button)
    if not accessible(button) then return false end
    local slot = field(button,"action")
    if not ordinary(slot) or type(slot) ~= "number" or slot < 1 or slot%1~=0 then return false end
    local ok,actionType,id=pcall(GetActionInfo,slot)
    return ok and ordinary(actionType) and ordinary(id) and actionType=="macro" and type(id)=="number"
        and read(AT.IsOwnTargetMacro,id)==true
end

local function hideAll()
    for _, portrait in pairs(portraits) do
        -- SetAlpha on an existing visual texture is not a protected frame mutation.
        ownAlpha(portrait.texture,0)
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
            if ordinary(button) and button then
                local portrait = portraits[button]
                if slotHasOurMacro(button) then
                    local icon=field(button,"icon") or field(button,"Icon")
                    if not nativeParent(icon,button) then icon=nil end
                    local fallback = icon and needsFireCat(button, icon)
                    if not portrait and icon and (takePortrait or displayID or fallback) and buttonWritable(button) then
                        local texture=read(field(button,"CreateTexture"),button,nil,"ARTWORK",nil,7)
                        if texture then
                            ownAlpha(texture,0)
                            portrait={texture=texture}
                            portraits[button]=portrait
                        end
                    end
                    if portrait and icon and not anchored(portrait.texture,button,icon) then
                        -- Only mutate our own region when its exact native stock
                        -- parent and new icon are current and legally writable.
                        ownAlpha(portrait.texture,0)
                        if buttonWritable(button) and nativeParent(portrait.texture,button)
                            and write(field(portrait.texture,"SetAllPoints"),portrait.texture,icon)
                            and anchored(portrait.texture,button,icon) then portrait.icon=icon end
                    end
                    if portrait and icon and buttonWritable(button) and anchored(portrait.texture,button,icon) then
                        portrait.icon=icon
                        if portrait.name and portrait.name ~= name then
                            portrait.name,portrait.fireCat = nil,false
                            clearTexture(portrait)
                        end
                        if takePortrait then
                            if generatedDraw(portrait,"live",SetPortraitTexture,"target",true) then portrait.name,portrait.fireCat=name,false end
                        end
                        -- A verified creature display needs no live unit.
                        if displayID and not portrait.name then
                            clearTexture(portrait)
                            portrait.fireCat=false
                            if generatedDraw(portrait,"display",SetPortraitTextureFromCreatureDisplayID,displayID) then portrait.name=name end
                        end
                        if not portrait.name then
                            if fallback and (not portrait.fireCat or not fallbackReady(portrait.texture)) then
                                portrait.fireCat=write(portrait.texture.SetTexture,portrait.texture,fireCat)
                                    and fallbackReady(portrait.texture)
                            elseif not fallback and portrait.fireCat then
                                clearTexture(portrait)
                                portrait.fireCat=false
                            end
                        end
                        local same=slotHasOurMacro(button) and (field(button,"icon") or field(button,"Icon"))==icon
                            and anchored(portrait.texture,button,icon) and buttonWritable(button)
                        local visible=same and (portrait.name~=nil or portrait.fireCat and fallbackReady(portrait.texture))
                        ownAlpha(portrait.texture,visible and 1 or 0)
                    elseif portrait then ownAlpha(portrait.texture,0) end
                elseif portrait then
                    if portrait.name or portrait.fireCat then
                        portrait.name,portrait.fireCat = nil,false
                        clearTexture(portrait)
                    end
                    ownAlpha(portrait.texture,0)
                end
            end
        end
    end
end

local function cancelPending()
    local job=scheduled
    scheduled=nil
    if job and job.timer then write(field(job.timer,"Cancel"),job.timer) end
end
local function queue()
    if not enabled() or not unlocked() then return end
    local now=read(GetTime)
    if type(now)~="number" or now~=now or now<0 or now>=math.huge then now=nil end
    if scheduled then
        if now and scheduled.at and (now<scheduled.at or now-scheduled.at>=.5) then cancelPending()
        else
            if now and not scheduled.at then scheduled.at=now end
            return
        end
    end
    local job={at=now}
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
    if not accessible(watcher) or not observerHandler then return end
    local complete=true
    if call(watcher,"GetScript","OnEvent")~=observerHandler then
        complete=write(field(watcher,"SetScript"),watcher,"OnEvent",observerHandler)
            and call(watcher,"GetScript","OnEvent")==observerHandler
    end
    for _,event in ipairs(events) do
        local got=call(watcher,"IsEventRegistered",event)
        if got~=want then
            if not write(field(watcher,want and "RegisterEvent" or "UnregisterEvent"),watcher,event)
                or call(watcher,"IsEventRegistered",event)~=want then complete=false end
        end
    end
    if complete then observing=want else observing=nil end
    if not want then cancelPending() end
end

function AT.InitPortrait()
    if watcher then return end
    watcher=CreateFrame("Frame")
    observerHandler=function(_,event,unit)
        if not enabled() then AT.RefreshPortrait();return end
        if event=="PLAYER_REGEN_DISABLED" or not unlocked() then
            if barChanges[event] then hideAll() end
            return
        end
        if (event=="UNIT_PORTRAIT_UPDATE" or event=="UNIT_MODEL_CHANGED")
            and (not ordinary(unit) or (unit and unit~="target")) then return end
        queue()
    end
    syncLifecycle()
    queue()
end
