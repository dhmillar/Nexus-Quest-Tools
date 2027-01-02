local _, AT = ...
local preferredRole={}
local panel,minimapButton,checks,status,primaryChoice,targetStatus
local settingsSearchBuild
local updateMinimap,minimapHiddenByUs,minimapLayoutDirty
local deadzonePreviewButton, deadzonePreviewHint, buffPreviewButton, buffScaleText, warlockStoneButton, hunterAspectButton
local rankUpdateButton
local ammoPreviewButton
local gatherStyleButtons={}
local gatherFeedStatus
function AT.RefreshGathererFeedStatus()
    if gatherFeedStatus and gatherFeedStatus:IsVisible() and AT.GetGathererFeedStatus then
        gatherFeedStatus:SetText((AT.GetGathererFeedStatus()))
        if checks and checks.gathererObjectFeed and AT.GetGathererFeedChoice then
            checks.gathererObjectFeed:SetChecked(AT.GetGathererFeedChoice())
        end
    end
end
local killShapeButtons={}
local gatherColorSwatches={}
local stoneNames={off="Off",spellstone="Spellstone",firestone="Firestone"}
local titleColor={.97,.81,.50}
local function raidMarkerIcon(id)
    if type(id)=="number" and id>=1 and id<=8 and id%1==0 then
        return "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_"..id..":18:18:0:0|t"
    end
    return ""
end
local poisonPreviewButton,dispelChoice
local function controlY(y) return -73+math.floor(y*1.18) end

-- Scale the lettering, not the layout or mouse targets.
local function settingsFontSize(points) return math.floor(points * .8 + .5) end
local function settingsFont(region,points)
    region:SetFont(STANDARD_TEXT_FONT or "Fonts/FRIZQT__.TTF",settingsFontSize(points),"")
end
function AT.ScaleSettingsInput(input)
    if not input.GetFont then return end
    local font,size,flags=input:GetFont()
    if font and type(size)=="number" then input:SetFont(font,settingsFontSize(size),flags or "") end
end

local function ordinaryQuestID(value)
    return (not issecretvalue or not issecretvalue(value)) and type(value)=="number"
        and value>0 and value<=2147483647 and value%1==0 and value or nil
end
local function questTitle(id)
    id=ordinaryQuestID(id)
    local getter=C_QuestLog and C_QuestLog.GetTitleForQuestID
    if not id or type(getter)~="function" then return end
    local ok,title=pcall(getter,id)
    if ok and (not issecretvalue or not issecretvalue(title)) and type(title)=="string" and title~="" then return title end
end
function AT.RefreshShiftChecks()
    if not checks or not AT.GetSmartShiftPreference then return end
    local chosen=AT.GetSmartShiftPreference()
    if checks.smartShiftBear then checks.smartShiftBear:SetChecked(chosen=="bear") end
    if checks.smartShiftCat then checks.smartShiftCat:SetChecked(chosen=="cat") end
    if checks.smartShiftIcon and AT.SmartShiftIconEnabled then checks.smartShiftIcon:SetChecked(AT.SmartShiftIconEnabled()) end
end
local function refreshPanel()
    if not panel or not panel:IsShown() then return end
    if (minimapHiddenByUs or minimapLayoutDirty) and updateMinimap then updateMinimap(nil,minimapHiddenByUs and "recovery" or "layout") end
    for key, check in pairs(checks) do
        if key=="gathererObjectFeed" and AT.GetGathererFeedChoice then
            check:SetChecked(AT.GetGathererFeedChoice())
            AT.RefreshGathererFeedStatus()
        else check:SetChecked(AT.db[key]) end
        local subDungeon = key == "dungeonMapMinimap" or key == "dungeonPositionAutoOpen" or key == "dungeonPositionShowSelf" or key == "dungeonPositionShowParty"
        check:SetEnabled(key == "enabled" or AT.db.enabled and (not subDungeon or AT.db.dungeonPositionEnabled == true)
            and (key ~= "bossMarkPing" or AT.db.bossAutoMark == true))
    end
    AT.RefreshShiftChecks()
    if checks.playerILVLFloating then
        local active=AT.db.enabled and AT.db.playerILVLEnabled
        checks.playerILVLFloating:SetEnabled(not not active)

    end
    if rankUpdateButton then
        rankUpdateButton:SetEnabled(AT.db.enabled==true and type(AT.UpdateHighestRankSpells)=="function")
    end
    if AT.GetKillToLevelShape then
        local shape=AT.GetKillToLevelShape()
        for key,b in pairs(killShapeButtons) do b:SetNQTSelected(shape==key);b:SetEnabled(AT.db.enabled~=false) end
    end
    if AT.GetGathererStyle then
        local style=AT.GetGathererStyle()
        for key,b in pairs(gatherStyleButtons) do b:SetNQTSelected(style==key);b:SetEnabled(AT.db.enabled~=false) end
        if AT.GetGathererColor then
            for key,swatch in pairs(gatherColorSwatches) do local r,g,b=AT.GetGathererColor(key);swatch:SetColorTexture(r,g,b,1) end
        end
    end
    if deadzonePreviewButton then
        local preview = AT.IsHunterDeadzonePreview and AT.IsHunterDeadzonePreview()
        deadzonePreviewButton:SetText(preview and "Done Moving" or "Preview / Move")
        deadzonePreviewHint:SetShown(preview == true)
    end
    if ammoPreviewButton then
        ammoPreviewButton:SetText(AT.HunterAmmo and AT.HunterAmmo.IsPreview() and "Done Moving" or "Preview / Move")
    end
    if buffPreviewButton then
        buffPreviewButton:SetText(AT.IsSmartBuffPreview and AT.IsSmartBuffPreview() and "Done Moving" or "Preview / Move")
    end
    if hunterAspectButton then
        local key=AT.GetSmartBuffHunterAspect and AT.GetSmartBuffHunterAspect() or "hawk"
        hunterAspectButton:SetText("Smart Buff aspect: "..(key=="beast" and "Beast" or "Hawk"))
    end
    if warlockStoneButton then
        local key=AT.GetSmartBuffWarlockStone and AT.GetSmartBuffWarlockStone() or "off"
        warlockStoneButton:SetText("Weapon stone: "..(stoneNames[key] or "Off"))
    end
    if dispelChoice then
        local active=AT.GetSmartDebuffLeft and AT.GetSmartDebuffLeft()
        dispelChoice:SetText("Combat left-click: "..(active or "Unavailable"))
    end
    if poisonPreviewButton then poisonPreviewButton:SetText(AT.IsSmartDebuffPreview and AT.IsSmartDebuffPreview() and "Done Moving" or "Preview / Move") end
    if buffScaleText and AT.GetSmartBuffAppearance then
        buffScaleText:SetText(('%d%%'):format(math.floor(AT.GetSmartBuffAppearance()*100+.5)))
    end
    if primaryChoice and AT.GetPrimaryMarker and AT.MarkerNames then
        local marker=AT.GetPrimaryMarker()
        local name=AT.MarkerNames[marker]
        if name then primaryChoice:SetText("Primary marker: "..raidMarkerIcon(marker).." "..name) end
        primaryChoice:SetEnabled(AT.db.enabled~=false)
    end
    if targetStatus then
        local name=AT.GetTargetName and AT.GetTargetName()
        targetStatus:SetText(name and name~="" and ("Saved target: "..name..(AT.IsPartialTarget and AT.IsPartialTarget() and " (partial)" or "")) or "No target saved")
    end
    local caption=not AT.db.enabled and "Paused" or not AT.db.autoFocus and "Nearby focus is off"
    if not caption then
        local ok,raw=pcall(AT.GetFocusedQuestID)
        local id=ok and ordinaryQuestID(raw)
        local title=id and questTitle(id)
        caption=id and ("Focused: "..(title or ("Quest #"..id))) or "Scanning for a nearby quest..."
    end
    status:SetText(caption)
end

AT.OnHunterAmmoPreviewChanged=refreshPanel
AT.OnRankQuestLockChanged=refreshPanel

local function setGlobalEnabled(value)
    -- Close with the current setting so Guide can park an accepted Follow
    -- with the same ownership checks as the ordinary window close.
    if AT.db.enabled and not value and AT.CloseLevelGuideForPause then AT.CloseLevelGuideForPause() end
    local changed=AT.db.enabled~=value
    AT.db.enabled=value
    if changed and AT.RefreshEnemyNPCPvPIcon then AT.RefreshEnemyNPCPvPIcon() end
    -- Every actual global pause/resume entry point owns these existing
    -- lifecycles, including the minimap button. Retire pending party chat
    -- before an unrelated refresh can delay it; retire the secure bag
    -- alerts through their existing native-safe owner (also the clam).
    if changed then
        if type(AT.RefreshRankQuestAnnouncements)=="function" then pcall(AT.RefreshRankQuestAnnouncements) end
        if type(AT.RefreshQuestStartItemAlert)=="function" then pcall(AT.RefreshQuestStartItemAlert) end
    end
    if AT.RefreshLevelGuideEventLifecycle then AT.RefreshLevelGuideEventLifecycle() end
end

local function updateState()
    -- Honor the global enable/pause immediately, even if a later unrelated
    -- settings refresh reports a client error.
    if AT.RefreshKillToLevel then AT.RefreshKillToLevel() end
    if AT.RefreshGatherer then AT.RefreshGatherer() end
    if AT.RefreshGatherProfessionReminder then AT.RefreshGatherProfessionReminder() end
    if AT.RefreshGathererRouteOverlays then AT.RefreshGathererRouteOverlays() end
    if AT.RefreshEscortConfirm then AT.RefreshEscortConfirm() end
    if AT.CancelTrainerRankPrompt and not AT.db.enabled then AT.CancelTrainerRankPrompt() end
    if AT.RefreshMapCoordinates then AT.RefreshMapCoordinates() end
    if AT.RefreshFlightTimer then AT.RefreshFlightTimer(true) end
    if AT.RefreshCharacterGear then AT.RefreshCharacterGear() end
    if AT.RefreshCharacterStats then AT.RefreshCharacterStats() end
    if AT.RefreshSmartTargetButton then AT.RefreshSmartTargetButton() end
    if AT.RefreshSmartTargetBarKeys then AT.RefreshSmartTargetBarKeys() end
    if AT.RefreshQuests then AT.RefreshQuests() end
    if AT.RefreshQuestMenuLifecycle then AT.RefreshQuestMenuLifecycle() end
    if AT.RefreshQuestPartySync then AT.RefreshQuestPartySync() end
    if AT.RefreshNexusSharedQuestAcceptance then AT.RefreshNexusSharedQuestAcceptance() end
    if AT.RefreshTargetMacro then AT.RefreshTargetMacro() end
    if AT.RefreshPortrait then AT.RefreshPortrait() end
    if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
    if AT.RefreshQuestHUD then AT.RefreshQuestHUD() end
    if AT.RefreshQuestLeftovers then AT.RefreshQuestLeftovers() end
    if AT.RefreshDungeonPosition then AT.RefreshDungeonPosition() end
    if AT.RefreshDungeonFinderTools then AT.RefreshDungeonFinderTools() end
    if AT.RefreshHunterDeadzone then AT.RefreshHunterDeadzone() end
    if AT.HunterAmmo then AT.HunterAmmo.Refresh() end
    if AT.RefreshHunterAmmoVendor then AT.RefreshHunterAmmoVendor() end
    if AT.RefreshPetBar then AT.RefreshPetBar() end
    if AT.RefreshPlayerILVL then AT.RefreshPlayerILVL() end
    if AT.RefreshPlayerXPBar then AT.RefreshPlayerXPBar() end
    if AT.RefreshVendorIcons then AT.RefreshVendorIcons() end
    if AT.RefreshBagItemLocks then AT.RefreshBagItemLocks() end
    if AT.RefreshBagItemLevels then AT.RefreshBagItemLevels() end
    if AT.RefreshWritCompletion then AT.RefreshWritCompletion() end
    if AT.RefreshTownServicesWindow then AT.RefreshTownServicesWindow() end
    if (AT.db.enabled==false or not AT.db.questHUDEnabled) and AT.CloseGrayQuestAbandon then AT.CloseGrayQuestAbandon() end
    if AT.RefreshFriendlyDisplay then AT.RefreshFriendlyDisplay() end
    if AT.RefreshSmartBuff then AT.RefreshSmartBuff() end
    if AT.RefreshSmartShift then AT.RefreshSmartShift() end
    refreshPanel()
    if minimapButton then
        minimapButton.icon:SetDesaturated(not AT.db.enabled)
        minimapButton.icon:SetAlpha(AT.db.enabled and 1 or .76)
        preferredRole.refreshBadge()
    end
end

local function makeText(owner, template, y, value)
    local text = owner:CreateFontString(nil, "OVERLAY", template)
    text:SetPoint("TOPLEFT", 19, controlY(y))
    text:SetWidth(520)
    settingsFont(text,13)
    text:SetJustifyH("LEFT")
    text:SetText(value)
    return text
end

local art="Interface/Buttons/WHITE8X8"
local function surface(frame,r,g,b)
    frame:SetBackdrop({bgFile=art,edgeFile=art,edgeSize=1,insets={left=1,right=1,top=1,bottom=1}})
    frame:SetBackdropColor(r,g,b,.99)
    frame:SetBackdropBorderColor(.39,.31,.20,1)
end
local function shellText(parent,caption,x,y,points,tint)
    local t=parent:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    t:SetPoint("TOPLEFT",x,y)
    settingsFont(t,points)
    t:SetTextColor(unpack(tint or titleColor));t:SetJustifyH("LEFT");t:SetText(caption)
    return t
