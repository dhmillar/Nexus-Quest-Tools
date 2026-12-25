local _, AT = ...

local Ammo = {}
AT.HunterAmmo = Ammo

local DEFAULT_LIMIT, DEFAULT_SCALE = 200, 100
local PREVIEW_ICON = "Interface\\Icons\\INV_Ammo_Arrow_02"
local lastEquipped, dismissedID, watcher, badge, picture, number, border
local preview, dragging, pendingStop, eventLease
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

local function eventWrite(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and readable(result) and result~=false
end

local function near(a,b)
    return finite(a) and finite(b) and math.abs(a-b)<.01
end

local function ownSize(frame,w,h)
    local have=type(frame.GetWidth)=="function" and type(frame.GetHeight)=="function"
    if have and near(call(frame.GetWidth,frame),w) and near(call(frame.GetHeight,frame),h) then return true end
    if not eventWrite(frame.SetSize,frame,w,h) then return false end
    return not have or near(call(frame.GetWidth,frame),w) and near(call(frame.GetHeight,frame),h)
end

local function ownHeight(frame,h)
    local have=type(frame.GetHeight)=="function"
    if have and near(call(frame.GetHeight,frame),h) then return true end
    if not eventWrite(frame.SetHeight,frame,h) then return false end
    return not have or near(call(frame.GetHeight,frame),h)
end

local function ownText(value)
    local have=type(number.GetText)=="function"
    if have and stringValue(call(number.GetText,number))==value then return true end
    if not eventWrite(number.SetText,number,value) then return false end
    return not have or stringValue(call(number.GetText,number))==value
end

local function sameTexture(a,b)
    if not texture(a) or not texture(b) then return false end
    if type(a)=="string" and type(b)=="string" then
        return a:lower():gsub("/","\\")==b:lower():gsub("/","\\")
    end
    return a==b
end

local function ownTexture(value)
    local have=type(picture.GetTexture)=="function"
    if have and sameTexture(call(picture.GetTexture,picture),value) then return true end
    if type(picture.SetTexture)~="function" then return false end
    local ok,result=pcall(picture.SetTexture,picture,value)
    if not ok or not readable(result) or result==false then return false end
    if not have then return true end
    local current=call(picture.GetTexture,picture)
    if sameTexture(current,value) then return true end
    -- Native path strings may normalize to file IDs. Only an explicit
    -- successful SetTexture and a positive file ID can corroborate that case.
    return result==true and stringValue(value)~=nil and positiveID(current)~=nil
end

local function ownFont(size)
    local font,prior,flags=call(number.GetFont,number)
    if not stringValue(font) then return false end
    if near(prior,size) and readable(flags) and flags=="OUTLINE" then return true end
    if not eventWrite(number.SetFont,number,font,size,"OUTLINE") then return false end
    local after,newSize,newFlags=call(number.GetFont,number)
    if not stringValue(after) or after~=font or not readable(newSize) or not readable(newFlags) then return false end
    -- Older native/mock contracts expose the font path only.
    if readable(prior) and prior==nil and newSize==nil then return true end
    return near(newSize,size) and (newFlags=="OUTLINE" or newFlags==nil)
end

local function ownShown(wanted)
    if not badge then return false end
    if type(badge.IsShown)=="function" then
        local current=call(badge.IsShown,badge)
        if readable(current) and current==wanted then return true end
    end
    if not eventWrite(wanted and badge.Show or badge.Hide,badge) then return false end
    if type(badge.IsShown)=="function" then
        local current=call(badge.IsShown,badge)
        return readable(current) and current==wanted
    end
    return true
end
local function screen()
    if not UIParent then return end
    return call(UIParent.GetWidth,UIParent), call(UIParent.GetHeight,UIParent)
end

local function position(edge)
    local width, height = screen()
    if not finite(width) or not finite(height) or width <= 0 or height <= 0 then return false end
    local coords = AT.db and AT.db.hunterAmmoAlertPosition
    local x, y = 0.54, 0.66
    if readable(coords) and type(coords) == "table" and finite(coords.x) and finite(coords.y) then
        x, y = coords.x, coords.y
    end
    local function clamp(value, extent)
        local half = math.min(edge / 2, extent / 2)
        return math.max(half, math.min(extent - half, value * extent))
    end
    x,y=clamp(x,width),clamp(y,height)
    local have=type(badge.GetPoint)=="function" and type(badge.GetNumPoints)=="function"
    local function anchored()
        if not have then return nil end
        local count=call(badge.GetNumPoints,badge)
        if not finite(count) then return nil end
        if count~=1 then return false end
        local ok,a,b,c,d,e=pcall(badge.GetPoint,badge,1)
        if not(ok and readable(a) and readable(b) and readable(c) and finite(d) and finite(e)) then return nil end
        return a=="CENTER" and rawequal(b,UIParent) and c=="BOTTOMLEFT" and near(d,x) and near(e,y)
    end
    local current=anchored()
    if current then return true end
    if have and current==nil then return false end
    if not eventWrite(badge.ClearAllPoints,badge) or not eventWrite(badge.SetPoint,badge,"CENTER",UIParent,"BOTTOMLEFT",x,y) then return false end
    return not have or anchored()==true
end

local function stopDragging()
    if not dragging and not pendingStop then return true end
    local wasDragging=dragging
    if not eventWrite(badge.StopMovingOrSizing,badge) then pendingStop=true;return false end
    pendingStop,dragging=nil,nil
    if not wasDragging then return true end
    local width, height = screen()
    local x, y = call(badge.GetCenter,badge)
    local left, bottom = UIParent and call(UIParent.GetLeft,UIParent), UIParent and call(UIParent.GetBottom,UIParent)
    if AT.db and finite(x) and finite(y) and finite(width) and finite(height) and width > 0 and height > 0 then
        AT.db.hunterAmmoAlertPosition = {
            x = (x - (finite(left) and left or 0)) / width,
            y = (y - (finite(bottom) and bottom or 0)) / height,
        }
    end
    return true
end

local function hide()
    if not badge then return end
    stopDragging()
    badge.itemID,badge.title=nil,nil
    ownShown(false)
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
    badge:SetScript("OnDragStart",function()
        if pendingStop and not stopDragging() then return end
        if eventWrite(badge.StartMoving,badge) then dragging=true
        else
            -- A refused native write may still have started the exact own
            -- frame. Stop that attempted movement without persisting it.
            pendingStop=true;stopDragging()
        end
    end)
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
    if pendingStop and not stopDragging() then badge.itemID,badge.title=nil,nil;ownShown(false);return end
    local multiplier = setting("hunterAmmoAlertScale", DEFAULT_SCALE, 50, 200) / 100
    local edge = math.floor(46 * multiplier + .5)
    local drawable=ownSize(badge,edge,edge)
        and ownHeight(badge.countShade,math.floor(16*multiplier+.5))
        and ownFont(math.floor(12*multiplier+.5))
        and ownTexture(state and state.icon or PREVIEW_ICON)
        and ownText(state and tostring(state.count) or tostring(limit))
    if not drawable or (not dragging and not position(edge)) then hide();return end
    badge.itemID=state and state.itemID
    local title=state and state.name
    badge.title=title and ("Low ammo: " .. title) or "Low ammo"
    if not ownShown(true) then hide() end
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
