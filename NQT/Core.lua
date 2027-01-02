local name, AT = ...

-- Use the stock winged flight-master boot, not the wingless discovery
-- tile. The original art fills its 32px texture; keep all of the wing.
function AT.SetFlightMasterIcon(texture, flight)
    if texture.SetVertexColor then texture:SetVertexColor(1,1,1) end
    if not flight then return false end
    local applied=texture:SetTexture("Interface\\Minimap\\Tracking\\FlightMaster")
    if applied==false then return false end
    texture:SetTexCoord(0,1,0,1)
    if texture.SetVertexColor then texture:SetVertexColor(.55,1,.48) end
    return true
end
function AT.NormalizeFriendlyNPCNameHeight(value)
    if type(value)~="number" or issecretvalue and issecretvalue(value)
        or value~=value or value==math.huge or value==-math.huge then return 0 end
    return math.max(-60,math.min(60,math.floor(value+.5)))
end

local defaults = {
    enabled = true,
    characterGearILVL = false,
    characterShowEnchants = false,
    characterWeaponSkill = true,
    characterStatsEdit = false,
    characterGearILVLTextSize = 12,
    characterEnhancementTextSize = 11,
    characterStatsTextScale = 100,
    characterStatsLayoutScale = 100,
    characterStatsWide = false,
    playerILVLEnabled = false,
    playerILVLFloating = false,
    flightTimerEnabled = true,
    writCompletion = false,
    killToLevelEnabled = false,
    killToLevelShape = "square",
    killToLevelWidth = 238,
    killToLevelHeight = 116,
    killToLevelX = 230,
    killToLevelY = -150,
    autoFocus = true,
    hideCompleted = true,
    quietTarget = false,
    pressSkull = true,
    pingWithMarker = false,
    reacquireEachPress = false,
    showQuestRoute = true,
    autoRouteRecalculate = false,
    showQuestFlightAdvice = true,
    vendorIcons = true,
    vendorIconsExpandNPCs = false,
    townServicesAlwaysShow = false,
    townServicesOpacity = 98,
    townServicesScale = 100,
    townServicesDock = false,
    vendorIconSize = 34,
    friendlyNPCNameSize = 10,
    friendlyNPCNameHeight = 0,
    enemyNPCPvPIcon = false,
    friendlyNames = false,
    friendlyBars = false,
    friendlyNameSize = 16,
    friendlyBarWidth = 64,
    friendlyBarHeight = 9,
    hunterDeadzone = true,
    hunterAmmoAlertEnabled = false,
    hunterAmmoAlertThreshold = 200,
    hunterAmmoAlertScale = 100,
    hunterAmmoVendorEnabled = false,
    hunterAmmoVendorThreshold = 400,
    petBarEnabled = false,
    petBarFriendlyNames = "",
    petBarShowPercent = true,
    hunterPetXP = false,
    petBarWidth = 74,
    petBarHeight = 8,
    hunterDeadzoneX = 0,
    hunterDeadzoneY = 0,
    minimapAngle = 220,
    questHUDEnabled = false,
    rankQuestLocked = false,
    smartBuffEnabled = false,
    smartBuffIconOnly = false,
    smartBuffHunterAspect = "hawk",
    smartBuffDruidMark = true,
    smartBuffDruidThorns = false,
    smartBuffDruidPartyThorns = false,
    smartBuffDruidDebuff = false,
    smartDebuffSize = 56,
    smartShiftBear = true,
    smartShiftCat = false,
    smartShiftTravel = false,
    gathererEnabled = false,
    gathererFindProfessions = false,
    gathererRouteOverlays = false,
    groupEscortConfirm = true,
    gathererStyle = "arrow",
    gathererMarkerSize = 112,
    gathererMarkerOffset = -48,
    gathererQuestObjects = false,
    gathererLootables = false,
    dungeonFinderTools = false,
    dungeonFinderHomeEnabled = false,
    dungeonFinderHomeTab = "browser",
    dungeonFinderHomeCategory = "dungeons",
    dungeonPositionEnabled = true,
    dungeonPositionAutoOpen = true,
    dungeonMapMinimap = true,
    dungeonPositionShowSelf = true,
    dungeonPositionShowParty = true,
    bossAutoMark = false,
    bossMarkPing = false,
    questPartyProgress = true,
    nexusAutoAcceptShared = false,
    rankQuestPartyAnnouncements = true,
    rankQuestDropRates = true,
    bagItemLocks = true,
    bagItemLevels = true,
    rankQuestLegacyDropRates = true,
    questLeftoverMarks = false,
    questStartItemAlert = true,
    questHUDCollapsed = false,
    questHUDRailOpen = false,
    questHUDFontOffset = 0,
    questHUDWidth = 414,
    questHUDHeight = 395,
    questHUDX = -276,
    questHUDY = -255,
}

local function ordinary(value)
    return not issecretvalue or not issecretvalue(value)
end
local function startupRead(fn,...)
    if type(fn)~="function" then return nil,false end
    local ok,value=pcall(fn,...)
    if ok and ordinary(value) then return value,true end
    return nil,false
end
local function startupWrite(fn,...)
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,...)
    return ok and ordinary(value) and value~=false
