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

local function write(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and readable(result) and result~=false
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
    local partial = read(AT.IsPartialTarget)
    local summary = "Saved target: " .. name .. (partial==true and " (partial match)" or "")
    local details = {}
    -- A partial name is a search query, not a verified creature identity.
    if partial~=false then return summary, details end
    local profile = read(AT.GetQuestMobProfile, name)
    if type(profile) ~= "table" then return summary, details end
    local minLevel, maxLevel = whole(rawget(profile,"minLevel")), whole(rawget(profile,"maxLevel"))
    local kind = plain(rawget(profile,"classification"))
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
    local family = plain(rawget(profile,"family"))
    if family then details[#details + 1] = "Family: " .. family end
    local drops, seen = {}, {}
    local entries=rawget(profile,"drops")
    if readable(entries) and type(entries)=="table" then
        for i=1,math.min(16,#entries) do
            local entry=rawget(entries,i)
            if readable(entry) and type(entry)=="table" then entry=rawget(entry,"name") end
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
        if readable(line) and line and read(function()return line:GetText()end)==summary then return true end
    end
    return false
end

local MAX_LINES=256
local pendingLine

local function visibleLine(tooltipName,index)
    local region=rawget(_G,tooltipName.."TextLeft"..index)
    if not readable(region) or not region then return nil,false end
    local ok,text=pcall(function()return region:GetText()end)
    if not ok or not readable(text) or (text~=nil and type(text)~="string") then return nil,false end
    return text==nil and false or text,true
end

local function nativeLines(tooltipName,count)
    local snapshot,seen={},{}
    for i=1,count do
        local label,known=visibleLine(tooltipName,i)
        if not known then return end
        snapshot[i]=label
        if type(label)=="string" then seen[label]=(seen[label] or 0)+1 end
    end
    return snapshot,seen
end

local function pendingBlocks(snapshot,count)
    if not pendingLine then return false end
    local p=pendingLine
    if count<=p.before then pendingLine=nil;return false end
    for i=1,p.before do
        if snapshot[i]~=p.prefix[i] then pendingLine=nil;return false end
    end
    if snapshot[p.before+1]==p.label then pendingLine=nil;return false end
    -- A refused/wrong appended row is still present in this native layout.
    -- Wait for the actual stock rebuild rather than growing another row.
    return true
end

local function appendOwned(tooltip,tooltipName,snapshot,seen,count,label,summary)
    if count>=MAX_LINES then return nil end
    local accepted=write(tooltip.AddLine,tooltip,label,
        summary and 1 or .83,summary and .82 or .90,summary and .38 or .96,true)
    local after=whole(read(tooltip.NumLines,tooltip))
    local rendered,known=visibleLine(tooltipName,count+1)
    if not accepted or after~=count+1 or not known or rendered~=label then
        if (not after or after>count) and (not known or rendered~=label) then
            pendingLine={before=count,prefix=snapshot,label=label}
        end
        return nil
    end
    count=count+1
    snapshot[count]=label;seen[label]=(seen[label] or 0)+1
    return count
end

local function renderAction(tooltip, slot)
    if AT.db and AT.db.enabled==false or not readable(tooltip) or tooltip~=GameTooltip or not whole(slot) then return end
    local actionType,macroID=read(GetActionInfo,slot)
    if actionType~="macro" or not whole(macroID)
        or read(AT.IsOwnTargetMacro,macroID)~=true then return end
    local count=whole(read(tooltip.NumLines,tooltip))
    local tooltipName=plain(read(tooltip.GetName,tooltip))
    -- A stock tooltip must already exist; never add against opaque
    -- line ownership or recreate the native surface.
    if not count or count>MAX_LINES or not tooltipName or type(tooltip.AddLine)~="function" then return end
    local snapshot,seen=nativeLines(tooltipName,count)
    if not snapshot or pendingBlocks(snapshot,count) then return end
    local summary,details=makeLines()
    local summaryIndex
    for i=1,count do
        local text=snapshot[i]
        if type(text)=="string" and text:match("^Saved target: ") then
            if text~=summary or summaryIndex then return end
            summaryIndex=i
        end
    end
    if summaryIndex then
        local expected={}
        for _,line in ipairs(details) do expected[line]=true end
        for i=summaryIndex+1,count do
            local line=snapshot[i]
            if type(line)=="string" and (line:match("^Observed level: ") or line:match("^Type: ")
                or line:match("^Family: ") or line:match("^Known drops: ")) and not expected[line] then
                return -- retained prior details, wait for stock rebuild
            end
        end
    end
    local changed=false
    if not summaryIndex then
        count=appendOwned(tooltip,tooltipName,snapshot,seen,count,summary,true)
        if not count then return end
        changed=true
    end
    for _,line in ipairs(details) do
        if not seen[line] then
            local nextCount=appendOwned(tooltip,tooltipName,snapshot,seen,count,line,false)
            if not nextCount then break end
            count=nextCount;changed=true
        end
    end
    if changed and read(tooltip.IsShown,tooltip)==true then write(tooltip.Show,tooltip) end
end

local rendering
local function onSetAction(tooltip,slot)
    if rendering then return end
    rendering=true
    pcall(renderAction,tooltip,slot)
    rendering=false
end

local installed
local function install()
    if installed then return true end
    if not GameTooltip or type(GameTooltip.SetAction) ~= "function"
        or type(hooksecurefunc) ~= "function" then return false end
    -- No click, secure attribute, target, action slot, or native tooltip is
    -- replaced. This reads the slot only after Blizzard builds its tooltip.
    installed=write(hooksecurefunc,GameTooltip,"SetAction",onSetAction)
    return installed
end

if not install() and type(CreateFrame)=="function" then
    local listener=CreateFrame("Frame")
    -- Only existing stock login/world lifecycle opportunities, never polling.
    for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD"}) do listener:RegisterEvent(event) end
    listener:SetScript("OnEvent",function(self)
        if install() then
            for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD"}) do write(self.UnregisterEvent,self,event) end
        end
    end)
end

-- Outdoor objective context, exact native quest/objective/creature IDs only.
-- Tooltip-only context: never recolor or hook Blizzard's protected nameplate,
-- install a click, select a unit, activate a macro or alter the objective.
do
    local active,frame,hooked,indexedMap,activeDB
    local function currentOwner()
        return active and activeDB==AT.db and AT.db.enabled==true and AT.db.questHUDEnabled==true
    end
    local byNPC,lootByNPC,lootReceiptByNPC={},{},{}
    local contactsByNPC,listedByNPC={},{}
    local indexedLootMode,lastGroupMode,lastReceiptPreference
    local watchedTooltip
    local queued,zoneGeneration,settling=nil,0,false
    local arrivalRetry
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
        local currentMap=read(AT.IsCurrentWorldObjectiveMap,map)==true
        if not hostileMap and not contactMap and not listedMap and not currentMap then return end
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
            local current=currentMap and read(AT.IsCurrentWorldObjectiveQuest,id,map)==true
            local hostile=hostileMap and (catalog and catalog[id] or native and native[id] or corpse and corpse[id])
            if type(id)=="number" and (hostile or contact or listed or current) and readable(q.isHeader)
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
                local currentHeld=current and held==true and failed==false and disabled==false
                    and readable(q.isHidden) and q.isHidden==false
                local ready=(hostileHeld or contactHeld or listedHeld or currentHeld) and read(Q.ReadyForTurnIn,id)
                local complete=(hostileHeld or contactHeld or listedHeld or currentHeld) and read(Q.IsComplete,id)
                if (hostileHeld or contactHeld or listedHeld or currentHeld) and ready~=true and ready~=1 and complete~=true and complete~=1 then
                    local list=read(Q.GetQuestObjectives,id)
                    if type(list)=="table" then
                        -- Exact current-build objective rows share existing
                        -- native world cursor identity and tooltip-only art.
                        if currentHeld and ready==false and complete==false then
                            local rows=read(AT.GetCurrentWorldObjectiveTooltipRows,id,q,list,map)
                            if type(rows)=="table" then
                                for _,row in ipairs(rows)do
                                    if readable(row) and type(row)=="table" then
                                        local actor,name,line=row.actor,plain(row.name),plain(row.line)
                                        if readable(actor) and type(actor)=="number" and actor>0 and name and line then
                                            local entry=listedByNPC[actor]
                                            if not entry then entry={name=name};listedByNPC[actor]=entry end
                                            if entry.name==name then addLine(entry,"lines",line) end
                                        end
                                    end
                                end
                            end
                        end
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
    -- Objective guidance is tooltip-only. No marker is created here, so
    -- there is no per-plate artwork or census to maintain in busy areas.
    local function appendRows(t,rows,count,contact)
        for _,line in ipairs(rows) do
            if not alreadyHas(t,line,count) then
                local accepted
                if contact then accepted=write(t.AddLine,t,line,.39,.86,.81,true)
                elseif line:sub(1,21)=="Recorded loot sample:" then accepted=write(t.AddLine,t,line,.83,.90,.96,true)
                else accepted=write(t.AddLine,t,line,1,.59,.22,true) end
                if not accepted then return false end
            end
        end
        return true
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
        if not currentOwner() or not watchedTooltip and not next(byNPC) and not next(lootByNPC)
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
        local count=whole(read(t.NumLines,t))
        -- An unreadable/empty native tooltip is not duplicate evidence.
        -- Never start a new stock tooltip or assume it has zero existing rows.
        local accepted=count and count<=256
        if accepted and regular then accepted=appendRows(t,regular,count) end
        if accepted and sources then accepted=appendRows(t,sources,count) end
        if accepted and listed then accepted=appendRows(t,listed,count) end
        if accepted and contact then accepted=appendRows(t,contact,count,true) end
        if watchedTooltip then watchedTooltip.needsRefresh=not accepted or nil end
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
        elseif old.pending or not old.needsRefresh and sameLines(old.regular,regular) and sameLines(old.sources,sources)
            and sameLines(old.contact,contact) and sameLines(old.listed,listed) and old.listedOwner==listedOwner then
            return
        end
        -- Let Blizzard do its ordinary next-update rebuild. It keeps native
        -- content/owner selection and reruns the safe Unit tooltip post-call.
        -- No ClearLines, SetUnit, named region rewrite, or new ticking job.
        old.pending=true
        if not write(t.RefreshDataNextUpdate,t) and watchedTooltip==old then
            old.pending=nil
            if old.firstOwner then watchedTooltip=nil end
        end
    end
    local function rebuild()
        index();refreshVisibleTooltip()
    end
    local function armAfter(delay,callback)
        local timer=C_Timer and C_Timer.After
        if type(timer)~="function" then return false end
        local accepted,premature,consumed
        local ok,result=pcall(timer,delay,function()
            if accepted==nil then premature=true;return end
            if not accepted or consumed then return end
            consumed=true;callback()
        end)
        accepted=ok and readable(result) and result~=false and not premature
        return accepted
    end
    local function chartID(value)
        return readable(value) and type(value)=="number"
            and value>0 and value<math.huge and value%1==0
    end
    local function clockValue()
        local now=read(GetTime)
        if type(now)=="number" and now==now and now>=0 and now<math.huge then return now end
    end
    local function settleChart(generation,sampled,final,before)
        if not active or not settling or generation~=zoneGeneration then return false end
        local confirmed=pendingChart and sampled==pendingChart
        if final or confirmed or not pendingChart and chartID(sampled) and sampled~=before then
            settling=false;arrivalRetry=nil
            rebuild()
            if confirmed and not pendingChart then zoneGeneration=zoneGeneration+1 end
            return true
        end
        return false
    end
    local function recoverArrival()
        local retry=arrivalRetry
        if not settling or not retry or retry.generation~=zoneGeneration then return false end
        local now=clockValue()
        -- Accepted callbacks may never run. An ordinary later event can
        -- recover after the original deadline without adding a poller.
        if not currentOwner() or retry.owner~=activeDB then return false end
        if retry.watchdog then
            if not now then return false end
            if not retry.due or retry.stamp and now<retry.stamp then
                retry.stamp,retry.due=now,now+.65
                return false
            end
            if now<retry.due then return false end
        end
        if now and retry.lastProbe and now-retry.lastProbe<.05 then return false end
        retry.lastProbe=now
        local sampled=playerMap()
        if now and not retry.due then retry.due=now+.65 end
        return settleChart(retry.generation,sampled,now and retry.due and now>=retry.due,retry.before)
    end
    local function schedule()
        if not currentOwner() then return end
        if settling then recoverArrival();return end
        if queued then
            local now=clockValue()
            if not now then return end
            if not queued.stamp then queued.stamp=now;return end
            if now>=queued.stamp and now-queued.stamp<.25 then return end
            -- A deferred event that never arrived must not own every
            -- subsequent quest-log notification for the entire chart.
            queued=nil
            rebuild()
            return
        end
        if C_Timer and type(C_Timer.After)=="function" then
            local ticket={generation=zoneGeneration,stamp=clockValue(),owner=activeDB}
            queued=ticket
            if not armAfter(0,function()
                if queued~=ticket then return end
                queued=nil
                if currentOwner() and ticket.owner==activeDB and not settling and ticket.generation==zoneGeneration then rebuild() end
            end) and queued==ticket then
                queued=nil
                if currentOwner() and ticket.owner==activeDB and not settling and ticket.generation==zoneGeneration then rebuild() end
            end
        else rebuild() end
    end
    local function zoneChanged()
        zoneGeneration=zoneGeneration+1
        local generation=zoneGeneration
        local before=indexedMap
        queued=nil;arrivalRetry=nil;settling=true
        -- Invalidate the old chart immediately, even when the client still
        -- returns it during the zone event. Re-read at bounded arrival points.
        byNPC,lootByNPC,lootReceiptByNPC,contactsByNPC,listedByNPC,indexedLootMode={},{},{},{},{},nil
        refreshVisibleTooltip()
        local owner=activeDB
        local function arrived(final)
            if currentOwner() and owner==activeDB and settling and generation==zoneGeneration then
                settleChart(generation,playerMap(),final,before)
            end
        end
        armAfter(.15,function()arrived(false)end)
        local finalAccepted=armAfter(.65,function()arrived(true)end)
        -- A successful timer submission is not a callback receipt. Retain
        -- the same ordinary recovery window, without probing before it expires
        -- on the accepted path. No extra native timers are created.
        local now=clockValue()
        arrivalRetry={generation=generation,before=before,owner=owner,stamp=now,due=now and now+.65,watchdog=finalAccepted}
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
            queued=nil;arrivalRetry=nil;settling=false;rebuild()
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
        if not currentOwner() then return end
        if event=="PLAYER_MAP_CHANGED" then
            playerChartChanged(unit,arriving)
        elseif event=="NAME_PLATE_UNIT_ADDED" then
            -- Existing chart-arrival witness only. There is no per-plate
            -- tooltip art to update, so ordinary crowd events are inert.
            if settling then recoverArrival()
            elseif pendingChart and playerMap()==pendingChart then rebuild() end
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
                refreshVisibleTooltip()
            end
            schedule()
        elseif event~="UNIT_QUEST_LOG_CHANGED" or unit=="player" then
            schedule()
        end
    end
    function AT.RefreshWorldQuestMobs()
        local wanted=AT.db and AT.db.enabled==true and AT.db.questHUDEnabled==true
        if not wanted or active and activeDB~=AT.db then
            if active then
                active=false;activeDB=nil;zoneGeneration=zoneGeneration+1;queued=nil;arrivalRetry=nil;settling=false;pendingChart=nil;lastChart,lastChartTime=nil,nil
                frame:UnregisterAllEvents()
                byNPC,lootByNPC,lootReceiptByNPC,contactsByNPC,listedByNPC,indexedMap,indexedLootMode,lastGroupMode,lastReceiptPreference={},{},{},{},{},nil,nil,nil,nil
                refreshVisibleTooltip()
                watchedTooltip=nil
            end
            if not wanted then return end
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
        active=true;activeDB=AT.db
        for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_MAP_CHANGED","ZONE_CHANGED_NEW_AREA","QUEST_LOG_UPDATE","UNIT_QUEST_LOG_CHANGED",
                "NAME_PLATE_UNIT_ADDED","GROUP_ROSTER_UPDATE"}) do
            pcall(frame.RegisterEvent,frame,event)
        end
        rebuild()
    end
end
