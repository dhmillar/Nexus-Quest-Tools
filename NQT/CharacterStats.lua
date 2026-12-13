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
local function settingScale(key,low,high)
    local v=field(AT.db,key)
    if type(v)=="string" and v:match("^%d+%.?%d*$") then v=tonumber(v) end
    return min(high,max(low,number(v) or 100))*.01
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
-- Screen positions returned by WoW are in each frame's scaled coordinate
-- system. Convert both right edges to screen space before spending room.
local function panelBounds(pane)
    local width,height=number(call(pane.GetWidth,pane)),number(call(pane.GetHeight,pane))
    if not (width and height and width>0 and height>0) then return end
    if field(AT.db,"characterStatsWide")~=true then return width,height,false end
    local scale=number(call(pane.GetEffectiveScale,pane))
    local screenScale=UIParent and number(call(UIParent.GetEffectiveScale,UIParent))
    local at=number(call(pane.GetRight,pane))
    local edge=UIParent and number(call(UIParent.GetRight,UIParent))
    if not (scale and scale>0 and screenScale and screenScale>0 and at and edge) then return width,height,false end
    local free=(edge*screenScale-at*scale)/scale-8
    local want=min(662,max(370,width*2+18))
    local combined=floor(min(want,width+max(0,free)))
    local need=max(350,width*1.56)
    if combined<need or combined<=width+48 then return width,height,false end
    return combined,height,true
