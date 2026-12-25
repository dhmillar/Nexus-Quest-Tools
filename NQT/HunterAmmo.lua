local _, AT = ...

local Ammo = {}
AT.HunterAmmo = Ammo

local DEFAULT_LIMIT, DEFAULT_SCALE = 200, 100
local PREVIEW_ICON = "Interface\\Icons\\INV_Ammo_Arrow_02"
local lastEquipped, dismissedID, watcher, badge, picture, number, border
local preview, dragging, eventLease
local eventAccepted, eventRetryAt = {}, nil

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g end
end

-- Distinguish an ordinary native nil (empty inventory slot) from a
-- missing, rejected or unreadable provider result. A failed observation
-- cannot corroborate exhaustion of the previous ammo item.
local function observe(fn, ...)
    if type(fn) ~= "function" then return nil, false end
    local ok, value = pcall(fn, ...)
    if not ok or not readable(value) then return nil, false end
    return value, true
end

local function finite(value)
    return readable(value) and type(value) == "number" and value == value and math.abs(value) < math.huge
end

local function stringValue(value)
    if readable(value) and type(value) == "string" and value ~= "" then return value end
end

local function positiveID(value)
    if finite(value) and value >= 1 and value == math.floor(value) then return value end
end

local function texture(value)
    return positiveID(value) or stringValue(value)
end

local function inventorySlot(name)
    -- Forever exposes slot discovery on C_PaperDollInfo. Older clients may
    -- have only the global, and some builds disable deprecation fallbacks.
    local slot = call(C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo, name)
    local function valid(value)
        return finite(value) and value >= 0 and value == math.floor(value)
    end
    if valid(slot) then return slot end
    slot = call(GetInventorySlotInfo, name)
    if valid(slot) then return slot end
end

local function equippedID(slot, link)
    local value, observed = observe(GetInventoryItemID, "player", slot)
    return positiveID(value) or (link and positiveID(tonumber(link:match("item:(%d+)")))), observed and value == nil
end

local function hunter()
    local _, class = call(UnitClass, "player")
    return stringValue(class) == "HUNTER"
end

local function inventoryCount(itemID)
    local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
    -- Exclude bank and charges; use the total for the selected ammo ID, not all arrows or bullets.
    local count = call(fn, itemID, false, false)
    if not finite(count) and fn ~= GetItemCount then count = call(GetItemCount, itemID, false, false) end
    if finite(count) and count >= 0 then return math.floor(count) end
end

local function ammoKind(itemClass, subclass)
    if not finite(itemClass) or not finite(subclass) or itemClass ~= 6 then return end
    if subclass == 2 then return "arrow" end
    if subclass == 3 then return "bullet" end
end

function Ammo.GetState()
    if not hunter() then return end
    local slot = inventorySlot("AmmoSlot")
    if slot == nil then return end

    local rangedSlot = inventorySlot("RangedSlot")
    local weaponID
    if finite(rangedSlot) and rangedSlot > 0 and rangedSlot ~= slot then
        weaponID = equippedID(rangedSlot, stringValue(call(GetInventoryItemLink, "player", rangedSlot)))
    end

    local rawLink, linkObserved = observe(GetInventoryItemLink, "player", slot)
    local rawTexture, textureObserved = observe(GetInventoryItemTexture, "player", slot)
    local link = stringValue(rawLink)
    local icon = texture(rawTexture)
    local id, readableID = equippedID(slot, link)
    if not id then
        -- Some clients return 1 for an empty slot. Never interpret it as one shot.
        -- Keep the last positively identified item only when exhaustion is corroborated
        -- and the same weapon is still equipped.
        local previous = lastEquipped
        if not readableID or not linkObserved or not textureObserved or rawLink ~= nil or rawTexture ~= nil or not previous or not weaponID
            or previous.weaponID ~= weaponID or inventoryCount(previous.itemID) ~= 0 then return end
        return {itemID=previous.itemID, count=0, name=previous.name, icon=previous.icon, kind=previous.kind}
    end

    local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    local _, _, _, _, itemIcon, itemClass, subclass = call(instant, id)
    local kind = ammoKind(itemClass, subclass)
    if finite(itemClass) and finite(subclass) and not kind then return end
    local equippedCount = call(GetInventoryItemCount, "player", slot)
    if not finite(equippedCount) or equippedCount < 0 then equippedCount = nil end
    local bagCount = inventoryCount(id)
    if not equippedCount and not bagCount then return end
    -- On different clients this count includes the equipped stack or omits it entirely.
    -- Taking the larger reading avoids double-counting the same stack.
    local count = math.max(math.floor(equippedCount or 0), bagCount or 0)
    local name = link and link:match("%[([^%]]+)%]")
    if not name then
        name = stringValue(call((C_Item and C_Item.GetItemNameByID) or GetItemInfo, id))
    end
    lastEquipped = {itemID=id, name=name, icon=icon or texture(itemIcon), kind=kind, weaponID=weaponID}
    return {itemID=id, count=count, name=name, icon=lastEquipped.icon, kind=kind}
