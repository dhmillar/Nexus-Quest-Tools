local _, AT = ...
-- Visual-only gathering assistance. Uses only the ordinary values of the
-- native soft-interaction target and its accessible nameplate. Never scans
-- protected minimap tooltips, derives world coordinates, or interacts.
local SOFT = "softinteract"
local watch, marker, probe, activePlate, activeUnit, activeStyle
local sessionPaused, changing, started, elapsed, cvarElapsed = false, false, false, 0, 0
local inWorld=true
local visibleUnits = {}
local styles = {arrow=true,circle=true,triangle=true}
local nativeIDs={}
local nativeCursors = {
    GatherHerbs="herb", Mine="ore",
    Quest="quest", QuestInteract="quest", QuestTurnIn="quest",
    PickLock="loot", LootAll="loot", Pickup="loot",
}
local function ordinary(v)
    if type(issecretvalue)~="function" then return true end
    local ok,s=pcall(issecretvalue,v)
    return ok and s==false
end
local function read(f,...)
    if type(f)~="function" then return nil end
    local ok,v=pcall(f,...)
    if ok and ordinary(v) then return v end
end
local function method(obj,k,...)
    if not ordinary(obj) or not obj then return nil end
    local ok,fn=pcall(function() return obj[k] end)
    if ok and ordinary(fn) then return read(fn,obj,...) end
end
local function notify(s) if AT.Say then AT.Say(s) end end
local function outOfCombat() return read(InCombatLockdown)==false end
local function enabled()
    return AT.db and AT.db.enabled~=false and AT.db.gathererEnabled==true
end
local function lueurLoaded()
    local f=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return read(f,"Lueur")==true
end
local function isGamepad()
    local gamepad=Enum and Enum.InputDeviceInterfaceType and Enum.InputDeviceInterfaceType.Gamepad
    return gamepad~=nil and read(C_InputInterfaceStyle and C_InputInterfaceStyle.GetCurrentStyle)==gamepad
end
local function cget(k)
    local v=read(C_CVar and C_CVar.GetCVar or GetCVar,k)
    return type(v)=="string" and v or type(v)=="number" and tostring(v) or nil
end
local function sameValue(a,b)
    return a==b or a~=nil and b~=nil and tonumber(a)~=nil and tonumber(a)==tonumber(b)
end
local function cset(k,v)
    if not outOfCombat() or type(v)~="string" then return false end
    local f=C_CVar and C_CVar.SetCVar or SetCVar
    if type(f)~="function" then return false end
    changing=true
    local ok=pcall(f,k,v)
    changing=false
    return ok and sameValue(cget(k),v)
end
-- CVar changes are opt-in and transactional. Restore only a value this
-- session owns and that has not since been changed by the game/player/addon.
-- A saved ledger permits repair after a crash without forcing stale values.
local cvars = {
    {"SoftTargetInteract","3"},
    {"SoftTargetInteractRange","15"},
    {"SoftTargetInteractArc","2"},
    {"SoftTargetInteractOnlyInRange","0"},
    {"SoftTargetInteractRangeIsHard","0"},
    {"SoftTargetIconGameObject","1"},
    {"SoftTargetNameplateInteract","1"},
    {"nameplateGameObjectMaxDistance","60",true},
}
local function restore()
    if not AT.db or type(AT.db.gathererCVarRestore)~="table" then started=false;return true end
    if not outOfCombat() or lueurLoaded() or isGamepad() then return false end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return false end
    local ledger=AT.db.gathererCVarRestore
    for _,spec in ipairs(cvars) do
        local k=spec[1]; local row=ledger[k]
        if type(row)=="table" and type(row.original)=="string" and type(row.applied)=="string" then
            local curr=cget(k)
            if curr and not sameValue(curr,row.applied) then ledger[k]=nil
            elseif curr and cset(k,row.original) then ledger[k]=nil end
        else ledger[k]=nil end
    end
    if next(ledger)==nil then AT.db.gathererCVarRestore=nil;started=false;return true end
    return false
