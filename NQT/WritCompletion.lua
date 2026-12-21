local _, AT = ...

-- The Forever facts and guide catalog agree on all 150 exact item/quest pairs:
-- item 264011 explicitly starts 94004; 264012..264160 pair with 94212..94360.
-- Neither the sealed packs nor the original Argent Dawn writs use these IDs.
local function itemID(value)
    if issecretvalue and issecretvalue(value) then return end
    if type(value) == "number" then
        if value > 0 and value < math.huge and value % 1 == 0 then return value end
    elseif type(value) == "string" then
        return tonumber(value:match("|Hitem:(%d+)[:|]") or value:match("^item:(%d+):") or value:match("^item:(%d+)$"))
    end
end

local function questID(item)
    item = itemID(item)
    if item == 264011 then return 94004 end
    if item and item >= 264012 and item <= 264160 then return item - 169800 end
end

local function call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a,b,c end
end

local function enabled()
    return AT.db and AT.db.enabled ~= false and AT.db.writCompletion == true
end

local function completed(item)
    if not enabled() then return false end
    local q = questID(item)
    if not q then return false end
    local flag = call(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, q)
    return (not issecretvalue or not issecretvalue(flag)) and flag == true
end

local overlays = setmetatable({}, {__mode="k"})
local hooked = setmetatable({}, {__mode="k"})
local tooltips = setmetatable({}, {__mode="k"})
local tooltipLine = "Already Completed"
local cleanTexture = "Interface\\AddOns\\NQT\\WritBlocked.tga"
local eventFrame, scheduled, tooltipProcessor, classicHook
local running=false
local queueRefresh

local function hook(obj, method, callback)
    return obj and type(obj[method])=="function" and hooksecurefunc and pcall(hooksecurefunc,obj,method,callback)
end

local function hide(owner)
    local overlay = owner and overlays[owner]
    if overlay then overlay:Hide() end
end

local function hideFromHook(owner)
    if enabled() then hide(owner) end
end

local function paint(owner, icon, item)
    if not owner then return end
    if not icon or not completed(item) or call(owner.IsVisible,owner)~=true or call(icon.IsShown,icon)==false then
        hide(owner);return
    end
    local overlay = overlays[owner]
    if not overlay then
        if call(InCombatLockdown) or type(owner.CreateTexture)~="function" then return end
        overlay = owner:CreateTexture(nil,"OVERLAY",nil,7)
        overlay:SetTexture(cleanTexture)
        overlays[owner] = overlay
    end
    overlay:ClearAllPoints()
    overlay:SetAllPoints(icon)
    overlay:Show()
end

local function paintBag(button)
    if not enabled() then return end
    local bag,slot=call(button.GetBagID,button),call(button.GetID,button)
    if type(bag)~="number" or bag%1~=0 or type(slot)~="number" or slot<1 or slot%1~=0
        or not (bag>=0 and bag<=(NUM_BAG_SLOTS or 4) or (Enum and Enum.BagIndex and bag==Enum.BagIndex.ReagentBag)) then
        hide(button);return
    end
    local id=call(C_Container and C_Container.GetContainerItemID,bag,slot)
    if not id then
        local info=call(C_Container and C_Container.GetContainerItemInfo,bag,slot)
        id=type(info)=="table" and (info.itemID or info.hyperlink)
    end
    if not id then id=call(C_Container and C_Container.GetContainerItemLink or GetContainerItemLink,bag,slot) end
    local name=call(button.GetName,button)
    local icon=button.icon or button.Icon or (name and _G[name.."IconTexture"])
    paint(button,icon,id)
end

local function visitBag(button)
    if not button or type(button.GetBagID)~="function" or type(button.GetID)~="function" then return end
    if not hooked[button] and not call(InCombatLockdown) then
        hooked[button]=true
        hook(button,"Update",paintBag)
        if type(button.HookScript)=="function" then
            pcall(button.HookScript,button,"OnShow",paintBag)
            pcall(button.HookScript,button,"OnHide",hideFromHook)
        end
    end
    paintBag(button)
end

