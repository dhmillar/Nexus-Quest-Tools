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
    if ok then
        if issecretvalue then
            if issecretvalue(a) then a=nil end
            if issecretvalue(b) then b=nil end
            if issecretvalue(c) then c=nil end
        end
        return a,b,c
    end
end

local function enabled()
    return AT.db and AT.db.enabled ~= false and AT.db.writCompletion == true
end
local function ordinary(v)return not issecretvalue or not issecretvalue(v) end
local function write(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and ordinary(result) and result~=false
end
local function unlocked()return call(InCombatLockdown)==false end

local function completed(item)
    if not enabled() then return false end
    local q = questID(item)
    if not q then return false end
    local flag = call(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, q)
    return (not issecretvalue or not issecretvalue(flag)) and flag == true
end

-- Other NQT item cues can defer only to an enabled, exactly completed
-- Writ; no catalog relationship or discard evidence is changed.
AT.IsCompletedWritItem=completed

local overlays = setmetatable({}, {__mode="k"})
local overlayReady,overlayIcon=setmetatable({}, {__mode="k"}),setmetatable({}, {__mode="k"})
local hooked = setmetatable({}, {__mode="k"})
local tooltips = setmetatable({}, {__mode="k"})
local bagOwners = setmetatable({}, {__mode="k"})
local auctionClosed
local tooltipLine = "Already Completed"
local cleanTexture = "Interface\\AddOns\\NQT\\WritBlocked.tga"
local eventFrame, scheduled, tooltipProcessor, classicHook, classicToken
local running=false
local queueRefresh

local function hook(obj, method, callback)
    return obj and type(obj[method])=="function" and hooksecurefunc and pcall(hooksecurefunc,obj,method,callback)
end

local function hide(owner)
    local overlay = owner and overlays[owner]
    if overlay then write(overlay.Hide,overlay) end
end

local function hideFromHook(owner)
    if enabled() then hide(owner) end
end

-- Read back only our own texture and its exact icon anchors. Older hosts
-- without native readback retain the accepted setter receipt.
local function textureReceipt(overlay,prior)
    if type(overlay.GetTexture)~="function" then return prior==true,true end
    local value=call(overlay.GetTexture,overlay)
    if type(value)=="string" then
        return value:lower():gsub("/","\\")==cleanTexture:lower(),value
    end
    if type(value)=="number" and value>0 and value<math.huge and value%1==0 then
        return prior==nil or prior==value,value
    end
    return false
end

local function anchorReceipt(overlay,icon,prior)
    if type(overlay.GetNumPoints)~="function" and type(overlay.GetPoint)~="function" then return prior==icon end
    if call(overlay.GetNumPoints,overlay)~=2 or type(overlay.GetPoint)~="function" then return false end
    local found={}
    for i=1,2 do
        local ok,p,r,q,x,y=pcall(overlay.GetPoint,overlay,i)
        if not ok or not ordinary(p) or not ordinary(r) or not ordinary(q) or not ordinary(x) or not ordinary(y)
            or r~=icon or p~=q or x~=0 or y~=0 or (p~="TOPLEFT" and p~="BOTTOMRIGHT") then return false end
        found[p]=true
    end
    return found.TOPLEFT and found.BOTTOMRIGHT
end

local function paint(owner, icon, item)
    if not ordinary(owner) or not owner then return end
    if not ordinary(icon) or not icon or not completed(item) or call(owner.IsVisible,owner)~=true
        or type(owner.IsForbidden)=="function" and call(owner.IsForbidden,owner)~=false
        or call(icon.IsShown,icon)~=true then
        hide(owner);return
    end
    local overlay=overlays[owner]
    if not overlay then
        if not unlocked() or type(owner.CreateTexture)~="function" then return end
        overlay=call(owner.CreateTexture,owner,nil,"OVERLAY",nil,7)
        if not overlay then return end
        overlays[owner]=overlay
        write(overlay.Hide,overlay)
    end
    local prior=overlayReady[owner]
    if not prior or not textureReceipt(overlay,prior) then
        if not unlocked() or not write(overlay.SetTexture,overlay,cleanTexture) then hide(owner);return end
        local ok,witness=textureReceipt(overlay,prior)
        if type(overlay.GetTexture)~="function" then ok,witness=true,true end
        if not ok then hide(owner);return end
        overlayReady[owner]=witness
    end
    if overlayIcon[owner]~=icon or not anchorReceipt(overlay,icon,overlayIcon[owner]) then
        if not unlocked() or not write(overlay.ClearAllPoints,overlay)
            or not write(overlay.SetAllPoints,overlay,icon) or not anchorReceipt(overlay,icon,icon) then hide(owner);return end
        overlayIcon[owner]=icon
    end
    write(overlay.Show,overlay)
end

local function paintBag(button)
    if not enabled() or not bagOwners[button] then hide(button);return end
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

local function invalidateBags()
    if not enabled() then return end
    for owner in pairs(bagOwners) do hide(owner) end
    bagOwners=setmetatable({}, {__mode="k"})
    queueRefresh("bags")
end

local function visitBag(button)
    if not ordinary(button) or not button or type(button.GetBagID)~="function" or type(button.GetID)~="function"
        or call(button.IsVisible,button)~=true then return end
    if bagOwners[button] then return true end
    bagOwners[button]=true
    if not hooked[button] and unlocked() then
        hooked[button]=true
        hook(button,"Update",paintBag)
        if type(button.HookScript)=="function" then
            pcall(button.HookScript,button,"OnShow",function() queueRefresh("bags") end)
            pcall(button.HookScript,button,"OnHide",function(owner)
                bagOwners[owner]=nil;hide(owner);queueRefresh("bags")
            end)
        end
    end
    paintBag(button)
    return true
end

local function stockType(v,kind)return ordinary(v) and type(v)==kind end
-- Current stock bags allocate every live button in Items and the exact
-- BaseContainerFrameMixin iterator yields indices 1..GetBagSize(). Only
-- this positive ordinary current receipt can omit legacy global probes.
local function stockItemsReceipt(frame)
    local base=_G.BaseContainerFrameMixin
    if not stockType(base,"table") or type(issecurevariable)~="function" then return end
    local ok,receipt=pcall(function()
        local provider=base.EnumerateValidItems
        if not stockType(provider,"function") or not ordinary(frame.EnumerateValidItems) or frame.EnumerateValidItems~=provider
            or call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true then return end
        local name=call(frame.GetName,frame)
        if not stockType(name,"string") or name~="ContainerFrameCombinedBags" and not name:match("^ContainerFrame%d+$")
            or not ordinary(_G[name]) or _G[name]~=frame or call(issecurevariable,base,"EnumerateValidItems")~=true
            or call(issecurevariable,frame,"EnumerateValidItems")~=true then return end
        local items,sizeGetter=frame.Items,frame.GetBagSize
        if not stockType(items,"table") or not stockType(sizeGetter,"function") then return end
        local count=call(sizeGetter,frame)
        if not stockType(count,"number") or count<=0 or count>=160 or count%1~=0 then return end
        return {base=base,provider=provider,name=name,items=items,sizeGetter=sizeGetter,count=count,seen={}}
    end)
    if ok then return receipt end
end
local function stockItemsComplete(frame,receipt,count,valid,finished)
    if not receipt or not valid or not finished or count~=receipt.count
        or call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true then return false end
    local ok,complete=pcall(function()
        if not ordinary(frame.Items) or frame.Items~=receipt.items or not ordinary(frame.GetBagSize) or frame.GetBagSize~=receipt.sizeGetter
            or call(receipt.sizeGetter,frame)~=count or not ordinary(frame.EnumerateValidItems) or frame.EnumerateValidItems~=receipt.provider
            or not ordinary(_G.BaseContainerFrameMixin) or _G.BaseContainerFrameMixin~=receipt.base
            or not ordinary(receipt.base.EnumerateValidItems) or receipt.base.EnumerateValidItems~=receipt.provider
            or call(frame.GetName,frame)~=receipt.name or not ordinary(_G[receipt.name]) or _G[receipt.name]~=frame
            or call(issecurevariable,receipt.base,"EnumerateValidItems")~=true or call(issecurevariable,frame,"EnumerateValidItems")~=true then return false end
        -- A native cache read can synchronously recycle a row. Do not
        -- suppress the legacy fallback unless all current members were
        -- actually witnessed in this single ordinary native iteration.
        for i=1,count do
            local button=receipt.items[i]
            if not stockType(button,"table") or not receipt.seen[button] then return false end
        end
        return true
    end)
    return ok and complete==true
end
local function visitBagFrame(frame)
    if not frame then return end
    if not hooked[frame] and unlocked() then
        hooked[frame]=true
        hook(frame,"UpdateItems",invalidateBags)
        if type(frame.HookScript)=="function" then
            pcall(frame.HookScript,frame,"OnShow",invalidateBags)
            pcall(frame.HookScript,frame,"OnHide",invalidateBags)
        end
    end
    if call(frame.IsVisible,frame)~=true then return end
    local receipt=stockItemsReceipt(frame)
    if receipt then
        local ok,iter,state,key=pcall(receipt.provider,frame)
        if ok and stockType(iter,"function") and ordinary(state) and ordinary(key) then
            local count,proof,finished=0,state==frame and key==0,false
            for _=1,160 do
                local valid,nextKey,button=pcall(iter,state,key)
                if not valid or not ordinary(nextKey) then break end
                if nextKey==nil then finished=ordinary(button) and button==nil;break end
                local visited
                if ordinary(button) then
                    local safe,result=pcall(visitBag,button)
                    if not safe then break end
                    visited=result
                end
                count=count+1
                if proof and nextKey==count and stockType(button,"table") and visited==true then receipt.seen[button]=true else proof=false end
                key=nextKey
            end
            if stockItemsComplete(frame,receipt,count,proof,finished) then return end
        end
    elseif type(frame.EnumerateValidItems)=="function" then
        -- A temporarily unreadable native container can invalidate only its
        -- own rows. Let other positively readable bags finish the same sweep.
        pcall(function() for _,button in frame:EnumerateValidItems() do visitBag(button) end end)
    end
    local name
    if receipt and (call(frame.IsForbidden,frame)~=false or call(frame.CanBeAccessedInContext,frame)~=true) then
        if ordinary(_G[receipt.name]) and _G[receipt.name]==frame then name=receipt.name end
    else name=call(frame.GetName,frame) end
    if type(name)=="string" then
        for i=1,160 do
            local b=_G[name.."Item"..i]
            if b and call(b.IsVisible,b)==true then visitBag(b) end
        end
    end
end

local function refreshBags()
    local previous=bagOwners
    bagOwners=setmetatable({}, {__mode="k"})
    visitBagFrame(_G.ContainerFrameCombinedBags)
    for i=1,(NUM_CONTAINER_FRAMES or 13) do visitBagFrame(_G["ContainerFrame"..i]) end
    if AT.VisitBaganatorBackpacks and AT.VisitBaganatorBagButtons then
        AT.VisitBaganatorBackpacks(function(frame)
            if hooked[frame] or not unlocked() then return end
            local hookedFrame=hook(frame,"OnFinished",invalidateBags)
            if type(frame.HookScript)=="function" then
                hookedFrame=pcall(frame.HookScript,frame,"OnHide",invalidateBags) or hookedFrame
                pcall(frame.HookScript,frame,"OnShow",invalidateBags)
            end
            if hookedFrame then hooked[frame]=true end
        end)
        AT.VisitBaganatorBagButtons(visitBag)
    end
    local q=_G.EnhanceQoL
    local bags=q and q.Bags
    local core=bags and bags.Core
    if core and not hooked[core] and unlocked() then
        hooked[core]=hook(core,"AssignStableButtonsToLayout",invalidateBags) and true or nil
    end
    local state=bags and bags.variables and bags.variables.state
    for bag,row in pairs(state and state.itemButtonsByBag or {}) do
        if type(row)=="table" then
            for slot,button in pairs(row) do
                if button and call(button.GetBagID,button)==bag and call(button.GetID,button)==slot then visitBag(button) end
            end
        end
    end
    for owner in pairs(previous) do if not bagOwners[owner] then hide(owner) end end
end

local busyTooltip=setmetatable({},{__mode="k"})
local function tooltipRows(tooltip)
    local count=call(tooltip.NumLines,tooltip)
    local name=call(tooltip.GetName,tooltip)
    if type(count)~="number" or count<0 or count>100 or count%1~=0 or type(name)~="string" then return end
    local match
    for i=1,count do
        local region=rawget(_G,name.."TextLeft"..i)
        if not ordinary(region) or not region or type(region.GetText)~="function" then return end
        local ok,text=pcall(region.GetText,region)
        if not ok or not ordinary(text) or (text~=nil and type(text)~="string") then return end
        if text==tooltipLine then match=i end
    end
    return count,match
end

local function addTooltip(tooltip, id)
    if not enabled() or (tooltip~=_G.GameTooltip and tooltip~=_G.ItemRefTooltip) then return end
    local _, link=call(tooltip.GetItem,tooltip)
    local linked=itemID(link)
    id=itemID(id)
    if linked and id and linked~=id then return end
    id=linked or id
    if not completed(id) or busyTooltip[tooltip] or type(tooltip.AddLine)~="function" then return end
    local count,match=tooltipRows(tooltip)
    if not count then return end
    local prior=tooltips[tooltip]
    if match then
        if not prior or prior.id~=id or prior.line~=match then tooltips[tooltip]=nil end
        return
    end
    tooltips[tooltip]=nil
    if count>=100 then return end
    busyTooltip[tooltip]=true
    local accepted=write(tooltip.AddLine,tooltip,tooltipLine,1,.24,.25)
    busyTooltip[tooltip]=nil
    local after,line=tooltipRows(tooltip)
    if accepted and after==count+1 and line==after then tooltips[tooltip]={id=id,line=line} end
end

local function hookTooltips()
    if not unlocked() then return end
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
                if enabled() and not (issecretvalue and issecretvalue(key)) then
                    addTooltip(t,type(key)=="table" and key.itemID or key)
                end
            end)
            hook(tip,"SetHyperlink",addTooltip)
        end
    end
    if not tooltipProcessor and TooltipDataProcessor and Enum and Enum.TooltipDataType
        and Enum.TooltipDataType.Item and type(TooltipDataProcessor.AddTooltipPostCall)=="function" then
        tooltipProcessor=pcall(TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Item,function(t,data)
            if enabled() and not (issecretvalue and issecretvalue(data)) then
                addTooltip(t,type(data)=="table" and data.id)
            end
        end)
    end
