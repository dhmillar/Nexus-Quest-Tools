local _, AT = ...
local buttons = setmetatable({}, {__mode = "k"})
local frames = setmetatable({}, {__mode = "k"})
local requested, pending, merchantPending = {}, {}, {}
local generation,requestPass = 0,0
local eventFrame, scheduled, merchantScheduled
local customCore,merchantHost,merchantHooks
local merchantWatched=setmetatable({},{__mode="k"})
local running=false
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
    if entry.label and call(entry.label.IsShown, entry.label) ~= false then entry.label:Hide() end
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
    if entry.paintedLevel~=entry.level then
        entry.label:SetText(entry.level)
        entry.paintedLevel=entry.level
    end
    local r,g,b=itemColor(entry.quality)
    if not (is(r,"number") and is(g,"number") and is(b,"number")) then r,g,b=1,1,1 end
    if entry.paintedR~=r or entry.paintedG~=g or entry.paintedB~=b then
        entry.label:SetTextColor(r,g,b)
        entry.paintedR,entry.paintedG,entry.paintedB=r,g,b
    end
    if call(entry.label.IsShown,entry.label)~=true then entry.label:Show() end
end
local function requestClock()
    local t=call(GetTime)
    if is(t,"number") and t==t and t>=0 and t<math.huge then return t end
end
local function failRequest(itemID,previous,t)
    requested[itemID]={accepted=false,at=t,pass=requestPass,
        failures=math.min(4,(previous and previous.failures or 0)+1)}
end
local function waitForData(itemID,forMerchant)
    if not is(itemID,"number") or itemID<=0 or itemID>2147483647 or itemID%1~=0 then return end
    local waiting=forMerchant and merchantPending or pending
    waiting[itemID]=true
    local t,previous=requestClock(),requested[itemID]
    if previous then
        -- A native accepted request is shared by all item widgets. Retry
        -- only on a later real refresh after an explicit rejection or a
        -- sufficiently old still-unfilled receipt, never in an event loop.
        if previous.accepted then
            if t==nil then return end
            if previous.at==nil then previous.at=t;return end
            if t>=previous.at and t-previous.at<10 then return end
        else
            local delay=math.min(4,.5*2^math.max(0,previous.failures-1))
            if t~=nil and previous.at~=nil then
                if t>=previous.at and t-previous.at<delay then return end
            elseif previous.pass==requestPass then return end
        end
    end
    local request=C_Item and C_Item.RequestLoadItemDataByID
    local ok,result=false,nil
    if type(request)=="function" then ok,result=pcall(request,itemID) end
    if ok and (not issecretvalue or not issecretvalue(result)) and result~=false then
        requested[itemID]={accepted=true,at=t,pass=requestPass,failures=previous and previous.failures or 0}
    else failRequest(itemID,previous,t) end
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
        local function repaint(b)
            if enabled() then paint(b) end
        end
        if hooksecurefunc and type(button.Update) == "function" then
            pcall(hooksecurefunc, button, "Update", repaint)
        end
        if type(button.HookScript) == "function" then
            pcall(button.HookScript, button, "OnShow", repaint)
            pcall(button.HookScript, button, "OnHide", function(b)
                if enabled() then clear(buttons[b]) end
            end)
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
local function cancelRefresh()
    local old=scheduled
    scheduled=nil
    if old and old.timer then call(old.timer.Cancel,old.timer) end
end
local function cancelMerchantRefresh()
    local old=merchantScheduled
    merchantScheduled=nil
    if old and old.timer then call(old.timer.Cancel,old.timer) end
