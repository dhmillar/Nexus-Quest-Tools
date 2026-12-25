local _,AT=...
-- A mouse shield on our own frame, not a hook replacing Blizzard's protected
-- item functions. We do not buy back items, modify merchant actions, or
-- claim to intercept server-side/bulk/addon inventory transactions.
local armed,unsupported=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local driver, queued, syncBagWatcher
local observedMode,ownershipEpoch=0,0
local lockTexture="Interface\\AddOns\\NQT\\ItemLockRed.tga"
local observedFrames=setmetatable({},{__mode="k"})
local observedCore=setmetatable({},{__mode="k"})
local function clean(v)return not issecretvalue or not issecretvalue(v) end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and clean(a) and clean(b) then return a,b end
end
local function integer(n,max)
    return clean(n) and type(n)=="number" and n>=0 and n<=max and n%1==0
end
local function active()
    return AT.db and AT.db.enabled~=false and AT.db.bagItemLocks==true and type(AT.char)=="table"
end
local function captureMode()
    local mode=active() and 1 or 0
    if safe(AT.IsBagQuestLinkEnabled)==true then mode=mode+2 end
    return mode
end
local function locks()
    if type(AT.char.lockedBagItemGUIDs)~="table" then AT.char.lockedBagItemGUIDs={} end
    return AT.char.lockedBagItemGUIDs
end
local function slot(button)
    if not clean(button) or not button or safe(button.IsForbidden,button)==true then return end
    local bag,idx=safe(button.GetBagID,button),safe(button.GetID,button)
    if integer(bag,NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) and integer(idx,200) and idx>0 then return bag,idx end
end
local function occupied(bag,idx)
    local has=safe(C_Container and C_Container.HasContainerItem,bag,idx)
    if type(has)=="boolean" then return has end
    return integer(safe(C_Container and C_Container.GetContainerItemID or GetContainerItemID,bag,idx),2147483647) or nil
end
local function identity(button)
    local bag,idx=slot(button)
    if bag==nil then return end
    local has=occupied(bag,idx)
    if has==false then return end
    local loc=safe(ItemLocation and ItemLocation.CreateFromBagAndSlot,ItemLocation,bag,idx)
    local guid=loc and safe(C_Item and C_Item.GetItemGUID,loc)
    if type(guid)=="string" and guid~="" and #guid<=120 then return guid,bag,idx end
    if has then return nil,bag,idx end
end
local function ctrl()
    return safe(IsControlKeyDown)==true and safe(IsAltKeyDown)==false and safe(IsShiftKeyDown)==false
end
local function say(s)if AT.Say then AT.Say(s) end end
local function tooltip(owner,button)
    if not GameTooltip then return end
    local locking=active()
    local guid,b,i
    if locking then guid,b,i=identity(button)
    else b,i=slot(button) end
    if locking and not guid or b==nil then return end
    GameTooltip:SetOwner(owner,"ANCHOR_RIGHT")
    safe(GameTooltip.SetBagItem,GameTooltip,b,i)
    if not locking then GameTooltip:Show();return end
    if locks()[guid] then
        GameTooltip:AddLine("|T"..lockTexture..":16:16:0:0|t Locked",1,.32,.35)
        GameTooltip:AddLine("Ctrl-right-click to unlock.",.85,.85,.85)
        GameTooltip:AddLine("Unlock before moving, using, selling or deleting.",.85,.85,.85)
    else GameTooltip:AddLine("Ctrl-right-click to lock this item.",.38,1,.49) end
    GameTooltip:Show()