end

local classicIcons = setmetatable({}, {__mode="k"})
local modernOwners = setmetatable({}, {__mode="k"})
local modernDisplays = setmetatable({}, {__mode="k"})
local function clearModern()
    for owner in pairs(modernOwners) do hide(owner) end
    modernOwners,modernDisplays=setmetatable({}, {__mode="k"}),setmetatable({}, {__mode="k"})
end
local function clearAuction()
    for owner in pairs(classicIcons) do hide(owner) end
    classicIcons=setmetatable({}, {__mode="k"})
    clearModern()
end
local function invalidateModern()
    if not enabled() then return end
    clearModern()
    queueRefresh("modern")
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
        classicIcons=setmetatable({}, {__mode="k"})
        return
    end
    if not hooked[browse] and unlocked() then
        hooked[browse]=true
        watchHide(browse,function() for owner in pairs(classicIcons) do hide(owner) end end)
    end
    if unlocked() and classicHook~=_G.AuctionFrameBrowse_Update and hooksecurefunc and type(_G.AuctionFrameBrowse_Update)=="function" then
        local token={}
        local ok=pcall(hooksecurefunc,"AuctionFrameBrowse_Update",function()
            if not enabled() or auctionClosed or classicToken~=token or classicHook~=_G.AuctionFrameBrowse_Update then return end
            -- A native row can already hold a different item before the queued
            -- sweep. Drop its old cue immediately; only fresh evidence repaints.
            for owner in pairs(classicIcons) do hide(owner) end
            classicIcons=setmetatable({}, {__mode="k"})
            queueRefresh("classic")
        end)
        if ok then classicHook,classicToken=_G.AuctionFrameBrowse_Update,token end
    end
    local offset=call(_G.FauxScrollFrame_GetOffset,_G.BrowseScrollFrame)
    local count=call(_G.GetNumAuctionItems,"list")
    local max=NUM_BROWSE_TO_DISPLAY or 8
    if type(offset)~="number" or offset<0 or type(count)~="number" or max<1 or max>40 then
        for owner in pairs(classicIcons) do hide(owner) end
        classicIcons=setmetatable({}, {__mode="k"})
        return
    end
    local previous=classicIcons
    classicIcons=setmetatable({}, {__mode="k"})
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
    for owner in pairs(previous) do if not classicIcons[owner] then hide(owner) end end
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
    if not enabled() or auctionClosed or not modernOwners[cell] then hide(cell);return end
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
    if not row or call(row.IsVisible,row)~=true then return end
    if type(row.UpdateDisplay)=="function" and type(row.ClearDisplay)=="function" and row.Icon then
        modernOwners[row]=true
        if not hooked[row] and unlocked() then
            hooked[row]=true
            hook(row,"UpdateDisplay",paintCell)
            hook(row,"ClearDisplay",hideFromHook)
            hook(row,"Populate",function(cell,data)
                if enabled() then paintCell(cell,rowKey(data)) end
            end)
            watchHide(row,function(owner)
                modernOwners[owner]=nil;hide(owner);queueRefresh("modern")
            end)
        end
        paintCell(row,rowKey(row.rowData))
    elseif depth>0 and type(row.GetChildren)=="function" then
        local children={pcall(row.GetChildren,row)}
        if children[1] then
            for i=2,#children do local child=children[i];if ordinary(child) then visitCells(child,depth-1) end end
        end
    end
