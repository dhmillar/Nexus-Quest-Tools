local _,AT=...
local driver,watching,paper
local displays,items,requested={},{},{}
local revision,queued=0,false
local supportedBuilds={ [71139]=true,[71309]=true,[71346]=true }
-- Names, positions and native inventory IDs are checked against the active
-- stock paper doll. Cosmetic/stack counters (shirt/tabard/ammo) are not gear.
local slots={
    {"HeadSlot","left"},{"NeckSlot","left"},{"ShoulderSlot","left"},{"BackSlot","left"},
    {"ChestSlot","left"},{"WristSlot","left"},
    {"HandsSlot","right"},{"WaistSlot","right"},{"LegsSlot","right"},{"FeetSlot","right"},
    {"Finger0Slot","right"},{"Finger1Slot","right"},{"Trinket0Slot","right"},{"Trinket1Slot","right"},
    {"MainHandSlot","bottom"},{"SecondaryHandSlot","bottom"},{"RangedSlot","bottom"},
}
-- Exact item equipLoc, not merely the physical slot. These ordinary armor
-- categories have permanent Forever recipes: 7771/7748/7457/13887/7863.
local armorTargets={
    BackSlot={INVTYPE_CLOAK=true},
    ChestSlot={INVTYPE_CHEST=true,INVTYPE_ROBE=true},
    WristSlot={INVTYPE_WRIST=true}, HandsSlot={INVTYPE_HAND=true}, FeetSlot={INVTYPE_FEET=true},
}
-- Axes, maces, swords, polearms, staves, daggers: ordinary melee only.
-- Prospecting/fishing, wands, thrown, shields and held-in-offhand are not
-- assumed to use a melee enchant. Shield 13378 has its own exact target.
local melee={ [0]=true,[1]=true,[4]=true,[5]=true,[6]=true,[7]=true,[8]=true,[10]=true,[15]=true }
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function own(v) if plain(v) then return v end end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f,g=pcall(fn,...)
    if ok then return own(a),own(b),own(c),own(d),own(e),own(f),own(g) end
end
local function field(t,k) if plain(t) and type(t)=="table" then return own(t[k]) end end
local function integer(v,hi) return type(v)=="number" and v>=1 and v<=hi and v%1==0 end
local function text(v) return type(v)=="string" and v~="" and #v<=1024 end
local function shown(f) return f and safe(f.IsVisible,f)==true end
local function combat() return safe(InCombatLockdown)==true end
local function toggles()
    local d=AT.db
    return d and d.enabled==true and d.characterGearILVL==true,
           d and d.enabled==true and d.characterShowEnchants==true
end
local function knownRules()
    local version,build=safe(GetBuildInfo)
    return version=="1.60.1" and supportedBuilds[tonumber(build)]==true
end
local function itemPayload(link)
    if not text(link) then return end
    local payload=link:match("|Hitem:([^|]+)|h")
    if not payload then return end
    local id=tonumber(payload:match("^(%d+)"))
    if not integer(id,2147483647) then return end
    -- Require a real payload field delimiter after enchant. Bare preview
    -- links and malformed fields are not evidence of an absent enchant.
    local raw=payload:match("^%d+:([^:]*):")
    local enchant=raw=="" and 0 or raw and raw:match("^%d+$") and tonumber(raw) or nil
    return id,enchant
end
local function norm(s)
    if not text(s) then return end
    local out=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s+",""):gsub("%s+$","")
    if out~="" then return out end
end
local function noteFont(parent,sz)
    local label=parent:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    local file=safe(label.GetFont,label)
    if file and label.SetFont then label:SetFont(file,sz,"OUTLINE") end
    if label.SetNonSpaceWrap then label:SetNonSpaceWrap(false) end
    return label
end
local function make(slot)
    local overlay=CreateFrame("Frame",nil,UIParent)
    overlay:EnableMouse(false)
    overlay:SetFrameStrata("DIALOG")
    overlay:SetFrameLevel(1)
    overlay:SetPoint("TOPLEFT",slot,"TOPLEFT",0,0)
    overlay:SetPoint("BOTTOMRIGHT",slot,"BOTTOMRIGHT",0,0)
    local badge=overlay:CreateTexture(nil,"ARTWORK")
    badge:SetColorTexture(.018,.020,.026,.91)
    badge:SetSize(28,13);badge:SetPoint("BOTTOM",overlay,"BOTTOM",0,2)
    local value=noteFont(overlay,11)
    value:SetPoint("CENTER",badge,"CENTER",0,.5);value:SetTextColor(1,.86,.55)
    local detail=noteFont(overlay,10)
    local secondary=noteFont(overlay,9)
    detail:SetWordWrap(true);secondary:SetWordWrap(true)
    if detail.SetMaxLines then detail:SetMaxLines(2);secondary:SetMaxLines(2) end
    overlay:Hide()
    return {frame=overlay,value=value,badge=badge,detail=detail,secondary=secondary,slot=slot}