end
function AT.AttachSettingsTooltip(control, title, help, anchor)
    if settingsSearchBuild and type(title)=="string" then settingsSearchBuild:Register(control,title,help) end
    if control.SetMotionScriptsWhileDisabled then control:SetMotionScriptsWhileDisabled(true) end
    local function hide(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    control:HookScript("OnEnter", function(self)
        if not GameTooltip then return end
        local heading = type(title) == "function" and title(self) or title
        GameTooltip:SetOwner(self, anchor or "ANCHOR_RIGHT")
        GameTooltip:SetText(heading)
        GameTooltip:AddLine(help, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    control:HookScript("OnLeave", hide)
    control:HookScript("OnHide", hide)
end

local buttonHelp = {
    X = "Close NQT Settings. Changes are applied as you make them.",
    ["- Size"] = "Make the Smart Buff reminder 10 percentage points smaller.",
    ["+ Size"] = "Make the Smart Buff reminder 10 percentage points larger.",
    ["Reset reminder"] = "Restore the default size, position, and appearance of the Smart Buff reminder.",
    ["Place Smart Buff macro"] = "Pick up the Smart Buff macro, then click an empty action-bar slot. Each press can cast one spell.",
    ["Blessing assignments"] = "Choose default Paladin blessings by class and overrides for individual characters.",
    Add = "Add the names in the box without removing any saved pet names.",
    ["Save list"] = "Replace the friendly pet list with the names in the box. Save an empty box to clear the list.",
    ["Primary marker"] = "Choose the raid marker for Smart Target and Nexus Quest party announcements.",
    ["Place Target Macro"] = "Pick up the existing Auto Track character macro. Click an empty action-bar slot to place it.",
}
local function setupButton(parent,label,w,x,y,action,rail,help,helpTitle)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetSize(w,rail and 42 or 32)
    b:SetPoint("TOPLEFT",x,rail and y or controlY(y))
    surface(b,.093,.081,.060)
    local labelRegion=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    settingsFont(labelRegion,rail and 15 or 13)
    labelRegion:SetTextColor(.94,.87,.73)
    if rail then labelRegion:SetPoint("LEFT",15,0) else labelRegion:SetPoint("CENTER") end
    b:SetFontString(labelRegion)
    b:SetText(label)
    local stripe=b:CreateTexture(nil,"OVERLAY")
    stripe:SetPoint("TOPLEFT",1,-1);stripe:SetPoint("BOTTOMLEFT",1,1)
    stripe:SetWidth(3);stripe:SetColorTexture(.92,.70,.35,1);stripe:Hide()
    function b:SetNQTSelected(selected)
        self.nqtSelected=selected==true
        self:SetBackdropColor(selected and .24 or .093,selected and .17 or .081,selected and .086 or .060,1)
        self:SetBackdropBorderColor(selected and .76 or .39,selected and .58 or .31,selected and .31 or .20,1)
        stripe:SetShown(selected==true)
    end
    b:SetScript("OnClick",action)
    b:SetScript("OnEnter",function(self) self:SetBackdropBorderColor(.85,.66,.35,1) end)
    b:SetScript("OnLeave",function(self) self:SetNQTSelected(self.nqtSelected==true) end)
    if settingsSearchBuild and not rail then settingsSearchBuild:Register(b,helpTitle or label,help or buttonHelp[label]) end
    AT.AttachSettingsTooltip(b, function(self) return helpTitle or self:GetText() or label end, help or buttonHelp[label])
    return b
end

local function saveCurrentTarget()
    if not AT.SaveSelectedTarget then return end
    local ok, why = AT.SaveSelectedTarget()
    if not ok and why then AT.Say(why)
    elseif ok then AT.Say("Ready to recall " .. (AT.GetTargetName() or "the saved mob") .. ".") end
end

local function placeSkullMacro()
    if not AT.PickupSkullMacro then return end
    local ok, why = AT.PickupSkullMacro()
    if ok then
        if panel then panel:Hide() end
        AT.Say("Click an empty action-bar slot for AT Skull. It applies your chosen primary marker if WoW allows it.")
    elseif why then
        AT.Say(why)
    end
end

local function placeMouseoverMacro(fn, label)
    if not fn then return end
    local ok, why = fn()
    if not ok then if why then AT.Say(why) end; return end
    if panel then panel:Hide() end
    AT.Say("Place " .. label .. " on an empty slot. Hover an enemy, then use that slot's key.")
end

local function choosePrimary(self)
    if not (AT.SetPrimaryMarker and AT.GetPrimaryMarker and AT.MarkerNames) then return end
    local function selectMarker(id)
        local ok, why = AT.SetPrimaryMarker(id)
        if not ok and why then AT.Say(why) end
        refreshPanel()
    end
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:CreateTitle("Primary raid marker")
            for i, label in ipairs(AT.MarkerNames) do
                local id = i
                root:CreateButton(raidMarkerIcon(id).." "..label, function() selectMarker(id) end)
            end
        end)
    else
        selectMarker(AT.GetPrimaryMarker() % #AT.MarkerNames + 1)
    end
end

local PANEL_WIDTH,PANEL_HEIGHT,PANEL_SCALE=800,592,1.30
AT.SettingsSurface=surface
AT.SettingsText=shellText
AT.CreateSettingsButton=setupButton
function AT.CreateSettingsShell(name,title,subtitle,strata)
    local panel = CreateFrame("Frame",name,UIParent,"BackdropTemplate")
    panel:SetSize(PANEL_WIDTH, PANEL_HEIGHT)
    panel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    panel:SetFrameStrata(strata or "DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    surface(panel,.036,.031,.024)
    panel:SetBackdropBorderColor(.60,.47,.28,1)
    panel:Hide()
    local moving = false
    local function stopMoving()
        if not moving then return end
        panel:StopMovingOrSizing()
        panel:SetUserPlaced(false)
        moving = false
    end
    panel:SetScript("OnShow", function()
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if type(w)=="number" and w>320 and type(h)=="number" and h>240 then
            panel:SetScale(math.min(PANEL_SCALE,(w-24)/PANEL_WIDTH,(h-24)/PANEL_HEIGHT))
        end
        panel:ClearAllPoints()
        panel:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end)
    panel:HookScript("OnHide", stopMoving)
    panel.nqtStopMoving=stopMoving
    panel.nqtResizing=false
    local titleDrag = CreateFrame("Frame", nil, panel)
    titleDrag:SetPoint("TOPLEFT", panel, "TOPLEFT", 12, -8)
    titleDrag:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -38, -8)
    titleDrag:SetHeight(52)
    titleDrag:EnableMouse(true)
    titleDrag:RegisterForDrag("LeftButton")
    titleDrag:SetScript("OnDragStart", function()
        if not moving and not panel.nqtResizing then
            moving = true
            panel:StartMoving()
        end
    end)
    titleDrag:SetScript("OnDragStop", stopMoving)
    if UISpecialFrames then table.insert(UISpecialFrames,panel:GetName()) end
    local close=setupButton(panel,"X",34,0,0,function()panel:Hide()end,true,"Close this settings window. Changes are already saved.")
    close:SetSize(34,32);close:ClearAllPoints();close:SetPoint("TOPRIGHT",-15,-15)
    local portrait=panel:CreateTexture(nil,"ARTWORK")
    portrait:SetSize(45,45);portrait:SetPoint("TOPLEFT",19,-14)
    portrait:SetTexture("Interface/AddOns/NQT/MinimapAT.tga")
    shellText(panel,title,77,-15,24)
    shellText(panel,subtitle,79,-45,13,{.76,.69,.57})
    local beam=panel:CreateTexture(nil,"ARTWORK")
    beam:SetPoint("TOPLEFT",16,-72);beam:SetPoint("TOPRIGHT",-16,-72)
    beam:SetHeight(1);beam:SetColorTexture(.50,.38,.21,.9)
    return panel
end

-- The main Settings window is larger than many game viewports. Keep the
-- lettering and controls at their established scale; smaller windows scroll
-- their content, rather than shrinking the mouse targets or clipping tabs.
-- 806 leaves the widest 575px two-column controls intact alongside the
-- scrollbar, instead of cropping them at the original 800px shell.
local SETTINGS_MIN_WIDTH,SETTINGS_MIN_HEIGHT=806,340
local SETTINGS_MAX_WIDTH,SETTINGS_MAX_HEIGHT=1400,1000
local function saneSize(v,fallback)
    if issecretvalue and issecretvalue(v) then return fallback end
    if type(v)=="number" and v==v and v>0 and v<math.huge then return v end
    return fallback
end
local function boundSize(v,minimum,maximum,default)
    return math.floor(math.max(minimum,math.min(maximum,saneSize(v,default)))+.5)
end
local function enableSettingsResize(window)
    window:SetResizable(true)
    window.nqtResizing=false
    local maxW,maxH=SETTINGS_MAX_WIDTH,SETTINGS_MAX_HEIGHT
    local function bounds()
        local vw=saneSize(UIParent:GetWidth(),PANEL_WIDTH*PANEL_SCALE+24)
        local vh=saneSize(UIParent:GetHeight(),PANEL_HEIGHT*PANEL_SCALE+24)
        local scale=math.min(PANEL_SCALE,math.max(1,vw-24)/SETTINGS_MIN_WIDTH,math.max(1,vh-24)/PANEL_HEIGHT)
        window:SetScale(scale)
        maxW=math.max(SETTINGS_MIN_WIDTH,math.min(SETTINGS_MAX_WIDTH,math.floor(math.max(1,vw-24)/scale)))
        maxH=math.max(SETTINGS_MIN_HEIGHT,math.min(SETTINGS_MAX_HEIGHT,math.floor(math.max(1,vh-24)/scale)))
        if window.SetResizeBounds then
            window:SetResizeBounds(SETTINGS_MIN_WIDTH,SETTINGS_MIN_HEIGHT,maxW,maxH)
        else
            if window.SetMinResize then window:SetMinResize(SETTINGS_MIN_WIDTH,SETTINGS_MIN_HEIGHT) end
            if window.SetMaxResize then window:SetMaxResize(maxW,maxH) end
        end
    end
    local function stopSizing()
        if not window.nqtResizing then return end
        window:StopMovingOrSizing();window:SetUserPlaced(false)
        window.nqtResizing=false
        local w=boundSize(window:GetWidth(),SETTINGS_MIN_WIDTH,maxW,PANEL_WIDTH)
        local h=boundSize(window:GetHeight(),SETTINGS_MIN_HEIGHT,maxH,PANEL_HEIGHT)
        if AT.db then
            AT.db.settingsWindowWidth=w;AT.db.settingsWindowHeight=h
        end
        if window:GetWidth()~=w or window:GetHeight()~=h then window:SetSize(w,h) end
    end
    local function applySize()
        if window.nqtResizing then stopSizing() end
        bounds()
        local d=AT.db or {}
        window:SetSize(boundSize(d.settingsWindowWidth,SETTINGS_MIN_WIDTH,maxW,PANEL_WIDTH),
            boundSize(d.settingsWindowHeight,SETTINGS_MIN_HEIGHT,maxH,PANEL_HEIGHT))
    end
    local grip=CreateFrame("Button",nil,window)
    grip:SetSize(18,18);grip:SetPoint("BOTTOMRIGHT",window,"BOTTOMRIGHT",-1,1)
    if grip.SetFrameLevel and window.GetFrameLevel then grip:SetFrameLevel(window:GetFrameLevel()+10) end
    grip:EnableMouse(true);grip:RegisterForDrag("LeftButton")
    for row=1,3 do
        for col=1,row do
            local dot=grip:CreateTexture(nil,"ARTWORK")
            dot:SetColorTexture(.86,.66,.36,1);dot:SetSize(3,3)
            dot:SetPoint("BOTTOMRIGHT",grip,"BOTTOMRIGHT",-3-(col-1)*5,3+(3-row)*5)
        end
    end
    grip:SetScript("OnDragStart",function()
        if window.nqtResizing then return end
        if window.nqtStopMoving then window.nqtStopMoving() end
        bounds()
        window.nqtResizing=true
        window:StartSizing("BOTTOMRIGHT")
    end)
    grip:SetScript("OnDragStop",stopSizing)
    grip:SetScript("OnMouseUp",stopSizing)
    AT.AttachSettingsTooltip(grip,"Resize Settings","Drag this corner to change the window size. Your preferred dimensions are saved. Scroll the categories or settings when needed.","ANCHOR_LEFT")
    local display=CreateFrame("Frame")
    display:SetScript("OnEvent",function()
        if window:IsShown() then
            if window.nqtStopMoving then window.nqtStopMoving() end
            applySize()
            window:ClearAllPoints();window:SetPoint("CENTER",UIParent,"CENTER",0,0)
        end
    end)
    window:HookScript("OnShow",function()
        applySize()
        display:RegisterEvent("DISPLAY_SIZE_CHANGED")
        display:RegisterEvent("UI_SCALE_CHANGED")
    end)
    window:HookScript("OnHide",function()
        stopSizing()
        display:UnregisterEvent("DISPLAY_SIZE_CHANGED")
        display:UnregisterEvent("UI_SCALE_CHANGED")
    end)
end

-- Independent rail/content scroll views. Never make the scrollbar part of
-- the moving child. Keeping its gutter reserved avoids a width jump when
-- the user changes categories or when a scroll bar becomes necessary.
local function settingsScrollBody(container,contentHeight)
    local scroll=CreateFrame("ScrollFrame",nil,container)
    scroll:SetPoint("TOPLEFT",container,"TOPLEFT",0,0)
    scroll:SetPoint("BOTTOMRIGHT",container,"BOTTOMRIGHT",-14,0)
    scroll:EnableMouseWheel(true)
    local body=CreateFrame("Frame",nil,scroll)
    body:SetSize(1,contentHeight)
    scroll:SetScrollChild(body)
    local bar=CreateFrame("Slider",nil,container,"BackdropTemplate")
    bar:SetPoint("TOPRIGHT",container,"TOPRIGHT",-3,-8)
    bar:SetPoint("BOTTOMRIGHT",container,"BOTTOMRIGHT",-3,8)
    bar:SetWidth(9);bar:SetOrientation("VERTICAL")
    surface(bar,.065,.055,.04)
    bar:SetThumbTexture("Interface/Buttons/UI-SliderBar-Button-Vertical")
    bar:SetMinMaxValues(0,1);bar:SetValueStep(1)
    AT.AttachSettingsTooltip(bar,"Scroll Settings","Drag the scrollbar or use the mouse wheel to reveal the remaining settings.","ANCHOR_LEFT")
    local maximum,offset,updating=0,0,false
    local function setOffset(n)
        offset=math.max(0,math.min(maximum,saneSize(n,0)))
        updating=true;bar:SetValue(offset);scroll:SetVerticalScroll(offset);updating=false
    end
    local function layout()
        local w,h=saneSize(scroll:GetWidth(),0),saneSize(scroll:GetHeight(),0)
        if w<=0 or h<=0 then return end
        maximum=math.max(0,contentHeight-h)
        body:SetSize(w,math.max(contentHeight,h))
        updating=true;bar:SetMinMaxValues(0,math.max(1,maximum));updating=false
        bar:SetShown(maximum>0)
        setOffset(offset)
    end
    bar:SetScript("OnValueChanged",function(_,n)
        if not updating then setOffset(n) end
    end)
    local function wheel(_,delta)
        if type(delta)=="number" and delta==delta then setOffset(offset-delta*36) end
    end
    scroll:SetScript("OnMouseWheel",wheel)
    bar:EnableMouseWheel(true);bar:SetScript("OnMouseWheel",wheel)
    scroll:SetScript("OnSizeChanged",layout)
    scroll:HookScript("OnShow",layout)
    container:HookScript("OnShow",layout)
    local function setHeight(h)
        contentHeight=h
        setOffset(0);layout()
    end
    layout()
    local function reveal(target,region,regionPosition)
        layout()
        local function edge(obj,method)
            if not obj or type(obj[method])~="function" then return end
            local ok,v=pcall(obj[method],obj)
            if ok and (not issecretvalue or not issecretvalue(v)) and type(v)=="number" and v==v and math.abs(v)<math.huge then return v end
        end
        local a,b=edge(body,"GetTop"),edge(target,"GetTop")
        if regionPosition=="above" then
            local v=edge(region,"GetTop");if v and b then b=math.max(b,v) end
        end
        if not a or not b then return false end
        setOffset(math.max(0,a-b-34))
        return true
    end
    return body,setHeight,layout,reveal
end

-- The guide is an explicit planning surface, not a Nexus Quest or GPS
-- module. Keep a second entry point available even if that HUD is hidden.
local function openLevelGuide()
    if not (AT.db and AT.db.enabled) then
        AT.Say("Nexus Quest Tools is paused. Enable it in /nqt, then open Level Guide.")
        return
    end
    if type(AT.ToggleLevelGuide)~="function" or type(AT.CreateLevelGuideBatchView)~="function" then
        AT.Say("Level Guide did not load. Make sure the full Nexus Quest Tools addon is installed, then /reload.")
        return
    end
    -- Both discoverable entry points open, not toggle. Repeating a slash
    -- command or clicking Settings while the guide is visible leaves it open.
    if not (NQTLevelGuide and NQTLevelGuide:IsShown()) then
        local ok=pcall(AT.ToggleLevelGuide)
        if not ok or not (NQTLevelGuide and NQTLevelGuide:IsShown()) then
            AT.Say("Level Guide could not open. Try /reload. If it still fails, check for an addon error.")
            return
        end
    end
    if panel and panel:IsShown() then panel:Hide() end
end

-- Align the rule to the rendered caption rather than a fixed word width.
local function settingsSection(page,label,x,y,width)
    local title=shellText(page,label,x,y,14,{.96,.77,.44})
    local line=page:CreateTexture(nil,"ARTWORK")
    line:SetPoint("LEFT",title,"RIGHT",10,0)
    line:SetPoint("RIGHT",page,"TOPLEFT",x+width,y-7)
    line:SetHeight(1)
    line:SetColorTexture(.58,.43,.22,.72)
end
local function settingsCard(page,label,x,y,width,height)
    if settingsSearchBuild then settingsSearchBuild:AddBounds(page,label,x,y,width,height) end
    local border=page:CreateTexture(nil,"BACKGROUND",nil,0)
    border:SetPoint("TOPLEFT",page,"TOPLEFT",x,y);border:SetSize(width,height)
    border:SetColorTexture(.39,.31,.20,1)
    local fill=page:CreateTexture(nil,"BACKGROUND",nil,1)
    fill:SetPoint("TOPLEFT",border,"TOPLEFT",1,-1)
    fill:SetPoint("BOTTOMRIGHT",border,"BOTTOMRIGHT",-1,1)
    fill:SetColorTexture(.10,.084,.061,1)
    settingsSection(page,label,x+10,y-9,width-21)
end
local function buildPanel()
    panel=AT.CreateSettingsShell("AutoTrackOptionsFrame","Nexus Quest Tools","Settings")
    enableSettingsResize(panel)
    panel:HookScript("OnShow",refreshPanel)
    checks = {}
    local railContainer=CreateFrame("Frame",nil,panel,"BackdropTemplate")
    railContainer:SetPoint("TOPLEFT",16,-86);railContainer:SetPoint("BOTTOMLEFT",16,16);railContainer:SetWidth(170)
    surface(railContainer,.063,.056,.044)
    local rail,_,railLayout,railReveal=settingsScrollBody(railContainer,535)
    shellText(rail,"CATEGORIES",14,-14,12,{.82,.69,.48})
    local names={"General","Character","Auto Macro","Nexus Quest","Dungeons","Classes","Nameplates","Bags","Dungeon Finder","Gatherer"}
    local subtitles={"Core behavior and navigation.","Equipment, character stats and preferred role.","Targeting, pings, and action-bar shortcuts.",
        "Quest tracking, drops, and party progress.","Instance maps, the live minimap, and boss markers.",
        "Buff reminders, Hunter Deadzone, and the Pet Bar.","Vendor and friendly player nameplates.","Item locks and gear item levels.","Find solo players in WoW Forever\'s Group Finder.","Choose nearby gathering-object markers."}
    local pages,tabs,containers,pageLayouts,pageHeights,pageReveals={},{},{},{},{},{}
    local search,navigateClass
    local contentHeights={850,623,355,443,416,515,580,224,308,706}
    local function showPage(which)
        if search then search:Navigation() end
        for i,container in ipairs(containers) do
            container:SetShown(i==which)
            pages[i]:SetShown(i==which)
            tabs[i]:SetNQTSelected(i==which)
        end
        if pageLayouts[which] then pageLayouts[which]() end
        refreshPanel()
    end
    if AT.CreateSettingsSearch then
        search=AT.CreateSettingsSearch(panel,surface,shellText,function(which,classIndex)
            showPage(which)
            if tabs[which] then railReveal(tabs[which]) end
            if classIndex and navigateClass then navigateClass(classIndex) end
        end)
        settingsSearchBuild=search
        panel.settingsSearch=search
    end
    for i,name in ipairs(names) do
        local index=i
        local container=CreateFrame("Frame",nil,panel,"BackdropTemplate")
        container:SetPoint("TOPLEFT",198,-86);container:SetPoint("BOTTOMRIGHT",-16,16)
        surface(container,.072,.064,.051)
        local page,setHeight,layout,reveal=settingsScrollBody(container,contentHeights[i])
        shellText(page,name,18,-15,20)
        if name~="Classes" then shellText(page,subtitles[i],19,-42,13,{.78,.72,.61}) end
        pages[i],containers[i],pageHeights[i],pageLayouts[i],pageReveals[i]=page,container,setHeight,layout,reveal
        if search then search:AddPage(page,i,name,reveal) end
        tabs[i]=setupButton(rail,name,139,12,-38-(i-1)*49,function()showPage(index)end,true,subtitles[i])
    end
    panel:HookScript("OnSizeChanged",function()
        railLayout()
        for _,layout in ipairs(pageLayouts) do layout() end
        if search then search:Resize() end
    end)
    local general, character, macro, rank, dungeon, classes, nameplates, bags, finder, gather = unpack(pages)
    settingsCard(general,"Core & Action Bars",12,-66,550,78)
    settingsCard(general,"Nearby Services",12,-153,550,160)
    settingsCard(general,"Experience Bar",12,-323,550,166)
    settingsCard(general,"Leveling Counter",12,-499,273,120)
    settingsCard(general,"Flight Timer",295,-499,267,120)
    settingsCard(general,"Group Tools",12,-629,550,116)
    settingsCard(general,"Writ Completion",12,-755,550,76)
    settingsCard(macro,"Target Behavior",12,-72,273,152)
    settingsCard(macro,"Raid Marking",295,-72,267,152)
    settingsCard(macro,"Action Bar",12,-235,550,98)
    settingsCard(rank,"Tracking & Routes",12,-72,273,239)
    settingsCard(rank,"Quest Information",295,-72,267,239)
    settingsCard(rank,"Tracking Shortcuts",12,-321,550,110)
    settingsCard(dungeon,"Map & Party Positions",12,-72,550,202)
    settingsCard(dungeon,"Boss Markers",12,-283,550,124)
    settingsCard(nameplates,"Vendors & NPC Names",12,-72,550,175)
    settingsCard(nameplates,"Friendly Names & Health",12,-256,550,219)
    settingsCard(nameplates,"Enemy NPC Nameplates",12,-487,550,77)
    settingsCard(bags,"Item Protection",12,-72,550,65)
    settingsCard(bags,"Equipment",12,-145,550,68)
    settingsCard(finder,"Group Finder Filters",12,-72,550,119)
    settingsCard(finder,"Browse Results",12,-201,550,98)
    settingsCard(gather,"Gathering",12,-66,550,66)
    settingsCard(gather,"Marker Style",12,-140,550,156)
    settingsCard(gather,"Live Preview",12,-304,273,182)
    settingsCard(gather,"Object Filters",295,-304,267,182)
    settingsCard(gather,"How It Works",12,-494,550,100)
    settingsCard(gather,"Profession Tracking",12,-602,550,94)
    local function option(page, key, label, y, hint, x, width, card)
        local check = CreateFrame("CheckButton", nil, card or page, "UICheckButtonTemplate")
        if card then check:SetPoint("TOPLEFT",page,"TOPLEFT",x or 14,controlY(y))
        else check:SetPoint("TOPLEFT", x or 14, controlY(y)) end
        check:SetSize(30, 30)
        local text = check:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        text:SetPoint("LEFT", check, "RIGHT", 5, 0)
        settingsFont(text,14)
        text:SetJustifyH("LEFT")
        if width then
            text:SetWidth(width-35)
            text:SetWordWrap(true)
        end
        text:SetText(label)
        check:SetScript("OnClick", function(self)
            if key == "pingWithMarker" and AT.SetMarkerPing then
                local ok, why = AT.SetMarkerPing(self:GetChecked() and true or false)
                if not ok and why then AT.Say(why) end
                refreshPanel()
                return
            end
            if key=="smartShiftIcon" then
                if AT.SetSmartShiftIcon then AT.SetSmartShiftIcon(self:GetChecked() and true or false) end
                AT.RefreshShiftChecks()
                return
            end
            if key=="smartShiftTravel" then
                if AT.SetSmartShiftTravel then
                    local _,why=AT.SetSmartShiftTravel(self:GetChecked() and true or false)
                    if why and AT.Say then AT.Say(why) end
                end
                refreshPanel()
                return
            end
            if key=="smartShiftBear" or key=="smartShiftCat" then
                if AT.SetSmartShiftPreference then
                    local choose=self:GetChecked() and key or (key=="smartShiftBear" and "smartShiftCat" or "smartShiftBear")
                    local ok,why=AT.SetSmartShiftPreference(choose=="smartShiftCat" and "cat" or "bear")
                    if why and AT.Say then AT.Say(why) end
                end
                refreshPanel()
                return
            end
            if key=="gathererObjectFeed" then
                if AT.SetGathererObjectFeed then AT.SetGathererObjectFeed(self:GetChecked() and true or false) end
                refreshPanel();return
            end
            if key=="smartDebuffWaterTotems" then
                if AT.SetSmartDebuffWaterTotems then AT.SetSmartDebuffWaterTotems(self:GetChecked() and true or false) end
                refreshPanel();return
            end
            local was=AT.db[key]
            local checked=self:GetChecked() and true or false
            if key=="enabled" then setGlobalEnabled(checked) else AT.db[key]=checked end
            if key=="xpMeter" or key=="xpMeterInvert" then
                if AT.RefreshPlayerXPBar then
                    local shown,why=AT.RefreshPlayerXPBar()
                    if key=="xpMeter" and checked and not shown and AT.Say then AT.Say(why or "Enable NQT to show the XP bar.") end
                elseif key=="xpMeter" and checked and AT.Say then AT.Say("XP bar module unavailable.") end
                refreshPanel()
                return
            end
            if key=="enemyNPCPvPIcon" then
                if AT.RefreshEnemyNPCPvPIcon then AT.RefreshEnemyNPCPvPIcon() end
                refreshPanel();return
            end
            if key=="groupEscortConfirm" then
                if AT.RefreshEscortConfirm then AT.RefreshEscortConfirm() end
                refreshPanel();return
            end
            if key=="gathererFindProfessions" then
                if AT.RefreshGatherProfessionReminder then AT.RefreshGatherProfessionReminder() end
                refreshPanel();return
            end
            if key=="gathererRouteOverlays" then
                if AT.RefreshGathererRouteOverlays then AT.RefreshGathererRouteOverlays() end
                refreshPanel(); return
            end
            if key=="gathererEnabled" or key=="gathererQuestObjects" or key=="gathererLootables" then
                if key=="gathererEnabled" and checked and was~=true and AT.PrepareGathererEnable then
                    AT.PrepareGathererEnable()
                end
                if AT.RefreshGatherer then AT.RefreshGatherer(key=="gathererEnabled") end
                refreshPanel(); return
            end
            if key=="nexusAutoAcceptShared" then
                if AT.RefreshNexusSharedQuestAcceptance then AT.RefreshNexusSharedQuestAcceptance() end
                refreshPanel();return
            end
            if key=="autoRouteRecalculate" then
                if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
                refreshPanel()
                return
            end
            if key=="rankQuestLocked" then refreshPanel();return end
            if key == "characterGearILVL" or key == "characterShowEnchants" then
                if AT.RefreshCharacterGear then AT.RefreshCharacterGear() end
                refreshPanel()
                return
            elseif key == "characterStatsEdit" or key == "characterStatsWide" or key == "characterWeaponSkill" then
                if AT.RefreshCharacterStats then AT.RefreshCharacterStats() end
                refreshPanel()
                return
            end
            if key == "smartBuffDruidMark" or key == "smartBuffDruidThorns" or key == "smartBuffDruidPartyThorns" or key == "smartBuffDruidDebuff" then
                if AT.RefreshSmartBuff then AT.RefreshSmartBuff() end
                refreshPanel()
                return
            end
            if key == "dungeonFinderTools" then
                if AT.RefreshDungeonFinderTools then AT.RefreshDungeonFinderTools() end
                refreshPanel()
                return
            end
            if key == "flightTimerEnabled" then
                AT.RefreshFlightTimer(true)
                refreshPanel()
                return
            end
            if key == "townServicesAlwaysShow" then
                if not was and AT.db[key] and AT.ResetTownServicesPosition then AT.ResetTownServicesPosition() end
                if AT.UpdateTownServicesVisibility then AT.UpdateTownServicesVisibility() end
            end
            if key == "rankQuestPartyAnnouncements" and AT.RefreshRankQuestAnnouncements then AT.RefreshRankQuestAnnouncements() end
            if key == "questStartItemAlert" and AT.RefreshQuestStartItemAlert then AT.RefreshQuestStartItemAlert() end
            updateState()
            if key=="showQuestRoute" and was~=AT.db[key] and AT.RefreshLevelGuideRoutingSetting then
                AT.RefreshLevelGuideRoutingSetting()
            end
        end)
        if check.SetHitRectInsets and text.GetStringWidth then
            check:SetHitRectInsets(0, -(width and width-30 or 5+text:GetStringWidth()), 0, 0)
        end
        if key=="xpMeter" then
            AT.AttachSettingsTooltip(check,function()
                local why=AT.db.xpMeter and AT.GetXPMeterStatus and AT.GetXPMeterStatus()
                return why and (label.." - "..why) or label
            end,hint)
        else
            AT.AttachSettingsTooltip(check, label, hint)
        end
        if search then search:Register(check,label,hint,text,"right",key) end
        checks[key] = check
    end
    local function characterCard(top,bottom,label)
        local card=CreateFrame("Frame",nil,character,"BackdropTemplate")
        card:SetPoint("TOPLEFT",14,top);card:SetPoint("TOPRIGHT",-14,top)
        card:SetHeight(top-bottom)
        surface(card,.091,.078,.057)
        settingsSection(card,label,13,-10,495)
        if search then search:AddSection(card,label) end
        return card
    end
    preferredRole.build(characterCard(-475,-607,"PREFERRED ROLE"))
    local gearCard=characterCard(-66,-241,"EQUIPPED GEAR")
    local statsCard=characterCard(-251,-434,"STATS & LAYOUT")
    option(character,"characterGearILVL","Enable Ilvl on Gear",-20,
        "Show each equipped item's effective item level at the bottom center of its icon in your Character window.",26,500,gearCard)
    option(character,"characterShowEnchants","Enable Show Enchants",-55,
        "Show enchant names beside equipped gear. Red marks a confirmed missing enchant or gem; green marks an applied enchant.",26,500,gearCard)
    shellText(gearCard,"Green: applied enchant. Red: missing enchant or gem.",47,-103,13,{.78,.72,.61})
    option(character,"characterStatsEdit","Enable Stats Edit",-176,
        "Turn on NQT's customizable Character stats pane. Use the gear next to the Pet tab in the Character window to choose what is shown. Turning this off restores the default pane.",26,254,statsCard)
    option(character,"characterWeaponSkill","Show Weapon Skill",-176,
        "Show a Weapon Skill section below Weapons in NQT Stats when WoW reports the equipped weapon's current skill. Requires Enable Stats Edit.",305,224,statsCard)
    option(character,"characterStatsWide","Enable Drop Down Stats",-207,
        "Extend the Character window downward for more stats. In Edit, drag section headings to reorder them or move them between the side and lower panels.",26,500,statsCard)
    shellText(character,"Text size and spacing apply to the NQT stats panel only.",26,-417,13,{.78,.72,.61})
    shellText(character,"These options affect your Character window, not the group item-level list.",20,-449,13,{.78,.72,.61})
    option(bags,"bagItemLocks","Enable item locks",-24,"Ctrl-right-click an item in your bags to lock or unlock it.")
    option(bags,"bagItemLevels","Show equipment item levels",-81,"Display item levels on supported equipment in your bags.")
    option(general, "enabled", "Enable Nexus Quest Tools", -20, "Turn NQT features on or pause them without resetting your settings.",23,263)
    rankUpdateButton=setupButton(general,"Update to Highest Rank Spells",245,305,-20,function()
        if AT.UpdateHighestRankSpells then AT.UpdateHighestRankSpells()
        elseif AT.Say then AT.Say("Spell rank updater is unavailable on this client.") end
    end,false,"Explicitly replace lower-ranked learned spells on eligible action bars with their highest learned rank. Includes intentional downranks. Leave combat, clear your cursor and leave temporary forms for all ordinary bars; macros, items and unverified slots stay as placed.")

    local classNames={"Smart Buff","Hunter","Paladin","Warlock","Druid"}
    local classHelp={
        "Configure buff reminders, the Smart Buff macro, pet health bars and Smart Debuff.",
        "Set up the Hunter Deadzone warning, pet XP, and ammo reminders.",
        "Choose blessing assignments for your Paladin.",
        "Choose a weapon-stone reminder for your Warlock.",
        "Choose Druid buffs and configure Smart Shift.",
    }
    local classPages,classTabs={},{}
    local water=AT.HasShamanDispelControls and AT.HasShamanDispelControls()
    local classContentHeights={water and 708 or 656,515,255,255,790}
    local function showClassPage(which)
        if search then search:Navigation() end
        pageHeights[6](classContentHeights[which])
        for i,page in ipairs(classPages) do
            page:SetShown(i==which)
            classTabs[i]:SetNQTSelected(i==which)
        end
        refreshPanel()
    end
    navigateClass=showClassPage
    for i,name in ipairs(classNames) do
        local index=i
        local page=CreateFrame("Frame",nil,classes)
        page:SetPoint("TOPLEFT",0,-51)
        page:SetPoint("BOTTOMRIGHT",0,0)
        page:SetShown(i==1)
        classPages[i]=page
        if search then search:AddPage(page,6,names[6],pageReveals[6],i,name) end
        local tabX=17+(i-1)*112
        local tab=setupButton(classes,name,106,tabX,0,function()showClassPage(index)end,false,classHelp[i])
        tab:ClearAllPoints()
        tab:SetPoint("TOPLEFT",tabX,-51)
        tab:SetHeight(30)
        tab:SetNQTSelected(i==1)
        classTabs[i]=tab
    end
    local smartBuff,hunter,paladin,warlock,druid=unpack(classPages)
    local function card(owner,y,height,name)
        if search then search:AddBounds(owner,name,12,y,550,height) end
        local bg=owner:CreateTexture(nil,"BACKGROUND")
        bg:SetPoint("TOPLEFT",12,y);bg:SetPoint("TOPRIGHT",-12,y)
        bg:SetHeight(height);bg:SetColorTexture(.11,.091,.063,.9)
        local rule=owner:CreateTexture(nil,"ARTWORK")
        rule:SetPoint("TOPLEFT",12,y);rule:SetPoint("TOPRIGHT",-12,y)
        rule:SetHeight(1);rule:SetColorTexture(.42,.32,.17,1)
        settingsSection(owner,name,20,y-9,523)
    end
    card(smartBuff,-43,207,"Buff reminders")
    local function tune(delta)
        if not AT.GetSmartBuffAppearance or not AT.SetSmartBuffAppearance then return end
        local size=AT.GetSmartBuffAppearance()
        AT.SetSmartBuffAppearance(size+delta)
        refreshPanel()
    end
    setupButton(smartBuff,"- Size",78,19,-113,function()tune(-.1)end)
    setupButton(smartBuff,"+ Size",78,102,-113,function()tune(.1)end)
    buffScaleText=makeText(smartBuff,"GameFontHighlight",-119,"100%")
    buffScaleText:SetWidth(76)
    buffScaleText:ClearAllPoints();buffScaleText:SetPoint("TOPLEFT",194,controlY(-119))
    setupButton(smartBuff,"Reset reminder",140,419,-113,function()
        if AT.ResetSmartBuffAppearance then AT.ResetSmartBuffAppearance();refreshPanel() end
    end)
    option(smartBuff,"smartBuffIconOnly","Icon only",-113,"Show the Smart Buff spell icon without reminder text.",273)
    option(smartBuff, "smartBuffEnabled", "Smart Buff reminders", -2,
        "Shows missing buffs for your class. Turning off reminders does not disable the Hunter action-bar macro.")
    buffPreviewButton = setupButton(smartBuff,"Preview / Move",158,397,-3,function()
        if AT.SetSmartBuffPreview then AT.SetSmartBuffPreview(not AT.IsSmartBuffPreview());refreshPanel() end
    end,false,"Show a sample Smart Buff reminder. Drag it where you want it, then click Done Moving.")
    local function placeSmartBuff()
        if not AT.PickupSmartBuffMacro then return end
        local ok,why=AT.PickupSmartBuffMacro()
        if ok then panel:Hide();AT.Say("Click an empty action-bar slot for Smart Buff.")
        elseif why then AT.Say(why) end
    end
    setupButton(smartBuff,"Place Smart Buff macro",172,18,-41,placeSmartBuff)
    makeText(smartBuff,"GameFontHighlightSmall",-79,"One cast per press.")
    smartBuff:HookScript("OnHide",function()
        if AT.SetSmartBuffPreview then AT.SetSmartBuffPreview(false) end
    end)

    card(smartBuff,-260,161,"Pet health")
    makeText(smartBuff,"GameFontHighlightSmall",-185,"Pet Bar is available to every class.")
    option(smartBuff, "petBarEnabled", "Pet Bar", -209,
        "Follows your active pet when the game exposes its nameplate. Never anchors to the player or shows a stationary fallback. Bright green at 50% and above, red below 50%.")
    option(smartBuff,"petBarShowPercent","Show %",-209,"Show the health percentage on both your pet and named friendly pets.",111)
    local function petSlider(key,title,x,minimum,maximum,default,help)
        local value=shellText(smartBuff,title,x,controlY(-207),12,{.83,.75,.63})
        local slider=CreateFrame("Slider",nil,smartBuff,"BackdropTemplate")
        slider:SetOrientation("HORIZONTAL")
        slider:SetPoint("TOPLEFT",x,controlY(-221));slider:SetSize(133,10)
        surface(slider,.09,.075,.055)
        slider:SetThumbTexture("Interface/Buttons/UI-SliderBar-Button-Horizontal")
        slider:SetMinMaxValues(minimum,maximum);slider:SetValueStep(1)
        if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
        local function label(n)value:SetText(title..": "..n.." px")end
        local first=math.floor(math.min(maximum,math.max(minimum,tonumber(AT.db[key]) or default))+.5)
        slider:SetValue(first);label(first)
        AT.AttachSettingsTooltip(slider, "Pet Bar "..title:lower(), help)
        if search then search:Register(slider,"Pet Bar "..title:lower(),help,value,"above",key) end
        slider:SetScript("OnValueChanged",function(_,n)
            n=math.floor(n+.5);label(n)
            if AT.db[key]~=n then AT.db[key]=n;if AT.RefreshPetBar then AT.RefreshPetBar() end end
        end)
    end
    petSlider("petBarWidth","Width",258,32,160,74,"Change how wide your pet and named friendly pet health bars are.")
    petSlider("petBarHeight","Height",416,4,24,8,"Change the thickness of your pet and named friendly pet health bars.")
    local petCount=shellText(smartBuff,"Friendly pets (0)",20,controlY(-263)-3,12,{.85,.77,.65})
    local petNames=CreateFrame("EditBox",nil,smartBuff,"InputBoxTemplate")
    AT.ScaleSettingsInput(petNames)
    petNames:SetPoint("TOPLEFT",150,controlY(-260)-1)
    petNames:SetSize(242,27);petNames:SetAutoFocus(false);petNames:SetMaxLetters(800)
    local function loadPetNames()
        petNames:SetText(AT.db.petBarFriendlyNames or "")
        petCount:SetText("Friendly pets ("..(AT.GetFriendlyPetBarCount and AT.GetFriendlyPetBarCount() or 0)..")")
    end
    local function savePetNames(append)
        if AT.SetFriendlyPetBarNames then AT.SetFriendlyPetBarNames(petNames:GetText(),append) end
        loadPetNames()
        petNames:ClearFocus()
    end
    petNames:SetScript("OnEnterPressed",function()savePetNames(true)end)
    petNames:SetScript("OnEscapePressed",function(self)self:SetText(AT.db.petBarFriendlyNames or "");self:ClearFocus()end)
    AT.AttachSettingsTooltip(petNames, "Friendly pet names",
        "Separate names with commas. Use Add or Enter to keep saved names, or Save list to replace them.", "ANCHOR_TOP")
    smartBuff:HookScript("OnShow",loadPetNames)
    loadPetNames()
    setupButton(smartBuff,"Add",59,400,-259,function()savePetNames(true)end)
    setupButton(smartBuff,"Save list",91,468,-259,function()savePetNames(false)end)

    card(smartBuff,-430,water and 208 or 156,"Friendly dispels")
    option(smartBuff,"smartBuffDruidDebuff","Smart Debuff",-347,
            "A gold glow marks a removable effect. Left-click a named alert outside combat. Set your combat spell here before combat and select a friendly target in combat.",19,250)
    setupButton(smartBuff,"- Size",65,291,-345,function()if AT.SetSmartDebuffSize then AT.SetSmartDebuffSize(AT.GetSmartDebuffSize()-8) end end,false,"Shrink the dispel icon by 8 pixels.")
    setupButton(smartBuff,"+ Size",65,361,-345,function()if AT.SetSmartDebuffSize then AT.SetSmartDebuffSize(AT.GetSmartDebuffSize()+8) end end,false,"Enlarge the dispel icon by 8 pixels.")
    poisonPreviewButton=setupButton(smartBuff,"Preview / Move",120,431,-345,function()if AT.SetSmartDebuffPreview then AT.SetSmartDebuffPreview(not AT.IsSmartDebuffPreview());refreshPanel() end end,false,
        "Drag the dispel icon in preview, then click Done Moving. Leave combat to move or resize.")
    makeText(smartBuff,"GameFontHighlightSmall",-378,"Gold glow means a dispel is needed. Set your combat spell here.")
    dispelChoice=setupButton(smartBuff,"Combat left-click",532,19,-398,function()
        if AT.CycleSmartDebuffLeft then AT.CycleSmartDebuffLeft() end
        refreshPanel()
    end,false,"Click to cycle learned spells before combat. A different effect can still light the icon. Use your spellbook for an unarmed spell in combat.")
    if water then
        option(smartBuff,"smartDebuffWaterTotems","Shaman cleansing totems (requires Smart Debuff)",-442,
            "Adds learned cleansing totems to the left-click choices. Selecting one keeps it on left-click even outside combat.",19,520)
        makeText(smartBuff,"GameFontHighlightSmall",-468,"A selected totem replaces your Water Totem. Named alerts are reminders.")
    elseif search then
        search:AddUnavailable(smartBuff,"Shaman cleansing totems","Available when learned Shaman cleansing controls are exposed. Requires Smart Debuff.","smartDebuffWaterTotems","Friendly dispels")
    end

    card(hunter,-43,174,"Hunter tools")
    option(hunter, "hunterDeadzone", "Hunter Deadzone", -2,
        "Shows a crossed-out bow when your current enemy is in melee range during Hunter combat and Auto Shot is not in range.")
    deadzonePreviewButton = setupButton(hunter, "Preview / Move", 158, 397, -3, function()
        if AT.SetHunterDeadzonePreview and AT.IsHunterDeadzonePreview then
            AT.SetHunterDeadzonePreview(not AT.IsHunterDeadzonePreview())
            refreshPanel()
        end
    end,false,"Show a sample deadzone warning. Drag it where you want it, then click Done Moving.")
    deadzonePreviewHint = makeText(hunter, "GameFontDisableSmall", -32, "Drag the bow to move it, then click Done Moving.")
    deadzonePreviewHint:Hide()
    makeText(hunter,"GameFontHighlightSmall",-58,"In combat, hold Shift with the Smart Buff macro for Aspect of the Monkey.")
    option(hunter, "hunterPetXP", "Pet XP Bar", -88,
        "Shows a thin blue experience bar under your own Hunter pet's health bar. Requires Pet Bar under Smart Buff. Hides when no pet XP is available.")
    hunterAspectButton=setupButton(hunter,"Smart Buff aspect: Hawk",250,305,-89,function(self)
        if not AT.SetSmartBuffHunterAspect then return end
        local function choose(key) AT.SetSmartBuffHunterAspect(key);refreshPanel() end
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self,function(_,root)
                root:CreateTitle("Hunter Smart Buff aspect")
                local function item(key,label)
                    if root.CreateRadio then
                        root:CreateRadio(label,function()return AT.GetSmartBuffHunterAspect()==key end,
                            function()choose(key)end)
                    else
                        root:CreateButton(label,function()choose(key)end)
                    end
                end
                item("hawk","Aspect of the Hawk")
                item("beast","Aspect of the Beast")
            end)
        else
            choose(AT.GetSmartBuffHunterAspect()=="beast" and "hawk" or "beast")
        end
    end,false,"Choose Hawk or Beast for combat and for switching back from travel. Beast uses Hawk until learned. Shift in combat still uses Monkey. This setting is shared by your Hunters.","Smart Buff aspect")
    hunter:HookScript("OnHide",function()
        if AT.SetHunterDeadzonePreview then AT.SetHunterDeadzonePreview(false) end
        if AT.HunterAmmo then AT.HunterAmmo.SetPreview(false) end
    end)

    card(paladin,-43,139,"Blessing setup")
    makeText(paladin,"GameFontHighlightSmall",-2,"Set default blessings by class and add overrides for specific characters.")
    setupButton(paladin,"Blessing assignments",190,19,-35,function()
        local ok,why=AT.OpenSmartBuffSetup()
        if not ok and why then AT.Say(why) end
    end)

    card(warlock,-43,139,"Weapon enhancement")
    makeText(warlock,"GameFontHighlightSmall",-2,"Choose whether Smart Buff reminds you to conjure or apply a weapon stone.")
    warlockStoneButton=setupButton(warlock,"Weapon stone: Off",208,19,-35,function(self)
        if not AT.SetSmartBuffWarlockStone then return end
        local function choose(key) AT.SetSmartBuffWarlockStone(key);refreshPanel() end
        if MenuUtil and MenuUtil.CreateContextMenu then
            MenuUtil.CreateContextMenu(self,function(_,root)
                root:CreateTitle("Warlock weapon reminder")
                for _,key in ipairs({"off","spellstone","firestone"}) do
                    local choice=key
                    local select=root.CreateRadio
                    if select then
                        root:CreateRadio(stoneNames[choice],function()return AT.GetSmartBuffWarlockStone()==choice end,
                            function()choose(choice)end)
                    else
                        root:CreateButton(stoneNames[choice],function()choose(choice)end)
                    end
                end
            end)
        else
            local nextStone={off="spellstone",spellstone="firestone",firestone="off"}
            choose(nextStone[AT.GetSmartBuffWarlockStone()] or "off")
        end
    end,false,"Choose Spellstone, Firestone, or Off for all your Warlocks. Smart Buff reminds you when the selected weapon enhancement is missing. It never uses a stone automatically.","Weapon stone")
    card(druid,-43,258,"Druid Smart Buff")
    makeText(druid,"GameFontHighlightSmall",-2,"Choose which buffs to track and cast.")
    option(druid,"smartBuffDruidMark","Mark of the Wild",-31,
        "Track and cast Mark of the Wild. Gift of the Wild also covers this buff.",19)
    option(druid,"smartBuffDruidThorns","Thorns",-31,
        "Track and cast Thorns independently of Mark of the Wild. By default, Thorns reminders and casts are only for you.",291,106)
    option(druid,"smartBuffDruidPartyThorns","Party Thorns",-31,
        "Requires Thorns. Include nearby party members (your own subgroup in a raid) in Thorns reminders and Smart Buff. Uncheck to remind and cast Thorns only on yourself.",403,155)
    setupButton(druid,"Smart Debuff settings",172,19,-65,function()showClassPage(1)end,false,
        "Open the shared dispel controls below Pet health.")
    makeText(druid,"GameFontHighlightSmall",-94,"Choose Remove Curse or your poison spell for left-click before combat.")
    setupButton(druid,"Place Smart Buff macro",172,19,-119,placeSmartBuff)
    setupButton(druid,"Smart Buff settings",145,205,-119,function()showClassPage(1)end,false,
        "Open the shared Smart Buff options to turn on reminders and the macro.")
    makeText(druid,"GameFontHighlightSmall",-153,"Smart Debuff is independent of Smart Buff reminders.")

    card(druid,-311,253,"Druid Smart Shift")
    makeText(druid,"GameFontHighlightSmall",-239,"Choose your preferred combat and travel exit form.")
    option(druid,"smartShiftBear","Bear priority",-264,
        "Prefer Bear (Dire Bear when learned). Falls back to Cat until learned.",19)
    option(druid,"smartShiftCat","Cat priority",-264,
        "Prefer Cat. Falls back to Bear until learned.",291)
    option(druid,"smartShiftTravel","Travel Priority",-300,
        "Prefer learned Travel Form outdoors out of combat. Off keeps Bear or Cat priority. Aquatic still comes first when swimming.",291,220)
    setupButton(druid,"Place Smart Shift macro",180,19,-300,function()
        if not AT.PickupSmartShiftMacro then return end
        local ok,why=AT.PickupSmartShiftMacro()
        if not ok and why and AT.Say then AT.Say(why) end
    end,false,"Drag the native Smart Shift macro to your action bar. Its tooltip/icon follows the next eligible cast.")
    option(druid,"smartShiftIcon","Show Bear / Cat priority icon",-334,
        "Left-click to switch priority. Ctrl-left-drag to move. The Smart Shift macro still requires a separate press. Combat changes apply after combat.",19,515)
    makeText(druid,"GameFontHighlightSmall",-365,"Water: Aquatic ↔ preferred. Combat: Bear ↔ Cat.")
    makeText(druid,"GameFontHighlightSmall",-386,"Travel Priority: outdoors out of combat. Press again to return.")

    card(druid,-574,140,"Smart Innervate Macro")
    local function placeInnervate(self,mouse)
        if mouse=="RightButton" then
            if AT.OpenSmartInnervateMenu then AT.OpenSmartInnervateMenu(self) end
            return
        end
        if not AT.PickupSmartInnervateMacro then return end
        local ok,why=AT.PickupSmartInnervateMacro()
        if ok then panel:Hide();AT.Say("Click an empty action-bar slot for Smart Innervate.")
        elseif why and AT.Say then AT.Say(why) end
    end
    local innervate=setupButton(druid,"Place Smart Innervate macro",243,19,-453,placeInnervate,
        false,"Click or drag to an empty action slot. Right-click after placement to choose a teammate.")
    innervate:RegisterForClicks("LeftButtonUp","RightButtonUp")
    innervate:RegisterForDrag("LeftButton")
    innervate:SetScript("OnDragStart",placeInnervate)
    setupButton(druid,"Choose Innervate target",242,291,-453,function(self)
        if AT.OpenSmartInnervateMenu then AT.OpenSmartInnervateMenu(self) end
    end,false,"Choose a verified party or raid teammate outside combat.")
    makeText(druid,"GameFontHighlightSmall",-490,"Right-click the macro to choose a teammate; left-click or keybind to cast.")
    makeText(druid,"GameFontHighlightSmall",-511,"Target selection is locked during combat. Hover to view the current target.")

    option(nameplates, "vendorIcons", "Vendor Icons", -36, "Show service icons for vendors and trainers with usable nameplates. Includes fixed-size NPC names and subtitles where WoW provides editable nameplates. The quest marker is untouched.")
    option(nameplates, "friendlyNames", "Friendly Names", -180,
        "Use class-colored friendly player names. In dungeons and raids, use WoW’s native options when supported; the custom name size only applies outdoors.")
    option(nameplates,"enemyNPCPvPIcon","Show PVP Icon on Nameplate",-373,
        "Show the opposing faction icon to the left of hostile NPC names outside combat when WoW confirms they are PvP flagged. Attacking may flag you. Hidden if native identity or nameplate data is unavailable.")
    option(nameplates, "friendlyBars", "Friendly Bars", -226,
        "Use a slim, class-colored health bar above friendly player characters. Enable Friendly Names as well to show both.")
    local function sizeSlider(key,caption,y,minimum,maximum,step,fallback,suffix,help,refresh,x,width,page,card,normalize)
        page=page or nameplates
        x,width=x or 300,width or 220
        -- The Character cards are child frames: their backdrops render above regions owned by the page.
        local owner=card or page
        local value=makeText(owner,"GameFontHighlightSmall",y,caption)
        value:ClearAllPoints()
        if card then
            value:SetPoint("TOPLEFT",page,"TOPLEFT",x,controlY(y))
            value:SetTextColor(.97,.87,.68,1)
            if value.SetWordWrap then value:SetWordWrap(false) end
        else
            value:SetPoint("TOPLEFT",x,controlY(y))
        end
        value:SetWidth(width+5)
        local slider=CreateFrame("Slider",nil,owner,"BackdropTemplate")
        if not slider.SetOrientation then return end
        slider:SetOrientation("HORIZONTAL")
        if card then slider:SetPoint("TOPLEFT",page,"TOPLEFT",x,controlY(y-18))
        else slider:SetPoint("TOPLEFT",x,controlY(y-18)) end
        slider:SetSize(width,11)
        surface(slider,.09,.075,.055)
        slider:SetThumbTexture("Interface/Buttons/UI-SliderBar-Button-Horizontal")
        slider:SetMinMaxValues(minimum,maximum);slider:SetValueStep(step)
        if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
        local function formatValue(v) value:SetText(caption..": "..math.floor(v+.5)..suffix) end
        local start=normalize and normalize(AT.db[key]) or math.min(maximum,math.max(minimum,tonumber(AT.db[key]) or fallback))
        slider:SetValue(start);formatValue(start)
        AT.AttachSettingsTooltip(slider, caption, help)
        if search then search:Register(slider,caption,help,value,"above",key) end
        slider:SetScript("OnValueChanged",function(_,v)
            v=normalize and normalize(v) or math.floor(v+.5)
            formatValue(v)
            if (not issecretvalue or not issecretvalue(AT.db[key])) and AT.db[key]==v then return end
            AT.db[key]=v
            local apply=refresh or AT.RefreshFriendlyDisplay
            if apply then apply() end
        end)
    end
    -- Direct entry lets a Hunter choose an exact stack count.
    local function applyCharacterGearSizes()
        if AT.RefreshCharacterGear then AT.RefreshCharacterGear() end
    end
    local function applyCharacterStatsSizes()
        if AT.RefreshCharacterStats then AT.RefreshCharacterStats() end
    end
    sizeSlider("characterGearILVLTextSize","Item level text",-105,9,16,1,12," pt",
        "Change the size of the item level on each equipped gear icon.",applyCharacterGearSizes,26,224,character,gearCard)
    sizeSlider("characterEnhancementTextSize","Enchant & gem text",-105,9,15,1,11," pt",
        "Change the text size of enhancements and their warnings beside equipment.",applyCharacterGearSizes,305,224,character,gearCard)
    sizeSlider("characterStatsTextScale","Stats text size",-246,100,160,5,100,"%",
        "Resize text throughout the custom stats panel, including labels, values and controls.",applyCharacterStatsSizes,26,224,character,statsCard)
    sizeSlider("characterStatsLayoutScale","Stats layout size",-246,85,150,5,100,"%",
        "Resize row spacing and controls within the custom stats pane without changing the WoW window.",applyCharacterStatsSizes,305,224,character,statsCard)
    local function ammoThreshold(key,y,fallback,help,refresh)
        shellText(hunter,"Ammo at or below",19,controlY(y)-6,13,{.87,.78,.62})
        local input=CreateFrame("EditBox",nil,hunter,"InputBoxTemplate")
        AT.ScaleSettingsInput(input)
        input:SetPoint("TOPLEFT",135,controlY(y));input:SetSize(76,25)
        input:SetAutoFocus(false);input:SetNumeric(true);input:SetMaxLetters(5)
        local function load() input:SetText(tostring(AT.db[key] or fallback)) end
        local function save()
            local n=tonumber(input:GetText())
            if not n then load();return end
            n=math.floor(math.max(0,math.min(99999,n)))
            if AT.db[key]~=n then AT.db[key]=n;refresh() end
            load()
        end
        input:SetScript("OnEditFocusLost",save)
        input:SetScript("OnEnterPressed",function(self) self:ClearFocus() end)
        input:SetScript("OnEscapePressed",function(self) load();self:ClearFocus() end)
        hunter:HookScript("OnShow",load)
        hunter:HookScript("OnHide",function() if input:HasFocus() then input:ClearFocus() end end)
        AT.AttachSettingsTooltip(input,key=="hunterAmmoAlertThreshold" and "Low Ammo Icon threshold" or "Ammo Vendor threshold",help,"ANCHOR_TOP")
        if search then search:Register(input,key=="hunterAmmoAlertThreshold" and "Low Ammo Icon threshold" or "Ammo Vendor threshold",help,nil,nil,key) end
        load()
    end
    local function refreshAmmo() if AT.HunterAmmo then AT.HunterAmmo.Refresh() end end
    local function refreshAmmoVendors() if AT.RefreshHunterAmmoVendor then AT.RefreshHunterAmmoVendor() end end
    card(hunter,-231,196,"Ammunition")
    option(hunter,"hunterAmmoAlertEnabled","Low Ammo Icon",-159,
        "Show the equipped arrow or bullet icon and remaining ammo at your chosen count. Right-click the icon to dismiss this warning until it can trigger again.")
    ammoPreviewButton=setupButton(hunter,"Preview / Move",158,397,-159,function()
        if AT.HunterAmmo then AT.HunterAmmo.SetPreview(not AT.HunterAmmo.IsPreview());refreshPanel() end
    end,false,"Show and drag the ammo icon. Its position is saved when you release it.")
    ammoThreshold("hunterAmmoAlertThreshold",-193,200,"Show the low-ammo icon at this count or lower. Use 0 for empty only.",refreshAmmo)
    sizeSlider("hunterAmmoAlertScale","Icon size",-193,50,200,1,100,"%","Resize the low-ammo icon and count.",refreshAmmo,300,220,hunter)
    option(hunter,"hunterAmmoVendorEnabled","Nearby Ammo Vendor Alert",-251,
        "Warn above your character when you are low on ammo and within 100 yards of a known ammo vendor, without opening the shop. Pinning still requires a click.")
    ammoThreshold("hunterAmmoVendorThreshold",-288,400,"Ask about nearby ammo vendors at this count or lower. Use 0 for empty only.",refreshAmmoVendors)


    sizeSlider("vendorIconSize","Vendor icon",-34,16,64,1,34," px","Change the size of the service icons above vendors and trainers.",AT.RefreshVendorIconSizes,300,220)
    sizeSlider("friendlyNPCNameSize","NPC Name Scale",-83,7,24,1,10," pt",
        "Set the fixed size of friendly NPC names and subtitles.",AT.RefreshCompactNPCNames,300,220)
    sizeSlider("friendlyNPCNameHeight","NPC Name Height",-83,-60,60,1,0," px",
        "Move friendly NPC captions on visible outdoor nameplates with Vendor Icons or Friendly Names. Positive raises, negative lowers, 0 resets. World names without a nameplate cannot move. Quest and service icons stay in place.",
        AT.RefreshFriendlyNPCNameHeight,19,220,nameplates,nil,AT.NormalizeFriendlyNPCNameHeight)
    sizeSlider("friendlyNameSize","Name size",-180,0,26,1,16," pt","Set the size of friendly player names. Set it to 0 to hide the names without turning off Friendly Names or Friendly Bars.")
    sizeSlider("friendlyBarWidth","Bar width",-226,32,160,1,64," px","Change how wide friendly player health bars are.")
    sizeSlider("friendlyBarHeight","Bar height",-265,4,26,1,9," px","Change the thickness of friendly player health bars.")
    makeText(nameplates,"GameFontDisableSmall",-307,"Custom friendly styling applies outdoors. Dungeons and raids use native settings when supported.")
    option(nameplates,"vendorIconsExpandNPCs","Expand vendor icon coverage",-111,
        "Let NQT enable WoW's friendly NPC nameplates to show additional vendor icons. NQT replaces the game’s friendly special NPC captions while this is enabled. Leave it off to preserve WoW’s stock caption settings. Friendly nameplates must also be enabled in WoW.")
    option(general,"playerILVLEnabled","Player ILVL",-494,
        "Show equipped item levels for your party or raid in a popup and on player character or nameplate tooltips. WoW must allow inspecting the player. Off by default.",23,250)
    option(general,"playerILVLFloating","Show floating ILVL button",-524,
        "Add a movable ILVL shortcut. Drag to position it; click to open the group list.",23,250)
    option(general,"writCompletion","Enable Writ Completion",-605,
        "Mark Craftsman's Writs your character already completed in bags and the Auction House, and add Already Completed to their tooltips. Off by default.",23,507)
    if AT.RefreshFlightTimer then
        option(general,"flightTimerEnabled","Enable Flight Timer",-384,
            "Show the NQT countdown on flight paths. Turn off to stop the timer and let other addons show theirs. On by default.",305,245)
    elseif search then
        search:AddUnavailable(general,"Enable Flight Timer","Flight timer module is unavailable.","flightTimerEnabled","Flight Timer")
    end





    option(general,"townServicesAlwaysShow","Enable Nearby Services Window",-88,
        "Show Town Services without a Nexus Quest toolbar button. Use the minus button to minimize it, or turn this off to hide it.",23,510)
    sizeSlider("townServicesScale","Nearby Services scale",-121,60,150,1,100,"%","Resize the Nearby Services window, including its text and buttons.",AT.RefreshTownServicesWindow,26,220,general)
    sizeSlider("townServicesOpacity","Background opacity",-121,0,100,1,98,"%","Adjust the Nearby Services background from transparent to opaque. Text and buttons remain visible.",AT.RefreshTownServicesWindow,305,220,general)
    option(general,"townServicesDock","Dock Nearby Services to screen edge",-169,
        "Snap Nearby Services flush to the nearest edge, or both edges when dragged to a corner. Expanded and minimized positions are saved separately.",23,510)


    option(general,"killToLevelEnabled","Enable Kill-to-Level Counter",-384,
        "Show the estimated kills to level and XP per kill using recent matched kill XP. Drag the widget to move it or the lower-right grip to resize. Off by default.",23,259)
    shellText(general,"Widget shape",26,controlY(-420)-5,13,{.87,.78,.62})
    for i,spec in ipairs({{"square","Square"},{"circle","Circle"}}) do
        local key=spec[1]
        killShapeButtons[key]=setupButton(general,spec[2],73,118+(i-1)*78,-420,function()
            if AT.SetKillToLevelShape then AT.SetKillToLevelShape(key) end
            refreshPanel()
        end,false,"Set the shape of the Kill-to-Level Counter. Position, size and calibrated XP are retained.")
    end
    option(general,"xpMeter","Replace XP Bar",-234,
        "Show a double-size XP bar with ready quest XP, rested XP and session pace. Drag to move or right-click to lock. If Wowdee's XP bar is visible, turn it off first. Off by default.",23,255)
    option(general,"xpMeterInvert","Invert Text Position",-234,
        "Put level progress and XP pace directly below the bar so the fill can sit against the top edge.",305,245)
    local function xpSlider(key,title,y,x,lo,hi,default,suffix,help)
        local function normalize(v)
            if issecretvalue and issecretvalue(v) then return default end
            if type(v)~="number" or v~=v or v==math.huge or v==-math.huge then return default end
            return math.min(hi,math.max(lo,math.floor(v+.5)))
        end
        local function apply() if AT.RefreshPlayerXPBar then AT.RefreshPlayerXPBar() end end
        sizeSlider(key,title,y,lo,hi,1,default,suffix,help,apply,x,220,general,nil,normalize)
    end
    xpSlider("xpMeterWidth","XP bar width",-266,26,320,1600,840," px","Set the fill width before scaling. The meter fits the screen.")
    xpSlider("xpMeterHeight","XP bar height",-266,305,12,64,28," px","Set the fill height independently of the text.")
    xpSlider("xpMeterScale","XP bar scale",-309,26,50,200,100,"%","Scale the entire meter, including both text lines.")
    option(general,"groupEscortConfirm","Escort and event quest warnings",-524,
        "Warn about escort, scripted event, and verified encounter quests, including solo offers. In a group, ask before accepting eligible or uncataloged group offers. Native party-start invitations stay manual. On by default.",305,245)
    option(general,"dungeonFinderTools","Enable LFG Filters",-494,
        "Show NQT's role, class, search and zone filters beside Group Finder for dungeons and raids. Turn off to use Blizzard's results alone.",305,245)
    option(gather,"gathererEnabled","Enable Gatherer",-20,
        "Highlight nearby native gathering objects for learned Herbalism and/or Mining. On your first Enable click, requests the native Interact feed; restores owned settings when disabled. Off by default.",19,245)
    option(gather,"gathererRouteOverlays","Route Overlays",-20,
        "Show dashed herbalism guide paths on the world map and minimap. Independent of gathering-object markers and quest routes. Off by default.",305,245)

    for i,spec in ipairs({{"arrow","Bouncing arrow"},{"circle","Circle"},{"triangle","Triangle"}}) do
        local key=spec[1]
        local x=22+(i-1)*180
        local b=setupButton(gather,spec[2],167,x,-80,function()
            if AT.SetGathererStyle then AT.SetGathererStyle(key) end
            refreshPanel()
        end,false,"Select this marker for detected gathering objects.")
        gatherStyleButtons[key]=b
        b:SetHeight(46)
        if AT.CreateGathererPreview then
            -- Keep layout offsets on an unscaled child. Gatherer art has
            -- 132px atlas layers in a 100px frame; anchor the scaled art
            -- at zero so scale-sensitive native offsets cannot spill into
            -- the section heading or the next control.
            local slot=CreateFrame("Frame",nil,b)
            slot:SetSize(36,36);slot:SetPoint("LEFT",b,"LEFT",6,0)
            slot:EnableMouse(false)
            if slot.SetClipsChildren then slot:SetClipsChildren(true) end
            local preview=AT.CreateGathererPreview(slot,key)
            if preview then
                preview:SetScale(.24)
                preview:ClearAllPoints()
                preview:SetPoint("CENTER",slot,"CENTER",0,0)
                local label=b:GetFontString()
                if label then
                    label:ClearAllPoints();label:SetPoint("LEFT",b,"LEFT",48,0)
                    label:SetWidth(112);label:SetJustifyH("LEFT");label:SetWordWrap(false)
                end
            end
        end
    end
    local function chooseGathererColor(key)
        if not AT.GetGathererColor or not AT.SetGathererColor then return end
        if not ColorPickerFrame and C_AddOns and C_AddOns.LoadAddOn and InCombatLockdown()==false then pcall(C_AddOns.LoadAddOn,"Blizzard_ColorPickerFrame") end
        if not ColorPickerFrame or not ColorPickerFrame.SetupColorPickerAndShow then if AT.Say then AT.Say("WoW's color picker is unavailable.") end;return end
        local r,g,b=AT.GetGathererColor(key)
        ColorPickerFrame:SetupColorPickerAndShow({r=r,g=g,b=b,hasOpacity=false,
            swatchFunc=function()
                local rr,gg,bb=ColorPickerFrame:GetColorRGB()
                AT.SetGathererColor(key,rr,gg,bb);refreshPanel()
            end,
            cancelFunc=function(previous)
                if type(previous)=="table" then AT.SetGathererColor(key,previous.r,previous.g,previous.b) else AT.SetGathererColor(key,r,g,b) end
                refreshPanel()
            end})
    end
    for i,spec in ipairs({{"arrow","Arrow color"},{"circle","Circle color"},{"triangle","Triangle color"}}) do
        local key=spec[1]
        local b=setupButton(gather,spec[2],167,22+(i-1)*180,-123,function() chooseGathererColor(key) end,false,"Set an independent marker color.")
        local swatch=b:CreateTexture(nil,"OVERLAY");swatch:SetSize(15,15);swatch:SetPoint("LEFT",b,"LEFT",9,0)
        local label=b:GetFontString()
        if label then
            label:ClearAllPoints();label:SetPoint("LEFT",b,"LEFT",30,0)
            label:SetWidth(130);label:SetJustifyH("LEFT")
        end
        gatherColorSwatches[key]=swatch
    end
    sizeSlider("gathererMarkerSize","Marker size",-156,64,160,1,112," px",
        "Adjust all three marker styles. The live preview and active marker update instantly.",AT.RefreshGathererAppearance,22,235,gather)
    sizeSlider("gathererMarkerOffset","Vertical position",-156,-110,40,1,-48," px",
        "Negative values move the marker down toward the gatherable object. Camera and model height vary.",AT.RefreshGathererAppearance,304,235,gather)

    local previewCard=CreateFrame("Frame",nil,gather,"BackdropTemplate")
    previewCard:SetPoint("TOPLEFT",20,controlY(-216));previewCard:SetSize(257,139)
    local clipsPreview=false
    if previewCard.SetClipsChildren then
        local ok,result=pcall(previewCard.SetClipsChildren,previewCard,true)
        clipsPreview=ok and (not issecretvalue or not issecretvalue(result)) and result~=false
    end
    surface(previewCard,.055,.069,.049)
    if AT.CreateGathererLivePreview then
        local visual=AT.CreateGathererLivePreview(previewCard)
        if visual then
            -- Keep the complete permitted size/offset range inside our
            -- own preview card. Older/denied clipping gets a smaller
            -- preview, independent of in-world marker size or animation.
            visual:SetScale(clipsPreview and .68 or .40)
            visual:ClearAllPoints();visual:SetPoint("CENTER",previewCard,"CENTER",0,0)
        end
    end
    shellText(gather,"Sample node · scaled preview",25,controlY(-337),12,{.72,.68,.56})
    option(gather,"gathererQuestObjects","Also highlight active quest objects",-216,
        "Only game objects confirmed by the native active quest relationship.",303,250)
    option(gather,"gathererLootables","Also highlight lootable objects",-243,
        "Only world objects with an explicit native loot cursor.",303,250)
    option(gather,"gathererObjectFeed","Request native object feed",-270,
        "Requests native Interact and the game-object icon while Gatherer is enabled. The stock icon may remain visible. When Lueur is loaded or its status is unknown, NQT only uses existing native plates.",303,250)
    gatherFeedStatus=shellText(gather,"",305,controlY(-299),12,{.89,.78,.56})
    gatherFeedStatus:SetWidth(245);gatherFeedStatus:SetHeight(23)
    gatherFeedStatus:SetWordWrap(true);gatherFeedStatus:SetJustifyV("TOP")
    gather:HookScript("OnShow",AT.RefreshGathererFeedStatus)
    local align=shellText(gather,"Adjust vertical position to align the marker with the node.",305,controlY(-319),12,{.72,.68,.56})
    align:SetWidth(245);align:SetHeight(30);align:SetWordWrap(true);align:SetJustifyV("TOP")
    makeText(gather,"GameFontHighlightSmall",-383,"One native Interact target at a time, within about 15 yards.")
    makeText(gather,"GameFontDisableSmall",-405,"Does not gather automatically or draw over NPCs.")
    makeText(gather,"GameFontDisableSmall",-427,"If Lueur is loaded, Gatherer uses the existing feed; both effects may appear.")
    option(gather,"gathererFindProfessions","Find Gather Professions",-475,
        "Show a reminder near the character for learned Find Herbs or Find Minerals tracking that is off. Turn tracking on manually. Off by default.",19,510)
    makeText(gather,"GameFontDisableSmall",-508,"Shows only inactive learned tracking. Never changes your tracking selection.")
    makeText(finder,"GameFontHighlightSmall",-26,"Turn LFG filters on or off in General.")
    setupButton(finder,"Open Dungeon Finder Filters",226,22,-63,function()
        if AT.OpenDungeonFinderTools then AT.OpenDungeonFinderTools() end
    end,false,"Open the filter panel. Start and refresh searches in WoW's own Group Finder.")
    makeText(finder,"GameFontHighlightSmall",-135,"Role, class, search and In Zone filters work on WoW's current Browse results.")
    makeText(finder,"GameFontDisableSmall",-161,"Select a solo listing to send a ready-check whisper on click.")

    -- Keep both columns inside the settings page even when the shell scales to fit.
    local rankLeft,rankRight,rankColumnWidth=14,307,268


    local function rankOption(column,row,key,label,hint)
        option(rank,key,label,-25-(row-1)*28,hint,column,rankColumnWidth)
    end
    rankOption(rankLeft, 1, "questHUDEnabled", "Enable Nexus Quest",
        "Show the movable, zone-organized Nexus Quest panel and hide the stock quest display.")
    rankOption(rankLeft, 2, "rankQuestLocked", "Lock Nexus Quest",
        "Keep the Nexus Quest window in place and prevent resizing. Search, tracking and the toolbar still work. Uncheck to move it again.")
    rankOption(rankLeft, 3, "autoFocus", "Automatically focus the closest quest",
        "Automatically select the closest eligible quest in your current zone. This changes tracking, not route calculation. Manual selections and pins take priority.")
    rankOption(rankLeft, 4, "hideCompleted", "Untrack ready-to-turn-in quests",
        "Remove finished quests from the tracked list, except your manually tracked quest or current nearby turn-in. Quests remain in your log.")
    rankOption(rankLeft, 5, "showQuestRoute", "Routing Engine",
        "Calculate and display walking routes on the minimap and world map. Off stops route processing and clears its working cache without changing automatic quest selection.\nWoW Forever 71427: open the Stock map and use /at routepin for a visible waypoint in your current Badlands or Azshara zone.\nWoW Forever 71542: limited outdoor Stormwind paths for new Blizzard pins and selected quests. Approach lines stop before an unverified final walk. Stock Stormwind pins stay until cleared manually.")
    rankOption(rankLeft, 6, "showQuestFlightAdvice", "Suggest flights and ferries",
        "On the world map, suggest learned flights and supported ferry crossings for the current destination. Open the native flight map to learn connections. Never books or boards transport.")
    rankOption(rankLeft, 7, "nexusAutoAcceptShared", "Accept all Shared Quests from Nexus",
        "Accept eligible ordinary shared quests from a current party member using Nexus Quest sharing. Both clients need the matching NQT update. Other shares, escorts/group-start, PvP and unavailable or blocked native prompts still need your click.")
    rankOption(rankRight, 1, "questPartyProgress", "Quest Party Progress",
        "Show the party progress Blizzard reports on hover, and keep shared quests visible while a party member still needs objectives.")
    rankOption(rankRight, 2, "rankQuestPartyAnnouncements", "Announce quest completion in party chat",
        "Announces any completed quest to your party, with your Primary marker in front. Also shows kill and collection milestones on unfinished quests. On by default.")
    rankOption(rankRight, 3, "questLeftoverMarks", "Mark leftover quest items in bags",
        "Shows amber reminders for quest items left after turn-in or after dropping a quest. A badge does not mean an item is safe to discard. Never deletes anything.")
    rankOption(rankRight, 4, "questStartItemAlert", "Quest-starting item popup",
        "Shows the icon for a newly acquired quest-starting item above your character. Click to open the quest offer, or right-click to dismiss.")
    rankOption(rankRight, 5, "rankQuestDropRates", "Show item drop rates",
        "Show available drop-rate estimates next to item objectives. Unknown rates are hidden.")
    rankOption(rankRight, 6, "rankQuestLegacyDropRates", "Use Classic drop rates",
        "Fill gaps with estimates for matching Classic quests and items. Forever data takes priority. Requires Show item drop rates.")
    rankOption(rankRight, 7, "autoRouteRecalculate", "Turn on Auto Route Recalculate",
        "Recalculate as you move off a route. Leave unchecked to keep the first route and trim only the part you walk until your tracked quest or priority changes.")
    status = makeText(rank, "GameFontHighlightSmall", -233, "")
    status:SetTextColor(.86,.72,.46)
    makeText(rank, "GameFontHighlightSmall", -259, "Right-click a quest to exclude it from automatic tracking.")
    makeText(rank, "GameFontDisableSmall", -280, "Ctrl-click quest titles to number them. /at order lists them.")

    option(dungeon, "dungeonPositionEnabled", "Enable dungeon maps", -26, "Enable NQT's dungeon map features and their settings.")
    option(dungeon, "dungeonPositionAutoOpen", "Open automatically in a dungeon", -54, "Open the NQT dungeon map when you enter a supported instance.")
    option(dungeon, "dungeonPositionShowSelf", "Show my position", -82, "Show your position on the dungeon map when the game provides usable coordinates.")
    option(dungeon, "dungeonPositionShowParty", "Show party positions", -110, "Only shows positions that the game makes available.")
    option(dungeon, "dungeonMapMinimap", "Show minimap on dungeon map", -138,
        "When you open the dungeon map with your normal map key, dock the real minimap. Ctrl-drag it to save a different spot. Closing the map restores your regular minimap.")
    option(dungeon, "bossAutoMark", "Boss Target Marking", -203,
        "Inside an instance, your Auto Track action-bar macro or Smart Target key selects and marks a detected boss out of combat. Uses all eight marks in order, starting with Skull and X; does not replace the saved mob.")
    option(dungeon, "bossMarkPing", "Also ping the boss", -231,
        "Include an Attack ping on the same macro press when the client allows it.")
    makeText(dungeon, "GameFontHighlightSmall", -262, "Uses your existing macro. Enemy nameplates help.")
    -- Keep the four existing behavior settings on their intended page.
    -- These options were lost when the settings layout was reorganized.


    option(macro,"quietTarget","Mute target macro sounds",-25,
        "Suppress the game's error sounds while the Auto Track target macro runs.",14,268)
    option(macro,"pressSkull","Raid marker on Smart Target press",-25,
        "Apply your selected raid marker to a valid target when you press Smart Target and WoW permits it.",307,268)
    option(macro,"pingWithMarker","Ping when placing marker",-57,
        "Include a ping on the same player-initiated Smart Target press when the client supports it.",307,268)
    primaryChoice=setupButton(macro,"Primary marker: "..raidMarkerIcon(8).." Skull",240,307,-92,choosePrimary,
        false,buttonHelp["Primary marker"],"Primary marker")

    targetStatus=makeText(macro,"GameFontHighlightSmall",-158,"")
    targetStatus:SetTextColor(.87,.78,.62)
    setupButton(macro,"Place Target Macro",184,19,-183,function()
        if InCombatLockdown() then AT.Say("Leave combat before setting up the target macro."); return end
        if AT.PickupTargetMacro then
            local ok, why = AT.PickupTargetMacro()
            if ok then
                panel:Hide()
                AT.Say("Click an empty action-bar slot. For regular mob markers and pings, use that slot keybind or bind Smart Target directly.")
            elseif why then AT.Say(why) end
        end
        refreshPanel()
    end)
    settingsSearchBuild=nil
    pageHeights[6](classContentHeights[1])
    showPage(1)
end

local minimapGeometry,minimapDrag,sizeTicket
local function miniPlain(v)return not issecretvalue or not issecretvalue(v)end
local function miniNumber(v)
    if miniPlain(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge then return v end
end
local function miniRead(fn,...)
    if not miniPlain(fn) or type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if not ok then return end
    if not miniPlain(a) then a=nil end
    if not miniPlain(b) then b=nil end
    return a,b
end
-- Per-character intent is separate from a temporary group assignment.
-- Observe only explicit self selections on the stock portrait, group menu and role poll.
local roleKeys={TANK="Tank",HEALER="Healer",DAMAGER="DPS"}
local function rolePublic(v)
    return miniPlain(v) and (not canaccessvalue or miniRead(canaccessvalue,v)==true)
end
local function roleValue(v)
    if rolePublic(v) and type(v)=="string" and roleKeys[v] then return v end
end
function AT.GetPreferredRole()
    local owner=AT.char
    if miniPlain(owner) and type(owner)=="table" then return roleValue(owner.preferredRole) end
end
local function roleField(t,k) return t[k] end
local function roleRead(t,k)
    if not rolePublic(t) or type(t)~="table" then return end
    local value=miniRead(roleField,t,k)
    if rolePublic(value) then return value end
end
local function roleIdentityOpen()
    return miniRead(roleRead(C_Secrets,"ShouldUnitIdentityBeSecret"),"player")==false
end
local function roleAssigned()
    if roleIdentityOpen() then
        local key=miniRead(UnitGroupRolesAssigned,"player")
        if rolePublic(key) and key=="NONE" then return key end
        return roleValue(key)
    end
end
-- The stock solo listing preferences are separate from party assignments.
-- Never infer a manual choice from the payload-free LFG_LIST_ROLE_UPDATE.
local function finderChoice(api,reader)
    local rows=miniRead(roleRead(api,reader))
    local tank,healer,dps=roleRead(rows,"tank"),roleRead(rows,"healer"),roleRead(rows,"dps")
    if type(tank)~="boolean" or type(healer)~="boolean" or type(dps)~="boolean" then return end
    if tank and (healer or dps) or healer and dps then return "MULTI" end
    return tank and "TANK" or healer and "HEALER" or dps and "DAMAGER" or "NONE"
end
local function finderChoices()
    local api=roleRead(_G,"C_LFGListRoles")
    return finderChoice(api,"GetRoles"),finderChoice(api,"GetSavedRoles")
end
local function syncFinderChoice(owner,key,startup)
    if not key or not AT.db or AT.db.enabled~=true or not rawequal(owner,AT.char)
        or AT.GetPreferredRole()~=key or miniRead(InCombatLockdown)~=false or not roleIdentityOpen() then return end
    local api=roleRead(_G,"C_LFGListRoles")
    local setter=roleRead(api,"SetRoles")
    if type(setter)~="function" or miniRead(issecurevariable,_G,"C_LFGListRoles")~=true
        or miniRead(issecurevariable,api,"SetRoles")~=true then return end
    local active,saved=finderChoices()
    if not active or not saved or (active==key and saved==key)
        or startup and (active=="MULTI" or saved=="MULTI") then return end
    local ok,tank,healer,dps=pcall(UnitGetAvailableRoles,"player")
    if not ok or not rolePublic(tank) or not rolePublic(healer) or not rolePublic(dps)
        or type(tank)~="boolean" or type(healer)~="boolean" or type(dps)~="boolean"
        or (key=="TANK" and tank~=true) or (key=="HEALER" and healer~=true)
        or (key=="DAMAGER" and dps~=true) then return end
    if miniRead(roleRead(C_LFGList,"HasActiveEntryInfo"))~=false or miniRead(HasLFGRestrictions)~=false
        or miniRead(InCombatLockdown)~=false or not rawequal(api,C_LFGListRoles)
        or not rawequal(setter,roleRead(api,"SetRoles")) or not rawequal(owner,AT.char)
        or AT.GetPreferredRole()~=key or AT.db.enabled~=true then return end
    if miniRead(setter,{tank=key=="TANK",healer=key=="HEALER",dps=key=="DAMAGER"},true)~=true then return end
    local current,stored=finderChoices()
    return current==key and stored==key
end
-- The user explicitly selected a persistent preferred role. A bounded
-- lifecycle reapply uses the same native self-menu eligibility and never
-- attempts to bypass a restriction or overwrite the saved preference.
local function requestSelfRole(key)
    if AT.GetPreferredRole()~=key or miniRead(InCombatLockdown)~=false
        or miniRead(IsInGroup)~=true or not roleIdentityOpen() then return end
    local old=roleAssigned()
    if old==key then return "matched" end
    if not old or miniRead(CanShowSetRoleButton)~=true
        or miniRead(roleRead(C_Scenario,"IsInScenario"))~=false
        or miniRead(roleRead(_G,"HasLFGRestrictions"))~=false
        or miniRead(UnitInPartyIsAI,"player")~=false then return end
    local soft=miniRead(AreClassRolesSoftSuggestions)
    if soft==false then
        local ok,tank,healer,damage=pcall(UnitGetAvailableRoles,"player")
        if not ok or not rolePublic(tank) or not rolePublic(healer) or not rolePublic(damage)
            or (key=="TANK" and tank~=true) or (key=="HEALER" and healer~=true)
            or (key=="DAMAGER" and damage~=true) then return end
    elseif soft~=true then return end
    local enum=roleRead(roleRead(Enum,"LFGRole"),key=="DAMAGER" and "Damage" or roleKeys[key])
    if type(enum)~="number" or miniRead(issecurevariable,_G,"UnitSetRoleEnum")~=true
        or miniRead(InCombatLockdown)~=false or AT.GetPreferredRole()~=key then return end
    local result=miniRead(UnitSetRoleEnum,"player",enum)
    if result==true then return "requested" end
    if result==false then return "refused" end
end
function preferredRole.build(card)
    local buttons,observed={},{}
    local pending
    local lifecycle=0
    local groupState,worldSeen,roleDeferred,roleBlockedTicket,roleDBMTime,roleDBMQueue
    local joinedGroups,leftGroups={},{}
    local groupBoundaryPending
    local function cancelReapply()
        lifecycle=lifecycle+1;roleDeferred=nil;roleBlockedTicket=nil;roleDBMTime=nil;roleDBMQueue=nil
    end
    local function roleDBMAuto()
        local dbm=roleRead(_G,"DBM")
        return roleRead(roleRead(dbm,"Options"),"AutoSetRole")==true,dbm
    end
    local function tryRole(ticket,owner,key)
        if roleBlockedTicket==ticket or ticket~=lifecycle or not rawequal(owner,AT.char)
            or AT.GetPreferredRole()~=key or not AT.db or AT.db.enabled~=true or pending then return end
        if miniRead(IsInGroup)~=true then return end
        if miniRead(InCombatLockdown)==true then roleDeferred=ticket;return end
        roleDeferred=nil
        syncFinderChoice(owner,key,false)
        local result=requestSelfRole(key)
        -- Native refusal is final for the lifecycle ticket, including any
        -- addon post-hook. Do not bypass it with a different API or retry.
        if result=="refused" then roleBlockedTicket=ticket end
        return result
    end
    local function reapplyOnJoin()
        cancelReapply()
        local ticket,owner,key=lifecycle,AT.char,AT.GetPreferredRole()
        if not key or not AT.db or AT.db.enabled~=true or not rawequal(owner,AT.char) then return end
        local function attempt() tryRole(ticket,owner,key) end
        -- DBM Forever queues roster rebuilding for 3.5s and schedules
        -- RoleCheck another 2s later. An early request and a 2s recheck
        -- can both precede that competing assignment. The bounded late
        -- check occurs after the observed 5.5s path.
        local timer=C_Timer and C_Timer.After
        if type(timer)=="function" then
            miniRead(timer,.5,attempt)
            miniRead(timer,6.5,attempt)
        else attempt() end
    end
    -- Native 71619 GROUP_JOINED/GROUP_LEFT carry category and party
    -- identity even when IsInGroup() stays true (home/instance handoff).
    -- Deduplicate the same ordinary receipt; never learn from opaque IDs.
    local function nativeGroupBoundary(event,category,guid)
        if event~="GROUP_JOINED" and event~="GROUP_LEFT" then return false end
        local home,instance=roleRead(_G,"LE_PARTY_CATEGORY_HOME"),roleRead(_G,"LE_PARTY_CATEGORY_INSTANCE")
        if not rolePublic(category) or type(category)~="number" or (category~=home and category~=instance)
            or not rolePublic(guid) or type(guid)~="string" or guid=="" then return false end
        if event=="GROUP_JOINED" then
            if joinedGroups[category]==guid then return false end
            joinedGroups[category]=guid;leftGroups[category]=nil
        else
            if leftGroups[category]==guid or joinedGroups[category] and joinedGroups[category]~=guid then return false end
            joinedGroups[category]=nil;leftGroups[category]=guid
        end
        return true
    end
    local function groupLifecycle(event,initial,reload)
        local boundary=nativeGroupBoundary(event,initial,reload)
        if boundary then
            groupBoundaryPending=true
            pending=nil;observed.pick=nil
        end
        local grouped=miniRead(IsInGroup)
        if type(grouped)~="boolean" then return end
        local first=event=="PLAYER_ENTERING_WORLD" and (not worldSeen or initial==true or reload==true)
        if event=="PLAYER_ENTERING_WORLD" then worldSeen=true end
        if first or grouped~=groupState or groupBoundaryPending then
            groupState=grouped;groupBoundaryPending=nil
            if grouped then reapplyOnJoin()
            else
                cancelReapply()
                local key=AT.GetPreferredRole()
                if key then syncFinderChoice(AT.char,key,false) end
            end
        end
    end
    local statusLine=shellText(card,"",13,-80,13,{.78,.72,.61})
    preferredRole.card=card
    local help=shellText(card,"",13,-103,12,{.78,.72,.61})
    local function draw()
        local key=AT.GetPreferredRole()
        for k,control in pairs(buttons) do
            control:SetNQTSelected(key==k)
            control:SetEnabled(AT.db.enabled==true and type(AT.char)=="table")
        end
        local assigned
        if key and miniRead(IsInGroup)==true and miniRead(InCombatLockdown)==false then
            assigned=roleAssigned()
        end
        local suffix=assigned and ("    Group: "..(roleKeys[assigned] or "Unassigned")) or ""
        local finder=""
        if key and AT.db.enabled==true and miniRead(InCombatLockdown)==false then
            local active,saved=finderChoices()
            local label=active and saved and active==saved and (roleKeys[active] or (active=="MULTI" and "Multiple" or "None"))
            finder="    Finder: "..(label or "Unconfirmed")
        end
        statusLine:SetText(key and ("Preferred: "..roleKeys[key]..finder..suffix)
            or "Choose your role for this character.")
        if assigned and assigned~=key and key then
            if roleDBMAuto() then
                help:SetText("DBM auto role is enabled; it may override your saved role. Disable it in DBM General.")
            else
                help:SetText("Preferred role saved; your current group has a different assignment. Click to reapply.")
            end
        else
            help:SetText("Automatically requests your saved role on login and group join when the game permits.")
        end
    end
    local function save(owner,key,groupOnly)
        observed.pick=nil
        if not miniPlain(owner) or type(owner)~="table" or not rawequal(owner,AT.char)
            or not AT.db or AT.db.enabled~=true or not roleValue(key) or not rolePublic(owner.preferredRole) then return end
        if owner.preferredRole~=key then
            owner.preferredRole=key
            preferredRole.refreshBadge()
        end
        cancelReapply()
        -- Every explicit self choice is the durable preference, whether
        -- it came from Character settings, the portrait, list or role poll.
        if rolePublic(owner.groupRolePreference) and owner.groupRolePreference~=nil then owner.groupRolePreference=nil end
        syncFinderChoice(owner,key,false)
        if card:IsVisible() then draw() end
    end
    local function selected(context,key,groupOnly)
        pending=nil
        if not AT.db or AT.db.enabled~=true or not AT.char or not roleIdentityOpen() then return end
        local unit=roleRead(context,"unit")
        if type(unit)~="string" then return end
        if unit~="player" and not (miniRead(roleRead(C_Secrets,"CanCompareUnitTokens"),unit,"player")==true
            and miniRead(roleRead(C_Secrets,"ShouldUnitComparisonBeSecret"),unit,"player")==false
            and miniRead(UnitIsUnit,unit,"player")==true) then return end
        local owner=AT.char
        local role=roleAssigned()
        if role==key then save(owner,key,groupOnly);return end
        -- A delayed change requires both self-authored event names, the
        -- requested transition and a current public role readback.
        local now=miniNumber(miniRead(GetTime))
        if role and now then pending={owner=owner,key=key,old=role,at=now,groupOnly=groupOnly} end
    end
    local function install(key)
        local name="UnitPopupSetRole"..(key=="DAMAGER" and "Dps" or roleKeys[key]).."Button"
        local entry=roleRead(_G,name)
        if type(entry)~="table" or observed[key]==entry or miniRead(issecurevariable,_G,name)~=true
            or miniRead(issecurevariable,entry,"OnClick")~=true or type(roleRead(entry,"OnClick"))~="function" then return end
        local ok,result=pcall(hooksecurefunc,entry,"OnClick",function(self,context)
            if rawequal(self,entry) and rawequal(roleRead(_G,name),entry) then selected(context,key) end
        end)
        if ok and miniPlain(result) and result~=false then observed[key]=entry end
    end
    local function groupMenu()
        local listing=roleRead(_G,"LFGListingFrame")
        if type(listing)=="table" and miniRead(issecurevariable,_G,"LFGListingFrame")==true then
            return roleRead(roleRead(listing,"GroupRoleButtons"),"RoleDropdown")
        end
    end
    local function observeGroupMenu()
        local menu=roleRead(_G,"Menu")
        local modify=roleRead(menu,"ModifyMenu")
        if observed.listing or type(modify)~="function" or miniRead(issecurevariable,_G,"Menu")~=true
            or miniRead(issecurevariable,menu,"ModifyMenu")~=true then return end
        local tag="MENU_LFG_LISTING_ROLE"
        local ok,handle=pcall(modify,tag,function(owner,root)
            if not rolePublic(owner) or type(owner)~="table" or not rawequal(owner,(groupMenu()))
                or miniRead(roleRead(root,"GetTag"),root)~=tag then return end
            -- The stock responder runs first. Never call a role setter here.
            miniRead(roleRead(root,"AddMenuResponseCallback"),root,function(_,choice)
                local category=roleRead(_G,"LE_PARTY_CATEGORY_HOME")
                if type(category)~="number" or miniRead(InCombatLockdown)~=false or miniRead(IsInGroup,category)~=true
                    or not rawequal(owner,(groupMenu())) or miniRead(roleRead(owner,"IsVisible"),owner)~=true
                    or miniRead(roleRead(choice,"IsRadio"),choice)~=true then return end
                local key=roleValue(miniRead(roleRead(choice,"GetData"),choice))
                if key then selected({unit="player"},key,true) end
            end)
        end)
        if ok and rolePublic(handle) and handle then observed.listing=handle end
    end
    -- The native poll starts with the assigned role already checked. Only a
    -- fresh check followed by Accept and a matching group readback is intent.
    local function observePoll()
        if observed.poll or miniRead(InCombatLockdown)~=false then return end
        local function named(name)
            if miniRead(issecurevariable,_G,name)==true then return roleRead(_G,name) end
        end
        local function ordinary(widget,parent)
            return type(widget)=="table" and miniRead(roleRead(widget,"IsForbidden"),widget)==false
                and miniRead(roleRead(widget,"IsProtected"),widget)==false
                and rawequal(miniRead(roleRead(widget,"GetParent"),widget),parent)
        end
        local popup=named("RolePollPopup")
        local accept=named("RolePollPopupAcceptButton")
        local handler=named("RolePollPopupAccept_OnClick")
        if not ordinary(popup,UIParent) or not ordinary(accept,popup) or type(handler)~="function"
            or not rawequal(roleRead(popup,"acceptButton"),accept)
            or not rawequal(miniRead(roleRead(accept,"GetScript"),accept,"OnClick"),handler) then return end
        local function eligible()
            return AT.db and AT.db.enabled==true and miniRead(InCombatLockdown)==false
                and miniRead(IsInGroup)==true and roleIdentityOpen()
                and rawequal(named("RolePollPopup"),popup) and ordinary(popup,UIParent)
        end
        if miniRead(roleRead(popup,"HookScript"),popup,"OnShow",function() observed.pick=nil end)~=true then return end
        observed.poll=true
        if miniRead(roleRead(accept,"HookScript"),accept,"OnClick",function(button)
            local pick=observed.pick
            observed.pick=nil
            if not pick or not rawequal(button,accept) or not rawequal(pick.owner,AT.char)
                or not eligible() or not rawequal(named("RolePollPopupAcceptButton"),accept)
                or not ordinary(accept,popup) or not rawequal(roleRead(popup,"acceptButton"),accept)
                or miniRead(roleRead(popup,"IsShown"),popup)~=false
                or roleRead(popup,"role")~=pick.value or roleAssigned()~=pick.key then return end
            pending=nil
            save(pick.owner,pick.key,true)
        end)~=true then return end
        for key,label in pairs(roleKeys) do
            local name="RolePollPopupRoleButton"..label
            local row=named(name)
            local check=roleRead(row,"checkButton")
            local value=roleRead(roleRead(Enum,"LFGRole"),key=="DAMAGER" and "Damage" or label)
            if type(value)=="number" and ordinary(row,popup) and ordinary(check,row) then
                miniRead(roleRead(check,"HookScript"),check,"OnClick",function(button)
                    observed.pick=nil
                    if rawequal(button,check) and eligible() and rawequal(named(name),row)
                        and ordinary(row,popup) and ordinary(check,row) and rawequal(roleRead(row,"checkButton"),check)
                        and miniRead(roleRead(check,"IsVisible"),check)==true
                        and miniRead(roleRead(check,"IsEnabled"),check)==true
                        and miniRead(roleRead(check,"GetChecked"),check)==true
                        and roleRead(row,"role")==value and roleRead(popup,"role")==value then
                        observed.pick={owner=AT.char,key=key,value=value}
                    end
                end)
            end
        end
    end
    local function observeDBM()
        if observed.dbm or miniRead(InCombatLockdown)~=false or type(hooksecurefunc)~="function" then return end
        local auto,dbm=roleDBMAuto()
        if type(dbm)~="table" or type(roleRead(dbm,"RoleCheck"))~="function" then return end
        -- Observe the installed DBM public RoleCheck after its own normal
        -- function returns; never replace it, write its config or call it.
        -- Only an enabled competing writer and an actual mismatch qualify.
        local ok=pcall(hooksecurefunc,dbm,"RoleCheck",function(self)
            local enabled,live=roleDBMAuto()
            if not enabled or not rawequal(live,dbm) or not rawequal(self,dbm)
                or not AT.db or AT.db.enabled~=true or pending then return end
            local ticket,owner,key=lifecycle,AT.char,AT.GetPreferredRole()
            if not key or roleBlockedTicket==ticket or miniRead(IsInGroup)~=true then return end
            if miniRead(InCombatLockdown)==true then roleDeferred=ticket;return end
            local assigned=roleAssigned()
            if not assigned or assigned==key then return end
            local now=miniNumber(miniRead(GetTime))
            if not now then return end
            local timer=C_Timer and C_Timer.After
            if type(timer)~="function" then return end
            local function reconcile()
                local still,dbmNow=roleDBMAuto()
                if still and rawequal(dbmNow,dbm) then tryRole(ticket,owner,key) end
            end
            -- One had already been requested within the bounded writer
            -- cooldown. Preserve *one* late reconciliation for this
            -- positively observed competing DBM assignment, never a loop.
            if roleDBMTime and now-roleDBMTime<8 then
                if roleDBMQueue then return end
                local queued={ticket=ticket,owner=owner,key=key}
                roleDBMQueue=queued
                local function late()
                    if roleDBMQueue~=queued then return end
                    roleDBMQueue=nil
                    if lifecycle~=ticket or not rawequal(owner,AT.char) or AT.GetPreferredRole()~=key
                        or not AT.db or AT.db.enabled~=true or pending or roleBlockedTicket==ticket
                        or miniRead(IsInGroup)~=true then return end
                    local still,dbmNow=roleDBMAuto()
                    if not still or not rawequal(dbmNow,dbm) then return end
                    local when=miniNumber(miniRead(GetTime))
                    if not when or miniRead(InCombatLockdown)==true then
                        if miniRead(InCombatLockdown)==true then roleDeferred=ticket end
                        return
                    end
                    local current=roleAssigned()
                    if current and current~=key then roleDBMTime=when;tryRole(ticket,owner,key) end
                end
                miniRead(timer,8-(now-roleDBMTime)+.25,late)
                return
            end
            roleDBMTime=now;roleDBMQueue=nil
            -- The original callback has completed; allow native role
            -- readback to settle once before asking for the saved role.
            miniRead(timer,.25,reconcile)
        end)
        if ok then observed.dbm=dbm end
    end
    local function connect()
        observePoll()
        if miniRead(InCombatLockdown)~=false or type(hooksecurefunc)~="function" then return end
        observeDBM()
        observeGroupMenu()
        for key in pairs(roleKeys) do install(key) end
        if observed.TANK and observed.HEALER and observed.DAMAGER and observed.listing and observed.dbm then
            card:UnregisterEvent("ADDON_LOADED")
        end
    end
    for i,key in ipairs({"TANK","HEALER","DAMAGER"}) do
        buttons[key]=setupButton(card,roleKeys[key],146,13+(i-1)*160,30,function()
            pending=nil
            save(AT.char,key)
            -- Use the same lifecycle gate for the explicit user choice.
            -- In combat the saved role is deferred until native regen.
            if AT.db and AT.db.enabled==true then tryRole(lifecycle,AT.char,key) end
            draw()
        end,false,"Save one preferred Finder role and request it in an eligible group. Click again to reapply. This does not sign you up.")
    end
    card:HookScript("OnShow",draw)
    card:SetScript("OnEvent",function(_,event,changed,source,old,new)
        if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_DISABLED" then observed.pick=nil end
        if event=="PLAYER_ENTERING_WORLD" or event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ROLES_ASSIGNED"
            or event=="GROUP_JOINED" or event=="GROUP_LEFT" then
            groupLifecycle(event,changed,source)
        end
        if event~="ADDON_LOADED" and card:IsVisible() and type(IsInGroup)=="function" then draw() end
        if event=="LFG_LIST_ROLE_UPDATE" or event=="PLAYER_ROLES_ASSIGNED" or event=="PLAYER_REGEN_DISABLED" then return end
        if event=="ADDON_LOADED" then
            if type(issecretvalue)=="function" and not issecretvalue(changed) and (changed=="Blizzard_UnitPopupShared" or changed=="Blizzard_Menu" or changed=="Blizzard_GroupFinder_VanillaStyle" or changed=="DBM-Core") then connect() end
        elseif event=="PLAYER_REGEN_ENABLED" then
            if roleDeferred==lifecycle and miniRead(IsInGroup)==true then reapplyOnJoin() end
            if miniRead(IsInGroup)==false and AT.GetPreferredRole() then syncFinderChoice(AT.char,AT.GetPreferredRole(),false) end
            if not (observed.TANK and observed.HEALER and observed.DAMAGER and observed.listing and observed.dbm) then connect() end
            preferredRole.refreshBadge()
        elseif event=="ROLE_CHANGED_INFORM" then
            local receipt=pending
            -- Another member can finish their own selection before our
            -- readback. Leave the original deadline intact only while our
            -- assignment is still unchanged. This event never saves a role.
            if receipt and rawequal(receipt.owner,AT.char) and AT.db and AT.db.enabled==true
                and type(canaccessvalue)=="function" and rolePublic(changed) and rolePublic(source)
                and type(changed)=="string" and changed==source and changed:match("^[^%s%-]+$")
                and rolePublic(old) and (old=="NONE" or roleValue(old)) and roleValue(new) and old~=new
                and roleIdentityOpen() and miniRead(InCombatLockdown)==false and miniRead(IsInGroup)==true then
                local player=miniRead(UnitName,"player")
                if rolePublic(player) and type(player)=="string" and player~="" and changed~=player then
                    local now=miniNumber(miniRead(GetTime))
                    if now and now>=receipt.at and now-receipt.at<=2 and roleAssigned()==receipt.old then return end
                end
            end
            if pending~=receipt then return end
            pending=nil
            if not receipt or not rawequal(receipt.owner,AT.char) then return end
            if type(canaccessvalue)~="function" or not canaccessvalue(changed) or not canaccessvalue(source)
                or not canaccessvalue(old) or not canaccessvalue(new) or roleValue(new)~=receipt.key or not rolePublic(old) or old~=receipt.old
                or not miniPlain(changed) or not miniPlain(source) or type(changed)~="string" or changed=="" or changed~=source then return end
            local now=miniNumber(miniRead(GetTime))
            if not now or now<receipt.at or now-receipt.at>2 or not roleIdentityOpen() then return end
            if receipt.groupOnly then
                local category=roleRead(_G,"LE_PARTY_CATEGORY_HOME")
                if type(category)~="number" or miniRead(InCombatLockdown)~=false or miniRead(IsInGroup,category)~=true then return end
            end
            local player=miniRead(UnitName,"player")
            if rolePublic(player) and changed==player and roleAssigned()==receipt.key then save(receipt.owner,receipt.key,receipt.groupOnly) end
        else pending=nil end
    end)
    for _,event in ipairs({"ADDON_LOADED","PLAYER_REGEN_ENABLED","ROLE_CHANGED_INFORM","PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE","GROUP_JOINED","GROUP_LEFT","PLAYER_ROLES_ASSIGNED","LFG_LIST_ROLE_UPDATE","PLAYER_REGEN_DISABLED"}) do
        pcall(card.RegisterEvent,card,event)
    end
    connect()
    local preferred=AT.GetPreferredRole()
    if preferred then syncFinderChoice(AT.char,preferred,false) end
    -- Options is built at login; if the group already exists, request
    -- once the native roster/role state is available.
    groupLifecycle("INIT")
    draw()
end

local function miniAccepted(fn,...)
    if not miniPlain(fn) or type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and miniPlain(result) and result~=false
end
local function miniFlag(frame,key,expected)
    local ok,fn=pcall(function()return frame[key]end)
    return ok and miniPlain(fn) and (fn==nil or type(fn)=="function" and miniRead(fn,frame)==expected)
end
local function miniOwner()
    local b,map=minimapButton,Minimap
    local locked=miniRead(InCombatLockdown)
    return b and map and miniPlain(map) and (locked==true or locked==false)
        and rawequal(miniRead(b.GetParent,b),map) and miniFlag(b,"IsForbidden",false)
        and miniFlag(b,"CanChangeProtectedState",true) and (locked==false or miniFlag(b,"IsProtected",false))
end
local function miniPoint(x,y)
    local b=minimapButton
    if not b or miniRead(b.GetNumPoints,b)~=1 or not miniPlain(b.GetPoint) or type(b.GetPoint)~="function" then return false end
    local ok,a,parent,anchor,u,v=pcall(b.GetPoint,b,1)
    return ok and miniPlain(a) and miniPlain(parent) and miniPlain(anchor) and miniNumber(u) and miniNumber(v)
        and a=="CENTER" and rawequal(parent,Minimap) and anchor=="CENTER" and math.abs(u-x)<=.01 and math.abs(v-y)<=.01
end
-- Only the saved choice owns the badge. Actual membership and assignment
-- are sampled separately on hover, never used to infer player intent.
local preferredGlyph={
    TANK="|A:groupfinder-icon-role-large-tank:16:16|a",
    HEALER="|A:groupfinder-icon-role-large-heal:16:16|a",
    DAMAGER="|A:groupfinder-icon-role-large-dps:16:16|a",
}
function preferredRole.refreshBadge()
    local badge=preferredRole.badge
    if not badge then return end
    if miniRead(InCombatLockdown)~=false then
        local card=preferredRole.card
        if card then miniAccepted(card.RegisterEvent,card,"PLAYER_REGEN_ENABLED") end
        return
    end
    if not miniOwner() or not miniFlag(badge,"IsForbidden",false)
        or not rawequal(miniRead(badge.GetParent,badge),minimapButton) then return end
    local key=AT.db and AT.db.enabled and AT.GetPreferredRole()
    local text=preferredGlyph[key] or ""
    if preferredRole.lastGlyph~=text and miniAccepted(badge.SetText,badge,text) then preferredRole.lastGlyph=text end
end
function preferredRole.describe(tip)
    if not AT.db or AT.db.enabled~=true then return end
    local key=AT.GetPreferredRole()
    if not key then return end
    tip:AddLine("Preferred role: "..roleKeys[key],1,.82,.32)
    if miniRead(InCombatLockdown)~=false or miniRead(IsInGroup)~=true then return end
    local assigned=roleAssigned()
    if assigned then
        tip:AddLine("Group assignment: "..(roleKeys[assigned] or "Unassigned"),.85,.91,1)
    end
end
local function setMiniPoint(x,y,forceClear)
    local b=minimapButton
    if not miniOwner() then return false end
    if forceClear and not miniAccepted(b.ClearAllPoints,b) then return false end
    return miniAccepted(b.SetPoint,b,"CENTER",Minimap,"CENTER",x,y) and miniPoint(x,y)
end
updateMinimap=function(wanted,mode)
    if not miniOwner() or not AT.db then return false end
    local w=miniNumber(miniRead(Minimap.GetWidth,Minimap))
    if not w or w<=0 then return false end
    local saved=miniNumber(AT.db.minimapAngle)
    local angle=(miniNumber(wanted) or saved or 220)%360
    local radius=w/2+4
    local radians=math.rad(angle)
    local x,y=math.cos(radians)*radius,math.sin(radians)*radius
    if not miniNumber(x) or not miniNumber(y) then return false end
    local old=minimapGeometry
    if old and not rawequal(old.map,Minimap) then old=nil;minimapGeometry=nil end
    local oldStill=old and miniPoint(old.x,old.y)
    -- Never seize a placement changed by another minimap owner during a
    -- passive resize. Only the user's actual drag can replace that anchor.
    if old and not oldStill and mode~="drag" and not minimapHiddenByUs then minimapLayoutDirty=nil;return false end
    if not (oldStill and math.abs(old.x-x)<=.01 and math.abs(old.y-y)<=.01) then
        if not setMiniPoint(x,y,not oldStill) then
            if old and (miniPoint(old.x,old.y) or setMiniPoint(old.x,old.y,true)) then return false end
            if miniOwner() and miniAccepted(minimapButton.Hide,minimapButton) then minimapHiddenByUs=true end
            return false
        end
    end
    minimapGeometry={map=Minimap,x=x,y=y,angle=angle};minimapLayoutDirty=nil
    if saved~=angle then AT.db.minimapAngle=angle end
    if minimapHiddenByUs and miniAccepted(minimapButton.Show,minimapButton) then minimapHiddenByUs=nil end
    return true
end
local function stopMiniDrag(self)
    if minimapDrag and minimapDrag.button==self then self.nqtDragRelease=minimapDrag;minimapDrag=nil end
    local locked=miniRead(InCombatLockdown)
    if self==minimapButton and (locked==false or locked==true) and miniFlag(self,"IsForbidden",false)
        and miniFlag(self,"CanChangeProtectedState",true) and (locked==false or miniFlag(self,"IsProtected",false)) then
        miniAccepted(self.SetScript,self,"OnUpdate",nil)
    end
end
local function queueMiniLayout()
    minimapLayoutDirty=true
    if not (C_Timer and type(C_Timer.After)=="function") then return end
    local t=miniNumber(miniRead(GetTime))
    if sizeTicket then
        if t and sizeTicket.at and (t<sizeTicket.at or t-sizeTicket.at>=.5) then sizeTicket=nil
        else if t and not sizeTicket.at then sizeTicket.at=t end;return end
    end
    local ticket={at=t,map=Minimap};sizeTicket=ticket
    local armed,premature
    local ok,result=pcall(C_Timer.After,0,function()
        if armed==nil then premature=true;return end
        if not armed or sizeTicket~=ticket then return end
        sizeTicket=nil
        if ticket.map==Minimap then updateMinimap(nil,"layout") end
    end)
    armed=ok and miniPlain(result) and result~=false and not premature
    if not armed and sizeTicket==ticket then sizeTicket=nil end
end
local function initMinimapButton()
    minimapButton = CreateFrame("Button", "AutoTrackMinimapButton", Minimap, "BackdropTemplate")
    minimapButton:SetSize(31, 31)
    minimapButton:SetFrameStrata("MEDIUM")
    local level=miniNumber(miniRead(Minimap.GetFrameLevel,Minimap))
    if level then minimapButton:SetFrameLevel(level+8) end
    minimapButton:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8", edgeFile="Interface/Tooltips/UI-Tooltip-Border", edgeSize=10})
    minimapButton:SetBackdropColor(0.02, 0.10, 0.12, 0.98)
    minimapButton:SetBackdropBorderColor(0.34, 0.63, 0.60, 1)
    minimapButton:SetHighlightTexture("Interface/Minimap/UI-Minimap-ZoomButton-Highlight")
    -- Leatrix copies named textures when converting non-LibDBIcon buttons.
    -- FontString text is not copied by the minimap proxy.
    local icon = minimapButton:CreateTexture("AutoTrackMinimapButtonIcon", "OVERLAY", nil, 4)
    icon:SetSize(26, 26)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface/AddOns/NQT/MinimapAT.tga")
    minimapButton.icon = icon
    local badge=minimapButton:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    badge:SetPoint("BOTTOMRIGHT",minimapButton,"BOTTOMRIGHT",3,-3)
    preferredRole.badge=badge
    preferredRole.refreshBadge()
    minimapButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    minimapButton:RegisterForDrag("LeftButton")
    minimapButton:SetScript("OnMouseDown",function(self) if not minimapDrag then self.nqtDragRelease=nil end end)
    minimapButton:SetScript("OnDragStart",function(self)
        if not miniOwner() then return end
        if GameTooltip then miniAccepted(GameTooltip.Hide,GameTooltip) end
        local receipt={button=self,map=Minimap,db=AT.db};minimapDrag=receipt
        local armed=miniAccepted(self.SetScript,self,"OnUpdate",function()
            if minimapDrag~=receipt then return end
            if receipt.db~=AT.db or receipt.map~=Minimap or self~=minimapButton or not miniOwner() then stopMiniDrag(self);return end
            local scale=miniNumber(miniRead(Minimap.GetEffectiveScale,Minimap))
            local x,y=miniRead(GetCursorPosition)
            local mx,my=miniRead(Minimap.GetCenter,Minimap)
            x,y,mx,my=miniNumber(x),miniNumber(y),miniNumber(mx),miniNumber(my)
            if not scale or scale<=0 or not x or not y or not mx or not my then return end
            local dx,dy=x/scale-mx,y/scale-my
            if not miniNumber(dx) or not miniNumber(dy) or dx*dx+dy*dy<.0001 then return end
            local angle=miniNumber(math.deg(math.atan2(dy,dx)))
            if angle then updateMinimap(angle,"drag") end
        end)
        if not armed and minimapDrag==receipt then minimapDrag=nil end
    end)
    minimapButton:SetScript("OnDragStop",stopMiniDrag)
    minimapButton:SetScript("OnHide",stopMiniDrag)
    minimapButton:SetScript("OnClick", function(_, button)
        if type(_)=="table" and rawget(_,"nqtDragRelease") then _.nqtDragRelease=nil;return end
        if button=="RightButton" then
            setGlobalEnabled(not AT.db.enabled)
            updateState()
        elseif panel:IsShown() then panel:Hide() else panel:Show() end
    end)
    minimapButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("Nexus Quest Tools")
        preferredRole.describe(GameTooltip)
        GameTooltip:AddLine("Left-click: Options", 0.9, 0.95, 1)
        GameTooltip:AddLine("Right-click: Enable / pause", 0.9, 0.95, 1)
        GameTooltip:AddLine("Drag: Move around minimap", 0.9, 0.95, 1)
        GameTooltip:Show()
    end)
    minimapButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if miniOwner() and not updateMinimap(nil,"init") and miniAccepted(minimapButton.Hide,minimapButton) then minimapHiddenByUs=true end
    if miniRead(InCombatLockdown)==false and Minimap and type(Minimap.HookScript)=="function" then
        miniAccepted(Minimap.HookScript,Minimap,"OnSizeChanged",queueMiniLayout)
    end
end

function AT.InitOptions()
    buildPanel()
    if Minimap then initMinimapButton()
    else
        -- Keep settings and commands usable while the minimap is absent.
        panel:RegisterEvent("PLAYER_ENTERING_WORLD")
        panel:RegisterEvent("ADDON_LOADED")
        panel:SetScript("OnEvent",function(self)
            if not Minimap then return end
            self:UnregisterEvent("PLAYER_ENTERING_WORLD")
            self:UnregisterEvent("ADDON_LOADED")
            self:SetScript("OnEvent",nil)
            initMinimapButton()
            minimapButton.icon:SetDesaturated(not AT.db.enabled)
            minimapButton.icon:SetAlpha(AT.db.enabled and 1 or .76)
        end)
    end
    SLASH_AUTOTRACK1 = "/autotrack"
    SLASH_AUTOTRACK2 = "/at"
    SlashCmdList.AUTOTRACK = function(arg,editBox)
        local command, rest = (arg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
        if command == "guide" then
            openLevelGuide()
        elseif command == "target" then
            if AT.OpenTargetEditor then AT.OpenTargetEditor() end
        elseif command == "ping" then
            placeMouseoverMacro(AT.PickupPingMacro,"AT Ping")
        elseif command == "x" then
            placeMouseoverMacro(AT.PickupCrossMacro,"AT X (secondary marker)")
        elseif command == "skull" then
            placeSkullMacro()
        elseif command == "set" then
            saveCurrentTarget()
        elseif command == "include" then
            local id = tonumber(rest)
            if id and AT.IsQuestExcluded and AT.IsQuestExcluded(id) and AT.SetQuestExcluded then
                AT.SetQuestExcluded(id, false)
                AT.Say("Automatic tracking re-enabled for quest #" .. id .. ".")
            else
                AT.Say("Use /at excluded to find the ID, then /at include ID.")
            end
        elseif command == "routepin" then
            -- The ordinary chat parser supplies its active edit box before
            -- clearing the submitted text. Merely calling the slash table
            -- or changing C_Map state is not an explicit typed action.
            local ok,explicit=pcall(function()
                if rest~="" or not (editBox and ChatFrameUtil and ChatFrameUtil.GetActiveWindow()==editBox
                    and editBox:IsVisible()==true and editBox:HasFocus()==true) then return false end
                local typed=editBox:GetText()
                return (not issecretvalue or not issecretvalue(typed)) and type(typed)=="string"
                    and typed:lower():match("^%s*/at%s+routepin%s*$")~=nil
            end)
            if ok and explicit and AT.RequestExplicit71427Waypoint then
                if panel and panel:IsShown()~=false then AT.Say("Close NQT Settings first.");return end
                local result=AT.RequestExplicit71427Waypoint()
                if result=="build" then AT.Say("/at routepin is for Badlands and Azshara on WoW Forever 71427.")
                elseif result=="disabled" then AT.Say("Turn on Routing Engine first.")
                elseif result~="started" then AT.Say("Open the Stock map and show a waypoint on your current Badlands or Azshara map while on foot and out of combat.") end
            end
        elseif command == "gps" then
            local status,quest,details,source,unverified
            if AT.GetOnDemandGpsStatus then
                status,quest,details,source,unverified=AT.GetOnDemandGpsStatus()
            else
                if AT.RefreshQuestRoute then AT.RefreshQuestRoute() end
                if AT.GetQuestRouteStatus then status,quest,details,source=AT.GetQuestRouteStatus() end
            end
            local messages={
                sw_approach="Nearest verified approach only. The final walk to the pin is unverified.",
                sw_end="The verified line ends here. Your pin is unchanged.",
                sw_local="No separate verified walk in this cell.",
                sw_floor="The floor is uncertain. No walking line.",
                sw_blocked="This point has no verified dry connection. No walking line.",
                sw_chart="Stormwind coordinates could not be verified. No walking line.",
                sw_stale="The route evidence changed. Waiting for a fresh route.",
                sw_sector="Stormwind routes stay in one sector. No verified crossing connects these positions.",
                sw_range="No verified local Stormwind walk to this target.",
                sw_pin="Place a new stock Stormwind pin.",
                provider_missing="No compatible walking-route provider is loaded for this map.",
                objective_missing="No usable objective coordinates on this walking map.",
                interior="Route hidden in an interior or uncertain floor.",
                not_walking="Walking route paused while swimming, flying, or riding a flight path.",
                position="Waiting for a reliable player position.",
                arrival="Route hidden inside the objective area.",
                disabled="Walking GPS is disabled.",
                no_quest="No active quest to route.",
                planning="Waiting for the walking route.",
                replan="Recalculating after leaving the route.",
                routed="Walking route ready.",
                road="Road-aware walking route ready.",
            }
            if status=="provider_missing" and unverified=="71427" then
                messages.provider_missing="Bundled walking data is not verified for game build 71427."
            elseif status=="provider_missing" and type(GetBuildInfo)=="function" then
                -- Explicit status only. Never advertise availability or
                -- replace a real path, another blocker, or flight advice.
                local ok,version,build=pcall(GetBuildInfo)
                if ok and (not issecretvalue or not issecretvalue(version) and not issecretvalue(build))
                    and version=="1.60.1" and (build=="71542" or build==71542 or build=="71619" or build==71619) then
                    messages.provider_missing="No verified local walking route for this target on build "..tostring(build).."."
                end
            end
            AT.Say("GPS" .. (source=="waypoint" and " waypoint" or quest and (" quest #" .. quest) or "") .. ": " ..
                (messages[status] or ("No walking route available" .. (status and (" (" .. status .. ").") or "."))))
            if details then AT.Say(details) end
        elseif command == "order" then
            local slots=AT.GetTrackingOrderSlots and AT.GetTrackingOrderSlots()
            if type(slots)~="table" or #slots==0 then AT.Say("Tracking order is empty.");return end
            local function titleFor(id)
                return questTitle(id) or (ordinaryQuestID(id) and ("Quest #"..id) or "Unknown quest")
            end
            for _,slot in ipairs(slots) do
                local active=slot.active or {}
                local label
                if #active>0 then
                    local names={}
                    for _,id in ipairs(active) do names[#names+1]=titleFor(id) end
                    label=table.concat(names,", ")
                elseif slot.nextID then
                    label="Waiting for "..titleFor(slot.nextID)
                else
                    label=titleFor(slot.anchor).." (next step not verified)"
                end
                AT.Say(("%d. %s"):format(slot.position,label))
            end
        elseif command == "excluded" then
            local ids = {}
            for id, excluded in pairs(AT.char.excludedQuests or {}) do
                if ordinaryQuestID(id) and (not issecretvalue or not issecretvalue(excluded)) and excluded then ids[#ids + 1] = id end
            end
            table.sort(ids)
            if #ids == 0 then AT.Say("No quests are excluded."); return end
            AT.Say("Excluded quests. Use /at include ID to re-enable one.")
            for _, id in ipairs(ids) do
                local title=questTitle(id)
                AT.Say("#" .. id .. (type(title) == "string" and ("  " .. title) or ""))
            end
        elseif panel:IsShown() then panel:Hide() else panel:Show() end
    end
    SLASH_NEXUSQUESTTOOLSETTINGS1 = "/nqt"
    SlashCmdList.NEXUSQUESTTOOLSETTINGS = function(arg)
        local command,rest=(arg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
        if command=="guide" then openLevelGuide();return end
        if command=="perf" and AT.PerfCommand then AT.PerfCommand(rest);return end
        if type(arg)=="string" and arg:match("^%s*minimap%s*$") then
            AT.Say(AT.CheckDungeonMinimapRender and AT.CheckDungeonMinimapRender() or "Dungeon minimap check is not loaded.")
            return
        end
        if not panel:IsShown() then panel:Show() end
    end
    AT.RefreshOptions = refreshPanel
    local visibleTicker
    panel:HookScript("OnShow",function()
        if visibleTicker or not C_Timer or type(C_Timer.NewTicker)~="function" then return end
        local ticket={}
        visibleTicker=ticket
        local ok,handle=pcall(C_Timer.NewTicker,1.5,function()
            if visibleTicker==ticket and panel:IsShown() then refreshPanel() end
        end)
        local valid,canCancel=pcall(function()
            return ok and (not issecretvalue or not issecretvalue(handle)) and handle
                and type(handle.Cancel)=="function"
        end)
        if visibleTicker==ticket and valid and canCancel then ticket.handle=handle
        else
            if visibleTicker==ticket then visibleTicker=nil end
            if valid and canCancel then pcall(handle.Cancel,handle) end
        end
    end)
    panel:HookScript("OnHide",function()
        local ticket=visibleTicker
        visibleTicker=nil
        if ticket and ticket.handle then pcall(ticket.handle.Cancel,ticket.handle) end
    end)
    -- Register the commands before applying optional UI integrations.
    -- Core still reports any settings error from the initial refresh.
    updateState()
end