end

local function visitList(list)
    local scroll=list and list.ScrollBox
    if not scroll or call(list.IsVisible,list)~=true then return end
    if not hooked[list] and unlocked() then
        hooked[list]=true
        hook(list,"RefreshScrollFrame",invalidateModern)
        hook(list,"OnScrollBoxScroll",invalidateModern)
        if type(list.HookScript)=="function" then
            pcall(list.HookScript,list,"OnShow",invalidateModern)
            pcall(list.HookScript,list,"OnHide",invalidateModern)
        end
        if ScrollUtil and type(ScrollUtil.AddInitializedFrameCallback)=="function" then
            pcall(ScrollUtil.AddInitializedFrameCallback,scroll,invalidateModern,nil,false)
        end
    end
    if type(scroll.ForEachFrame)=="function" then
        pcall(scroll.ForEachFrame,scroll,function(row) if ordinary(row) then visitCells(row,2) end end)
    end
end

local function paintDisplay(display)
    local button=display.ItemButton
    local admitted=modernDisplays[display]
    if not enabled() or auctionClosed or not button or admitted~=button or not modernOwners[button] then
        hide(admitted);hide(button);return
    end
    -- SetItemKey can leave the last listing's link and icon visible until
    -- the selected item's metadata loads; never mark the previous listing.
    if hasPending(display.pendingItemKey) then hide(button);return end
    paint(button,button.icon or button.Icon,call(display.GetItemID,display) or call(display.GetItemLink,display))
