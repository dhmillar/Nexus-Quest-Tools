local _, AT = ...

local icon, watcher
local subscribed,polling
local eventReceipts, eventScriptReceipt, scriptAttempts = {}, false, {}
local elapsed = 0
local INTERVAL = 0.08
local ICON_SIZE = 45
local preview, dragX, dragY
local RAPTOR_STRIKE, WING_CLIP, AUTO_SHOT, ARCANE_SHOT = 2973, 2974, 75, 3044
local ownPlateUnit
local placedX, placedY

local function readable(value, kind)
    return (not issecretvalue or not issecretvalue(value)) and type(value) == kind
end

local function finite(value)
    return readable(value,"number") and value==value and math.abs(value)<math.huge
end

local function boolean(value)
    if readable(value, "boolean") then return value end
    if readable(value, "number") then
        if value == 1 then return true elseif value == 0 then return false end
    end
end

local function call(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end

local function write(fn,...)
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,...)
    return ok and (not issecretvalue or not issecretvalue(value)) and value~=false
end

-- These are private NQT frames. A native readback, where exposed, is the
-- authoritative witness; a rejected setter is not a cached subscription.
local function ownedScript(frame,name,callback,wanted,receipt)
    if not frame then return false end
    local get=frame.GetScript
    local expected=wanted and callback or nil
    if type(get)=="function" then
        local ok,current=pcall(get,frame,name)
        local known=ok and (not issecretvalue or not issecretvalue(current))
            and (current==nil or type(current)=="function")
        if known then
            scriptAttempts[name]=rawequal(current,callback) or nil
            if rawequal(current,expected) then return wanted end
            -- Do not overwrite or clear a foreign callback.
            if current~=nil and not rawequal(current,callback) then return false end
            receipt=rawequal(current,callback)
        elseif not wanted and not receipt and not scriptAttempts[name] then return false end
        if wanted then scriptAttempts[name]=true end
        write(frame.SetScript,frame,name,expected)
        local observed,fresh=pcall(get,frame,name)
        if observed and (not issecretvalue or not issecretvalue(fresh))
            and (fresh==nil or type(fresh)=="function") then
            scriptAttempts[name]=rawequal(fresh,callback) or nil
            return rawequal(fresh,callback)
        end
        -- Unknown readback is not a new accepted attachment. The exact
        -- attempted own write remains pending for a later bounded clear.
        return not wanted and receipt and true or false
    end
    if receipt==wanted then return receipt end
    if write(frame.SetScript,frame,name,expected) then return wanted end
    return receipt
end

local function ownedShown(wanted)
    if not icon then return false end
    if type(icon.IsShown)=="function" and boolean(call(icon.IsShown,icon))==wanted then return true end
    if not write(wanted and icon.Show or icon.Hide,icon) then return false end
    if type(icon.IsShown)=="function" then return boolean(call(icon.IsShown,icon))==wanted end
    return true
end

local function hunter()
    local _,class=call(UnitClass,"player")
    return readable(class,"string") and class=="HUNTER"
end

local function spellRange(id)
    local value = boolean(call(C_Spell and C_Spell.IsSpellInRange, id, "target"))
    if value ~= nil then return value end
    local name = call(C_Spell and C_Spell.GetSpellName, id)
    if not readable(name, "string") then name = call(GetSpellInfo, id) end
    if readable(name, "string") and name ~= "" then
        return boolean(call(IsSpellInRange, name, "target"))
    end
end

local function enabled()
    return AT.db and AT.db.enabled and AT.db.hunterDeadzone
end

local function fighting()
    return enabled() and boolean(call(UnitAffectingCombat, "player")) == true
        and boolean(call(UnitIsDeadOrGhost, "player")) == false
end

local function shouldShow()
    if boolean(call(UnitExists, "target")) ~= true
        or boolean(call(UnitCanAttack, "player", "target")) ~= true
        or boolean(call(UnitIsPlayer, "target")) ~= false
        or boolean(call(UnitIsDeadOrGhost, "target")) ~= false then return false end
    -- Use a positive Hunter melee probe, not a generic interact-range guess or a rejected shot.
    local melee = spellRange(RAPTOR_STRIKE)
    if melee == nil then melee = spellRange(WING_CLIP) end
    if melee ~= true then return false end
    local ranged = spellRange(AUTO_SHOT)
    if ranged == nil then ranged = spellRange(ARCANE_SHOT) end
    return ranged == false
