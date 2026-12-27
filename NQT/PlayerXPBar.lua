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
    if not owned and not (needsRecovery and needsRecovery()) and not (AT.db and AT.db.enabled~=false and AT.db.playerXPPercent) then return end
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
    if pending or layoutPending or not (needsRecovery and needsRecovery()) and not (AT.db and AT.db.playerXPPercent and AT.db.enabled~=false) then return end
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
needsRecovery=function()return next(released)~=nil or next(pendingHide)~=nil end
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
function AT.RefreshPlayerXPBar()
    local db = AT.db
    local wanted = not not (db and db.enabled ~= false and db.playerXPPercent)
    watchEvents(wanted)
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