end
local function shields(button)
    if armed[button] then return armed[button] end
    if unsupported[button] then return end
    local toggle=CreateFrame("Button",nil,button)
    if type(toggle.SetPassThroughButtons)~="function"
        or not pcall(toggle.SetPassThroughButtons,toggle,"LeftButton","MiddleButton") then
        toggle:Hide();unsupported[button]=true;return
    end
    local block=CreateFrame("Button",nil,button)
    local row={toggle=toggle,block=block}
    for _,f in ipairs({toggle,block}) do
        f:SetAllPoints(button);f:SetFrameLevel((safe(button.GetFrameLevel,button) or 1)+10)
        f:EnableMouse(true)
        if f==toggle then f:RegisterForClicks("RightButtonUp");f:RegisterForDrag("RightButton")
        else f:RegisterForClicks("RightButtonUp","LeftButtonUp");f:RegisterForDrag("LeftButton","RightButton") end
        f:SetScript("OnDragStart",function() end)
        f:SetScript("OnReceiveDrag",function() end)
        f:SetScript("OnMouseDown",function(self,mouse)
            if mouse~="RightButton" then return end
            row.press=nil
            if active() and ctrl() then
                row.press={owner=self,epoch=ownershipEpoch,bag=row.bag,idx=row.idx,
                    guid=self==block and row.lastLocked or row.guid}
            end
        end)
        f:SetScript("OnClick",function(self,mouse,down)
            if mouse=="RightButton" and down then return end
            local press=row.press
            row.press=nil
            if AT.OpenBagQuestLink and AT.OpenBagQuestLink(button,mouse,down) then return end
            if not active() or mouse~="RightButton" or not ctrl()
                or safe(CursorHasItem)~=false or safe(SpellIsTargeting)~=false then return end
            local guid,bag,idx=identity(button)
            if not guid then say("WoW did not identify this item. It wasn't locked.");return end
            local db=locks()
            local stale=row.bag~=bag or row.idx~=idx
                or self==block and (row.lastLocked~=guid or db[guid]~=true)
                or self==toggle and ((row.guid and row.guid~=guid) or db[guid]==true)
                or press and (press.owner~=self or press.epoch~=ownershipEpoch or press.bag~=bag
                    or press.idx~=idx or press.guid~=guid)
            if stale then
                local unreadablePress=press and press.owner==self and press.epoch==ownershipEpoch
                    and press.bag==bag and press.idx==idx and press.guid==nil
                AT.RefreshBagItemLocks()
                say(unreadablePress and "WoW did not identify this item at mouse-down. Ctrl-right-click it again."
                    or "That bag slot changed. Ctrl-right-click the item again.")
                return
            end
            db[guid]=not db[guid] and true or nil
            AT.RefreshBagItemLocks()
        end)
        f:SetScript("OnEnter",function(self) tooltip(self,button) end)
        f:SetScript("OnLeave",function(self)
            if GameTooltip and safe(GameTooltip.IsOwned,GameTooltip,self)==true then GameTooltip:Hide() end
        end)
        f:Hide()
    end
    local icon=block:CreateTexture(nil,"OVERLAY",nil,7)
    icon:SetSize(23,23);icon:SetPoint("TOPRIGHT",block,"TOPRIGHT",-1,-1)
    icon:SetTexture(lockTexture)
    armed[button]=row
    return row
end

-- The public skin registry identifies live backpack views without scanning
-- every UI frame or touching cached alts, banks, or other vendor storage.
function AT.VisitBaganatorBackpacks(visit)
    local bags=_G.Baganator
    local skin=bags and bags.API and bags.API.Skins
    local entries=skin and safe(skin.GetAllFrames)
    if type(entries)~="table" then return end
    for _,detail in ipairs(entries) do
        if detail.regionType=="ButtonFrame" and detail.tags and detail.tags[1]=="backpack" and detail.region then
            visit(detail.region)
        end
    end
end
function AT.VisitBaganatorBagButtons(visit)
    AT.VisitBaganatorBackpacks(function(frame)
        local pool=frame.liveItemButtonPool
        if frame.isLive~=true or safe(frame.IsVisible,frame)~=true
            or not pool or type(pool.EnumerateActive)~="function" then return end
        pcall(function()
            for button in pool:EnumerateActive() do
                if not button.isDummy and safe(button.IsVisible,button)==true and slot(button)~=nil then visit(button) end
            end
        end)
    end)
end

