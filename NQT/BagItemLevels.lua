local _, AT = ...
local buttons = setmetatable({}, {__mode = "k"})
local frames = setmetatable({}, {__mode = "k"})
local requested, pending = {}, {}
local generation = 0
local eventFrame, scheduled
local customCore, merchantFrame, merchantHooks
local bgrFrames=setmetatable({}, {__mode="k"})
local merchantEntries=setmetatable({}, {__mode="k"})
local merchantClosed=false

local function is(v, kind)
    return (not issecretvalue or not issecretvalue(v)) and type(v) == kind
end
local function call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
end
local function enabled()
    return AT.db and AT.db.enabled ~= false and AT.db.bagItemLevels == true
end
local function playerBag(bag)
    return is(bag, "number") and bag % 1 == 0 and
        (bag >= 0 and bag <= (NUM_BAG_SLOTS or 4) or
        Enum and Enum.BagIndex and bag == Enum.BagIndex.ReagentBag)
end
local gear = {
    INVTYPE_HEAD=true, INVTYPE_NECK=true, INVTYPE_SHOULDER=true, INVTYPE_BODY=true,
    INVTYPE_CHEST=true, INVTYPE_ROBE=true, INVTYPE_WAIST=true, INVTYPE_LEGS=true,
    INVTYPE_FEET=true, INVTYPE_WRIST=true, INVTYPE_HAND=true, INVTYPE_FINGER=true,
    INVTYPE_TRINKET=true, INVTYPE_CLOAK=true, INVTYPE_TABARD=true, INVTYPE_WEAPON=true,
    INVTYPE_SHIELD=true, INVTYPE_2HWEAPON=true, INVTYPE_WEAPONMAINHAND=true,
    INVTYPE_WEAPONOFFHAND=true, INVTYPE_HOLDABLE=true, INVTYPE_RANGED=true,
    INVTYPE_RANGEDRIGHT=true, INVTYPE_THROWN=true, INVTYPE_RELIC=true,
    INVTYPE_PROFESSION_TOOL=true, INVTYPE_PROFESSION_GEAR=true,
}
local function clear(entry)
    if entry.label then entry.label:Hide() end
end
local function itemColor(q)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c and is(c.r, "number") then return c.r, c.g, c.b end
    local r, g, b = call(C_Item and C_Item.GetItemQualityColor or GetItemQualityColor, q)
    if is(r, "number") and is(g, "number") and is(b, "number") then return r, g, b end
    return 1, 1, 1
end
local function render(button, entry)
    if not entry.level then clear(entry); return end
    if not entry.label then
        if call(InCombatLockdown) or type(button.CreateFontString) ~= "function" then return end
        local label = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall", 7)
        label:SetPoint("BOTTOM", button, "BOTTOM", 0, 2)
        label:SetJustifyH("CENTER")
        label:SetShadowColor(0, 0, 0, 1)
        label:SetShadowOffset(1, -1)
        entry.label = label
    end
    entry.label:SetText(entry.level)
    entry.label:SetTextColor(itemColor(entry.quality))
    entry.label:Show()
end
local function waitForData(itemID)
    if not is(itemID, "number") or itemID <= 0 then return end
    pending[itemID] = true
    if requested[itemID] then return end
    requested[itemID] = true
    call(C_Item and C_Item.RequestLoadItemDataByID, itemID)