end
-- One NQT-only secure pool-clear observer per exact native stock frame.
-- The native nameplate frame pool is reused for players, pets and NPCs.
-- Independent module-specific secure wrappers can otherwise make another
-- NQT module reject the same legitimately observed native method.
local nativeStockClear=setmetatable({},{__mode="k"})
-- A recovery credit may be issued only during our positively observed
-- exact native pool-clear callback. Nested native callbacks restore it.
local activeNativeClearStock,activeNativeClearReceipt
local function nativeClearMethod(stock,original)
    if not ordinary(stock) or type(stock)~="table" or not ordinary(original) or type(original)~="function" then return end
    local mixin=NamePlateUnitFrameMixin
    if not ordinary(mixin) or type(mixin)~="table" then return end
    local native,known=startupRead(function()return mixin.OnUnitCleared end)
    if not known or native~=original then return end
    local forbidden,forbiddenOK=startupRead(function()return stock.IsForbidden end)
    local protected,protectedOK=startupRead(function()return stock.IsProtected end)
    if not forbiddenOK or not protectedOK or startupRead(forbidden,stock)~=false
        or startupRead(protected,stock)~=false then return end
    local access,read=startupRead(function()return stock.CanBeAccessedInContext end)
    if not read or access~=nil and startupRead(access,stock)~=true then return end
    if type(issecurevariable)=="function" and startupRead(issecurevariable,stock,"OnUnitCleared")~=true then return end
    local method,methodOK=startupRead(function()return stock.OnUnitCleared end)
    if not methodOK or type(method)~="function" then return end
    local receipt=nativeStockClear[stock]
    if receipt and receipt.accepted and receipt.original==original and receipt.current==method then return method,receipt end
    if method==original then
        -- Positive native reset retires any old wrapper and its callbacks.
        if receipt and (receipt.accepted or receipt.original~=original or receipt.current~=method) then
            nativeStockClear[stock]=nil
        end
        return method
    end
end
function AT.NQTNativeStockClearMethod(stock,original)
    local method=nativeClearMethod(stock,original)
    return method
end
function AT.NQTObserveStockClear(stock,original,owner,callback)
    if owner~="friendly" and owner~="pet" and owner~="vendor" and owner~="level" or type(callback)~="function" then return end
    local method,receipt=nativeClearMethod(stock,original)
    if not method then return end
    if receipt then receipt.callbacks[owner]=callback;return method end
    local provider=hooksecurefunc
    if not ordinary(provider) or type(provider)~="function" then return end
    local old=nativeStockClear[stock]
    local now=startupRead(GetTime)
    local timeKnown=type(now)=="number" and now==now and now>=0 and now<math.huge
    local same=old and old.original==original and old.current==method and old.provider==provider
    if same and (old.attempts>=4 or not timeKnown
        or old.retryAt and old.started and now>=old.started and now<old.retryAt) then return end
    local attempts=same and old.attempts+1 or 1
    receipt={original=original,current=method,provider=provider,attempts=attempts,
        started=timeKnown and now or nil,retryAt=timeKnown and now+2^(attempts-1) or nil,callbacks={}}
    nativeStockClear[stock]=receipt
    local ok,result=pcall(provider,stock,"OnUnitCleared",function(self)
        if not ordinary(self) or self~=stock or nativeStockClear[stock]~=receipt or not receipt.accepted
            or nativeClearMethod(stock,original)~=receipt.current then return end
        -- Every subscribed module still proves its own current cleared unit,
        -- attachment, alpha and protection state before any restoration.
        local previousStock,previousReceipt=activeNativeClearStock,activeNativeClearReceipt
        activeNativeClearStock,activeNativeClearReceipt=stock,receipt
        for _,key in ipairs({"pet","vendor","friendly","level"})do
            local observer=receipt.callbacks[key]
            if observer then pcall(observer,self) end
        end
        activeNativeClearStock,activeNativeClearReceipt=previousStock,previousReceipt
    end)
    local installed,readable=startupRead(function()return stock.OnUnitCleared end)
    if readable and type(installed)=="function" then receipt.current=installed end
    if not ok or not ordinary(result) or result~=nil and result~=true or not readable or type(installed)~="function"
        or type(issecurevariable)=="function" and startupRead(issecurevariable,stock,"OnUnitCleared")~=true then return end
    receipt.accepted=true;receipt.callbacks[owner]=callback
    return installed
end
-- One NQT observer per exact native stock alpha surface. This only
-- subscribes to ordinary attached native art with a positively observed
-- stock pool-clear receipt. Never adopt a later unknown callable as one
-- of our observers; a positive return to the original callable resets it.
local nativeStockAlpha=setmetatable({},{__mode="k"})
local function nativeAlphaSurface(region,stock,restoring)
    if not ordinary(region) or type(region)~="table" or not ordinary(stock) or type(stock)~="table" then return end
    local mixin=NamePlateUnitFrameMixin
    if not ordinary(mixin) or type(mixin)~="table" then return end
    local original,known=startupRead(function()return mixin.OnUnitCleared end)
    if not restoring then
        local _,clear=nativeClearMethod(stock,known and original)
        if not clear then return end
    end
    local current=region
    local attached=current==stock
    for _=1,5 do
        if attached then break end
        local get,read=startupRead(function()return current.GetParent end)
        local parent=read and startupRead(get,current)
        if not parent or type(parent)~="table" or parent==current then return end
        current=parent;attached=current==stock
    end
    if not attached then return end
    local forbidden,forbiddenOK=startupRead(function()return region.IsForbidden end)
    local protected,protectedOK=startupRead(function()return region.IsProtected end)
    local getType,typeOK=startupRead(function()return region.GetObjectType end)
    local kind=typeOK and startupRead(getType,region)
    if not forbiddenOK or not protectedOK or startupRead(forbidden,region)~=false
        or (protected~=nil and startupRead(protected,region)~=false
            or protected==nil and kind~="Texture" and kind~="FontString") then return end
    local access,read=startupRead(function()return region.CanBeAccessedInContext end)
    if not read or access~=nil and startupRead(access,region)~=true then return end
    if type(issecurevariable)=="function" and startupRead(issecurevariable,region,"SetAlpha")~=true then return end
    local method,methodOK=startupRead(function()return region.SetAlpha end)
    if not methodOK or type(method)~="function" then return end
    return method
