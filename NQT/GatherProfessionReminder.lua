local _, AT = ...
-- Read-only profession tracking reminder. The player activates tracking
-- through Blizzard's spellbook/minimap; this module never changes it.
local HERB, ORE = 2383, 2580
local watch, panel, slots, activeEvents
local inWorld, controlLost = true, false
local retryTicket=0
local displayedHerb, displayedOre
local events = {
    "MINIMAP_UPDATE_TRACKING", "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE",
    "VARIABLES_LOADED", "CVAR_UPDATE", "GAME_RULES_CHANGED",
    "SKILL_LINES_CHANGED", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
    "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
    "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "ZONE_CHANGED_NEW_AREA",
}
local function ordinary(value)
    if type(issecretvalue)~="function" then return true end
    local ok,secret=pcall(issecretvalue,value)
    return ok and secret==false
end
local function read(fn,...)
    if not ordinary(fn) or type(fn)~="function" then return nil,false end
    local ok,value=pcall(fn,...)
    if not ok or not ordinary(value) then return nil,false end
    return value,true
end
local function field(t,key)
    if not ordinary(t) or type(t)~="table" then return nil,false end
    local ok,value=pcall(function() return t[key] end)
    if not ok or not ordinary(value) then return nil,false end
    return value,true
end
local function positiveInteger(n)
    return ordinary(n) and type(n)=="number" and n>0 and n<math.huge and n%1==0
end
local function enabled()
    local db=AT.db
    local global=field(db,"enabled")
    local selected=field(db,"gathererFindProfessions")
    return global==true and selected==true
end
local function isKnown(id)
    local book=C_SpellBook
    local getKnown=field(book,"IsSpellKnown")
    local spellBank=field(Enum,"SpellBookSpellBank")
    local playerBank=field(spellBank,"Player")
    if type(getKnown)=="function" and ordinary(playerBank) and type(playerBank)=="number" then
        return read(getKnown,id,playerBank)==true
    end
    -- A missing or unavailable native reader never guesses learned state.
    return false
end
local function clear()
    if panel and (displayedHerb or displayedOre) then panel:Hide() end
    displayedHerb,displayedOre=nil,nil
end
local function ensurePanel()
    if panel then return end
    panel=CreateFrame("Frame",nil,UIParent)
    panel:SetSize(160,66)
    panel:SetPoint("CENTER",UIParent,"CENTER",0,126)
    panel:SetFrameStrata("MEDIUM")
    panel:SetClampedToScreen(true)
    panel:EnableMouse(false)
    local bg=panel:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(.055,.042,.025,.83)
    local heading=panel:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    heading:SetPoint("TOP",panel,"TOP",0,-5)
    heading:SetText("Enable gathering tracking")
    heading:SetTextColor(1,.79,.35)
    slots={}
    for i,id in ipairs({HERB,ORE}) do
        local cell=CreateFrame("Frame",nil,panel)
        cell:SetSize(140,38)
        cell:EnableMouse(false)
        local icon=cell:CreateTexture(nil,"ARTWORK")
        icon:SetSize(34,34)
        icon:SetPoint("LEFT",cell,"LEFT",7,0)
        icon:SetTexCoord(.08,.92,.08,.92)
        local label=cell:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        label:SetPoint("LEFT",icon,"RIGHT",6,0)
        label:SetWidth(92)
        label:SetJustifyH("LEFT")
        label:SetText(i==1 and "Find Herbs" or "Find Minerals")
        slots[id]={cell=cell,icon=icon}
        cell:Hide()
    end
    panel:Hide()
end
local function display(herbTexture,oreTexture)
    if herbTexture==displayedHerb and oreTexture==displayedOre then return end
    if not herbTexture and not oreTexture then clear();return end
    ensurePanel()
    -- A refused native texture assignment must not discard the other
    -- independently verified reminder. Keep unchanged art untouched.
    local function accepted(id,texture,previous)
        if not texture or texture==previous then return texture end
        local icon=slots[id].icon
        local result,ok=read(icon.SetTexture,icon,texture)
        if ok and result==true then return texture end
        return nil
    end
    herbTexture=accepted(HERB,herbTexture,displayedHerb)
    oreTexture=accepted(ORE,oreTexture,displayedOre)
    if herbTexture==displayedHerb and oreTexture==displayedOre then return end
    if not herbTexture and not oreTexture then clear();return end
    panel:Hide()
    local both=herbTexture~=nil and oreTexture~=nil
    panel:SetWidth(both and 306 or 160)
    for i,id in ipairs({HERB,ORE}) do
        local texture=id==HERB and herbTexture or id==ORE and oreTexture
        local slot=slots[id]
        slot.cell:Hide()
        if texture then
            slot.cell:ClearAllPoints()
            slot.cell:SetPoint("TOP",panel,"TOP",both and (i==1 and -75 or 75) or 0,-22)
            slot.cell:Show()
        end
    end
    displayedHerb,displayedOre=herbTexture,oreTexture
    panel:Show()
