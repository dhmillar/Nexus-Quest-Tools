local _, AT = ...
local buttons = setmetatable({}, {__mode = "k"})
local frames = setmetatable({}, {__mode = "k"})
local requested, pending, merchantPending = {}, {}, {}
local generation,requestPass = 0,0
local eventFrame, scheduled, merchantScheduled, recoveryListening
local customCore,merchantHost,merchantHooks
local merchantWatched=setmetatable({},{__mode="k"})
local running=false
local syncLifecycle,metadataListening
local eventAccepted,eventRetry={},{}
local lastAuditAt,lastAuditClock,lastAuditGetter
local requestTrimAt,requestTrimClock
local bgrFrames=setmetatable({}, {__mode="k"})
local merchantEntries=setmetatable({}, {__mode="k"})
local merchantClosed=false

local function plain(v)return not issecretvalue or not issecretvalue(v)end
local function ordinary(v)if plain(v) then return v end end
local function is(v,kind)return plain(v) and type(v)==kind end
local function call(fn,...)
    if not plain(fn) or type(fn)~="function" then return end
    local ok,a,b,c,d=pcall(fn,...)
    if ok then return ordinary(a),ordinary(b),ordinary(c),ordinary(d) end
end
local function accepted(fn,...)
    if not plain(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and plain(result) and result~=false
end
local function member(frame,key)
    if not plain(frame) or type(frame)~="table" then return false end
    local ok,value=pcall(function()return frame[key]end)
    return ok and plain(value),value
end
local function flag(frame,key,expected)
    local known,fn=member(frame,key)
    return known and (fn==nil or type(fn)=="function" and call(fn,frame)==expected)
end
local function frameAvailable(frame)
    return flag(frame,"IsForbidden",false) and flag(frame,"CanBeAccessedInContext",true)
end
local function writable(frame)
    local lock=call(InCombatLockdown)
    return (lock==false or lock==true) and frameAvailable(frame) and flag(frame,"CanChangeProtectedState",true)
        and (lock==false or flag(frame,"IsProtected",false))
end
local function observed(frame,key,expected)
    local known,fn=member(frame,key)
    if not known then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,frame)
    if not ok or not plain(value) then return false end
    if key=="GetText" then return (type(value)=="string" or type(value)=="number") and tostring(value)==tostring(expected) end
    return value==expected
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
    if not entry or not entry.label then return true end
    local label=entry.label
    if not frameAvailable(entry.owner) or not writable(label) then entry.pendingClear=true;return false end
    if call(label.IsShown,label)==false or accepted(label.Hide,label) and observed(label,"IsShown",false) then
        entry.pendingClear=nil;return true
    end
    -- An ordinary writable own label may independently clear stale text
    -- if its Hide operation was refused. Never modify native item art.
    if accepted(label.SetText,label,"") and observed(label,"GetText","") then entry.paintedLevel=nil;entry.pendingClear=nil;return true end
    entry.pendingClear=true;return false
end
local function itemColor(q)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c and is(c.r, "number") then return c.r, c.g, c.b end
    local r, g, b = call(C_Item and C_Item.GetItemQualityColor or GetItemQualityColor, q)
    if is(r, "number") and is(g, "number") and is(b, "number") then return r, g, b end
    return 1, 1, 1
end
local function labelAttached(label,owner)
    local known,fn=member(label,"GetParent")
    return known and (fn==nil or type(fn)=="function" and rawequal(call(fn,label),owner))
end
local function labelPointMatches(label,owner)
    local known,fn=member(label,"GetPoint")
    if not known then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local ok,a,b,c,x,y=pcall(fn,label,1)
    return ok and plain(a) and plain(b) and plain(c) and is(x,"number") and is(y,"number")
        and a=="BOTTOM" and rawequal(b,owner) and c=="BOTTOM" and math.abs(x)<=.01 and math.abs(y-2)<=.01
end
local function anchorLabel(label,owner)
    local known,clear=member(label,"ClearAllPoints")
    if not known or clear~=nil and not accepted(clear,label) then return false end
    return accepted(label.SetPoint,label,"BOTTOM",owner,"BOTTOM",0,2) and labelPointMatches(label,owner)