end
function AT.NQTStockAlphaMethod(region,stock)
    local method=nativeAlphaSurface(region,stock)
    local receipt=method and nativeStockAlpha[region]
    if receipt and receipt.accepted and receipt.stock==stock and receipt.current==method then return method end
end
-- Restoration never calls a replaced/unknown setter merely because
-- NQT previously owned alpha zero. A known native original or the exact
-- positively accepted shared callable remains eligible; the individual
-- module still proves the same current owner or exact pool clear.
function AT.NQTStockAlphaRestoreMethod(region)
    if not ordinary(region) or type(region)~="table" then return nil,true end
    local receipt=nativeStockAlpha[region]
    if not receipt then return nil,false end
    local method=nativeAlphaSurface(region,receipt.stock,true)
    if method and (method==receipt.original or receipt.accepted and method==receipt.current) then return method,true end
    return nil,true
end
-- A secure post-hook can outlive an inconclusive first alpha readback.
-- Re-prove that exact installation only. Never install a second hook on it.
local function proveHealthObserver(region,stock,receipt,callback)
    local method=receipt.current
    receipt.proving=true
    receipt.observed=false
    local get=startupRead(function()return region.GetAlpha end)
    local value=startupRead(get,region)
    local valid=false
    if type(value)=="number" and value>=0 and value<=1 and nativeStockAlpha[region]==receipt
        and nativeAlphaSurface(region,stock)==method then
        local ok,result=pcall(method,region,value)
        valid=ok and ordinary(result) and result~=false and receipt.observed
            and startupRead(get,region)==value and nativeStockAlpha[region]==receipt
            and nativeAlphaSurface(region,stock)==method
    end
    receipt.proving=nil
    if valid then
        receipt.pendingHealth=nil
        receipt.callbacks["vendor-health"]=callback
        receipt.accepted=true
        return method
    end
end
-- An ordinary previously installed health observer can exhaust its
-- transient same-value proof budget on one pooled NPC. Permit exactly
-- one further proof for that installation, reserved only inside a
-- confirmed native pool clear; never install another hook.
function AT.NQTReserveStockHealthProof(region,stock,clearMethod)
    local clear=activeNativeClearReceipt
    local prior=ordinary(region) and nativeStockAlpha[region]
    if not clear or activeNativeClearStock~=stock or not clear.accepted
        or clear.current~=clearMethod or not prior or prior.stock~=stock
        or not prior.pendingHealth or prior.accepted or prior.proving or prior.attempts<4
        or prior.rearmUsed or not ordinary(hooksecurefunc) or prior.provider~=hooksecurefunc
        or nativeAlphaSurface(region,stock)~=prior.current then return end
    prior.rearmUsed=true
    local ticket={}
    prior.rearmTicket=ticket
    return ticket
