-- NQT Character stats. Read the live WoW Forever paper-doll projection;
-- never replace, hide, reparent, or write to a Blizzard frame or set.
local _, AT = ...
local UI = {}
local MAX_STATS = 128
local min, max, floor, abs = math.min, math.max, math.floor, math.abs
local noop = function() end

local bronze = {1,.78,.43}
local light = {.95,.91,.83}
local soft = {.76,.73,.66}
local muted = {.55,.55,.52}
local teal = {.38,.78,.70}
local black = {.078,.077,.072,1}
local card = {.122,.113,.090,1}
local active = {.200,.166,.108,1}
local outline = {.300,.256,.182,1}
local header = {.111,.106,.087,1}

local function plain(x) return not issecretvalue or not issecretvalue(x) end
local function field(t,k)
    if plain(t) and type(t)=="table" then
        local p=t[k];if plain(p) then return p end
    end
end
local function call(f,...)
    if type(f)~="function" then return end
    local ok,a,b=pcall(f,...)
    if ok and plain(a) then return a,plain(b) and b or nil end
end
local function number(n)
    return plain(n) and type(n)=="number" and n==n and abs(n)<1e12 and n
end
local function text(v,limit)
    if not plain(v) then return end
    if type(v)=="number" and number(v) then v=tostring(v) end
    if type(v)=="string" and #v>0 and #v<=(limit or 240) then return v end
end
local function visible(frame)
    return frame and call(frame.IsVisible,frame)==true
end
local function owner()
    local guid=call(UnitGUID,"player")
    if type(guid)=="string" and guid:match("^Player%-%d+%-%x+$") and type(AT.char)=="table" then
        return AT.char,guid
    end
end
local function isEnabled()
    return AT.db and AT.db.characterStatsEdit==true
end
local function stockPane()
    local character=_G.CharacterFrame
    local pane=character and call(character.GetStatsPane,character)
    if pane and pane==_G.CharacterStatsPaneScrollBox and pane.ScrollBox and type(pane.UpdateStats)=="function" then
        return character,pane
    end
end
local function hasVisibleOwner()
    local char,pane=stockPane()
    return pane==UI.stock and visible(char) and visible(_G.PaperDollFrame) and visible(pane)
        and call(pane.GetUnit,pane)=="player"
end
local function canOverlay()
    return isEnabled() and hasVisibleOwner() and call(InCombatLockdown)~=true
        and call(InputUtil and InputUtil.IsGamepadUIEnabled)~=true
end
local function hideTip(frame)
    if GameTooltip and call(GameTooltip.IsOwned,GameTooltip,frame)==true then GameTooltip:Hide() end
