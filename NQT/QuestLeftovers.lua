local _,AT=...
local function clean(v) return not issecretvalue or not issecretvalue(v) end
local function isa(v,t) return clean(v) and type(v)==t end
local function id(v) return isa(v,"number") and v>0 and v%1==0 end
local function field(v,k)
    if not isa(v,"table") then return end
    local a=v[k]; if clean(a) then return a end
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f=pcall(fn,...)
    if ok then return a,b,c,d,e,f end
end
local pending, active, completeLog, scanned={}, {}, false, false
local scanOwner
local visibleButtons, layoutHooks=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local badgeLayout=setmetatable({},{__mode="k"})
local painted=setmetatable({},{__mode="k"})
local turninLimit=250
local function enabled()
    return AT.db and AT.db.enabled~=false and AT.db.questLeftoverMarks==true and isa(AT.char,"table")
end
local function add(set,v) if id(v) then set[v]=true end end
local function nativeObjectiveIDs(qid,set)
    local objectives=call(C_QuestLog and C_QuestLog.GetQuestObjectives,qid)
    -- The client may return an empty table before objective details arrive.
    -- It cannot prove a held quest has no undisclosed use for a carried item.
    if not isa(objectives,"table") or next(objectives)==nil then return false end
    local known=true
    for _,o in pairs(objectives) do
        if not isa(o,"table") or not isa(field(o,"type"),"string") then known=false end
        if field(o,"type")=="item" then
            local explicit=field(o,"itemID") or field(o,"itemId")
            add(set,explicit)
            local linkedItem=false
            local label=field(o,"text")
            if isa(label,"string") then
                for linked in label:gmatch("|Hitem:(%d+)") do add(set,tonumber(linked)); linkedItem=true end
            end
            if not id(explicit) and not linkedItem then known=false end
        end
    end
    return known
end
local function eachCustomBagButton(fn)
    local q=_G.EnhanceQoL
    local bags=q and q.Bags
    local states=bags and bags.variables and bags.variables.state
    local grid=states and states.itemButtonsByBag
    if type(grid)~="table" then return end
    for bag=0,(NUM_BAG_SLOTS or 4) do
        if type(grid[bag])=="table" then
            for slot,button in pairs(grid[bag]) do
                -- Match EnhanceQoL's owned button to its real carried bag.
                if id(slot) and button and call(button.GetBagID,button)==bag and call(button.GetID,button)==slot then fn(button) end
            end
        end
    end
end
local function objectiveIDs(qid,index)
    local set={}
    local special=call(GetQuestLogSpecialItemInfo,index)
    if isa(special,"string") then add(set,tonumber(special:match("|Hitem:(%d+)"))) end
    local known=nativeObjectiveIDs(qid,set)
    local facts=AT.ForeverQuestFacts and AT.ForeverQuestFacts[qid]
    for i=3,#(facts or {}) do add(set,facts[i][1]) end
    return set,known==true
end
local function scan()
    active,completeLog,scanned={},false,false
    if not enabled() or not C_QuestLog then pending={};scanOwner=nil;return end
    if not rawequal(scanOwner,AT.char) then pending={};scanOwner=AT.char end
    local shown,total=call(C_QuestLog.GetNumQuestLogEntries)
    if not isa(shown,"number") or shown<0 or shown>1000 or shown%1~=0
        or not isa(total,"number") or total<0 or total>1000 or total%1~=0 then return end
    local count,covered=0,true
    local observed={}
    for i=1,shown do
        local row=call(C_QuestLog.GetInfo,i)
        local header=field(row,"isHeader")
        local qid=field(row,"questID")
        -- An unreadable header/quest classification is not full
        -- character quest-log coverage for a ledger-only item.
        if not isa(row,"table") or not isa(header,"boolean") or header==false and not id(qid) then covered=false end
        if id(qid) and header==false then
            count=count+1
            local items,known=objectiveIDs(qid,i)
            if observed[qid] or not known then covered=false end
            observed[qid]=items
            for item in pairs(items) do active[item]=true end
        end
    end
    -- Count mismatch includes collapsed/hidden quests. Never expand, guess,
    -- or use a partial log to tell a player an item can be discarded.
    completeLog=count==total and covered
    scanned=true
    local timestamp=call(GetTime)
    if isa(timestamp,"number") then
        for qid,entry in pairs(pending) do
            if not observed[qid] and timestamp-entry.time<=10 then observed[qid]=entry end
        end
        for qid,items in pairs(observed) do
            if not items.time then observed[qid]={items=items,time=timestamp} end
        end
        pending=observed
    else pending={} end
