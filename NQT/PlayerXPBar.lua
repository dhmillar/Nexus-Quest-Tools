local _, AT = ...
local math_min, math_max, math_floor = math.min, math.max, math.floor

local function ordinary(v)
    return not (issecretvalue and issecretvalue(v))
end
local function read(fn,...)
    if not ordinary(fn) or type(fn)~="function" then return nil,false end
    local ok,v=pcall(fn,...)
    if not ok or not ordinary(v) then return nil,false end
    return v,true
end
local function member(frame,key)
    if not ordinary(frame) or type(frame)~="table" then return false end
    local ok,v=pcall(function()return frame[key]end)
    return ok and ordinary(v),v
end
local function flag(frame,key,expected)
    local known,fn=member(frame,key)
    return known and (fn==nil or type(fn)=="function" and read(fn,frame)==expected)
end
local function accessible(frame)
    return flag(frame,"IsForbidden",false) and flag(frame,"CanBeAccessedInContext",true)
end
local function writable(frame)
    local locked=read(InCombatLockdown)
    return (locked==true or locked==false) and accessible(frame)
        and flag(frame,"IsProtected",false) and flag(frame,"CanChangeProtectedState",true)
end
local function canAnchor(frame)
    return writable(frame) and flag(frame,"IsAnchoringRestricted",false)
