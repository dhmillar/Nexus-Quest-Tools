local _, AT = ...

local function readable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function questMenusEnabled()
    return not AT.db or AT.db.enabled~=false
end
local function secretTrackerBuild()
    local version,build
    if type(GetBuildInfo)=="function" then
        local ok,v,b=pcall(GetBuildInfo)
        if ok and readable(v) and readable(b) then version,build=v,b end
    end
    local numeric=(type(build)=="string" or type(build)=="number") and tonumber(build)
    return not (version=="1.60.1" and type(numeric)=="number" and numeric>0
        and numeric%1==0 and numeric<71542)
end

local function validID(id)
    return readable(id) and type(id) == "number" and id > 0 and id % 1 == 0
end

local function textFor(id)
    if AT.IsQuestExcluded(id) then return "Nexus Quest Tools: Include quest again" end
    return "Nexus Quest Tools: Exclude this quest"
end

local function readFrame(frame, key)
    if not readable(frame) or not frame then return end
    local ok, result = pcall(function() return frame[key] end)
    if ok and readable(result) then return result end
end

local function invoke(frame, method)
    local fn = readFrame(frame, method)
    if type(fn) ~= "function" then return end
    local ok, result = pcall(fn, frame)
    if ok and readable(result) then return result end
end

local orderedClick=AT.TakeOrderClick and AT.TakeOrderClick("menu")
local function changeOrder(id,direct)
    local toggle=direct~=false and orderedClick or AT.ToggleQuestTrackingOrder
    local ok, result, position = toggle(id)
    if AT.Say then
        if ok and result == "added" then
            AT.Say(position and ("Quest added to tracking order #" .. position .. ".") or "Quest added to tracking order.")
        elseif ok then AT.Say("Quest removed from tracking order.")
        elseif result == "full" then AT.Say("Tracking order is full (10 quests). Ctrl-click a queued quest to remove it.")
        elseif result == "excluded" then AT.Say("Include this quest again before adding it to the order.")
        elseif result == "complete" then AT.Say("That quest chain is already complete.")
        elseif result == "unverified" then AT.Say("No unfinished step in that quest chain could be verified.")
        else AT.Say("This quest could not be put in the tracking order.") end
    end
end

-- Explicit clicks on a validated Quest Search result use the same order path.
local searchKey={}
function AT.TakeOrderSearchKey()
    AT.TakeOrderSearchKey=nil
    return searchKey
end
function AT.ChangeQuestTrackingOrderFromSearch(id,key)
    if not questMenusEnabled() or not validID(id) or not AT.char then return end
    changeOrder(id,rawequal(key,searchKey))
end

local function orderLabel(id)
    return AT.GetQuestOrderPosition(id) and "Remove from Tracking Order" or "Add to Tracking Order"
end

local function ctrlLeft(button, id)
    if not questMenusEnabled() or button ~= "LeftButton" or not IsControlKeyDown or not IsControlKeyDown()
        or (IsShiftKeyDown and IsShiftKeyDown()) or (IsAltKeyDown and IsAltKeyDown())
        or not validID(id) then return false end
    changeOrder(id)
    return true
end
-- Browsing a quest must never select/watch it in the native log or route it.
local function addSearchOption(root,id,owner,key,live)
    local character,profile=AT.char,AT.db
    local ok,guid=pcall(UnitGUID,"player")
    if not ok or not readable(guid) or type(guid)~="string" or guid=="" then return end
    root:CreateButton("Show in Quest Search",function()
        if not questMenusEnabled() or not rawequal(AT.char,character) or not rawequal(AT.db,profile)
            or key and readFrame(owner,key)~=id or live and not live() then return end
        local currentOK,current=pcall(UnitGUID,"player")
        if not currentOK or not readable(current) or current~=guid then return end
        local opened,reason
        if AT.OpenQuestInSearch then opened,reason=AT.OpenQuestInSearch(id) end
        if not opened and AT.Say then AT.Say(reason or ("Quest #"..id.." is not available in Quest Search.")) end
    end)
end
local function addOption(root, id, owner, key)
    if not questMenusEnabled() or not validID(id) or not AT.char then return end
    addSearchOption(root,id,owner,key)
    root:CreateButton(textFor(id), function() AT.ToggleQuestExcluded(id) end)
    root:CreateButton(orderLabel(id), function() changeOrder(id) end)
    if AT.GetTrackingOrderCount() > 0 then
        root:CreateButton("Reset Tracking Order", AT.ResetTrackingOrder)
    end
end

local function questFromFocus(predicate)
    local foci
    if GetMouseFoci then
        local ok, result = pcall(GetMouseFoci)
        if ok and readable(result) and type(result) == "table" then foci = result end
    end
    if not foci and GetMouseFocus then
        local ok, result = pcall(GetMouseFocus)
        if ok and readable(result) and result then foci = {result} end
    end
    if not foci then return end
    for _, initial in ipairs(foci) do
        local frame = initial
        for _ = 1, 10 do
            if not readable(frame) or not frame then break end
            local id = predicate(frame)
            if validID(id) then return id end
            local parent = invoke(frame, "GetParent")
            if parent == frame then break end
            frame = parent
        end
    end
end

local function directContextID(context)
    if validID(context) then return context end
    return readFrame(context, "questID")
end

local function trackerMenu(owner, root, context)
    local id = directContextID(context)
    local source,key=context,validID(readFrame(context,"questID")) and "questID" or nil
    if not validID(id) then
        id = questFromFocus(function(frame)
            local module = readFrame(frame, "parentModule")
            -- Forever sets menu owner to the tracker container, not the clicked row.
            if module and invoke(module, "GetContextMenuParent") == owner then
                local candidate=readFrame(frame,"id")
                if validID(candidate) then source,key=frame,"id";return candidate end
            end
        end)
    end
    addOption(root,id,source,key)
end

local function questLogMenu(owner, root, context)
    -- The log title button owns its right-click menu. The same tag is also
    -- used by user waypoints; those have no questID and get no addon entry.
    local id = directContextID(context)
    if not validID(id) then id = readFrame(owner, "questID") end
    addOption(root,id,owner,validID(readFrame(owner,"questID")) and "questID" or nil)
end

local rows = setmetatable({}, {__mode="k"})
local attachedScrollBoxes = setmetatable({}, {__mode="k"})
local function nativeLogID(row)
    if readFrame(row, "Checkbox") then return readFrame(row, "questID") end
end


local function trackerBlockID(block)
    local module = readFrame(block, "parentModule")
    if module and (module == QuestObjectiveTracker or module == CampaignQuestObjectiveTracker) then
        return readFrame(block, "id")
    end
end

local function nativeLogObjectiveID(row)
    return readFrame(row, "questID")
end


