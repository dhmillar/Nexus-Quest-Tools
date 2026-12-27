local _,AT=...
-- A mouse shield on our own frame, not a hook replacing Blizzard's protected
-- item functions. We do not buy back items, modify merchant actions, or
-- claim to intercept server-side/bulk/addon inventory transactions.
local armed,unsupported=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local driver, queued, syncBagWatcher
local drafts=setmetatable({},{__mode="k"})
local observedMode,ownershipEpoch=0,0
local retirePending,watchAccepted,watchRetry=false,{},{}
local lockTexture="Interface\\AddOns\\NQT\\ItemLockRed.tga"
local observedFrames=setmetatable({},{__mode="k"})
local observedCore=setmetatable({},{__mode="k"})
local function clean(v)return not issecretvalue or not issecretvalue(v) end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and clean(a) and clean(b) then return a,b end
end
local function accepted(fn,...)
    if not clean(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and clean(result) and result~=false
end
local function field(object,key)
    if not clean(object) or object==nil then return end
    return safe(function()return object[key]end)
end
local function observed(object,key,...)
    return safe(field(object,key),object,...)
end
local function access(object)
    return object~=nil and clean(object) and observed(object,"IsForbidden")==false
end
local function mayChange(object)
    if not access(object) or observed(object,"CanChangeProtectedState")~=true then return false end
    return safe(InCombatLockdown)==false or observed(object,"IsProtected")==false
end
local function writable(object)
    return mayChange(object) and safe(InCombatLockdown)==false
end
local function ownsShield(shield,button)
    return access(shield) and observed(shield,"GetParent")==button
end
local function anchorReady(shield,button)
    if not ownsShield(shield,button) or observed(shield,"GetNumPoints")~=2 then return false end
    local method=field(shield,"GetPoint")
    if type(method)~="function" then return false end
    local points={}
    for i=1,2 do
        local ok,point,relative,relativePoint,x,y=pcall(method,shield,i)
        if not ok or not clean(point) or not clean(relative) or not clean(relativePoint)
            or not clean(x) or not clean(y) or relative~=button or point~=relativePoint or x~=0 or y~=0
            or (point~="TOPLEFT" and point~="BOTTOMRIGHT") or points[point] then return false end
        points[point]=true
    end
    return true
end
local function passReady(shield)
    return observed(shield,"ShouldButtonPassThrough","LeftButton")==true
        and observed(shield,"ShouldButtonPassThrough","MiddleButton")==true
        and observed(shield,"ShouldButtonPassThrough","RightButton")==false
end
local function blockReady(shield)
    return observed(shield,"ShouldButtonPassThrough","LeftButton")==false
        and observed(shield,"ShouldButtonPassThrough","RightButton")==false
end
local function shieldMouse(shield)
    if observed(shield,"IsMouseEnabled")==true and observed(shield,"IsMouseClickEnabled")==true then return true end
    return writable(shield) and accepted(field(shield,"EnableMouse"),shield,true)
        and observed(shield,"IsMouseEnabled")==true and observed(shield,"IsMouseClickEnabled")==true
end
local function ownHide(shield)
    if not access(shield) then return false end
    if observed(shield,"IsShown")==false then return true end
    -- Frame.Hide/Show are protected native functions. Even this owned
    -- non-stock shield must have affirmative current native permission.
    if not mayChange(shield) then return false end
    if accepted(field(shield,"Hide"),shield) and observed(shield,"IsShown")==false then return true end
    -- A refused native visibility change must not leave an unlocked
    -- catch-all mouse receiver active. Never bypass native permissions.
    if writable(shield) then accepted(field(shield,"EnableMouse"),shield,false) end
    return false
end
local function ensureAnchor(shield,button)
    if anchorReady(shield,button) then return true end
    ownHide(shield)
    return ownsShield(shield,button) and writable(shield) and writable(button)
        and accepted(field(shield,"SetAllPoints"),shield,button) and anchorReady(shield,button)
end
local function ownShow(shield,button)
    if not ensureAnchor(shield,button) or not shieldMouse(shield) then ownHide(shield);return false end
    if observed(shield,"IsShown")==true then return true end
    if not mayChange(shield) then return false end
    return accepted(field(shield,"Show"),shield) and observed(shield,"IsShown")==true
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
    if not writable(button) then return end
    local row=drafts[button] or {}
    drafts[button]=row
    local toggle=row.toggle or safe(CreateFrame,"Button",nil,button)
    if not toggle then return end
    row.toggle=toggle
    if not ownsShield(toggle,button) or not writable(toggle) then ownHide(toggle);return end
    ownHide(toggle)
    if not passReady(toggle) and (not accepted(field(toggle,"SetPassThroughButtons"),toggle,"LeftButton","MiddleButton")
        or not passReady(toggle)) then
        unsupported[button]=true;return
    end
    unsupported[button]=nil
    local block=row.block or safe(CreateFrame,"Button",nil,button)
    if not block then return end
    row.block=block
    if not ownsShield(block,button) or not writable(block) or not blockReady(block) then ownHide(block);return end
    ownHide(block)
    for _,f in ipairs({toggle,block}) do
        if not ensureAnchor(f,button) then return end
        f:SetFrameLevel((safe(button.GetFrameLevel,button) or 1)+10)
        if not shieldMouse(f) then ownHide(f);return end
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
            if not anchorReady(self,button) or observed(self,"IsShown")~=true or observed(self,"IsMouseEnabled")~=true
                or observed(self,"IsMouseClickEnabled")~=true
                or (self==toggle and not passReady(self)) or (self==block and not blockReady(self)) then return end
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
    armed[button]=row;drafts[button]=nil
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

-- Current stock bags allocate all live item buttons in Items and their
-- native iterator returns indices 1..GetBagSize(). Only that exact
-- ordinary complete receipt can omit the old named-global fallback.
local function stockItemsReceipt(frame)
    if not clean(frame) or type(frame)~="table" or not access(frame)
        or observed(frame,"CanBeAccessedInContext")~=true or type(issecurevariable)~="function" then return end
    local ok,receipt=pcall(function()
        local base=_G.BaseContainerFrameMixin
        if not clean(base) or type(base)~="table" then return end
        local provider=base.EnumerateValidItems
        local name=safe(frame.GetName,frame)
        if not clean(provider) or type(provider)~="function" or not clean(frame.EnumerateValidItems)
            or frame.EnumerateValidItems~=provider or type(name)~="string"
            or name~="ContainerFrameCombinedBags" and not name:match("^ContainerFrame%d+$")
            or not clean(_G[name]) or _G[name]~=frame or safe(issecurevariable,base,"EnumerateValidItems")~=true
            or safe(issecurevariable,frame,"EnumerateValidItems")~=true then return end
        local items,sizeGetter=frame.Items,frame.GetBagSize
        if not clean(items) or type(items)~="table" or not clean(sizeGetter) or type(sizeGetter)~="function" then return end
        local count=safe(sizeGetter,frame)
        if not integer(count,160) or count==0 then return end
        return {base=base,provider=provider,name=name,items=items,sizeGetter=sizeGetter,count=count}
    end)
    if ok then return receipt end
end
local function stockItemsComplete(frame,receipt,visited,count,valid)
    if not receipt or not valid or count~=receipt.count or not access(frame)
        or observed(frame,"CanBeAccessedInContext")~=true then return false end
    local ok,complete=pcall(function()
        if not clean(frame.Items) or frame.Items~=receipt.items or not clean(frame.GetBagSize) or frame.GetBagSize~=receipt.sizeGetter
            or safe(receipt.sizeGetter,frame)~=count or not clean(frame.EnumerateValidItems) or frame.EnumerateValidItems~=receipt.provider
            or not clean(_G.BaseContainerFrameMixin) or _G.BaseContainerFrameMixin~=receipt.base
            or not clean(receipt.base.EnumerateValidItems) or receipt.base.EnumerateValidItems~=receipt.provider
            or safe(frame.GetName,frame)~=receipt.name or not clean(_G[receipt.name]) or _G[receipt.name]~=frame
            or safe(issecurevariable,receipt.base,"EnumerateValidItems")~=true or safe(issecurevariable,frame,"EnumerateValidItems")~=true then return false end
        -- A native repaint can recycle a button during the visitor. Every
        -- current visible member must have been visited. Unknown visibility
        -- is not a completed receipt; retain the ordinary fallback.
        for i=1,count do
            local button=receipt.items[i]
            if not clean(button) or type(button)~="table" or not visited[button] and safe(button.IsVisible,button)~=false then return false end
        end
        return true
    end)
    return ok and complete==true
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
        local receipt=stockItemsReceipt(frame)
        if type(frame.EnumerateValidItems)=="function" then
            -- Keep the one existing native enumeration, even if the stock
            -- proof is partial/foreign. Never repeat it for a failed proof.
            local count,valid=0,receipt~=nil
            local ok=pcall(function()
                local iterate,state,key=frame:EnumerateValidItems()
                if receipt and (not clean(iterate) or type(iterate)~="function" or not clean(state) or state~=frame
                    or not clean(key) or key~=0) then valid=false end
                for index,button in iterate,state,key do
                    if receipt then
                        count=count+1
                        if valid and (not clean(index) or index~=count or not clean(button) or type(button)~="table") then valid=false end
                    end
                    visit(button)
                end
            end)
            if ok and stockItemsComplete(frame,receipt,visited,count,valid) then return end
        end
        -- If the stock root's ordinary access revoked during enumeration,
        -- avoid rereading it. Its previously witnessed current global name
        -- can still support the existing legacy button fallback.
        local name
        if receipt and (not access(frame) or observed(frame,"CanBeAccessedInContext")~=true) then
            if clean(_G[receipt.name]) and _G[receipt.name]==frame then name=receipt.name end
        else name=safe(frame.GetName,frame) end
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
    return ownHide(shield)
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
    if locked or pendingHold then
        if not ownHide(row.toggle) then return end
        if blockReady(row.block) then ownShow(row.block,button) else ownHide(row.block) end
    elseif questCapture or modified and bag~=nil then
        if not ownHide(row.block) then return end
        if not passReady(row.toggle) and ownsShield(row.toggle,button) and writable(row.toggle) then
            ownHide(row.toggle)
            accepted(field(row.toggle,"SetPassThroughButtons"),row.toggle,"LeftButton","MiddleButton")
        end
        if passReady(row.toggle) then ownShow(row.toggle,button) else ownHide(row.toggle) end
    else ownHide(row.block);ownHide(row.toggle) end
end
function AT.RefreshBagItemLocks()
    local mode=captureMode()
    local locking=mode%2==1
    local linking=linkGesture(mode)
    if not locking and not linking then
        local pending=false
        for _,row in pairs(armed) do
            local block=hideShield(row.block)
            local toggle=hideShield(row.toggle)
            if not block or not toggle then pending=true end
        end
        retirePending=pending
        -- Preserve ordinary cleanup events until both owned native shields
        -- are actually hidden. Never force protected state during combat.
        if syncBagWatcher then syncBagWatcher(mode) end
        return
    end
    retirePending=false
    if syncBagWatcher then syncBagWatcher(mode) end
    local modified=locking and ctrl()
    local db=locking and locks() or {}
    if not modified and not linking and not next(db) and not next(armed) then return end
    local seen=eachVisible(function(button)
        refreshButton(button,locking,linking,modified,db)
    end)
    for button,row in pairs(armed) do
        if not seen[button] then ownHide(row.block);ownHide(row.toggle) end
    end
end
local function cancelSoon()
    local ticket=queued
    queued=nil
    if ticket and ticket.timer then safe(ticket.timer.Cancel,ticket.timer) end
end
local function refreshSoon()
    local mode=captureMode()
    if mode==0 or not C_Timer then return end
    local now=safe(GetTime)
    if type(now)~="number" or now~=now or now<0 or now>=math.huge then now=nil end
    if queued then
        if now and queued.at and (now<queued.at or now-queued.at>=.5) then cancelSoon()
        else if now and not queued.at then queued.at=now end;return end
    end
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local ticket={at=now}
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
local retirementEvents={PLAYER_REGEN_ENABLED=true,BAG_UPDATE_DELAYED=true,PLAYER_ENTERING_WORLD=true}
syncBagWatcher=function(mode)
    if not driver then return end
    local was=observedMode
    if was~=mode then
        observedMode=mode
        ownershipEpoch=ownershipEpoch+1
        cancelSoon()
        if was==0 and mode>0 then hookBags() end
    end
    local getter=field(driver,"IsEventRegistered")
    for _,event in ipairs(watcherEvents) do
        local want=mode>0 or retirePending and retirementEvents[event]==true or false
        local actual
        if type(getter)=="function" then actual=safe(getter,driver,event) end
        if actual==want or getter==nil and (watchAccepted[event]==true)==want then
            watchAccepted[event]=want or nil;watchRetry[event]=nil
        else
            local now=safe(GetTime)
            if type(now)~="number" or now<0 or now>=math.huge or now~=now then now=nil end
            local retry=watchRetry[event]
            if not retry or retry.want~=want or now and (not retry.at or now>=retry.at) then
                local ok=accepted(field(driver,want and "RegisterEvent" or "UnregisterEvent"),driver,event)
                if type(getter)=="function" then actual=safe(getter,driver,event) end
                if actual==want or getter==nil and ok then
                    watchAccepted[event]=want or nil;watchRetry[event]=nil
                else watchRetry[event]={want=want,at=now and now+.5 or nil} end
            end
        end
    end
end
function AT.InitBagItemLocks()
    if driver or not CreateFrame then return end
    driver=CreateFrame("Frame")
    driver:SetScript("OnEvent",function(_,event,key)
        if captureMode()==0 then
            if observedMode>0 or retirePending and retirementEvents[event] then AT.RefreshBagItemLocks()
            else syncBagWatcher(0) end
            return
        end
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