end
local function hide()
    for _,ui in pairs(displays) do ui.frame:Hide() end
end
local function visibleSlot(token)
    local slot=_G["Character"..token]
    if not shown(slot) then return end
    local id=safe(slot.GetID,slot)
    local native=safe(GetInventorySlotInfo,token)
    if integer(id,40) and (native==nil or native==id) then return slot,id end
end
local function scaleFor(slot)
    local source=safe(slot.GetEffectiveScale,slot)
    local dest=safe(UIParent and UIParent.GetEffectiveScale,UIParent)
    local ratio=type(source)=="number" and type(dest)=="number" and dest>0 and source/dest
    if ratio and ratio>=.3 and ratio<=3 then return ratio end
    return 1
end
local function setup(ui,side,dual)
    local f=ui.frame
    f:SetScale(scaleFor(ui.slot))
    ui.detail:ClearAllPoints();ui.secondary:ClearAllPoints()
    if side=="bottom" then
        -- Native weapon buttons are only six pixels apart. Give each its
        -- own above-slot two-line lane instead of crossing a neighbor.
        local w=safe(ui.slot.GetWidth,ui.slot)
        w=type(w)=="number" and math.max(27,math.min(52,w+3)) or 41
        ui.detail:SetSize(w,22)
        ui.secondary:SetSize(w,22)
        ui.detail:SetJustifyH("CENTER");ui.secondary:SetJustifyH("CENTER")
        ui.detail:SetPoint("BOTTOM",f,"TOP",0,dual and 20 or 1)
        ui.secondary:SetPoint("BOTTOM",f,"TOP",0,1)
    else
        local left=side=="left"
        local a,b,x=left and "LEFT" or "RIGHT",left and "RIGHT" or "LEFT",left and 5 or -5
        local head,hand=CharacterHeadSlot,CharacterHandsSlot
        local insideL=safe(head and head.GetRight,head)
        local insideR=safe(hand and hand.GetLeft,hand)
        local available=type(insideL)=="number" and type(insideR)=="number" and insideR>insideL and math.floor((insideR-insideL)/2-6)
        local width=available and math.max(33,math.min(99,available)) or 99
        ui.detail:SetSize(width,22);ui.secondary:SetSize(width,13)
        ui.detail:SetJustifyH(a);ui.secondary:SetJustifyH(a)
        ui.detail:SetPoint(a,f,b,x,dual and 5 or 0)
        ui.secondary:SetPoint(a,f,b,x,-8)
    end