end
local function scan()
    -- Exact learned spells plus a positive ordinary inactive tracking row.
    -- Unknown, ambiguous, or incomplete native snapshots do not prompt.
    local herb,ore=isKnown(HERB),isKnown(ORE)
    if not herb and not ore then return end
    local api=C_Minimap
    local getCount=field(api,"GetNumTrackingTypes")
    local getInfo=field(api,"GetTrackingInfo")
    local getFilter=field(api,"GetTrackingFilter")
    local n=read(getCount)
    if not positiveInteger(n) or n>128 or type(getInfo)~="function" then return end
    local ht,ot,ha,oa,hu,ou
    for i=1,n do
        local row,ok=read(getInfo,i)
        if not ok or type(row)~="table" then return end
        local id,idOK=field(row,"spellID")
        if not idOK then return end
        if id==nil and type(getFilter)=="function" then
            local filter,filterOK=read(getFilter,i)
            if not filterOK or type(filter)~="table" then return end
            id,idOK=field(filter,"spellID")
            if not idOK then return end
        end
        if (id==HERB and herb) or (id==ORE and ore) then
            local active,activeOK=field(row,"active")
            local texture,textureOK=field(row,"texture")
            local inactive=activeOK and active==false and textureOK and positiveInteger(texture)
            if id==HERB then
                if activeOK and active==true then ha=true
                elseif inactive then if ht and ht~=texture then hu=true end;ht=texture
                else hu=true end
            else
                if activeOK and active==true then oa=true
                elseif inactive then if ot and ot~=texture then ou=true end;ot=texture
                else ou=true end
            end
        end
    end
    if not rawequal(api,C_Minimap) or not rawequal(getCount,field(api,"GetNumTrackingTypes"))
        or not rawequal(getInfo,field(api,"GetTrackingInfo")) or not rawequal(getFilter,field(api,"GetTrackingFilter")) then return end
    if ha or hu then ht=nil end
    if oa or ou then ot=nil end
    return ht,ot
end
local function trackingAllowed()
    -- Stock minimap tracking is hidden under this native game rule.
    local rules=field(Enum,"GameRule")
    local disabled=field(rules,"IngameTrackingDisabled")
    local isActive=field(C_GameRules,"IsGameRuleActive")
    return type(disabled)=="number" and read(isActive,disabled)==false
end
local function refresh()
    if not enabled() or not inWorld or controlLost or read(UnitOnTaxi,"player")~=false
        or read(UnitIsDeadOrGhost,"player")~=false or not trackingAllowed() then clear();return end
    local herb,ore=scan()
    display(herb,ore)
end
local function cancelRetry() retryTicket=retryTicket+1 end
local function taxiRetry()
    cancelRetry()
    local ticket=retryTicket
    local after=field(C_Timer,"After")
    if type(after)~="function" then return end
    local function again(left)
        if left<=0 or ticket~=retryTicket or not enabled() or not inWorld or controlLost then return end
        pcall(after,.5,function()
            if ticket~=retryTicket or not enabled() or not inWorld or controlLost then return end
            refresh()
            if read(UnitOnTaxi,"player")==true then again(left-1) end
        end)
    end
    if read(UnitOnTaxi,"player")==true then again(3) end
end
function AT.RefreshGatherProfessionReminder()
    if not watch then return end
    local want=enabled()
    if want~=activeEvents then
        if not want then cancelRetry() end
        activeEvents=want
        for _,event in ipairs(events) do
            local fn=want and watch.RegisterEvent or watch.UnregisterEvent
            pcall(fn,watch,event)
        end
    end
    refresh()
end
function AT.InitGatherProfessionReminder()
    if watch then AT.RefreshGatherProfessionReminder();return end
    watch=CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_ENTERING_WORLD")
    watch:RegisterEvent("PLAYER_LEAVING_WORLD")
    watch:RegisterEvent("PLAYER_LOGOUT")
    watch:SetScript("OnEvent",function(_,event,key)
        -- Match stock tracking wakeups without inspecting CVar values.
        if event=="CVAR_UPDATE" and (not ordinary(key) or key~="minimapTrackedInfov4") then return end
        if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" then inWorld=false;cancelRetry();clear();return end
        if event=="PLAYER_ENTERING_WORLD" then inWorld=true;controlLost=false;cancelRetry()
        elseif event=="PLAYER_CONTROL_LOST" then controlLost=true;cancelRetry()
        elseif event=="PLAYER_CONTROL_GAINED" then controlLost=false end
        refresh()
        if event=="PLAYER_CONTROL_GAINED" then taxiRetry() end
    end)
    AT.RefreshGatherProfessionReminder()
end