local function eachVisible(fn)
    local visited={}
    local function visit(button)
        if not button or visited[button] or safe(button.IsVisible,button)~=true then return end
        visited[button]=true
        fn(button)
    end
    local function scan(frame)
        if not frame or safe(frame.IsVisible,frame)~=true then return end
        if type(frame.EnumerateValidItems)=="function" then
            -- Standard separate/combined containers have a bounded iterator.
            pcall(function()for _,button in frame:EnumerateValidItems() do visit(button) end end)
        end
        local name=safe(frame.GetName,frame)
        if type(name)=="string" then for i=1,160 do visit(_G[name.."Item"..i]) end end
    end
    scan(_G.ContainerFrameCombinedBags)
    for i=1,(NUM_CONTAINER_FRAMES or 13) do scan(_G["ContainerFrame"..i]) end
    local q=_G.EnhanceQoL
    local bags=q and q.Bags
    local vars=bags and bags.variables
    local grid=vars and vars.state and vars.state.itemButtonsByBag
    if type(grid)=="table" then
        for b=0,(NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4) do
            if type(grid[b])=="table" then
                for i,button in pairs(grid[b]) do
                    local bag,idx=slot(button)
                    if bag==b and idx==i then visit(button) end
                end
            end
        end
    end
    AT.VisitBaganatorBagButtons(visit)
    return visited
end
local function hideShield(shield)
    if GameTooltip and safe(GameTooltip.IsOwned,GameTooltip,shield)==true then GameTooltip:Hide() end
    shield:Hide()
end
local function linkGesture(mode)
    return mode>=2 and AT.CanOpenBagQuestLink
        and safe(AT.IsBagQuestLinkGesture,"RightButton",false)==true
end
local function refreshButton(button,locking,linking,modified,db)
    local guid,bag,idx
    if locking then guid,bag,idx=identity(button) else bag,idx=slot(button) end
    local questCapture=linking and bag~=nil and AT.CanOpenBagQuestLink(bag,idx)
    local row=armed[button]
    local locked=guid and db[guid]==true
    local pendingHold=not guid and bag~=nil and row and row.bag==bag and row.idx==idx
        and row.lastLocked and db[row.lastLocked]==true
    if not row and (locked or questCapture or modified and bag~=nil) and safe(InCombatLockdown)==false then row=shields(button) end
    if not row then return end
    if not pendingHold then row.lastLocked=locked and guid or nil end
    row.bag,row.idx,row.guid=bag,idx,guid
    if locked or pendingHold then row.toggle:Hide();row.block:Show()
    elseif questCapture or modified and bag~=nil then row.block:Hide();row.toggle:Show()
    else row.block:Hide();row.toggle:Hide() end
end
function AT.RefreshBagItemLocks()
    local mode=captureMode()
    if syncBagWatcher then syncBagWatcher(mode) end
    local locking=mode%2==1
    local linking=linkGesture(mode)
    if not locking and not linking then
        for _,row in pairs(armed) do hideShield(row.block);hideShield(row.toggle) end
        return
    end
    local modified=locking and ctrl()
    local db=locking and locks() or {}
    if not modified and not linking and not next(db) and not next(armed) then return end
    local seen=eachVisible(function(button)
        refreshButton(button,locking,linking,modified,db)
    end)
    for button,row in pairs(armed) do
        if not seen[button] then row.block:Hide();row.toggle:Hide() end
    end
end
local function cancelSoon()
    local ticket=queued
    queued=nil
    if ticket and ticket.timer then safe(ticket.timer.Cancel,ticket.timer) end
end
local function refreshSoon()
    local mode=captureMode()
    if queued or mode==0 or not C_Timer then return end
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local ticket={}
        queued=ticket
        local function run()
            if queued~=ticket then return end
            queued=nil
            if captureMode()==mode then AT.RefreshBagItemLocks() end
        end
        local ok,result=pcall(fn,0,run)
        if queued~=ticket then return true end -- synchronous callback completed
        if ok and clean(result) and result~=false then
            if not needsCancel then return true end
            local valid,canCancel=pcall(function()return result and type(result.Cancel)=="function" end)
            if valid and canCancel then ticket.timer=result;return true end
        end
        -- Rejected or malformed timer cannot own the next refresh. A
        -- callback that arrives later has the obsolete ticket and no effect.
        queued=nil
        return false
    end
    if not arm(C_Timer.NewTimer,true) then arm(C_Timer.After,false) end
end
local function stockLayoutChanged(frame)
    if not active() or safe(frame.IsVisible,frame)~=true
        or type(frame.EnumerateValidItems)~="function" then refreshSoon();return end
    local saved=AT.char.lockedBagItemGUIDs
    if type(saved)~="table" or not next(saved) then refreshSoon();return end
    local linking=linkGesture(captureMode())
    local modified=ctrl()
    -- A completed stock repaint has already rebound the visible controls.
    -- Reconcile only this host before input, not all bags and providers.
    local ok=pcall(function()
        for _,button in frame:EnumerateValidItems() do
            if safe(button.IsVisible,button)==true then
                refreshButton(button,true,linking,modified,saved)
            end
        end
    end)
    if not ok then refreshSoon() end
