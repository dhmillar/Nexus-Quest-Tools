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
    playerXPPercent = false,
    playerXPPercentSize = 12,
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
    nextMobHint = true,
    reacquireEachPress = false,
    showQuestRoute = true,
    showQuestFlightAdvice = true,
    vendorIcons = true,
    vendorIconsExpandNPCs = false,
    townServicesAlwaysShow = false,
    townServicesOpacity = 98,
    townServicesScale = 100,
    townServicesDock = false,
    vendorIconSize = 34,
    friendlyNPCNameSize = 10,
    friendlyNames = false,
    enemyPlayerNames = false,
    enemyThreatPercent = false,
    corpseLootPlates = true,
    corpseLootIconSize = 42,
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
    petBarExtendedRange = false,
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
    smartShiftBear = true,
    smartShiftCat = false,
    gathererEnabled = false,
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
    safeInit("Town Services", AT.RefreshTownServicesWindow)
    safeInit("Friendly nameplates", AT.InitFriendlyDisplay)
    safeInit("Enemy threat percentage", AT.RefreshEnemyThreatPercent)
    safeInit("Corpse loot plates", AT.RefreshCorpseLootPlates)
    safeInit("Smart Buff", AT.InitSmartBuff)
    safeInit("Druid Smart Shift", AT.InitSmartShift)
    safeInit("Gatherer", AT.InitGatherer)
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