end

local function nativeMember(plate,key)
    local ok,v=pcall(function()return plate[key]end)
    if not ok or (issecretvalue and issecretvalue(v)) then return false end
    return true,v
end
local function nativePlateToken(plate)
    local ok,fn=nativeMember(plate,"GetUnit")
    if not ok then return false end
    if type(fn)=="function" then
        local unit=call(fn,plate)
        return readable(unit,"string") and unit~="",unit
    elseif fn~=nil then return false end
    local a,first=nativeMember(plate,"namePlateUnitToken")
    local b,second=nativeMember(plate,"unitToken")
    if not a or not b or (first~=nil and not readable(first,"string")) or (second~=nil and not readable(second,"string"))
        or first and second and first~=second then return false end
    return true,first or second
end
local function sameNativePlate(api,unit,plate)
    local mapped=call(api.GetNamePlateForUnit,unit,false)
    return readable(mapped,"table") and rawequal(mapped,plate)
end
local function exactPersonalPlate(plate,unit)
    local valid,bound=nativePlateToken(plate)
    if not valid then return false end
    if bound then
        if unit:match("^nameplate%d+$") and bound~=unit then return false end
        if bound:match("^nameplate%d+$") then
            return boolean(call(UnitIsUnit,bound,"player"))==true
                and sameNativePlate(C_NamePlate,bound,plate)
        end
        return bound=="player" and (unit=="player" or unit=="nameplateplayer")
            or bound=="nameplateplayer" and boolean(call(UnitIsUnit,bound,"player"))==true
    end
    -- Older frame contracts can omit GetUnit and token fields. A direct
    -- native special player alias is still exact; numeric native aliases
    -- require positive current identity and the existing reverse lookup.
    return unit=="player" or unit=="nameplateplayer"
        or boolean(call(UnitIsUnit,unit,"player"))==true
end

local function platePoint(unit, width, height, uiScale)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not readable(plate,"table") or boolean(call(plate.IsForbidden,plate))~=false
        or boolean(call(plate.IsVisible,plate))~=true then return end
    if type(plate.GetEffectiveAlpha)=="function" then
        local alpha=call(plate.GetEffectiveAlpha,plate)
        if not finite(alpha) or alpha<=0 or alpha>1 then return end
    end
    if not exactPersonalPlate(plate,unit) then return end
    local x = call(plate.GetCenter,plate)
    local y = call(plate.GetTop,plate)
    local scale = call(plate.GetEffectiveScale,plate)
    if not (finite(x) and finite(y) and finite(scale) and scale > 0 and uiScale > 0) then return end
    x, y = x * scale / uiScale, y * scale / uiScale + 5
    if x >= 0 and x <= width and y >= 0 and y <= height then return x, y end
end

-- Reacquire only on enable, zone entry, or deliberate Move preview.
-- The visible registry can recover a personal token when a nameplate
-- already existed while this optional feature was asleep.
local function recoverPersonalPlate()
    ownPlateUnit=nil
    local api=C_NamePlate
    if not api then return end
    local direct=call(api.GetNamePlateForUnit,"player")
    if readable(direct,"table") and boolean(call(direct.IsForbidden,direct))==false
        and boolean(call(direct.IsVisible,direct))==true and exactPersonalPlate(direct,"player") then return end
    local plates=call(api.GetNamePlates,false)
    if not readable(plates,"table") then return end
    -- This bounded exposed census runs only on enable/zone/preview, never
    -- on the range ticker. The personal native alias is not limited to 64.
    local seen,count={},0
    for _,plate in pairs(plates) do
        count=count+1;if count>2048 then return end
        if readable(plate,"table") and not seen[plate] and boolean(call(plate.IsForbidden,plate))==false then
            seen[plate]=true
            local valid,unit=nativePlateToken(plate)
            if valid and readable(unit,"string") and unit:match("^nameplate%d+$")
                and boolean(call(UnitIsUnit,unit,"player"))==true and boolean(call(plate.IsVisible,plate))==true
                and sameNativePlate(api,unit,plate) then
                ownPlateUnit=unit;return
            end
        end
    end
end