end
-- Schedule only after the native layout stack, with separate owned
-- tickets for the bag and merchant views. A rejected/late timer must
-- never leave either refresh permanently queued or publish stale rows.
local function deferRefresh(merchant,host,refresh)
    local function get() if merchant then return merchantScheduled end;return scheduled end
    local function set(v) if merchant then merchantScheduled=v else scheduled=v end end
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local ticket={host=host}
        set(ticket)
        local function run()
            if get()~=ticket then return end
            set(nil)
            refresh()
        end
        local ok,result=pcall(fn,0,run)
        if get()~=ticket then return true end -- synchronous timer callback already completed
        if ok and (not issecretvalue or not issecretvalue(result)) and result~=false then
            if not needsCancel then return true end
            local valid,canCancel=pcall(function()return result and type(result.Cancel)=="function" end)
            if valid and canCancel then ticket.timer=result;return true end
        end
        set(nil)
        return false
    end
    if not C_Timer then return false end
    return arm(C_Timer.NewTimer,true) or arm(C_Timer.After,false)
end
local function refreshSoon()
    if scheduled or not enabled() then return end
    local previousMerchant=merchantScheduled
    local accepted=deferRefresh(false,nil,function()
        if enabled() then AT.RefreshBagItemLevels() end
    end)
    -- The broader bag pass includes the merchant only after it is accepted.
    -- A rejected scheduler must preserve the still-owned merchant callback;
    -- a synchronous completion or new callback may already replaced it.
    if accepted and previousMerchant and merchantScheduled==previousMerchant then cancelMerchantRefresh() end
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
    merchantPending={}
    for _,entry in pairs(merchantEntries) do clear(entry) end
end
local function merchantRow(frame,slot,button,perPage)
    local page=frame.page
    if not is(page,"number") or page<1 or page%1~=0 or not is(perPage,"number")
        or perPage<1 or perPage>50 or perPage%1~=0 or not button
        or not is(button.hasItem,"boolean") or not button.hasItem
        or call(button.IsVisible,button)~=true then return end
    local index=call(button.GetID,button)
    if not is(index,"number") or index~=(page-1)*perPage+slot then return end
    local link=button.link
    if not is(link,"string") then link=nil end
    return index,link