end
local function eligible(token,link,iLevel)
    if not iLevel then return false end -- native item metadata is not ready
    local _,_,_,inventory,_,class,sub=safe(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
    local bucket=armorTargets[token]
    if bucket and bucket[inventory] and class==4 then
        if token=="BackSlot" then return sub==0 or sub==1 end
        return sub==1 or sub==2 or sub==3 or sub==4
    end
    if token=="SecondaryHandSlot" and inventory=="INVTYPE_SHIELD" then return class==4 and sub==6 end
    if class==2 and melee[sub] then
        if token=="MainHandSlot" then return inventory=="INVTYPE_WEAPON" or inventory=="INVTYPE_2HWEAPON" or inventory=="INVTYPE_WEAPONMAINHAND" end
        if token=="SecondaryHandSlot" then return inventory=="INVTYPE_WEAPON" or inventory=="INVTYPE_WEAPONOFFHAND" end
    end
    return false
end
local socketTypes={"RED","YELLOW","BLUE","META","PRISMATIC","COGWHEEL","HYDRAULIC"}
local function emptySocket(caption)
    for _,kind in ipairs(socketTypes) do
        if caption==own(_G["EMPTY_SOCKET_"..kind]) then return true end
    end
    return false
end
local function enchantData(slot,id)
    -- Pull the real equipped item's structured data; never touch a visible
    -- or hidden GameTooltip or compare arbitrary green text.
    local info=safe(C_TooltipInfo and C_TooltipInfo.GetInventoryItem,"player",slot)
    local lines,reported=field(info,"lines"),field(info,"id")
    if type(lines)~="table" or (reported~=nil and reported~=id) then return end
    local kinds=Enum and Enum.TooltipDataLineType
    local ench,gem=field(kinds,"ItemEnchantmentPermanent"),field(kinds,"GemSocket")
    local label,n
    for i=1,math.min(#lines,64) do
        local line=field(lines,i)
        local kind=field(line,"type")
        local value=norm(field(line,"leftText"))
        if value and ench~=nil and kind==ench then
            label=label or value
        elseif value and gem~=nil and kind==gem and emptySocket(value) then
            n=(n or 0)+1
        end
    end
    return label,(n and n<=4) and n or nil
end
local function liveItemLevel(slot,link)
    local level
    local at=safe(ItemLocation and ItemLocation.CreateFromEquipmentSlot,ItemLocation,slot)
    if at then level=safe(C_Item and C_Item.GetCurrentItemLevel,at) end
    if not integer(level,9999) then level=safe(C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,link) end
    if integer(level,9999) then return level end
end
local function paint()
    local checkLevel,checkDetail=toggles()
    if not (checkLevel or checkDetail) or not shown(paper) or combat() then hide();return end
    local rules=checkDetail and knownRules()
    local oldItems=items
    items={}
    for _,known in ipairs(slots) do
        local token,side=known[1],known[2]
        local button,slot=visibleSlot(token)
        local ui=displays[token]
        if ui and ui.slot~=button then ui.frame:Hide();ui=nil;displays[token]=nil end
        local link=slot and safe(GetInventoryItemLink,"player",slot)
        local id,enchant=itemPayload(link)
        local iLevel,label,gems,missing
        if id then
            items[id]=true
            if checkLevel or rules then iLevel=liveItemLevel(slot,link) end
            if checkDetail then
                label,gems=enchantData(slot,id)
                if not label and enchant and enchant>0 then label=("Enchant #%d"):format(enchant) end
                if not label and enchant==0 and rules and eligible(token,link,iLevel) then
                    label,missing="Missing Enchant",true
                end
            end
            local c=C_Item
            if not iLevel and (checkLevel or rules) and not requested[id]
                and safe(c and c.IsItemDataCachedByID,id)==false and c and type(c.RequestLoadItemDataByID)=="function" then
                requested[id]=true
                safe(c.RequestLoadItemDataByID,id)
            end
        end
        local badge=checkLevel and iLevel
        if badge or label or gems then
            if not ui then ui=make(button);displays[token]=ui end
            local gemText=gems and (gems==1 and "Missing Gem" or ("Missing Gem x%d"):format(gems))
            local dual=label~=nil and gemText~=nil
            local hostWidth=safe(CharacterFrameLeftPaneHost and CharacterFrameLeftPaneHost.GetWidth,CharacterFrameLeftPaneHost)
            local signature=(side or "")..":"..tostring(dual)..":"..tostring(scaleFor(button))..":"..tostring(hostWidth)
            if ui.layout~=signature then setup(ui,side,dual);ui.layout=signature end
            ui.value:SetText(badge and tostring(badge) or "")
            ui.badge:SetShown(not not badge);ui.value:SetShown(not not badge)
            ui.detail:SetText(label or gemText or "")
            ui.detail:SetTextColor((missing or not label) and 1 or .72,(missing or not label) and .57 or .91,(missing or not label) and .37 or .84)
            ui.detail:SetShown(not not (label or gemText))
            ui.secondary:SetText(dual and gemText or "")
            ui.secondary:SetTextColor(1,.57,.37);ui.secondary:SetShown(dual)
            ui.frame:Show()
        elseif ui then ui.frame:Hide() end
    end
    for id in pairs(oldItems) do if not items[id] then requested[id]=nil end end
end
local function queue()
    if not watching or not shown(paper) or queued then return end
    if not (C_Timer and C_Timer.After) then paint();return end
    local rev=revision
    queued=true
    C_Timer.After(0,function()
        if rev~=revision then return end
        queued=false;paint()
    end)
end
local hooked=setmetatable({},{__mode="k"})
local function attach()
    local panel=PaperDollFrame
    if panel~=paper then paper=panel;hide() end
    if panel and not hooked[panel] and type(panel.HookScript)=="function" then
        panel:HookScript("OnShow",queue)
        panel:HookScript("OnHide",function()
            if paper==panel and watching then
                revision=revision+1;queued=false;hide()
            end
        end)
        hooked[panel]=true
    end
end
function AT.RefreshCharacterGear()
    local checkLevel,checkDetail=toggles()
    if not checkLevel and not checkDetail then
        if watching then
            watching=false;revision=revision+1;queued=false
            driver:UnregisterAllEvents();hide();items,requested={},{}
        end
        return
    end
    if not driver then
        driver=CreateFrame("Frame")
        driver:SetScript("OnEvent",function(_,event,itemID,ok)
            if event=="ADDON_LOADED" then
                if PaperDollFrame~=paper then attach();queue() end
                return
            end
            if event=="ITEM_DATA_LOAD_RESULT" or event=="GET_ITEM_INFO_RECEIVED" then
                if not (plain(itemID) and plain(ok) and items[itemID] and ok~=false) then return end
            elseif event=="PLAYER_REGEN_DISABLED" then hide();return end
            queue()
        end)
    end
    if not watching then
        watching=true
        for _,event in ipairs({"ADDON_LOADED","PLAYER_EQUIPMENT_CHANGED","ITEM_DATA_LOAD_RESULT","GET_ITEM_INFO_RECEIVED",
            "PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
            pcall(driver.RegisterEvent,driver,event)
        end
    end
    attach()
    paint()
end
