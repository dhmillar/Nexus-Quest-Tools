local _, NQT = ...
-- Only load the learning/display logic on Forever. Stay idle outside a taxi request or ride.
local function safe(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if not ok then return end
    if type(issecretvalue) == "function" and issecretvalue(value) then return end
    return value
end

local interface = type(GetBuildInfo) == "function" and select(4, GetBuildInfo())
if not ((WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT)
        or (type(interface) == "number" and interface >= 16000 and interface < 16100)) then return end

local function id(n)
    if type(issecretvalue) == "function" and issecretvalue(n) then return false end
    return type(n) == "number" and n > 0 and n <= 10000000 and n == math.floor(n)
end
local function clock()
    return safe(GetTimePreciseSec) or safe(GetTime)
end
local function onTaxi()
    return safe(UnitOnTaxi, "player")
end
local function faction()
    local v = safe(UnitFactionGroup, "player")
    if v == "Alliance" or v == "Horde" then return v end
end
local build = tostring(select(2, GetBuildInfo()))
local function speed()
    local legacy = type(Constants) == "table" and Constants.LegacyConsts
    local tree = type(legacy) == "table" and legacy.LEGACY_TREE_ADVENTURE_ID
    if not id(tree) or type(C_Traits) ~= "table" then return end
    local config = safe(C_Traits.GetConfigIDByTreeID, tree)
    if not id(config) then return end
    local node = safe(C_Traits.GetNodeInfo, config, 110300)
    local rank = type(node) == "table" and node.activeRank
    if type(issecretvalue) == "function" and issecretvalue(rank) then return end
    if rank == 0 then return 1, 0 end
    if rank == 1 then return 1 / 1.2, 1 end
end

local frame = CreateFrame("Frame")
local status, routeText, timeText
local current, pending, trip, dormant
local lastHook, earlyHook, hookedMap
local function enabled() return not NQT.db or NQT.db.enabled ~= false end
local progress = 0
local function textTime(n)
    n = math.max(0, math.ceil(n))
    return string.format("%d:%02d", math.floor(n / 60), n % 60)
end
local function construct()
    if status then return end
    status = CreateFrame("StatusBar", "NQTFlightCountdown", UIParent)
    status:SetSize(316, 23)
    status:SetPoint("TOP", UIParent, "TOP", 0, -108)
    status:SetFrameStrata("HIGH")
    status:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    status:SetStatusBarColor(0.15, 0.55, 0.64, 0.94)
    status:SetMinMaxValues(0, 1)
    status:EnableMouse(false)
    local bg = status:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.04, 0.08, 0.11, 0.91)
    routeText = status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    routeText:SetPoint("LEFT", status, "LEFT", 8, 0)
    routeText:SetWidth(215)
    routeText:SetJustifyH("LEFT")
    timeText = status:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    timeText:SetPoint("RIGHT", status, "RIGHT", -8, 0)
    status:Hide()
end
local function draw(t)
    if not trip then return end
    construct()
    if not status:IsShown() then status:Show() end
    local elapsed = math.max(0, t - trip.since)
    local name = trip.fromName and trip.toName and (trip.fromName .. "  →  " .. trip.toName)
        or trip.toName or "Flight path"
    if trip.duration and elapsed < trip.duration then
        status:SetValue(elapsed / trip.duration)
        routeText:SetText(name .. (trip.community and "  (measured)" or ""))
        timeText:SetText(textTime(trip.duration - elapsed))
    else
        status:SetValue(trip.duration and 1 or 0)
        routeText:SetText(name)
        if trip.early then
            timeText:SetText("Landing early")
        elseif trip.duration then
            timeText:SetText("Arriving…")
        else
            timeText:SetText("Timing " .. textTime(elapsed))
        end
    end
    if type(NQT.UpdateTaxiTimerCompatibility) == "function" then
        pcall(NQT.UpdateTaxiTimerCompatibility, true)
    end
end

local function db(create)
    local root = AutoTrackDB
    if type(root) ~= "table" then return end
    local rows = root.foreverTaxiTimes
    if type(rows) ~= "table" and create then
        rows = { index = 0, byRoute = {} }
        root.foreverTaxiTimes = rows
    end
    if type(rows) == "table" and type(rows.byRoute) == "table" then return rows end
end

local function minutes(v)
    return type(v) == "number" and v >= 5 and v <= 5400