end
function AT.NQTObserveStockAlpha(region,stock,owner,callback,rearmTicket)
    if owner~="friendly" and owner~="pet-own" and owner~="pet-named"
        and owner~="vendor-health" and owner~="vendor-name" and owner~="level" or type(callback)~="function" then return end
    local method=nativeAlphaSurface(region,stock)
    if not method then return end
    local prior=nativeStockAlpha[region]
    if prior then
        if prior.stock~=stock or prior.proving then return end
        if prior.pendingHealth and prior.current~=method and prior.original==method then
            -- A positively restored exact native setter is not our
            -- installed wrapper. Retire only its pending proof, preserving
            -- the original attempt count/backoff and native reset path.
            prior.pendingHealth=nil
        end
        if prior.pendingHealth then
            local rearm=ordinary(rearmTicket) and rearmTicket~=nil and prior.rearmTicket==rearmTicket
            if owner~="vendor-health" or prior.current~=method or not ordinary(hooksecurefunc)
                or prior.provider~=hooksecurefunc or prior.attempts>=4 and not rearm then return end
            local now=startupRead(GetTime)
            if type(now)~="number" or not (now>=0 and now<math.huge)
                or not rearm and prior.retryAt and now>=prior.started and now<prior.retryAt then return end
            if rearm then prior.rearmTicket=nil end
            prior.attempts=prior.attempts+1
            prior.started,prior.retryAt=now,now+2^(prior.attempts-1)
            return proveHealthObserver(region,stock,prior,callback)
        end
        if prior.accepted and prior.current==method then prior.callbacks[owner]=callback;return method end
        if prior.original~=method then return end -- foreign/replaced wrapper, including ambiguous failed install
        if prior.accepted then nativeStockAlpha[region]=nil;prior=nil end
    end
    local provider=hooksecurefunc
    if not ordinary(provider) or type(provider)~="function" then return end
    local now=startupRead(GetTime)
    local timeKnown=type(now)=="number" and now==now and now>=0 and now<math.huge
    local same=prior and prior.provider==provider and prior.original==method
    if same and (prior.attempts>=4 or not timeKnown
        or prior.retryAt and prior.started and now>=prior.started and now<prior.retryAt) then return end
    local attempts=same and prior.attempts+1 or 1
    local receipt={stock=stock,original=method,current=method,provider=provider,attempts=attempts,
        started=timeKnown and now or nil,retryAt=timeKnown and now+2^(attempts-1) or nil,callbacks={}}
    nativeStockAlpha[region]=receipt
    local ok,result=pcall(provider,region,"SetAlpha",function(self,value)
        if receipt.proving then
            if ordinary(self) and self==region and nativeStockAlpha[region]==receipt then receipt.observed=true end
            return
        end
        if not ordinary(self) or self~=region or nativeStockAlpha[region]~=receipt or not receipt.accepted
            or AT.NQTStockAlphaMethod(region,stock)~=receipt.current then return end
        receipt.observed=true
        for _,key in ipairs({"pet-own","pet-named","vendor-health","vendor-name","friendly","level"})do
            local observer=receipt.callbacks[key]
            if observer then pcall(observer,self,value) end
        end
    end)
    local installed,readable=startupRead(function()return region.SetAlpha end)
    if readable and type(installed)=="function" then receipt.current=installed end
    if not ok or not ordinary(result) or result~=nil and result~=true or not readable or type(installed)~="function"
        or type(issecurevariable)=="function" and startupRead(issecurevariable,region,"SetAlpha")~=true then return end
    if owner=="vendor-health" and installed~=method then
        receipt.pendingHealth=true
        return proveHealthObserver(region,stock,receipt,callback)
    end
    -- Unlike pool ClearUnit (which must never be invoked by an addon),
    -- the exact ordinary alpha observer can be proved with a harmless
    -- same-value native write before any visual lease is authorized.
    local value,alphaOK=startupRead(region.GetAlpha,region)
    if not alphaOK or type(value)~="number" or not (value>=0 and value<=1) then return end
    receipt.accepted=true
    local wrote,result=pcall(installed,region,value)
    if not wrote or not ordinary(result) or result==false or not receipt.observed
        or startupRead(region.GetAlpha,region)~=value then receipt.accepted=false;return end
    receipt.callbacks[owner]=callback
    return installed
end
-- A separate level-only receipt for a protected (but explicitly
-- accessible) native root. It never mutates or hooks that root, never
-- changes the health bar/name, and uses the same exact nonprotected stock
-- clear/alpha observers as the ordinary art owners above.
local protectedLevel={stocks=setmetatable({},{__mode="k"}),plates=setmetatable({},{__mode="k"}),
    fields={{"PlayerLevelDiffFrame",{{"playerLevelDiffText","FontString"},{"playerLevelDiffIcon","Texture"},
        {"highLevelTexture","Texture"},{"selectedBorder","Texture"}}},{"LevelFrame",{{"LevelText","FontString"},{"HighLevelTexture","Texture"}}}}}
function protectedLevel.member(o,k)
    if not ordinary(o) or type(o)~="table" then return nil,false end
    return startupRead(function()return o[k]end)
end
function protectedLevel.flag(o,k,value,optional)
    local fn,known=protectedLevel.member(o,k)
    return known and (fn==nil and optional or type(fn)=="function" and startupRead(fn,o)==value)
end
function protectedLevel.child(o,kind)
    return ordinary(o) and type(o)=="table" and protectedLevel.flag(o,"IsForbidden",false,false)
        and protectedLevel.flag(o,"CanBeAccessedInContext",true,true)
        and protectedLevel.flag(o,"IsProtected",false,kind~="Frame")
