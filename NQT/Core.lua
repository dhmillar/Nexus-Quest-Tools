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
    companionEnabled = false,
    playerILVLEnabled = false,
    playerILVLFloating = false,
    flightTimerEnabled = true,
    writCompletion = false,
    playerXPPercent = false,
    playerXPPercentSize = 12,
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
    smartBuffEnabled = false,
    smartBuffIconOnly = false,
    smartBuffHunterAspect = "hawk",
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

function AT.Say(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage("|cff39dcceNexus Quest Tools:|r " .. tostring(message))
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

-- Optional desktop exporter. Never load it on a fresh/default-off profile.
function AT.RefreshCompanion()
    local want=AT.db and AT.db.enabled==true and AT.db.companionEnabled==true
    local bridge=NQTCompanionBridge
    if want and (not bridge or bridge.version~=2) then
        local load=C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
        if type(load)=="function" then pcall(load,"NQTCompanionExport") end
        bridge=NQTCompanionBridge
    end
    if not bridge or bridge.version~=2 or type(bridge.SetManagedEnabled)~="function" then
        return not want, "Install or enable NQT Companion Snapshot Export, then reload WoW."
    end
    bridge.GetReadyTurnIn=want and AT.GetReadyQuestTurnInPoint or nil
    if want and AT.GetObservedQuestObjectiveSpots then
        bridge.GetObjectiveLocations=AT.GetObservedQuestObjectiveSpots
    else
        bridge.GetObjectiveLocations=nil
    end
    local ok,result=pcall(bridge.SetManagedEnabled,want)
    if not ok or result~=true then return false,"The Companion signal could not start. Reload WoW and check AddOns." end
    return true
end

function AT.GetCompanionStatus()
    if not AT.db.companionEnabled then return "Live sync is off." end
    if not AT.db.enabled then return "Live sync is paused with Nexus Quest Tools." end
    local bridge=NQTCompanionBridge
    if bridge and bridge.version==2 and type(bridge.IsEnabled)=="function" and bridge.IsEnabled() then
        return "Signal on. Open NQT Companion from your desktop."
    end
    return "Exporter not available. Enable NQT Companion Snapshot Export in AddOns."
end

local function safeInit(label, fn)
    if not fn then return end
    local ok, err = pcall(fn)
    if not ok then AT.Say(label .. " could not start: " .. tostring(err)) end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, arg)
    if event == "ADDON_LOADED" and arg == name then
        self:UnregisterEvent("ADDON_LOADED")
        if type(AutoTrackDB) ~= "table" then AutoTrackDB = {} end
        if type(AutoTrackCharDB) ~= "table" then AutoTrackCharDB = {} end
        AT.db, AT.char = AutoTrackDB, AutoTrackCharDB
        safeInit("Shared Smart Buff settings", AT.MigrateSharedSmartBuffSettings)
        AT.db.routeStraightFallback = nil -- Retire the old saved fallback preference.
        AT.db.questHUDCompact = nil
        local oldBarScale = AT.db.friendlyBarScale
        if type(oldBarScale)=="number" and oldBarScale>=60 and oldBarScale<=160 then
            if type(AT.db.friendlyBarWidth)~="number" then AT.db.friendlyBarWidth=math.floor(64*oldBarScale/100+.5) end
            if type(AT.db.friendlyBarHeight)~="number" then AT.db.friendlyBarHeight=math.floor(9*oldBarScale/100+.5) end
        end
        AT.db.friendlyBarScale=nil
        for k, v in pairs(defaults) do
            if type(AT.db[k]) ~= type(v) then AT.db[k] = v end
        end
        self:RegisterEvent("PLAYER_LOGIN")
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        safeInit("Quest tracking", AT.InitQuests)
        safeInit("Quest menus", AT.InitQuestMenus)
        safeInit("Target macro", AT.InitTarget)
        safeInit("Target portrait", AT.InitPortrait)
        safeInit("Minimap guidance", AT.InitQuestRoute)
        safeInit("Rank Quest", AT.InitQuestHUD)
        safeInit("Quest party sync", AT.InitQuestPartySync)
        safeInit("Quest party announcements", AT.InitRankQuestAnnouncements)
        safeInit("Map cursor coordinates", AT.InitMapCoordinates)
        safeInit("Quest leftover bag marks", AT.InitQuestLeftovers)
        safeInit("Bag quest links", AT.InitBagQuestLink)
        safeInit("Bag item locks", AT.InitBagItemLocks)
        safeInit("Bag item levels", AT.InitBagItemLevels)
        safeInit("Writ completion", AT.RefreshWritCompletion)
        safeInit("Quest-starting item alerts", AT.InitQuestStartItemAlert)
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
        safeInit("Smart Buff", AT.InitSmartBuff)
        safeInit("Companion", AT.RefreshCompanion)
        safeInit("Player ILVL", AT.RefreshPlayerILVL)
        safeInit("Flight timer", AT.RefreshFlightTimer)
        safeInit("Settings", AT.InitOptions)
    end
end)