end

local function setting(key, fallback, low, high)
    local value = AT.db and AT.db[key]
    if not finite(value) then value = fallback end
    return math.max(low, math.min(high, math.floor(value + 0.5)))
end

local function screen()
    return UIParent:GetWidth(), UIParent:GetHeight()
end

local function position(edge)
    local width, height = screen()
    if not finite(width) or not finite(height) or width <= 0 or height <= 0 then return end
    local coords = AT.db and AT.db.hunterAmmoAlertPosition
    local x, y = 0.54, 0.66
    if type(coords) == "table" and finite(coords.x) and finite(coords.y) then
        x, y = coords.x, coords.y
    end
    local function clamp(value, extent)
        local half = math.min(edge / 2, extent / 2)
        return math.max(half, math.min(extent - half, value * extent))
    end
    badge:ClearAllPoints()
    badge:SetPoint("CENTER", UIParent, "BOTTOMLEFT", clamp(x, width), clamp(y, height))
end

local function stopDragging()
    if not dragging then return end
    dragging = nil
    badge:StopMovingOrSizing()
    local width, height = screen()
    local x, y = badge:GetCenter()
    local left, bottom = UIParent:GetLeft(), UIParent:GetBottom()
    if AT.db and finite(x) and finite(y) and finite(width) and finite(height) and width > 0 and height > 0 then
        AT.db.hunterAmmoAlertPosition = {
            x = (x - (finite(left) and left or 0)) / width,
            y = (y - (finite(bottom) and bottom or 0)) / height,
        }
    end
end

local function hide()
    if not badge then return end
    stopDragging()
    badge:Hide()
end

local function setupBadge()
    if badge then return end
    badge = CreateFrame("Button", nil, UIParent)
    badge:SetFrameStrata("HIGH")
    badge:SetMovable(true)
    badge:EnableMouse(true)
    badge:SetClampedToScreen(true)
    badge:RegisterForDrag("LeftButton")
    badge:RegisterForClicks("RightButtonUp")
    badge:SetScript("OnDragStart", function() dragging = true; badge:StartMoving() end)
    badge:SetScript("OnDragStop", function() stopDragging(); Ammo.Refresh() end)
    badge:SetScript("OnClick", function(_, button)
        if button ~= "RightButton" then return end
        if preview then Ammo.SetPreview(false); return end
        if badge.itemID then dismissedID = badge.itemID end
        hide()
    end)
    badge:SetScript("OnEnter", function()
        if not GameTooltip then return end
        GameTooltip:SetOwner(badge, "ANCHOR_RIGHT")
        GameTooltip:AddLine(badge.title or "Low ammo")
        GameTooltip:AddLine("Drag to move. Right-click to dismiss.", .86, .86, .86, true)
        GameTooltip:Show()
    end)
    local function hideTooltip()
        if GameTooltip and GameTooltip:IsOwned(badge) then GameTooltip:Hide() end
    end
    badge:SetScript("OnLeave", hideTooltip)
    badge:SetScript("OnHide", hideTooltip)

    border = badge:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetColorTexture(.44, .25, .10, 1)
    picture = badge:CreateTexture(nil, "ARTWORK")
    picture:SetPoint("TOPLEFT", badge, "TOPLEFT", 2, -2)
    picture:SetPoint("BOTTOMRIGHT", badge, "BOTTOMRIGHT", -2, 2)
    picture:SetTexCoord(.06, .94, .06, .94)
    local shade = badge:CreateTexture(nil, "OVERLAY")
    shade:SetPoint("BOTTOMLEFT", badge, "BOTTOMLEFT", 2, 2)
    shade:SetPoint("BOTTOMRIGHT", badge, "BOTTOMRIGHT", -2, 2)
    shade:SetHeight(16)
    shade:SetColorTexture(.04, .02, .01, .8)
    number = badge:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    number:SetPoint("BOTTOM", badge, "BOTTOM", 0, 4)
    badge.countShade = shade
    badge:Hide()