end
local function accepted(fn,...)
    if not ordinary(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and ordinary(result) and result~=false
end
local function children(frame)
    if not accessible(frame) or type(frame.GetChildren)~="function" then return {} end
    local ok,list=pcall(function()return {frame:GetChildren()} end)
    return ok and ordinary(list) and type(list)=="table" and list or {}
end
local function ordinaryTable(v)
    return ordinary(v) and type(v)=="table" and v or {}
end
local function number(v)
    if issecretvalue and issecretvalue(v) then return nil end
    if type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge then return v end
end

local function percent(value, maximum)
    value, maximum = number(value), number(maximum)
    if not value or not maximum or maximum <= 0 then return nil end
    if value <= 0 then return 0 end
    if value >= maximum then return 100 end
    return math_min(99, math_floor(value / maximum * 100 + 0.5))
end

local watchVisibility
local function findXPBar(bar, identified)
    if not accessible(bar) or (not identified and (not ordinary(bar.isExpBar) or bar.isExpBar~=true)) or not bar.IsVisible then return end
    watchVisibility(bar)
    if read(bar.IsVisible,bar)~=true then return end
    local layer = bar.OverlayFrame or bar
    if not accessible(layer) then return end
    local native = layer.Text or bar.TextString
    if not native and bar == MainMenuExpBar then native = MainMenuExpBarText end
    if not native and bar.StatusBar then native = bar.StatusBar.TextString end
    if canAnchor(layer) and canAnchor(native) and native.GetAlpha and native.SetAlpha and layer.CreateFontString then
        return bar, layer, native
    end
end

local managerBarKeys = {"bars", "barFrames"}
local function xpTarget(manager)
    if accessible(manager) then
        local enum = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
        local index = enum and enum.Experience
        for _, container in ipairs(ordinaryTable(manager.barContainers)) do
            local shown = accessible(container) and read(container.GetShownBar,container)
            local a,b,c = findXPBar(shown)
            if a then return a,b,c end
            if index and accessible(container) and container.bars then
                a,b,c = findXPBar(ordinaryTable(container.bars)[index],true)
                if a then return a,b,c end
            end
        end
        for _, key in ipairs(managerBarKeys) do
            local bars = ordinaryTable(manager[key])
            if bars then
                if index then
                    local a,b,c = findXPBar(bars[index],true)
                    if a then return a,b,c end
                end
                for _, bar in pairs(bars) do
                    local a,b,c = findXPBar(bar)
                    if a then return a,b,c end
                end
            end
        end
        for _,frame in ipairs(children(manager)) do
            local a,b,c=findXPBar(frame)
            if a then return a,b,c end
            for _,bar in ipairs(children(frame)) do
                a,b,c=findXPBar(bar)
                if a then return a,b,c end
            end
        end
    end
    local a,b,c = findXPBar(MainMenuExpBar,true)
    if a then return a,b,c end
    return findXPBar(ExpBar,true)
end

local labels = setmetatable({}, {__mode="k"})
local labelReady = setmetatable({}, {__mode="k"})
local labelRetryAt = setmetatable({}, {__mode="k"})
local anchors = setmetatable({}, {__mode="k"})
local paint = setmetatable({}, {__mode="k"})
local owned,shownLabel
local meter={dirty=true}
local pending,layoutPending
local needsRecovery
local function clock()
    local t=number(read(GetTime))
    if t and t>=0 then return t end
end
local draftRecovery
local function cancelDraftRecovery() draftRecovery=nil end
local function scheduleDraftRecovery(bar,layer,native,db)
    -- This is a bounded settlement of an addon-owned label, not a new
    -- status-bar ticker. Retire the ticket on any scope change or opt-out.
    local r=draftRecovery
    if not r or r.bar~=bar or r.layer~=layer or r.native~=native or r.db~=db or r.character~=AT.char then
        r={bar=bar,layer=layer,native=native,db=db,character=AT.char,tries=0};draftRecovery=r
    end
    -- An accepted callback may never run. Only an existing ordinary
    -- refresh may retire that exact overdue receipt, within the original
    -- four-attempt bound. Unknown clocks never authorize an early retry.
    if r.tries>=4 or not (C_Timer and type(C_Timer.After)=="function") then return end
    local now=clock()
    if r.token and now then
        if not r.token.started then r.token.started=now
        elseif now<r.token.started or now-r.token.started>=r.token.delay+.5 then
            r.token=nil
        end
    end
    if r.token then return end
    r.tries=r.tries+1
    local token={started=now,delay=.6*r.tries};r.token=token
    local armed,premature
    local ok,result=pcall(C_Timer.After,token.delay,function()
        if armed==nil then premature=true;return end
        if not armed or draftRecovery~=r or r.token~=token then return end
        r.token=nil
        if AT.db~=r.db or AT.char~=r.character or not AT.db or AT.db.enabled==false or not AT.db.playerXPPercent then
            cancelDraftRecovery();return
        end
        AT.RefreshPlayerXPBar()
    end)
    armed=ok and ordinary(result) and result~=false and not premature
    if draftRecovery==r and r.token==token and not armed then r.token=nil end
end
local function expired(ticket)
    if not ticket then return false end
    local t=clock()
    if not t then return false end
    if not ticket.started then ticket.started=t;return false end
    return t<ticket.started or t-ticket.started>=.5
end
-- Blizzard's 71619 layout handler calls UpdateSystems through a secure
-- range. Never rebuild in that stack, even if a timer provider invokes
-- its callback prematurely. Later actual ordinary XP/lifecycle refreshes
-- can retire missed receipts after their finite window.
local function queueLayoutRefresh()
    if expired(layoutPending) then layoutPending=nil end
    if layoutPending or not (C_Timer and type(C_Timer.After)=="function") then return end
    if not owned and not (needsRecovery and needsRecovery()) and not (AT.db and AT.db.enabled~=false and (AT.db.playerXPPercent or AT.db.xpMeter)) then return end
    local ticket={started=clock()}
    layoutPending=ticket
    local armed,premature
    local ok,result=pcall(C_Timer.After,.1,function()
        if armed==nil then premature=true;return end
        if not armed or layoutPending~=ticket then return end
        layoutPending=nil;AT.RefreshPlayerXPBar()
    end)
    armed=ok and ordinary(result) and result~=false and not premature
    if layoutPending==ticket and not armed then layoutPending=nil end
end
local function queueRefresh()
    if expired(pending) then pending=nil end
    if expired(layoutPending) then layoutPending=nil end
    if pending or layoutPending or not (needsRecovery and needsRecovery()) and not (AT.db and (AT.db.playerXPPercent or AT.db.xpMeter) and AT.db.enabled~=false) then return end
    if not (C_Timer and type(C_Timer.After)=="function") then return end
    local ticket={started=clock()};pending=ticket
    local armed,premature
    local ok,result=pcall(C_Timer.After,0,function()
        if armed==nil then premature=true;return end
        if not armed or pending~=ticket then return end
        pending=nil;AT.RefreshPlayerXPBar()
    end)
    armed=ok and ordinary(result) and result~=false and not premature
    if pending==ticket and not armed then pending=nil end
end
local visibilityHooks = setmetatable({}, {__mode="k"})
watchVisibility=function(bar)
    if not bar.HookScript or read(InCombatLockdown)~=false or not accessible(bar) or not flag(bar,"CanChangeProtectedState",true) then return end
    local hooked=visibilityHooks[bar] or {}
    visibilityHooks[bar]=hooked
    for _,event in ipairs({"OnShow","OnHide"}) do
        if not hooked[event] then
            local ok,result=pcall(bar.HookScript,bar,event,queueRefresh)
            if ok and ordinary(result) and result~=false then hooked[event]=true end
        end
    end
end

local methodHooks = setmetatable({}, {__mode="k"})
local function after(owner,method)
    if not hooksecurefunc or read(InCombatLockdown)~=false or not accessible(owner) or type(owner[method])~="function" then return end
    local hooked=methodHooks[owner]
    if not hooked then hooked={}; methodHooks[owner]=hooked end
    if not hooked[method] then
        local ok,result=pcall(hooksecurefunc,owner,method,queueRefresh)
        if ok and ordinary(result) and result~=false then hooked[method]=true end
    end
end

-- Own a stock alpha only on an accepted exact mask. An inaccessible
-- current region or native parent never authorizes a stale write.
local released=setmetatable({},{__mode="k"})
local pendingHide=setmetatable({},{__mode="k"})
needsRecovery=function()return meter.mask~=nil or next(released)~=nil or next(pendingHide)~=nil end
local function parentState(frame)
    local known,fn=member(frame,"GetParent")
    if not known then return "cold" end
    if fn==nil then return "legacy" end
    if type(fn)~="function" then return "cold" end
    local parent,ok=read(fn,frame)
    if ok and type(parent)=="table" then return "known",parent end
    return "cold"
end
local function sameNative(receipt)
    local kind,parent=parentState(receipt.native)
    if kind=="cold" then return end
    if receipt.parent then
        if kind=="known" then return rawequal(parent,receipt.parent) end
        return
    end
    if kind=="known" then return rawequal(parent,receipt.layer) or rawequal(parent,receipt.bar) end
    return true -- genuinely legacy region, never positive native recycle evidence
end
local function alpha(frame)
    local a=number(read(frame.GetAlpha,frame))
    if a and a>=0 and a<=1 then return a end
end
local function writeAlpha(frame,value)
    return writable(frame) and accepted(frame.SetAlpha,frame,value) and alpha(frame)==value
end
local function fieldMatches(frame,key,expected)
    local known,fn=member(frame,key)
    if not known then return false end
    if fn==nil then return true end -- genuine legacy test surface
    if type(fn)~="function" then return false end
    local value,ok=read(fn,frame)
    return ok and value==expected
end
local function hideOwn(label)
    if not label then return true end
    if writable(label) and (read(label.IsShown,label)==false or accepted(label.Hide,label) and fieldMatches(label,"IsShown",false)) then
        pendingHide[label]=nil;return true
    end
    if writable(label) and accepted(label.SetText,label,"") and fieldMatches(label,"GetText","") then
        local state=paint[label];if state then state.percent=nil end
        pendingHide[label]=nil;return true
    end
    pendingHide[label]=true;return false
end
local function retryRestores()
    for label in pairs(pendingHide)do hideOwn(label) end
    for native,r in pairs(released) do
        local exact=sameNative(r)
        if exact==false then released[native]=nil
        elseif exact==true and writable(native) then
            local current=alpha(native)
            if current~=nil then
                if current~=0 or writeAlpha(native,r.alpha) then released[native]=nil end
            end
        end
    end
end
local function restore()
    if shownLabel then hideOwn(shownLabel) end
    if owned then released[owned.native]=owned end
    owned,shownLabel=nil,nil
    retryRestores()
end
local function draftWait(bar,layer,native,db)
    restore()
    scheduleDraftRecovery(bar,layer,native,db)
end
local function ownPoint(label,native)
    local known,fn=member(label,"GetPoint")
    local countKnown,countFn=member(label,"GetNumPoints")
    if not known or not countKnown then return false end
    if countFn~=nil and (type(countFn)~="function" or read(countFn,label)~=1) then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local ok,a,b,c,x,y=pcall(fn,label,1)
    return ok and ordinary(a) and ordinary(b) and ordinary(c) and number(x) and number(y)
        and a=="CENTER" and rawequal(b,native) and c=="CENTER" and math.abs(x)<=.01 and math.abs(y)<=.01
end
local function ownFont(label,font,size)
    local known,fn=member(label,"GetFont")
    if not known then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local ok,a,b,c=pcall(fn,label)
    return ok and ordinary(a) and ordinary(c) and number(b) and a==font and math.abs(b-size)<=.01 and c=="OUTLINE"
end
local function currentNativeText(bar,layer,native)
    if not accessible(bar) or read(bar.IsVisible,bar)~=true then return false end
    local ok,overlay=member(bar,"OverlayFrame")
    if not ok or not rawequal(overlay or bar,layer) then return false end
    local readable,text=member(layer,"Text")
    if not readable then return false end
    if not text then
        local known,value=member(bar,"TextString")
        if not known then return false end;text=value
    end
    if not text and bar==MainMenuExpBar then text=MainMenuExpBarText end
    if not text then
        local known,status=member(bar,"StatusBar")
        if not known then return false end
        if status then local valid,value=member(status,"TextString");if not valid then return false end;text=value end
    end
    return rawequal(text,native)
end
local function ownDrawable(label,layer)
    local kind,parent=parentState(label)
    if kind=="cold" or kind=="known" and not rawequal(parent,layer) then return false end
    if not writable(label) or not fieldMatches(label,"IsShown",true) or not fieldMatches(label,"IsVisible",true) then return false end
    local known,fn=member(label,"GetEffectiveAlpha")
    if not known then return false end
    if fn==nil then return true end
    local value=type(fn)=="function" and number(read(fn,label))
    return value~=nil and value~=false and value>0 and value<=1
end
local liveEvents = {"PLAYER_ENTERING_WORLD","PLAYER_XP_UPDATE","PLAYER_LEVEL_UP",
    "PLAYER_MAX_LEVEL_UPDATE","QUEST_TURNED_IN","EDIT_MODE_LAYOUTS_UPDATED","CVAR_UPDATE","ADDON_LOADED","PLAYER_REGEN_ENABLED"}
local events,listening,recoveryListening
local registrationRetry={}
-- An event writer's return is not the native subscription. Recheck the
-- actual receipt on ordinary refreshes and bound retries on cold reads.
local function eventState(event)
    local known,reader=member(events,"IsEventRegistered")
    if not known then return nil,true end
    if reader==nil then return nil,false end
    local value=read(reader,events,event)
    if type(value)=="boolean" then return value,true end
    return nil,true
end
local function eventWrite(event,wanted)
    local observed,available=eventState(event)
    if observed==wanted then return true end
    local result=accepted(wanted and events.RegisterEvent or events.UnregisterEvent,events,event)
    if available then return eventState(event)==wanted end
    return result
end
local function shouldRetry(key)
    local prior,t=registrationRetry[key],clock()
    if prior==nil or t and (type(prior)~="number" or t<prior or t-prior>=.5) then
        registrationRetry[key]=t or true;return true
    end
    return false
end
local function syncEvent(event,want,receipts)
    local observed,available=eventState(event)
    local key=(want and "+" or "-")..event
    if observed==want or not available and (want and receipts[event]==true or not want and receipts[event]==nil) then
        receipts[event]=want and true or nil;registrationRetry[key]=nil;return
    end
    -- A no-op or opaque write does not prove registration. Retain failed
    -- removals until the native receipt settles; no extra ticker is used.
    if want then receipts[event]="pending" end
    if shouldRetry(key) then
        if eventWrite(event,want) then receipts[event]=want and true or nil;registrationRetry[key]=nil
        else receipts[event]="pending" end
    end
end
local function watchEvents(wanted)
    if wanted then
        listening=listening or {};recoveryListening=nil
        for _,event in ipairs(liveEvents)do syncEvent(event,true,listening) end
    elseif listening then
        for event in pairs(listening)do syncEvent(event,false,listening) end
        if not next(listening) then listening=nil;registrationRetry={} end
    end
end
local recoveryEvents={"PLAYER_REGEN_ENABLED","EDIT_MODE_LAYOUTS_UPDATED"}
local function watchRecovery()
    if needsRecovery() then
        recoveryListening=recoveryListening or {}
        for _,event in ipairs(recoveryEvents)do
            if not (listening and listening[event]) then syncEvent(event,true,recoveryListening) end
        end
    elseif recoveryListening then
        for event in pairs(recoveryListening)do syncEvent(event,false,recoveryListening) end
        if not next(recoveryListening) then recoveryListening=nil end
    end
end
-- The Experience index is authoritative. Camelot PetExpBar also sets
-- isExpBar, so that flag by itself is not safe for replacing a whole bar.
local function playerBar()
    local manager=StatusTrackingBarManager
    local idx=StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum and StatusTrackingBarInfo.BarsEnum.Experience
    if not number(idx) or not accessible(manager) then return end
    after(manager,"UpdateBarsShown")
    for _,container in ipairs(ordinaryTable(manager.barContainers)) do
        if accessible(container) then
            after(container,"ApplyPendingBarToShow")
            after(container,"UpdateDividers")
            local bar=ordinaryTable(container.bars)[idx]
            if accessible(bar) then
                if writable(bar) then watchVisibility(bar) end
                if rawequal(read(container.GetShownBar,container),bar) and read(bar.IsVisible,bar)==true
                    and read(bar.GetParent,bar)==container then return bar,container,idx end
            end
        end
    end
end
-- The Experience widget, container border and pooled divider frames are
-- siblings. Never dim the container itself (its fades and next bar are shared).
local function ownsXP(r)
    local c,b=r.container,r.bar
    return accessible(c) and accessible(b) and rawequal(ordinaryTable(c.bars)[r.index],b)
        and rawequal(read(c.GetShownBar,c),b) and rawequal(read(b.GetParent,b),c)
        and read(b.IsVisible,b)==true
end
local function restoreArt(r,keep)
    local complete=true
    for region,original in pairs(r.art) do
        if not (keep and keep[region]) then
            local a=accessible(region) and alpha(region)
            if a and (a~=0 or accessible(r.container) and rawequal(read(region.GetParent,region),r.container)
                and writeAlpha(region,original)) then
                r.art[region]=nil
            else
                complete=false
            end
        end
    end
    return complete
end
local function maskArt(r)
    local c=r.container
    local known,border=member(c,"BarFrameTexture")
    local available,pool=member(c,"HorizontalDividersPool")
    if not known or not available or not ownsXP(r) then return false end
    local active={}
    if border~=nil then
        if not accessible(border) then return false end
        active[border]=true
    end
    if pool~=nil then
        if type(pool)~="table" then return false end
        local ok,enumerate=member(pool,"EnumerateActive")
        if not ok or type(enumerate)~="function" then return false end
        local count=0
        for tick in enumerate(pool) do
            count=count+1
            if count>128 or not accessible(tick) or read(pool.IsActive,pool,tick)~=true then return false end
            active[tick]=true
        end
    end
    if not restoreArt(r,active) then return false end
    for region in pairs(active) do
        if not rawequal(read(region.GetParent,region),c) then return false end
        local a=alpha(region)
        if not a then return false end
        if a~=0 then
            r.art[region]=nil
            if read(InCombatLockdown)~=false or not writable(region) or not ownsXP(r) then return false end
            if rawequal(region,border) then
                local ok,current=member(c,"BarFrameTexture")
                if not ok or not rawequal(current,region) then return false end
            else
                local ok,current=member(c,"HorizontalDividersPool")
                if not ok or not rawequal(current,pool) or read(pool.IsActive,pool,region)~=true then return false end
            end
            r.art[region]=a
            if not writeAlpha(region,0) then return false end
        end
    end
    return ownsXP(r) and alpha(r.bar)==0
end
local function releaseMeter()
    local r=meter.mask
    if r then
        local restored=restoreArt(r)
        if accessible(r.container) and accessible(r.bar) then
            local current=alpha(r.bar)
            if current and current~=0 then r.original=nil
            elseif current==0 and r.original and rawequal(ordinaryTable(r.container.bars)[r.index],r.bar)
                and rawequal(read(r.bar.GetParent,r.bar),r.container) and writeAlpha(r.bar,r.original) then r.original=nil end
        end
        if restored and not r.original then meter.mask=nil end
    end
    if meter.frame then meter.frame:Hide() end
end
local function countReady()
    local q=C_QuestLog
    local total=number(read(q and q.GetNumQuestLogEntries))
    local xp,count,unknown=0,0,0
    local seen={}
    if not total or total<0 or total>1000 then return end
    for i=1,total do
        local row=read(q.GetInfo,i)
        if type(row)=="table" and ordinary(row.isHeader) and not row.isHeader and ordinary(row.isHidden) and not row.isHidden then
            local id=number(row.questID)
            if id and id>0 and id%1==0 and not seen[id] and read(q.IsOnQuest,id)==true
                and (read(q.ReadyForTurnIn,id)==true or read(q.IsComplete,id)==true) then
                seen[id]=true
                count=count+1
                local reward=number(read(GetQuestLogRewardXP,id))
                if reward and reward>0 then xp=xp+reward else unknown=unknown+1 end
            end
        end
    end
    return xp,count,unknown
end
local function position(f)
    f:ClearAllPoints()
    local db=AT.db
    local x,y=number(db.xpMeterX),number(db.xpMeterY)
    if x and y then f:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
    else f:SetPoint("BOTTOM",UIParent,"BOTTOM",0,160) end
end
local pace
local function buildMeter()
    local f=CreateFrame("Frame",nil,UIParent)
    f:Hide()
    f:SetFrameStrata("LOW")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self)
        if AT.db and not AT.db.xpMeterLocked then self:StartMoving();self.dragDB=AT.db end
    end)
    local function stop(self)
        if not self.dragDB then return end
        self:StopMovingOrSizing()
        local x,y=self:GetCenter()
        if self.dragDB==AT.db and number(x) and number(y) then AT.db.xpMeterX,AT.db.xpMeterY=x,y end
        self.dragDB=nil
    end
    f:SetScript("OnDragStop",stop)
    f:SetScript("OnHide",function(self)
        stop(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    f:SetScript("OnMouseUp",function(self,b)
        if b=="RightButton" and AT.db then stop(self);AT.db.xpMeterLocked=not AT.db.xpMeterLocked end
    end)
    f:SetScript("OnEnter",function(self)
        if GameTooltip then
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText(self.title)
            GameTooltip:AddLine(self.detail,1,.83,.46,true)
            if self.pace~="" then GameTooltip:AddLine(self.pace,1,1,1) end
            GameTooltip:AddLine(AT.db.xpMeterLocked and "Right-click to unlock" or "Drag to move. Right-click to lock.",.8,.8,.8)
            GameTooltip:Show()
        end
    end)
    f:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    local function band(order,r,g,b,a)
        local v=f:CreateTexture(nil,"ARTWORK",nil,order)
        v:SetColorTexture(r,g,b,a)
        return v
    end
    f.edge=band(0,.05,.04,.03,.85)
    f.current=band(2,.31,.44,.88,1)
    f.ready=band(3,.89,.70,.29,.9)
    f.rest=band(4,.60,.50,.88,.95)
    local function makeLabel(alignment)
        local label=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        label:SetWordWrap(false)
        label:SetJustifyH(alignment)
        label:SetShadowOffset(1,-1)
        label:SetShadowColor(0,0,0,1)
        return label
    end
    local labels={progress=makeLabel("LEFT"),rate=makeLabel("RIGHT")}
    meter.labels=labels
    f:SetScript("OnUpdate",function(self,dt)
        self.age=(self.age or 0)+dt
        if self.age<10 then return end
        self.age=0
        local s=meter.session
        if s and s.owner==AT.char then
            local current=pace(s.level,s.xp,s.cap)
            if current~=self.pace then
                self.pace=current
                labels.rate:SetText(current)
                if labels.reflow then labels.reflow() end
            end
        end
    end)
    return f
end
pace=function(level,xp,cap)
    local now=number(read(GetTime))
    local state=meter.session
    if not now then return "" end
    if not state or state.owner~=AT.char or now<state.start or level<state.level or level>state.level+1
        or level==state.level and (xp<state.xp or cap~=state.cap) then
        meter.session={owner=AT.char,start=now,level=level,xp=xp,cap=cap,gain=0}
        return ""
    end
    state.gain=state.gain+xp-state.xp+(level>state.level and state.cap or 0)
    state.level,state.xp,state.cap=level,xp,cap
    local elapsed=now-state.start
    if elapsed<1 or state.gain<=0 then return "" end
    local rate=state.gain*3600/elapsed
    local mins=math.ceil((cap-xp)*60/rate)
    return ("%d XP/h · level in %dh %02dm"):format(math_floor(rate),math_floor(mins/60),mins%60)
end
-- 71619 EditModeManager returns its uninitialized field (nil) before
-- the first Edit Mode session. Only a successful ordinary read can
-- establish that nil. Missing, refused and opaque readers stay unknown.
local function editState()
    local manager=EditModeManagerFrame
    if not ordinary(manager) then return end
    if manager==nil then return false end
    if not accessible(manager) then return end
    local known,reader=member(manager,"IsEditModeActive")
    if not known then return end
    local value,ok=read(reader,manager)
    if not ok then return end
    if value==true then return true end
    if value==nil or value==false then return false end
end
local function paintMeter(allowMask)
    local level=number(read(UnitLevel,"player"))
    local cap=number(read(UnitXPMax,"player"))
    local xp=number(read(UnitXP,"player"))
    if not level or level<=0 then return nil,"Waiting for readable player level." end
    local known,capReader=member(ordinaryTable(GameRulesUtil),"IsPlayerAtEffectiveMaxLevel")
    local atCap=read(capReader)
    if known and capReader==nil then
        local maxLevel=number(read(GetMaxPlayerLevel))
        if maxLevel and maxLevel>0 then atCap=level>=maxLevel end
    end
    local disabled=read(IsXPUserDisabled)
    if atCap==true then return nil,"XP bar hidden at maximum level." end
    if disabled==true then return nil,"XP gain is disabled." end
    if atCap~=false or disabled~=false or not cap or cap<=0 or not xp or xp<0 or xp>=cap then
        return nil,"Waiting for readable player XP."
    end
    local other=_G["WowdeeXPBar"]
    if ordinary(other) and other and accessible(other) and read(other.IsVisible,other)==true then
        local opacity=number(read(other.GetEffectiveAlpha,other))
        if not opacity or opacity>0 then
            return nil,"Wowdee's XP bar is visible. Turn off its XP bar, then recheck Replace XP Bar."
        end
    end
    -- A missing, hidden or already transparent stock bar needs no mask.
    -- Only adopt an ordinary visible Experience slot after our own paint succeeds.
    local bar,parent,index
    if allowMask or meter.mask then bar,parent,index=playerBar() end
    local lease=meter.mask
    if lease and (not allowMask or not lease.original or lease.bar~=bar or lease.container~=parent) then
        releaseMeter()
        if meter.mask then return nil,"Waiting to restore the previous XP bar." end
        lease=nil
    end
    local mask=false
    if bar then
        local opacity=alpha(bar)
        if lease and opacity~=0 then
            return nil,"The stock XP bar changed. Waiting for its next update."
        end
        if allowMask and not lease and opacity~=0 then
            if read(InCombatLockdown)~=false then return nil,"XP replacement will retry after combat." end
            if opacity~=1 or not writable(bar) then return nil,"The visible stock XP bar cannot be safely replaced." end
            mask=true
        end
    end
    local width=number(read(UIParent.GetWidth,UIParent))
    if not width or width<100 then return end
    local db=AT.db
    local function setting(key,lo,hi,default)
        return math_min(hi,math_max(lo,math_floor((number(db[key]) or default)+.5)))
    end
    local requested=setting("xpMeterWidth",320,1600,840)
    local height=setting("xpMeterHeight",12,64,28)
    local scale=setting("xpMeterScale",50,200,100)/100
    local available=number(read(UIParent.GetHeight,UIParent))
    if available and available>0 then scale=math_min(scale,(available-4)/(height+64)) end
    if scale<=0 then return end
    local w=math_min(requested*scale,width-24)
    local fill=height*scale
    local inverted=ordinary(db.xpMeterInvert) and db.xpMeterInvert==true
    local gap=math_max(1,2*scale)
    local textSize=math_max(8,math_floor(math_min(24*scale,w/25)))
    local inner=w-2*gap
    if not meter.frame then meter.frame=buildMeter() end
    local f=meter.frame
    local labels=meter.labels
    -- Measure the actual strings in UI units. Use one common size, keeping
    -- the complete pace text at the opposite edge of the same baseline.
    local function layout()
        local left,right=labels.progress,labels.rate
        local size=textSize
        local function measure(label)
            local font=label:GetFont()
            label:SetFont(font,size,"OUTLINE")
            return number(read(label.GetUnboundedStringWidth,label))
        end
        local a,b=measure(left),measure(right)
        local reserve=math_max(6,4*gap)+4
        local function pairFits()
            return a and b and a>0 and (b>0 or f.pace=="") and a+b+reserve<=inner
        end
        if not pairFits() and a and b and a>0 and b>0 then
            size=math_max(8,math_min(size,math_floor(size*(inner-reserve)/(a+b))))
            a,b=measure(left),measure(right)
            -- Font hinting can round individual glyphs up at the new size.
            if not pairFits() and size>8 then
                size=size-1
                a,b=measure(left),measure(right)
            end
        end
        local shared=pairFits()
        if not shared then
            local longest=math_max(a or 0,b or 0)
            if longest>inner then
                size=math_max(8,math_floor(size*(inner-2)/longest))
                a,b=measure(left),measure(right)
            end
        end
        local function fit(label,span)
            label:SetWidth(shared and span+2 or inner)
            label:SetWordWrap(not shared)
            if label.SetNonSpaceWrap then label:SetNonSpaceWrap(not shared) end
            return math_max(size+gap*2,number(read(label.GetStringHeight,label)) or 0)
        end
        local first,second=fit(left,a or 0),fit(right,b or 0)
        local step=shared and 0 or first+gap
        local block=gap+math_max(first,step+second)
        local offset=inverted and block or 0
        if f.width~=w or f.settings~=db or labels.fill~=fill or labels.block~=block
            or labels.offset~=offset or labels.gap~=gap or labels.step~=step then
            f:SetSize(w,fill+block)
            if not f.dragDB then position(f) end
            f.width,f.settings=w,db
            labels.fill,labels.block,labels.offset,labels.gap,labels.step=fill,block,offset,gap,step
            left:ClearAllPoints()
            right:ClearAllPoints()
            local start=inverted and "TOPLEFT" or "BOTTOMLEFT"
            local finish=inverted and "TOPRIGHT" or "BOTTOMRIGHT"
            local y=inverted and -1 or 1
            left:SetPoint(start,f,start,gap,y*(fill+gap))
            right:SetPoint(finish,f,finish,-gap,y*(fill+gap+step))
        end
        return offset
    end
    if meter.dirty or meter.owner~=AT.char or meter.level~=level then
        meter.dirty=false
        meter.reward,meter.count,meter.unknown=countReady()
        meter.owner,meter.level=AT.char,level
    end
    local reserve=number(read(GetXPExhaustion))
    local rested=math_max(0,reserve or 0)
    local function strip(v,start,length,h,y)
        if length<=0 then v:Hide();return end
        v:ClearAllPoints();v:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",start,y)
        v:SetSize(length,h);v:Show()
    end
    local length=w
    local boundary=length*xp/cap
    f.pace=pace(level,xp,cap)
    f.title=("Level %d  -  %d / %d XP"):format(level,xp,cap)
    f.detail=reserve and ("Rested %d XP"):format(rested) or "Rested XP unavailable"
    local summary=("Level %d · %d%%"):format(level,percent(xp,cap))
    if meter.count and meter.count>0 then
        local note=("%d ready  +%d XP"):format(meter.count,meter.reward)
        if meter.unknown>0 then note=note..(" (%d unknown)"):format(meter.unknown) end
        f.detail=f.detail.."   "..note
        summary=summary.."  |cffe2b24a"..note.."|r"
    end
    labels.progress:SetText(summary)
    labels.rate:SetText(f.pace)
    local function reflow()
        local offset=layout()
        strip(f.edge,0,w,fill,offset)
        strip(f.current,0,boundary,fill,offset)
        strip(f.ready,boundary,length*math_min(cap-xp,meter.reward or 0)/cap,fill,offset)
        strip(f.rest,boundary,length*math_min(cap-xp,rested)/cap,fill*2/7,offset+fill*5/7)
    end
    labels.reflow=reflow
    reflow()
    f:Show()
    if read(f.IsVisible,f)~=true or (number(read(f.GetEffectiveAlpha,f)) or 0)<=0 then return end
    if mask and bar then
        local receipt={bar=bar,container=parent,index=index,original=1,art={}}
        if not ownsXP(receipt) or alpha(bar)~=1 then return end
        meter.mask=receipt
        if not writeAlpha(bar,0) then return end
    end
    if meter.mask and not maskArt(meter.mask) then return nil,"Waiting for accessible stock XP artwork." end
    return true
end

local meterEvents={"QUEST_LOG_UPDATE","QUEST_WATCH_UPDATE","UPDATE_EXHAUSTION","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED","ENABLE_XP_GAIN","DISABLE_XP_GAIN"}
function AT.GetXPMeterStatus()
    return meter.reason
end
function AT.RefreshPlayerXPBar()
    meter.reason=nil
    local db = AT.db
    local wanted = not not (db and db.enabled ~= false and db.playerXPPercent)
    local replace=db and db.enabled~=false and db.xpMeter==true or false
    watchEvents(wanted or replace)
    if replace or meter.listening then
        meter.listening=meter.listening or {}
        for _,event in ipairs(meterEvents) do syncEvent(event,replace,meter.listening) end
        if not replace and not next(meter.listening) then meter.listening=nil end
    end
    if replace then
        cancelDraftRecovery()
        restore()
        local editing=editState()
        if editing~=true then
            local ok,painted,reason=pcall(paintMeter,editing==false)
            if ok and painted then
                if editing==nil and not meter.mask then
                    meter.reason="NQT XP bar shown. Edit Mode status unavailable, so the stock bar was left unchanged."
                end
                return true
            end
            releaseMeter()
            watchRecovery()
            meter.reason=ok and reason or "XP bar could not be displayed. Check the interface layout."
            return false,meter.reason
        end
        releaseMeter()
        watchRecovery()
        meter.reason="Exit Edit Mode to show the XP bar."
        return false,meter.reason
    elseif meter.frame or meter.mask then
        releaseMeter()
        meter.dirty,meter.session=true,nil
    end
    if not wanted then
        pending,layoutPending=nil,nil;cancelDraftRecovery();restore();watchRecovery();return
    end
    if expired(layoutPending) then layoutPending=nil end
    if layoutPending then return end
    local edit=EditModeManagerFrame
    if edit and type(edit.IsEditModeActive)=="function" then
        local ok,active=pcall(edit.IsEditModeActive,edit)
        if not ok or issecretvalue and issecretvalue(active) then return end
        if active==true then cancelDraftRecovery();restore();return end
    end
    retryRestores()
    if not UnitXP or not UnitXPMax then cancelDraftRecovery();restore();return end
    local manager = StatusTrackingBarManager
    after(manager,"UpdateBarsShown")
    -- The manager starts a fade. The new bar can appear long after the
    -- manager hook and the XP event, with no second notification.
    for _, container in ipairs(ordinaryTable(accessible(manager) and manager.barContainers)) do
        after(container,"ApplyPendingBarToShow")
            after(container,"UpdateDividers")
    end
    local bar, layer, native = xpTarget(manager)
    -- Keep the native visibility hooks armed, but don't sample XP until
    -- there is a current XP text region to render.
    if not bar then cancelDraftRecovery();restore();return end
    local current,currentKnown=read(UnitXP,"player")
    local maximum,maxKnown=read(UnitXPMax,"player")
    -- An ordinary missing sample can outlast the event and its next-frame
    -- refresh. Leave Blizzard text intact while the existing bounded draft
    -- retry rechecks the current bar. Never retry a denied or secret read.
    if currentKnown and maxKnown and (current==nil or maximum==nil)
        and (current==nil or number(current) and current>=0)
        and (maximum==nil or number(maximum) and maximum>0) then
        draftWait(bar,layer,native,db)
        return
    end
    local shownPercent = percent(current,maximum)
    if not shownPercent then cancelDraftRecovery();restore();return end
    local label = labels[layer]
    if not label then
        local now=clock()
        local at=labelRetryAt[layer]
        if now and at and now>=at and now-at<.25 then draftWait(bar,layer,native,db);return end
        labelRetryAt[layer]=now
        local ok,newLabel=pcall(layer.CreateFontString,layer,nil,"OVERLAY","GameFontHighlightSmall",7)
        -- An ordinary addon-created region can temporarily reject access.
        -- Keep that draft before checking native writability; do not
        -- create another FontString for each XP or layout event.
        if not ok or not ordinary(newLabel) or type(newLabel)~="table" then draftWait(bar,layer,native,db);return end
        label=newLabel;labels[layer]=label;labelRetryAt[layer]=nil
    end
    if not writable(label) then draftWait(bar,layer,native,db);return end
    local kind,parent=parentState(label)
    if kind=="cold" then draftWait(bar,layer,native,db);return end
    if kind=="known" and not rawequal(parent,layer) then
        -- The addon owns this label, but the current native layer no
        -- longer owns its geometry. Retire only our region and use a
        -- bounded new allocation rather than caching a wrong parent.
        hideOwn(label);labels[layer],labelReady[label],anchors[label],paint[label]=nil,nil,nil,nil
        labelRetryAt[layer]=clock();draftWait(bar,layer,native,db);return
    end
    if not labelReady[label] then
        if not hideOwn(label) then draftWait(bar,layer,native,db);return end
        labelReady[label]=true
    end
    cancelDraftRecovery()
    if anchors[label]~=native or not ownPoint(label,native) then
        local known,clear=member(label,"ClearAllPoints")
        if not known or clear~=nil and not accepted(clear,label)
            or not accepted(label.SetPoint,label,"CENTER",native,"CENTER",0,0) or not ownPoint(label,native) then
            anchors[label]=nil;hideOwn(label);restore();return
        end
        anchors[label]=native
    end
    local size=math_max(8,math_min(28,math_floor((number(db.playerXPPercentSize) or 12)+.5)))
    local font=native.GetFont and read(native.GetFont,native) or (not native.GetFont and STANDARD_TEXT_FONT)
    if not ordinary(font) or type(font)~="string" or font=="" then restore();return end
    local state=paint[label]
    if not state then state={};paint[label]=state end
    if state.font~=font or state.size~=size or not ownFont(label,font,size) then
        state.font,state.size=nil,nil
        if not accepted(label.SetFont,label,font,size,"OUTLINE") or not ownFont(label,font,size) then hideOwn(label);restore();return end
        state.font,state.size=font,size
    end
    local text=shownPercent.."%"
    if state.percent~=shownPercent or not fieldMatches(label,"GetText",text) then
        state.percent=nil
        if not accepted(label.SetText,label,text) or not fieldMatches(label,"GetText",text) then hideOwn(label);restore();return end
        state.percent=shownPercent
    end
    local nativeAlpha=alpha(native)
    local nativeKind,nativeParent=parentState(native)
    if nativeAlpha==nil or nativeKind=="cold" then hideOwn(label);restore();return end
    if nativeKind=="known" and not (rawequal(nativeParent,layer) or rawequal(nativeParent,bar)
        or ordinary(bar.StatusBar) and rawequal(nativeParent,bar.StatusBar)) then hideOwn(label);restore();return end
    if owned and (owned.native~=native or sameNative(owned)~=true) then
        restore()
        nativeAlpha=alpha(native)
        if nativeAlpha==nil then hideOwn(label);return end
    end
    if shownLabel and shownLabel~=label and not hideOwn(shownLabel) then hideOwn(label);restore();return end
    if not fieldMatches(label,"IsShown",true) or shownLabel~=label then
        if not accepted(label.Show,label) then hideOwn(label);restore();return end
    end
    if not ownDrawable(label,layer) or not currentNativeText(bar,layer,native) then hideOwn(label);restore();return end
    nativeAlpha=alpha(native);nativeKind,nativeParent=parentState(native)
    if nativeAlpha==nil or nativeKind=="cold" or nativeKind=="known" and not (rawequal(nativeParent,layer) or rawequal(nativeParent,bar)
        or ordinary(bar.StatusBar) and rawequal(nativeParent,bar.StatusBar)) then hideOwn(label);restore();return end
    shownLabel=label
    -- A positive native repaint retires the old mask lease. Only claim
    -- our fresh original alpha after native SetAlpha actually accepts zero.
    if nativeAlpha~=0 then
        if owned and owned.native==native then owned=nil end
        released[native]=nil
        local receipt={native=native,alpha=nativeAlpha,layer=layer,bar=bar,parent=nativeParent}
        if sameNative(receipt)~=true or not writeAlpha(native,0) then restore();return end
        owned=receipt
    elseif not owned then
        local previous=released[native]
        if previous and sameNative(previous)==true then owned=previous;released[native]=nil end
        -- An already hidden native text owned by some other feature is
        -- not an alpha lease. The independent XP percent is still usable.
    end

end

events=CreateFrame("Frame")
-- Bootstrap saved enabled settings independently of the Options window.
pcall(events.RegisterEvent,events,"PLAYER_LOGIN")
events:SetScript("OnEvent", function(_,event,arg)
    if AT.db and AT.db.xpMeter and AT.db.enabled~=false then
        if event=="QUEST_LOG_UPDATE" or event=="QUEST_WATCH_UPDATE" or event=="QUEST_TURNED_IN"
            or event=="PLAYER_LEVEL_UP" or event=="PLAYER_ENTERING_WORLD" then meter.dirty=true end
        if event=="QUEST_LOG_UPDATE" or event=="QUEST_WATCH_UPDATE" or event=="UPDATE_EXHAUSTION" then
            queueRefresh()
            return
        end
    end
    if event == "PLAYER_LOGIN" then accepted(events.UnregisterEvent,events,event) end
    if event == "PLAYER_XP_UPDATE" and arg and arg ~= "player" then return end
    if event == "CVAR_UPDATE" and type(arg)=="string" and arg:lower()~="xpbartext" then return end
    if event == "ADDON_LOADED" and arg ~= "Blizzard_ActionBar" and arg ~= "Blizzard_StatusTrackingBar" then return end
    if event == "EDIT_MODE_LAYOUTS_UPDATED" then queueLayoutRefresh();return end
    AT.RefreshPlayerXPBar()
    queueRefresh()
end)

-- Observe the native lifecycle without registering a custom system, changing
-- saved layouts, touching Questie, or calling protected Edit Mode methods.
if EventRegistry and type(EventRegistry.RegisterCallback)=="function" then
    pcall(EventRegistry.RegisterCallback,EventRegistry,"EditMode.Enter",queueLayoutRefresh,events)
    pcall(EventRegistry.RegisterCallback,EventRegistry,"EditMode.Exit",queueLayoutRefresh,events)
end