local function redrawInline(row, data, index)
    local label = readFrame(row, data.label)
    if not label or type(label.GetText) ~= "function" or type(label.SetText) ~= "function" then return false end
    local text = label:GetText()
    if not readable(text) or type(text) ~= "string" then return true end
    local previous = data.prefix
    local original = text
    if previous and text:sub(1, #previous) == previous then original = text:sub(#previous + 1) end
    local prefix = index and original ~= "" and ("|cff4af2db" .. index .. ".|r ") or nil
    local wanted = (prefix or "") .. original
    if wanted ~= text then label:SetText(wanted) end
    data.prefix = prefix
    return true
end
local function fullMapOpen()
    return invoke(WorldMapFrame, "IsMaximized") == true
        and invoke(WorldMapFrame, "IsShown") ~= false
end
local function redraw(row, data)
    local index = questMenusEnabled() and not (data.hideOnMax and fullMapOpen()) and AT.GetQuestOrderPosition(data.getID(row))
    if data.inline and redrawInline(row, data, index) then return end
    if index then
        if not data.badge then
            local label = readFrame(row, data.label)
            if not label or not row.CreateFontString then return end
            data.badge = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            data.badge:SetPoint("TOPRIGHT", label, "TOPLEFT", -4, 0)
            data.badge:SetTextColor(0.3, 0.95, 0.82)
        end
        local text=invoke(data.badge,"GetText")
        if data.last~=index or (type(text)=="string" or type(text)=="number") and tostring(text)~=tostring(index) then
            data.badge:SetText(tostring(index))
        end
        -- Only our own badge; no periodic native visibility writes on
        -- an already displayed exact region, but repair readable drift.
        if invoke(data.badge,"IsShown")~=true then data.badge:Show() end
    elseif data.badge and invoke(data.badge,"IsShown")~=false then
        data.badge:Hide()
    end
    data.last = index
end

local function plainMapQuest(id)
    return questMenusEnabled() and validID(id) and invoke(WorldMapFrame,"IsShown")==true
        and not (IsModifiedClick and IsModifiedClick())
        and not (IsControlKeyDown and IsControlKeyDown())
        and not (IsShiftKeyDown and IsShiftKeyDown())
        and not (IsAltKeyDown and IsAltKeyDown())
end
local function plainMapClick(button,id,stockProof)
    if button=="LeftButton" and plainMapQuest(id) and AT.FocusQuestFromWorldMap then
        if AT.InvalidateStitchedQuestClickLease then AT.InvalidateStitchedQuestClickLease(WorldMapFrame) end
        AT.FocusQuestFromWorldMap(id,stockProof)
    end
end

local nativeLogClick
local function attachClick(row, data, intercept, strict)
    if data.clickAttached then return end
    if intercept and secretTrackerBuild() then
        -- The native log title opens quest details (and Shift-click can
        -- change watches). Never replace that native script or invoke the
        -- original under an addon call stack on a secret-aura build.
        -- Preserve the stock click, then observe its positively accepted
        -- quest from a separate deferred receipt. Context menus and the
        -- NQT HUD still offer the same explicit queue actions.
        if not data.mapClick or not (C_Timer and type(C_Timer.After)=="function")
            or type(readFrame(row,"HookScript"))~="function"
            or not (InCombatLockdown and InCombatLockdown()==false)
            or invoke(row,"IsForbidden")~=false or invoke(row,"IsProtected")~=false then return end
        -- HookScript has no exact callback readback. A partially installed
        -- observer must remain inert rather than being appended repeatedly
        -- to a pooled native script after an ambiguous refusal.
        if data.clickAttachAttempted then return end
        data.clickAttachAttempted=true
        local accepted=false
        local ok,result=pcall(row.HookScript,row,"OnClick",function(self,button)
            if not accepted or self~=row or button~="LeftButton" or not questMenusEnabled()
                or not (InCombatLockdown and InCombatLockdown()==false) then return end
            local id=data.getID(self)
            if not validID(id) then return end
            local ctrl=IsControlKeyDown and IsControlKeyDown()
            local shift=IsShiftKeyDown and IsShiftKeyDown()
            local alt=IsAltKeyDown and IsAltKeyDown()
            if shift or alt or not ctrl and not plainMapQuest(id) then return end
            local function selected()
                local details=invoke(QuestMapFrame and QuestMapFrame.DetailsFrame,"GetQuestID")
                if not validID(details) then details=readFrame(QuestMapFrame and QuestMapFrame.DetailsFrame,"questID") end
                if details==id then return true end
                local get=readFrame(C_SuperTrack,"GetSuperTrackedQuestID")
                if type(get)~="function" then return false end
                local valid,value=pcall(get)
                return valid and readable(value) and value==id
            end
            -- Native details or a native supertrack must corroborate this
            -- physical row; never recreate a click from a pooled stale ID.
            if not selected() then return end
            local receipt={row=row,id=id,map=WorldMapFrame,db=AT.db,char=AT.char}
            nativeLogClick=receipt
            local armed,premature
            local queued,result=pcall(C_Timer.After,0,function()
                if armed==nil then premature=true;return end
                if not armed or nativeLogClick~=receipt then return end
                nativeLogClick=nil
                if not questMenusEnabled() or AT.db~=receipt.db or AT.char~=receipt.char
                    or WorldMapFrame~=receipt.map or invoke(WorldMapFrame,"IsShown")~=true
                    or not (InCombatLockdown and InCombatLockdown()==false)
                    or data.getID(row)~=id or not selected() then return end
                if ctrl then changeOrder(id)
                else plainMapClick(button,id) end
            end)
            armed=queued and not premature and readable(result) and result~=false
            if not armed and nativeLogClick==receipt then nativeLogClick=nil end
        end)
        accepted=ok and readable(result) and result~=false
        if accepted then data.clickAttached=true end
        return
    end
    if intercept and type(row.GetScript) == "function" and type(row.SetScript) == "function" then
        -- The Blizzard title template's XML installs an ordinary OnClick
        -- script. Consume only Ctrl+left; keep its original for all other clicks.
        if InCombatLockdown and InCombatLockdown() then return end
        local protected = row.IsProtected and row:IsProtected()
        if not protected then
            local original = row:GetScript("OnClick")
            if type(original) == "function" then
                local ok = pcall(row.SetScript, row, "OnClick", function(self, button, ...)
                    local id=data.getID(self)
                    if ctrlLeft(button,id) then return end
                    local result=original(self,button,...)
                    if data.mapClick then plainMapClick(button,id) end
                    return result
                end)
                if ok then data.clickAttached = true; return end
            end
        end
    end
    if not strict and type(row.HookScript) == "function" then
        data.clickAttached = pcall(row.HookScript, row, "OnClick", function(self, button)
            local id=data.getID(self)
            if not ctrlLeft(button,id) and data.mapClick then plainMapClick(button,id) end
        end)
    end
end
local function observe(row, getID, label, hookClick, intercept, inline, hideOnMax)
    if not row then return end
    local data = rows[row]
    if not data then
        data = {getID=getID, label=label, inline=inline, hideOnMax=hideOnMax, mapClick=getID==nativeLogID}
        rows[row] = data
    end
    if hookClick then attachClick(row, data, intercept) end
    redraw(row, data)
end

local function logRow(row)
    if not row then return end
    if rows[row] or (validID(nativeLogID(row)) and readFrame(row, "Text")) then
        observe(row, nativeLogID, "Text", true, true, false, true)
    end
end

local hookedLogUpdate, scanMapCircles
local function scanLog()
    if not questMenusEnabled() then return end
    local scrollFrame = QuestScrollFrame
    if not scrollFrame and QuestMapFrame and QuestMapFrame.QuestsFrame then
        scrollFrame = QuestMapFrame.QuestsFrame.ScrollFrame
    end
    if not hookedLogUpdate and type(QuestLogQuests_Update) == "function" and hooksecurefunc then
        -- Refreshing the log releases and repopulates its title pool.
        hookedLogUpdate = pcall(hooksecurefunc, "QuestLogQuests_Update", function() pcall(scanLog) end)
    end
    local pool = scrollFrame and scrollFrame.titleFramePool
    if pool and type(pool.EnumerateActive) == "function" then
        -- Forever uses a standard scroll frame with pooled quest title buttons.
        for row in pool:EnumerateActive() do logRow(row) end
        local objectives = scrollFrame.objectiveFramePool
        if objectives and type(objectives.EnumerateActive) == "function" then
            for row in objectives:EnumerateActive() do
                if validID(nativeLogObjectiveID(row)) and readFrame(row, "Text") then
                    observe(row, nativeLogObjectiveID, "Text", false, false, true, true)
                end
            end
        end
        if scanMapCircles then scanMapCircles(scrollFrame) end
        return
    end
    local box = scrollFrame and scrollFrame.ScrollBox
    if box and box.ForEachFrame then
        local events = ScrollBoxListMixin and ScrollBoxListMixin.Event
        if not attachedScrollBoxes[box] and events and events.OnDataRangeChanged and box.RegisterCallback then
            attachedScrollBoxes[box] = true
            box:RegisterCallback(events.OnDataRangeChanged, function() if questMenusEnabled() then box:ForEachFrame(logRow) end end, AT)
        end
        if not scrollFrame.IsVisible or scrollFrame:IsVisible() then box:ForEachFrame(logRow) end
    end
end

local poiVisuals = setmetatable({}, {__mode="k"})
local blockCircle = setmetatable({}, {__mode="k"})
local blockCircleHooks = setmetatable({}, {__mode="k"})
local circleSizes = setmetatable({}, {__mode="k"})

local function hideCircle(poi, owner)
    local visual = poi and poiVisuals[poi]
    if not visual or visual.owner ~= owner then return end
    visual.overlay:Hide()
    visual.owner = nil
end

local function drawCircle(poi, block, id, size)
    local index = questMenusEnabled() and AT.GetQuestOrderPosition(id)
    local poiID = invoke(poi, "GetQuestID")
    if not index or not poi or (validID(poiID) and poiID ~= id)
        or (poi.IsShown and not poi:IsShown()) then
        local visual = poi and poiVisuals[poi]
        local owner = validID(poiID) and poiID == id and visual and visual.owner or block
        hideCircle(poi, owner)
        return false
    end
    local visual = poiVisuals[poi]
    if not visual then
        -- Draw above all of the POI button's native textures without
        -- adding any mouse target or changing the underlying circle.
        local overlay = CreateFrame("Frame", nil, poi)
        overlay:SetPoint("CENTER", poi, "CENTER", -1, 0)
        overlay:SetSize(24, 24)
        overlay:SetFrameLevel(poi:GetFrameLevel() + 4)
        overlay:EnableMouse(false)
        local backing = overlay:CreateTexture(nil, "ARTWORK")
        backing:SetAllPoints(overlay)
        backing:SetTexture("Interface/AddOns/NQT/QueueBadge.tga")
        local number = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        number:SetPoint("CENTER", overlay, "CENTER", 0, 0)
        number:SetTextColor(1, 1, 1)
        number:SetShadowColor(0, 0, 0, 1)
        number:SetShadowOffset(1, -1)
        visual = {overlay=overlay, number=number}
        poiVisuals[poi] = visual
    end
    visual.owner = block
    size = size or 24
    if visual.index ~= index or visual.size ~= size then
        visual.overlay:SetSize(size, size)
        visual.number:SetText(tostring(index))
        -- Fit even the two-digit tenth entry entirely inside the dark disc.
        visual.number:SetFont(STANDARD_TEXT_FONT or "Fonts/FRIZQT__.TTF", math.floor(size * (index == 10 and .58 or .72) + .5), "OUTLINE")
        visual.index, visual.size = index, size
    end
    visual.overlay:Show()
    return true
end

local function drawBlockCircle(block)
    local poi = readFrame(block, "poiButton")
    local previous = blockCircle[block]
    if previous and previous ~= poi then hideCircle(previous, block) end
    if drawCircle(poi, block, trackerBlockID(block), circleSizes[block]) then
        blockCircle[block] = poi
    else
        blockCircle[block] = nil
    end
end
local function observeBlockCircle(block)
    if not blockCircleHooks[block] and hooksecurefunc then
        blockCircleHooks[block] = true
        if type(block.AddPOIButton) == "function" then
            pcall(hooksecurefunc, block, "AddPOIButton", drawBlockCircle)
        end
        if type(block.CheckAndReleasePOIButton) == "function" then
            pcall(hooksecurefunc, block, "CheckAndReleasePOIButton", function(self)
                hideCircle(blockCircle[self], self)
                blockCircle[self] = nil
            end)
        end
    end
    drawBlockCircle(block)
end
local function layoutSize(list)
    local sizes, positions = {}, {}
    for _, pair in ipairs(list) do
        local owner, poi = pair.owner, pair.poi
        sizes[owner] = 24
        if poi and type(poi.GetCenter)=="function" then
            local x,y = poi:GetCenter()
            if readable(x) and readable(y) and type(x)=="number" and type(y)=="number" then
                positions[#positions+1] = {block=owner, x=x, y=y}
                local left = invoke(readFrame(owner,pair.label), "GetLeft")
                if type(left)=="number" and left>x then
                    sizes[owner] = math.min(24, math.max(12, 2*(left-x-1)))
                end
            end
        end
    end
    table.sort(positions,function(a,b) return a.y>b.y end)
    for i=2,#positions do
        local a,b=positions[i-1],positions[i]
        if math.abs(a.x-b.x)<12 then
            local fit=math.max(12, math.floor(a.y-b.y-2))
            sizes[a.block] = math.min(fit,sizes[a.block])
            sizes[b.block] = math.min(fit,sizes[b.block])
        end
    end
    return sizes
end

local presses = setmetatable({}, {__mode="k"})
local function installPreciseClick(button, getID, mapClick)
    if not button then return end
    local data = presses[button]
    if not data then data={getID=getID,mapClick=mapClick}; presses[button]=data end
    attachClick(button,data,true,true)
end

local function idForHeader(button)
    return trackerBlockID(invoke(button,"GetParent"))
end
local function idForTrackerPOI(button)
    local block = invoke(button,"GetParent")
    if readFrame(block,"poiButton") == button then return trackerBlockID(block) end
end

local mapCircles = setmetatable({}, {__mode="k"})
local function idForMapPOI(button)
    if not fullMapOpen() then return end
    local id = nativeLogID(readFrame(button,"parent"))
    if id == invoke(button,"GetQuestID") then return id end
end
scanMapCircles = function(scrollFrame)
    local pool = readFrame(readFrame(scrollFrame,"Contents"),"buttonPool")
    local seen, displayed={},{}
    if fullMapOpen() and pool and type(pool.EnumerateActive) == "function" then
        for poi in pool:EnumerateActive() do
            local row = readFrame(poi,"parent")
            local id = idForMapPOI(poi)
            if validID(id) then
                displayed[#displayed+1]={owner=row,poi=poi,id=id,label="Text"}
                installPreciseClick(poi,idForMapPOI,true)
            end
        end
        local sizes=layoutSize(displayed)
        for _,pair in ipairs(displayed) do
            if drawCircle(pair.poi,pair.owner,pair.id,sizes[pair.owner]) then seen[pair.poi]=pair.owner end
        end
    end
    for poi, owner in pairs(mapCircles) do
        if seen[poi] ~= owner then hideCircle(poi, owner); mapCircles[poi]=nil end
    end
    for poi, owner in pairs(seen) do mapCircles[poi]=owner end
end

local function scanNativeTracker(module)
    if not module or not module.EnumerateActiveBlocks then return end
    local active={}
    module:EnumerateActiveBlocks(function(block)
        if not validID(trackerBlockID(block)) then return end
        local poi = readFrame(block,"poiButton")
        active[#active+1] = {owner=block,poi=poi,label="HeaderText"}
        installPreciseClick(readFrame(block,"HeaderButton"),idForHeader)
        installPreciseClick(poi,idForTrackerPOI)
    end)
    local sizes=layoutSize(active)
    for _, pair in ipairs(active) do
        circleSizes[pair.owner] = sizes[pair.owner]
        observeBlockCircle(pair.owner)
    end
end

local mapPinHooks=setmetatable({}, {__mode="k"})
local hookedMapAcquire, hookedNativePOI
local function worldMapPinID(pin)
    if invoke(pin,"GetMap")~=WorldMapFrame and readFrame(pin,"owningMap")~=WorldMapFrame then return end
    return invoke(pin,"GetQuestID") or readFrame(pin,"questID")
end
-- OpenMap 0.8.15 and 0.8.16 build its own quest pin pool independently of Blizzard.
-- Observe its accepted click only, never the pointer release (drag, pin
-- placement and cancel share that path), and never replace its handler.
local openMapClickHooks=setmetatable({}, {__mode="k"})
local openMapPoolsHooked=setmetatable({}, {__mode="k"})
local openMapScanWaiting=setmetatable({}, {__mode="k"})

-- The v7 stitched provider still owns the accepted icon action. A click
-- may hand an unowned route its signed objective, or replace its own
-- previously accepted, still painted objective on the same fixed host.
-- Never read a cursor/atlas marker as a target or change native tracking.
local stitchedClick={scanned=setmetatable({}, {__mode="k"}),dirty=setmetatable({}, {__mode="k"})}
local function clearStitchedChoice(map)
    local r,p=stitchedClick.choice,stitchedClick.pending
    if p and (map==nil or rawequal(map,p.map)) then stitchedClick.pending=nil end
    if not r or map~=nil and not rawequal(map,r.map) then return end
    stitchedClick.choice=nil
    pcall(r.unregister,r,"OpenMap_Showing")
end

function AT.InvalidateStitchedQuestClickLease(map)
    clearStitchedChoice(map)
end

local function fixedStitchedHost(r,module)
    local host=invoke(r.map,"GetMapID")
    return validID(host) and host~=r.zone and readFrame(readFrame(module,"db"),"autoSwitch")==false
        and invoke(module,"HostMap")==host and host or nil
end

-- A second click can replace only our own accepted intent. It cannot
-- clear a compass pin, compete with native tracking or select for Auto Focus.
local function stitchedChoicePath(r,id,role,module,epoch,checked,is)
    if id==nil and role==nil then return true end
    local a=stitchedClick.choice
    if not (a and a.id==id and id~=r.id and role=="hud" and a.epoch==epoch
        and rawequal(a.api,r.api) and rawequal(a.addon,r.addon) and rawequal(a.module,module)
        and rawequal(a.pool,r.pool) and rawequal(a.set,r.set) and rawequal(a.holder,r.holder)
        and rawequal(a.map,r.map) and rawequal(a.char,r.char) and rawequal(a.db,r.db)
        and rawequal(a.maps,r.maps) and rawequal(a.log,r.log) and a.zone==r.zone
        and rawequal(a.hostRead,readFrame(module,"HostMap"))
        and rawequal(a.moduleSettings,readFrame(module,"db"))
        and rawequal(a.mapRead,readFrame(r.map,"GetMapID"))
        and rawequal(a.register,readFrame(r.api,"RegisterCallback"))
        and rawequal(a.unregister,readFrame(r.api,"UnregisterCallback"))
        and rawequal(a.paint,AT.GetStitchedQuestObjectivePaint)
        and rawequal(a.capture,AT.CaptureExplicitOpenMapObjectiveScope)
        and rawequal(a.super,C_SuperTrack) and a.host==fixedStitchedHost(r,module)
        and r.db.autoFocus==false and is(a.scope,true)
        and readFrame(a.pin,"data")==a.data and readFrame(a.pin,"OnClick")==a.handler
        and readFrame(a.data,"id")==a.id and readFrame(a.data,"map")==a.zone
        and readFrame(a.data,"complete")==false and invoke(a.pin,"IsVisible")==true) then return end
    local order=rawget(r.char,"trackingOrder")
    if not readable(order) or order~=nil and (type(order)~="table" or getmetatable(order)~=nil or next(order)~=nil) then return end
    local s=a.super
    local readStock,stock=checked(a.stockID)
    if not (readStock and (stock==nil or stock==0) and rawequal(a.stockID,s.GetSuperTrackedQuestID) and rawequal(a.stockQuest,s.IsSuperTrackingQuest)
        and rawequal(a.stockPin,s.IsSuperTrackingUserWaypoint) and rawequal(a.stockType,s.GetHighestPrioritySuperTrackingType)
        and rawequal(a.watchCount,r.log.GetNumQuestWatches)
        and is(a.stockQuest,false) and is(a.stockPin,false) and is(a.stockType,nil)
        and is(a.watchCount,0)
        and is(r.log.GetQuestWatchType,nil,a.id) and is(r.log.IsOnQuest,true,a.id)
        and is(r.log.ReadyForTurnIn,false,a.id) and is(r.log.IsFailed,false,a.id)
        and is(r.log.IsQuestDisabledForSession,false,a.id) and is(AT.IsQuestExcluded,false,a.id)) then return end
    local ok,u,v=checked(r.log.GetNextWaypointForMap,a.id,a.zone)
    local fresh,map,x,y=checked(r.log.GetNextWaypoint,a.id)
    if not (ok and fresh and map==a.zone and x==a.x and y==a.y and u==x and v==y) then return end
    local found,path=checked(a.paint,a.id,a.zone,a.x,a.y)
    if found and type(path)=="table" and rawequal(stitchedClick.choice,a) then return true,a,path end
end

local function armStitchedChoice(r,proof)
    clearStitchedChoice()
    local module=proof.module
    local host=fixedStitchedHost(r,module)
    local register,unregister=readFrame(r.api,"RegisterCallback"),readFrame(r.api,"UnregisterCallback")
    local capture,paint=AT.CaptureExplicitOpenMapObjectiveScope,AT.GetStitchedQuestObjectivePaint
    local super=C_SuperTrack
    if not (host and host==proof.host and r.db.autoFocus==false and type(register)=="function" and type(unregister)=="function"
        and OpenMapAPI==r.api and OpenMap==r.addon and WorldMapFrame==r.map and AT.char==r.char and AT.db==r.db
        and invoke(r.api,"Showing")=="stitched" and invoke(r.holder,"IsVisible")==true and invoke(r.pin,"IsVisible")==true
        and type(capture)=="function" and type(paint)=="function" and readable(super) and type(super)=="table") then return end
    local ok,scope=pcall(capture,r.id)
    if not ok or not readable(scope) or type(scope)~="function" then return end
    r.scope,r.x,r.y,r.epoch,r.module=scope,proof.x,proof.y,proof.epoch,module
    r.register,r.unregister,r.capture,r.paint=register,unregister,capture,paint
    r.host,r.hostRead,r.mapRead,r.super=host,readFrame(module,"HostMap"),readFrame(r.map,"GetMapID"),super
    r.moduleSettings=readFrame(module,"db")
    r.proof,r.bindings=nil,nil -- never chain earlier clicks or retain their paths
    r.stockID,r.stockQuest,r.stockPin,r.stockType,r.watchCount=readFrame(super,"GetSuperTrackedQuestID"),
        readFrame(super,"IsSuperTrackingQuest"),readFrame(super,"IsSuperTrackingUserWaypoint"),
        readFrame(super,"GetHighestPrioritySuperTrackingType"),readFrame(r.log,"GetNumQuestWatches")
    stitchedClick.choice=r
    local watching=pcall(register,r,"OpenMap_Showing",function()
        if rawequal(stitchedClick.choice,r) then clearStitchedChoice(r.map) end
    end)
    if not watching and rawequal(stitchedClick.choice,r) then clearStitchedChoice(r.map) end
end

local function v7Proof(r)
    local function checked(fn,...)
        if type(fn)~="function" or not readable(fn) then return end
        local ok,a,b,c=pcall(fn,...)
        if ok and readable(a) and readable(b) and readable(c) then return true,a,b,c end
    end
    local function is(fn,value,...)
        local ok,a=checked(fn,...)
        return ok and a==value
    end
    local function finite(n)
        return readable(n) and type(n)=="number" and n==n and math.abs(n)<math.huge
    end
    local function point(x,y)
        return finite(x) and finite(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0)
    end
    local api,addon,pool,map=r.api,r.addon,r.pool,r.map
    if not (AT.db==r.db and r.db.enabled==true and r.db.showQuestRoute~=false
        and AT.char==r.char and C_Map==r.maps and C_QuestLog==r.log and OpenMapAPI==api and OpenMap==addon
        and WorldMapFrame==map and readable(MapWiseAPI) and MapWiseAPI==nil
        and plainMapQuest(r.id) and is(InCombatLockdown,false)
        and invoke(map,"IsVisible")==true and readFrame(api,"major")==1 and readFrame(api,"version")==7
        and invoke(api,"Showing")=="stitched" and invoke(api,"IsStitched")==true
        and type(readFrame(api,"CanvasFromWorldPos"))=="function"
        and readFrame(addon,"MapStitch")==pool and readFrame(pool,"GetPinSet")==r.find
        and readFrame(r.pin,"OnClick")==r.handler and readFrame(r.pin,"data")==r.data
        and readFrame(r.data,"id")==r.id and readFrame(r.data,"map")==r.zone and readFrame(r.data,"complete")==false
        and invoke(r.pin,"IsShown")==true and invoke(r.pin,"IsVisible")==true) then return end
    local ok,set=checked(r.find,"quests")
    local pins=readFrame(set,"pins")
    local parent=invoke(r.pin,"GetParent")
    local holder=readFrame(set,"frame")
    if not (ok and set==r.set and holder==r.holder and invoke(holder,"IsVisible")==true
        and (parent==holder or invoke(parent,"GetParent")==holder)
        and type(pins)=="table" and #pins>0 and #pins<=512) then return end
    local found
    for _,pin in ipairs(pins) do
        if rawequal(pin,r.pin) then found=true;break end
    end
    if not found or not is(UnitOnTaxi,false,"player") or not is(UnitInVehicle,false,"player")
        or not is(IsIndoors,false) or not is(IsInInstance,false) or not is(IsSwimming,false)
        or not is(IsFalling,false) or not is(IsFlying,false) or not is(UnitIsDeadOrGhost,false,"player")
        or not is(AT.GetWalkingTravelSuspension,nil) or not is(AT.HasPriorityWaypoint,false)
        or not is(r.maps.HasUserWaypoint,false) or not is(r.maps.GetUserWaypoint,nil)
        or not is(r.log.IsOnQuest,true,r.id) or not is(r.log.ReadyForTurnIn,false,r.id)
        or not is(r.log.IsFailed,false,r.id) or not is(r.log.IsQuestDisabledForSession,false,r.id)
        or not is(r.log.GetQuestWatchType,nil,r.id) or not is(AT.IsQuestExcluded,false,r.id) then return end
    local current,id,role=checked(AT.GetWalkingNavigationID)
    local tracked,owner,epoch=checked(AT.GetSignedOverviewPinEpoch)
    local known,module=checked(readFrame(addon,"GetModule"),addon,"worldmap",true)
    if not (current and tracked and owner==nil and finite(epoch)
        and known and module and invoke(module,"OwnViewOn")==false and invoke(module,"DungeonViewShown")==false
        and (not r.proof or r.proof.module==module and r.proof.epoch==epoch)) then return end
    local host=fixedStitchedHost(r,module)
    local navOK,old,oldPath=stitchedChoicePath(r,id,role,module,epoch,checked,is)
    if not navOK or r.proof and (host~=r.proof.host or not rawequal(old,r.proof.old)
        or not rawequal(oldPath,r.proof.oldPath)) then return end
    -- Read the published waypoint directly, including its fourth value.
    -- An unpublished/pending echo or unreadable priority is not emptiness.
    local read=readFrame(module,"WaypointPoint")
    if type(read)~="function" then return end
    local clear,p1,p2,p3,owns=pcall(read)
    if not (clear and readable(p1) and p1==nil and readable(p2) and p2==nil
        and readable(p3) and p3==nil and readable(owns) and owns==false) then return end
    local m=r.maps
    local bindings=r.bindings
    if not (bindings[1]==r.log.GetQuestsOnMap and bindings[2]==r.log.GetNextWaypointForMap
        and bindings[3]==r.log.GetNextWaypoint and bindings[4]==r.log.IsOnQuest
        and bindings[5]==r.log.ReadyForTurnIn and bindings[6]==r.log.GetQuestWatchType
        and bindings[7]==m.GetBestMapForUnit and bindings[8]==m.GetMapInfo
        and bindings[9]==m.GetPlayerMapPosition and bindings[10]==m.GetWorldPosFromMapPos
        and bindings[11]==UnitPosition and bindings[12]==AT.IsRecoveredWaypointOriginGround
        and bindings[13]==AT.IsBundledColdOutdoorPin and bindings[14]==AT.GetWalkingNavigationID
        and bindings[15]==AT.GetSignedOverviewPinEpoch) then return end
    local loc,zone=checked(m.GetBestMapForUnit,"player")
    local knownMeta,info=checked(m.GetMapInfo,r.zone)
    local typeZone=Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local continent=readFrame(info,"parentMapID")
    local world=continent==1415 and 0 or continent==1414 and 1 or nil
    local _,build=checked(function()return select(2,GetBuildInfo())end)
    local _,side=checked(UnitFactionGroup,"player")
    if not (loc and zone==r.zone and knownMeta and type(info)=="table"
        and readFrame(info,"mapID")==r.zone and readFrame(info,"mapType")==typeZone
        and world and is(m.IsCityMap,false,r.zone) and (build=="71139" or build=="71309" or build=="71346")
        and (side=="Alliance" or side=="Horde")) then return end
    local scoped,x,y=checked(r.log.GetNextWaypointForMap,r.id,r.zone)
    local global,j,u,v=checked(r.log.GetNextWaypoint,r.id)
    if not (scoped and point(x,y) and global and j==r.zone and x==u and y==v) then return end
    local rowsOK,rows=checked(r.log.GetQuestsOnMap,r.zone)
    if not rowsOK or type(rows)~="table" or #rows>256 then return end
    local marker
    for _,row in ipairs(rows) do
        local q=readFrame(row,"questID")
        if not validID(q) then return end
        if q==r.id then
            if type(row)~="table" then return end
            local transition,hidden=rawget(row,"isMapTransition"),rawget(row,"isHidden")
            if marker or readFrame(row,"mapID")~=r.zone
                or readFrame(row,"inProgress")~=true or readFrame(row,"isQuestStart")~=false
                or readFrame(row,"isMapIndicatorQuest")~=false
                or not readable(transition) or not (transition==nil or transition==false)
                or not readable(hidden) or not (hidden==nil or hidden==false)
                or readFrame(row,"x")~=x or readFrame(row,"y")~=y then return end
            marker=true
        end
    end
    local destination={map=r.zone,x=x,y=y}
    if not marker or not is(AT.IsBundledColdOutdoorPin,true,destination,world)
        or not is(AT.IsFactionWalkSegmentSafe,true,destination,destination) then return end
    local poseOK,vec=checked(m.GetPlayerMapPosition,r.zone,"player")
    local uv,a,b=checked(readFrame(vec,"GetXY"),vec)
    local worldOK,w,wp=checked(m.GetWorldPosFromMapPos,r.zone,vec)
    local projected,p,q=checked(readFrame(wp,"GetXY"),wp)
    local body,X,Y,Z,W=pcall(UnitPosition,"player")
    if not (poseOK and uv and point(a,b) and worldOK and w==world and projected and finite(p) and finite(q)
        and body and finite(X) and finite(Y) and finite(Z) and finite(W) and W==world
        and (X-p)^2+(Y-q)^2<=.10^2 and is(AT.IsRecoveredWaypointOriginGround,true,{map=r.zone,x=a,y=b},world,X,Y,Z)) then return end
    local origin={map=r.zone,x=a,y=b}
    if not is(AT.IsFactionWalkSegmentSafe,true,origin,origin) then return end
    local prev=r.proof
    if prev and (prev.x~=x or prev.y~=y or prev.side~=side or prev.build~=build or prev.world~=world
        or prev.read~=read or (X-prev.X)^2+(Y-prev.Y)^2>.50^2 or math.abs(Z-prev.Z)>.15) then return end
    local now=GetTime and GetTime()
    if not finite(now) or prev and (now<prev.at or now-prev.at>.22) then return end
    local lastScoped,sx,sy=checked(bindings[2],r.id,r.zone)
    local lastGlobal,gm,gx,gy=checked(bindings[3],r.id)
    if not (lastScoped and lastGlobal and sx==x and sy==y and gm==r.zone and gx==x and gy==y) then return end
    local final,finalID,finalRole=checked(AT.GetWalkingNavigationID)
    local currentPin,native,e=checked(AT.GetSignedOverviewPinEpoch)
    local still,finalOld,finalPath=stitchedChoicePath(r,finalID,finalRole,module,epoch,checked,is)
    if not (final and still and rawequal(old,finalOld) and rawequal(oldPath,finalPath)
        and currentPin and native==nil and e==epoch
        and r.log.GetNextWaypointForMap==bindings[2] and r.log.GetNextWaypoint==bindings[3]
        and WorldMapFrame==map and OpenMapAPI==api and OpenMap==addon and C_Map==m and C_QuestLog==r.log
        and AT.db==r.db and AT.char==r.char and invoke(map,"IsVisible")==true and invoke(api,"Showing")=="stitched"
        and readFrame(r.pin,"data")==r.data and readFrame(r.pin,"OnClick")==r.handler
        and readFrame(r.data,"id")==r.id and readFrame(r.data,"map")==r.zone and readFrame(r.data,"complete")==false
        and invoke(r.pin,"IsVisible")==true and is(r.log.IsOnQuest,true,r.id)
        and is(r.log.ReadyForTurnIn,false,r.id) and is(r.log.GetQuestWatchType,nil,r.id)
        and is(r.log.IsFailed,false,r.id) and is(r.log.IsQuestDisabledForSession,false,r.id)) then return end
    return {x=x,y=y,world=world,X=X,Y=Y,Z=Z,build=build,side=side,module=module,read=read,
        epoch=epoch,at=now,host=host,old=old,oldPath=oldPath}
end

function stitchedClick.accept(pin,api,addon,pool,find,set)
    if OpenMapAPI~=api or OpenMap~=addon or invoke(api,"Showing")~="stitched" then return end
    stitchedClick.pending=nil
    local data=readFrame(pin,"data")
    local id,zone=readFrame(data,"id"),readFrame(data,"map")
    if not (validID(id) and validID(zone) and type(data)=="table" and AT.db and AT.char) then return end
    local m,q=C_Map,C_QuestLog
    if not (readable(m) and type(m)=="table" and readable(q) and type(q)=="table") then return end
    local r={id=id,zone=zone,api=api,addon=addon,pool=pool,find=find,set=set,holder=readFrame(set,"frame"),
        pin=pin,data=data,handler=readFrame(pin,"OnClick"),map=WorldMapFrame,db=AT.db,char=AT.char,maps=m,log=q,
        bindings={q.GetQuestsOnMap,q.GetNextWaypointForMap,q.GetNextWaypoint,q.IsOnQuest,q.ReadyForTurnIn,q.GetQuestWatchType,
            m.GetBestMapForUnit,m.GetMapInfo,m.GetPlayerMapPosition,m.GetWorldPosFromMapPos,UnitPosition,
            AT.IsRecoveredWaypointOriginGround,AT.IsBundledColdOutdoorPin,AT.GetWalkingNavigationID,AT.GetSignedOverviewPinEpoch}}
    local ok,current=pcall(v7Proof,r)
    if not ok or not current then
        local old=stitchedClick.choice
        if old and id~=old.id then clearStitchedChoice() end
        return
    end
    r.proof=current
    stitchedClick.pending=r
    if stitchedClick.waiting then return end
    stitchedClick.waiting=true
    C_Timer.After(0,function()
        local pending=stitchedClick.pending
        stitchedClick.waiting,stitchedClick.pending=nil,nil
        if not pending then return end
        local clean,proof=pcall(v7Proof,pending)
        if not (clean and proof and AT.FocusQuestFromOpenMap) then clearStitchedChoice();return end
        if AT.FocusQuestFromOpenMap(pending.id)==true then
            pcall(armStitchedChoice,pending,proof)
        else clearStitchedChoice() end
    end)
end

local function scanOpenMapQuestPins()
    if not (hooksecurefunc and AT.FocusQuestFromOpenMap and C_Timer and C_Timer.After
        and invoke(WorldMapFrame,"IsShown")==true) then return end
    local api,addon=OpenMapAPI,OpenMap
    local version=readFrame(api,"version")
    if readFrame(api,"major")~=1 or (version~=5 and version~=6 and version~=7) then return end
    if version==7 then
        if invoke(api,"Showing")~="stitched" or invoke(api,"IsStitched")~=true then return end
    elseif invoke(api,"IsStitched")~=true and (not AT.IsOpenMapPadSurfaceActive or AT.IsOpenMapPadSurfaceActive()~=true) then return end
    local pool=readFrame(addon,"MapStitch")
    local find=readFrame(pool,"GetPinSet")
    if type(find)~="function" then return end
    local function setNow()
        local ok,set=pcall(find,"quests")
        if ok and type(set)=="table" and readable(set) then return set end
    end
    if not openMapPoolsHooked[pool] and type(readFrame(pool,"AddPin"))=="function" then
        openMapPoolsHooked[pool]=pcall(hooksecurefunc,pool,"AddPin",function(set)
            if set~=setNow() or not questMenusEnabled() or invoke(WorldMapFrame,"IsShown")~=true then return end
            if readFrame(OpenMapAPI,"version")==7 then stitchedClick.dirty[pool]=true end
            if openMapScanWaiting[pool] then return end
            openMapScanWaiting[pool]=true
            C_Timer.After(0,function()
                openMapScanWaiting[pool]=nil
                if questMenusEnabled() then scanOpenMapQuestPins() end
            end)
        end)
    end
    local set=setNow()
    local pins=readFrame(set,"pins")
    if type(pins)~="table" then return end
    if version==7 then
        if not openMapPoolsHooked[pool] or #pins>512 then return end
        if stitchedClick.scanned[pool]==set and not stitchedClick.dirty[pool] then return end
        stitchedClick.scanned[pool],stitchedClick.dirty[pool]=set,nil
    end
    for _,pin in ipairs(pins) do
        local fn=readFrame(pin,"OnClick")
        if type(fn)=="function" and openMapClickHooks[pin]~=fn then
            local function accepted(p)
                if version==7 then
                    stitchedClick.accept(p,api,addon,pool,find,set)
                    return
                end
                if readFrame(OpenMapAPI,"version")==7 then return end
                local id=readFrame(readFrame(p,"data"),"id")
                if not plainMapQuest(id) or (InCombatLockdown and InCombatLockdown()) then return end
                C_Timer.After(0,function()
                    if questMenusEnabled() and AT.FocusQuestFromOpenMap then AT.FocusQuestFromOpenMap(id) end
                end)
            end
            local ok=pcall(hooksecurefunc,pin,"OnClick",accepted)
            if ok then openMapClickHooks[pin]=readFrame(pin,"OnClick") end
        end
    end
end
-- Stock MapCanvas recycles QuestPinTemplate frames inside the synchronous
-- watch notification raised by its own click. Identify the physical click
-- before that notification and corroborate the native result, not the
-- potentially rebound frame's post-click questID.
local function bindStockWorldMapQuestPin(pin,map)
    if type(readFrame(pin,"OnMouseDownAction"))~="function"
        or type(readFrame(pin,"OnMouseUpAction"))~="function"
        or type(readFrame(pin,"OnMouseClickAction"))~="function"
        or type(readFrame(pin,"OnClick"))~="function"
        or type(readFrame(pin,"OnReleased"))~="function" then return false end
    local pressed,ready
    local function clear()
        pressed,ready=nil,nil
    end
    local function readOrigin(obj,key)
        if obj~=pin or key~="LeftButton" or WorldMapFrame~=map
            or invoke(obj,"GetMap")~=map or readFrame(obj,"pinTemplate")~="QuestPinTemplate"
            or invoke(obj,"IsShown")~=true or (InCombatLockdown and InCombatLockdown()) then return end
        local id,chart=worldMapPinID(obj),invoke(map,"GetMapID")
        if plainMapQuest(id) and validID(chart) then return id,chart end
    end
    local function stockDown(obj,key)
        clear()
        local id,chart=readOrigin(obj,key)
        if id then pressed={id=id,chart=chart,db=AT.db,char=AT.char} end
    end
    local function stockUp(obj,key,inside)
        local r=pressed
        clear()
        if not r or inside~=true or r.db~=AT.db or r.char~=AT.char then return end
        local id,chart=readOrigin(obj,key)
        -- Native already-selected clicks clear rather than choose a target.
        if id~=r.id or chart~=r.chart or invoke(obj,"IsSelected")~=false then return end
        local get=readFrame(C_SuperTrack,"GetSuperTrackedQuestID")
        if type(get)~="function" then return end
        local ok,before=pcall(get)
        if not ok or not readable(before) or before==id
            or (before~=nil and before~=0 and not validID(before)) then return end
        r.get=get
        ready=r
    end
    local function stockAction(obj,key)
        local r=ready
        clear()
        if not r or obj~=pin or key~="LeftButton" or not plainMapQuest(r.id)
            or map~=WorldMapFrame or invoke(map,"GetMapID")~=r.chart or r.db~=AT.db or r.char~=AT.char
            or (InCombatLockdown and InCombatLockdown()) then return end
        if readFrame(C_SuperTrack,"GetSuperTrackedQuestID")~=r.get then return end
        local ok,id=pcall(r.get)
        if not (ok and validID(id) and id==r.id) then return end
        local stock=C_SuperTrack
        local tracking=readFrame(stock,"IsSuperTrackingQuest")
        local waypoint=readFrame(stock,"IsSuperTrackingUserWaypoint")
        local function isReading(f,wanted)
            local valid,value=pcall(f)
            return valid and readable(value) and value==wanted
        end
        local function proof()
            return rawequal(stock,C_SuperTrack) and rawequal(r.get,readFrame(stock,"GetSuperTrackedQuestID"))
                and rawequal(tracking,readFrame(stock,"IsSuperTrackingQuest"))
                and rawequal(waypoint,readFrame(stock,"IsSuperTrackingUserWaypoint"))
                and r.db==AT.db and r.char==AT.char and map==WorldMapFrame
                and isReading(tracking,true) and isReading(waypoint,false)
        end
        -- The proof describes this accepted Stock click, not the pooled pin's later contents.
        plainMapClick(key,r.id,proof() and proof or nil)
    end
    -- A pre-release recycle invalidates the press. Inside the accepted
    -- action the ready ID instead survives native release/reacquire, and
    -- the outer OnClick cleanup also disposes of a globally blocked click.
    local hooks={
        {"OnReleased",function() pressed=nil end},{"OnClick",clear},
        {"OnMouseDownAction",stockDown},{"OnMouseUpAction",stockUp},{"OnMouseClickAction",stockAction},
    }
    for _,binding in ipairs(hooks) do
        if not pcall(hooksecurefunc,pin,binding[1],binding[2]) then return false end
    end
    return true
end
local function scanWorldMapPins()
    local map=WorldMapFrame
    if not map or not hooksecurefunc then return end
    if not hookedNativePOI and type(QuestPOIButton_OnClick)=="function" then
        hookedNativePOI=pcall(hooksecurefunc,"QuestPOIButton_OnClick",function(pin,key)
            plainMapClick(key,worldMapPinID(pin))
        end)
    end
    local enum=readFrame(map,"EnumeratePinsByTemplate")
    if type(enum)~="function" then return end
    local function bindPins(template)
        for pin in enum(map,template) do
            if not mapPinHooks[pin] then
                -- MapCanvas quest markers are Frames. Their native action
                -- method handles the accepted click, not a Button OnClick.
                local method
                if type(readFrame(pin,"OnMouseClickAction"))=="function" then
                    method="OnMouseClickAction"
                elseif type(readFrame(pin,"OnClick"))=="function" then
                    method="OnClick"
                end
                if template=="QuestPinTemplate" and method=="OnMouseClickAction" then
                    -- Record attempted installation once; a partially installed
                    -- secure hook should never be retried on this pooled frame.
                    mapPinHooks[pin]=true
                    bindStockWorldMapQuestPin(pin,map)
                elseif method then
                    mapPinHooks[pin]=pcall(hooksecurefunc,pin,method,function(obj,key)
                        plainMapClick(key,worldMapPinID(obj))
                    end)
                end
            end
        end
    end
    if not hookedMapAcquire and type(readFrame(map,"AcquirePin"))=="function" then
        local waiting={}
        hookedMapAcquire=pcall(hooksecurefunc,map,"AcquirePin",function(_,template)
            if template~="QuestPinTemplate" and template~="QuestCompletePinTemplate" then return end
            if not (C_Timer and C_Timer.After) or waiting[template] then return end
            waiting[template]=true
            C_Timer.After(0,function()
                waiting[template]=nil
                if questMenusEnabled() and invoke(map,"IsShown")==true then pcall(bindPins,template) end
            end)
        end)
    end
    if invoke(map,"IsShown") then
        bindPins("QuestPinTemplate")
        bindPins("QuestCompletePinTemplate")
    end
end

-- Passive map annotations for the exact held Trial of the Lake.
-- This is NQT-owned artwork, never a stock POI, native pin, or click target.
do
    local canvas,frame,markers,lastPaint,activeChart
    local activeView,activeMap,activeParent,activeSettings,activeCharacter,activeAPI,activeAddon,activeWise
    local banks=setmetatable({}, {__mode="k"})
    local function probe(o,key)
        if not readable(o) then return "opaque" end
        if o==nil then return "gap" end
        local ok,fn=pcall(function()return o[key]end)
        if not ok then return "gap" end
        if not readable(fn) then return "opaque" end
        if type(fn)~="function" then return "gap" end
        local success,v=pcall(fn,o)
        if not success then return "gap" end
        if not readable(v) then return "opaque" end
        if v==nil then return "gap" end
        return "known",v
    end
    local function accessible(f)
        return readable(f) and f and invoke(f,"IsForbidden")==false and invoke(f,"CanBeAccessedInContext")==true
            and invoke(f,"IsAnchoringRestricted")==false and invoke(f,"IsProtected")==false
    end
    local function owns(f,host)
        return accessible(f) and readable(host) and host and invoke(f,"GetParent")==host
    end
    local function visibleAlpha(f)
        local a=invoke(f,"GetEffectiveAlpha")
        return type(a)=="number" and a==a and a>0 and a<=1 and invoke(f,"IsVisible")==true
    end
    local function compatible(v,kind,wanted)
        return kind=="gap" or kind=="known" and v==wanted
    end
    local function combatClear()
        if not InCombatLockdown then return true end
        local ok,v=pcall(InCombatLockdown)
        return ok and readable(v) and v==false
    end
    local function tuple(o,key,...)
        if not readable(o) or o==nil then return "opaque" end
        local ok,fn=pcall(function()return o[key]end)
        if not ok then return "gap" end
        if not readable(fn) then return "opaque" end
        if type(fn)~="function" then return "gap" end
        local got,a,b,c,d,e=pcall(fn,...)
        if not got then return "gap" end
        if not (readable(a) and readable(b) and readable(c) and readable(d) and readable(e)) then return "opaque" end
        if a==nil then return "gap" end
        return "known",a,b,c,d,e
    end
    local function viewRaw(view,allowGap)
        local function same(k,v,expected)
            return k=="known" and v==expected or allowGap and k=="gap"
        end
        local k,mode=tuple(view.api,"Showing")
        if not same(k,mode,view.kind) then return false end
        local m,mod=tuple(view.addon,"GetModule",view.addon,"worldmap",true)
        if not same(m,mod,view.mod) then return false end
        if view.kind=="pad" then
            local a,host,chart=tuple(view.api,"GetPadMap")
            return same(a,host,view.host) and (a=="gap" or chart==view.projectChart or allowGap and chart==nil)
        end
        local a,own=tuple(view.mod,"OwnViewOn")
        if not same(a,own,view.own) then return false end
        if view.own then
            local b,host=tuple(view.mod,"OwnCanvas")
            return same(b,host,view.host)
        end
        local b,host=probe(view.map,"GetCanvas")
        return same(b,host,view.host)
    end
    local function keepFront(allowHidden)
        -- Retain old pixels only on the same independently visible owned
        -- surface. Missing ordinary readback is not permission to repaint.
        if not (frame and activeMap and activeChart and WorldMapFrame==activeMap
            and AT.db==activeSettings and AT.char==activeCharacter and questMenusEnabled()
            and readable(OpenMapAPI) and readable(OpenMap) and readable(MapWiseAPI)
            and OpenMapAPI==activeAPI and OpenMap==activeAddon and MapWiseAPI==activeWise
            and invoke(activeMap,"IsShown")==true and invoke(activeMap,"IsVisible")==true
            and owns(frame,canvas) and accessible(canvas) and visibleAlpha(canvas)
            and (visibleAlpha(frame) or allowHidden and invoke(frame,"IsShown")==false)
            and invoke(canvas,"GetParent")==activeParent and combatClear()) then return false end
        local state,id=probe(activeMap,"GetMapID")
        if not compatible(id,state,activeChart) then return false end
        if activeView then
            if not viewRaw(activeView,true) or not (accessible(activeView.port) and invoke(canvas,"GetParent")==activeView.port
                and invoke(activeView.port,"GetParent")==activeView.portParent and visibleAlpha(activeView.port)) then return false end
            local surf=AT.GetNQTVisibleWorldMapSurface
            if not readable(surf) or type(surf)~="function" then return false end
            if state=="known" then
                local got,host,port,kind,provider,_,__,projectChart=pcall(surf,activeMap,id)
                if got then
                    if not (readable(host) and readable(port) and readable(kind)
                        and readable(provider) and readable(projectChart)) then return false end
                    if host~=nil and host~=canvas or port~=nil and port~=activeView.port
                        or kind~=nil and kind~=activeView.kind or provider~=nil and provider~=activeView.api
                        or projectChart~=nil and projectChart~=activeView.projectChart then return false end
                end
            end
            return readFrame(activeAPI,"WorldFromMap")==activeView.forward
                and readFrame(activeAPI,"MapFromWorld")==activeView.inverse
        end
        local k,host=probe(activeMap,"GetCanvas")
        return compatible(host,k,canvas)
    end
    local function pointReadModule(mod,key)
        local fn=readFrame(mod,key)
        if type(fn)=="function" then
            local ok,value=pcall(fn)
            if ok and readable(value) then return value end
        end
    end
    local function number(v)
        return readable(v) and type(v)=="number" and v==v and math.abs(v)<math.huge
    end
    -- Native SimpleScriptRegionResizing:GetNumPoints/GetPoint are
    -- available on these owned Frames/Textures/FontStrings. A shown region
    -- with no anchor is not a painted marker (nor is IsShown a rect proof).
    local function readAnchor(r,i)
        local ok,fn=pcall(function()return r.GetPoint end)
        if not ok or not readable(fn) or type(fn)~="function" then return end
        local got,a,p,b,u,v=pcall(fn,r,i)
        if not (got and readable(a) and readable(p) and readable(b) and number(u) and number(v)
            and type(a)=="string" and p~=nil and type(b)=="string") then return end
        return a,p,b,u,v
    end
    local function anchor(r,i,parent,point,relative,x,y)
        local a,p,b,u,v=readAnchor(r,i)
        return a~=nil and p==parent and a==point and b==relative and math.abs(u-x)<.001 and math.abs(v-y)<.001
    end
    local function bounds(r,parent,inset)
        local count=invoke(r,"GetNumPoints")
        if not number(count) or count<0 or count%1~=0 then return end
        if count~=2 then return false end
        local a,p,b,u,v=readAnchor(r,1)
        local A,P,B,U,V=readAnchor(r,2)
        if not a or not A then return end -- never repair an unknown/opaque anchor
        local function corner(point,relative,x,y,expected,dx,dy)
            return point==expected and relative==expected and math.abs(x-dx)<.001 and math.abs(y-dy)<.001
        end
        return p==parent and P==parent and
            (corner(a,b,u,v,"TOPLEFT",inset,-inset) and corner(A,B,U,V,"BOTTOMRIGHT",-inset,inset)
            or corner(A,B,U,V,"TOPLEFT",inset,-inset) and corner(a,b,u,v,"BOTTOMRIGHT",-inset,inset))
    end
    local function ensureBounds(r,parent,inset)
        if not owns(r,parent) then return false end
        local old=bounds(r,parent,inset)
        if old==true then return true end
        if old~=false then return false end
        -- Only a hidden draft is repaired. A silently refused first-time
        -- SetAllPoints/SetPoint must not poison this reusable bank forever.
        local ok=pcall(function()
            r:ClearAllPoints()
            if inset==0 then r:SetAllPoints(parent)
            else
                r:SetPoint("TOPLEFT",parent,"TOPLEFT",inset,-inset)
                r:SetPoint("BOTTOMRIGHT",parent,"BOTTOMRIGHT",-inset,inset)
            end
        end)
        return ok and owns(r,parent) and bounds(r,parent,inset)
    end
    local function regionShown(r,parent,visible)
        -- Texture/FontString are SimpleRegion, not Frame. Their own alpha
        -- plus the exact positive parent Frame proves effective visibility.
        if not (owns(r,parent) and invoke(r,"IsShown")==true) then return false end
        local alpha=invoke(r,"GetAlpha")
        if not number(alpha) or alpha<=0 or alpha>1 then return false end
        if visible and (invoke(r,"IsVisible")~=true or invoke(r,"IsRectValid")~=true or not visibleAlpha(parent)) then return false end
        return true
    end
    local function textureShown(r,parent,visible,ring)
        if not regionShown(r,parent,visible) then return false end
        -- GetVertexColor can ordinarily return no values on this API.
        -- Known transparent, opaque, refused or malformed reads do not
        -- establish complete newly painted art.
        local ok,read=pcall(function()return r.GetVertexColor end)
        if not ok or not readable(read) or type(read)~="function" then return false end
        local got,a,b,c,d=pcall(read,r)
        if not (got and readable(a) and readable(b) and readable(c) and readable(d)) then return false end
        if a~=nil or b~=nil or c~=nil or d~=nil then
            if not (number(a) and number(b) and number(c) and number(d) and d>0 and d<=1) then return false end
        end
        if ring then
            local texture=invoke(r,"GetTexture")
            if not (number(texture) and texture>0 or type(texture)=="string" and texture~="") then return false end
        end
        return true
    end
    local function completeMarker(v,p,visible)
        if not v or not regionShown(v.caption,v.frame,visible) or invoke(v.caption,"GetText")~=p.label
            or invoke(v.caption,"GetNumPoints")~=1
            or not anchor(v.caption,1,v.frame,v.captionPoint,v.captionRelative,v.captionX,v.captionY) then return false end
        local read=readFrame(v.caption,"GetTextColor")
        if type(read)~="function" then return false end
        local ok,r,g,b,a=pcall(read,v.caption)
        if not (ok and number(r) and number(g) and number(b) and number(a) and a>0 and a<=1) then return false end
        if p.kind=="trigger" then
            return textureShown(v.ring,v.frame,visible,true) and bounds(v.ring,v.frame,0)
                and invoke(v.edge,"IsShown")==false and invoke(v.dot,"IsShown")==false
        end
        return textureShown(v.edge,v.frame,visible,false) and bounds(v.edge,v.frame,0)
            and textureShown(v.dot,v.frame,visible,false) and bounds(v.dot,v.frame,2)
            and (not v.ring or invoke(v.ring,"IsShown")==false)
    end
    local function worldModule()
        local fn=readFrame(OpenMap,"GetModule")
        if type(fn)=="function" then
            local ok,mod=pcall(fn,OpenMap,"worldmap")
            if ok and readable(mod) and type(mod)=="table" then return mod end
        end
    end
    local function stitchedView(api,mod,map,chart)
        if not rawequal(OpenMapAPI,api) or not rawequal(worldModule(),mod) or readFrame(api,"major")~=1 or readFrame(api,"version")~=7
            or pointReadModule(mod,"DungeonViewShown")~=false then return end
        local read=AT.GetNQTVisibleWorldMapSurface
        if type(read)~="function" then return end
        local ok,host,port,kind,provider,top,pinLevel,projectChart,strata=pcall(read,map,chart)
        if not ok or not readable(host) or not host or provider~=api or (kind~="stitched" and kind~="pad")
            or not number(top) or top<0 or top>=9990 then return end
        local forward,inverse=readFrame(api,"WorldFromMap"),readFrame(api,"MapFromWorld")
        if type(forward)~="function" or kind=="stitched" and type(inverse)~="function" then return end
        local own=false
        if kind=="stitched" then
            local state,owned=tuple(mod,"OwnViewOn")
            if state~="known" or type(owned)~="boolean" then return end
            own=owned
        end
        local portParent=invoke(port,"GetParent")
        if not portParent or invoke(host,"GetParent")~=port then return end
        local view={api=api,addon=OpenMap,mod=mod,map=map,chart=chart,host=host,port=port,portParent=portParent,kind=kind,own=own,
            projectChart=projectChart,forward=forward,inverse=inverse,top=top,pinLevel=pinLevel,strata=strata}
        if viewRaw(view,false) then return view end
    end
    local function sameView(view)
        if not (view and rawequal(view.addon,OpenMap) and rawequal(view.map,WorldMapFrame)
            and invoke(view.map,"GetMapID")==view.chart and viewRaw(view,false)) then return false end
        local live=stitchedView(view.api,view.mod,view.map,view.chart)
        -- The shared host projection is in normalized map coordinates, so
        -- panning and zooming do not revoke identical marker positions.
        return live and live.host==view.host and live.kind==view.kind
            and live.projectChart==view.projectChart and live.forward==view.forward and live.inverse==view.inverse
    end
    local function projectApproaches(api,map,chart)
        local mod=worldModule()
        local view=stitchedView(api,mod,map,chart)
        if not view then return end
        local points,seen={},{}
        local function coordinates(src,x,y)
            if not number(src) or not number(x) or not number(y) or x<0 or y<0 or x>1 or y>1 then return end
            if view.kind=="stitched" and src==view.projectChart then return x,y end
            local ok,u,v=pcall(view.forward,src,x,y)
            if not ok or not number(u) or not number(v) then return end
            if view.kind=="stitched" then
                ok,u,v=pcall(view.inverse,view.projectChart,u,v)
                if not ok or not number(u) or not number(v) then return end
            end
            if math.abs(u)<100 and math.abs(v)<100 then return u,v end
        end
        local function add(p,src)
            if not readable(p) or type(p)~="table" or not readable(p.kind) or not readable(p.label) or not readable(p.quest)
                or type(p.kind)~="string" or type(p.label)~="string" then return end
            local x,y=coordinates(src,p.x,p.y)
            if not number(x) or not number(y) then return end
            local key=tostring(p.quest)..":"..p.kind..":"..string.format("%.6f:%.6f",x,y)..":"..p.label
            if seen[key] then return end
            local q={}
            for k,v in pairs(p) do if readable(v) then q[k]=v end end
            q.x,q.y=x,y
            if p.kind=="trigger" and number(p.rx) and number(p.ry) then
                local ex,ey=coordinates(src,p.x+p.rx,p.y)
                local fx,fy=coordinates(src,p.x,p.y+p.ry)
                if not (number(ex) and number(ey) and number(fx) and number(fy)
                    and math.abs(ey-y)<.00001 and math.abs(fx-x)<.00001) then return end
                q.rx,q.ry=math.abs(ex-x),math.abs(fy-y)
            elseif p.kind=="trigger" then return end
            seen[key]=true;points[#points+1]=q
        end
        -- Retain the exact current zone's existing marker set, and any
        -- already-authorized cross-zone observed pickup approaches.
        -- No new quest scan, invented locations, or native pin modifications.
        for _,p in ipairs(AT.GetClassRiteMapMarkers(chart) or {}) do add(p,chart) end
        for _,p in ipairs(AT.GetStitchedPickupApproaches and AT.GetStitchedPickupApproaches() or {}) do add(p,p.map) end
        if sameView(view) then return points,view end
    end
    local charts={[1411]=true,[1412]=true,[1413]=true,[1417]=true,[1421]=true,[1424]=true,[1426]=true,[1432]=true,[1433]=true,[1436]=true,[1437]=true,[1439]=true,[1440]=true,[1450]=true,[1453]=true,[1454]=true,[1458]=true,[2521]=true}
    function AT.HideTrialLakeMapMarkers()
        lastPaint,activeChart,activeView,activeMap,activeParent=nil,nil,nil,nil,nil
        activeSettings,activeCharacter,activeAPI,activeAddon,activeWise=nil,nil,nil,nil,nil
        if frame and invoke(frame,"IsShown")~=false and owns(frame,canvas) then pcall(frame.Hide,frame) end
        frame,canvas,markers=nil,nil,nil
    end
    local function defer()
        if not keepFront() then AT.HideTrialLakeMapMarkers() end
    end
    local function pointRead(fn,...)
        if type(fn)~="function" then return end
        local ok,v=pcall(fn,...)
        if ok and readable(v) then return v end
    end
    local function stockOverview()
        local api,addon,wise=_G["OpenMapAPI"],_G["OpenMap"],_G["MapWiseAPI"]
        return readable(api) and readable(addon) and readable(wise)
            and api==nil and addon==nil and wise==nil
    end
    local function refreshTrialLakeMapMarkers()
        local map=WorldMapFrame
        local chart=invoke(map,"GetMapID")
        if not questMenusEnabled() or not map or invoke(map,"IsShown")~=true
            or type(AT.GetClassRiteMapMarkers)~="function"
            or not combatClear() then AT.HideTrialLakeMapMarkers();return end
        if not validID(chart) then defer();return end
        local points,view
        local api=OpenMapAPI
        if not readable(api) then AT.HideTrialLakeMapMarkers();return end
        if type(api)=="table" and type(readFrame(api,"Showing"))=="function" then
            local ok,showing=pcall(readFrame(api,"Showing"))
            if not ok or not readable(showing) or showing==nil then defer();return end
            if showing~="pad" and showing~="stitched" and invoke(api,"IsStitched")==true then AT.HideTrialLakeMapMarkers();return end
            if showing=="stitched" or showing=="pad" then
                points,view=projectApproaches(api,map,chart)
                if not points then defer();return end
            end
        end
        local mapWiseUI=readFrame(readFrame(MapWiseAPI,"UI"),"frame")
        if mapWiseUI and invoke(mapWiseUI,"IsVisible")==true then AT.HideTrialLakeMapMarkers();return end
        local overview=not points and (chart==1414 or chart==1415)
        if overview then
            if not stockOverview() then AT.HideTrialLakeMapMarkers();return end
            points=AT.GetContinentPickupApproaches(chart)
        elseif not points then
            if not (charts[chart] or type(AT.IsObjectiveTriggerMap)=="function" and AT.IsObjectiveTriggerMap(chart)
                or type(AT.IsObservedPickupMap)=="function" and AT.IsObservedPickupMap(chart)) then AT.HideTrialLakeMapMarkers();return end
            points=AT.GetClassRiteMapMarkers(chart)
        end
        if type(points)~="table" or #points==0 then AT.HideTrialLakeMapMarkers();return end
        local host=view and view.host or invoke(map,"GetCanvas")
        if overview and (not stockOverview() or WorldMapFrame~=map or invoke(map,"GetMapID")~=chart
            or invoke(host,"IsForbidden")~=false or invoke(host,"CanBeAccessedInContext")~=true
            or invoke(host,"IsProtected")~=false or invoke(host,"IsAnchoringRestricted")~=false
            or invoke(host,"IsVisible")~=true) then defer();return end
        if view and (invoke(host,"IsForbidden")~=false or invoke(host,"CanBeAccessedInContext")~=true
            or invoke(host,"IsProtected")~=false or invoke(host,"IsAnchoringRestricted")~=false
            or invoke(host,"IsVisible")~=true or not sameView(view)) then defer();return end
        local wState,w=probe(host,"GetWidth")
        local hState,h=probe(host,"GetHeight")
        if wState=="opaque" or hState=="opaque" then AT.HideTrialLakeMapMarkers();return end
        if not host or invoke(host,"IsForbidden")==true or invoke(host,"CanBeAccessedInContext")==false
            or invoke(host,"IsAnchoringRestricted")==true
            or type(w)~="number" or type(h)~="number" or w<=0 or h<=0 or w~=w or h~=h
            or w==math.huge or h==math.huge then defer();return end
        local vp,l,b,r,t
        if view then
            vp=AT.GetNQTVisibleWorldMapViewport
            local ok
            if type(vp)=="function" then ok,l,b,r,t=pcall(vp,host,view.port,w,h,view.kind) end
            if not (readable(l) and readable(b) and readable(r) and readable(t)) then AT.HideTrialLakeMapMarkers();return end
            if not (ok and number(l) and number(b) and number(r) and number(t)) then
                defer();return
            end
            local visible={}
            for _,p in ipairs(points) do
                local x,y=p.x*w,-p.y*h
                if x>=l and x<=r and y>=b and y<=t then visible[#visible+1]=p end
            end
            points=visible
            if #points==0 then AT.HideTrialLakeMapMarkers();return end
        end
        local prior,priorHost=frame,canvas
        if prior and not keepFront() then AT.HideTrialLakeMapMarkers();prior,priorHost=nil,nil end
        local hostParent=invoke(host,"GetParent")
        if not hostParent or not readable(hostParent) or invoke(host,"IsForbidden")~=false
            or invoke(host,"CanBeAccessedInContext")~=true or invoke(host,"IsAnchoringRestricted")~=false
            or invoke(host,"IsProtected")~=false or not visibleAlpha(host) then defer();return end
        local settings,character,apiOwner,addonOwner,wiseOwner=AT.db,AT.char,OpenMapAPI,OpenMap,MapWiseAPI
        local function current()
            if view then
                if not (type(vp)=="function" and vp==AT.GetNQTVisibleWorldMapViewport and accessible(view.port)
                    and invoke(host,"GetParent")==view.port and invoke(view.port,"GetParent")==view.portParent) then return false end
                local ok,L,B,R,T=pcall(vp,host,view.port,w,h,view.kind)
                if not (ok and number(L) and number(B) and number(R) and number(T) and L==l and B==b and R==r and T==t) then return false end
            end
            return WorldMapFrame==map and AT.db==settings and AT.char==character and questMenusEnabled()
                and readable(OpenMapAPI) and readable(OpenMap) and readable(MapWiseAPI)
                and OpenMapAPI==apiOwner and OpenMap==addonOwner and MapWiseAPI==wiseOwner
                and combatClear() and invoke(map,"IsShown")==true
                and invoke(map,"GetMapID")==chart and invoke(host,"GetParent")==hostParent
                and visibleAlpha(host) and invoke(host,"GetWidth")==w and invoke(host,"GetHeight")==h
                and (view and sameView(view) or not view and invoke(map,"GetCanvas")==host)
        end
        local signature={tostring(chart),tostring(w),tostring(h),view and tostring(view.top) or "stock"}
        for _,p in ipairs(points)do signature[#signature+1]=p.kind..":"..p.x..":"..p.y..":"..p.label..":"..tostring(p.rx)..":"..tostring(p.ry) end
        signature=table.concat(signature,"|")
        local function layerStyle(layer)
            local level=invoke(host,"GetFrameLevel")
            if number(level) then
                local top=math.min(9900,math.max(level+16,view and view.top+2 or 0,view and number(view.pinLevel) and view.pinLevel-1 or 0))
                if invoke(layer,"GetFrameLevel")~=top then layer:SetFrameLevel(top) end
                if invoke(layer,"GetFrameLevel")~=top then return false end
            end
            if view and type(view.strata)=="string" and type(readFrame(layer,"SetFrameStrata"))=="function" then
                if invoke(layer,"GetFrameStrata")~=view.strata then layer:SetFrameStrata(view.strata) end
                if invoke(layer,"GetFrameStrata")~=view.strata then return false end
            end
            return true
        end
        if prior and priorHost==host and lastPaint==signature and invoke(prior,"IsShown")==true then
            if current() and owns(prior,host) then pcall(layerStyle,prior) end
            return
        end
        local hostBanks=banks[host]
        if not hostBanks then hostBanks={};banks[host]=hostBanks end
        local draft
        for _,bank in ipairs(hostBanks) do
            if bank.frame~=prior and owns(bank.frame,host) and invoke(bank.frame,"IsShown")==false then draft=bank;break end
        end
        if not draft then
            if #hostBanks>=2 then return end
            local f
            local ok=pcall(function()
                f=CreateFrame("Frame",nil,host)
                f:Hide();f:SetAllPoints(host);f:EnableMouse(false)
                local elapsed=0
                f:SetScript("OnUpdate",function(self,dt)
                    if self~=frame then return end
                    elapsed=elapsed+(type(dt)=="number" and dt or 0)
                    if elapsed<.05 then return end;elapsed=0
                    local live=WorldMapFrame
                    if live~=activeMap or invoke(live,"GetMapID")~=activeChart
                        or activeView and not sameView(activeView)
                        or not activeView and invoke(live,"GetCanvas")~=canvas
                        or not activeView and (activeChart==1414 or activeChart==1415) and not stockOverview()
                        or not combatClear() then defer() end
                end)
            end)
            if not ok or not f or not owns(f,host) or invoke(f,"IsShown")~=false then
                if f and owns(f,host) then pcall(f.Hide,f) end;return
            end
            draft={frame=f,markers={}};hostBanks[#hostBanks+1]=draft
        end
        local draftFrame,draftMarkers=draft.frame,draft.markers
        if not current() or not owns(draftFrame,host) or invoke(draftFrame,"IsShown")~=false then return end
        local alpha=invoke(draftFrame,"GetAlpha")
        if not number(alpha) or alpha<0 or alpha>1 then return end
        if alpha==0 then
            if not current() or not owns(draftFrame,host) then return end
            pcall(draftFrame.SetAlpha,draftFrame,1)
            if invoke(draftFrame,"GetAlpha")~=1 then return end
        end
        local function paint()
            local frame,markers=draftFrame,draftMarkers
        local ok,painted=pcall(function()
            if not layerStyle(frame) then return false end
            local lanes
            if overview then
                lanes={}
                table.sort(points,function(a,b)return a.y<b.y or a.y==b.y and a.x<b.x end)
            end
            for i,p in ipairs(points) do
                local v=markers[i]
                if not v then
                    local f=CreateFrame("Frame",nil,frame)
                    f:EnableMouse(false);f:SetSize(14,14)
                    local edge=f:CreateTexture(nil,"ARTWORK");edge:SetAllPoints(f);edge:SetColorTexture(.03,.05,.07,.94)
                    local dot=f:CreateTexture(nil,"OVERLAY");dot:SetPoint("TOPLEFT",f,"TOPLEFT",2,-2);dot:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-2,2)
                    local caption=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
                    caption:SetPoint("LEFT",f,"RIGHT",4,0);caption:SetShadowOffset(1,-1)
                    v={frame=f,dot=dot,edge=edge,caption=caption};markers[i]=v
                end
                if not (owns(v.frame,frame) and owns(v.caption,v.frame) and owns(v.edge,v.frame)
                    and owns(v.dot,v.frame) and (not v.ring or owns(v.ring,v.frame))) then return false end
                local trigger=p.kind=="trigger"
                local source=p.kind=="loot-source"
                local credit=p.kind=="objective-credit"
                if trigger then
                    -- The ring's bounds are the exact projected sphere
                    -- diameter, including subpixel sizes; never enlarge.
                    -- Caption is advisory and the whole frame is mouse-off.
                    v.frame:SetSize(2*w*p.rx,2*h*p.ry)
                    v.edge:Hide()
                    if not v.ring then
                        v.ring=v.frame:CreateTexture(nil,"ARTWORK")
                        v.ring:SetAllPoints(v.frame)
                        v.ring:SetTexture("Interface\\AddOns\\NQT\\LevelGuideQuestCircle")
                    end
                    if not ensureBounds(v.ring,v.frame,0) then return false end
                    v.ring:SetAlpha(.78);v.ring:Show();v.dot:Hide()
                else
                    local size=overview and 7 or (source or credit) and 8 or 14
                    v.frame:SetSize(size,size)
                    if not ensureBounds(v.edge,v.frame,0) or not ensureBounds(v.dot,v.frame,2) then return false end
                    v.edge:Show();v.dot:Show()
                    if v.ring then v.ring:Hide() end
                end
                -- Keep nearby labels on opposite sides of their sampled points.
                local left=false
                if p.kind=="pickup-approach" then
                    left=p.x*w>w-130
                    for _,other in ipairs(points)do
                        if other.x>p.x and (other.x-p.x)*w<145 and math.abs(other.y-p.y)*h<21 then left=true;break end
                    end
                end
                -- Separate clustered overview captions, never move the observed dots.
                local dy=0
                if lanes then
                    local x,y=p.x*w,p.y*h
                    if x<130 then left=false end
                    local edge=left and x-8 or x+8
                    local start=left and edge-130 or edge
                    local line=y
                    for _,prior in ipairs(lanes) do
                        if math.abs(start-prior.x)<130 then line=math.max(line,prior.y+15) end
                    end
                    lanes[#lanes+1]={x=start,y=line}
                    dy=y-line
                end
                v.captionPoint,v.captionRelative,v.captionX,v.captionY=left and "RIGHT" or "LEFT",left and "LEFT" or "RIGHT",left and -4 or 4,dy
                v.caption:ClearAllPoints()
                v.caption:SetPoint(v.captionPoint,v.frame,v.captionRelative,v.captionX,v.captionY)
                local green=p.kind=="turn-in"
                local blue=p.kind=="search" or p.kind=="loot-observed"
                v.dot:SetColorTexture(green and .23 or blue and .27 or 1,green and 1 or blue and .75 or .77,green and .42 or blue and 1 or .24,.95)
                v.caption:SetText(p.label);v.caption:SetTextColor(green and .66 or blue and .73 or 1,green and 1 or blue and .92 or .88,green and .72 or blue and 1 or .55)
                -- Source sightings are dim purple, smaller, and explicitly
                -- separate from exact one-window pickup observations.
                if credit then
                    v.dot:SetColorTexture(.28,.78,.74,.85)
                    v.caption:SetTextColor(.65,.94,.91)
                elseif source then
                    v.dot:SetColorTexture(.59,.47,.78,.78)
                    v.caption:SetTextColor(.82,.74,.94)
                end
                v.frame:ClearAllPoints();v.frame:SetPoint("CENTER",host,"TOPLEFT",w*p.x,-h*p.y);v.frame:Show()
            end
            for i=#points+1,#markers do markers[i].frame:Hide() end
            for i,p in ipairs(points) do
                local v=markers[i]
                local got,a,parent,anchor,x,y=pcall(v.frame.GetPoint,v.frame,1)
                if not (got and readable(a) and readable(parent) and readable(anchor) and number(x) and number(y)
                    and a=="CENTER" and parent==host and anchor=="TOPLEFT"
                    and math.abs(x-w*p.x)<.001 and math.abs(y+h*p.y)<.001
                    and owns(v.frame,frame) and invoke(v.frame,"IsShown")==true and invoke(v.frame,"GetNumPoints")==1
                    and completeMarker(v,p,false)) then return false end
                local size=overview and 7 or (p.kind=="loot-source" or p.kind=="objective-credit") and 8 or 14
                local sw,sh=p.kind=="trigger" and 2*w*p.rx or size,p.kind=="trigger" and 2*h*p.ry or size
                if math.abs((invoke(v.frame,"GetWidth") or -1)-sw)>.001
                    or math.abs((invoke(v.frame,"GetHeight") or -1)-sh)>.001 then return false end
            end
            for i=#points+1,#markers do if invoke(markers[i].frame,"IsShown")~=false then return false end end
            return true
        end)
        return ok and painted==true
        end
        local function abort()
            if owns(draftFrame,host) and invoke(draftFrame,"IsShown")~=false then pcall(draftFrame.Hide,draftFrame) end
        end
        local ok,painted=pcall(paint)
        if not ok or not painted or not current() or not owns(draftFrame,host)
            or invoke(draftFrame,"IsShown")~=false then abort();return end
        local shown,accepted=pcall(draftFrame.Show,draftFrame)
        local alpha=invoke(draftFrame,"GetEffectiveAlpha")
        if not shown or accepted==false or not current() or invoke(draftFrame,"IsVisible")~=true
            or not number(alpha) or alpha<=0 then abort();return end
        for i=1,#points do
            local f=draftMarkers[i].frame
            local a=invoke(f,"GetEffectiveAlpha")
            if invoke(f,"IsVisible")~=true or not number(a) or a<=0
                or not completeMarker(draftMarkers[i],points[i],true) then abort();return end
        end
        if not current() then abort();return end
        if prior and prior~=draftFrame then
            if not owns(prior,priorHost) then abort();return end
            pcall(prior.Hide,prior)
            if invoke(prior,"IsShown")~=false then abort();return end
        end
        -- A native lifecycle event can invalidate the chart between reveal
        -- and retirement. Do not adopt an old-chart draft after that event.
        if not current() then
            abort()
            if prior and prior==frame and owns(prior,priorHost) and keepFront(true) then
                pcall(prior.Show,prior)
                if not keepFront() and owns(prior,priorHost) then pcall(prior.Hide,prior) end
            end
            return
        end
        canvas,frame,markers=host,draftFrame,draftMarkers
        lastPaint,activeChart,activeView,activeMap,activeParent=signature,chart,view,map,hostParent
        activeSettings,activeCharacter,activeAPI,activeAddon,activeWise=settings,character,apiOwner,addonOwner,wiseOwner
    end
    function AT.RefreshTrialLakeMapMarkers()
        -- A provider exception cannot revoke an independently compatible
        -- previous visible bank. No new projection is attempted.
        local ok=pcall(refreshTrialLakeMapMarkers)
        if not ok then defer() end
    end
end

local menuTicker,menuTicket,menuWasEnabled
local function stopMenuTicker()
    local old=menuTicker
    -- Retire ownership before asking the native timer to cancel. A
    -- refused/late cancellation cannot let an obsolete callback scan.
    menuTicker,menuTicket=nil,nil
    local cancel=readFrame(old,"Cancel")
    if type(cancel)=="function" then pcall(cancel,old) end
end
local function periodicMenuVisible()
    if invoke(WorldMapFrame,"IsShown")==true then return true end
    local scroll=QuestScrollFrame or readFrame(readFrame(QuestMapFrame,"QuestsFrame"),"ScrollFrame")
    if invoke(scroll,"IsVisible")==true then return true end
    -- Current Forever's secret-aura stock tracker never participates in
    -- our direct badge/click scan. Its visible/alpha-hidden state is not
    -- a reason to enumerate the separate closed quest map/log at 0.4s.
    return not secretTrackerBuild() and invoke(ObjectiveTrackerFrame,"IsShown")==true
end
function AT.RefreshQuestOrderBadges()
    local enabled=questMenusEnabled()
    if not pcall(AT.RefreshTrialLakeMapMarkers) then pcall(AT.HideTrialLakeMapMarkers) end
    if not enabled then
        nativeLogClick=nil
        clearStitchedChoice()
        if menuTicker or menuTicket then stopMenuTicker() end
        if menuWasEnabled then
            menuWasEnabled=false
            for poi,data in pairs(poiVisuals) do pcall(hideCircle,poi,data.owner) end
            for row,data in pairs(rows) do
                if data.badge or data.inline then pcall(redraw,row,data) end
            end
        end
        return
    end
    menuWasEnabled=true
    pcall(scanLog)
    pcall(scanWorldMapPins)
    pcall(scanOpenMapQuestPins)
    -- Current Forever native tracker pools participate in a shared
    -- secret-aura scenario layout. Never install insecure OnClick wrappers
    -- or change stock pooled POI artwork on that client. NQT's own HUD and
    -- the supported context menus retain the quest-order controls.
    -- 71619 retains the shared stock tracker/scenario aura layout.
    -- Only readable legacy Forever builds use the old direct tracker
    -- click wrappers; unknown/newer clients keep native layout untouched.
    if not secretTrackerBuild() then
        pcall(scanNativeTracker, QuestObjectiveTracker)
        pcall(scanNativeTracker, CampaignQuestObjectiveTracker)
        for block in pairs(blockCircle) do pcall(drawBlockCircle, block) end
    end
    for row, data in pairs(rows) do
        if data.badge or data.inline then pcall(redraw, row, data) end
    end
end
function AT.RefreshQuestMenuLifecycle()
    if not questMenusEnabled() then AT.RefreshQuestOrderBadges(); return end
    AT.RefreshQuestOrderBadges()
    if menuTicker or menuTicket or not (C_Timer and type(C_Timer.NewTicker)=="function") then return end
    local ticket={visible=periodicMenuVisible()}
    menuTicket=ticket
    local ok,timer=pcall(C_Timer.NewTicker,.4,function()
        if menuTicket~=ticket or not ticket.accepted then return end
        if not questMenusEnabled() then AT.RefreshQuestOrderBadges();return end
        local visible=periodicMenuVisible()
        if not visible then
            if ticket.visible then pcall(AT.HideTrialLakeMapMarkers) end
            ticket.visible=false
            return
        end
        ticket.visible=true
        AT.RefreshQuestOrderBadges()
    end)
    if ok and readable(timer) and timer and type(readFrame(timer,"Cancel"))=="function" then
        ticket.accepted=true;menuTicker=timer
    else stopMenuTicker() end
end
local initialized
function AT.InitQuestMenus()
    if initialized then return end
    initialized = true
    if Menu and type(Menu.ModifyMenu) == "function" then
        Menu.ModifyMenu("MENU_QUEST_OBJECTIVE_TRACKER", trackerMenu)
        Menu.ModifyMenu("MENU_QUEST_MAP_LOG_TITLE", questLogMenu)
    end
    AT.RefreshQuestMenuLifecycle()
end












-- Nexus Quest owns its menu and confirmation.
local function menuCall(fn,...)
    if type(fn)~="function" then return end
    local ok,v=pcall(fn,...)
    if ok and readable(v) then return v end
end

local function questLogEntry(id)
    local q=C_QuestLog
    if not q or not validID(id) or menuCall(q.IsOnQuest,id)==false then return end
    local index=menuCall(q.GetLogIndexForQuestID,id)
    local info=validID(index) and menuCall(q.GetInfo,index)
    if readFrame(info,"questID")==id and not readFrame(info,"isHeader") and not readFrame(info,"isHidden") then return info end
end

local function rankEnabled()
    return AT.db and AT.db.enabled and AT.db.questHUDEnabled and not AT.db.questHUDCollapsed
end
local function combat()
    return InCombatLockdown and InCombatLockdown()
end

local function withSelectedQuest(id,action)
    local q=C_QuestLog
    if combat() or not questLogEntry(id) or not q.GetSelectedQuest or not q.SetSelectedQuest then return end
    local prior=menuCall(q.GetSelectedQuest)
    menuCall(q.SetSelectedQuest,id)
    if menuCall(q.GetSelectedQuest)~=id then return end
    local ok,result=pcall(action,q)
    if (validID(prior) or prior==0) and prior~=id and menuCall(q.GetSelectedQuest)==id then
        menuCall(q.SetSelectedQuest,prior)
    end
    return ok and result
end

local abandonKey="AUTOTRACK_RANK_QUEST_ABANDON"
local pendingAbandon
function AT.InvalidateRankQuestAbandon(id)
    if pendingAbandon and pendingAbandon.id==id then pendingAbandon=nil end
end
local function canAbandon(id)
    local q=C_QuestLog
    return q and questLogEntry(id) and q.GetSelectedQuest and q.SetSelectedQuest and q.GetAbandonQuest
        and (q.SetAbandonQuest or SetAbandonQuest) and (q.AbandonQuest or AbandonQuest)
        and (not q.CanAbandonQuest or menuCall(q.CanAbandonQuest,id)==true)
end
local function grayQuest(id,entry)
    local q=C_QuestLog
    entry=entry or questLogEntry(id)
    if not entry then return false end
    local difficulty=Enum and Enum.RelativeContentDifficulty
    local trivial=difficulty and difficulty.Trivial
    local actual=menuCall(C_PlayerInfo and C_PlayerInfo.GetContentDifficultyQuestForPlayer,id)
    if type(trivial)=="number" and type(actual)=="number" then return actual==trivial end
    local level=readFrame(entry,"level")
    if not validID(level) then level=menuCall(q.GetQuestDifficultyLevel,id) end
    if not validID(level) then return false end
    local tint=menuCall(GetQuestDifficultyColor,level)
    local r,g,b=readFrame(tint,"r"),readFrame(tint,"g"),readFrame(tint,"b")
    return type(r)=="number" and type(g)=="number" and type(b)=="number"
        and r>=.35 and r<=.75 and math.abs(r-g)<.015 and math.abs(r-b)<.015
end

local function abandonSelected(id)
    return withSelectedQuest(id,function(q)
        local stage=q.SetAbandonQuest or SetAbandonQuest
        local abandon=q.AbandonQuest or AbandonQuest
        if not pcall(stage) or menuCall(q.GetAbandonQuest)~=id then return end
        local ok,result=pcall(abandon)
        return ok and readable(result) and result~=false
    end)
end

local function requestAbandon(id,grayOnly)
    if combat() or not rankEnabled() or not canAbandon(id) or (grayOnly and not grayQuest(id)) or not StaticPopup_Show or not StaticPopupDialogs then return end
    local entry=questLogEntry(id)
    local title=readFrame(entry,"title") or menuCall(C_QuestLog.GetTitleForQuestID,id)
    if type(title)~="string" then return end
    if not StaticPopupDialogs[abandonKey] then
        StaticPopupDialogs[abandonKey]={
            text='Abandon "%s"? You will lose quest progress and may lose quest items.',
            button1="Abandon Quest",button2=CANCEL or "Cancel",
            timeout=0,hideOnEscape=true,whileDead=true,
            OnCancel=function(_,data)
                if data==pendingAbandon then pendingAbandon=nil end
            end,
            OnAccept=function(_,data)
                if not data or data~=pendingAbandon then return end
                pendingAbandon=nil
                local id=data.id
                if not rankEnabled() or combat() or not canAbandon(id) or (data.grayOnly and not grayQuest(id)) then return end
                local currentTitle=readFrame(questLogEntry(id),"title") or menuCall(C_QuestLog.GetTitleForQuestID,id)
                if currentTitle~=data.title then return end
                local done=abandonSelected(id)
                if done then
                    if AT.RefreshRankQuestAfterAbandon then AT.RefreshRankQuestAfterAbandon(id) end
                elseif AT.Say then AT.Say("WoW did not let Nexus Quest abandon that quest.") end
            end,
        }
    end
    if pendingAbandon and StaticPopup_Hide then StaticPopup_Hide(abandonKey) end
    local data={id=id,title=title,grayOnly=grayOnly}
    pendingAbandon=data
    if not StaticPopup_Show(abandonKey,title,nil,data) and pendingAbandon==data then pendingAbandon=nil end
end

local grayPanel
local grayBulkKey="NQT_ABANDON_GRAY_QUESTS"
local pendingGrayBulk
local function describeGrayQuest(row,entry,header)
    local q,m=C_QuestLog,C_Map
    local ready=menuCall(AT.IsQuestReadyForTurnIn or q.ReadyForTurnIn,row.id)==true
        or readFrame(entry,"isComplete")==true
    local catalog=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[row.id]
    local mapID
    if ready then mapID=menuCall(AT.GetReadyQuestTurnInPoint,row.id) end
    if not validID(mapID) then mapID=menuCall(q.GetNextWaypoint,row.id) end
    local function mapLabel(id)
        if not validID(id) then return end
        local info=menuCall(m and m.GetMapInfo,id)
        local name=readFrame(info,"name")
        if type(name)~="string" or name=="" then return end
        local kind,parent=readFrame(info,"mapType"),readFrame(info,"parentMapID")
        if kind==5 and validID(parent) then
            local zone=readFrame(menuCall(m and m.GetMapInfo,parent),"name")
            if type(zone)=="string" and zone~="" and zone~=name then return name..", "..zone end
        end
        return name
    end
    local area=ready and menuCall(AT.GetReadyQuestTurnInArea,row.id)
    if type(area)~="string" or area=="" then area=mapLabel(mapID) end
    if not area and catalog and validID(readFrame(catalog,3)) then
        area=menuCall(m and m.GetAreaInfo,catalog[3])
    end
    if type(area)~="string" or area=="" then area=header end
    row.area=type(area)=="string" and area~="" and area or nil
    row.ready=ready
    row.objectives={}
    local objectives=menuCall(q.GetQuestObjectives,row.id)
    local total,done=0,0
    if type(objectives)=="table" then
        for i=1,math.min(#objectives,32) do
            local step=readFrame(objectives,i)
            local text=readFrame(step,"text")
            if type(text)=="string" and text~="" then
                local finished=readFrame(step,"finished")==true
                done=done+(finished and 1 or 0);total=total+1
                row.objectives[#row.objectives+1]={text=text,finished=finished}
            end
        end
    end
    if ready then row.status="Ready to turn in"
    elseif total>0 then row.status=("%d/%d objectives complete"):format(done,total)
    else row.status="In progress" end
end

local function scaleGrayFont(font)
    local get=readFrame(font,"GetFont")
    if type(get)~="function" or type(readFrame(font,"SetFont"))~="function" then return end
    local ok,path,size,flags=pcall(get,font)
    if ok and readable(path) and readable(size) and readable(flags) and type(path)=="string"
        and type(size)=="number" and size>0 then
        pcall(font.SetFont,font,path,math.floor(size*1.25+.5),flags)
    end
end

local function currentGrayQuests(details)
    local q=C_QuestLog
    local count=menuCall(q and q.GetNumQuestLogEntries)
    local out,seen={},{}
    if not validID(count) then return out end
    local header
    for i=1,count do
        local candidate=menuCall(q.GetInfo,i)
        local id=readFrame(candidate,"questID")
        if readFrame(candidate,"isHeader")==true then header=readFrame(candidate,"title") end
        if validID(id) and not seen[id] and not readFrame(candidate,"isHeader")
            and not readFrame(candidate,"isHidden") and canAbandon(id) and grayQuest(id,candidate) then
            local title=readFrame(candidate,"title") or menuCall(q.GetTitleForQuestID,id)
            if type(title)=="string" and title~="" then
                seen[id]=true
                local level=readFrame(candidate,"level")
                if not validID(level) then level=menuCall(q.GetQuestDifficultyLevel,id) end
                local row={id=id,title=title,level=level}
                if details then describeGrayQuest(row,candidate,header) end
                out[#out+1]=row
            end
        end
    end
    table.sort(out,function(a,b)
        local x,y=validID(a.level) and a.level or 1000,validID(b.level) and b.level or 1000
        if x~=y then return x<y end
        if a.title~=b.title then return a.title<b.title end
        return a.id<b.id
    end)
    return out
end

local function refreshGrayPanel()
    local f=grayPanel
    if not f or not f:IsShown() then return end
    if not rankEnabled() then f:Hide();return end
    local rows=currentGrayQuests(true)
    local blocked=combat()
    f.bulk:SetEnabled(not blocked and #rows>0)
    f.count:SetText(blocked and "Leave combat to abandon quests." or
        (#rows==0 and "No gray quests can be abandoned." or ("%d gray quest%s"):format(#rows,#rows==1 and "" or "s")))
    local current=f.scroll:GetVerticalScroll() or 0
    local stride=66
    f.content:SetHeight(math.max(1,#rows*stride))
    local max=math.max(0,#rows*stride-f.scroll:GetHeight())
    if current>max then f.scroll:SetVerticalScroll(max) end
    for i,data in ipairs(rows) do
        local row=f.rows[i]
        if not row then
            row=CreateFrame("Button",nil,f.content,"UIPanelButtonTemplate")
            row:SetSize(108,29)
            row:SetPoint("TOPRIGHT",f.content,"TOPRIGHT",-4,-(i-1)*stride-5)
            row:SetText("Abandon")
            scaleGrayFont(invoke(row,"GetFontString"))
            local function label(y,r,g,b)
                local t=f.content:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
                t:SetPoint("TOPLEFT",f.content,"TOPLEFT",5,-(i-1)*stride-y)
                t:SetWidth(389)
                t:SetJustifyH("LEFT");t:SetWordWrap(false)
                t:SetTextColor(r,g,b);scaleGrayFont(t)
                return t
            end
            row.title=label(4,.92,.92,.93)
            row.area=label(23,.54,.81,.92)
            row.progress=label(42,.74,.76,.79)
            row:SetScript("OnClick",function(self) requestAbandon(self.questID,true) end)
            row:SetScript("OnEnter",function(self)
                local d=self.detail
                if not (GameTooltip and d) then return end
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                GameTooltip:SetText(d.title)
                GameTooltip:AddLine(d.area or "Zone unknown",.54,.81,.92,true)
                GameTooltip:AddLine(d.status,.9,.9,.9,true)
                for _,objective in ipairs(d.objectives) do
                    GameTooltip:AddLine(objective.text,objective.finished and .45 or .87,
                        objective.finished and 1 or .87,.65,true)
                end
                GameTooltip:Show()
            end)
            local function hideTip(self)
                if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            end
            row:SetScript("OnLeave",hideTip);row:SetScript("OnHide",hideTip)
            f.rows[i]=row
        end
        row.questID,row.detail=data.id,data
        row.title:SetText((validID(data.level) and ("["..data.level.."] ") or "")..data.title)
        row.area:SetText((data.area or "Zone unknown").."  |  "..data.status)
        local first
        for _,objective in ipairs(data.objectives) do if not objective.finished then first=objective.text;break end end
        row.progress:SetText(first or "")
        row:SetEnabled(not blocked);row:Show();row.title:Show();row.area:Show();row.progress:Show()
    end
    for i=#rows+1,#f.rows do
        local row=f.rows[i]
        row.questID,row.detail=nil,nil;row:Hide();row.title:Hide();row.area:Hide();row.progress:Hide()
    end
end

local function requestGrayBulk()
    if not rankEnabled() or combat() or not StaticPopup_Show or not StaticPopupDialogs then return end
    local rows=currentGrayQuests()
    if #rows==0 then refreshGrayPanel();return end
    if not StaticPopupDialogs[grayBulkKey] then
        StaticPopupDialogs[grayBulkKey]={
            text="Abandon all %s listed gray quests? You will lose quest progress and may lose quest items.",
            button1="Abandon All",button2=CANCEL or "Cancel",timeout=0,hideOnEscape=true,whileDead=true,
            OnCancel=function(_,data) if pendingGrayBulk==data then pendingGrayBulk=nil end end,
            OnAccept=function(_,data)
                if not data or data~=pendingGrayBulk then return end
                pendingGrayBulk=nil
                if not rankEnabled() or combat() then return end
                -- Only the confirmed list is eligible. Recheck every quest
                -- because its difficulty, identity or availability can change.
                local submitted,skipped={},0
                for _,old in ipairs(data) do
                    local entry=questLogEntry(old.id)
                    local title=readFrame(entry,"title") or menuCall(C_QuestLog.GetTitleForQuestID,old.id)
                    if not combat() and entry and title==old.title and canAbandon(old.id) and grayQuest(old.id,entry)
                        and abandonSelected(old.id) then submitted[#submitted+1]=old.id
                    else skipped=skipped+1 end
                end
                for _,id in ipairs(submitted) do
                    if AT.RefreshRankQuestAfterAbandon then AT.RefreshRankQuestAfterAbandon(id) end
                end
                if skipped>0 and AT.Say then AT.Say(("%d confirmed quest%s skipped or not accepted by WoW."):format(skipped,skipped==1 and " was" or "s were")) end
                refreshGrayPanel()
            end,
        }
    end
    if pendingGrayBulk and StaticPopup_Hide then StaticPopup_Hide(grayBulkKey) end
    pendingGrayBulk=rows
    if not StaticPopup_Show(grayBulkKey,tostring(#rows),nil,rows) and pendingGrayBulk==rows then pendingGrayBulk=nil end
end

local function clearGrayPrompts()
    if pendingGrayBulk then
        pendingGrayBulk=nil
        if StaticPopup_Hide then StaticPopup_Hide(grayBulkKey) end
    end
    if pendingAbandon and pendingAbandon.grayOnly then
        pendingAbandon=nil
        if StaticPopup_Hide then StaticPopup_Hide(abandonKey) end
    end
end

function AT.CloseGrayQuestAbandon()
    if grayPanel then grayPanel:Hide() end
    clearGrayPrompts()
end

function AT.ToggleGrayQuestAbandon()
    if not rankEnabled() or not CreateFrame or not UIParent then return end
    if grayPanel and grayPanel:IsShown() then AT.CloseGrayQuestAbandon();return end
    if not grayPanel then
        local f=CreateFrame("Frame","NQTGrayQuestAbandon",UIParent,"BackdropTemplate")
        f:SetSize(560,420);f:SetPoint("CENTER");f:SetClampedToScreen(true);f:SetFrameStrata("DIALOG")
        f:EnableMouse(true);f:SetMovable(true)
        f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8x8",edgeFile="Interface\\Buttons\\WHITE8x8",edgeSize=1})
        f:SetBackdropColor(.037,.049,.061,.98);f:SetBackdropBorderColor(.32,.42,.48,1)
        local heading=CreateFrame("Frame",nil,f)
        heading:SetHeight(38);heading:SetPoint("TOPLEFT");heading:SetPoint("TOPRIGHT",-35,0)
        heading:EnableMouse(true);heading:RegisterForDrag("LeftButton")
        heading:SetScript("OnDragStart",function()f:StartMoving()end)
        heading:SetScript("OnDragStop",function()f:StopMovingOrSizing()end)
        local title=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        title:SetPoint("TOPLEFT",16,-13);title:SetText("Abandon Quests");scaleGrayFont(title)
        local hint=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        hint:SetPoint("TOPLEFT",16,-47);hint:SetText("Only gray quests are listed. Hover Abandon for all objectives.");scaleGrayFont(hint)
        local close=CreateFrame("Button",nil,f,"UIPanelCloseButton")
        close:SetPoint("TOPRIGHT",-3,-3);close:SetScript("OnClick",AT.CloseGrayQuestAbandon)
        local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT",13,-72);scroll:SetPoint("BOTTOMRIGHT",-30,50)
        local child=CreateFrame("Frame",nil,scroll)
        child:SetSize(517,1);scroll:SetScrollChild(child)
        local bulk=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        bulk:SetSize(144,30);bulk:SetPoint("BOTTOMRIGHT",-14,12);bulk:SetText("Abandon All");bulk:SetScript("OnClick",requestGrayBulk)
        scaleGrayFont(invoke(bulk,"GetFontString"))
        local count=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        count:SetPoint("BOTTOMLEFT",16,20);scaleGrayFont(count)
        f.rows,f.scroll,f.content,f.bulk,f.count={},scroll,child,bulk,count
        for _,event in ipairs({"QUEST_LOG_UPDATE","QUEST_REMOVED","PLAYER_LEVEL_UP","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do
            f:RegisterEvent(event)
        end
        f:SetScript("OnEvent",refreshGrayPanel)
        f:SetScript("OnHide",clearGrayPrompts)
        if type(UISpecialFrames)=="table" then UISpecialFrames[#UISpecialFrames+1]="NQTGrayQuestAbandon" end
        grayPanel=f
    end
    grayPanel:Show()
    refreshGrayPanel()
end

local function openDetails(id)
    local fn=QuestMapFrame_OpenToQuestDetails or (QuestUtil and QuestUtil.OpenQuestDetails)
    if not combat() then menuCall(fn,id) end
end

local function openQuestURL(id)
    if combat() or not StaticPopupDialogs or not StaticPopup_Show then return end
    local key="AUTOTRACK_RANK_QUEST_URL"
    StaticPopupDialogs[key]=StaticPopupDialogs[key] or {
        text="Wowhead Quest URL",button1=CLOSE or "Close",hasEditBox=true,editBoxWidth=285,timeout=0,hideOnEscape=true,
        OnShow=function(self,data)
            local box=(self.GetEditBox and self:GetEditBox()) or self.editBox or self.EditBox
            if box and data then box:SetText(data);box:HighlightText() end
        end,
    }
    StaticPopup_Show(key,nil,nil,"https://www.wowhead.com/forever/quest="..id)
end

function AT.OpenRankQuestMenu(owner,id,controls)
    if not rankEnabled() or not questLogEntry(id) or not MenuUtil or not MenuUtil.CreateContextMenu then return end
    local q=C_QuestLog
    local function live(fn)
        return function()
            if rankEnabled() and questLogEntry(id) then fn() end
        end
    end
    local function failed() return menuCall(controls.failed)==true end
    local function activeOnly(fn)
        return live(function() if not failed() then fn() end end)
    end
    MenuUtil.CreateContextMenu(owner,function(_,root)
        local title=readFrame(questLogEntry(id),"title") or ("Quest #"..id)
        local blocked=failed()
        root:CreateTitle(title)
        if not blocked then root:CreateButton("Show on Map",activeOnly(function() openDetails(id) end)) end
        root:CreateButton("Show in Quest Log",live(function() openDetails(id) end))
        addSearchOption(root,id,owner,validID(readFrame(owner,"qid")) and "qid" or nil,
            function() return rankEnabled() and questLogEntry(id) end)
        root:CreateButton("Wowhead URL",live(function() openQuestURL(id) end))
        if not blocked and IsInGroup and IsInGroup() and menuCall(q.IsPushableQuest,id)==true and (QuestLogPushQuest or q.QuestLogPushQuest) then
            root:CreateButton("Share Quest",activeOnly(function()
                if IsInGroup() and menuCall(q.IsPushableQuest,id)==true then
                    withSelectedQuest(id,function()
                        local intent=menuCall(AT.AdvertiseNexusQuestShare,id)
                        if menuCall(q.GetSelectedQuest)~=id then
                            menuCall(AT.CancelNexusQuestShareIntent,intent)
                            return false
                        end
                        local ok,result=pcall(QuestLogPushQuest or q.QuestLogPushQuest)
                        local refused=not ok or (not issecretvalue or not issecretvalue(result)) and result==false
                        if refused then menuCall(AT.CancelNexusQuestShareIntent,intent) end
                        return ok
                    end)
                end
            end))
        end
        local getLink=q.GetQuestLink or GetQuestLink
        if menuCall(getLink,id) then
            root:CreateButton("Link Quest to chat",live(function()
                local link=menuCall(getLink,id)
                if type(link)~="string" then return end
                if ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow() and ChatEdit_InsertLink then ChatEdit_InsertLink(link)
                elseif ChatFrame_OpenChat then ChatFrame_OpenChat(link) end
            end))
        end
        if root.CreateDivider then root:CreateDivider() end
        local excluded=AT.IsQuestExcluded(id)
        local pinned=AT.GetQuestHUDManualFocus and AT.GetQuestHUDManualFocus()==id
        if not excluded and (pinned or not blocked) and AT.ToggleQuestHUDManualFocus then
            root:CreateButton(pinned and "Unfocus" or "Focus Quest",live(function()
                if (AT.GetQuestHUDManualFocus()==id)==pinned and (pinned or not failed()) then
                    AT.ToggleQuestHUDManualFocus(id);controls.refresh()
                end
            end))
        end
        root:CreateButton(controls.minimized and "Maximize Quest" or "Minimize Quest",live(controls.toggleMinimized))
        root:CreateButton(controls.locked and "Unlock Nexus Quest" or "Lock Nexus Quest",live(controls.toggleLock))
        if not excluded then
            root:CreateButton("Untrack Quest",live(function()
                if menuCall(InCombatLockdown)~=false or AT.IsQuestExcluded(id) then return end
                if AT.GetQuestHUDManualFocus and AT.GetQuestHUDManualFocus()==id then AT.ToggleQuestHUDManualFocus(id) end
                -- The explicit click still excludes from NQT; a native
                -- watch removal must pass the same current restrictions
                -- and provider identity checks as automatic tracking.
                menuCall(AT.RemoveNativeQuestWatchFromHUD,id,q)
                if AT.SetQuestExcluded then AT.SetQuestExcluded(id,true) else AT.ToggleQuestExcluded(id) end
                controls.refresh()
            end))
        end
        root:CreateButton(textFor(id),live(function() AT.ToggleQuestExcluded(id);controls.refresh() end))
        if AT.GetQuestOrderPosition(id) or (not blocked and not excluded) then
            root:CreateButton(orderLabel(id),live(function()
                if AT.GetQuestOrderPosition(id) or not failed() then changeOrder(id);controls.refresh() end
            end))
        end
        if AT.GetTrackingOrderCount()>0 then
            root:CreateButton("Reset Tracking Order",live(function() AT.ResetTrackingOrder();controls.refresh() end))
        end
        if root.CreateDivider then root:CreateDivider() end
        if canAbandon(id) then
            local entry=root:CreateButton("Abandon Quest",live(function() requestAbandon(id) end))
            if combat() and entry and entry.SetEnabled then entry:SetEnabled(false) end
        end
        root:CreateButton(CANCEL or "Cancel",function() end)
    end)
end