end
local function paintMerchant()
    merchantPending={}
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
        local index,boundLink=merchantRow(frame,slot,button,perPage)
        if index and index<=count then
            seen[button]=true
            local entry=merchantEntries[button] or {}
            merchantEntries[button]=entry
            local link=call(GetMerchantItemLink,index)
            local itemID=call(GetMerchantItemID,index)
            entry.level,entry.host,entry.slot,entry.index,entry.link=nil,frame,slot,index,boundLink
            if boundLink and is(link,"string") and link==boundLink and link:find("|Hitem:",1,true) then
                local id,_,_,equip=call(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
                if is(id,"number") and is(itemID,"number") and id~=itemID then
                    clear(entry)
                elseif not is(equip,"string") then waitForData(is(id,"number") and id or itemID,true)
                elseif gear[equip] then
                    local _,_,q=call(C_Item and C_Item.GetItemInfo or GetItemInfo,link)
                    local level=call(C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,link)
                    if is(q,"number") and q>=2 and is(level,"number") and level>0 then
                        entry.level,entry.quality=level,q
                    elseif not is(q,"number") or (q>=2 and not is(level,"number")) then waitForData(itemID,true) end
                end
            else
                if not boundLink or not is(link,"string") then waitForData(itemID,true) end
            end
            render(button,entry)
        end
    end
    for button,entry in pairs(merchantEntries) do if not seen[button] then clear(entry) end end
end
local function merchantLayoutChanged()
    if not running or not enabled() or merchantClosed then return end
    local host=_G.MerchantFrame
    if not host or call(host.IsShown,host)~=true or host.selectedTab~=1 then return end
    -- Native already rebound the row index and item link. Remove only old
    -- labels whose visible stock owners changed, then paint just the vendor.
    for button,entry in pairs(merchantEntries) do
        if entry.label and call(entry.label.IsShown,entry.label)==true then
            local index,link=merchantRow(host,entry.slot,button,MERCHANT_ITEMS_PER_PAGE)
            if entry.host~=host or _G["MerchantItem"..entry.slot.."ItemButton"]~=button
                or not index or index~=entry.index or not link or link~=entry.link then clear(entry) end
        end
    end
    if merchantScheduled and merchantScheduled.host~=host then cancelMerchantRefresh() end
    if scheduled or merchantScheduled then return end
    deferRefresh(true,host,function()
        if running and enabled() and _G.MerchantFrame==host then requestPass=requestPass+1;paintMerchant() end
    end)
end
local function hookMerchant(frame)
    if call(InCombatLockdown)==true then return end
    if frame and not merchantWatched[frame] and type(frame.HookScript)=="function" then
        merchantWatched[frame]=pcall(frame.HookScript,frame,"OnHide",function(owned)
            if enabled() and owned==merchantHost and owned==_G.MerchantFrame then
                cancelMerchantRefresh();clearMerchant()
            end
        end) or nil
    end
    if hooksecurefunc and not merchantHooks and type(_G.MerchantFrame_UpdateMerchantInfo)=="function" then
        local ok=pcall(hooksecurefunc,"MerchantFrame_UpdateMerchantInfo",merchantLayoutChanged)
        if type(_G.MerchantFrame_UpdateBuybackInfo)=="function" then
            pcall(hooksecurefunc,"MerchantFrame_UpdateBuybackInfo",function()
                if enabled() then cancelMerchantRefresh();clearMerchant() end
            end)
        end
        merchantHooks=ok
    end
end
local events={"ADDON_LOADED","BAG_OPEN","BAG_UPDATE_DELAYED","PLAYER_REGEN_ENABLED",
    "PLAYER_ENTERING_WORLD","GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT","PLAYER_LEVEL_UP",
    "MERCHANT_SHOW","MERCHANT_CLOSED","MERCHANT_UPDATE"}
local function syncLifecycle(want)
    if not eventFrame or running==want then return end
    running=want
    cancelRefresh()
    cancelMerchantRefresh()
    for _,event in ipairs(events) do
        call(want and eventFrame.RegisterEvent or eventFrame.UnregisterEvent,eventFrame,event)
    end
    if want then
        -- Same hyperlink can gain a new effective level while we were off.
        generation=generation+1
        merchantClosed=false
    else merchantHost=nil end
end
local function refreshMerchantHost()
    local host=_G.MerchantFrame
    if host~=merchantHost then
        cancelMerchantRefresh()
        clearMerchant()
        merchantHost=host
    end
    if host and not merchantClosed and call(host.IsShown,host)==true then hookMerchant(host) end
end
function AT.RefreshBagItemLevels()
    local want=enabled() and true or false
    syncLifecycle(want)
    if not want then
        pending, requested = {}, {}
        for _, entry in pairs(buttons) do clear(entry) end
        clearMerchant()
        return
    end
    requestPass=requestPass+1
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
    refreshMerchantHost()
    cancelMerchantRefresh()
    paintMerchant()
end
function AT.InitBagItemLevels()
    if eventFrame then return end
    eventFrame = CreateFrame("Frame")
    eventFrame:SetScript("OnEvent", function(_, event, itemID, success)
        if not enabled() then return end
        if event=="MERCHANT_CLOSED" then merchantClosed=true;cancelMerchantRefresh();clearMerchant();return end
        if event=="MERCHANT_SHOW" then merchantClosed=false end
        if event=="MERCHANT_SHOW" or event=="MERCHANT_UPDATE" then
            refreshMerchantHost()
            merchantLayoutChanged()
            return
        end
        if event == "GET_ITEM_INFO_RECEIVED" or event == "ITEM_DATA_LOAD_RESULT" then
            if is(itemID,"number") and is(success,"boolean") then
                local previous=requested[itemID]
                if success==false then
                    if previous and previous.accepted then failRequest(itemID,previous,requestClock()) end
                    -- Nothing new to render, and a failed result is not
                    -- a fresh native bag/merchant observation to retry on.
                    return
                elseif previous and previous.accepted then previous.failures=0 end
            end
            if is(itemID,"number") and pending[itemID] then refreshSoon()
            elseif is(itemID,"number") and merchantPending[itemID] then merchantLayoutChanged() end
            return
        elseif event == "PLAYER_LEVEL_UP" or event == "PLAYER_ENTERING_WORLD" then
            generation = generation + 1
            requested = {}
        end
        refreshSoon()
    end)
    AT.RefreshBagItemLevels()
end

