-- NQT Character stats. Read the live WoW Forever paper-doll projection;
-- never replace, hide, reparent, or write to a Blizzard frame or set.
local _, AT = ...
local UI = {}
local MAX_STATS = 128
local min, max, floor, abs = math.min, math.max, math.floor, math.abs
local sides={"side","below"}
local noop = function() end

local bronze = {1,.78,.43}
local light = {.95,.91,.83}
local soft = {.76,.73,.66}
local muted = {.55,.55,.52}
local teal = {.38,.78,.70}
local hitGreen = {.49,.94,.57}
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
-- Give the extension the whole native Character width, but never move or
-- resize Blizzard's protected panel. Convert scaled bottoms to screen space.
local function panelBounds(p)
    local pane=UI.stock
    if p.area=="side" then
        return number(call(pane.GetWidth,pane)),number(call(pane.GetHeight,pane)),false,false
    end
    if field(AT.db,"characterStatsWide")~=true then return end
    local character=UI.character
    local width=number(call(character.GetWidth,character))
    local scale=number(call(character.GetEffectiveScale,character))
    local parentScale=UIParent and number(call(UIParent.GetEffectiveScale,UIParent))
    local y=number(call(character.GetBottom,character))
    local floorY=UIParent and number(call(UIParent.GetBottom,UIParent))
    if not (width and width>=190 and scale and scale>0 and parentScale and parentScale>0 and y and floorY) then return end
    local room=floor((y*scale-floorY*parentScale)/scale)-8
    local collapsed=not UI.edit and field(UI.owner,"characterStatsDropCollapsed")==true
    local headHeight=max(34,floor(30*settingScale("characterStatsLayoutScale",85,150)+.5))
    if collapsed then
        if room<headHeight then return end
        return width,headHeight,false,true
    end
    local need=max(104,floor(91*max(settingScale("characterStatsLayoutScale",85,150),
        settingScale("characterStatsTextScale",100,160))+.5))
    if room<need then return end
    return width,min(298,room),width>=380,false
end
local function setPanelBounds(p,w,h,wide,collapsed)
    if not (w and h and w>=158 and h>0) then return false end
    if p.anchorW~=w or p.anchorH~=h or p.wide~=wide or p.collapsed~=collapsed then
        UI.settingBounds=true
        p.anchorW,p.anchorH,p.wide,p.collapsed=w,h,wide,collapsed
        p:ClearAllPoints()
        local target=p.area=="below" and UI.character or UI.stock
        p:SetPoint("TOPLEFT",target,p.area=="below" and "BOTTOMLEFT" or "TOPLEFT",0,0)
        p:SetSize(w,h)
        p.layout=nil
        UI.settingBounds=nil
    end
    return true
end
local function hideTip(frame)
    if GameTooltip and call(GameTooltip.IsOwned,GameTooltip,frame)==true then GameTooltip:Hide() end
