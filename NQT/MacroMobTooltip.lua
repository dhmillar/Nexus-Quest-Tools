local _, AT = ...

local function readable(value)
    return not (issecretvalue and issecretvalue(value))
end

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if not ok then return end
    if not readable(a) then a = nil end
    if not readable(b) then b = nil end
    return a, b
end

local function plain(value)
    if readable(value) and type(value) == "string" and #value > 0 and #value <= 160
        and not value:find("[%c|]") and value:find("%S") then return value end
end

local function whole(value)
    if readable(value) and type(value) == "number" and value > 0 and value < 10000
        and value % 1 == 0 then return value end
end

local classificationText = {
    normal="Normal", elite="Elite", rare="Rare", rareelite="Rare elite",
    worldboss="Boss", boss="Boss", trivial="Trivial",
}

local function makeLines()
    local name = plain(read(AT.GetTargetName))
    if not name then return "Saved target: Not set", {} end
    local partial = read(AT.IsPartialTarget) == true
    local summary = "Saved target: " .. name .. (partial and " (partial match)" or "")
    local details = {}
    -- A partial name is a search query, not a verified creature identity.
    if partial then return summary, details end
    local profile = read(AT.GetQuestMobProfile, name)
    if type(profile) ~= "table" then return summary, details end
    local minLevel, maxLevel = whole(profile.minLevel), whole(profile.maxLevel)
    local kind = plain(profile.classification)
    kind = kind and classificationText[kind:lower()]
    if minLevel and maxLevel and maxLevel < minLevel then minLevel, maxLevel = nil, nil end
    local level
    if minLevel and maxLevel and minLevel ~= maxLevel then
        level = ("Observed level: %d–%d"):format(minLevel, maxLevel)
    elseif minLevel or maxLevel then
        level = ("Observed level: %d"):format(minLevel or maxLevel)
    end
    if level and kind then level = level .. "  ·  " .. kind end
    if level or kind then details[#details + 1] = level or ("Type: " .. kind) end
    local family = plain(profile.family)
    if family then details[#details + 1] = "Family: " .. family end
    local drops, seen = {}, {}
    if readable(profile.drops) and type(profile.drops) == "table" then
        for i = 1, math.min(16, #profile.drops) do
            local entry = profile.drops[i]
            if readable(entry) and type(entry) == "table" then entry = entry.name end
            local label = plain(entry)
            if label and not seen[label] then
                seen[label] = true
                drops[#drops + 1] = label
                if #drops == 4 then break end
            end
        end
    end
    if #drops > 0 then details[#details + 1] = "Known drops: " .. table.concat(drops, ", ") end
    return summary, details
end

local function alreadyHas(tooltip, summary, count)
    local tooltipName = plain(read(tooltip.GetName, tooltip))
    if not tooltipName then return false end
    -- Blizzard may refresh a tooltip in place. Check the rendered label, not
    -- only the last slot, because the same slot can be rebuilt after a page swap.
    for i = 1, count do
        local line = _G[tooltipName .. "TextLeft" .. i]
        if line and read(line.GetText, line) == summary then return true end
    end
    return false
end

local function onSetAction(tooltip, slot)
    if tooltip ~= GameTooltip or not whole(slot) then return end
    local actionType, macroID = read(GetActionInfo, slot)
    if actionType ~= "macro" or not whole(macroID)
        or read(AT.IsOwnTargetMacro, macroID) ~= true then return end
    local count = whole(read(tooltip.NumLines, tooltip))
    -- If stock has declined to build a tooltip, do not start one ourselves.
    if not count or type(tooltip.AddLine) ~= "function" then return end
    local summary, details = makeLines()
    if alreadyHas(tooltip, summary, count) then return end
    tooltip:AddLine(summary, 1, .82, .38, true)
    for _, line in ipairs(details) do tooltip:AddLine(line, .83, .90, .96, true) end
    if read(tooltip.IsShown, tooltip) == true and type(tooltip.Show) == "function" then
        tooltip:Show()
    end
end

local installed
local function install()
    if installed then return true end
    if not GameTooltip or type(GameTooltip.SetAction) ~= "function"
        or type(hooksecurefunc) ~= "function" then return false end
    -- No click, secure attribute, target, action slot, or native tooltip is
    -- replaced. This reads the slot only after Blizzard builds its tooltip.
    installed = pcall(hooksecurefunc, GameTooltip, "SetAction", onSetAction)
    return installed
end

if not install() and type(CreateFrame) == "function" then
    local listener = CreateFrame("Frame")
    listener:RegisterEvent("PLAYER_LOGIN")
    listener:SetScript("OnEvent", function(self)
        install()
        self:UnregisterEvent("PLAYER_LOGIN")
    end)
end

-- Outdoor objective context, exact native quest/objective/creature IDs only.
-- Safe sidecar marker: never recolor or hook Blizzard's protected nameplate,
-- install a click, select a unit, activate a macro or alter the objective.
do
    local active,frame,hooked,indexedMap
    local byNPC,lootByNPC,lootReceiptByNPC,plates,units={},{},{},setmetatable({}, {__mode="k"}),{}
    local contactsByNPC,listedByNPC={},{}
    local indexedLootMode,lastGroupMode,lastReceiptPreference
    local watchedTooltip
    local queued,zoneGeneration,settling=false,0,false
    local pendingChart,lastChart,lastChartTime
    local function npc(unit)
        if not unit or read(UnitIsPlayer,unit)==true or read(UnitCanAttack,"player",unit)~=true then return end
        local guid=plain(read(UnitGUID,unit))
        return guid and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")),guid
    end
    local function playerMap()
        return C_Map and read(C_Map.GetBestMapForUnit,"player")
    end
    local function caption(o,r,have,display)
        local text=plain(display or o.text)
        if not text then return end
        if not text:match("%d+%s*/%s*%d+") and type(have)=="number" then
            text=text..": "..have.."/"..r[4]
        end
        if r[9] then text=text.."  ·  "..r[9] end
        return text
    end
    local function lootMode()
        local grouped=read(IsInGroup)
        if type(grouped)=="boolean" then return grouped and 1 or 0 end
    end
    local function addLine(to,id,line)
        if not line then return end
        local data=to[id]
        if not data then data={};to[id]=data end
        for _,prior in ipairs(data) do if prior==line then return end end
        data[#data+1]=line
    end
    local function receiptPreference()
        return AT.db and AT.db.rankQuestDropRates~=false
    end
    local function index()
        byNPC,lootByNPC,lootReceiptByNPC,contactsByNPC,listedByNPC,indexedLootMode={},{},{},{},{},nil
        local map=playerMap()
        if pendingChart then
            -- A chart notification can precede the player location data.
            -- Never restore the departed chart on a delayed/stale read.
            if map~=pendingChart then indexedMap=nil;return end
            pendingChart=nil
        end
        indexedMap=map
        if not active or not C_QuestLog then return end
        local hostileMap=read(AT.IsExactOutdoorQuestMobMap,map)
        local contacts=AT.VerifiedWorldQuestContacts
        local contactMap=contacts and AT.IsWorldQuestContactMap(map) and read(IsInInstance)==false
        local listedMap=read(AT.IsRankQuestListedOutdoorChart,map)==true and read(IsInInstance)==false
        if not hostileMap and not contactMap and not listedMap then return end
        local Q=C_QuestLog
        local n=read(Q.GetNumQuestLogEntries)
        if type(n)~="number" or n<1 or n>500 then return end
        local catalog,native,corpse=AT.ExactOutdoorQuestMobs,AT.VerifiedNativeWorldKills,AT.VerifiedNativeWorldLoot
        local mode=lootMode()
        lastGroupMode=mode
        for i=1,n do
            local q=read(Q.GetInfo,i)
            local id=type(q)=="table" and readable(q.questID) and q.questID
            local signed=native and native[id] and native[id][5]~=nil
            local contact=contactMap and contacts[id]
            local listed=listedMap and read(AT.GetRankQuestWorldListedSource,id)==true
            local hostile=hostileMap and (catalog and catalog[id] or native and native[id] or corpse and corpse[id])
            if type(id)=="number" and (hostile or contact or listed) and readable(q.isHeader)
                and not q.isHeader and readable(q.isComplete) and q.isComplete~=true and q.isComplete~=1
                and (not signed or readable(q.isHidden) and q.isHidden==false)
                then
                local held=read(Q.IsOnQuest,id)
                local failed=read(Q.IsFailed,id)
                local disabled=read(Q.IsQuestDisabledForSession,id)
                local contactHeld=contact and held==true and failed==false and disabled==false
                local hostileHeld=hostile and (not Q.IsOnQuest or held==true) and failed~=true and disabled~=true
                local listedHeld=listed and held==true and failed==false and disabled==false
                    and readable(q.isHidden) and q.isHidden==false
                local ready=(hostileHeld or contactHeld or listedHeld) and read(Q.ReadyForTurnIn,id)
                local complete=(hostileHeld or contactHeld or listedHeld) and read(Q.IsComplete,id)
                if (hostileHeld or contactHeld or listedHeld) and ready~=true and ready~=1 and complete~=true and complete~=1 then
                    local list=read(Q.GetQuestObjectives,id)
                    if type(list)=="table" then
                        if listedHeld and ready==false and read(Q.IsQuestFlaggedCompleted,id)==false then
                            local multi=AT.GetRankQuestWorldListedMulti(id,list,map)
                            local resolve=multi and AT.GetRankQuestWorldListedMultiActors or AT.GetRankQuestWorldListedActors
                            for j=1,multi or 1 do
                                local names,ids,item,have,need=resolve(id,list[j],list,map)
                                local title,label=plain(q.title),plain(item)
                                if title and label then
                                    local line=("Listed quest source: %s · %s: %d/%d"):format(title,label,have,need)
                                    for _,name in ipairs(names) do
                                        local actor=ids[name]
                                        local entry=listedByNPC[actor]
                                        if not entry then entry={name=name};listedByNPC[actor]=entry end
                                        if entry.name==name then addLine(entry,"lines",line) end
                                    end
                                end
                            end
                        end
                        if contactHeld and readable(q.isHidden) and q.isHidden==false
                            and read(Q.IsQuestFlaggedCompleted,id)==false then
                            local rows=AT.GetVerifiedWorldQuestContacts(id,map,plain(q.title),list)
                            for _,r in ipairs(rows or {}) do
                                local e=contactsByNPC[r[3]]
                                if not e then e={name=r[7],lines={}};contactsByNPC[r[3]]=e end
                                if e.name==r[7] then
                                    local line="Quest contact: "..r[6].."  ·  "..q.title
                                    e.lines[#e.lines+1]=line
                                end
                            end
                        end
                        for j=1,hostileHeld and math.min(#list,32) or 0 do
                            local o=list[j]
                            if readable(o) and type(o)=="table" then
                                -- Keep all returns here; read() is intentionally a
                                -- two-value protected reader for native APIs.
                                local rows,_,build,have
                                if catalog and catalog[id] then rows,_,build,have=AT.GetExactOutdoorQuestMobRows(id,o,o.text,map)
                                elseif plain(o.text) and native and native[id] then rows,_,build,have=AT.GetVerifiedNativeWorldKillRows(id,o,o.text,map,plain(q.title)) end
                                for _,r in ipairs(rows or {}) do
                                    local objective=caption(o,r,have)
                                    local title=plain(q.title)
                                    local line=objective and (title and (title..": "..objective) or objective)
                                    if line then
                                        for actor,first in pairs(r[7]) do
                                            if build>=first then
                                                addLine(byNPC,actor,line)
                                            end
                                        end
                                    end
                                end
                                if corpse and corpse[id] and mode~=nil then
                                    local title=plain(q.title)
                                    local sources,side,observed,got,need,display,receiptItem,receipts=AT.GetVerifiedNativeWorldLootRows(id,o,o.text,map,title,mode)
                                    if sources then
                                        local text=caption(o,{[4]=need},got,display)
                                        if text then
                                            local line=title..": "..text.."  ·  Observed quest loot ("..
                                                (mode==0 and "solo" or "group")..", Forever "..observed..")"
                                            for actor,mask in pairs(sources) do
                                                if mask==side or mask==3 then
                                                    addLine(lootByNPC,actor,line)
                                                    addLine(lootReceiptByNPC,actor,line)
                                                    local receipt=receipts and receipts[actor]
                                                    local item=receipt and plain(receiptItem)
                                                    local slots,opened=item and whole(receipt[1]),item and whole(receipt[2])
                                                    if slots and opened then
                                                        local note=("Recorded loot sample: %s · %d item slot%s / %d opened %s loot%s (not per kill)."):format(
                                                            item,slots,slots==1 and "" or "s",opened,mode==0 and "solo" or "party",opened==1 and "" or "s")
                                                        addLine(lootReceiptByNPC,actor,note)
                                                    end
                                                    indexedLootMode=mode
                                                end
                                            end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    local function paint(plate,unit,validMap)
        if not plate or not readable(plate) then return end
        local mark=plates[plate]
        local id=active and validMap and (next(byNPC) or next(lootByNPC) or next(listedByNPC)) and npc(unit)
        local listed=id and listedByNPC[id]
        -- This uses the same exact current item evidence as the world hover,
        -- not a sample or probability. Require the actual hostile creature's
        -- readable identity; never color the stock nameplate or health bar.
        local exactListed=listed and read(UnitIsPlayer,unit)==false
            and plain(read(UnitName,unit))==listed.name
        local shouldShow=id and (byNPC[id]~=nil or
            lootByNPC[id]~=nil and indexedLootMode==lootMode() or exactListed)
        if shouldShow and not mark then
            local ok,badge=pcall(function()
                local hint=plate:CreateFontString(nil,"OVERLAY","GameFontNormal")
                hint:SetPoint("LEFT",plate,"RIGHT",3,0)
                hint:SetTextColor(1,.49,.10)
                hint:SetText("!")
                return hint
            end)
            if ok then mark=badge;plates[plate]=mark end
        end
        if mark then
            if shouldShow then read(mark.Show,mark) else read(mark.Hide,mark) end
        end
    end
    local function refreshPlates()
        units={}
        local all=C_NamePlate and read(C_NamePlate.GetNamePlates)
        local seen={}
        if type(all)=="table" then
            for _,p in ipairs(all) do
                if readable(p) and p then
                    local unit=plain(p.namePlateUnitToken) or plain(p.unitToken)
                    if not unit and readable(p.UnitFrame) and p.UnitFrame then unit=plain(p.UnitFrame.unit) end
                    if unit and active then units[unit]=p end
                    seen[p]=true
                    paint(p,unit,true)
                end
            end
        end
        -- A recycled/removed plate must not retain its previous task marker.
        for p in pairs(plates) do
            if not seen[p] then paint(p,nil,false) end
        end
    end
    local function appendRows(t,rows,count)
        for _,line in ipairs(rows) do
            if count==0 or not alreadyHas(t,line,count) then
                if line:sub(1,21)=="Recorded loot sample:" then t:AddLine(line,.83,.90,.96,true)
                else t:AddLine(line,1,.59,.22,true) end
            end
        end
    end
    local function tooltipRows(id)
        if not active or indexedMap~=playerMap() then return end
        local sources=receiptPreference() and lootReceiptByNPC[id] or lootByNPC[id]
        return byNPC[id],sources and indexedLootMode==lootMode() and sources or nil
    end
    local function nativeUnitInfo(t)
        local unitType=Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit
        if not unitType or type(t.RefreshDataNextUpdate)~="function"
            or read(t.IsTooltipType,t,unitType)~=true then return end
        local info=read(t.GetPrimaryTooltipInfo,t)
        if type(info)=="table" then return info end
    end
    local function sameLines(a,b)
        if a==b then return true end
        if not a or not b or #a~=#b then return false end
        for i=1,#a do if a[i]~=b[i] then return false end end
        return true
    end
    local function worldCursorOwner(t,info,unit,guid)
        local data=info.tooltipData
        -- Native GetUnit resolves a unit token from this GUID. Recheck it
        -- against the live unit; a recycled token is not a displayed actor.
        if plain(info.getterName)~="GetWorldCursor" or not readable(data) or type(data)~="table"
            or plain(data.guid)~=guid then return end
        local owner=read(t.GetOwner,t)
        if not owner then return end
        if owner==UIParent or owner==WorldFrame then return owner end
        local plate=C_NamePlate and read(C_NamePlate.GetNamePlateForUnit,unit)
        if plate and owner==plate then return owner end
    end
    local function listedIdentity(t,id,unit,guid,info)
        if not active or not id or indexedMap~=playerMap() or read(IsInInstance)~=false
            or read(UnitIsPlayer,unit)~=false then return end
        local entry=listedByNPC[id]
        if not entry or entry.name~=plain(read(UnitName,unit)) then return end
        info=info or nativeUnitInfo(t)
        local owner=info and worldCursorOwner(t,info,unit,guid)
        if owner then return entry.lines,info,owner end
    end
    local function contactIdentity(t,unit)
        if not unit or not next(contactsByNPC) or read(UnitIsPlayer,unit)~=false
            or read(UnitCanAttack,"player",unit)~=false or read(UnitCanAssist,"player",unit)~=true
            or read(UnitIsDeadOrGhost,unit)~=false then return end
        local guid=plain(read(UnitGUID,unit))
        local id=guid and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%da-fA-F]+$"))
        local entry=id and contactsByNPC[id]
        if not entry or entry.name~=plain(read(UnitName,unit)) then return end
        local info=nativeUnitInfo(t)
        local owner=info and worldCursorOwner(t,info,unit,guid)
        if owner then return id,guid,info,owner end
    end
    local function contactRows(id)
        if not active or indexedMap~=playerMap() or read(IsInInstance)~=false then return end
        local entry=contactsByNPC[id]
        return entry and entry.lines
    end
    local function tooltip(t)
        if not active or not watchedTooltip and not next(byNPC) and not next(lootByNPC)
            and not next(contactsByNPC) and not next(listedByNPC) then return end
        local _,unit=read(t.GetUnit,t)
        unit=plain(unit)
        local id,guid=npc(unit)
        local regular,sources,contact,info,owner,listed,listedOwner
        if id then
            regular,sources=tooltipRows(id)
            listed,info,listedOwner=listedIdentity(t,id,unit,guid)
        else
            id,guid,info,owner=contactIdentity(t,unit)
            if id then contact=contactRows(id) end
        end
        local last=watchedTooltip
        if not id and last and last.contactOwner and last.unit==unit and last.guid==plain(read(UnitGUID,unit)) then
            -- A native rebuild can occur just after a contact completes or
            -- is withdrawn. Keep watching that same tooltip for reopening.
            local current=nativeUnitInfo(t)
            if current==last.info and worldCursorOwner(t,current,unit,last.guid)==last.contactOwner then
                info,owner,guid=current,last.contactOwner,last.guid
            end
        end
        if not guid or type(t.AddLine)~="function" then watchedTooltip=nil;return end
        local sameUnit=last and last.unit==unit and last.guid==guid
        info=info or (regular or sources or sameUnit) and nativeUnitInfo(t)
        -- Observe only a real Unit tooltip to which we contributed, and
        -- remember its native identity through a finish -> needed transition.
        if info and (regular or sources or contact or listed or sameUnit and last.info==info) then
            if sameUnit and last.info==info and sameLines(last.regular,regular) and sameLines(last.sources,sources)
                and sameLines(last.contact,contact) and last.contactOwner==owner
                and sameLines(last.listed,listed) and last.listedOwner==listedOwner then
                last.pending=nil
            else watchedTooltip={info=info,unit=unit,guid=guid,regular=regular,sources=sources,contact=contact,contactOwner=owner,listed=listed,listedOwner=listedOwner} end
        else watchedTooltip=nil end
        if not regular and not sources and not contact and not listed then return end
        local count=whole(read(t.NumLines,t)) or 0
        if regular then appendRows(t,regular,count) end
        if sources then appendRows(t,sources,count) end
        if listed then appendRows(t,listed,count) end
        if contact then
            for _,line in ipairs(contact) do
                if count==0 or not alreadyHas(t,line,count) then t:AddLine(line,.39,.86,.81,true) end
            end
        end
    end
    local function refreshVisibleTooltip()
        local old,t=watchedTooltip,GameTooltip
        if not old and (not active or not next(byNPC) and not next(lootByNPC) and not next(contactsByNPC)
            and not next(listedByNPC)) then return end
        if not t or read(t.IsShown,t)~=true then watchedTooltip=nil;return end
        local info=nativeUnitInfo(t)
        if not info or old and (info~=old.info
                or old.firstOwner and read(t.GetOwner,t)~=old.firstOwner
                or old.contactOwner and read(t.GetOwner,t)~=old.contactOwner
                or old.listedOwner and read(t.GetOwner,t)~=old.listedOwner) then watchedTooltip=nil;return end
        local _,unit=read(t.GetUnit,t)
        unit=plain(unit)
        local id,guid=npc(unit)
        local regular,sources,contact,owner,listed,listedOwner
        if id then
            regular,sources=tooltipRows(id)
            local ignored
            listed,ignored,listedOwner=listedIdentity(t,id,unit,guid,info)
        else
            local _
            id,guid,_,owner=contactIdentity(t,unit)
            if id then contact=contactRows(id) end
        end
        if not guid and old and old.contactOwner and unit==old.unit and old.guid==plain(read(UnitGUID,unit))
            and worldCursorOwner(t,info,unit,old.guid)==old.contactOwner then guid=old.guid end
        if not guid or old and (unit~=old.unit or guid~=old.guid) then watchedTooltip=nil;return end
        if not old then
            -- The tooltip may have opened before this exact creature became
            -- needed. Only adopt a currently shown native Unit tooltip when
            -- the freshly indexed objective actually adds an eligible line.
            if not regular and not sources and not contact and not listed then return end
            owner=owner or listedOwner or worldCursorOwner(t,info,unit,guid)
            if not owner then return end
            old={info=info,unit=unit,guid=guid,firstOwner=owner,contactOwner=contact and owner}
            watchedTooltip=old
        elseif old.pending or sameLines(old.regular,regular) and sameLines(old.sources,sources) and sameLines(old.contact,contact)
            and sameLines(old.listed,listed) and old.listedOwner==listedOwner then
            return
        end
        -- Let Blizzard do its ordinary next-update rebuild. It keeps native
        -- content/owner selection and reruns the safe Unit tooltip post-call.
        -- No ClearLines, SetUnit, named region rewrite, or new ticking job.
        old.pending=true
        if not pcall(t.RefreshDataNextUpdate,t) and watchedTooltip==old then
            old.pending=nil
            if old.firstOwner then watchedTooltip=nil end
        end
    end
    local function rebuild()
        index();refreshPlates();refreshVisibleTooltip()
    end
    local function schedule()
        if queued or settling then return end
        if C_Timer and type(C_Timer.After)=="function" then
            queued=true
            C_Timer.After(0,function()
                queued=false
                if active and not settling then rebuild() end
            end)
        else rebuild() end
    end
    local function zoneChanged()
        zoneGeneration=zoneGeneration+1
        local generation=zoneGeneration
        local before=indexedMap
        settling=true
        -- Invalidate the old chart immediately, even when the client still
        -- returns it during the zone event. Re-read at bounded arrival points.
        byNPC,lootByNPC,lootReceiptByNPC,contactsByNPC,listedByNPC,indexedLootMode={},{},{},{},{},nil
        refreshPlates();refreshVisibleTooltip()
        if C_Timer and type(C_Timer.After)=="function" then
            for _,delay in ipairs({.15,.65}) do
                C_Timer.After(delay,function()
                    if not active or generation~=zoneGeneration then return end
                    local sampled=playerMap()
                    local confirmed=pendingChart and sampled==pendingChart
                    if delay>=.65 or confirmed or not pendingChart and sampled~=before and sampled~=nil then
                        settling=false
                        -- A precise arrival needs no second early probe.
                        rebuild()
                        if confirmed and not pendingChart then zoneGeneration=zoneGeneration+1 end
                    end
                end)
            end
        else settling=false;rebuild() end
    end
    local function chartID(value)
        return readable(value) and type(value)=="number"
            and value>0 and value<math.huge and value%1==0
    end
    local function playerChartChanged(departed,arriving)
        if not chartID(arriving) or not readable(departed) or type(departed)~="number"
            or (departed~=0 and not chartID(departed)) or departed==arriving then return end
        local sampled=playerMap()
        if sampled==arriving then
            if indexedMap==arriving and not pendingChart and not settling then return end
            -- Native event and live chart agree. Do not make a player wait
            -- for the next quest update or a mouse re-entry to see this chart.
            pendingChart=arriving
            zoneGeneration=zoneGeneration+1
            settling=false;rebuild()
            if pendingChart then zoneChanged()
            else lastChart,lastChartTime=arriving,read(GetTime) end
        elseif (departed~=indexedMap and departed~=pendingChart) or pendingChart==arriving then
            return
        else
            pendingChart=arriving
            -- Reuse any existing bounded arrival checks when the zone
            -- notification and the native player chart event arrive together.
            if not settling then zoneChanged() end
        end
    end
    local function events(_,event,unit,arriving)
        if event=="PLAYER_MAP_CHANGED" then
            playerChartChanged(unit,arriving)
        elseif event=="NAME_PLATE_UNIT_ADDED" or event=="NAME_PLATE_UNIT_REMOVED" then
            if not plain(unit) then return end
            if event=="NAME_PLATE_UNIT_REMOVED" then paint(units[unit],nil,false);units[unit]=nil
            else
                if not settling and pendingChart and playerMap()==pendingChart then rebuild();return end
                local p=C_NamePlate and read(C_NamePlate.GetNamePlateForUnit,unit)
                if p then
                    units[unit]=p;paint(p,unit,indexedMap~=nil and indexedMap==playerMap())
                end
            end
        elseif event=="UNIT_NAME_UPDATE" or event=="UNIT_FACTION" then
            -- A stock plate may be assigned before its name/faction is
            -- readable. Recheck only that already-bound frame, never the
            -- whole log or all visible nameplates on a per-unit event.
            local p=plain(unit) and units[unit]
            if p and next(listedByNPC) and C_NamePlate and read(C_NamePlate.GetNamePlateForUnit,unit)==p then
                paint(p,unit,not settling and not pendingChart and indexedMap~=nil and indexedMap==playerMap())
            end
        elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then
            local observed,stamp=lastChart,lastChartTime
            lastChart,lastChartTime=nil,nil
            -- A same-frame zone notification need not blank a just verified
            -- chart. Real later zone/world changes still invalidate normally.
            if event=="ZONE_CHANGED_NEW_AREA" and observed and type(stamp)=="number"
                and stamp==read(GetTime) and observed==playerMap() then return end
            if not (settling and pendingChart) then zoneChanged() end
        elseif event=="GROUP_ROSTER_UPDATE" then
            -- Old solo loot guidance cannot remain on a plate after joining
            -- a group. This does not erase an unrelated combat objective.
            local mode=lootMode()
            if mode==lastGroupMode then return end
            lastGroupMode=mode
            if indexedLootMode~=nil and indexedLootMode~=mode then
                lootByNPC,lootReceiptByNPC,indexedLootMode={},{},nil
                refreshPlates();refreshVisibleTooltip()
            end
            schedule()
        elseif event~="UNIT_QUEST_LOG_CHANGED" or unit=="player" then
            schedule()
        end
    end
    function AT.RefreshWorldQuestMobs()
        local wanted=AT.db and AT.db.enabled==true and AT.db.questHUDEnabled==true
        if not wanted then
            if active then
                active=false;zoneGeneration=zoneGeneration+1;settling=false;pendingChart=nil;lastChart,lastChartTime=nil,nil
                frame:UnregisterAllEvents()
                byNPC,lootByNPC,lootReceiptByNPC,contactsByNPC,listedByNPC,units,indexedMap,indexedLootMode,lastGroupMode,lastReceiptPreference={},{},{},{},{},{},nil,nil,nil,nil
                for _,m in pairs(plates) do read(m.Hide,m) end
                refreshVisibleTooltip()
                watchedTooltip=nil
            end
            return
        end
        if active then
            local preference=receiptPreference()
            if preference~=lastReceiptPreference then
                lastReceiptPreference=preference
                refreshVisibleTooltip()
            end
            return
        end
        lastReceiptPreference=receiptPreference()
        if not frame then
            if type(CreateFrame)~="function" then return end
            frame=CreateFrame("Frame")
            frame:SetScript("OnEvent",events)
        end
        if not hooked and GameTooltip then
            if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
                hooked=pcall(TooltipDataProcessor.AddTooltipPostCall,Enum.TooltipDataType.Unit,function(t)
                    if t==GameTooltip then tooltip(t) end
                end)
            else
                hooked=pcall(GameTooltip.HookScript,GameTooltip,"OnTooltipSetUnit",tooltip)
            end
        end
        active=true
        for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_MAP_CHANGED","ZONE_CHANGED_NEW_AREA","QUEST_LOG_UPDATE","UNIT_QUEST_LOG_CHANGED",
                "NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","UNIT_NAME_UPDATE","UNIT_FACTION","GROUP_ROSTER_UPDATE"}) do
            pcall(frame.RegisterEvent,frame,event)
        end
        rebuild()
    end
end