end
function protectedLevel.root(plate,unit,acquire)
    if startupRead(InCombatLockdown)~=false or not protectedLevel.flag(plate,"IsForbidden",false,false)
        or not protectedLevel.flag(plate,"CanBeAccessedInContext",true,false) then return end
    local isProtected,known=protectedLevel.member(plate,"IsProtected")
    if not known or type(isProtected)~="function" then return end
    local state=startupRead(isProtected,plate)
    if state~=true and (acquire or state~=false) then return end
    local base,mixin,driver=NamePlateBaseMixin,NamePlateUnitFrameMixin,NamePlateDriverFrame
    if not ordinary(base) or type(base)~="table" or not ordinary(mixin) or type(mixin)~="table"
        or not ordinary(driver) or type(driver)~="table"
        or not protectedLevel.flag(driver,"IsForbidden",false,true)
        or not protectedLevel.flag(driver,"CanBeAccessedInContext",true,true) then return end
    local function eq(o,k,v)
        local actual,read=protectedLevel.member(o,k);return read and actual==v
    end
    local get,g=protectedLevel.member(base,"GetUnit")
    local clear,c=protectedLevel.member(base,"ClearUnit")
    local original,o=protectedLevel.member(mixin,"OnUnitCleared")
    local stock,read=protectedLevel.member(plate,"UnitFrame")
    if not (g and type(get)=="function" and c and type(clear)=="function" and o and type(original)=="function"
        and read and protectedLevel.child(stock,"Frame") and eq(plate,"driverFrame",driver)
        and eq(plate,"unitFrameTemplate","NamePlateUnitFrameTemplate") and eq(plate,"ClearUnit",clear)
        and eq(stock,"unit",unit)) then return end
    local parent,parentOK=protectedLevel.member(stock,"GetParent")
    if not parentOK or startupRead(parent,stock)~=plate then return end
    local public,publicOK=protectedLevel.member(plate,"GetUnit")
    if not publicOK or public~=nil and public~=get then return end
    if public then
        local current,currentOK=startupRead(get,plate)
        if not currentOK or current~=unit then return end
    else
        local raw,rawOK=protectedLevel.member(plate,"unitToken")
        if not rawOK or raw~=nil and raw~=unit then return end
    end
    local map=C_NamePlate and C_NamePlate.GetNamePlateForUnit
    if startupRead(map,unit,false)~=plate then return end
    if type(issecurevariable)=="function" and (startupRead(issecurevariable,plate,"UnitFrame")~=true
        or startupRead(issecurevariable,stock,"OnUnitCleared")~=true) then return end
    local method=AT.NQTNativeStockClearMethod(stock,original)
    if type(method)~="function" or not eq(stock,"OnUnitCleared",method) then return end
    return stock,original,method
end
function protectedLevel.each(stock,visit)
    local function part(parent,key,kind)
        local region,known=protectedLevel.member(parent,key)
        if not known or not protectedLevel.child(region,kind) then return end
        local getParent,read=protectedLevel.member(region,"GetParent")
        local getType,typeOK=protectedLevel.member(region,"GetObjectType")
        if read and typeOK and startupRead(getParent,region)==parent and startupRead(getType,region)==kind then
            return region
        end
    end
    for _,row in ipairs(protectedLevel.fields)do
        local level=part(stock,row[1],"Frame")
        if level then
            if visit(level,false) then return level end
            for _,spec in ipairs(row[2])do
                local leaf=part(level,spec[1],spec[2])
                if leaf and visit(leaf,true) then return leaf end
            end
        end
    end
end
function protectedLevel.alpha(region)
    local get,known=protectedLevel.member(region,"GetAlpha")
    local a=known and startupRead(get,region)
    if type(a)=="number" and a>=0 and a<=1 then return a end
end
function protectedLevel.forget(receipt,region)
    receipt.parts[region]=nil
    if not next(receipt.parts) then
        if protectedLevel.stocks[receipt.stock]==receipt then protectedLevel.stocks[receipt.stock]=nil end
        if protectedLevel.plates[receipt.plate]==receipt then protectedLevel.plates[receipt.plate]=nil end
    end
end
function protectedLevel.restore(receipt,region,row)
    if receipt.parts[region]~=row or protectedLevel.stocks[receipt.stock]~=receipt
        or protectedLevel.each(receipt.stock,function(part)return part==region end)~=region then return end
    local a=protectedLevel.alpha(region)
    if a==nil then return end
    if a~=0 then protectedLevel.forget(receipt,region);return end
    local method,known=AT.NQTStockAlphaRestoreMethod(region)
    if known and type(method)=="function" and startupWrite(method,region,row.alpha)
        and protectedLevel.alpha(region)==row.alpha then protectedLevel.forget(receipt,region) end
end
function protectedLevel.wanted(receipt)
    if protectedLevel.stocks[receipt.stock]~=receipt or receipt.cleared
        or startupRead(UnitGUID,receipt.unit)~=receipt.guid
        or startupRead(receipt.eligible,receipt.unit,receipt.plate,receipt.guid)~=true then return false end
    local stock,_,method=protectedLevel.root(receipt.plate,receipt.unit,true)
    return stock==receipt.stock and method==receipt.method
end
function protectedLevel.retire(receipt)
    if startupRead(InCombatLockdown)~=false or protectedLevel.root(receipt.plate,receipt.unit,false)~=receipt.stock
        or startupRead(UnitGUID,receipt.unit)~=receipt.guid then return end
    for region,row in pairs(receipt.parts)do protectedLevel.restore(receipt,region,row) end
end
function AT.NQTRetireProtectedLevelBadge(plate,role)
    if not ordinary(plate) or type(plate)~="table" then return end
    local receipt=protectedLevel.plates[plate]
    if receipt and receipt.role==role then protectedLevel.retire(receipt) end
end
function AT.NQTRefreshProtectedLevelBadges(role)
    for _,receipt in pairs(protectedLevel.stocks)do
        if receipt.role==role then
            if startupRead(receipt.eligible,receipt.unit,receipt.plate,receipt.guid)~=true then
                protectedLevel.retire(receipt)
            elseif receipt.pending and startupRead(InCombatLockdown)==false and protectedLevel.wanted(receipt) then
                -- A native repaint observed during restricted access may
                -- resume only the exact pre-existing owned leaf at the
                -- next ordinary refresh. No census, retry timer or new
                -- region acquisition.
                receipt.pending=nil
                for region,row in pairs(receipt.parts)do
                    if row.pending then
                        if protectedLevel.each(receipt.stock,function(part)return part==region end)==region
                            and protectedLevel.wanted(receipt) then
                            local alpha=protectedLevel.alpha(region)
                            if alpha==0 then row.pending=nil
                            elseif alpha and alpha>0 then
                                local method=AT.NQTStockAlphaMethod(region,receipt.stock)
                                row.alpha=alpha;row.applying=true
                                local wrote=type(method)=="function" and startupWrite(method,region,0)
                                row.applying=nil
                                if wrote and protectedLevel.alpha(region)==0 then row.pending=nil
                                else protectedLevel.restore(receipt,region,row) end
                            end
                        end
                        if receipt.parts[region]==row and row.pending then receipt.pending=true end
                    end
                end
            end
        end
    end
