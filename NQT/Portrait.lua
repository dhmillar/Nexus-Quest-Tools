local _, AT = ...
local buttonGroups = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button",
    "MultiBar6Button", "MultiBar7Button",
}
local portraits, scheduled, slotScan = {}, nil, nil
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

local function actionOwnership(slot)
    if not ordinary(slot) or type(slot)~="number" or slot<1 or slot%1~=0 then return false,false end
    local ok,actionType,id=pcall(GetActionInfo,slot)
    if not ok or not ordinary(actionType) or not ordinary(id) then return false,false end
    if actionType=="macro" then
        if type(id)~="number" or id<=0 or id%1~=0 then return false,false end
        local own=read(AT.IsOwnTargetMacro,id)
        return own==true,type(own)=="boolean",actionType,id
    end
    -- Nil/nil is a normal empty action receipt during a full scan, not
    -- positive proof that an individual slot-change notification is foreign.
    local known=actionType==nil and id==nil or (actionType=="spell" or actionType=="item"
        or actionType=="flyout" or actionType=="companion" or actionType=="equipmentset"
        or actionType=="summonpet" or actionType=="mount" or actionType=="petaction")
        and type(id)=="number" and id>0 and id%1==0
    return false,known,actionType,id
end
local function slotHasOurMacro(button)
    if not accessible(button) then return false,false end
    local slot=field(button,"action")
    local own,known=actionOwnership(slot)
    return own,known,slot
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

local function targetReceipt()
    local exists=read(UnitExists,"target")
    if exists==false then return false end
    if exists==true then
        local guid=read(UnitGUID,"target")
        if type(guid)=="string" and guid~="" then return guid end
    end
end
local function targetReady(name,target)
    if target==false then return true,false end
    if type(target)~="string" then return false end
    local nativeName=read(UnitName,"target")
    if type(nativeName)~="string" or nativeName=="" then return false end
    if nativeName~=name then return true,false end
    if SetPortraitTexture and matchingTarget(name)==true then return true,true end
    return false
end
local function sameScanContext(scan)
    if not scan or scan.db~=AT.db or scan.char~=AT.char
        or scan.action~=GetActionInfo or scan.isOwn~=AT.IsOwnTargetMacro
        or scan.getName~=AT.GetTargetName or scan.live~=SetPortraitTexture
        or scan.display~=SetPortraitTextureFromCreatureDisplayID
        or scan.displayID~=AT.GetQuestMobDisplayID or scan.exists~=UnitExists or scan.guid~=UnitGUID
        or read(AT.GetTargetName)~=scan.name or targetReceipt()~=scan.target then return false end
    local ready,live=targetReady(scan.name,scan.target)
    if not ready or live~=scan.liveTarget then return false end
    if not live and read(AT.GetQuestMobDisplayID,scan.name)~=scan.displayValue then return false end
    return true
end
local function unrelatedSlot(slot)
    if scheduled or not slotScan or not sameScanContext(slotScan) then return false end
    local own,known,actionType,id=actionOwnership(slot)
    if own or not known or not (actionType=="spell" or actionType=="item" or actionType=="macro")
        or type(id)~="number" or id<1 or id%1~=0 then return false end
    for button,portrait in pairs(portraits) do
        local current=field(button,"action")
        if not accessible(button) or not ordinary(current) or type(current)~="number"
            or current~=portrait.slot or current==slot or not nativeParent(portrait.texture,button)
            or type(portrait.slotKey)~="string" or not ordinary(_G[portrait.slotKey])
            or _G[portrait.slotKey]~=button or call(portrait.texture,"GetAlpha")~=portrait.slotAlpha then return false end
        local stillOwned,receipt=slotHasOurMacro(button)
        if not receipt or stillOwned~=(portrait.slotAlpha==1) then return false end
        if portrait.slotAlpha==1 then
            local icon=field(button,"icon") or field(button,"Icon")
            if icon~=portrait.icon or not buttonWritable(button) or not anchored(portrait.texture,button,icon)
                or not portrait.slotArt or textureWitness(portrait.texture)~=portrait.slotArt then return false end
        end
    end
    return true
end
function AT.RefreshPortrait()
    slotScan=nil
    if syncLifecycle then syncLifecycle() end
    if not enabled() then hideAll();return end
    if not unlocked() then return end
    if not (GetActionInfo and AT.IsOwnTargetMacro) then return end
    local name = read(AT.GetTargetName)
    if type(name)~="string" then name=nil end
    local takePortrait = SetPortraitTexture and matchingTarget(name)
    local target=targetReceipt()
    local ready,live=targetReady(name,target)
    local painted=false
    local scan=type(name)=="string" and name~="" and ready and live==(takePortrait==true) and
        {db=AT.db,char=AT.char,action=GetActionInfo,isOwn=AT.IsOwnTargetMacro,getName=AT.GetTargetName,
            live=SetPortraitTexture,display=SetPortraitTextureFromCreatureDisplayID,displayID=AT.GetQuestMobDisplayID,
            exists=UnitExists,guid=UnitGUID,name=name,target=target,liveTarget=takePortrait==true} or nil
    local displayID = name and SetPortraitTextureFromCreatureDisplayID and AT.GetQuestMobDisplayID
        and read(AT.GetQuestMobDisplayID,name)
    if not ordinary(displayID) or type(displayID)~="number" or displayID<=0 or displayID%1~=0 then displayID=nil end
    if scan then scan.displayValue=displayID end
    for _, prefix in ipairs(buttonGroups) do
        for index = 1, 12 do
            local key=prefix..index
            local button = _G[key]
            if ordinary(button) and button then
                local portrait = portraits[button]
                local own,known,slot=slotHasOurMacro(button)
                if not known then scan=nil end
                if own then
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
                        local shown=ownAlpha(portrait.texture,visible and 1 or 0)
                        local art=visible and shown and textureWitness(portrait.texture)
                        if visible and shown and art and field(button,"action")==slot and _G[key]==button then
                            portrait.slot,portrait.slotKey,portrait.slotAlpha,portrait.slotArt=slot,key,1,art
                            painted=true
                        else scan=nil end
                    elseif portrait then
                        ownAlpha(portrait.texture,0);scan=nil
                    else scan=nil end
                elseif portrait then
                    if portrait.name or portrait.fireCat then
                        portrait.name,portrait.fireCat = nil,false
                        clearTexture(portrait)
                    end
                    if ownAlpha(portrait.texture,0) and field(button,"action")==slot and _G[key]==button then
                        portrait.slot,portrait.slotKey,portrait.slotAlpha,portrait.slotArt=slot,key,0,nil
                    else scan=nil end
                end
            elseif not ordinary(button) then scan=nil end
        end
    end
    if painted and sameScanContext(scan) then slotScan=scan end
end

local function cancelPending()
    local job=scheduled
    scheduled=nil
    if job and job.timer then write(field(job.timer,"Cancel"),job.timer) end
end
local function queue()
    slotScan=nil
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
            if barChanges[event] then slotScan=nil;hideAll() end
            return
        end
        if (event=="UNIT_PORTRAIT_UPDATE" or event=="UNIT_MODEL_CHANGED")
            and (not ordinary(unit) or (unit and unit~="target")) then return end
        if event=="ACTIONBAR_SLOT_CHANGED" and unrelatedSlot(unit) then return end
        queue()
    end
    syncLifecycle()
    queue()
end