end
local function tip(frame,title,detail,more,hitHelp)
    if not GameTooltip then return end
    GameTooltip:SetOwner(frame,"ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    if detail then GameTooltip:AddLine(detail,.83,.80,.73,true) end
    if more then GameTooltip:AddLine(more,.83,.80,.73,true) end
    if hitHelp then
        GameTooltip:AddLine("8% for Melee and Ranged",.95,.82,.57,true)
        GameTooltip:AddLine("17% for Casters",.95,.82,.57,true)
    end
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

-- Camelot's native stat identifiers, not localized labels or rating IDs.
local explicitHit={HITCHANCE_MELEE=8,HITCHANCE_RANGED=8,HITCHANCE_SPELL=17}
local weaponClass={HUNTER=true,ROGUE=true,WARRIOR=true}
local casterClass={MAGE=true,PRIEST=true,WARLOCK=true}
local function genericHitTarget()
    local _,class=call(UnitClass,"player")
    if weaponClass[class] then return 8 end
    if casterClass[class] then return 17 end
    if class=="DRUID" then
        local _,token=call(UnitPowerType,"player")
        if token=="RAGE" or token=="ENERGY" then return 8 end
    end
    -- Mana alone does not distinguish a melee or caster hybrid.
end
local function hitCaption(value,target,nativeNumber)
    if not target then return end
    local clear=value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    local core=clear:gsub("\194\160"," "):gsub("\226\128\175"," ")
    local whole,frac=core:match("^%s*([+%-]?%d+)[%.,](%d+)%s*%%%s*$")
    if not whole then whole=core:match("^%s*([+%-]?%d+)%s*%%%s*$") end
    local digits=frac and #frac or 0
    if not whole or digits>6 then return end
    local shownValue=number(tonumber(frac and whole.."."..frac or whole))
    if not shownValue or shownValue<0 or shownValue>100 then return end
    -- Only use the stock unrounded value when it describes this exact
    -- rendered percent, not rating points. Otherwise preserve the text.
    if nativeNumber and nativeNumber>=0 and nativeNumber<=100
        and abs(shownValue-nativeNumber)<=.5*10^-digits+1e-8 then
        shownValue=nativeNumber
    end
    if shownValue>=target then return clear end
end

local function layerText()
    return {SetText=function(self,v) self.value=v end,SetTextColor=noop}
end
local function materialize(raw,identifier,id)
    local name=text(field(raw,"labelText"))
    local value=text(field(raw,"valueText"))
    if value then
        return name,value,text(field(raw,"tooltip2"),1400),text(field(raw,"tooltip3"),1200),number(field(raw,"numericValue"))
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
    return (name:gsub("%s*:%s*$","")),value,text(sink.tooltip2,1400),text(sink.tooltip3,1200),number(sink.numericValue)
end
-- Native UpdateStats has applied official class/form/rating visibility. Build
-- a display-only list from its rows and leave its ScrollBox data provider alone.
local function readNative(pane)
    local rows=field(pane,"elementData")
    if type(rows)~="table" or #rows==0 or #rows>MAX_STATS then return end
    local groups,index,activeGroup,found={},{},nil,0
    local genericHit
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
            local label,value,detail,more,nativeNumber=materialize(raw,identifier,id)
            if not label or value==nil then return end -- exact stock fallback on unhandled fields
            local threshold=explicitHit[identifier]
            if identifier=="HITCHANCE" then
                if genericHit==nil then genericHit=genericHitTarget() or false end
                threshold=genericHit
            end
            local reached=hitCaption(value,threshold,nativeNumber)
            activeGroup=activeGroup or group(text(_G.STAT_CATEGORY_GENERAL) or "General")
            local row={key=key,label=label,value=value,hitReached=reached,
                hitHelp=identifier=="HITCHANCE" or explicitHit[identifier]~=nil,detail=detail,more=more,available=true}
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
    for _,p in pairs(UI.panels or {}) do
        for _,f in ipairs(p.cards) do
            hideTip(f);hideTip(f.check)
            f.data=nil;f:Hide()
        end
        if p.collapse then hideTip(p.collapse) end
        if p.dropCue then p.dropCue:Hide() end
        p.view,p.layout,p.categoryAnchor=nil,nil,nil
        p:Hide()
    end
    if UI.gear then UI.gear:Hide();hideTip(UI.gear) end
    if UI.returnTo then UI.returnTo:Hide();hideTip(UI.returnTo) end
    UI.groups,UI.index,UI.live,UI.raw,UI.drag,UI.dropActive=nil,nil,nil,nil,nil,nil
    UI.flowPlan,UI.autoPlacement=nil,nil
end

local refresh, repaint, resetScroll
local function invalidate()
    for _,p in pairs(UI.panels or {}) do p.layout=nil end
    UI.flowPlan=nil
end
local function settings()
    return UI.owner and field(UI.owner,"characterStatsHidden") or nil
end
local function projectionBounds(f,character)
    if not visible(f) then return end
    local es,cs=number(call(f.GetEffectiveScale,f)),number(call(character.GetEffectiveScale,character))
    local l,r=number(call(f.GetLeft,f)),number(call(f.GetRight,f))
    local b,t=number(call(f.GetBottom,f)),number(call(f.GetTop,f))
    if not (es and cs and es>0 and cs>0 and l and r and b and t and r>l and t>b) then return end
    local ratio=es/cs
    return {l=l*ratio,r=r*ratio,b=b*ratio,t=t*ratio}
end
local function intersects(a,b)
    return a.l<b.r and a.r>b.l and a.b<b.t and a.t>b.b
end
local function gearSpot(character)
    local frame=projectionBounds(character,character)
    if not frame then return end
    local top,others,seen={},{},{}
    local pet
    local function candidate(f,explicitPet,isTab)
        if not f or seen[f] then return end
        local a=projectionBounds(f,character)
        if not a then return end
        seen[f]=true;others[#others+1]=a
        if not (isTab and a.l>=frame.l and a.r<=frame.r and frame.t-a.t<=110 and a.b<frame.t) then return end
        local name=text(call(f.GetText,f)) or text(f.tooltipText)
        local isPet=explicitPet or type(name)=="string" and (name==_G.PET or name==_G.CHARACTER_FRAME_TAB_PET or name==_G.CHARACTER_TAB_PET)
        top[#top+1]={f=f,a=a}
        if isPet then pet=top[#top] end
    end
    local modes=character.ModeTabs
    local sidebar=_G.PaperDollSidebarTabs
    local tabStrip=character.TabSystem
    -- Strict stock references first; direct Pet-equipped clients and the
    -- compact top tabs can differ. Never identify Pet by a guessed index.
    candidate(character.PetTab,true,true)
    candidate(modes and modes.PetTab,true,true)
    candidate(tabStrip and tabStrip.PetTab,true,true)
    candidate(_G.CharacterFramePetTab,true,true)
    candidate(_G.CharacterFrameTabPet,true,true)
    candidate(_G.PaperDollSidebarPetTab,true,true)
    for _,list in ipairs({modes and modes.Tabs or {},sidebar and sidebar.Tabs or {},tabStrip and tabStrip.Tabs or {}}) do
        for i=1,min(#list,12) do candidate(list[i],false,true) end
    end
    for i=1,7 do
        candidate(_G["CharacterFrameTab"..i],false,true)
        candidate(_G["PaperDollSidebarTab"..i],false,true)
    end
    candidate(character.CloseButton or _G.CharacterFrameCloseButton,false,false)
    candidate(character.RightPaneToggleButton or _G.CharacterFrameRightPaneToggleButton,false,false)
    table.sort(top,function(a,b) return a.a.r>b.a.r end)
    local function reserve(l,y,desired)
        for size=desired,16,-1 do
            local test={l=l,r=l+size,b=y-size*.5,t=y+size*.5}
            local free=test.r<=frame.r-2 and test.l>=frame.l+2 and test.t<=frame.t and test.b>=frame.b
            if free then
                for _,used in ipairs(others) do if intersects(test,used) then free=false;break end end
            end
            if free then return size end
        end
    end
    local function nextTo(tab)
        local centerY=(tab.a.t+tab.a.b)*.5
        local size=reserve(tab.a.r+4,centerY,22)
        if size then return tab.f,"LEFT","RIGHT",4,0,size end
    end
    if pet then
        local anchor,point,relative,x,y,size=nextTo(pet)
        if anchor then return anchor,point,relative,x,y,size end
    end
    for _,tab in ipairs(top) do
        if tab~=pet then
            local anchor,point,relative,x,y,size=nextTo(tab)
            if anchor then return anchor,point,relative,x,y,size end
        end
    end
    -- Old side-tab layout and no-Pet use the native top strip's free
    -- corner, never the Stats viewport. If it is obstructed, try one slot
    -- further left on the same row; hide rather than cover a native button.
    local y=top[1] and ((top[1].a.t+top[1].a.b)*.5) or frame.t-39
    for _,offset in ipairs({48,71,94}) do
        local l=frame.r-offset
        local size=reserve(l,y,20)
        if size then return character,"LEFT","TOPLEFT",l-frame.l,y-frame.t,size end
    end
end
local function showGear()
    local gear,character=UI.gear,UI.character
    if not gear or not character then return end
    local root,point,relative,x,y,size=gearSpot(character)
    if not root then gear:Hide();return end
    gear:ClearAllPoints();gear:SetPoint(point,root,relative,x,y);gear:SetSize(size,size)
    paintGear(gear,size,UI.edit);gear:Show()
end
local function toggleHidden(key)
    if not canOverlay() or not UI.edit or UI.stockMode or not UI.panel:IsVisible() or not UI.index or not UI.index[key] then return end
    local p,g=owner()
    if not p or p~=UI.owner or g~=UI.guid then refresh();return end
    local prefs=settings()
    if type(prefs)~="table" then prefs={};p.characterStatsHidden=prefs end
    if prefs[key]==true then prefs[key]=nil else prefs[key]=true end
    invalidate();repaint()
end
local function toggleCategory(pane,row)
    if not row or not row.categoryKey or not canOverlay() or UI.edit or UI.stockMode or not visible(UI.panel) then return end
    local p,g=owner()
    if not p or p~=UI.owner or g~=UI.guid then refresh();return end
    local prefs=field(p,"characterStatsCollapsed")
    if type(prefs)~="table" then prefs={};p.characterStatsCollapsed=prefs end
    if prefs[row.categoryKey] then prefs[row.categoryKey]=nil else prefs[row.categoryKey]=true end
    pane.categoryAnchor={key=row.categoryKey,delta=(pane.offset or 0)-row.y}
    invalidate();repaint()
end
local function scrollBy(p,delta)
    if not (visible(p) and p.view) then return end
    local nextOffset=max(0,min(p.limit or 0,(p.offset or 0)+delta))
    if nextOffset~=p.offset then p.offset=nextOffset;repaint() end
end

local function readPlacement()
    local raw=field(UI.owner,"characterStatsPlacement")
    local seen,ordered={},{side={},below={}}
    -- Preserve unseen form/spec categories so switching forms cannot discard
    -- saved positions. No executable/user coordinates enter the frame layout.
    for _,area in ipairs(sides) do
        local saved=field(raw,area)
        if type(saved)=="table" then
            for i=1,min(#saved,MAX_STATS) do
                local key=text(field(saved,i),200)
                if key and key~="unavailable" and not seen[key] then
                    seen[key]=area;ordered[area][#ordered[area]+1]=key
                end
            end
        end
    end
    local native={}
    -- Once the player has moved a group, do not automatically reshuffle
    -- their choices. Newly encountered groups start in the primary panel.
    local manual=#ordered.side+#ordered.below>0
    for _,g in ipairs(UI.groups or {}) do
        native[g.key]=g
        if g.key~="unavailable" and not seen[g.key] then
            local area=not manual and UI.autoPlacement and UI.autoPlacement[g.key] or "side"
            seen[g.key]=area;ordered[area][#ordered[area]+1]=g.key
        end
    end
    return ordered,native
end
local function sectionLists(dropActive)
    local order,native=readPlacement()
    local side,below={},{}
    for _,area in ipairs(sides) do
        local dest=dropActive and area=="below" and below or side
        for _,key in ipairs(order[area]) do if native[key] then dest[#dest+1]=native[key] end end
    end
    if native.unavailable then side[#side+1]=native.unavailable end
    return side,below
end
local function allowedMove(key)
    if not (UI.edit and UI.dropActive and not UI.stockMode and key and key~="unavailable" and canOverlay()) then return end
    local o,g=owner()
    if o==UI.owner and g==UI.guid then return o,g end
end
local function moveCategory(key,area,target,after)
    local o=allowedMove(key)
    if not (o and (area=="side" or area=="below") and target~=key) then return end
    local order,native=readPlacement()
    if not native[key] or target and not native[target] then return end
    for _,which in ipairs(sides) do
        for i=#order[which],1,-1 do
            if order[which][i]==key then table.remove(order[which],i) end
        end
    end
    local destination=order[area]
    local at=#destination+1
    if target then for i,id in ipairs(destination) do if id==target then at=i+(after and 1 or 0);break end end end
    table.insert(destination,at,key)
    o.characterStatsPlacement=order
    invalidate();repaint()
end
local function hoverAt(f)
    local scale=number(call(f.GetEffectiveScale,f))
    local left,right=number(call(f.GetLeft,f)),number(call(f.GetRight,f))
    local top,bottom=number(call(f.GetTop,f)),number(call(f.GetBottom,f))
    local x,y=call(GetCursorPosition)
    if not (scale and scale>0 and left and right and top and bottom and number(x) and number(y)) then return end
    local px,py=x/scale,y/scale
    if px>=left and px<=right and py>=bottom and py<=top then return true,py<(bottom+top)*.5 end
end
local function finishMove()
    local drag=UI.drag;UI.drag=nil
    for _,p in pairs(UI.panels or {}) do if p.dropCue then p.dropCue:Hide() end end
    if not drag then return end
    local o,g=allowedMove(drag.key)
    if not o or drag.owner~=o or drag.guid~=g then return end
    for _,area in ipairs(sides) do
        local p=UI.panels and UI.panels[area]
        if visible(p) and hoverAt(p) then
            local target,after
            if hoverAt(p.viewport) then
                for _,f in ipairs(p.cards) do
                    local hit,bottom=hoverAt(f)
                    if hit and visible(f) and f.data then
                        target=f.data.categoryKey or f.data.section
                        if target=="unavailable" then target=nil end
                        after=not f.data.category or bottom
                        break
                    end
                end
            end
            moveCategory(drag.key,area,target,after)
            return
        end
    end
end

local function makeCard(p,pane)
    local b=CreateFrame("Button",nil,p)
    b:EnableMouseWheel(true)
    b:SetScript("OnMouseWheel",function(_,d)
        if number(d) then scrollBy(pane,d>0 and -(pane.wheelStep or 28) or (pane.wheelStep or 28)) end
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
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart",function(self)
        local key=self.data and self.data.categoryKey
        local o,g=allowedMove(key)
        if not o then return end
        hideTip(self)
        UI.drag={key=key,owner=o,guid=g}
        self.nqtDragging=true
        for _,root in pairs(UI.panels) do if visible(root) and root.dropCue then root.dropCue:Show() end end
    end)
    b:SetScript("OnDragStop",function(self)
        finishMove()
        if C_Timer and type(C_Timer.After)=="function" then
            C_Timer.After(0,function() self.nqtDragging=nil end)
        else self.nqtDragging=nil end
    end)
    b:SetScript("OnClick",function(self)
        if self.nqtDragging then return end
        local r=self.data
        if not r then return end
        if r.key then toggleHidden(r.key)
        elseif r.category then
            if UI.edit then moveCategory(r.categoryKey,pane.area=="side" and "below" or "side")
            else toggleCategory(pane,r) end
        end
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
        if data and data.category and allowedMove(data.categoryKey) then
            fill(b.bg,active)
            tip(frame,data.category,"Drag the heading to reorder or move this section.",
                pane.area=="side" and "Click to move below." or "Click to move to the side.")
            return
        end
        if not data or not data.key then return end
        fill(b.bg,active)
        local detail=data.detail or (data.available and "Current value from the game." or "This stat does not currently appear in the game's character panel.")
        tip(frame,data.label..(data.value and "  "..data.value or ""),detail,data.more,data.hitHelp)
    end
    local function leave(frame) hideTip(frame);if b.color then fill(b.bg,b.color) end end
    b:SetScript("OnEnter",hover);b:SetScript("OnLeave",leave)
    check:SetScript("OnEnter",hover);check:SetScript("OnLeave",leave)
    return b
end

resetScroll=function()
    for _,p in pairs(UI.panels or {}) do p.offset=0;p.normalOffset=nil;p.categoryAnchor=nil end
end
local function nativeArt(dst,src,fallback)
    local atlas=src and call(src.GetAtlas,src)
    if type(atlas)~="string" or atlas=="" then atlas=nil end
    if atlas then dst:SetAtlas(atlas,false);return true end
    local file=src and call(src.GetTexture,src)
    if type(file)=="number" or type(file)=="string" and file~="" then
        dst:SetTexture(file)
        if type(src.GetTexCoord)=="function" then
            local v={pcall(src.GetTexCoord,src)}
            local n=#v
            if v[1] and (n==5 or n==9) then
                for i=2,n do if not number(v[i]) then return true end end
                dst:SetTexCoord(unpack(v,2,n))
            end
        end
        return true
    end
    if call(C_Texture and C_Texture.GetAtlasInfo,fallback) then dst:SetAtlas(fallback,false);return true end
    return false
end
local function trimSize(src,method,fallback,low,high)
    local v=src and number(call(src[method],src))
    if v and v>=low and v<=high then return v end
    return fallback
end
local function attachLowerArt(p)
    local outer=UI.character.NineSlice
    -- Native PortraitFrame border defaults to level 500, so an overlay at
    -- parent+12 never actually obscured the old horizontal bottom rule.
    local parentLevel=number(call(UI.character.GetFrameLevel,UI.character)) or 0
    local outerLevel=outer and number(call(outer.GetFrameLevel,outer))
    p:SetFrameLevel(max(parentLevel+500,outerLevel or 0)+3)
    local stockAtlas="UI-Character-Info-Stat-BG"
    if call(C_Texture and C_Texture.GetAtlasInfo,stockAtlas) and type(p.bg.SetAtlas)=="function" then
        p.bg:SetAtlas(stockAtlas,false)
        p.bg:SetVertexColor(.90,.86,.79,1)
    end
    local b=outer and (outer.BottomEdge or outer.Bottom)
    local l=outer and (outer.BottomLeftCorner or outer.BottomLeft)
    local r=outer and (outer.BottomRightCorner or outer.BottomRight)
    local le=outer and (outer.LeftEdge or outer.Left)
    local re=outer and (outer.RightEdge or outer.Right)
    local lw=trimSize(l,"GetWidth",14,4,25)
    local rw=trimSize(r,"GetWidth",11,4,25)
    local lh=trimSize(l,"GetHeight",14,4,23)
    local rh=trimSize(r,"GetHeight",11,4,23)
    local bh=trimSize(b,"GetHeight",9,2,18)
    local oldRule=b and number(call(b.GetTop,b))
    local bottomY=number(call(UI.character.GetBottom,UI.character))
    local borderScale=b and number(call(b.GetEffectiveScale,b))
    local panelScale=number(call(UI.character.GetEffectiveScale,UI.character))
    local actual=oldRule and bottomY and borderScale and panelScale and panelScale>0
        and oldRule*borderScale/panelScale-bottomY+1 or 0
    local seamHeight=min(18,max(10,bh+1,min(lh,rh)+1,actual))
    -- Mask only the art within the lower rim and only while unfolded;
    -- never Hide, move or change the alpha of a Blizzard-owned region.
    p.join=rect(p,"BACKGROUND",{.107,.100,.085,1})
    p.join:SetPoint("TOPLEFT",p,"TOPLEFT",0,seamHeight)
    p.join:SetPoint("TOPRIGHT",p,"TOPRIGHT",0,seamHeight)
    p.join:SetHeight(seamHeight+1)
    local edgeColor={.56,.42,.242,1}
    local bottom=rect(p,"BORDER",edgeColor)
    nativeArt(bottom,b,"_UI-Frame-Bot")
    bottom:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",lw-1,0)
    bottom:SetPoint("BOTTOMRIGHT",p,"BOTTOMRIGHT",1-rw,0)
    bottom:SetHeight(bh)
    local left=rect(p,"ARTWORK",edgeColor)
    nativeArt(left,l,"UI-Frame-BotCornerLeft")
    left:SetSize(lw,lh);left:SetPoint("BOTTOMLEFT")
    local right=rect(p,"ARTWORK",edgeColor)
    nativeArt(right,r,"UI-Frame-BotCornerRight")
    right:SetSize(rw,rh);right:SetPoint("BOTTOMRIGHT")
    local leftRail=rect(p,"BORDER",edgeColor)
    local rightRail=rect(p,"BORDER",edgeColor)
    local leftArt=nativeArt(leftRail,le,"!UI-Frame-LeftTile")
    local rightArt=nativeArt(rightRail,re,"!UI-Frame-RightTile")
    leftRail:SetWidth(trimSize(le,"GetWidth",leftArt and 5 or 2,2,15))
    rightRail:SetWidth(trimSize(re,"GetWidth",rightArt and 5 or 2,2,15))
    leftRail:SetPoint("TOPLEFT",p,"TOPLEFT",0,seamHeight)
    leftRail:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",0,lh-1)
    rightRail:SetPoint("TOPRIGHT",p,"TOPRIGHT",0,seamHeight)
    rightRail:SetPoint("BOTTOMRIGHT",p,"BOTTOMRIGHT",0,rh-1)
    p.lowerTrim={bottom,left,right,leftRail,rightRail}
end
local function create(pane,area)
    local below=area=="below"
    local p=CreateFrame("Frame",below and "NQTCharacterStatsDropPanel" or "NQTCharacterStatsPanel",pane)
    p.area,p.offset=area,0
    p:Hide()
    p:SetFrameLevel(pane:GetFrameLevel()+12)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    p.bg=rect(p,"BACKGROUND",black);p.bg:SetAllPoints()
    if below then
        attachLowerArt(p)
        p.title=font(p,"GameFontHighlightSmall",soft)
        p.collapse=button(p,"Fold",function()
            if not (canOverlay() and visible(p) and not UI.edit) then return end
            local o,g=owner()
            if o and o==UI.owner and g==UI.guid then
                o.characterStatsDropCollapsed=field(o,"characterStatsDropCollapsed")~=true or nil
                invalidate();repaint()
            end
        end)
    end
    p.cards={}
    local viewport=CreateFrame("Frame",nil,p)
    viewport:SetClipsChildren(true);viewport:EnableMouseWheel(true)
    viewport:SetScript("OnMouseWheel",function(_,d)
        if number(d) then scrollBy(p,d>0 and -(p.wheelStep or 28) or (p.wheelStep or 28)) end
    end)
    p.viewport=viewport
    p.columnDivider=rect(viewport,"BACKGROUND",outline);p.columnDivider:Hide()
    p.measure={label=font(p),value=font(p,"GameFontNormalSmall"),heading=font(p,"GameFontNormalSmall")}
    for _,f in pairs(p.measure) do f:Hide() end
    if not below then
        p.accent=rect(p,"ARTWORK",bronze);p.accent:SetPoint("TOPLEFT");p.accent:SetPoint("TOPRIGHT");p.accent:SetHeight(1)
    end
    p.dropCue=rect(p,"OVERLAY",teal)
    p.dropCue:SetPoint("TOPLEFT",p,"TOPLEFT",3,-1);p.dropCue:SetPoint("TOPRIGHT",p,"TOPRIGHT",-3,-1)
    p.dropCue:SetHeight(2);p.dropCue:Hide()
    p.empty=font(p,"GameFontHighlight",light)
    if not below and not UI.gear then
        UI.gear=makeGear(UI.character,function(self)
            if not canOverlay() or not visible(self) then return end
            hideTip(self)
            if UI.stockMode then
                UI.stockMode=false;UI.edit=true;resetScroll();refresh();return
            end
            -- Leave the normal scroll position and collapse preferences alone.
            for _,root in pairs(UI.panels) do
                if not UI.edit then root.normalOffset=root.offset;root.offset=0
                else root.offset=root.normalOffset or 0;root.normalOffset=nil end
            end
            UI.drag=nil
            UI.edit=not UI.edit;invalidate();repaint()
        end)
        UI.gear:SetFrameLevel(UI.character:GetFrameLevel()+520)
        UI.gear:Hide()
        p.gear=UI.gear -- one real control, anchored in the native top tab strip
    end
    if not below then
        p.normal=button(p,"Blizzard",function()
            if not canOverlay() or not visible(p) then return end
            UI.stockMode=true;UI.edit=false;resetScroll();refresh()
        end)
        p.restore=button(p,"Reset",function()
            if not (canOverlay() and visible(p) and UI.edit) then return end
            local o,g=owner()
            if o and o==UI.owner and g==UI.guid then
                o.characterStatsHidden=nil;invalidate();resetScroll();repaint()
            end
        end)
    end
    p:SetScript("OnMouseWheel",function(_,d)
        if number(d) then scrollBy(p,d>0 and -(p.wheelStep or 28) or (p.wheelStep or 28)) end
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
        local off=max(0,min(p.limit or 0,(p.limit or 0)-floor(v+.5)))
        if off~=p.offset then p.offset=off;repaint() end
    end)
    p.slider=slider
    UI.panels=UI.panels or {}
    UI.panels[area]=p
    if below then return p end
    UI.panel=p
    local returnTo=button(pane,"NQT stats",function()
        if not canOverlay() then return end
        UI.stockMode=false;resetScroll();refresh()
    end,true)
    returnTo:SetPoint("BOTTOMLEFT",pane,"BOTTOMLEFT",8,3);returnTo:SetSize(82,21)
    returnTo:SetFrameLevel(pane:GetFrameLevel()+13)
    returnTo:Hide()
    UI.returnTo=returnTo
    return p
end

local function layout(p,w,h,scale,density,groups,measureOnly)
    local editing=not measureOnly and UI.edit
    local gap=floor(4*density+.5)
    local pad=max(6,floor(9*density+.5))
    local inner=w-2*pad
    for _,f in ipairs({p.empty,p.measure.label,p.measure.value,p.measure.heading}) do resizeFont(f,scale) end
    if p.normal then resizeFont(p.normal.text,scale);resizeFont(p.restore.text,scale) end
    local gearSize=max(16,floor(18*math.sqrt(scale*density)+.5))
    local headHeight=gearSize+gap
    local controlsH=p.normal and lineHeight(p.normal.text)+gap*2 or 12
    local bodyY=p.area=="below" and headHeight+gap or gap
    local footY=h-controlsH
    local bodyH=max(1,footY-bodyY-gap)
    local scrollW=11
    if not measureOnly then
        if p.area=="below" then
            resizeFont(p.title,scale);resizeFont(p.collapse.text,scale)
            p.collapse:SetShown(not editing)
            p.collapse.text:SetText(p.collapsed and "▾ Stats" or "▴")
            local cw=p.collapse:IsShown() and min(100,max(24,width(p.collapse.text)+12)) or 0
            local x=w-pad-cw
            if cw>0 then place(p.collapse,p,x,max(3,gap),cw,min(h-8,gearSize)) end
            p.title:SetShown(editing)
            if editing then
                labelAt(p.title,p,pad,2,max(1,x-pad-gap),min(h-4,gearSize+2))
                fitText(p.title,"Drag section headings to arrange stats","Drag sections",max(1,x-pad-gap))
            end
            p.join:SetShown(not p.collapsed)
            for _,art in ipairs(p.lowerTrim) do art:SetShown(not p.collapsed) end
        end
        p.viewport:SetShown(not p.collapsed)
        place(p.viewport,p,pad,bodyY,inner,bodyH)
        place(p.slider,p,w-pad-scrollW,bodyY,scrollW,bodyH)
        if p.normal then
            p.restore:SetShown(editing and not p.collapsed);p.normal:SetShown(not editing and not p.collapsed)
            local side=editing and p.restore or p.normal
            local sideW=fitText(side.text,editing and "Reset" or "Blizzard",editing and nil or "Stock",inner*.50)+2*gap+8
            place(side,p,w-pad-sideW,footY+gap-1,sideW,controlsH-gap)
        end
    end

    local prefs,collapsed=settings(),field(UI.owner,"characterStatsCollapsed")
    local list={}
    for _,g in ipairs(groups) do
        local began=false
        local folded=not editing and field(collapsed,g.key)==true
        for _,r in ipairs(g.rows) do
            local off=field(prefs,r.key)==true
            if editing or r.available and not off then
                if not began then list[#list+1]={category=g.name,categoryKey=g.key,collapsed=folded};began=true end
                if not folded then
                    list[#list+1]={key=r.key,section=g.key,label=r.label,value=r.value,hitReached=r.hitReached,hitHelp=r.hitHelp,
                        detail=r.detail,more=r.more,available=r.available,off=off}
                end
            end
        end
    end
    if not measureOnly then p.empty:SetShown(#list==0) end
    if not measureOnly and #list==0 then
        local emptyText=editing and UI.dropActive and "Drag a section here" or "No active stats selected"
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
                r.headX=editing and nameL or nameL+15
                r.headH=wrappedHeight(meter.heading,r.category,wide-r.headX-nameL)
                r.h=r.headH+2*rowPad
            else
                local labelX=nameL+(editing and checkSize+gap or 0)
                local free=wide-labelX-nameL
                local val=r.hitReached or r.value or "—"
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
                if editing then r.h=max(r.h,checkSize+2*rowPad) end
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
    local total,rowWidth
    if measureOnly then total,rowWidth=measure(0)
    else
        total,rowWidth=measure(scrollW+gap)
        if total<=bodyH then total,rowWidth=measure(0) end
        p.columnDivider:SetShown(p.wide)
        if p.wide then place(p.columnDivider,p.viewport,rowWidth+floor(colGap*.5),0,1,bodyH) end
    end
    local l={w=w,h=h,font=scale,density=density,rows=list,total=total,bodyH=bodyH,cardW=rowWidth,checks=checkSize,
        columnSpan=rowWidth+colGap}
    if not measureOnly then p.layout=l end
    return l
end

local function measurePrimary(p,w,h,scale,density)
    local saved=field(UI.owner,"characterStatsPlacement")
    local side,below=field(saved,"side"),field(saved,"below")
    if type(side)=="table" and #side>0 or type(below)=="table" and #below>0 then
        UI.autoPlacement=nil
        return
    end
    if UI.edit and UI.autoPlacement then return end -- do not move a drag target on entry to Edit
    local entry=UI.flowPlan
    if entry and entry.w==w and entry.h==h and entry.scale==scale and entry.density==density then
        UI.autoPlacement=entry.by
        return
    end
    local l=layout(p,w,h,scale,density,UI.groups,true)
    local endings={}
    for _,r in ipairs(l.rows) do endings[r.categoryKey or r.section]=r.y+r.h end
    local areas,overflow,count={},false,0
    for _,g in ipairs(UI.groups) do
        local y=endings[g.key]
        if y then
            if count>0 and (overflow or y>l.bodyH) then overflow=true;areas[g.key]="below"
            else areas[g.key]="side";count=count+1 end
        end
    end
    UI.autoPlacement=areas
    UI.flowPlan={w=w,h=h,scale=scale,density=density,by=areas}
end

local function renderPanel(p,groups,scale,density)
    local w,h=p.anchorW,p.anchorH
    local l=p.layout
    if not l or l.w~=w or l.h~=h or l.font~=scale or l.density~=density then l=layout(p,w,h,scale,density,groups) end
    local list=p.collapsed and {} or l.rows
    p.view,p.limit=list,p.collapsed and 0 or max(0,l.total-l.bodyH)
    if p.categoryAnchor then
        for _,r in ipairs(list) do
            if r.categoryKey==p.categoryAnchor.key then p.offset=r.y+p.categoryAnchor.delta;break end
        end
        p.categoryAnchor=nil
    end
    if not p.collapsed then p.offset=max(0,min(p.limit,p.offset or 0)) end
    p.wheelStep=max(12,min(floor(l.bodyH*.65),floor(l.checks*1.7)))
    UI.settingScroll=true
    p.slider:SetMinMaxValues(0,max(1,p.limit));p.slider:SetValue(p.limit-(p.collapsed and 0 or p.offset))
    p.slider:SetShown(p.limit>0)
    UI.settingScroll=nil
    local used=0
    for _,r in ipairs(list) do
        if r.y+r.h>p.offset and r.y<p.offset+l.bodyH then
            used=used+1
            local f=p.cards[used]
            if not f then f=makeCard(p.viewport,p);p.cards[used]=f end
            if f.data and f.data~=r then hideTip(f);hideTip(f.check) end
            resizeFont(f.heading,scale);resizeFont(f.label,scale);resizeFont(f.value,scale)
            place(f,p.viewport,(r.col-1)*l.columnSpan,r.y-p.offset,l.cardW,r.h)
            f.data=r
            f:Show()
            f.heading:SetShown(r.category~=nil)
            f.label:SetShown(r.key~=nil);f.value:SetShown(r.key~=nil);f.mark:SetShown(r.category~=nil)
            f.check:SetShown(UI.edit and r.key~=nil)
            f:EnableMouse(r.key~=nil or r.category~=nil and (not UI.edit or UI.dropActive and r.categoryKey~="unavailable"))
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
                f.value:SetTextColor(unpack((r.off or not r.available) and muted or r.hitReached and hitGreen or bronze))
            end
            fill(f.bg,f.color)
        end
    end
    for i=used+1,#p.cards do
        local f=p.cards[i];f.data=nil;f:Hide();hideTip(f);hideTip(f.check)
    end
end
repaint=function()
    local p=UI.panel
    if not (p and UI.groups) then return end
    local sideW,sideH=panelBounds(p)
    if not (sideW and sideH and sideW>=158 and sideH>=177) then release();return end
    local lower=UI.panels.below
    local w,h,wide,collapsed=panelBounds(lower or {area="below"})
    local scale=settingScale("characterStatsTextScale",100,160)
    local density=settingScale("characterStatsLayoutScale",85,150)
    setPanelBounds(p,sideW,sideH,false,false)
    local oldLayout=UI.autoPlacement
    if w then measurePrimary(p,sideW,sideH,scale,density) end
    local groups,added=sectionLists(w~=nil)
    local hasLower
    local prefs=settings()
    for _,g in ipairs(added) do
        for _,r in ipairs(g.rows) do if r.available and field(prefs,r.key)~=true then hasLower=true;break end end
        if hasLower then break end
    end
    local dropActive=w~=nil and (UI.edit or hasLower==true)
    if UI.dropActive~=dropActive or UI.autoPlacement~=oldLayout then
        UI.dropActive=dropActive
        -- Keep the measured planner memo; only the two viewport snapshots
        -- must be rebuilt as the actual list of rows or its split changes.
        for _,panel in pairs(UI.panels) do panel.layout=nil end
        if not dropActive then UI.drag=nil;if p.dropCue then p.dropCue:Hide() end end
    end
    if dropActive and not lower then lower=create(UI.character,"below") end
    p:Show();showGear()
    renderPanel(p,groups,scale,density)
    if lower then
        if dropActive and setPanelBounds(lower,w,h,wide,collapsed) then
            lower:Show();renderPanel(lower,added,scale,density)
        else
            lower:Hide();if lower.dropCue then lower.dropCue:Hide() end
        end
    end
end

refresh=function(nativeUpdated)
    if UI.refreshing then return end
    local o,g=owner()
    if not (canOverlay() and o) then release();return end
    if UI.owner~=o or UI.guid~=g then
        UI.owner,UI.guid=o,g
        UI.stockMode,UI.edit=false,false;resetScroll();release()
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
        showGear()
        return
    end
    local raw=field(UI.stock,"elementData")
    -- Sliders only reflow the existing snapshot. The real stock update
    -- callback can repeat with the same table, so it forces a fresh read.
    if not nativeUpdated and UI.groups and raw==UI.raw then repaint();return end
    UI.refreshing=true
    local groups,index,live=readNative(UI.stock)
    if groups then
        if not UI.panel then create(UI.stock,"side") end
        UI.groups,UI.index,UI.live,UI.raw=groups,index,live,raw
        invalidate()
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
    UI.stock,UI.character=pane,character
    pane:HookScript("OnShow",function() if isEnabled() then refresh() end end)
    pane:HookScript("OnHide",function() if isEnabled() then release() end end)
    local function shifted()
        if canOverlay() and UI.panel then
            if UI.stockMode then showGear()
            elseif UI.groups then UI.panel:Show();repaint()
            else refresh() end
        end
    end
    pane:HookScript("OnSizeChanged",shifted)
    character:HookScript("OnSizeChanged",shifted)
    if type(_G.UpdateUIPanelPositions)=="function" then
        pcall(hooksecurefunc,"UpdateUIPanelPositions",shifted)
    end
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
    eventFrame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    eventFrame:RegisterEvent("UI_SCALE_CHANGED")
    if attach() then eventFrame:UnregisterEvent("ADDON_LOADED")
    else eventFrame:RegisterEvent("ADDON_LOADED") end
    refresh()
end