end
local function lookup(tr)
    if not tr.key then return end
    local rows = db(false)
    local item = rows and rows.byRoute[tr.key]
    if type(item) == "table" then
        local v = {}
        if minutes(item.a) then v[#v+1] = item.a end
        if minutes(item.b) then v[#v+1] = item.b end
        if minutes(item.c) then v[#v+1] = item.c end
        if #v > 0 then
            table.sort(v)
            return #v == 2 and (v[1] + v[2]) / 2 or v[math.ceil(#v / 2)]
        end
    end
    local side = NQT.ForeverTaxiMeasured and NQT.ForeverTaxiMeasured[tr.side]
    local group = side and side[tr.from]
    local observed = group and group[tr.to]
    if minutes(observed) then return observed * tr.factor, true end
end

local function store(tr, elapsed)
    if not (tr.key and tr.confirmed and not tr.cancelled and minutes(elapsed)) then return end
    -- Never pool trips interrupted by loading, early landing, death or a speed-mode change.
    local _, boost = speed()
    if boost ~= tr.boost or faction() ~= tr.side or safe(UnitIsDeadOrGhost, "player") ~= false then return end
    local rows = db(true)
    if not rows then return end
    local previous = rows.byRoute[tr.key]
    local index = type(rows.index) == "number" and rows.index or 0
    index = index + 1
    rows.index = index
    rows.byRoute[tr.key] = {
        a = math.floor(elapsed * 10 + 0.5) / 10,
        b = type(previous) == "table" and previous.a or nil,
        c = type(previous) == "table" and previous.b or nil,
        used = index,
    }
    if not previous then
        local size, oldestKey, oldest = 0, nil, index
        for k, entry in pairs(rows.byRoute) do
            size = size + 1
            local visit = type(entry) == "table" and tonumber(entry.used) or 0
            if k ~= tr.key and visit < oldest then oldestKey, oldest = k, visit end
        end
        if size > 640 and oldestKey then rows.byRoute[oldestKey] = nil end
    end
end

local function endTrip()
    trip, pending, dormant = nil, nil, nil
    if status and status:IsShown() then status:Hide() end
    if type(NQT.UpdateTaxiTimerCompatibility) == "function" then
        pcall(NQT.UpdateTaxiTimerCompatibility, false)
    end
    frame:SetScript("OnUpdate", nil)
end

local function tick(_, elapsed)
    progress = progress + elapsed
    if progress < 0.15 then return end
    progress = 0
    local t = clock()
    if not t or not enabled() then endTrip(); return end
    local taxi = onTaxi()
    if not trip then
        if not pending then endTrip(); return end
        if t - pending.at > 6 then
            -- A third-party confirmation may defer boarding. Stop polling and retain
            -- only a short event-bound receipt, never display or write for a no-op.
            dormant, pending = pending, nil
            frame:SetScript("OnUpdate", nil)
            return
        end
        if taxi ~= true then return end
        -- The clock is monotonic. Confirmation comes only from a true taxi state.
        trip = pending
        trip.since = trip.lostAt or t
        trip.confirmed = true
        if not trip.cancelled then trip.duration, trip.community = lookup(trip) end
        pending = nil
    end
    if type(trip.since) ~= "number" or t - trip.since > 5500 then endTrip(); return end
    if taxi == true then
        trip.absent = nil
        draw(t)
    elseif taxi == false then
        if not trip.absent then trip.absent = t end
        if t - trip.absent >= 0.45 then
            if trip.gainedAt and math.abs(trip.gainedAt - trip.absent) < 1.25 then
                store(trip, trip.absent - trip.since)
            end
            endTrip()
        end
    end
end

local function armTicks()
    progress = 0
    frame:SetScript("OnUpdate", tick)
    tick(frame, 0.15)
end

local function snapshot()
    local getMap = FlightMapFrame and FlightMapFrame.GetMapID
    local map = safe(getMap, FlightMapFrame)
    if not id(map) then map = safe(GetTaxiMapID) end
    if not id(map) or type(C_TaxiMap) ~= "table" then return end
    local list = safe(C_TaxiMap.GetAllTaxiNodes, map)
    if type(list) ~= "table" then return end
    local slots, origin, originName, seen = {}, nil, nil, {}
    if #list > 512 then return end
    for _, raw in ipairs(list) do
        if type(raw) == "table" and id(raw.slotIndex) and raw.slotIndex <= 512 and id(raw.nodeID)
            and type(raw.name) == "string"
            and not (type(issecretvalue) == "function" and issecretvalue(raw.name))
            and #raw.name > 0 and #raw.name <= 160 then
            local slot = raw.slotIndex
            if seen[slot] then return end
            seen[slot] = true
            local state = raw.state
            if type(issecretvalue) == "function" and issecretvalue(state) then state = nil end
            slots[slot] = { id = raw.nodeID, name = raw.name, state = state }
            if state == 0 or safe(TaxiNodeGetType, slot) == "CURRENT" then
                if origin then return end
                origin, originName = raw.nodeID, raw.name
            end
        end
    end
    if not origin then return end
    for slot, dst in pairs(slots) do
        if dst.id ~= origin and (dst.state == 1 or safe(TaxiNodeGetType, slot) == "REACHABLE") then
            local n = safe(GetNumRoutes, slot)
            if id(n) and n <= 32 then
                local ids = { origin }
                local ok = true
                for k = 2, n do
                    local hop = safe(TaxiGetNodeSlot, slot, k, true)
                    local node = slots[hop]
                    if not node or node.id == ids[#ids] or node.id == dst.id then ok = false; break end
                    ids[#ids+1] = node.id
                end
                if ok then
                    ids[#ids+1] = dst.id
                    dst.chain = table.concat(ids, ">")
                end
            end
            dst.reachable = true
        end
    end
    current = { origin = origin, originName = originName, slots = slots, at = clock() }
end

local function take(slot)
    if not enabled() or not id(slot) or trip or pending then return end
    local t = clock()
    if not t then return end
    -- Prefer a still-open taxi read. The stock call may have closed the map before
    -- this secure post-hook; the most recent verified open/close snapshot then wins.
    if not current or not current.closed then snapshot() end
    local map = current
    if not map or not map.at or (map.closed and t - map.closed > 1.5) then return end
    local dst = map.slots[slot]
    if not (dst and dst.reachable and dst.id ~= map.origin) then return end
    local side = faction()
    local factor, boost = speed()
    local key = side and factor and dst.chain and id(tonumber(build))
        and table.concat({build, side, boost, dst.chain}, ":") or nil
    pending = { at=t, from=map.origin, fromName=map.originName, to=dst.id, toName=dst.name,
        side=side, factor=factor, boost=boost, key=key, lostAt=onTaxi()==true and t or nil }
    current, dormant = nil, nil
    armTicks()
end

local function getHooks()
    if type(hooksecurefunc) ~= "function" then return end
    if type(TakeTaxiNode) == "function" and TakeTaxiNode ~= lastHook then
        local ok = pcall(hooksecurefunc, "TakeTaxiNode", take)
        if ok then lastHook = TakeTaxiNode end
    end
    if FlightMapFrame and hookedMap ~= FlightMapFrame and type(FlightMapFrame.SetMapID) == "function" then
        local ok = pcall(hooksecurefunc, FlightMapFrame, "SetMapID", function()
            if enabled() and current and not current.closed then snapshot() end
        end)
        if ok then hookedMap = FlightMapFrame end
    end
    if not earlyHook and type(TaxiRequestEarlyLanding) == "function" then
        local ok = pcall(hooksecurefunc, "TaxiRequestEarlyLanding", function()
            if trip then trip.cancelled, trip.early, trip.duration = true, true, nil end
            if pending then pending.cancelled, pending.early = true, true end
            if dormant then dormant.cancelled, dormant.early = true, true end
        end)
        if ok then earlyHook = true end
    end
end

frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" or event == "ADDON_LOADED" then
        getHooks()
    elseif event == "TAXIMAP_OPENED" then
        getHooks()
        current, dormant = nil, nil
        if enabled() then snapshot() end
    elseif event == "TAXI_NODE_STATUS_CHANGED" then
        if enabled() and current and not current.closed then snapshot() end
    elseif event == "TAXIMAP_CLOSED" then
        if current then current.closed = clock() end
    elseif event == "PLAYER_CONTROL_LOST" then
        if not enabled() or onTaxi() ~= true then return end
        local t = clock()
        if not t then return end
        if not pending and dormant and t - dormant.at <= 40 then
            pending, dormant = dormant, nil
            pending.at = t
            pending.lostAt = t
            armTicks()
        elseif pending then
            pending.lostAt = t
            tick(frame, 0.15)
        end
    elseif event == "PLAYER_CONTROL_GAINED" then
        if trip then
            trip.gainedAt = clock()
            tick(frame, 0.15)
        end
    elseif event == "PLAYER_ENTERING_WORLD" then
        if enabled() and onTaxi() == true and not trip and not pending then
            -- Mid-flight reload: no proven departure, so don't learn or fabricate.
            local t = clock()
            if t then trip = { since=t, cancelled=true }; armTicks() end
        end
    elseif event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_DEAD" then
        current = nil
        endTrip()
    end
end)
for _, event in ipairs({"PLAYER_LOGIN","ADDON_LOADED","TAXIMAP_OPENED",
    "TAXIMAP_CLOSED","TAXI_NODE_STATUS_CHANGED","PLAYER_CONTROL_LOST","PLAYER_CONTROL_GAINED",
    "PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_DEAD"}) do
    pcall(frame.RegisterEvent, frame, event)
end