local function visitBagFrame(frame)
    if not frame then return end
    if not hooked[frame] and not call(InCombatLockdown) then
        hooked[frame]=true
        hook(frame,"UpdateItems",queueRefresh)
        if type(frame.HookScript)=="function" then pcall(frame.HookScript,frame,"OnShow",queueRefresh) end
    end
    if call(frame.IsVisible,frame)~=true then return end
    if type(frame.EnumerateValidItems)=="function" then
        for _,button in frame:EnumerateValidItems() do visitBag(button) end
    end
    local name=call(frame.GetName,frame)
    if type(name)=="string" then
        for i=1,160 do
            local b=_G[name.."Item"..i]
            if b and call(b.IsVisible,b)==true then visitBag(b) end
        end
    end
end

local function refreshBags()
    visitBagFrame(_G.ContainerFrameCombinedBags)
    for i=1,(NUM_CONTAINER_FRAMES or 13) do visitBagFrame(_G["ContainerFrame"..i]) end
    if AT.VisitBaganatorBackpacks and AT.VisitBaganatorBagButtons then
        AT.VisitBaganatorBackpacks(function(frame)
            if hooked[frame] or call(InCombatLockdown) then return end
            hooked[frame]=true; hook(frame,"OnFinished",queueRefresh)
        end)
        AT.VisitBaganatorBagButtons(visitBag)
    end
    local q=_G.EnhanceQoL
    local bags=q and q.Bags
    local core=bags and bags.Core
    if core and not hooked[core] and not call(InCombatLockdown) then
        hooked[core]=hook(core,"AssignStableButtonsToLayout",queueRefresh) and true or nil
    end
    local state=bags and bags.variables and bags.variables.state
    for bag,row in pairs(state and state.itemButtonsByBag or {}) do
        if type(row)=="table" then
            for slot,button in pairs(row) do
                if button and call(button.GetBagID,button)==bag and call(button.GetID,button)==slot then visitBag(button) end
            end
        end
    end
end

local function addTooltip(tooltip, id)
    if not enabled() or (tooltip~=_G.GameTooltip and tooltip~=_G.ItemRefTooltip) then return end
    local _, link=call(tooltip.GetItem,tooltip)
    local linked=itemID(link)
    id=itemID(id)
    if linked and id and linked~=id then return end
    id=linked or id
    if not completed(id) or tooltips[tooltip]==id or type(tooltip.AddLine)~="function" then return end
    tooltip:AddLine(tooltipLine,1,.24,.25)
    tooltips[tooltip]=id
end

local function hookTooltips()
    for _,tip in pairs({_G.GameTooltip,_G.ItemRefTooltip}) do
        if not hooked[tip] then
            hooked[tip]=true
            if type(tip.HookScript)=="function" then
                pcall(tip.HookScript,tip,"OnTooltipCleared",function(t) tooltips[t]=nil end)
                pcall(tip.HookScript,tip,"OnTooltipSetItem",addTooltip)
            end
            hook(tip,"SetBagItem",function(t,b,s)
                if enabled() then addTooltip(t,call(C_Container and C_Container.GetContainerItemID,b,s)) end
            end)
            hook(tip,"SetAuctionItem",function(t,kind,index)
                if enabled() then addTooltip(t,call(_G.GetAuctionItemLink,kind,index)) end
            end)
            hook(tip,"SetItemKey",function(t,key)
                if enabled() then addTooltip(t,type(key)=="table" and key.itemID or key) end
            end)
            hook(tip,"SetHyperlink",addTooltip)
        end
    end
    if not tooltipProcessor and TooltipDataProcessor and Enum and Enum.TooltipDataType
        and Enum.TooltipDataType.Item and type(TooltipDataProcessor.AddTooltipPostCall)=="function" then
        tooltipProcessor=pcall(TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Item,function(t,data)
            if enabled() then addTooltip(t,type(data)=="table" and data.id) end
        end)
    end
end

local classicIcons = setmetatable({}, {__mode="k"})
local modernOwners = setmetatable({}, {__mode="k"})
local function clearAuction()
    for owner in pairs(classicIcons) do hide(owner) end
    for owner in pairs(modernOwners) do hide(owner) end
end