end
local function tip(frame,title,detail,more)
    if not GameTooltip then return end
    GameTooltip:SetOwner(frame,"ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    if detail then GameTooltip:AddLine(detail,.83,.80,.73,true) end
    if more then GameTooltip:AddLine(more,.83,.80,.73,true) end
    GameTooltip:Show()
end

-- Known definitions that may be temporarily absent from the stock output.
-- These are preferences in Edit only; no zero or unavailable stat is invented.
local labels = {
    HEALTH={"HEALTH","Maximum health"},POWER={"POWER_TYPE_POWER","Primary resource"},
    ALTERNATEMANA={"MANA","Mana"},ITEMLEVEL={"STAT_AVERAGE_ITEM_LEVEL","Item level"},
    MOVESPEED={"STAT_MOVEMENT_SPEED","Movement speed"},
    STRENGTH={"SPELL_STAT1_NAME","Strength"},AGILITY={"SPELL_STAT2_NAME","Agility"},
    STAMINA={"SPELL_STAT3_NAME","Stamina"},INTELLECT={"SPELL_STAT4_NAME","Intellect"},
    SPIRIT={"SPELL_STAT5_NAME","Spirit"},MAINHAND_DAMAGE={"INVTYPE_WEAPONMAINHAND","Main hand"},
    OFFHAND_DAMAGE={"INVTYPE_WEAPONOFFHAND","Off hand"},RANGED_DAMAGE={"INVTYPE_RANGED","Ranged"},
    ATTACK_AP={"ATTACK_POWER","Attack power"},RANGED_ATTACK_AP={"RANGED_ATTACK_POWER","Ranged attack power"},
    HITCHANCE={"STAT_HIT_CHANCE","Hit chance"},CRITCHANCE={"STAT_CRITICAL_STRIKE","Critical strike"},
    HASTE={"STAT_HASTE","Haste"},EXPERTISE={"STAT_EXPERTISE","Expertise"},
    ARMORPEN={"STAT_ARMOR_PENETRATION","Armor penetration"},SPELLPOWER={"STAT_SPELLPOWER","Spell power"},
    SPELLHEALING={"STAT_SPELLHEALING","Bonus healing"},SPELLPENETRATION={"STAT_SPELLPENETRATION","Spell penetration"},
    DEFENSE={"DEFENSE","Defense"},DODGE={"STAT_DODGE","Dodge"},PARRY={"STAT_PARRY","Parry"},
    BLOCK={"STAT_BLOCK","Block"},ARMOR={"ARMOR","Armor"},MANAREGEN={"MANA_REGEN","Mana regeneration"},
    WEAPON_SKILL={nil,"Weapon skill"},
}
local function fallbackLabel(key,id)
    local p=labels[key]
    if key=="WEAPON_SKILL" and id then
        local skill=call(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID,id)
        local n=text(field(skill,"name"))
        if n then return n end
    end
    return p and (p[1] and text(_G[p[1]]) or p[2]) or (key:gsub("_"," "))
end

local function nativeKey(raw)
    local key=text(field(raw,"name"),64)
    local detail=number(field(raw,"id"))
    if key and key:match("^[A-Z][A-Z0-9_]*$") then
        if detail and detail>0 and detail%1==0 then return key..":"..detail,key,detail end
        return key,key
    end
    local atlas=text(field(raw,"atlas"),80)
    if atlas and atlas:match("^[%w_-]+$") then return "atlas:"..atlas end
    local label=text(field(raw,"labelText"),160)
    if label then return "native:"..label end
end

local function layerText()
    return {SetText=function(self,v) self.value=v end,SetTextColor=noop}
end
local function materialize(raw,identifier,id)
    local name=text(field(raw,"labelText"))
    local value=text(field(raw,"valueText"))
    if value then
        return name,value,text(field(raw,"tooltip2"),1400),text(field(raw,"tooltip3"),1200)
    end
    local info=field(_G.PAPERDOLL_STATINFO,identifier)
    local update=field(info,"updateFunc")
    if type(update)~="function" then return end
    -- Native stat formatters set text and local tooltip fields on this
    -- disposable sink. It has no access to the original frames or scripts.
    local sink={Label=layerText(),Value=layerText(),Show=noop,Hide=noop}
    local ok=pcall(update,sink,"player",id)
    if not ok then return end
    name=text(sink.Label.value) or name
    value=text(sink.Value.value)
    if not (name and value) then return end
    return (name:gsub("%s*:%s*$","")),value,text(sink.tooltip2,1400),text(sink.tooltip3,1200)
end
-- Native UpdateStats has applied official class/form/rating visibility. Build
-- a display-only list from its rows and leave its ScrollBox data provider alone.
local function readNative(pane)
    local rows=field(pane,"elementData")
    if type(rows)~="table" or #rows==0 or #rows>MAX_STATS then return end
    local groups,index,activeGroup,found={},{},nil,0
    local function group(name)
        local g={name=name,rows={}}
        groups[#groups+1]=g
        return g
    end
    for _,raw in ipairs(rows) do
        local isHeader=field(raw,"isHeader")
        if isHeader==true then
            local label=text(field(raw,"name"))
            if not label then return end
            activeGroup=group(label)
        elseif isHeader==false then
            local key,identifier,id=nativeKey(raw)
            local unit=field(raw,"unit")
            if not key or index[key] or unit~=nil and unit~="player" then return end
            local label,value,detail,more=materialize(raw,identifier,id)
            if not label or value==nil then return end -- exact stock fallback on unhandled fields
            activeGroup=activeGroup or group(text(_G.STAT_CATEGORY_GENERAL) or "General")
            local row={key=key,label=label,value=value,detail=detail,more=more,available=true}
            activeGroup.rows[#activeGroup.rows+1]=row;index[key]=row;found=found+1
        else
            return
        end
    end
    if found==0 then return end
    local catalog=_G.PAPERDOLL_STATCATEGORIES
    if type(catalog)=="table" then
        local waiting,indexCount=nil,found
        for _,category in ipairs(catalog) do
            local side,list=field(category,"unit"),field(category,"stats")
            if (side==nil or side=="player") and type(list)=="table" then
                for _,schema in ipairs(list) do
                    local identifier=field(schema,"stat")
                    local key,_,id=nativeKey({name=identifier,id=field(schema,"id")})
                    if key and not index[key] and indexCount<MAX_STATS then
                        local row={key=key,label=fallbackLabel(identifier,id),available=false}
                        waiting=waiting or group("Not currently shown")
                        index[key]=row;waiting.rows[#waiting.rows+1]=row;indexCount=indexCount+1
                    end
                end
            end
        end
    end
    return groups,index,found
end

local function rect(parent,layer,color)
    local r=parent:CreateTexture(nil,layer)
    r:SetColorTexture(unpack(color))
    return r
end
local function font(parent,template,color)
    local f=parent:CreateFontString(nil,"OVERLAY",template or "GameFontHighlightSmall")
    f:SetTextColor(unpack(color or light));f:SetJustifyH("LEFT");f:SetJustifyV("MIDDLE")
    if f.SetMaxLines then f:SetMaxLines(1) end
    f:SetWordWrap(false)
    return f
end
local function place(f,p,x,y,w,h)
    f:ClearAllPoints();f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y);f:SetSize(max(1,w),max(1,h))
end
local function labelAt(f,p,x,y,w,h,message)
    place(f,p,x,y,w,h);if message~=nil then f:SetText(message) end
end
local function fill(r,color) r:SetColorTexture(unpack(color)) end
local function button(parent,caption,callback,highlight)
    local b=CreateFrame("Button",nil,parent)
    b.bg=rect(b,"BACKGROUND",highlight and active or card);b.bg:SetAllPoints()
    b.border=rect(b,"BORDER",outline);b.border:SetPoint("BOTTOMLEFT");b.border:SetPoint("BOTTOMRIGHT");b.border:SetHeight(1)
    b.text=font(b,"GameFontHighlightSmall",highlight and bronze or light)
    b.text:SetPoint("LEFT",4,0);b.text:SetPoint("RIGHT",-4,0);b.text:SetJustifyH("CENTER")
    b.text:SetText(caption)
    b:SetScript("OnClick",callback)
    b:SetScript("OnEnter",function(self) fill(self.bg,active) end)
    b:SetScript("OnLeave",function(self) fill(self.bg,highlight and active or card) end)
    return b
end
local function release()
    local p=UI.panel
    if p then
        for _,f in ipairs(p.cards) do
            hideTip(f);hideTip(f.check)
            f.data=nil;f:Hide()
        end
        p:Hide()
    end
    if UI.returnTo then UI.returnTo:Hide();hideTip(UI.returnTo) end
    UI.groups,UI.index,UI.view,UI.live=nil,nil,nil,nil
end

local refresh, repaint, resetScroll
local function settings()
    return UI.owner and field(UI.owner,"characterStatsHidden") or nil
end
local function toggleHidden(key)
    if not canOverlay() or not UI.edit or UI.stockMode or not UI.panel:IsVisible() or not UI.index or not UI.index[key] then return end
    local p,g=owner()
    if not p or p~=UI.owner or g~=UI.guid then refresh();return end
    local prefs=settings()
    if type(prefs)~="table" then prefs={};p.characterStatsHidden=prefs end
    if prefs[key]==true then prefs[key]=nil else prefs[key]=true end
    repaint()
end
local function scrollBy(delta)
    if not (UI.panel and visible(UI.panel) and UI.view) then return end
    local nextOffset=max(0,min(UI.limit or 0,UI.offset+delta))
    if nextOffset~=UI.offset then UI.offset=nextOffset;repaint() end
end

local function makeCard(p)
    local b=CreateFrame("Button",nil,p)
    b.bg=rect(b,"BACKGROUND",card);b.bg:SetAllPoints()
    b.mark=rect(b,"ARTWORK",teal);b.mark:SetWidth(2)
    b.heading=font(b,"GameFontNormalSmall",bronze)
    b.label=font(b)
    b.value=font(b,"GameFontNormalSmall",light)
    b.value:SetJustifyH("RIGHT")
    local check=CreateFrame("CheckButton",nil,b)
    check.box=rect(check,"BACKGROUND",black);check.box:SetAllPoints()
    check.frame=rect(check,"BORDER",outline);check.frame:SetPoint("BOTTOMLEFT");check.frame:SetPoint("BOTTOMRIGHT");check.frame:SetHeight(1)
    local tick=check:CreateTexture(nil,"ARTWORK")
    tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check");tick:SetAllPoints()
    check:SetCheckedTexture(tick)
    b.check=check
    b:SetScript("OnClick",function(self)
        if self.data and self.data.key then toggleHidden(self.data.key) end
    end)
    check:SetScript("OnClick",function()
        if b.data and b.data.key then toggleHidden(b.data.key) end
    end)
    local function hover(frame)
        local data=b.data
        if not data or not data.key then return end
        fill(b.bg,active)
        local detail=data.detail or (data.available and "Current value from the game." or "This stat does not currently appear in the game's character panel.")
        tip(frame,data.label..(data.value and "  "..data.value or ""),detail,data.more)
    end
    local function leave(frame) hideTip(frame);if b.color then fill(b.bg,b.color) end end
    b:SetScript("OnEnter",hover);b:SetScript("OnLeave",leave)
    check:SetScript("OnEnter",hover);check:SetScript("OnLeave",leave)
    return b
end

resetScroll=function()
    UI.offset=0
end
local function create(pane)
    local p=CreateFrame("Frame","NQTCharacterStatsPanel",pane)
    p:Hide()
    p:SetAllPoints(pane)
    p:SetFrameLevel(pane:GetFrameLevel()+12)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    p.bg=rect(p,"BACKGROUND",black);p.bg:SetAllPoints()
    p.cards={}
    p.header=rect(p,"BORDER",header)
    p.accent=rect(p,"ARTWORK",bronze);p.accent:SetPoint("TOPLEFT");p.accent:SetPoint("TOPRIGHT");p.accent:SetHeight(2)
    p.kicker=font(p,"GameFontNormalSmall",bronze)
    p.title=font(p,"GameFontNormalLarge",light)
    p.description=font(p,"GameFontHighlightSmall",soft)
    p.footer=font(p,"GameFontHighlightSmall",soft)
    p.footerDot=rect(p,"ARTWORK",teal);p.footerDot:SetSize(4,4)
    p.empty=font(p,"GameFontHighlight",light)
    local edit=button(p,"Edit",function()
        if not canOverlay() or not visible(p) then return end
        UI.edit=not UI.edit;resetScroll();repaint()
    end,true)
    local normal=button(p,"Blizzard",function()
        if not canOverlay() or not visible(p) then return end
        UI.stockMode=true;UI.edit=false;resetScroll();refresh()
    end)
    local restore=button(p,"Reset",function()
        if not (canOverlay() and visible(p) and UI.edit) then return end
        local o,g=owner()
        if o and o==UI.owner and g==UI.guid then
            o.characterStatsHidden=nil;resetScroll();repaint()
        end
    end)
    p.edit,p.normal,p.restore=edit,normal,restore
    p:SetScript("OnMouseWheel",function(_,d) if number(d) then scrollBy(d>0 and -3 or 3) end end)
    p:SetScript("OnSizeChanged",function(_,w,h)
        if UI.groups and canOverlay() and number(w) and number(h) and w>=158 and h>=177 then
            p:Show();repaint()
        end
    end)

    local slider=CreateFrame("Slider",nil,p)
    slider:SetOrientation("VERTICAL");slider:SetValueStep(1)
    slider:SetThumbTexture("Interface\\Buttons\\UI-ScrollBar-Knob")
    local thumb=slider:GetThumbTexture()
    if thumb then thumb:SetSize(10,22) end
    slider.track=rect(slider,"BACKGROUND",outline);slider.track:SetPoint("TOP",0,-4)
    slider.track:SetPoint("BOTTOM",0,4);slider.track:SetWidth(2)
    slider:SetScript("OnValueChanged",function(_,v)
        if UI.settingScroll or not number(v) or not visible(slider) then return end
        local off=max(0,min(UI.limit or 0,(UI.limit or 0)-floor(v+.5)))
        if off~=UI.offset then UI.offset=off;repaint() end
    end)
    p.slider=slider
    UI.panel=p
    local returnTo=button(pane,"NQT stats",function()
        if not canOverlay() then return end
        UI.stockMode=false;resetScroll();refresh()
    end,true)
    returnTo:SetPoint("BOTTOMLEFT",pane,"BOTTOMLEFT",8,5);returnTo:SetSize(82,21)
    returnTo:SetFrameLevel(pane:GetFrameLevel()+13)
    returnTo:Hide()
    UI.returnTo=returnTo
end

repaint=function()
    local p=UI.panel
    if not (p and UI.groups) then return end
    local w,h=call(p.GetWidth,p),call(p.GetHeight,p)
    if not (number(w) and number(h) and w>=158 and h>=177) then p:Hide();return end
    place(p.header,p,0,2,w,68)
    labelAt(p.kicker,p,10,5,w-20,14,"NQT / CHARACTER")
    labelAt(p.title,p,10,20,w-65,24,UI.edit and "Choose stats" or "Attributes")
    labelAt(p.description,p,10,47,w-84,16,UI.edit and "Check what to show" or "Character sheet")
    place(p.edit,p,w-49,20,40,23);p.edit.text:SetText(UI.edit and "Done" or "Edit")
    local side=p[UI.edit and "restore" or "normal"]
    p.restore:SetShown(UI.edit);p.normal:SetShown(not UI.edit)
    place(side,p,w-73,45,64,20)
    local list,enabled,hidden={},0,0
    local prefs=settings()
    for _,g in ipairs(UI.groups) do
        local began=false
        for _,r in ipairs(g.rows) do
            local off=field(prefs,r.key)==true
            if r.available then
                if off then hidden=hidden+1 else enabled=enabled+1 end
            end
            if UI.edit or r.available and not off then
                if not began then list[#list+1]={category=g.name};began=true end
                list[#list+1]=r
            end
        end
    end
    local rowH=(w<220 or UI.edit) and 30 or 24
    local count=max(1,min(32,floor((h-101)/rowH)))
    UI.view,UI.limit=list,max(0,#list-count)
    UI.offset=max(0,min(UI.limit,UI.offset))
    local scrollbar=UI.limit>0
    UI.settingScroll=true
    p.slider:SetMinMaxValues(0,max(1,UI.limit));p.slider:SetValue(UI.limit-UI.offset)
    p.slider:SetShown(scrollbar)
    UI.settingScroll=nil
    if scrollbar then place(p.slider,p,w-15,75,11,max(22,h-106)) end
    p.footerDot:ClearAllPoints();p.footerDot:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",11,13)
    labelAt(p.footer,p,20,h-25,w-27,19,UI.edit and ("%d shown  /  %d hidden"):format(enabled,hidden)
        or ("WoW values  ·  %d stats"):format(enabled))
    p.empty:SetShown(#list==0)
    if #list==0 then labelAt(p.empty,p,12,94,w-24,23,"No active stats selected") end
    local countNow=min(count,#list-UI.offset)
    for i=1,countNow do
        local f=p.cards[i]
        if not f then f=makeCard(p);p.cards[i]=f end
        local r=list[UI.offset+i]
        local cardW=w-(scrollbar and 28 or 18)
        local y=74+(i-1)*rowH
        place(f,p,9,y,cardW,rowH-2)
        f.data=r
        f:Show()
        f.heading:SetShown(r.category~=nil)
        f.label:SetShown(r.key~=nil);f.value:SetShown(r.key~=nil)
        f.mark:SetShown(r.category~=nil)
        f.check:SetShown(UI.edit and r.key~=nil)
        f:EnableMouse(r.key~=nil)
        if r.category then
            f.color=header
            place(f.mark,f,0,4,2,13)
            labelAt(f.heading,f,8,1,cardW-14,rowH-4,r.category)
        else
            local off=field(prefs,r.key)==true
            f.color=off and black or (i%2==0 and card or header)
            local checkPad=UI.edit and 22 or 0
            if UI.edit then place(f.check,f,3,3,15,15);f.check:SetChecked(not off) end
            local value=r.value or "—"
            f.value:SetText(value)
            local measured=number(call(f.value.GetUnboundedStringWidth,f.value)) or #value*5.3
            local valueW=min(floor(cardW*.49),max(32,measured+5))
            local left=7+checkPad
            f.label:SetText(r.label)
            local labelW=number(call(f.label.GetUnboundedStringWidth,f.label)) or #r.label*5.3
            if rowH>=30 and labelW>cardW-17-checkPad-valueW then
                labelAt(f.label,f,left,1,cardW-left-6,14)
                labelAt(f.value,f,left,14,cardW-left-6,13)
            else
                labelAt(f.label,f,left,1,cardW-17-checkPad-valueW,rowH-4)
                labelAt(f.value,f,cardW-valueW-7,1,valueW,rowH-4)
            end
            f.label:SetTextColor(unpack((off or not r.available) and muted or light))
            f.value:SetTextColor(unpack((off or not r.available) and muted or bronze))
        end
        fill(f.bg,f.color)
    end
    for i=countNow+1,#p.cards do
        local f=p.cards[i];f.data=nil;f:Hide();hideTip(f);hideTip(f.check)
    end
end

refresh=function()
    if UI.refreshing then return end
    local o,g=owner()
    if not (canOverlay() and o) then release();return end
    if UI.owner~=o or UI.guid~=g then
        UI.owner,UI.guid=o,g
        UI.stockMode,UI.edit=false,false;resetScroll();release()
    end
    if UI.stockMode then
        release()
        if UI.returnTo then UI.returnTo:Show() end
        return
    end
    UI.refreshing=true
    local groups,index,live=readNative(UI.stock)
    if groups then
        if not UI.panel then create(UI.stock) end
        UI.groups,UI.index,UI.live=groups,index,live
        UI.returnTo:Hide()
        UI.panel:Show()
        repaint()
    else
        release()
    end
    UI.refreshing=nil
end

local function attach()
    local character,pane=stockPane()
    if not pane or UI.stock and UI.stock~=pane then return end
    if UI.stock then return true end
    if call(InCombatLockdown)==true or type(hooksecurefunc)~="function" then return end
    -- Native post-update is the authoritative point; no OnUpdate, timer,
    -- native reinitialization, equipment interactions, or parallel stat polling.
    local ok=pcall(hooksecurefunc,pane,"UpdateStats",function(self)
        if self==UI.stock and isEnabled() and hasVisibleOwner() then refresh() end
    end)
    if not ok then return end
    UI.stock=pane
    pane:HookScript("OnShow",function() if isEnabled() then refresh() end end)
    pane:HookScript("OnHide",function() if isEnabled() then release() end end)
    character:HookScript("OnHide",function()
        if isEnabled() then
            UI.stockMode,UI.edit=false,false;resetScroll();release()
        end
    end)
    return true
end

local eventFrame
local function event(_,ev,name)
    if ev=="ADDON_LOADED" and name~="Blizzard_UIPanels_Game" then return end
    if ev=="PLAYER_REGEN_DISABLED" then release();return end
    AT.RefreshCharacterStats()
end

function AT.RefreshCharacterStats()
    if not isEnabled() then
        if eventFrame then eventFrame:UnregisterAllEvents() end
        UI.owner,UI.guid,UI.edit,UI.stockMode=nil,nil,false,false
        resetScroll();release()
        return
    end
    if not eventFrame then
        eventFrame=CreateFrame("Frame")
        eventFrame:SetScript("OnEvent",event)
    end
    eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
    eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
    eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    eventFrame:RegisterEvent("GAME_PAD_ACTIVE_CHANGED")
    if attach() then eventFrame:UnregisterEvent("ADDON_LOADED")
    else eventFrame:RegisterEvent("ADDON_LOADED") end
    refresh()
end