end
local function render(button,entry)
    entry.owner=button
    if not entry.level or not frameAvailable(button) then clear(entry);return end
    if not entry.label then
        if call(InCombatLockdown)~=false or not writable(button) or type(button.CreateFontString)~="function" then return end
        local label=entry.labelDraft or call(button.CreateFontString,button,nil,"OVERLAY","NumberFontNormalSmall",7)
        if not label or not writable(label) then return end
        entry.labelDraft=label
        if not labelAttached(label,button) or not anchorLabel(label,button)
            or not accepted(label.SetJustifyH,label,"CENTER") or not accepted(label.SetShadowColor,label,0,0,0,1)
            or not accepted(label.SetShadowOffset,label,1,-1) then accepted(label.Hide,label);return end
        entry.label,entry.labelDraft=label,nil
    end
    if not writable(entry.label) or not labelAttached(entry.label,button) then clear(entry);return end
    if not labelPointMatches(entry.label,button) and not anchorLabel(entry.label,button) then clear(entry);return end
    if entry.pendingClear then entry.paintedLevel=nil end
    if entry.paintedLevel~=entry.level or not observed(entry.label,"GetText",entry.level) then
        entry.paintedLevel=nil
        if not accepted(entry.label.SetText,entry.label,entry.level) or not observed(entry.label,"GetText",entry.level) then clear(entry);return end
        entry.paintedLevel=entry.level
    end
    local r,g,b=itemColor(entry.quality)
    if not (is(r,"number") and is(g,"number") and is(b,"number")) then r,g,b=1,1,1 end
    if entry.paintedR~=r or entry.paintedG~=g or entry.paintedB~=b then
        if not accepted(entry.label.SetTextColor,entry.label,r,g,b) then clear(entry);return end
        entry.paintedR,entry.paintedG,entry.paintedB=r,g,b
    end
    if call(entry.label.IsShown,entry.label)~=true and (not accepted(entry.label.Show,entry.label) or not observed(entry.label,"IsShown",true)) then clear(entry);return end
    entry.pendingClear=nil
end
local function requestClock()
    local reader=GetTime
    local t=call(reader)
    if is(t,"number") and t==t and t>=0 and t<math.huge then
        local current=GetTime
        return t,is(reader,"function") and plain(current) and rawequal(reader,current) and reader or nil
    end
end
-- A historical cold request is only a retry receipt, not permanent item
-- history. Its longest throttle is ten seconds. On an actual completed
-- bag/vendor paint, discard only no-longer-pending records whose exact
-- ordinary native clock has positively passed that window. A bounded
-- five-second opportunistic cadence adds no independent timer or scan.
local function trimInactiveRequests()
    if not next(requested) then requestTrimAt,requestTrimClock=nil,nil;return end
    local t,reader=requestClock()
    if not t or not reader then return end
    if requestTrimClock==reader and requestTrimAt and t>=requestTrimAt and t-requestTrimAt<5 then return end
    requestTrimAt,requestTrimClock=t,reader
    for item,receipt in pairs(requested) do
        if not pending[item] and not merchantPending[item] and receipt.clock==reader
            and is(receipt.at,"number") and t>=receipt.at and t-receipt.at>=10 then
            requested[item]=nil
        end
    end
end
local function failRequest(itemID,previous,t,reader)
    requested[itemID]={accepted=false,at=t,clock=reader,pass=requestPass,
        failures=math.min(4,(previous and previous.failures or 0)+1)}
end
local function waitForData(itemID,forMerchant)
    if not is(itemID,"number") or itemID<=0 or itemID>2147483647 or itemID%1~=0 then return end
    local waiting=forMerchant and merchantPending or pending
    waiting[itemID]=true
    -- Subscribe before the first native request, including a direct
    -- OnShow repaint that did not come from a full inventory pass.
    if not metadataListening and running then syncLifecycle(true,false) end
    local t,reader=requestClock()
    local previous=requested[itemID]
    if previous then
        -- A native accepted request is shared by all item widgets. Retry
        -- only on a later real refresh after an explicit rejection or a
        -- sufficiently old still-unfilled receipt, never in an event loop.
        if previous.accepted then
            if t==nil then return end
            if previous.at==nil then previous.at=t;previous.clock=reader;return end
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
        requested[itemID]={accepted=true,at=t,clock=reader,pass=requestPass,failures=previous and previous.failures or 0}
    else failRequest(itemID,previous,t,reader) end