local function watchHide(frame, callback)
    if type(frame.HookScript)=="function" then
        pcall(frame.HookScript,frame,"OnHide",function(owner)
            if enabled() then callback(owner) end
        end)
    end
end

local function refreshClassicAuction()
    local browse=_G.AuctionFrameBrowse
    if not browse or call(browse.IsVisible,browse)~=true then
        for owner in pairs(classicIcons) do hide(owner) end
        return
    end
    if not hooked[browse] then
        hooked[browse]=true
        watchHide(browse,function() for owner in pairs(classicIcons) do hide(owner) end end)
    end
    if not classicHook and hooksecurefunc and type(_G.AuctionFrameBrowse_Update)=="function" then
        classicHook=pcall(hooksecurefunc,"AuctionFrameBrowse_Update",function()
            if not enabled() then return end
            -- A native row can already hold a different item before the queued
            -- sweep. Drop its old cue immediately; only fresh evidence repaints.
            for owner in pairs(classicIcons) do hide(owner) end
            queueRefresh()
        end)
    end
    local offset=call(_G.FauxScrollFrame_GetOffset,_G.BrowseScrollFrame)
    local count=call(_G.GetNumAuctionItems,"list")
    local max=NUM_BROWSE_TO_DISPLAY or 8
    if type(offset)~="number" or offset<0 or type(count)~="number" or max<1 or max>40 then
        for owner in pairs(classicIcons) do hide(owner) end
        return
    end
    for i=1,max do
        local key="BrowseButton"..i
        local row,owner=_G[key],_G[key.."Item"]
        if owner then
            classicIcons[owner]=true
            local id
            if row and call(row.IsVisible,row)==true and offset+i<=count then
                id=call(_G.GetAuctionItemLink,"list",offset+i)
            end
            paint(owner,_G[key.."ItemIconTexture"] or owner.Icon or owner.icon,id)
        end
    end
end

local function readable(v)
    return not issecretvalue or not issecretvalue(v)
end

local function hasPending(v)
    return not readable(v) or v~=nil
end

local function rowKey(rowData)
    if readable(rowData) and type(rowData)=="table" then return rowData.itemKey end
end

local function keyID(key)
    if readable(key) and type(key)=="table" then return itemID(key.itemID) end
end

local function paintCell(cell,itemKey)
    if not enabled() then return end
    if hasPending(cell.pendingItemID) then hide(cell);return end
    local id=keyID(itemKey)
    if not questID(id) or id~=keyID(rowKey(cell.rowData)) then hide(cell);return end
    -- Stock blanks the row label when a key is pending, but may leave the old
    -- icon in place. Hiding the pooled cell resets pendingItemID, not the label.
    -- The native label is only a render-readiness signal, never item identity.
    local label=cell.Text
    if not readable(label) or not label then hide(cell);return end
    local rendered=call(label.GetText,label)
    if not readable(rendered) or type(rendered)~="string" or rendered=="" then hide(cell);return end
    paint(cell,cell.Icon,id)
end

local function visitCells(row,depth)
    if type(row.UpdateDisplay)=="function" and type(row.ClearDisplay)=="function" and row.Icon then
        modernOwners[row]=true
        if not hooked[row] and not call(InCombatLockdown) then
            hooked[row]=true
            hook(row,"UpdateDisplay",paintCell)
            hook(row,"ClearDisplay",hideFromHook)
            hook(row,"Populate",function(cell,data)
                if enabled() then paintCell(cell,rowKey(data)) end
            end)
            watchHide(row,hide)
        end
        paintCell(row,rowKey(row.rowData))
    elseif depth>0 and type(row.GetChildren)=="function" then
        for _,child in ipairs({row:GetChildren()}) do visitCells(child,depth-1) end
    end
end