end
local function hookBags()
    if safe(InCombatLockdown)~=false then return end
    local function watch(frame,stock)
        if not frame or observedFrames[frame] then return end
        if type(frame.HookScript)=="function" then
            pcall(frame.HookScript,frame,"OnShow",refreshSoon)
            pcall(frame.HookScript,frame,"OnHide",refreshSoon)
        end
        if hooksecurefunc then
            for _,method in ipairs({"UpdateItems","OnFinished"}) do
                if type(frame[method])=="function" then
                    local callback=refreshSoon
                    if stock and method=="UpdateItems" then callback=function() stockLayoutChanged(frame) end end
                    pcall(hooksecurefunc,frame,method,callback)
                end
            end
        end
        observedFrames[frame]=true
    end
    watch(_G.ContainerFrameCombinedBags,true)
    for i=1,(NUM_CONTAINER_FRAMES or 13) do watch(_G["ContainerFrame"..i],true) end
    watch(_G.BagsMainFrame)
    AT.VisitBaganatorBackpacks(watch)
    local core=_G.EnhanceQoL and _G.EnhanceQoL.Bags and _G.EnhanceQoL.Bags.Core
    if core and not observedCore[core] and hooksecurefunc and type(core.AssignStableButtonsToLayout)=="function" then
        observedCore[core]=pcall(hooksecurefunc,core,"AssignStableButtonsToLayout",refreshSoon)
    end
end
local watcherEvents={"BAG_OPEN","BAG_CLOSED","BAG_UPDATE","BAG_UPDATE_DELAYED",
    "MODIFIER_STATE_CHANGED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","ADDON_LOADED"}
syncBagWatcher=function(mode)
    if not driver or observedMode==mode then return end
    local was=observedMode
    observedMode=mode
    ownershipEpoch=ownershipEpoch+1
    cancelSoon()
    if was==0 or mode==0 then
        for _,event in ipairs(watcherEvents) do
            safe(mode>0 and driver.RegisterEvent or driver.UnregisterEvent,driver,event)
        end
        if mode>0 then hookBags() end
    end
end
function AT.InitBagItemLocks()
    if driver or not CreateFrame then return end
    driver=CreateFrame("Frame")
    driver:SetScript("OnEvent",function(_,event,key)
        if captureMode()==0 then return end
        if event=="MODIFIER_STATE_CHANGED" then
            if not clean(key) or type(key)~="string" or not (key:find("CTRL",1,true) or key:find("ALT",1,true) or key:find("SHIFT",1,true)) then return end
        elseif event~="BAG_UPDATE" and event~="BAG_UPDATE_DELAYED" and event~="BAG_CLOSED" then
            hookBags()
        end
        AT.RefreshBagItemLocks()
        -- Finish after the client updates the key state or finishes showing items.
        if event=="MODIFIER_STATE_CHANGED" or event=="BAG_OPEN" or event=="BAG_UPDATE_DELAYED" then refreshSoon() end
    end)
    AT.RefreshBagItemLocks()
    if type(SlashCmdList)=="table" then
        SLASH_NQTBAGCHECK1="/nqtbagcheck"
        SlashCmdList.NQTBAGCHECK=function()
            if captureMode()>0 then hookBags() end
            AT.RefreshBagItemLocks()
            local visible,baganator,known,blocked,unavailable=0,0,0,0,0
            AT.VisitBaganatorBagButtons(function()baganator=baganator+1 end)
            eachVisible(function(button)
                visible=visible+1
                if identity(button) then known=known+1 end
                if armed[button] and safe(armed[button].block.IsShown,armed[button].block)==true then blocked=blocked+1 end
                if unsupported[button] then unavailable=unavailable+1 end
            end)
            say(("Bag locks %s. Visible slots %d (Baganator %d), readable item IDs %d, shielded %d, unsupported controls %d."):format(
                active() and "on" or "off",visible,baganator,known,blocked,unavailable))
        end
    end
end