end
local function paint(button)
    if not plain(button) or type(button)~="table" then return end
    local entry = buttons[button]
    if not entry then return end
    if not enabled() or not frameAvailable(button) or call(button.IsVisible, button) ~= true then clear(entry); return end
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
    local linkID=tonumber(link:match("|Hitem:(%d+)"))
    if not linkID or linkID<=0 or is(itemID,"number") and itemID~=linkID then clear(entry);return end
    local initialItemID=itemID
    if entry.generation == generation and entry.bag == bag and entry.slot == slot and entry.link == link then
        render(button, entry)
        return
    end
    entry.bag, entry.slot, entry.link = bag, slot, link
    entry.level, entry.quality, entry.generation = nil, nil, nil
    local exactID, _, _, equip = call(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant, link)
    if is(exactID,"number") and exactID~=linkID then clear(entry);return end
    itemID = is(exactID,"number") and exactID or linkID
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
    -- Native bag button/slot may recycle during an item-location cache read.
    -- Only publish if its current ordinary exact link and ID still match.
    if call(button.GetBagID,button)~=bag or call(button.GetID,button)~=slot then clear(entry);return end
    local current=call(C_Container and C_Container.GetContainerItemInfo,bag,slot)
    local currentLink,currentID
    if is(current,"table") then currentLink,currentID=current.hyperlink,current.itemID
    elseif not is(info,"table") then
        currentLink=call(C_Container and C_Container.GetContainerItemLink or GetContainerItemLink,bag,slot)
        currentID=call(C_Container and C_Container.GetContainerItemID or GetContainerItemID,bag,slot)
    end
    if not is(currentLink,"string") or currentLink~=link or is(currentID,"number") and currentID~=linkID
        or is(initialItemID,"number") and not is(currentID,"number") then clear(entry);return end
    entry.level, entry.quality, entry.generation = level, quality, generation
    render(button, entry)
end
local function visit(button)
    if not plain(button) or type(button)~="table" or not frameAvailable(button) or type(button.GetBagID) ~= "function" or type(button.GetID) ~= "function" then return end
    if not buttons[button] then
        if call(InCombatLockdown)~=false or not writable(button) then return end
        buttons[button] = {owner=button}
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
    return true
end
-- Current stock bags allocate every live button in Items and the exact
-- BaseContainerFrameMixin iterator yields indices 1..GetBagSize(). Only
-- this positive ordinary current receipt can omit legacy global probes.
local function stockItemsReceipt(frame)
    local base=_G.BaseContainerFrameMixin
    if not is(base,"table") or type(issecurevariable)~="function" then return end
    local ok,receipt=pcall(function()
        local provider=base.EnumerateValidItems
        if not is(provider,"function") or not plain(frame.EnumerateValidItems) or frame.EnumerateValidItems~=provider
            or call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true then return end
        local name=call(frame.GetName,frame)
        if not is(name,"string") or name~="ContainerFrameCombinedBags" and not name:match("^ContainerFrame%d+$")
            or not plain(_G[name]) or _G[name]~=frame or call(issecurevariable,base,"EnumerateValidItems")~=true
            or call(issecurevariable,frame,"EnumerateValidItems")~=true then return end
        local items,sizeGetter=frame.Items,frame.GetBagSize
        if not is(items,"table") or not is(sizeGetter,"function") then return end
        local count=call(sizeGetter,frame)
        if not is(count,"number") or count<=0 or count>=160 or count%1~=0 then return end
        return {base=base,provider=provider,name=name,items=items,sizeGetter=sizeGetter,count=count,seen={}}
    end)
    if ok then return receipt end