end
local function releasedQuest(item)
    local saved=AT.char and AT.char.leftoverQuestReleases
    return isa(saved,"table") and saved[item] or nil
end

local function remember(qid,removed)
    if not enabled() or not id(qid) then return end
    local entry=rawequal(scanOwner,AT.char) and pending[qid]
    local items={}
    for item in pairs(entry and entry.items or {}) do items[item]=true end
    local facts=AT.ForeverQuestFacts and AT.ForeverQuestFacts[qid]
    for i=3,#(facts or {}) do items[facts[i][1]]=true end
    if not next(items) then return end
    if removed then
        if not isa(AT.char.leftoverQuestReleases,"table") then AT.char.leftoverQuestReleases={} end
        local saved=AT.char.leftoverQuestReleases
        for item in pairs(items) do
            if saved[item] or (saved.count or 0)<turninLimit then
                if not saved[item] then saved.count=(saved.count or 0)+1 end
                saved[item]=qid
            end
        end
        return
    end
    if not isa(AT.char.leftoverQuestTurnins,"table") then AT.char.leftoverQuestTurnins={} end
    local ledger=AT.char.leftoverQuestTurnins
    for item in pairs(items) do
        if not ledger[item] and (ledger.count or 0)<turninLimit then
            ledger[item]=qid;ledger.count=(ledger.count or 0)+1
        end
    end
end
local function inactiveBagQuestInfo(bag,slot)
    local info=call(C_Container.GetContainerItemQuestInfo,bag,slot)
    if not isa(info,"table") then return false end
    local starter=info.questID
    return clean(starter) and (starter==nil or starter==0) and field(info,"isActive")==false
end
function AT.GetLeftoverQuestBagHint(bag,slot)
    if not enabled() or not scanned or not rawequal(scanOwner,AT.char) or not C_Container or not C_QuestLog or not C_Item
        or not isa(bag,"number") or bag<0 or bag>(NUM_BAG_SLOTS or 4) or bag%1~=0 or not id(slot) then return end
    local item=call(C_Container.GetContainerItemID,bag,slot)
    if not id(item) or active[item] or item==3898
        or AT.ForeverProtectedQuestItems and AT.ForeverProtectedQuestItems[item] then return end
    if not inactiveBagQuestInfo(bag,slot) then return end
    local ledger=AT.char.leftoverQuestTurnins
    local quest=isa(ledger,"table") and ledger[item]
    local direct=AT.GetForeverObjectiveQuests and AT.GetForeverObjectiveQuests(item)
    local removed=releasedQuest(item)
    local review
    -- Some Forever clients do not report repeatability for a removed quest.
    -- A positive removal record can still support amber review, never trash.
    if id(removed) and call(C_QuestLog.IsOnQuest,removed)==false
        and call(C_QuestLog.IsQuestFlaggedCompleted,removed)==false then
        local repeatable=call(C_QuestLog.IsRepeatableQuest,removed)
        if clean(repeatable) and repeatable~=true then review=removed end
    end
    for qid in pairs(direct or {}) do
        local on=call(C_QuestLog.IsOnQuest,qid)
        local repeatable=call(C_QuestLog.IsRepeatableQuest,qid)
        local done=call(C_QuestLog.IsQuestFlaggedCompleted,qid)
        local replayable=call(C_QuestLog.IsQuestReplayable,qid)
        if not clean(on) or on~=false or not clean(repeatable) or not clean(done)
            or repeatable~=false and not (review==qid and repeatable==nil)
            or not clean(replayable) or replayable==true then return end
        if done==true then
            if not id(quest) or qid<quest then quest=qid end
        elseif done~=false or review~=qid then return end
    end
    -- A partial log requires an exact known objective or explicit quest removal.
    if not completeLog and not review and not (direct and next(direct)) then return end
    local reviewOnly=id(review)
    if reviewOnly then quest=review end
    if not id(quest) then return end
    local done=call(C_QuestLog.IsQuestFlaggedCompleted,quest)
    local isOn=call(C_QuestLog.IsOnQuest,quest)
    local repeatable=call(C_QuestLog.IsRepeatableQuest,quest)
    local replayable=call(C_QuestLog.IsQuestReplayable,quest)
    if not clean(done) or (reviewOnly and done~=false or not reviewOnly and done~=true)
        or not clean(isOn) or isOn~=false or not clean(repeatable)
        or repeatable~=false and not (reviewOnly and repeatable==nil)
        or not clean(replayable) or replayable==true then return end
    local reported,_,_,_,_,class=call(C_Item.GetItemInfoInstant,item)
    local questClass=Enum and Enum.ItemClass and Enum.ItemClass.Questitem or 12
    if not id(reported) or reported~=item or not clean(class) or class~=questClass then return end
    -- Native data can settle or the bag position can change across these
    -- reads. Rebind the same item and its inactive status before showing
    -- any discard-related marker or hint; never transfer it to a new slot.
    local current=call(C_Container.GetContainerItemID,bag,slot)
    if not id(current) or current~=item or not inactiveBagQuestInfo(bag,slot) then return end
    current=call(C_Container.GetContainerItemID,bag,slot)
    if not id(current) or current~=item or not enabled() or not scanned
        or not rawequal(scanOwner,AT.char) or active[item] then return end
    return quest,item,reviewOnly and "review" or "turned-in"