local function anchor()
    if not UIParent then return end
    local width, height, scale = call(UIParent.GetWidth,UIParent), call(UIParent.GetHeight,UIParent), call(UIParent.GetEffectiveScale,UIParent)
    if not (finite(width) and finite(height) and width>0 and height>0) then return end
    local x, y
    if C_NamePlate and C_NamePlate.GetNamePlateForUnit and finite(scale) and scale>0 then
        -- A cached native plate token can be reused before a remove event.
        -- On cold identity use the normal screen fallback instead of stale
        -- geometry; retain only the alias witness to recheck next time.
        local own=ownPlateUnit and boolean(call(UnitIsUnit,ownPlateUnit,"player"))
        if own==false then ownPlateUnit=nil end
        if own==true then x,y=call(platePoint,ownPlateUnit,width,height,scale) end
        if not x then x,y=call(platePoint,"player",width,height,scale) end
        if not x then x,y=call(platePoint,"nameplateplayer",width,height,scale) end
    end
    -- Only use player-relative screen coordinates the client makes available.
    return x or width / 2, y or (height / 2 + math.max(48, math.min(140, height * .10))), width, height
end

local function offset(key)
    local value = AT.db and AT.db[key]
    return readable(value, "number") and value == value and math.abs(value) < math.huge and value or 0
end

local function anchorReceipt(x,y)
    if type(icon.GetNumPoints)~="function" and type(icon.GetPoint)~="function" then return nil,false end
    local count=call(icon.GetNumPoints,icon)
    if not finite(count) then return nil,true end
    if count~=1 then return false,true end
    if type(icon.GetPoint)~="function" then return nil,true end
    local ok,a,b,c,d,e=pcall(icon.GetPoint,icon,1)
    if not(ok and readable(a,"string") and (not issecretvalue or not issecretvalue(b))
        and readable(c,"string") and finite(d) and finite(e)) then return nil,true end
    return a=="BOTTOM" and rawequal(b,UIParent) and c=="BOTTOMLEFT"
        and math.abs(d-x)<.01 and math.abs(e-y)<.01,true
end

local function position()
    local x, y, width, height = anchor()
    if not x then placedX,placedY=nil,nil;return false end
    local half = math.min(ICON_SIZE / 2,width / 2)
    x = math.max(half, math.min(width - half, x + offset("hunterDeadzoneX")))
    y = math.max(0, math.min(height - ICON_SIZE, y + offset("hunterDeadzoneY")))
    local matched,observed=anchorReceipt(x,y)
    if observed then
        if matched==true then placedX,placedY=x,y;return true end
        if matched==nil then placedX,placedY=nil,nil;return false end
    elseif x==placedX and y==placedY then return true end
    if not write(icon.ClearAllPoints,icon) then placedX,placedY=nil,nil;return false end
    if not write(icon.SetPoint,icon,"BOTTOM",UIParent,"BOTTOMLEFT",x,y) then placedX,placedY=nil,nil;return false end
    matched,observed=anchorReceipt(x,y)
    if observed and matched~=true then placedX,placedY=nil,nil;return false end
    placedX,placedY=x,y
    return true
end

local function paint()
    if preview then return end
    if not shouldShow() then ownedShown(false); return end
    ownedShown(position()==true)
end

local function endDrag()
    if not dragX then return end
    icon:StopMovingOrSizing()
    local x, y = icon:GetCenter()
    if AT.db and readable(x, "number") and readable(y, "number") then
        AT.db.hunterDeadzoneX = offset("hunterDeadzoneX") + x - dragX
        AT.db.hunterDeadzoneY = offset("hunterDeadzoneY") + y - dragY
    end
    dragX, dragY = nil, nil
    placedX,placedY=nil,nil
end

local function ensureIcon()
    if icon then return end
    icon = CreateFrame("Frame", nil, UIParent)
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetMovable(true)
    icon:SetClampedToScreen(true)
    icon:RegisterForDrag("LeftButton")
    icon:SetScript("OnDragStart", function()
        if not preview then return end
        local x, y = icon:GetCenter()
        if not (readable(x, "number") and readable(y, "number")) then return end
        dragX, dragY = x, y
        icon:StartMoving()
    end)
    icon:SetScript("OnDragStop", endDrag)
    icon:SetFrameStrata("MEDIUM")
    icon:EnableMouse(false)
    local texture = icon:CreateTexture(nil, "OVERLAY")
    texture:SetAllPoints()
    texture:SetTexture("Interface\\AddOns\\NQT\\HunterDeadzone.tga")
    ownedShown(false)