end
local function apply()
    if started then return true end
    if not enabled() or not inWorld or not outOfCombat() or lueurLoaded() or isGamepad() then return false end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return false end
    if not restore() then return false end
    if not UIParent or type(UIParent.CreateLine)~="function" or type(SetUnitCursorTexture)~="function"
        or type(UnitIsGameObject)~="function" or not C_NamePlate or type(C_NamePlate.GetNamePlateForUnit)~="function" then
        sessionPaused=true;notify("Gatherer paused: native object highlighting is not available on this client.");return false
    end
    local plan={}
    for _,spec in ipairs(cvars) do
        local current=cget(spec[1])
        if not current then
            sessionPaused=true;notify("Gatherer paused: the client does not expose its required native Interact settings.");return false
        end
        if not sameValue(current,spec[2]) and (not spec[3] or (tonumber(current) or 0)<tonumber(spec[2])) then
            plan[#plan+1]={spec[1],current,spec[2]}
        end
    end
    AT.db.gathererCVarRestore={}
    for _,row in ipairs(plan) do
        AT.db.gathererCVarRestore[row[1]]={original=row[2],applied=row[3]}
        if not cset(row[1],row[3]) then
            sessionPaused=true;restore();notify("Gatherer paused: WoW did not accept a native Interact setting.");return false
        end
    end
    started=true
    return true
end
local function settingsStillOwned()
    if not started then return true end
    for _,spec in ipairs(cvars) do
        local v=cget(spec[1])
        local matches=spec[3] and v and (tonumber(v) or -1)>=tonumber(spec[2]) or sameValue(v,spec[2])
        if not matches then return false end
    end
    return true
end
local function prepareCursor()
    if probe or not UIParent or not SetUnitCursorTexture then return end
    local ok,t=pcall(UIParent.CreateTexture,UIParent,nil,"BACKGROUND")
    if not ok or not t then return end
    probe=t;probe:Hide()
    for k,category in pairs(nativeCursors) do
        for _,prefix in ipairs({"","Unable"}) do
            local path="Interface\\Cursor\\"..prefix..k
            local id=read(GetFileIDFromPath,path)
            if type(id)~="number" or id<=0 then id=read(GetFileIDFromPath,path..".blp") end
            if type(id)=="number" and id>0 then nativeIDs[id]={category,prefix~=""} end
        end
    end
end
-- Cursor classification by documented SetUnitCursorTexture; only readable
-- native cursor art, never tooltips from protected minimap pixels.
local function classifyArt(val)
    if type(val)=="number" then local x=nativeIDs[val];if x then return x[1],x[2] end end
    if type(val)~="string" then return nil end
    local name=val:lower()
    local blocked=name:find("unable",1,true)~=nil
    if name:find("gatherherbs",1,true) then return "herb",blocked end
    if name:find("mine",1,true) then return "ore",blocked end
    if name:find("quest",1,true) then return "quest",blocked end
    if name:find("picklock",1,true) or name:find("lootall",1,true) or name:find("pickup",1,true) then return "loot",blocked end
end
local function classify(unit)
    if read(UnitIsGameObject,unit)~=true then return nil end
    prepareCursor()
    if not probe or read(SetUnitCursorTexture,probe,unit,nil,true,false)~=true then return nil end
    local ok,raw=pcall(probe.GetTexture,probe)
    if not ok or not ordinary(raw) then return nil end
    local atlas
    if type(probe.GetAtlas)=="function" then
        local a,b=pcall(probe.GetAtlas,probe);if not a or not ordinary(b) then return nil end;atlas=b
    end
    local kind,blocked=classifyArt(raw)
    if not kind then kind,blocked=classifyArt(atlas) end
    if kind=="herb" or kind=="ore" then return kind,blocked end
    -- Quest objects are only included on additional opt-in and explicit
    -- native quest relation. Loot cursor is explicit, never guessed by name.
    if AT.db.gathererQuestObjects==true and read(C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest,unit)==true then return "quest",blocked end
    if kind=="loot" and AT.db.gathererLootables==true then return kind,blocked end
end
local function plateFor(unit)
    local p=read(C_NamePlate and C_NamePlate.GetNamePlateForUnit,unit,false)
    if not p or method(p,"IsForbidden")~=false or method(p,"IsShown")~=true then return nil end
    return p
end
local function resolve()
    if read(UnitIsGameObject,SOFT)~=true then return nil end
    local p=plateFor(SOFT)
    if p then return SOFT,p end
    -- Recycled nameplates: accept only a positive native identity match.
    for u in pairs(visibleUnits) do
        if read(UnitIsUnit,u,SOFT)==true and read(UnitIsGameObject,u)==true then
            p=plateFor(u); if p then return u,p end
        end
    end
end
-- Original art: vector-like line textures, no external artwork.
local function segment(frame,x1,y1,x2,y2,thick,r,g,b,a)
    local line=frame:CreateLine(nil,"OVERLAY")
    line:SetStartPoint("CENTER",frame,x1,y1)
    line:SetEndPoint("CENTER",frame,x2,y2)
    line:SetThickness(thick)
    line:SetColorTexture(r,g,b,a)
    return line
end
local function shape(frame,style,size)
    local r,g,b=1,.83,.20
    if style=="circle" then r,g,b=1,.12,.10 elseif style=="triangle" then r,g,b=.24,1,.34 end
    local points={}
    if style=="circle" then
        for i=0,32 do local n=i*math.pi/16;points[#points+1]={math.cos(n)*size*.43,math.sin(n)*size*.43} end
    elseif style=="triangle" then points={{0,size*.47},{-size*.48,-size*.34},{size*.48,-size*.34},{0,size*.47}}
    else points={{-size*.24,size*.08},{0,-size*.26},{size*.24,size*.08}} end
    local width=style=="arrow" and 4 or 3
    -- Dark edging plus luminous broad stroke; solid readable core.
    for i=1,#points-1 do local a,c=points[i],points[i+1];segment(frame,a[1],a[2],c[1],c[2],width+6,r,g,b,.16) end
    for i=1,#points-1 do local a,c=points[i],points[i+1];segment(frame,a[1],a[2],c[1],c[2],width+2,.06,.08,.05,.92) end
    for i=1,#points-1 do local a,c=points[i],points[i+1];segment(frame,a[1],a[2],c[1],c[2],width,r,g,b,1) end
    if style=="arrow" then
        segment(frame,0,size*.42,0,-size*.16,10,r,g,b,.18)
        segment(frame,0,size*.42,0,-size*.16,6,.05,.06,.06,1)
        segment(frame,0,size*.42,0,-size*.16,4,r,g,b,1)
    end
end
function AT.GetGathererStyle()
    local key=AT.db and AT.db.gathererStyle
    return ordinary(key) and styles[key] and key or "arrow"
end
function AT.CreateGathererPreview(owner,key)
    if not styles[key] or not owner then return nil end
    local frame=CreateFrame("Frame",nil,owner)
    frame:SetSize(56,56);frame:EnableMouse(false)
    if not frame.CreateLine or not pcall(shape,frame,key,49) then frame:Hide();return nil end
    return frame
end
local function hide()
    if marker and activePlate then
        pcall(marker.Hide,marker)
        if outOfCombat() then pcall(marker.ClearAllPoints,marker) end
    end
    activePlate,activeUnit,activeStyle=nil,nil,nil
end
local function show(unit,p,blocked)
    local key=AT.GetGathererStyle()
    if not marker then
        marker=CreateFrame("Frame",nil,UIParent)
        marker:SetSize(84,84);marker:EnableMouse(false);marker:Hide()
        marker.art={}
    end
    if activePlate~=p or activeUnit~=unit or activeStyle~=key then
        local ok=pcall(function()
            marker:Hide();marker:ClearAllPoints();marker:SetParent(p)
            marker:SetPoint("CENTER",p,"CENTER",0,key=="arrow" and 42 or 0)
            local level=method(p,"GetFrameLevel")
            if type(level)=="number" then marker:SetFrameLevel(level+1) end
            if not marker.art[key] then
                local f=CreateFrame("Frame",nil,marker);f:SetAllPoints(marker);f:EnableMouse(false);shape(f,key,key=="arrow" and 54 or 76);marker.art[key]=f
            end
            for k,f in pairs(marker.art) do f:SetShown(k==key) end
        end)
        if not ok then marker:Hide();marker:ClearAllPoints();hide();return end
        activePlate,activeUnit,activeStyle=p,unit,key
    end
    local inRange=read(UnitIsInInteractRange,unit)
    marker:SetAlpha(blocked and .32 or inRange==false and .58 or .95)
    marker:Show()
end
local function evaluate()
    if not enabled() or not inWorld or sessionPaused or lueurLoaded() or isGamepad() or not outOfCombat() or not started then hide();return end
    local u,p=resolve()
    if not u then hide();return end
    local k,blocked=classify(u)
    if not k then hide();return end
    show(u,p,blocked)
end
local function tick(_,dt)
    elapsed=elapsed+dt;cvarElapsed=cvarElapsed+dt
    if not enabled() or not inWorld or sessionPaused or lueurLoaded() or isGamepad() then
        hide(); if sessionPaused or not enabled() then watch:SetScript("OnUpdate",nil) end
        return
    end
    if not outOfCombat() then hide();return end
    if cvarElapsed>=.50 then
        cvarElapsed=0
        if not started then apply()
        elseif not settingsStillOwned() and not changing then
            sessionPaused=true;hide();restore();watch:SetScript("OnUpdate",nil);notify("Gatherer paused because another setting changed. Toggle Gatherer to restart.");return
        end
    end
    if elapsed>=.12 then elapsed=0;evaluate() end
    if activePlate and activeStyle=="arrow" then
        local t=read(GetTime)
        if type(t)=="number" then
            local ok=pcall(function()
                marker:ClearAllPoints();marker:SetPoint("CENTER",activePlate,"CENTER",0,42+9*math.sin(t*6))
            end);if not ok then hide() end
        end
    elseif activePlate and activeStyle=="triangle" then
        local t=read(GetTime)
        if type(t)=="number" and marker.art.triangle then marker.art.triangle:SetAlpha(.78+.22*math.sin(t*4)) end
    end
end
function AT.SetGathererStyle(key)
    if not AT.db or not ordinary(key) or not styles[key] then return false end
    AT.db.gathererStyle=key;hide();evaluate();return true
end
function AT.RefreshGatherer(reset)
    if not watch or not AT.db then return end
    if reset then sessionPaused=false end
    hide()
    if not enabled() then watch:SetScript("OnUpdate",nil);restore();return end
    if lueurLoaded() then
        watch:SetScript("OnUpdate",nil)
        if reset then notify("Gatherer is paused while Lueur is loaded. Disable Lueur in AddOns and restart WoW to prevent duplicate markers.") end
        return
    end
    watch:SetScript("OnUpdate",tick)
    if not sessionPaused then apply();evaluate() end
end
function AT.InitGatherer()
    if watch then return end
    watch=CreateFrame("Frame")
    watch:SetScript("OnEvent",function(_,event,unit)
        -- The soft-interact event carries restricted GUIDs: ignore them.
        if event=="CVAR_UPDATE" then
            if not changing and not enabled() and AT.db and AT.db.gathererCVarRestore then restore() end
            return
        elseif event=="NAME_PLATE_UNIT_ADDED" and ordinary(unit) and type(unit)=="string" and unit:match("^nameplate%d+$") then
            if not enabled() or read(UnitIsGameObject,unit)~=true then return end
            visibleUnits[unit]=plateFor(unit) or true
        elseif event=="NAME_PLATE_UNIT_REMOVED" and ordinary(unit) and type(unit)=="string" then
            local old=visibleUnits[unit];visibleUnits[unit]=nil
            if not old then return end
            if unit==activeUnit or old==activePlate or activePlate and method(activePlate,"IsShown")~=true then hide() end
            return
        elseif event=="PLAYER_LOGOUT" then hide();restore();return
        elseif event=="PLAYER_LEAVING_WORLD" then inWorld=false;visibleUnits={};hide();return
        elseif event=="PLAYER_REGEN_DISABLED" then hide();return
        elseif event=="PLAYER_ENTERING_WORLD" then inWorld=true;AT.RefreshGatherer();return
        elseif event=="PLAYER_REGEN_ENABLED" or event=="INPUT_INTERFACE_STYLE_CHANGED" then AT.RefreshGatherer();return
        end
        if enabled() and not sessionPaused then evaluate() else hide() end
    end)
    for _,event in ipairs({"PLAYER_SOFT_INTERACT_CHANGED","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT","INPUT_INTERFACE_STYLE_CHANGED","CVAR_UPDATE"}) do pcall(watch.RegisterEvent,watch,event) end
    AT.RefreshGatherer()
end