end
local function paint(button)
    local entry = buttons[button]
    if not entry then return end
    if not enabled() or call(button.IsVisible, button) ~= true then clear(entry); return end
    local bag, slot = call(button.GetBagID, button), call(button.GetID, button)
    if not playerBag(bag) or not is(slot, "number") or slot <= 0 or slot % 1 ~= 0 then clear(entry); return end
    local info = call(C_Container and C_Container.GetContainerItemInfo, bag, slot)
    local link, quality, itemID
    if is(info, "table") then
        link, quality, itemID = info.hyperlink, info.quality, info.itemID
    else
        link = call(C_Container and C_Container.GetContainerItemLink or GetContainerItemLink, bag, slot)
        itemID = call(C_Container and C_Container.GetContainerItemID or GetContainerItemID, bag, slot)
    end
    if not is(link, "string") or not link:find("|Hitem:", 1, true) then
        if not is(link, "string") then waitForData(itemID) end
        clear(entry)
        return
    end
    if entry.generation == generation and entry.bag == bag and entry.slot == slot and entry.link == link then
        render(button, entry)
        return
    end
    entry.bag, entry.slot, entry.link = bag, slot, link
    entry.level, entry.quality, entry.generation = nil, nil, nil
    local exactID, _, _, equip = call(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant, link)
    itemID = is(exactID, "number") and exactID or itemID
    if not is(equip, "string") then waitForData(itemID); clear(entry); return end
    if not gear[equip] then entry.generation = generation; clear(entry); return end

    -- The live slot identifies the specific item; the link fallback preserves its bonus IDs.
    local location = call(ItemLocation and ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
    local level = location and call(C_Item and C_Item.GetCurrentItemLevel, location)
    if not is(level, "number") or level <= 0 then
        level = call(C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo, link)
    end
    if not is(quality, "number") or quality < 0 then
        local _, _, q = call(C_Item and C_Item.GetItemInfo or GetItemInfo, link)
        quality = q
    end
    if not is(level, "number") or level <= 0 or not is(quality, "number") or quality < 0 then
        waitForData(itemID); clear(entry); return
    end
    entry.level, entry.quality, entry.generation = level, quality, generation
    render(button, entry)
end
local function visit(button)
    if not button or type(button.GetBagID) ~= "function" or type(button.GetID) ~= "function" then return end
    if not buttons[button] then
        if call(InCombatLockdown) then return end
        buttons[button] = {}
        if hooksecurefunc and type(button.Update) == "function" then
            pcall(hooksecurefunc, button, "Update", paint)
        end
        if type(button.HookScript) == "function" then
            pcall(button.HookScript, button, "OnShow", paint)
            pcall(button.HookScript, button, "OnHide", function(b) clear(buttons[b]) end)
        end
    end
    paint(button)
end
local function refreshFrame(frame)
    if call(frame.IsVisible, frame) ~= true then return end
    if type(frame.EnumerateValidItems) == "function" then
        for _, button in frame:EnumerateValidItems() do visit(button) end
    end
    local name = call(frame.GetName, frame)
    if is(name, "string") then
        for i = 1, 160 do
            local b = _G[name .. "Item" .. i]
            if b and call(b.IsVisible, b) == true then visit(b) end
        end
    end
end
local function visitFrame(frame)
    if not frame then return end
    if not frames[frame] and not call(InCombatLockdown) then
        local refresh = function() if enabled() then refreshFrame(frame) end end
        local hooked = hooksecurefunc and type(frame.UpdateItems) == "function" and
            pcall(hooksecurefunc, frame, "UpdateItems", refresh)
        if type(frame.HookScript) == "function" then
            hooked = pcall(frame.HookScript, frame, "OnShow", refresh) or hooked
        end
        if hooked then frames[frame] = true end
    end
    refreshFrame(frame)
end
local function refreshSoon()
    if scheduled or not enabled() then return end
    scheduled = true
    local function run() scheduled = nil; AT.RefreshBagItemLevels() end
    if C_Timer and C_Timer.After then C_Timer.After(0, run) else run() end
end
local function visitCustomBags()
    local q = _G.EnhanceQoL
    local bags = q and q.Bags
    local core = bags and bags.Core
    if core and core ~= customCore and not call(InCombatLockdown) and hooksecurefunc and
        type(core.AssignStableButtonsToLayout) == "function" and
        pcall(hooksecurefunc, core, "AssignStableButtonsToLayout", refreshSoon) then
        customCore = core
    end
    local root = _G.BagsMainFrame
    if root and not frames[root] and not call(InCombatLockdown) and type(root.HookScript) == "function" then
        frames[root] = pcall(root.HookScript, root, "OnShow", refreshSoon)
    end
    local state = bags and bags.variables and bags.variables.state
    local grid = state and state.itemButtonsByBag
    if type(grid) ~= "table" then return end
    for bag, row in pairs(grid) do
        if playerBag(bag) and type(row) == "table" then
            for slot, button in pairs(row) do
                if button and call(button.GetBagID, button) == bag and call(button.GetID, button) == slot then
                    visit(button)
                end
            end
        end
    end
end
local function clearMerchant()
    for _,entry in pairs(merchantEntries) do clear(entry) end
end
local function paintMerchant()
    local frame=_G.MerchantFrame
    if not enabled() or merchantClosed or not frame or call(frame.IsShown,frame)~=true or frame.selectedTab~=1 then
        clearMerchant()
        return
    end
    local perPage,count=MERCHANT_ITEMS_PER_PAGE,call(GetMerchantNumItems)
    if not is(perPage,"number") or perPage<1 or perPage>50 or not is(count,"number") or count<1 then clearMerchant();return end
    local seen={}
    for slot=1,perPage do
        local button=_G["MerchantItem"..slot.."ItemButton"]
        local index=button and call(button.GetID,button)
        if button and call(button.IsShown,button)==true and is(index,"number") and index>=1 and index<=count then
            seen[button]=true
            local entry=merchantEntries[button] or {}
            merchantEntries[button]=entry
            local link=call(GetMerchantItemLink,index)
            local itemID=call(GetMerchantItemID,index)
            entry.level=nil
            if is(link,"string") and link:find("|Hitem:",1,true) then
                local id,_,_,equip=call(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
                itemID=is(id,"number") and id or itemID
                if not is(equip,"string") then waitForData(itemID)
                elseif gear[equip] then
                    local _,_,q=call(C_Item and C_Item.GetItemInfo or GetItemInfo,link)
                    local level=call(C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,link)
                    if is(q,"number") and q>=2 and is(level,"number") and level>0 then
                        entry.level,entry.quality=level,q
                    elseif not is(q,"number") or (q>=2 and not is(level,"number")) then waitForData(itemID) end
                end
            else waitForData(itemID) end
            render(button,entry)
        end
    end
    for button,entry in pairs(merchantEntries) do if not seen[button] then clear(entry) end end
end
local function hookMerchant()
    local frame=_G.MerchantFrame
    if frame and frame~=merchantFrame and type(frame.HookScript)=="function" then
        pcall(frame.HookScript,frame,"OnHide",clearMerchant)
        merchantFrame=frame
    end
    if hooksecurefunc and not merchantHooks and type(_G.MerchantFrame_UpdateMerchantInfo)=="function" then
        local ok=pcall(hooksecurefunc,"MerchantFrame_UpdateMerchantInfo",refreshSoon)
        if type(_G.MerchantFrame_UpdateBuybackInfo)=="function" then
            pcall(hooksecurefunc,"MerchantFrame_UpdateBuybackInfo",clearMerchant)
        end
        merchantHooks=ok
    end
end
function AT.RefreshBagItemLevels()
    if not enabled() then
        pending, requested = {}, {}
        for _, entry in pairs(buttons) do clear(entry) end
        clearMerchant()
        return
    end
    pending = {}
    visitFrame(_G.ContainerFrameCombinedBags)
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do visitFrame(_G["ContainerFrame" .. i]) end
    visitCustomBags()
    if AT.VisitBaganatorBackpacks and AT.VisitBaganatorBagButtons then
        AT.VisitBaganatorBackpacks(function(frame)
            if bgrFrames[frame] or call(InCombatLockdown) then return end
            local hooked=hooksecurefunc and type(frame.OnFinished)=="function" and
                pcall(hooksecurefunc,frame,"OnFinished",refreshSoon)
            if type(frame.HookScript)=="function" then
                hooked=pcall(frame.HookScript,frame,"OnShow",refreshSoon) or hooked
            end
            bgrFrames[frame]=hooked or nil
        end)
        AT.VisitBaganatorBagButtons(visit)
    end
    paintMerchant()
end
function AT.InitBagItemLevels()
    if eventFrame then return end
    eventFrame = CreateFrame("Frame")
    for _, event in ipairs({"ADDON_LOADED", "BAG_OPEN", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED",
        "PLAYER_ENTERING_WORLD", "GET_ITEM_INFO_RECEIVED", "ITEM_DATA_LOAD_RESULT", "PLAYER_LEVEL_UP",
        "MERCHANT_SHOW","MERCHANT_CLOSED","MERCHANT_UPDATE"}) do
        pcall(eventFrame.RegisterEvent, eventFrame, event)
    end
    eventFrame:SetScript("OnEvent", function(_, event, itemID)
        if event=="MERCHANT_CLOSED" then merchantClosed=true;clearMerchant();return end
        if event=="MERCHANT_SHOW" then merchantClosed=false;hookMerchant() end
        if not enabled() then return end
        if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
            if not is(itemID, "number") or not pending[itemID] then return end
        elseif event == "PLAYER_LEVEL_UP" or event == "PLAYER_ENTERING_WORLD" then
            generation = generation + 1
            requested = {}
        end
        refreshSoon()
    end)
    AT.RefreshBagItemLevels()
end