end
local function setPanelBounds(p)
    local pane=UI.stock
    if not pane or UI.settingBounds then return end
    local w,h,wide=panelBounds(pane)
    if not w then return end
    if p.anchorW~=w or p.anchorH~=h or p.wide~=wide then
        UI.settingBounds=true
        p.anchorW,p.anchorH,p.wide=w,h,wide
        p:ClearAllPoints();p:SetPoint("TOPLEFT",pane,"TOPLEFT",0,0);p:SetSize(w,h)
        UI.layout=nil
        UI.settingBounds=nil
    end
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
        local g={name=name,rows={},number=#groups+1}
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
    local signatures,assigned={},{}
    for _,schema in ipairs(type(catalog)=="table" and catalog or {}) do
        if field(schema,"unit")~="pet" then
            local name=text(field(schema,"categoryName"))
            local first=field(field(field(schema,"stats"),1),"stat")
            if name and type(first)=="string" and not signatures[name] then signatures[name]="stat:"..first end
        end
    end
    for _,g in ipairs(groups) do
        local k=signatures[g.name]
        if not k and g.rows[1] and g.rows[1].key:find("atlas:UI-Character-Info-Resistance-",1,true)==1 then k="stat:resistances" end
        k=k or ("section:"..g.name)
        local seen=(assigned[k] or 0)+1;assigned[k]=seen
        g.key=seen==1 and k or (k..":"..seen)
    end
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
                        waiting.key="unavailable"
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
    local path,size,flags=f:GetFont()
    f.nqtBasePath,f.nqtBaseSize,f.nqtBaseFlags=path,number(size) or 11,flags
    return f
end
local function resizeFont(f,scale)
    if f.nqtScale~=scale then
        local size=max(8,floor(f.nqtBaseSize*scale+.5))
        if f.nqtBasePath then f:SetFont(f.nqtBasePath,size,f.nqtBaseFlags) end
        f.nqtScale,f.nqtSize=scale,size
    end
end
local function cleanCount(s)
    local clean=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local _,chars=clean:gsub("[^\128-\191]","")
    return chars
end
local function width(f)
    local actual=number(call(f.GetUnboundedStringWidth,f)) or number(call(f.GetStringWidth,f))
    if actual and actual>0 then return actual end
    return cleanCount(f:GetText() or "")*(f.nqtSize or 11)*.58
end
local function wrap(f,on)
    f:SetWordWrap(on)
    if f.SetNonSpaceWrap then f:SetNonSpaceWrap(on) end
    if f.SetMaxLines then f:SetMaxLines(on and 0 or 1) end
end
local function lineHeight(f)
    return math.ceil((f.nqtSize or f.nqtBaseSize or 11)*1.22)
end
local function wrappedHeight(f,message,w)
    f:SetText(message);wrap(f,true)
    f:SetWidth(max(1,w));f:SetHeight(0)
    local native=number(call(f.GetStringHeight,f))
    local fallback=lineHeight(f)*max(1,math.ceil(width(f)/max(1,w)))
    -- Native font metrics handle word boundaries and locale-specific fonts;
    -- a conservative advance estimate only covers old/missing metrics.
    return math.ceil(max(lineHeight(f),native and native>0 and native or fallback))
end
local function fitText(f,message,short,w)
    f:SetText(message)
    if short and width(f)>w then f:SetText(short) end
    return width(f)
end
local function place(f,p,x,y,w,h)
    f:ClearAllPoints();f:SetPoint("TOPLEFT",p,"TOPLEFT",x,-y);f:SetSize(max(1,w),max(1,h))
end
local function labelAt(f,p,x,y,w,h,message)
    place(f,p,x,y,w,h);if message~=nil then f:SetText(message) end
end
local function fill(r,color) r:SetColorTexture(unpack(color)) end
-- Draw a small real toothed gear using native textures. No glyph/font or
-- external texture dependency. The hollow ring is part of the silhouette.
local function makeGear(parent,callback)
    local g=CreateFrame("Button",nil,parent)
    g.bg=rect(g,"BACKGROUND",card);g.bg:SetAllPoints()
    g.border=rect(g,"BORDER",outline);g.border:SetPoint("BOTTOMLEFT");g.border:SetPoint("BOTTOMRIGHT");g.border:SetHeight(1)
    g.teeth,g.ring={},{}
    for i=1,8 do g.teeth[i]=rect(g,"ARTWORK",soft);g.ring[i]=rect(g,"ARTWORK",soft) end
    g:SetScript("OnClick",callback)
    g:SetScript("OnEnter",function(self)
        fill(self.bg,active)
        if self.active then tip(self,"Done editing stats","Return to your collapsed categories and chosen values.")
        else tip(self,"Edit stats","Choose which stats this character shows.") end
    end)
    g:SetScript("OnLeave",function(self)
        fill(self.bg,self.active and active or card);hideTip(self)
    end)
    return g
end
local function paintGear(g,size,editing)
    local color=editing and bronze or soft
    fill(g.bg,editing and active or card);fill(g.border,editing and bronze or outline)
    g.active=editing
    local center,radius=size*.5,size*.238
    for i,t in ipairs(g.teeth) do
        local theta=(i-1)*math.pi*.25
        local nx,ny=math.cos(theta),math.sin(theta)
        local roll=g.ring[i]
        local ringW,ringH=radius*.90,max(1,radius*.33)
        place(roll,g,center+nx*radius*.68-ringW*.5,center-ny*radius*.68-ringH*.5,ringW,ringH)
        roll:SetRotation(theta+math.pi*.5);fill(roll,color)
        local qW,qH=radius*.64,radius*.49
        place(t,g,center+nx*radius-qW*.5,center-ny*radius-qH*.5,qW,qH)
        t:SetRotation(theta);fill(t,color)
    end
end
local function drawChevron(f,row,editing)
    for _,t in ipairs(f.chevron) do t:SetShown(not editing) end
    if editing then return end
    local c,l,w,y=2,8,6,row.h*.5-1
    for i,t in ipairs(f.chevron) do
        if row.collapsed then
            place(t,f,l,y+(i-1)*c-(i==1 and 2 or 0),w,2)
            t:SetRotation(i==1 and -math.pi*.25 or math.pi*.25)
        else
            place(t,f,l+(i-1)*3,y,w,2)
            t:SetRotation(i==1 and -math.pi*.25 or math.pi*.25)
        end
    end
end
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
        hideTip(p.gear)
        for _,f in ipairs(p.cards) do
            hideTip(f);hideTip(f.check)
            f.data=nil;f:Hide()
        end
        p:Hide()
    end
    if UI.returnTo then UI.returnTo:Hide();hideTip(UI.returnTo) end
    UI.groups,UI.index,UI.view,UI.live,UI.layout,UI.raw=nil,nil,nil,nil,nil,nil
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
    UI.layout=nil;repaint()
end
local function toggleCategory(row)
    if not row or not row.categoryKey or not canOverlay() or UI.edit or UI.stockMode or not visible(UI.panel) then return end
    local p,g=owner()
    if not p or p~=UI.owner or g~=UI.guid then refresh();return end
    local prefs=field(p,"characterStatsCollapsed")
    if type(prefs)~="table" then prefs={};p.characterStatsCollapsed=prefs end
    if prefs[row.categoryKey] then prefs[row.categoryKey]=nil else prefs[row.categoryKey]=true end
    UI.categoryAnchor={key=row.categoryKey,delta=UI.offset-row.y}
    UI.layout=nil;repaint()
end
local function scrollBy(delta)
    if not (UI.panel and visible(UI.panel) and UI.view) then return end
    local nextOffset=max(0,min(UI.limit or 0,UI.offset+delta))
    if nextOffset~=UI.offset then UI.offset=nextOffset;repaint() end
end

local function makeCard(p)
    local b=CreateFrame("Button",nil,p)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel",function(_,d)
        if number(d) then scrollBy(d>0 and -(UI.wheelStep or 28) or (UI.wheelStep or 28)) end
    end)
    b.bg=rect(b,"BACKGROUND",card);b.bg:SetAllPoints()
    b.mark=rect(b,"ARTWORK",teal);b.mark:SetWidth(2)
    b.heading=font(b,"GameFontNormalSmall",bronze)
    b.chevron={rect(b,"ARTWORK",bronze),rect(b,"ARTWORK",bronze)}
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
        if self.data and self.data.key then toggleHidden(self.data.key)
        elseif self.data and self.data.category then toggleCategory(self.data) end
    end)
    check:SetScript("OnClick",function()
        if b.data and b.data.key then toggleHidden(b.data.key) end
    end)
    local function hover(frame)
        local data=b.data
        if data and data.category and not UI.edit then
            fill(b.bg,active)
            tip(frame,data.category,data.collapsed and "Click to expand this category." or "Click to collapse this category.")
            return
        end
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
    p:SetFrameLevel(pane:GetFrameLevel()+12)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    p.bg=rect(p,"BACKGROUND",black);p.bg:SetAllPoints()
    p.cards={}
    local viewport=CreateFrame("Frame",nil,p)
    viewport:SetClipsChildren(true);viewport:EnableMouseWheel(true)
    viewport:SetScript("OnMouseWheel",function(_,d)
        if number(d) then scrollBy(d>0 and -(UI.wheelStep or 28) or (UI.wheelStep or 28)) end
    end)
    p.viewport=viewport
    p.columnDivider=rect(viewport,"BACKGROUND",outline);p.columnDivider:Hide()
    p.measure={label=font(p),value=font(p,"GameFontNormalSmall"),heading=font(p,"GameFontNormalSmall")}
    for _,f in pairs(p.measure) do f:Hide() end
    p.header=rect(p,"BORDER",header)
    p.accent=rect(p,"ARTWORK",bronze);p.accent:SetPoint("TOPLEFT");p.accent:SetPoint("TOPRIGHT");p.accent:SetHeight(2)
    p.footer=font(p,"GameFontHighlightSmall",soft)
    p.footerDot=rect(p,"ARTWORK",teal);p.footerDot:SetSize(4,4)
    p.empty=font(p,"GameFontHighlight",light)
    local gear=makeGear(p,function(self)
        if not canOverlay() or not visible(p) then return end
        hideTip(self)
        -- Leave the normal scroll position and collapse preferences alone.
        if not UI.edit then UI.normalOffset=UI.offset;resetScroll()
        else UI.offset=UI.normalOffset or 0;UI.normalOffset=nil end
        UI.edit=not UI.edit;UI.layout=nil;repaint()
    end)
    local normal=button(p,"Blizzard",function()
        if not canOverlay() or not visible(p) then return end
        UI.stockMode=true;UI.edit=false;resetScroll();refresh()
    end)
    local restore=button(p,"Reset",function()
        if not (canOverlay() and visible(p) and UI.edit) then return end
        local o,g=owner()
        if o and o==UI.owner and g==UI.guid then
            o.characterStatsHidden=nil;UI.layout=nil;resetScroll();repaint()
        end
    end)
    p.gear,p.normal,p.restore=gear,normal,restore
    p:SetScript("OnMouseWheel",function(_,d)
        if number(d) then scrollBy(d>0 and -(UI.wheelStep or 28) or (UI.wheelStep or 28)) end
    end)
    p:SetScript("OnSizeChanged",function(_,w,h)
        if not UI.settingBounds and UI.groups and canOverlay() and number(w) and number(h) and w>=158 and h>=177 then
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
    returnTo:SetPoint("BOTTOMLEFT",pane,"BOTTOMLEFT",8,3);returnTo:SetSize(82,21)
    returnTo:SetFrameLevel(pane:GetFrameLevel()+13)
    returnTo:Hide()
    UI.returnTo=returnTo
    setPanelBounds(p)
end

local function layout(p,w,h,scale,density)
    local gap=floor(4*density+.5)
    local pad=max(6,floor(9*density+.5))
    local inner=w-2*pad
    for _,f in ipairs({p.footer,p.empty,p.restore.text,p.normal.text,p.measure.label,p.measure.value,p.measure.heading}) do
        resizeFont(f,scale)
    end
    local gearSize=max(22,floor(23*math.sqrt(scale*density)+.5))
    local headHeight=gearSize+2*gap
    local footerH=max(lineHeight(p.footer),lineHeight(p.normal.text))+gap*2
    local bodyY=headHeight+gap
    local footY=h-footerH
    local bodyH=max(1,footY-bodyY-gap)
    local scrollW=11
    place(p.header,p,0,2,w,headHeight)
    place(p.gear,p,w-pad-gearSize,gap,gearSize,gearSize)
    paintGear(p.gear,gearSize,UI.edit)
    place(p.viewport,p,pad,bodyY,inner,bodyH)
    place(p.slider,p,w-pad-scrollW,bodyY,scrollW,bodyH)
    p.restore:SetShown(UI.edit);p.normal:SetShown(not UI.edit)
    local side=UI.edit and p.restore or p.normal
    local sideW=fitText(side.text,UI.edit and "Reset" or "Blizzard",UI.edit and nil or "Stock",inner*.50)+2*gap+8
    place(side,p,w-pad-sideW,footY+gap-1,sideW,footerH-gap)
    p.footerDot:ClearAllPoints();p.footerDot:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",pad,max(2,footerH*.5-2))
    local footerW=max(1,inner-sideW-9-gap)
    labelAt(p.footer,p,pad+9,footY,footerW,footerH)

    local prefs,collapsed=settings(),field(UI.owner,"characterStatsCollapsed")
    local list,enabled,hidden={},0,0
    for _,g in ipairs(UI.groups) do
        local began=false
        local folded=not UI.edit and field(collapsed,g.key)==true
        for _,r in ipairs(g.rows) do
            local off=field(prefs,r.key)==true
            if r.available then
                if off then hidden=hidden+1 else enabled=enabled+1 end
            end
            if UI.edit or r.available and not off then
                if not began then list[#list+1]={category=g.name,categoryKey=g.key,collapsed=folded};began=true end
                if not folded then
                    list[#list+1]={key=r.key,label=r.label,value=r.value,detail=r.detail,more=r.more,available=r.available,off=off}
                end
            end
        end
    end
    local footer=UI.edit and ("%d shown · %d hidden"):format(enabled,hidden) or ("WoW values · %d stats"):format(enabled)
    local compact=UI.edit and ("%d/%d on"):format(enabled,enabled+hidden) or ("%d stats"):format(enabled)
    fitText(p.footer,footer,compact,footerW)
    p.empty:SetShown(#list==0)
    if #list==0 then
        local emptyText="No active stats selected"
        local emptyH=wrappedHeight(p.empty,emptyText,inner-2*gap)
        labelAt(p.empty,p.viewport,gap,gap,inner-2*gap,min(emptyH,bodyH-gap))
    end

    local colGap=2*gap+4
    local checkSize=max(13,floor(15*math.sqrt(scale*density)+.5))
    local rowGap=max(1,floor(2*density+.5))
    local meter=p.measure
    local function measureRows(wide)
        local y=0
        local rowPad=max(2,gap-1)
        local nameL=max(5,gap+2)
        for _,r in ipairs(list) do
            r.y=y
            if r.category then
                r.headX=UI.edit and nameL or nameL+15
                r.headH=wrappedHeight(meter.heading,r.category,wide-r.headX-nameL)
                r.h=r.headH+2*rowPad
            else
                local labelX=nameL+(UI.edit and checkSize+gap or 0)
                local free=wide-labelX-nameL
                local val=r.value or "—"
                r.labelX,r.val,r.textY=labelX,val,rowPad
                meter.label:SetText(r.label);meter.value:SetText(val)
                local wantedValue,wantedLabel=width(meter.value)+1,width(meter.label)+1
                local statusW=min(free*.54,max(26*density,wantedValue))
                local compactMode=wantedLabel+statusW+gap>free and wantedLabel>free-statusW-gap
                if compactMode then
                    r.labelW,r.valueW=free,free
                    r.labelH=wrappedHeight(meter.label,r.label,free)
                    r.valueH=wrappedHeight(meter.value,val,free)
                    r.valueX,r.valueY=labelX,rowPad+r.labelH+max(1,rowGap-1)
                    r.h=r.valueY+r.valueH+rowPad
                else
                    r.labelW,r.valueW=free-statusW-gap,statusW
                    r.labelH=wrappedHeight(meter.label,r.label,r.labelW)
                    r.valueH=wrappedHeight(meter.value,val,statusW)
                    r.valueX,r.valueY=wide-nameL-statusW,rowPad
                    r.h=max(r.labelH,r.valueH)+2*rowPad
                end
                if UI.edit then r.h=max(r.h,checkSize+2*rowPad) end
            end
            y=y+r.h+rowGap
        end
        local height=max(0,y-rowGap)
        if not p.wide or #list<2 then return height end
        -- Keep categories contiguous. Prefer the natural section break with
        -- the shortest taller column; ties leave the first column fuller.
        local split,tall
        for i,r in ipairs(list) do
            if i>1 and r.category then
                local left=max(0,r.y-rowGap)
                local span=max(left,height-r.y)
                if not tall or span<tall or span==tall and i>split then split,tall=i,span end
            end
        end
        -- If all rows belong to one section, keep its heading with the
        -- section in the left column rather than inventing another header.
        if not split then return height end
        local cutoff=list[split].y
        for i=split,#list do local r=list[i];r.col=2;r.y=r.y-cutoff end
        return tall
    end
    local function measure(gutter)
        local allW=inner-gutter
        local width=p.wide and floor((allW-colGap)*.5) or allW
        for _,r in ipairs(list) do r.col=1 end
        return measureRows(width),width
    end
    -- Measure with a reserved gutter first. Rows can only become shorter
    -- without that gutter, so this decision never oscillates on repaint.
    local total,rowWidth=measure(scrollW+gap)
    if total<=bodyH then total,rowWidth=measure(0) end
    p.columnDivider:SetShown(p.wide)
    if p.wide then place(p.columnDivider,p.viewport,rowWidth+floor(colGap*.5),0,1,bodyH) end
    local l={w=w,h=h,font=scale,density=density,rows=list,total=total,bodyH=bodyH,cardW=rowWidth,checks=checkSize,
        columnSpan=rowWidth+colGap}
    UI.layout=l
    return l
end

repaint=function()
    local p=UI.panel
    if not (p and UI.groups) then return end
    setPanelBounds(p)
    local w,h=call(p.GetWidth,p),call(p.GetHeight,p)
    if not (number(w) and number(h) and w>=158 and h>=177) then p:Hide();return end
    local scale=settingScale("characterStatsTextScale",100,160)
    local density=settingScale("characterStatsLayoutScale",85,150)
    local l=UI.layout
    if not l or l.w~=w or l.h~=h or l.font~=scale or l.density~=density then l=layout(p,w,h,scale,density) end
    local list=l.rows
    UI.view,UI.limit=list,max(0,l.total-l.bodyH)
    if UI.categoryAnchor then
        for _,r in ipairs(list) do
            if r.categoryKey==UI.categoryAnchor.key then UI.offset=r.y+UI.categoryAnchor.delta;break end
        end
        UI.categoryAnchor=nil
    end
    UI.offset=max(0,min(UI.limit,UI.offset))
    UI.wheelStep=max(12,min(floor(l.bodyH*.65),floor(l.checks*1.7)))
    UI.settingScroll=true
    p.slider:SetMinMaxValues(0,max(1,UI.limit));p.slider:SetValue(UI.limit-UI.offset)
    p.slider:SetShown(UI.limit>0)
    UI.settingScroll=nil
    local used=0
    for _,r in ipairs(list) do
        if r.y+r.h>UI.offset and r.y<UI.offset+l.bodyH then
            used=used+1
            local f=p.cards[used]
            if not f then f=makeCard(p.viewport);p.cards[used]=f end
            if f.data and f.data~=r then hideTip(f);hideTip(f.check) end
            resizeFont(f.heading,scale);resizeFont(f.label,scale);resizeFont(f.value,scale)
            place(f,p.viewport,(r.col-1)*l.columnSpan,r.y-UI.offset,l.cardW,r.h)
            f.data=r
            f:Show()
            f.heading:SetShown(r.category~=nil)
            f.label:SetShown(r.key~=nil);f.value:SetShown(r.key~=nil);f.mark:SetShown(r.category~=nil)
            f.check:SetShown(UI.edit and r.key~=nil)
            f:EnableMouse(r.key~=nil or r.category~=nil and not UI.edit)
            for _,t in ipairs(f.chevron) do t:Hide() end
            if r.category then
                f.color=header
                place(f.mark,f,0,3,2,max(1,r.h-6))
                wrap(f.heading,true)
                labelAt(f.heading,f,r.headX,(r.h-r.headH)*.5,l.cardW-r.headX-5,r.headH,r.category)
                drawChevron(f,r,UI.edit)
            else
                f.color=r.off and black or (used%2==0 and card or header)
                if UI.edit then
                    place(f.check,f,2,(r.h-l.checks)*.5,l.checks,l.checks);f.check:SetChecked(not r.off)
                end
                wrap(f.label,true);wrap(f.value,true)
                labelAt(f.label,f,r.labelX,r.textY,r.labelW,r.labelH,r.label)
                labelAt(f.value,f,r.valueX,r.valueY,r.valueW,r.valueH,r.val)
                f.label:SetTextColor(unpack((r.off or not r.available) and muted or light))
                f.value:SetTextColor(unpack((r.off or not r.available) and muted or bronze))
            end
            fill(f.bg,f.color)
        end
    end
    for i=used+1,#p.cards do
        local f=p.cards[i];f.data=nil;f:Hide();hideTip(f);hideTip(f.check)
    end
end

refresh=function(nativeUpdated)
    if UI.refreshing then return end
    local o,g=owner()
    if not (canOverlay() and o) then release();return end
    if UI.owner~=o or UI.guid~=g then
        UI.owner,UI.guid=o,g
        UI.stockMode,UI.edit,UI.normalOffset,UI.categoryAnchor=false,false,nil,nil;resetScroll();release()
    end
    if UI.stockMode then
        release()
        if UI.returnTo then
            local scale=settingScale("characterStatsTextScale",100,160)
            local density=settingScale("characterStatsLayoutScale",85,150)
            resizeFont(UI.returnTo.text,scale)
            local w=number(call(UI.stock.GetWidth,UI.stock)) or 200
            UI.returnTo:SetSize(min(w-16,width(UI.returnTo.text)+12*density),min(25,lineHeight(UI.returnTo.text)+4*density))
            UI.returnTo:Show()
        end
        return
    end
    local raw=field(UI.stock,"elementData")
    -- Sliders only reflow the existing snapshot. The real stock update
    -- callback can repeat with the same table, so it forces a fresh read.
    if not nativeUpdated and UI.groups and raw==UI.raw then repaint();return end
    UI.refreshing=true
    local groups,index,live=readNative(UI.stock)
    if groups then
        if not UI.panel then create(UI.stock) end
        UI.groups,UI.index,UI.live,UI.layout,UI.raw=groups,index,live,nil,raw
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
        if self==UI.stock and isEnabled() and hasVisibleOwner() then refresh(true) end
    end)
    if not ok then return end
    UI.stock=pane
    pane:HookScript("OnShow",function() if isEnabled() then refresh() end end)
    pane:HookScript("OnHide",function() if isEnabled() then release() end end)
    local function shifted()
        if canOverlay() and UI.panel and not UI.stockMode then
            if UI.groups then UI.panel:Show();repaint() else refresh() end
        end
    end
    pane:HookScript("OnSizeChanged",shifted)
    character:HookScript("OnSizeChanged",shifted)
    if type(_G.UpdateUIPanelPositions)=="function" then
        pcall(hooksecurefunc,"UpdateUIPanelPositions",shifted)
    end
    character:HookScript("OnHide",function()
        if isEnabled() then
            UI.stockMode,UI.edit,UI.normalOffset,UI.categoryAnchor=false,false,nil,nil;resetScroll();release()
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
        UI.owner,UI.guid,UI.edit,UI.stockMode,UI.normalOffset,UI.categoryAnchor=nil,nil,false,false,nil,nil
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
    eventFrame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    eventFrame:RegisterEvent("UI_SCALE_CHANGED")
    if attach() then eventFrame:UnregisterEvent("ADDON_LOADED")
    else eventFrame:RegisterEvent("ADDON_LOADED") end
    refresh()
end