end

local events={"PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
    "PLAYER_TARGET_CHANGED","PLAYER_DEAD","PLAYER_ALIVE","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED"}

local function syncEvents(wanted)
    if not watcher then return end
    for _,event in ipairs(events) do
        local witnessed
        if type(watcher.IsEventRegistered)=="function" then
            witnessed=boolean(call(watcher.IsEventRegistered,watcher,event))
        end
        local current=witnessed
        if current==nil then current=eventReceipts[event]==true end
        if current~=wanted or (witnessed==nil and type(watcher.IsEventRegistered)=="function") then
            local changed=write(wanted and watcher.RegisterEvent or watcher.UnregisterEvent,watcher,event)
            if type(watcher.IsEventRegistered)=="function" then
                local fresh=boolean(call(watcher.IsEventRegistered,watcher,event))
                if fresh~=nil then eventReceipts[event]=fresh or nil end
            elseif changed then eventReceipts[event]=wanted or nil end
        else eventReceipts[event]=current or nil end
    end
end

local tick
local function stopTick()
    elapsed=0
    if watcher then polling=ownedScript(watcher,"OnUpdate",tick,false,polling==true) end
end
tick=function(_,dt)
    if not finite(dt) or dt<0 then return end
    elapsed=elapsed+dt
    if elapsed<INTERVAL then return end
    elapsed=0
    if not enabled() then AT.RefreshHunterDeadzone();return end
    if preview or not fighting() then stopTick();if not preview then ownedShown(false) end;return end
    paint()
end

local function endPreview()
    if not preview then return end
    endDrag()
    preview=false
    icon:SetFrameStrata("MEDIUM")
    icon:EnableMouse(false)
    ownedShown(false)
end

local function onEvent(_,event,unit)
    if not subscribed or not enabled() then AT.RefreshHunterDeadzone();return end
    if event=="NAME_PLATE_UNIT_ADDED" then
        if not readable(unit,"string") then return end
        local owner=boolean(call(UnitIsUnit,unit,"player"))
        if owner==true then ownPlateUnit=unit
        elseif unit==ownPlateUnit then ownPlateUnit=nil
        else return end
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        if not readable(unit,"string") or unit~=ownPlateUnit then return end
        ownPlateUnit=nil
    elseif event=="PLAYER_ENTERING_WORLD" then
        if hunter() then recoverPersonalPlate() end
    elseif event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_DEAD" then
        stopTick()
        syncEvents(true)
        if not preview then ownedShown(false) end
        return
    end
    AT.RefreshHunterDeadzone()
end

function AT.RefreshHunterDeadzone()
    local isHunter=hunter()
    if not isHunter then endPreview() end
    if not isHunter or not enabled() then
        stopTick()
        syncEvents(false)
        subscribed=nil
        ownPlateUnit=nil
        if icon and not preview then ownedShown(false) end
        return
    end
    ensureIcon()
    if not watcher then
        watcher=CreateFrame("Frame",nil,UIParent)
    end
    eventScriptReceipt=ownedScript(watcher,"OnEvent",onEvent,true,eventScriptReceipt==true)
    syncEvents(true)
    if not subscribed then
        subscribed=true
        recoverPersonalPlate()
    end
    elapsed=0
    if not preview and fighting() then
        polling=ownedScript(watcher,"OnUpdate",tick,true,polling==true)
        if polling then paint() else ownedShown(false) end
    else
        stopTick()
        if not preview then ownedShown(false) end
    end
end

function AT.IsHunterDeadzonePreview()
    return preview==true
end

function AT.SetHunterDeadzonePreview(on)
    if (on==true)==(preview==true) then return end
    if not on then
        endPreview()
        AT.RefreshHunterDeadzone()
        return
    end
    if not hunter() then return end
    ensureIcon()
    preview=true
    stopTick()
    icon:SetFrameStrata("TOOLTIP")
    icon:EnableMouse(true)
    if not subscribed then recoverPersonalPlate() end
    local placed=position()
    if not subscribed then ownPlateUnit=nil end
    ownedShown(placed==true)
end

function AT.InitHunterDeadzone()
    AT.RefreshHunterDeadzone()
end