end

local function visitDisplay(display)
    if not display or not display.ItemButton or call(display.IsVisible,display)~=true then return end
    modernDisplays[display]=display.ItemButton
    modernOwners[display.ItemButton]=true
    if not hooked[display] and unlocked() then
        hooked[display]=true
        hook(display,"SetItemInternal",paintDisplay)
        hook(display,"SetItemKey",paintDisplay)
        hook(display,"Reset",function(d) if enabled() then hide(d.ItemButton) end end)
        watchHide(display,function(d)
            local owner=modernDisplays[d]
            modernDisplays[d]=nil
            if owner then modernOwners[owner]=nil;hide(owner) end
            hide(d.ItemButton);queueRefresh("modern")
        end)
    end
    paintDisplay(display)
end

local function refreshModernAuction()
    local frame=_G.AuctionHouseFrame
    if auctionClosed or not frame or call(frame.IsVisible,frame)~=true then
        clearModern()
        return
    end
    local previous=modernOwners
    modernOwners,modernDisplays=setmetatable({}, {__mode="k"}),setmetatable({}, {__mode="k"})
    if not hooked[frame] and unlocked() then
        hooked[frame]=true
        hook(frame,"SetDisplayMode",invalidateModern)
        watchHide(frame,clearAuction)
    end
    for _,section in pairs({frame.BrowseResultsFrame,frame.ItemBuyFrame,frame.CommoditiesBuyFrame,frame.AuctionsFrame}) do
        if call(section.IsVisible,section)==true then
            visitList(section.ItemList)
            visitDisplay(section.ItemDisplay)
        elseif section.ItemDisplay then hide(section.ItemDisplay.ItemButton) end
    end
    for owner in pairs(previous) do if not modernOwners[owner] then hide(owner) end end