end

local badgeEvents = {"PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "UNIT_INVENTORY_CHANGED",
    "PLAYER_EQUIPMENT_CHANGED", "GET_ITEM_INFO_RECEIVED", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED"}

local function eventWrite(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and readable(result) and result~=false
end

local function watchBadge(active, fromEvent)
    if active then
        if not eventLease then
            watcher = watcher or CreateFrame("Frame")
            local function onEvent(_, event, arg)
                if eventLease ~= onEvent or not stringValue(event) or not eventAccepted[event] then return end
                if event == "UNIT_INVENTORY_CHANGED" and stringValue(arg) ~= "player" then return end
                if event == "GET_ITEM_INFO_RECEIVED" and lastEquipped and positiveID(arg) ~= lastEquipped.itemID then return end
                Ammo.Refresh(true)
            end
            if not eventWrite(watcher.SetScript,watcher,"OnEvent",onEvent) then return end
            eventLease = onEvent
            eventAccepted,eventRetryAt={},nil
        end
        local missing
        for _,event in ipairs(badgeEvents) do if not eventAccepted[event] then missing=true;break end end
        if not missing then return end
        local now=call(GetTime)
        if eventRetryAt then
            if finite(now) then
                if type(eventRetryAt)=="number" and now<eventRetryAt then return end
            elseif fromEvent then return end
        end
        local refused=false
        for _,event in ipairs(badgeEvents) do
            if not eventAccepted[event] then
                if eventWrite(watcher.RegisterEvent,watcher,event) then eventAccepted[event]=true else refused=true end
            end
        end
        -- A partial native listener failure must not require toggling the
        -- widget. A fresh accepted native event rechecks missing receipts
        -- no more than twice per second, without creating a ticking job.
        eventRetryAt=refused and (finite(now) and now+.5 or true) or nil
    elseif eventLease then
        eventLease=nil;eventAccepted,eventRetryAt={},nil
        eventWrite(watcher.SetScript,watcher,"OnEvent",nil)
        for _,event in ipairs(badgeEvents) do eventWrite(watcher.UnregisterEvent,watcher,event) end
    end
end

function Ammo.Refresh(fromEvent)
    local db = AT.db
    local requested = db and db.enabled and db.hunterAmmoAlertEnabled
    local active = (requested or preview) and hunter()
    local enabled = requested and active
    -- Only the badge leases events. Nearby Ammo Vendor may still read GetState.
    watchBadge(active,fromEvent==true)
    if not preview and not enabled then
        dismissedID = nil
        hide()
        return
    end
    local state = Ammo.GetState()
    local limit = setting("hunterAmmoAlertThreshold", DEFAULT_LIMIT, 0, 99999)
    if state and (state.count > limit or (dismissedID and dismissedID ~= state.itemID)) then dismissedID = nil end
    if not preview and (not state or not state.icon or state.count > limit or dismissedID == state.itemID) then
        hide()
        return
    end

    setupBadge()
    local multiplier = setting("hunterAmmoAlertScale", DEFAULT_SCALE, 50, 200) / 100
    local edge = math.floor(46 * multiplier + .5)
    badge:SetSize(edge, edge)
    badge.countShade:SetHeight(math.floor(16 * multiplier + .5))
    local font = number:GetFont()
    if font then number:SetFont(font, math.floor(12 * multiplier + .5), "OUTLINE") end
    picture:SetTexture(state and state.icon or PREVIEW_ICON)
    number:SetText(state and tostring(state.count) or tostring(limit))
    badge.itemID = state and state.itemID
    local title = state and state.name
    badge.title = title and ("Low ammo: " .. title) or "Low ammo"
    if not dragging then position(edge) end
    badge:Show()
end

function Ammo.SetPreview(on)
    if (on == true) == (preview == true) then return end
    stopDragging()
    preview = on == true
    if preview then setupBadge() end
    if badge then badge:SetFrameStrata(preview and "TOOLTIP" or "HIGH") end
    Ammo.Refresh()
    if AT.OnHunterAmmoPreviewChanged then AT.OnHunterAmmoPreviewChanged() end
end

function Ammo.IsPreview()
    return preview == true
end

function Ammo.Init()
    if not eventLease then Ammo.Refresh() end
end