end
local function stockItemsComplete(frame,receipt,count,valid,finished)
    if not receipt or not valid or not finished or count~=receipt.count
        or call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true then return false end
    local ok,complete=pcall(function()
        if not plain(frame.Items) or frame.Items~=receipt.items or not plain(frame.GetBagSize) or frame.GetBagSize~=receipt.sizeGetter
            or call(receipt.sizeGetter,frame)~=count or not plain(frame.EnumerateValidItems) or frame.EnumerateValidItems~=receipt.provider
            or not plain(_G.BaseContainerFrameMixin) or _G.BaseContainerFrameMixin~=receipt.base
            or not plain(receipt.base.EnumerateValidItems) or receipt.base.EnumerateValidItems~=receipt.provider
            or call(frame.GetName,frame)~=receipt.name or not plain(_G[receipt.name]) or _G[receipt.name]~=frame
            or call(issecurevariable,receipt.base,"EnumerateValidItems")~=true or call(issecurevariable,frame,"EnumerateValidItems")~=true then return false end
        -- A native cache read can synchronously recycle a row. Do not
        -- suppress the legacy fallback unless all current members were
        -- actually witnessed in this single ordinary native iteration.
        for i=1,count do
            local button=receipt.items[i]
            if not is(button,"table") or not receipt.seen[button] then return false end
        end
        return true
    end)
    return ok and complete==true
end
local function refreshFrame(frame)
    if not frameAvailable(frame) or call(frame.IsVisible,frame)~=true then return end
    local receipt=stockItemsReceipt(frame)
    if type(frame.EnumerateValidItems)=="function" then
        local ok,iter,state,key=pcall(frame.EnumerateValidItems,frame)
        if ok and is(iter,"function") and plain(state) and plain(key) then
            local count,proof,finished=0,receipt~=nil and state==frame and key==0,false
            -- One existing native iteration only. Partial/opaque/foreign
            -- receipts still use the existing named legacy fallback.
            for _=1,160 do
                local valid,nextKey,button=pcall(iter,state,key)
                if not valid or not plain(nextKey) then break end
                if nextKey==nil then finished=plain(button) and button==nil;break end
                local visited
                if plain(button) then visited=visit(button) end
                if receipt then
                    count=count+1
                    if proof and nextKey==count and is(button,"table") and visited==true then receipt.seen[button]=true else proof=false end
                end
                key=nextKey
            end
            if stockItemsComplete(frame,receipt,count,proof,finished) then return end
        end
    end
    local name
    if receipt and (call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true) then
        -- Retain the earlier exact named surface for fallback without a
        -- fresh denied root-name access after native cache reentry.
        if plain(_G[receipt.name]) and _G[receipt.name]==frame then name=receipt.name end
    else name=call(frame.GetName,frame) end
    if is(name, "string") then
        for i = 1, 160 do
            local b = _G[name .. "Item" .. i]
            if b and call(b.IsVisible, b) == true then visit(b) end
        end
    end
end
local function visitFrame(frame)
    if not plain(frame) or type(frame)~="table" then return end
    if not frames[frame] and writable(frame) and call(InCombatLockdown)==false then
        local refresh = function() if enabled() then refreshFrame(frame) end end
        local hooked = hooksecurefunc and type(frame.UpdateItems) == "function" and
            accepted(hooksecurefunc, frame, "UpdateItems", refresh)
        if type(frame.HookScript) == "function" then
            hooked = accepted(frame.HookScript, frame, "OnShow", refresh) or hooked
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
        local ticket={host=host,started=requestClock()}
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
local function expireDeferred()
    local t=requestClock()
    if not t then return end
    local function expired(ticket)
        if not ticket then return false end
        if not ticket.started then ticket.started=t;return false end
        return t<ticket.started or t-ticket.started>=.5
    end
    if expired(scheduled) then cancelRefresh() end
    if expired(merchantScheduled) then cancelMerchantRefresh() end
end
local function refreshSoon()
    expireDeferred()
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
    if core and core ~= customCore and call(InCombatLockdown)==false and hooksecurefunc and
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
    if running and metadataListening and not next(pending) then syncLifecycle(true,false) end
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
    expireDeferred()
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
        if running and enabled() and _G.MerchantFrame==host then requestPass=requestPass+1;paintMerchant();trimInactiveRequests()
            if metadataListening and not next(pending) and not next(merchantPending) then syncLifecycle(true,false) end
        end
    end)