end

local function cancelRefresh()
    local old=scheduled
    scheduled=nil
    if old and old.timer then call(old.timer.Cancel,old.timer) end
end

-- Independent dirty domains share one callback. Merge later signals into
-- the ticket, including bag + auction changes in the same frame.
queueRefresh=function(domain)
    if not running or not enabled() then return end
    local ticket=scheduled or {}
    if domain then ticket[domain]=true else ticket.all=true end
    if scheduled then return end
    scheduled=ticket
    local function run()
        if scheduled~=ticket then return end
        scheduled=nil
        if not running or not enabled() then return end
        if ticket.all then hookTooltips() end
        if ticket.all or ticket.bags then refreshBags() end
        if not auctionClosed then
            if ticket.all or ticket.classic then refreshClassicAuction() end
            if ticket.all or ticket.modern then refreshModernAuction() end
        end
    end
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local receipt={};ticket.receipt=receipt
        local arming,premature=true,false
        local ok,result=pcall(fn,0,function()
            if arming then premature=true;return end
            if scheduled==ticket and ticket.receipt==receipt then run() end
        end)
        arming=false
        if ok and ordinary(result) and result~=false and not premature then
            if not needsCancel then return true end
            local got,cancel=pcall(function()return result and result.Cancel end)
            if got and type(cancel)=="function" then ticket.timer=result;return true end
        end
        ticket.receipt=nil
        return false
    end
    if not C_Timer or not C_Timer.NewTimer and not C_Timer.After then run()
    elseif not arm(C_Timer.NewTimer,true) and not arm(C_Timer.After,false) and scheduled==ticket then scheduled=nil end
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
        bagOwners=setmetatable({}, {__mode="k"})
        clearAuction()
        for tip,receipt in pairs(tooltips) do
            local _,link=call(tip.GetItem,tip)
            local _,line=tooltipRows(tip)
            if itemID(link)==receipt.id and line==receipt.line then call(tip.Hide,tip) end
            tooltips[tip]=nil
        end
        call(AT.RefreshQuestLeftoverBadges)
        return
    end
    if not eventFrame then
        eventFrame=CreateFrame("Frame")
        eventFrame:SetScript("OnEvent",function(_,event,item)
            if not running or not enabled() then return end
            if event=="AUCTION_HOUSE_CLOSED" then auctionClosed=true;clearAuction();return end
            if event=="ITEM_KEY_ITEM_INFO_RECEIVED" then
                -- The stock table builder settles only the matching pending
                -- item ID. An unrelated cache fill cannot resolve a writ.
                if not auctionClosed and questID(item) then queueRefresh("modern") end
                return
            elseif event=="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or event=="AUCTION_HOUSE_BROWSE_RESULTS_ADDED"
                or event=="ITEM_SEARCH_RESULTS_UPDATED" then
                if not auctionClosed then queueRefresh("modern") end
                return
            elseif event=="AUCTION_ITEM_LIST_UPDATE" then
                if not auctionClosed then queueRefresh("classic") end
                return
            elseif event=="BAG_UPDATE_DELAYED" then invalidateBags();return
            elseif event=="BAG_OPEN" then queueRefresh("bags");return end
            if event=="AUCTION_HOUSE_SHOW" then auctionClosed=false end
            if event=="PLAYER_ENTERING_WORLD" then auctionClosed=true;clearAuction();invalidateBags() end
            queueRefresh()
        end)
    end
    if not running then
        auctionClosed=nil -- a new enable can occur after an unobserved reopen
        running=true
        for _,event in ipairs(events) do pcall(eventFrame.RegisterEvent,eventFrame,event) end
        call(AT.RefreshQuestLeftoverBadges)
    end
    queueRefresh()
end