end
-- Verified item relationship only. Do not feed this into the trash classifier:
-- a provided quest item is not evidence that every later use is known.
local verifiedQuestRefs={
    [5505]={[1023]="Raene's Cleansing"},
    -- Independently checked factual item requirements; see README.
    [723]={[22]="Goretusk Liver Pie"},
    [730]={[38]="Westfall Stew"},
}
local bagQuestLinks
local questItemBackdrops=setmetatable({},{__mode="k"})
local function showQuestItemBackdrop(tip)
    local texture=questItemBackdrops[tip]
    if not texture and type(tip.CreateTexture)=="function" and type(tip.HookScript)=="function" then
        local function hide()
            if texture then texture:Hide() end
        end
        local clears=pcall(tip.HookScript,tip,"OnTooltipCleared",hide)
        local closes=pcall(tip.HookScript,tip,"OnHide",hide)
        if clears and closes then
            texture=tip:CreateTexture(nil,"BACKGROUND",nil,-7)
            texture:SetPoint("TOPLEFT",tip,"TOPLEFT",3,-3)
            texture:SetPoint("BOTTOMRIGHT",tip,"BOTTOMRIGHT",-3,3)
            texture:SetColorTexture(.035,.027,.022,.98)
            questItemBackdrops[tip]=texture
        end
    end
    if texture then texture:Show() end
end