end
local function hookMerchant(frame)
    if call(InCombatLockdown)~=false then return end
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
local recoveryEvents={PLAYER_REGEN_ENABLED=true,BAG_UPDATE_DELAYED=true,PLAYER_ENTERING_WORLD=true}
syncLifecycle=function(want,recovery,irrelevantMetadata)
    if not eventFrame then return end
    local need=want and (next(pending)~=nil or next(merchantPending)~=nil) or false
    local changed=running~=want
    if changed then
        lastAuditAt,lastAuditClock,lastAuditGetter=nil,nil,nil
        running=want
        cancelRefresh()
        cancelMerchantRefresh()
        if want then
            -- Same hyperlink can gain a new effective level while we were off.
            generation=generation+1
            merchantClosed=false
        else merchantHost=nil end
    end
    recoveryListening=not want and recovery==true or nil
    metadataListening=need
    local known,getter=member(eventFrame,"IsEventRegistered")
    if not known then return end
    -- Global item-cache broadcasts often concern no visible bag or vendor
    -- item. Keep native registration drift recoverable on these actual
    -- callbacks, but audit at most twice per second with the same ordinary
    -- clock/getter. Real bag, vendor, settings and matching item events
    -- still reconcile immediately; unknown time/provider fails closed.
    local clockReader=GetTime
    local now=requestClock()
    if irrelevantMetadata and want and not changed and now and lastAuditAt
        and plain(clockReader) and rawequal(clockReader,lastAuditClock)
        and rawequal(getter,lastAuditGetter) and now>=lastAuditAt and now-lastAuditAt<.5 then return end
    for _,event in ipairs(events) do
        local metadata=event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT"
        local desired=want and (not metadata or need) or recoveryListening==true and recoveryEvents[event]==true or false
        local actual
        if type(getter)=="function" then actual=call(getter,eventFrame,event) end
        if actual==desired or getter==nil and (eventAccepted[event]==true)==desired then
            eventAccepted[event]=desired or nil;eventRetry[event]=nil
        else
            local now=requestClock()
            local retry=eventRetry[event]
            if not retry or retry.want~=desired or now and (not retry.at or now>=retry.at) then
                local ok=accepted(desired and eventFrame.RegisterEvent or eventFrame.UnregisterEvent,eventFrame,event)
                if type(getter)=="function" then actual=call(getter,eventFrame,event) end
                if actual==desired or getter==nil and ok then
                    eventAccepted[event]=desired or nil;eventRetry[event]=nil
                else eventRetry[event]={want=desired,at=now and now+.5 or nil} end
            end
        end
    end
    if now and plain(clockReader) and plain(GetTime) and rawequal(clockReader,GetTime) then
        lastAuditAt,lastAuditClock,lastAuditGetter=now,clockReader,getter
    else lastAuditAt,lastAuditClock,lastAuditGetter=nil,nil,nil end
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
    if not want then
        pending, requested = {}, {}
        requestTrimAt,requestTrimClock=nil,nil
        for _, entry in pairs(buttons) do clear(entry) end
        clearMerchant()
        local pendingClear=false
        for _,entry in pairs(buttons)do if entry.pendingClear then pendingClear=true;break end end
        if not pendingClear then for _,entry in pairs(merchantEntries)do if entry.pendingClear then pendingClear=true;break end end end
        syncLifecycle(false,pendingClear)
        return
    end
    syncLifecycle(true,false)
    cancelRefresh()
    requestPass=requestPass+1
    pending = {}
    visitFrame(_G.ContainerFrameCombinedBags)
    for i = 1, (NUM_CONTAINER_FRAMES or 13) do visitFrame(_G["ContainerFrame" .. i]) end
    visitCustomBags()
    if AT.VisitBaganatorBackpacks and AT.VisitBaganatorBagButtons then
        AT.VisitBaganatorBackpacks(function(frame)
            if bgrFrames[frame] or call(InCombatLockdown)~=false then return end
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
    trimInactiveRequests()
    if metadataListening and not next(pending) and not next(merchantPending) then syncLifecycle(true,false) end
end
function AT.InitBagItemLevels()
    if eventFrame then return end
    eventFrame = CreateFrame("Frame")
    eventFrame:SetScript("OnEvent", function(_, event, itemID, success)
        if not enabled() then
            if running or recoveryListening and recoveryEvents[event] then AT.RefreshBagItemLevels()
            else syncLifecycle(false,recoveryListening) end
            return
        end
        local metadata=event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT"
        local relevant=metadata and is(itemID,"number") and (pending[itemID] or merchantPending[itemID])
        syncLifecycle(true,false,metadata and not relevant)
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
            requestTrimAt,requestTrimClock=nil,nil
        end
        refreshSoon()
    end)
    AT.RefreshBagItemLevels()
end