local function visitList(list)
    local scroll=list and list.ScrollBox
    if not scroll or call(list.IsVisible,list)~=true then return end
    if not hooked[list] and not call(InCombatLockdown) then
        hooked[list]=true
        hook(list,"RefreshScrollFrame",queueRefresh)
        hook(list,"OnScrollBoxScroll",queueRefresh)
        if type(list.HookScript)=="function" then pcall(list.HookScript,list,"OnShow",queueRefresh) end
        if ScrollUtil and type(ScrollUtil.AddInitializedFrameCallback)=="function" then
            pcall(ScrollUtil.AddInitializedFrameCallback,scroll,queueRefresh,nil,false)
        end
    end
    if type(scroll.ForEachFrame)=="function" then
        scroll:ForEachFrame(function(row) visitCells(row,2) end)
    end
end

local function paintDisplay(display)
    if not enabled() then return end
    local button=display.ItemButton
    if not button then return end
    modernOwners[button]=true
    -- SetItemKey can leave the last listing's link and icon visible until
    -- the selected item's metadata loads; never mark the previous listing.
    if hasPending(display.pendingItemKey) then hide(button);return end
    paint(button,button.icon or button.Icon,call(display.GetItemID,display) or call(display.GetItemLink,display))
end

local function visitDisplay(display)
    if not display or not display.ItemButton then return end
    if not hooked[display] and not call(InCombatLockdown) then
        hooked[display]=true
        hook(display,"SetItemInternal",paintDisplay)
        hook(display,"SetItemKey",paintDisplay)
        hook(display,"Reset",function(d) if enabled() then hide(d.ItemButton) end end)
        watchHide(display,function(d) hide(d.ItemButton) end)
    end
    paintDisplay(display)
end

local function refreshModernAuction()
    local frame=_G.AuctionHouseFrame
    if not frame or call(frame.IsVisible,frame)~=true then
        for owner in pairs(modernOwners) do hide(owner) end
        return
    end
    if not hooked[frame] and not call(InCombatLockdown) then
        hooked[frame]=true
        hook(frame,"SetDisplayMode",queueRefresh)
        watchHide(frame,clearAuction)
    end
    for _,section in pairs({frame.BrowseResultsFrame,frame.ItemBuyFrame,frame.CommoditiesBuyFrame,frame.AuctionsFrame}) do
        if call(section.IsVisible,section)==true then
            visitList(section.ItemList)
            visitDisplay(section.ItemDisplay)
        elseif section.ItemDisplay then hide(section.ItemDisplay.ItemButton) end
    end
end

local function cancelRefresh()
    local old=scheduled
    scheduled=nil
    if old and old.timer then call(old.timer.Cancel,old.timer) end
end

queueRefresh=function()
    if scheduled or not running or not enabled() then return end
    local ticket={}
    scheduled=ticket
    local function run()
        if scheduled~=ticket then return end
        scheduled=nil
        if not running or not enabled() then return end
        hookTooltips()
        refreshBags()
        refreshClassicAuction()
        refreshModernAuction()
    end
    if C_Timer and type(C_Timer.NewTimer)=="function" then ticket.timer=C_Timer.NewTimer(0,run)
    elseif C_Timer and type(C_Timer.After)=="function" then C_Timer.After(0,run)
    else run() end
end

local events={"ADDON_LOADED","BAG_OPEN","BAG_UPDATE_DELAYED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED",
    "QUEST_LOG_UPDATE","QUEST_TURNED_IN","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","AUCTION_ITEM_LIST_UPDATE",
    "AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED","ITEM_SEARCH_RESULTS_UPDATED",
    "ITEM_KEY_ITEM_INFO_RECEIVED"}

function AT.RefreshWritCompletion()
    if not enabled() then
        cancelRefresh()
        if not running then return end
        running=false
        if eventFrame then eventFrame:UnregisterAllEvents() end
        for owner in pairs(overlays) do hide(owner) end
        for tip in pairs(tooltips) do call(tip.Hide,tip);tooltips[tip]=nil end
        return
    end
    if not eventFrame then
        eventFrame=CreateFrame("Frame")
        eventFrame:SetScript("OnEvent",function(_,event)
            if not running or not enabled() then return end
            if event=="AUCTION_HOUSE_CLOSED" then clearAuction();return end
            queueRefresh()
        end)
    end
    if not running then
        running=true
        for _,event in ipairs(events) do pcall(eventFrame.RegisterEvent,eventFrame,event) end
    end
    queueRefresh()
end