end
function AT.NQTMaskProtectedLevelBadge(role,plate,unit,guid,eligible)
    if role~="friendly" and role~="pet" or type(eligible)~="function" or not ordinary(guid)
        or type(guid)~="string" or guid=="" or not ordinary(unit) or type(unit)~="string" then return end
    if not protectedLevel.flag(plate,"IsForbidden",false,false)
        or not protectedLevel.flag(plate,"CanBeAccessedInContext",true,false) then return end
    if not protectedLevel.flag(plate,"IsProtected",true,false) then
        AT.NQTRetireProtectedLevelBadge(plate,role);return
    end
    if startupRead(eligible,unit,plate,guid)~=true or startupRead(UnitGUID,unit)~=guid then return end
    local stock,original=protectedLevel.root(plate,unit,true)
    if not stock then return end
    local receipt=protectedLevel.stocks[stock]
    if receipt and (receipt.plate~=plate or receipt.unit~=unit or receipt.guid~=guid or receipt.role~=role) then return end
    if not receipt then
        if not protectedLevel.each(stock,function(region)return (protectedLevel.alpha(region) or 0)>0 end) then return end
        receipt={stock=stock,plate=plate,unit=unit,guid=guid,role=role,eligible=eligible,parts=setmetatable({},{__mode="k"})}
        local function cleared(self)
            if self~=stock or protectedLevel.stocks[stock]~=receipt or not protectedLevel.child(stock,"Frame") then return end
            local parent,read=protectedLevel.member(stock,"GetParent")
            local unit,known=protectedLevel.member(stock,"unit")
            local current,methodOK=protectedLevel.member(stock,"OnUnitCleared")
            -- The shared observer proves exact native clear delivery.
            -- Old ordinary child receipt and nil stock unit suffice only
            -- to restore; never index a denied protected root on clear.
            if not read or startupRead(parent,stock)~=plate or not known or unit~=nil
                or not methodOK or current~=receipt.method then return end
            local lock=startupRead(InCombatLockdown)
            if lock~=true and lock~=false then return end
            receipt.cleared=true
            for region,row in pairs(receipt.parts)do protectedLevel.restore(receipt,region,row) end
        end
        local method=AT.NQTObserveStockClear(stock,original,"level",cleared)
        if type(method)~="function" then return end
        receipt.method=method
        protectedLevel.stocks[stock],protectedLevel.plates[plate]=receipt,receipt
    end
    if not protectedLevel.wanted(receipt) then return end
    protectedLevel.each(stock,function(region,leaf)
        local row=receipt.parts[region]
        if leaf and not row then
            local ignore,known=protectedLevel.member(region,"IsIgnoringParentAlpha")
            local effective,read=protectedLevel.member(region,"GetEffectiveAlpha")
            local value=read and startupRead(effective,region)
            if not (known and startupRead(ignore,region)==true) and not (type(value)=="number" and value>0 and value<=1) then return end
        end
        local alpha=protectedLevel.alpha(region)
        if alpha==nil or alpha==0 and not row then return end
        if not row then
            row={alpha=alpha}
            local function observer(self,value)
                if self~=region or receipt.parts[region]~=row or row.applying
                    or not ordinary(value) or type(value)~="number" or value<=0 or value>1 then return end
                if not protectedLevel.wanted(receipt) then
                    row.pending=true;receipt.pending=true;return
                end
                row.pending=nil;row.alpha=value;row.applying=true
                local method,known=AT.NQTStockAlphaRestoreMethod(region)
                local wrote=known and type(method)=="function" and startupWrite(method,region,0)
                row.applying=nil
                if not wrote or protectedLevel.alpha(region)~=0 then protectedLevel.restore(receipt,region,row) end
            end
            local method=AT.NQTObserveStockAlpha(region,stock,"level",observer)
            if type(method)~="function" or not protectedLevel.wanted(receipt)
                or protectedLevel.each(stock,function(part)return part==region end)~=region then return end
            receipt.parts[region]=row
        elseif alpha>0 then row.alpha=alpha end
        if alpha>0 and protectedLevel.wanted(receipt) then
            local method=AT.NQTStockAlphaMethod(region,stock)
            row.applying=true
            local wrote=type(method)=="function" and startupWrite(method,region,0)
            row.applying=nil
            if not wrote or protectedLevel.alpha(region)~=0 then protectedLevel.restore(receipt,region,row)
            else row.pending=nil end
        end
    end)
    if not next(receipt.parts) then
        if protectedLevel.stocks[stock]==receipt then protectedLevel.stocks[stock]=nil end
        if protectedLevel.plates[plate]==receipt then protectedLevel.plates[plate]=nil end
    end
end

