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

-- World quest context uses the same verified corpse IDs as Rank Quest.
-- Each supported zone admits only its explicitly verified quest/item sources.
do
    local active, frame, hooked
    local byNPC, plates, units = {}, setmetatable({}, {__mode="k"}), {}
    local watched = { [2581]=2581, [2582]=2581, [2583]=2583, [2584]=2583, [2585]=2585, [2586]=2585, [2601]=2601, [2602]=2601, [2603]=2603, [2604]=2603 }
    local function exactSinew(o)
        if not readable(o.objectiveID) or not readable(o.objectiveId)
            or (o.objectiveID~=nil and o.objectiveID~=382282)
            or (o.objectiveId~=nil and o.objectiveId~=382282) then return false end
        local have,need=o.numFulfilled,o.numRequired
        return need==20 and type(have)=="number" and have>=0 and have<20 and have%1==0
    end
    local function npc(unit)
        if not unit or read(UnitIsPlayer,unit)==true or read(UnitCanAttack,"player",unit)~=true then return end
        local guid=plain(read(UnitGUID,unit))
        return guid and (tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
            or tonumber(guid:match("^Vehicle%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")))
    end
    local function needed(o)
        if not readable(o) or type(o)~="table" then return false end
        if not readable(o.finished) or o.finished==true then return false end
        local have, need=o.numFulfilled,o.numRequired
        if not readable(have) or not readable(need) then return false end
        return not (type(have)=="number" and type(need)=="number" and need>0 and have>=need)
    end
    local function index()
        byNPC={}
        if not active or not C_Map or not C_QuestLog then return end
        local map=read(C_Map.GetBestMapForUnit,"player")
        local blasted=map==1419
        local hinterlands=map==1425 and read(UnitFactionGroup,"player")=="Horde"
        if not blasted and not hinterlands then return end
        local n=read(C_QuestLog.GetNumQuestLogEntries)
        if type(n)~="number" or n<1 or n>500 then return end
        local exact=AT.ObservedQuestCorpseSources
        for i=1,n do
            local q=read(C_QuestLog.GetInfo,i)
            local qid=type(q)=="table" and readable(q.questID) and q.questID
            local sinew=hinterlands and qid==3128
                and read(C_QuestLog.IsOnQuest,qid)==true
                and read(C_QuestLog.IsFailed,qid)~=true
                and read(C_QuestLog.IsQuestDisabledForSession,qid)~=true
            local sourceID=blasted and watched[qid] or sinew and 3128
            local ready=sourceID and read(C_QuestLog.ReadyForTurnIn,qid)
            if sourceID and readable(q.isHeader) and q.isHeader~=true
                and readable(q.isComplete) and q.isComplete~=true and q.isComplete~=1
                and read(C_QuestLog.IsComplete,qid)~=true and ready~=true
                and (not sinew or ready~=1) then
                local sources=exact and exact[sourceID]
                local list=sources and read(C_QuestLog.GetQuestObjectives,q.questID)
                if type(list)=="table" then
                    for j,o in ipairs(list) do
                        local label=needed(o) and plain(o.text)
                        if label and readable(o.type) and o.type=="item" then
                            local item=read(AT.ResolveRankQuestObjectiveItem,qid,o,label)
                            local mobs=not sinew and sources[item]
                                or sinew and item==9591 and exactSinew(o) and sources[item]
                            for _,id in ipairs(mobs or {}) do
                                local rows=byNPC[id]
                                if not rows then rows={};byNPC[id]=rows end
                                rows[#rows+1]={label=label,title=plain(q.title)}
                            end
                        end
                    end
                end
            end
        end
    end
    local function paint(plate,unit)
        if not plate or not readable(plate) then return end
        local mark=plates[plate]
        local id=active and next(byNPC) and npc(unit)
        local shouldShow=id and byNPC[id]~=nil
        if shouldShow and not mark then
            local ok,badge=pcall(function()
                local text=plate:CreateFontString(nil,"OVERLAY","GameFontNormal")
                text:SetPoint("LEFT",plate,"RIGHT",3,0)
                text:SetTextColor(1,.49,.10)
                text:SetText("!")
                return text
            end)
            if ok then mark=badge;plates[plate]=mark end
        end
        if mark then
            if shouldShow then read(mark.Show,mark) else read(mark.Hide,mark) end
        end
    end
    local function refreshPlates()
        local all=C_NamePlate and read(C_NamePlate.GetNamePlates)
        if type(all)~="table" then
            for p in pairs(plates) do paint(p,nil) end
            return
        end
        for _,p in ipairs(all) do
            if readable(p) and p then
                local u=plain(p.namePlateUnitToken) or plain(p.unitToken)
                if not u and readable(p.UnitFrame) and p.UnitFrame then u=plain(p.UnitFrame.unit) end
                if u and active then units[u]=p end
                paint(p,u)
            end
        end
    end
    local function tooltip(t)
        if not active or not next(byNPC) then return end
        local _,unit=read(t.GetUnit,t)
        local id=npc(plain(unit))
        local rows=id and byNPC[id]
        if not rows then return end
        local seen={}
        for _,row in ipairs(rows) do
            local line=row.title and (row.title..": "..row.label) or row.label
            if not seen[line] then t:AddLine(line,1,.59,.22,true);seen[line]=true end
        end
    end
    local function events(_,event,unit)
        if event=="NAME_PLATE_UNIT_ADDED" or event=="NAME_PLATE_UNIT_REMOVED" then
            if not plain(unit) then return end
            if event=="NAME_PLATE_UNIT_REMOVED" then paint(units[unit],nil);units[unit]=nil
            else
                local p=C_NamePlate and read(C_NamePlate.GetNamePlateForUnit,unit)
                if p then units[unit]=p;paint(p,unit) end
            end
        elseif event~="UNIT_QUEST_LOG_CHANGED" or unit=="player" then
            index();refreshPlates()
        end
    end
    function AT.RefreshWorldQuestMobs()
        local wanted=AT.db and AT.db.enabled==true and AT.db.questHUDEnabled==true
        if not wanted then
            if active then
                active=false
                frame:UnregisterAllEvents()
                byNPC,units={},{}
                for _,m in pairs(plates) do read(m.Hide,m) end
            end
            return
        end
        if active then return end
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
        if not active then
            active=true
            for _,event in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","QUEST_LOG_UPDATE","UNIT_QUEST_LOG_CHANGED","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED"}) do
                pcall(frame.RegisterEvent,frame,event)
            end
        end
        index();refreshPlates()
    end
end