local function hint(tip,bag,slot)
    if not tip or not tip.AddLine or not AT.db or AT.db.enabled==false or not C_Container
        or not isa(bag,"number") or bag<0 or bag>(NUM_BAG_SLOTS or 4) or bag%1~=0 or not id(slot) then return end
    local added=false
    local function append(...)
        tip:AddLine(...)
        added=true
    end
    local quest,item,category=AT.GetLeftoverQuestBagHint(bag,slot)
    if call(AT.IsCompletedWritItem,item)==true then quest,category=nil,nil end
    if category=="review" then
        append("Nexus Quest: review before discarding",1,.74,.32)
        append("Its quest is no longer in your log and was not turned in. Keep this item if you plan to take that quest again.",.9,.89,.86,true)
    elseif quest then
        append("Nexus Quest: leftover quest item",1,.74,.32)
        append("Its recorded quest was turned in; no current quest in the checked log uses it. A future quest may still need it.",.9,.89,.86,true)
    end
    if bagQuestLinks then
        local selected,refs,item=bagQuestLinks(bag,slot)
        if refs and next(refs) then
            append("Nexus Quest Tools: quest links",.40,.91,.83)
            local order={}
            for qid in pairs(refs) do order[#order+1]=qid end
            table.sort(order)
            for _,qid in ipairs(order) do
                local on=call(C_QuestLog.IsOnQuest,qid)
                local done=call(C_QuestLog.IsQuestFlaggedCompleted,qid)
                local status
                if not clean(on) then status="Status not available"
                elseif on==true then status="In your quest log"
                elseif on~=false or not clean(done) then status="Status not available"
                elseif done==true then status="Turned in"
                elseif done==false then status="Not in your quest log"
                else status="Status not available" end
                local title=call(C_QuestLog.GetTitleForQuestID,qid)
                if not isa(title,"string") or title=="" then
                    local english=call(GetLocale)
                    local knownTitle=item==3248 and qid==252 and (english=="enUS" or english=="enGB") and "Translation to Ello"
                    title=verifiedQuestRefs[item] and verifiedQuestRefs[item][qid] or knownTitle or ("Quest #"..qid)
                end
                local origins=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
                local role=origins and origins[qid]
                local relation=role==1 and "Reward from " or role==2 and "Provided by " or ""
                append(relation..title.." (#"..qid.."): "..status,.88,.92,.93,true)
            end
            if selected and AT.SearchRankQuestItem then append("Shift-right-click to find linked quests in Nexus Quest.",.67,.85,.83,true) end
        elseif item then
            local info=call(C_Container.GetContainerItemQuestInfo,bag,slot)
            if field(info,"isQuestItem")==true then
                append("Nexus Quest Tools: quest link not verified",.68,.76,.78,true)
            end
        end
    end
    -- The native bag tooltip was laid out before the secure post-hook
    -- ran. Show again after adding lines so Blizzard resizes the actual
    -- tooltip and its backdrop, not a separate overlay label.
    if added then
        showQuestItemBackdrop(tip)
        if tip.Show then tip:Show() end
    end
end
local function unlocked()
    local v=call(InCombatLockdown)
    return isa(v,"boolean") and v==false
end
local function positivelyVisible(frame)
    local v=call(frame and frame.IsVisible,frame)
    return isa(v,"boolean") and v==true
end
local function sized(v)
    return isa(v,"number") and v>0 and v<=512
end
local function paint(button)
    if not button then return end
    local mark=painted[button]
    if not enabled() or not visibleButtons[button] or not positivelyVisible(button) then
        if mark then mark:Hide() end;return
    end
    local forbidden=call(button.IsForbidden,button)
    if not isa(forbidden,"boolean") or forbidden then if mark then mark:Hide() end;return end
    local bag,slot=call(button.GetBagID,button),call(button.GetID,button)
    local quest,item,category=AT.GetLeftoverQuestBagHint(bag,slot)
    if not quest or category~="turned-in" then if mark then mark:Hide() end;return end
    local writ=call(AT.IsCompletedWritItem,item)
    if not clean(writ) or writ==true then if mark then mark:Hide() end;return end
    local name=call(button.GetName,button)
    local icon=button.icon or button.Icon or (isa(name,"string") and _G[name.."IconTexture"])
    if not clean(icon) then if mark then mark:Hide() end;return end
    local parent=icon and call(icon.GetParent,icon)
    local host=icon and clean(parent) and rawequal(parent,button) and icon or button
    local w,h=call(host.GetWidth,host),call(host.GetHeight,host)
    if not sized(w) or not sized(h) then if mark then mark:Hide() end;return end
    local size=math.min(w,h)*.30
    if not mark then
        if not button.CreateTexture or not unlocked() then return end
        mark=button:CreateTexture(nil,"OVERLAY",nil,7)
        mark:SetTexture("Interface/AddOns/NQT/LeftoverTrash.tga")
        if mark.SetVertexColor then mark:SetVertexColor(1,.15,.15) end
        painted[button]=mark
    end
    local prior=badgeLayout[button]
    if not prior or prior.host~=host or prior.size~=size then
        -- Do not reanchor an owned marker to a recycled/protected bag
        -- button while the native combat lockdown state is not readable.
        if not unlocked() then mark:Hide();return end
        mark:ClearAllPoints();mark:SetPoint("CENTER",host,"CENTER",0,0);mark:SetSize(size,size)
        badgeLayout[button]={host=host,size=size}
    end
    -- Resize in place without re-reading the whole log or adding hitboxes.
    for _,region in ipairs({button,host}) do
        if not layoutHooks[region] and unlocked() then
            local callback=function() paint(button) end
            local hooked=type(region.HookScript)=="function" and pcall(region.HookScript,region,"OnSizeChanged",callback)
            -- Texture regions need not expose frame scripts. Track their
            -- own native size setters with secure post-hooks instead.
            if not hooked and region~=button and type(hooksecurefunc)=="function" then
                for _,method in ipairs({"SetSize","SetWidth","SetHeight"}) do
                    if type(region[method])=="function" and pcall(hooksecurefunc,region,method,callback) then hooked=true end
                end
            end
            if hooked then layoutHooks[region]=true end
        end
    end
    mark:Show()
end
local function refreshButtons()
    visibleButtons=setmetatable({},{__mode="k"})
    if enabled() then
        local function visit(button)
            if not button or visibleButtons[button] or not positivelyVisible(button) then return end
            visibleButtons[button]=true;paint(button)
        end
        local function each(frame)
            if not frame or not positivelyVisible(frame) then return end
            if type(frame.EnumerateValidItems)=="function" then
                pcall(function() for _,item in frame:EnumerateValidItems() do visit(item) end end)
            end
            local name=call(frame.GetName,frame)
            if isa(name,"string") then for i=1,160 do
                local item=_G[name.."Item"..i]
                if item then visit(item) end
            end end
        end
        eachCustomBagButton(visit)
        each(_G.ContainerFrameCombinedBags)
        for i=1,(NUM_CONTAINER_FRAMES or 13) do each(_G["ContainerFrame"..i]) end
        -- The existing public adapter admits only visible live backpack
        -- pools, not cached alts, banks or dummy buttons.
        if AT.VisitBaganatorBagButtons then AT.VisitBaganatorBagButtons(visit) end
    end
    for button,mark in pairs(painted) do if not visibleButtons[button] then mark:Hide() end end
end
-- Writ toggle may change only which visual cue owns an item. Reuse
-- the existing owner-validated census; never scan the log for a setting repaint.
function AT.RefreshQuestLeftoverBadges()
    refreshButtons()
end
local hookedTooltips=setmetatable({},{__mode="k"})
local hookedFrames=setmetatable({},{__mode="k"})
local methodHooks=setmetatable({},{__mode="k"})
-- Hook a late native or adapter method when the actual function appears
-- or changes, independently of the frame's show/hide scripts. Ignore
-- superseded post-hooks if an addon wraps the previously hooked method.
local function hookCurrent(host,method,callback)
    if not clean(host) or not host or not unlocked() or type(hooksecurefunc)~="function" then return end
    local function readMethod()
        local fn=call(function() return host[method] end)
        if isa(fn,"function") then return fn end
    end
    local fn=readMethod()
    if not fn then return end
    local methods=methodHooks[host]
    if not methods then methods={};methodHooks[host]=methods end
    local prior=methods[method]
    if prior and rawequal(prior.method,fn) then return true end
    local token={}
    local function after(...)
        local current=methods[method]
        if current and current.token==token and current.method and rawequal(readMethod(),current.method) then callback(...) end
    end
    if pcall(hooksecurefunc,host,method,after) then
        methods[method]={token=token,method=readMethod()}
        return true
    end
end
local function hookBagFrame(frame)
    if not frame or not unlocked() then return end
    hookCurrent(frame,"UpdateItems",refreshButtons)
    if not hookedFrames[frame] and type(frame.HookScript)=="function"
        and pcall(frame.HookScript,frame,"OnShow",refreshButtons) then hookedFrames[frame]=true end
end
local hookedLayouts=setmetatable({},{__mode="k"})
local function hookLayout(host,method)
    if not host or not unlocked() then return end
    hookCurrent(host,method,refreshButtons)
    if type(host.HookScript)=="function" then
        local events=hookedLayouts[host]
        if not events then events={};hookedLayouts[host]=events end
        for _,event in ipairs({"OnHide","OnShow"}) do
            if not events[event] and pcall(host.HookScript,host,event,refreshButtons) then events[event]=true end
        end
    end
end
local function installHooks()
    if not AT.db or AT.db.enabled==false then return end
    local tip=GameTooltip
    if hooksecurefunc and tip and type(tip.SetBagItem)=="function" and not hookedTooltips[tip] then
        hookedTooltips[tip]=pcall(hooksecurefunc,tip,"SetBagItem",hint)
    end
    if not enabled() then return end
    hookBagFrame(_G.ContainerFrameCombinedBags)
    for i=1,(NUM_CONTAINER_FRAMES or 13) do hookBagFrame(_G["ContainerFrame"..i]) end
    if AT.VisitBaganatorBackpacks then
        AT.VisitBaganatorBackpacks(function(frame)hookLayout(frame,"OnFinished")end)
    end
    local q=_G.EnhanceQoL
    local bags=q and q.Bags
    hookLayout(bags and bags.Core,"AssignStableButtonsToLayout")
    local mixin=ContainerFrameItemButtonMixin
    if mixin then
        hookCurrent(mixin,"Update",function(button)
            if rawequal(mixin,ContainerFrameItemButtonMixin) then paint(button) end
        end)
    end
end
local observer,eventMode,scheduled,settlement
local generation=0
local badgeEvents={"QUEST_LOG_UPDATE","QUEST_ACCEPTED","QUEST_REMOVED","QUEST_TURNED_IN","BAG_UPDATE_DELAYED"}
local tooltipEvents={"BAG_OPEN","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","ADDON_LOADED"}
local function observe()
    if not observer then return end
    local mode=enabled() and "marks" or AT.db and AT.db.enabled~=false and "links" or "off"
    if mode==eventMode then return end
    eventMode=mode
    scheduled,settlement=nil,nil
    generation=generation+1
    for _,event in ipairs(badgeEvents) do
        pcall(mode=="marks" and observer.RegisterEvent or observer.UnregisterEvent,observer,event)
    end
    for _,event in ipairs(tooltipEvents) do
        pcall(mode~="off" and observer.RegisterEvent or observer.UnregisterEvent,observer,event)
    end
end
function AT.RefreshQuestLeftovers()
    observe()
    scan();installHooks();refreshButtons()
end
function AT.GetQuestBagMarkStatus()
    local shown=0
    for button,mark in pairs(painted) do
        if call(button.IsVisible,button)==true and call(mark.IsShown,mark)==true then shown=shown+1 end
    end
    local covered=completeLog and "quest-log coverage verified" or "quest-log coverage not verified"
    return "Bag marks: "..(enabled() and "enabled" or "disabled").."; "..covered.."; "..shown.." visible badges."
end
local function queueBadgeRefresh(settle)
    local function get() if settle then return settlement end;return scheduled end
    local function set(ticket) if settle then settlement=ticket else scheduled=ticket end end
    if get() then return end
    local stamp=generation
    local function arm(fn,needsCancel)
        if type(fn)~="function" then return false end
        local ticket,arming={},true
        set(ticket)
        local ok,result=pcall(fn,settle and .3 or 0,function()
            if get()~=ticket then return end
            set(nil)
            if not arming and generation==stamp and enabled() then AT.RefreshQuestLeftovers() end
        end)
        arming=false
        if get()~=ticket then return true end
        if ok and clean(result) and result~=false then
            if not needsCancel then return true end
            local valid,canCancel=pcall(function()return result and type(result.Cancel)=="function" end)
            if valid and canCancel then return true end
        end
        set(nil)
        return false
    end
    if C_Timer then
        if not arm(C_Timer.After,false) then arm(C_Timer.NewTimer,true) end
    elseif not settle and generation==stamp and enabled() then AT.RefreshQuestLeftovers() end
end
function AT.InitQuestLeftovers()
    if observer then return end
    if type(SlashCmdList)=="table" then
        SLASH_NEXUSQUESTBAGDIAGNOSTICS1="/nqtbag"
        SlashCmdList.NEXUSQUESTBAGDIAGNOSTICS=function()
            AT.RefreshQuestLeftovers()
            if AT.Say then AT.Say(AT.GetQuestBagMarkStatus()) end
        end
    end
    observer=CreateFrame("Frame")
    observer:SetScript("OnEvent",function(_,event,qid,isReplay)
        if eventMode=="off" or not AT.db or AT.db.enabled==false then return end
        if not enabled() then
            -- Quest links in bag tooltips are independent of badge checks.
            -- Discover a late tooltip without running a census or painting.
            if event=="BAG_OPEN" or event=="PLAYER_REGEN_ENABLED"
                or event=="PLAYER_ENTERING_WORLD" or event=="ADDON_LOADED" then installHooks() end
            return
        end
        if event=="QUEST_TURNED_IN" then remember(qid)
        elseif event=="QUEST_REMOVED" and clean(isReplay) and (isReplay==nil or isReplay==false) then remember(qid,true) end
        for _,mark in pairs(painted) do mark:Hide() end
        completeLog,scanned=false,false
        queueBadgeRefresh(false)
        -- A turn-in/removal can arrive after a generic zero-delay scan
        -- is already queued, while native bag metadata still says active.
        -- Coalesce a separate bounded settlement regardless of that scan.
        if event=="QUEST_REMOVED" or event=="QUEST_TURNED_IN" then queueBadgeRefresh(true) end
    end)
    AT.RefreshQuestLeftovers()
end

-- Shift-right-click quest links through the bag input shield.
do
local _,AT=...
local function clean(v) return not issecretvalue or not issecretvalue(v) end
local function kind(v,t) return clean(v) and type(v)==t end
local function id(v) return kind(v,"number") and v>0 and v%1==0 end
local function field(t,k)
    if not kind(t,"table") then return end
    local v=t[k]
    if clean(v) then return v end
end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok and clean(a) then return a,clean(b) and b or nil end
end

-- Use localized live item/objective labels only when the objective has no
-- explicit ID or item link. These hints never feed the discard classifier.
local function matchesNativeLabel(itemName,qid)
    if not kind(itemName,"string") or itemName=="" then return end
    local objectives=call(C_QuestLog.GetQuestObjectives,qid)
    if not kind(objectives,"table") then return end
    for _,obj in pairs(objectives) do
        local label=field(obj,"text")
        if field(obj,"type")=="item" and not id(field(obj,"itemID"))
            and kind(label,"string") and not label:find("|Hitem:",1,true) then
            label=label:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            label=label:gsub("^%s*%d+%s*/%s*%d+%s+","")
                :gsub("%s*[:(]?%s+%d+%s*/%s*%d+%)?%s*$","")
                :gsub("^%s+",""):gsub("%s+$","")
            if label==itemName then return true end
        end
    end
end


local function associatedQuest(bag,slot)
    if not C_Container or not C_QuestLog or not kind(bag,"number") or bag%1~=0 or bag<0
        or bag>(NUM_BAG_SLOTS or 4) or not id(slot) then return end
    local item=call(C_Container.GetContainerItemID,bag,slot)
    if not id(item) then return end
    local matched,seen=nil,{}
    local refs,heldRefs={},{}
    local info=call(C_Container.GetContainerItemQuestInfo,bag,slot)
    local questItem=field(info,"isQuestItem")==true
    local itemName=questItem and call(C_Item and C_Item.GetItemNameByID,item)
    local textMatches={}
    local function register(qid)
        refs[qid]=true
        heldRefs[qid]=true
        matched=qid
    end
    local function inspect(qid,index)
        if not id(qid) or seen[qid] or call(C_QuestLog.IsOnQuest,qid)~=true then return end
        seen[qid]=true
        if not id(index) then index=call(C_QuestLog.GetLogIndexForQuestID,qid) end
        if id(index) and field(call(C_QuestLog.GetInfo,index),"questID")==qid then
            local link=call(GetQuestLogSpecialItemInfo,index)
            if kind(link,"string") and tonumber(link:match("|Hitem:(%d+)"))==item then register(qid) end
        end
        local native={}
        nativeObjectiveIDs(qid,native)
        if native[item] then register(qid)
        elseif matchesNativeLabel(itemName,qid) then textMatches[qid]=true end
    end
    local shown,total=call(C_QuestLog.GetNumQuestLogEntries)
    if not kind(shown,"number") or shown<0 or shown>1000 then shown=0 end
    for i=1,shown do
        local row=call(C_QuestLog.GetInfo,i)
        if field(row,"isHeader")==false and field(row,"isHidden")~=true then inspect(field(row,"questID"),i) end
    end
    -- A bag quest ID alone can be an item that starts a quest. Require both
    -- native active-item evidence and a quest actually in the player log.
    local linked=field(info,"questID")
    if questItem and field(info,"isActive")==true and id(linked)
        and call(C_QuestLog.IsOnQuest,linked)==true then register(linked) end
    local inspected=0
    for _ in pairs(seen) do inspected=inspected+1 end
    if kind(total,"number") and total==inspected and not matched then
        local nameOnly=next(textMatches)
        if nameOnly and not next(textMatches,nameOnly) then register(nameOnly) end
    end
    -- Exact backlinks also let us inspect held quests beneath collapsed headings.
    -- A backlink alone (especially a starter/reward) never authorizes opening.
    -- Standalone typed objectives are positive backlinks, including quests
    -- under collapsed headers. They do not authorize any discard marker.
    for qid in pairs(AT.GetForeverObjectiveQuests and AT.GetForeverObjectiveQuests(item) or {}) do
        refs[qid]=true
        if call(C_QuestLog.IsOnQuest,qid)==true then register(qid) end
    end
    -- Native-only endgame details are positive backlinks for confirmed held
    -- quests. Keep them out of the discard index and never let a cold-cache
    -- reference replace a complete, conflicting set of native objectives.
    local nativeFacts=AT.NQTDB and AT.NQTDB.NativeQuestItemFacts
    for qid,row in pairs(nativeFacts or {}) do
        local on=call(C_QuestLog.IsOnQuest,qid)
        if isa(on,"boolean") and on then
            for i=3,#row do
                if row[i][1]==item then
                    local live=call(C_QuestLog.GetQuestObjectives,qid)
                    local native={}
                    if not isa(live,"table") or not next(live)
                        or not nativeObjectiveIDs(qid,native) or native[item] then
                        register(qid)
                    end
                    break
                end
            end
        end
    end
    for qid in pairs(verifiedQuestRefs[item] or {}) do
        refs[qid]=true
        if call(C_QuestLog.IsOnQuest,qid)==true then register(qid) end
    end
    local origins=AT.ForeverQuestItemOrigins and AT.ForeverQuestItemOrigins[item]
    if questItem and kind(origins,"table") then
        for qid in pairs(origins) do
            refs[qid]=true
            if call(C_QuestLog.IsOnQuest,qid)==true then register(qid) end
        end
    end
    local firstHeld=next(heldRefs)
    if firstHeld and next(heldRefs,firstHeld) then return heldRefs,refs,item end
    return matched,refs,item
end

bagQuestLinks=associatedQuest
-- This only owns the interactive Nexus Quest shortcut. Reading tooltip
-- links and painting leftover-item marks are independent features.
function AT.IsBagQuestLinkEnabled()
    return AT.db and AT.db.enabled~=false and AT.db.questHUDEnabled==true
        and type(AT.SearchRankQuestItem)=="function"
end
function AT.IsBagQuestLinkGesture(mouse,down)
    return mouse=="RightButton" and down~=true and AT.IsBagQuestLinkEnabled()
        and call(IsShiftKeyDown)==true and call(IsControlKeyDown)==false and call(IsAltKeyDown)==false
        and call(InCombatLockdown)==false
        and call(CursorHasItem)==false and call(SpellIsTargeting)==false
end
function AT.CanOpenBagQuestLink(bag,slot)
    if not AT.IsBagQuestLinkEnabled() then return false end
    local quest,refs=associatedQuest(bag,slot)
    return quest~=nil or (refs and next(refs)~=nil)
end
function AT.OpenBagQuestLink(button,mouse,down)
    if not AT.IsBagQuestLinkGesture(mouse,down) then return end
    local bag,slot=call(button.GetBagID,button),call(button.GetID,button)
    local quest,refs,item=associatedQuest(bag,slot)
    if quest then
        AT.SearchRankQuestItem(quest,call(C_Item and C_Item.GetItemNameByID,item))
        return true
    elseif refs and next(refs) then
        if AT.Say then AT.Say("No linked quest is in your log. Hover the item to see the known quest links.") end
        return true
    end
end
end