function AT.Say(message)
    if not ordinary(message) or not ordinary(DEFAULT_CHAT_FRAME) or not DEFAULT_CHAT_FRAME then return end
    -- Native chat/text failure is not a reason to stop unrelated setup.
    local ok,text=pcall(tostring,message)
    if ok and ordinary(text) and type(text)=="string" then
        pcall(function() DEFAULT_CHAT_FRAME:AddMessage("|cff39dcceNexus Quest Tools:|r "..text) end)
    end
end

-- Opt-in runtime profiling; nothing is saved or transmitted.
local perf,perfUntil
local stamp=debugprofilestop
function AT.PerfBegin()
    if perf and stamp and GetTime and GetTime()<perfUntil then return stamp() end
end
function AT.PerfEnd(label,started)
    if not started or not perf then return end
    local ms=stamp()-started
    if ms<0 then return end
    local r=perf[label] or {n=0,total=0,peak=0,slow=0}
    r.n,r.total,r.peak=r.n+1,r.total+ms,math.max(r.peak,ms)
    if ms>=8 then r.slow=r.slow+1 end
    perf[label]=r
end
function AT.PerfCommand(command)
    if not stamp or not GetTime then AT.Say("Performance timing is unavailable on this client.");return end
    if command=="start" then
        perf,perfUntil={},GetTime()+60
        AT.Say("Recording local timings for 60 seconds. Play until you notice a stutter, then use /nqt perf stop.")
    elseif command=="stop" or command=="" then
        if not perf then AT.Say("Use /nqt perf start to capture a stutter.");return end
        if command=="stop" then perfUntil=0 end
        local rows={}
        for label,r in pairs(perf) do rows[#rows+1]={label=label,data=r} end
        table.sort(rows,function(a,b)return a.data.peak>b.data.peak end)
        if #rows==0 then AT.Say("No timed work recorded yet.");return end
        for _,row in ipairs(rows) do
            local r=row.data
            AT.Say(("%s: peak %.1f ms, mean %.2f ms, %d over 8 ms / %d calls"):format(row.label,r.peak,r.total/r.n,r.slow,r.n))
        end
    else AT.Say("Use /nqt perf start or /nqt perf stop.") end
end

local function safeInit(label,fn)
    if type(fn)~="function" then return end
    local ok,err=pcall(fn)
    if not ok then
        local message
        if ordinary(err) then message=startupRead(tostring,err) end
        pcall(AT.Say,label.." could not start: "..(type(message)=="string" and message or "native error"))
    end
end

local loader=CreateFrame("Frame")
local settingsReady,settingsStarting,loginReady,loginSeen
local eventReceipt,scriptReceipt,recoveryQueued={},false,false
local reconcile
local function setupSettings()
    if settingsReady then return true end
    if settingsStarting then return false end
    settingsStarting=true
    if type(AutoTrackDB) ~= "table" then AutoTrackDB = {} end
    if type(AutoTrackCharDB) ~= "table" then AutoTrackCharDB = {} end
    AT.db, AT.char = AutoTrackDB, AutoTrackCharDB
    safeInit("Shared Smart Buff settings", AT.MigrateSharedSmartBuffSettings)
    AT.db.routeStraightFallback = nil -- Retire the old saved fallback preference.
    AT.db.questHUDCompact = nil
    -- The replacement meter is the only XP display NQT can enable.
    AT.db.playerXPPercent,AT.db.playerXPPercentSize=nil,nil
    AT.db.companionEnabled = nil -- Retire the old optional desktop integration setting.
    local oldBarScale = AT.db.friendlyBarScale
    if type(oldBarScale)=="number" and oldBarScale>=60 and oldBarScale<=160 then
        if type(AT.db.friendlyBarWidth)~="number" then AT.db.friendlyBarWidth=math.floor(64*oldBarScale/100+.5) end
        if type(AT.db.friendlyBarHeight)~="number" then AT.db.friendlyBarHeight=math.floor(9*oldBarScale/100+.5) end
    end
    AT.db.friendlyBarScale=nil
    for k, v in pairs(defaults) do
        if type(AT.db[k]) ~= type(v) then AT.db[k] = v end
    end
    AT.db.friendlyNPCNameHeight=AT.NormalizeFriendlyNPCNameHeight(AT.db.friendlyNPCNameHeight)
    settingsReady,settingsStarting=true,false
    return true
end

local function startModules()
    if loginReady or not setupSettings() then return end
    -- The single accepted startup is marked before any module callback so
    -- reentrant, stale or repeated native events cannot initialize twice.
    loginReady=true
    if reconcile then reconcile() end
    safeInit("Quest tracking", AT.InitQuests)
    safeInit("Quest menus", AT.InitQuestMenus)
    safeInit("Target macro", AT.InitTarget)
    safeInit("Target portrait", AT.InitPortrait)
    safeInit("Minimap guidance", AT.InitQuestRoute)
    safeInit("Nexus Quest", AT.InitQuestHUD)
    safeInit("Nexus quest shares", AT.InitNexusSharedQuests)
    safeInit("Quest party sync", AT.InitQuestPartySync)
    safeInit("Quest party announcements", AT.InitRankQuestAnnouncements)
    safeInit("Map cursor coordinates", AT.InitMapCoordinates)
    safeInit("Quest leftover bag marks", AT.InitQuestLeftovers)
    safeInit("Bag quest links", AT.InitBagQuestLink)
    safeInit("Bag item locks", AT.InitBagItemLocks)
    safeInit("Bag item levels", AT.InitBagItemLevels)
    safeInit("Writ completion", AT.RefreshWritCompletion)
    safeInit("Quest-starting item alerts", AT.InitQuestStartItemAlert)
    safeInit("Openable clam alert", AT.InitClamButton)
    safeInit("Dungeons", AT.InitDungeonPosition)
    safeInit("Dungeon Finder Tools", AT.InitDungeonFinderTools)
    safeInit("Boss Target Marking", AT.InitBossTargetMarking)
    safeInit("Hunter Deadzone", AT.InitHunterDeadzone)
    safeInit("Hunter low ammo", AT.HunterAmmo and AT.HunterAmmo.Init)
    safeInit("Hunter ammo vendors", AT.InitHunterAmmoVendor)
    safeInit("Pet Bar", AT.InitPetBar)
    safeInit("Vendor Icons", AT.InitVendorIcons)
    safeInit("Enemy NPC PvP icon", AT.InitEnemyNPCPvPIcon)
    safeInit("Town Services", AT.RefreshTownServicesWindow)
    safeInit("Friendly nameplates", AT.InitFriendlyDisplay)
    safeInit("Smart Buff", AT.InitSmartBuff)
    safeInit("Druid Smart Shift", AT.InitSmartShift)
    safeInit("Druid Smart Innervate", AT.InitSmartInnervate)
    safeInit("Gatherer", AT.InitGatherer)
    safeInit("Gather profession reminder", AT.InitGatherProfessionReminder)
    safeInit("Gatherer route overlays", AT.InitGathererRouteOverlays)
    safeInit("Group escort confirmation", AT.InitEscortConfirm)
    safeInit("Character gear", AT.RefreshCharacterGear)
    safeInit("Character stats", AT.RefreshCharacterStats)
    safeInit("Player ILVL", AT.RefreshPlayerILVL)
    safeInit("Flight timer", AT.RefreshFlightTimer)
    safeInit("Kill-to-level counter", AT.RefreshKillToLevel)
    safeInit("Settings", AT.InitOptions)
end

local function onEvent(_,event,arg)
    if not ordinary(event) or type(event)~="string" then return end
    if event=="ADDON_LOADED" and ordinary(arg) and arg==name then
        if setupSettings() and (loginSeen or startupRead(IsLoggedIn)==true) then startModules() end
    elseif event=="PLAYER_LOGIN" then
        -- This native event itself proves the login phase; the addon's
        -- original file has loaded even if ADDON_LOADED was not received.
        loginSeen=true
        startModules()
    else return end
    if reconcile then reconcile() end
end

local function ownEvent(event,wanted)
    local current,known
    if type(loader.IsEventRegistered)=="function" then
        current,known=startupRead(loader.IsEventRegistered,loader,event)
        known=known and type(current)=="boolean"
    else current,known=eventReceipt[event]==true,true end
    if known and current==wanted then eventReceipt[event]=wanted or nil;return true end
    local accepted=startupWrite(wanted and loader.RegisterEvent or loader.UnregisterEvent,loader,event)
    if type(loader.IsEventRegistered)=="function" then
        local actual,readable=startupRead(loader.IsEventRegistered,loader,event)
        if readable and type(actual)=="boolean" then
            eventReceipt[event]=actual or nil
            return actual==wanted
        end
        return false
    end
    if accepted then eventReceipt[event]=wanted or nil end
    return accepted
end

local function ownScript()
    if type(loader.GetScript)=="function" then
        local current,known=startupRead(loader.GetScript,loader,"OnEvent")
        if known and current==onEvent then scriptReceipt=true;return true end
        if known and type(current)=="function" then return false end
        startupWrite(loader.SetScript,loader,"OnEvent",onEvent)
        local actual,observed=startupRead(loader.GetScript,loader,"OnEvent")
        scriptReceipt=observed and actual==onEvent
        return scriptReceipt
    end
    if not scriptReceipt then scriptReceipt=startupWrite(loader.SetScript,loader,"OnEvent",onEvent) end
    return scriptReceipt
end

local function loaded()
    local current,known=startupRead(C_AddOns and C_AddOns.IsAddOnLoaded,name)
    if not known or type(current)~="boolean" then current=startupRead(IsAddOnLoaded,name) end
    return current==true
end

local function retryOnce()
    -- At most one deferred native startup opportunity. No permanent timer
    -- or guess about whether the character has actually logged in.
    if recoveryQueued or loginReady or not C_Timer or type(C_Timer.After)~="function" then return end
    recoveryQueued=true
    startupWrite(C_Timer.After,.2,function()
        if not settingsReady and loaded() then setupSettings() end
        if settingsReady and startupRead(IsLoggedIn)==true then startModules() end
        if reconcile then reconcile() end
    end)
end

reconcile=function()
    local script=loginReady or ownScript()
    local addon=ownEvent("ADDON_LOADED",not settingsReady)
    local login=ownEvent("PLAYER_LOGIN",not loginReady)
    if not loginReady and (not script or not addon or not login) then retryOnce() end
end

-- Register both native lifecycle events before either can be missed.
-- Normal event ordering still initializes the exact prior sequence once.
reconcile()
