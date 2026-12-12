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
    local byNPC,plates,units={},setmetatable({}, {__mode="k"}),{}
    local queued,zoneGeneration,settling=false,0,false
    local function npc(unit)
        if not unit or read(UnitIsPlayer,unit)==true or read(UnitCanAttack,"player",unit)~=true then return end
        local guid=plain(read(UnitGUID,unit))
        return guid and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    end
    local function playerMap()
        return C_Map and read(C_Map.GetBestMapForUnit,"player")
    end
    local function caption(o,r,have)
        local text=plain(o.text)
        if not text then return end
        if not text:match("%d+%s*/%s*%d+") and type(have)=="number" then
            text=text..": "..have.."/"..r[4]
        end
        if r[9] then text=text.."  ·  "..r[9] end
        return text
    end
    local function index()
        byNPC={}
        local map=playerMap()
        indexedMap=map
        if not active or not C_QuestLog or not read(AT.IsExactOutdoorQuestMobMap,map) then return end
        local Q=C_QuestLog
        local n=read(Q.GetNumQuestLogEntries)
        if type(n)~="number" or n<1 or n>500 then return end
        local catalog,native=AT.ExactOutdoorQuestMobs,AT.VerifiedNativeWorldKills
        for i=1,n do
            local q=read(Q.GetInfo,i)
            local id=type(q)=="table" and readable(q.questID) and q.questID
            if type(id)=="number" and (catalog and catalog[id] or native and native[id]) and readable(q.isHeader)
                and not q.isHeader and readable(q.isComplete) and q.isComplete~=true and q.isComplete~=1
                and (not Q.IsOnQuest or read(Q.IsOnQuest,id)==true)
                and read(Q.IsFailed,id)~=true and read(Q.IsQuestDisabledForSession,id)~=true then
                local ready=read(Q.ReadyForTurnIn,id)
                local complete=read(Q.IsComplete,id)
                if ready~=true and ready~=1 and complete~=true and complete~=1 then
                    local list=read(Q.GetQuestObjectives,id)
                    if type(list)=="table" then
                        for j=1,math.min(#list,32) do
                            local o=list[j]
                            if readable(o) and type(o)=="table" and plain(o.text) then
                                -- Keep all returns here; read() is intentionally a
                                -- two-value protected reader for native APIs.
                                local rows,_,build,have
                                if catalog and catalog[id] then rows,_,build,have=AT.GetExactOutdoorQuestMobRows(id,o,o.text,map)
                                else rows,_,build,have=AT.GetVerifiedNativeWorldKillRows(id,o,o.text,map,plain(q.title)) end
                                for _,r in ipairs(rows or {}) do
                                    local objective=caption(o,r,have)
                                    local title=plain(q.title)
                                    local line=objective and (title and (title..": "..objective) or objective)
                                    if line then
                                        for actor,first in pairs(r[7]) do
                                            if build>=first then
                                                local data=byNPC[actor]
                                                if not data then data={};byNPC[actor]=data end
                                                local seen=false
                                                for _,prior in ipairs(data) do if prior==line then seen=true;break end end
                                                if not seen then data[#data+1]=line end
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
        local id=active and validMap and next(byNPC) and npc(unit)
        local shouldShow=id and byNPC[id]~=nil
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
    local function rebuild()
        index();refreshPlates()
    end
    local function tooltip(t)
        if not active or not next(byNPC) or indexedMap~=playerMap() then return end
        local _,unit=read(t.GetUnit,t)
        local id=npc(plain(unit))
        local rows=id and byNPC[id]
        if not rows or type(t.AddLine)~="function" then return end
        local count=whole(read(t.NumLines,t)) or 0
        for _,line in ipairs(rows) do
            if count==0 or not alreadyHas(t,line,count) then t:AddLine(line,1,.59,.22,true) end
        end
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
        byNPC={}
        refreshPlates()
        if C_Timer and type(C_Timer.After)=="function" then
            for _,delay in ipairs({.15,.65}) do
                C_Timer.After(delay,function()
                    if active and generation==zoneGeneration and (delay>=.65 or playerMap()~=before and playerMap()~=nil) then
                        settling=false;rebuild()
                    end
                end)
            end
        else settling=false;rebuild() end
    end
    local function events(_,event,unit)
        if event=="NAME_PLATE_UNIT_ADDED" or event=="NAME_PLATE_UNIT_REMOVED" then
            if not plain(unit) then return end
            if event=="NAME_PLATE_UNIT_REMOVED" then paint(units[unit],nil,false);units[unit]=nil
            else
                local p=C_NamePlate and read(C_NamePlate.GetNamePlateForUnit,unit)
                if p then
                    units[unit]=p;paint(p,unit,indexedMap~=nil and indexedMap==playerMap())
                end
            end
        elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then
            zoneChanged()
        elseif event~="UNIT_QUEST_LOG_CHANGED" or unit=="player" then
            schedule()
        end
    end
    function AT.RefreshWorldQuestMobs()
        local wanted=AT.db and AT.db.enabled==true and AT.db.questHUDEnabled==true
        if not wanted then
            if active then
                active=false;zoneGeneration=zoneGeneration+1;settling=false
                frame:UnregisterAllEvents()
                byNPC,units,indexedMap={}, {}, nil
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
        active=true
        for _,event in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","QUEST_LOG_UPDATE","UNIT_QUEST_LOG_CHANGED",
                "NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED"}) do
            pcall(frame.RegisterEvent,frame,event)
        end
        rebuild()
    end
end
