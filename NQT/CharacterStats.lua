-- NQT Character stats. Read the live WoW Forever paper-doll projection;
-- never replace, hide, reparent, or write to a Blizzard frame or set.
local _, AT = ...
local UI = {}
local eventFrame
local MAX_STATS = 128
local min, max, floor, abs = math.min, math.max, math.floor, math.abs
local sides={"side","below"}
local equippedSkillSection="nqt:equipped-weapon-skill"
local attackSpeedKey="ATTACK_ATTACKSPEED"
local weaponSlots={16,17,18}
local function showEquippedSkills()
    return AT.db and AT.db.characterWeaponSkill==true
end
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
local extensionBody = {.103,.095,.079,1}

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
-- Only public API results that are ordinary finite numbers are eligible.
-- A secret return is discarded, not formatted, compared or cached.
local function numbers(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f=pcall(fn,...)
    if ok then return number(a),number(b),number(c),number(d),number(e),number(f) end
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
    return AT.db and AT.db.enabled~=false and AT.db.characterStatsEdit==true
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
local function combatState()
    if UI.combatEvent then return true end
    return call(InCombatLockdown)
end
local function hasVisibleOwner()
    local char,pane=stockPane()
    return pane==UI.stock and visible(char) and visible(_G.PaperDollFrame) and visible(pane)
        and call(pane.GetUnit,pane)=="player"
end
local function canShowChrome()
    local ch,paper=UI.character,_G.PaperDollFrame
    if not (isEnabled() and ch and UI.stock and ch==_G.CharacterFrame and visible(ch)
        and visible(paper) and call(ch.IsRightPaneCollapsed,ch)~=true
        and combatState()==false and call(InputUtil and InputUtil.IsGamepadUIEnabled)~=true) then return false end
    local sub=field(ch,"activeSubframe")
    if type(sub)=="string" and sub~="PaperDollFrame" then return false end
    local side=field(paper,"currentSideBar")
    -- The main model can remain shown on the Pet or other right pane.
    return not side or side==UI.stock
end
local function canOverlay()
    return canShowChrome() and hasVisibleOwner()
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
     local need=max(52,floor(45*max(settingScale("characterStatsLayoutScale",85,150),
        settingScale("characterStatsTextScale",100,160))+.5))
    if room<need then return end
    return width,room,width>=380,collapsed
end
-- Bounds belong only to NQT's own display panels. A returned false,
-- restricted result or silent native geometry refusal cannot establish
-- the cached layout. The next existing native refresh can retry.
local function panelWrite(fn,...)
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,...)
    return ok and plain(value) and value~=false
end
local function panelAllowed(p)
    if combatState()==false then return call(p.IsForbidden,p)==false end
    return call(p.IsProtected,p)==false and call(p.IsForbidden,p)==false
end
local function panelDimension(p,key,expected)
    local value=number(call(p[key],p))
    return value~=nil and abs(value-expected)<.01
end
local function panelAnchor(p,target,relative)
    if number(call(p.GetNumPoints,p))~=1 or type(p.GetPoint)~="function" then return false end
    local ok,point,host,anchor,x,y=pcall(p.GetPoint,p,1)
    return ok and plain(point) and plain(host) and plain(anchor) and plain(x) and plain(y)
        and point=="TOPLEFT" and host==target and anchor==relative and x==0 and y==0
end
local function setPanelBounds(p,w,h,wide,collapsed)
    if not (w and h and w>=158 and h>0) then return false end
    if p.area~="below" then
        -- Preserve the existing primary-pane path; this recovery concerns
        -- the separate, ordinary NQT extension and its physical bounds.
        if p.anchorW~=w or p.anchorH~=h or p.wide~=wide or p.collapsed~=collapsed then
            if combatState()~=false and (call(p.IsProtected,p)~=false or call(p.IsForbidden,p)==true) then return false end
            UI.settingBounds=true
            local ok=pcall(function()
                p:ClearAllPoints()
                p:SetPoint("TOPLEFT",UI.stock,"TOPLEFT",0,0)
                p:SetSize(w,h)
            end)
            UI.settingBounds=nil
            if not ok then return false end
            p.anchorW,p.anchorH,p.wide,p.collapsed=w,h,wide,collapsed
            p.layout=nil
        end
        return true
    end
    if not panelAllowed(p) then return false end
    local target,relative=UI.character,"BOTTOMLEFT"
    local expectedHeight=p.renderedHeight
    if not p.boundsReady or p.anchorW~=w or p.anchorH~=h or p.wide~=wide or p.collapsed~=collapsed
        or not panelAnchor(p,target,relative) or not panelDimension(p,"GetWidth",w)
        or not expectedHeight or not panelDimension(p,"GetHeight",expectedHeight) then
        p.boundsReady=false
        UI.settingBounds=true
        local ok=panelWrite(p.ClearAllPoints,p)
            and panelWrite(p.SetPoint,p,"TOPLEFT",target,relative,0,0)
            and panelAnchor(p,target,relative)
            and panelWrite(p.SetSize,p,w,h)
            and panelDimension(p,"GetWidth",w) and panelDimension(p,"GetHeight",h)
        UI.settingBounds=nil
        if not ok then return false end
        p.anchorW,p.anchorH,p.wide,p.collapsed=w,h,wide,collapsed
        p.renderedHeight=h
        p.boundsReady=true
        p.layout=nil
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
    WEAPON_SKILL={nil,"Weapon skill"},ATTACK_ATTACKSPEED={"ATTACK_SPEED","Attack Speed"},
}
local function fallbackLabel(key,id)
    local p=labels[key]
    if key=="POWER" then
        local _,token=call(UnitPowerType,"player")
        token=text(token,32)
        if token and token:match("^[A-Z][A-Z_]*$") then
            local localized=text(_G[token])
            if localized then return localized end
            local known={MANA="Mana",RAGE="Rage",ENERGY="Energy",FOCUS="Focus"}
            if known[token] then return known[token] end
        end
    end
    if key=="WEAPON_SKILL" and id then
        local skill=call(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID,id)
        local n=text(field(skill,"name"))
        if n then return n end
    end
    return p and (p[1] and text(_G[p[1]]) or p[2]) or (key:gsub("_"," "))
end

-- Forever 71619 UnitAttackSpeed returns the current intervals in seconds:
-- main hand, optional off hand and optional ranged. Use the first two only.
-- Stock PaperDollFrame uses IsDualWielding for actual off-hand attacks.
-- Do not turn an ordinary nil, secret or rejected read into a speed.
local function attackSpeedEquipment(dual)
    if type(dual)~="boolean" or type(GetInventoryItemID)~="function" then return end
    local parts={dual and "dual" or "single"}
    local fn=GetShapeshiftFormID
    if not plain(fn) then return end
    if type(fn)=="function" then
        local ok,form=pcall(fn)
        if not ok or not plain(form) then return end
        if form==nil then
            if number(call(GetShapeshiftForm))~=0 then return end
            parts[#parts+1]="id:none"
        elseif number(form) and form>=0 and form%1==0 then parts[#parts+1]="id:"..form
        else return end
    elseif fn==nil then
        -- A changing stance-bar position is not proof of an exact form.
        -- Without the ID accessor accept only ordinary unshifted slot zero.
        if number(call(GetShapeshiftForm))~=0 then return end
        parts[#parts+1]="slot:none"
    else return end
    for _,slot in ipairs({16,17}) do
        local ok,item=pcall(GetInventoryItemID,"player",slot)
        if not ok or not plain(item) or item~=nil and (not number(item) or item<=0 or item%1~=0) then return end
        parts[#parts+1]=item and tostring(item) or "empty"
    end
    return table.concat(parts,":")
end
local statContext
-- A mixed current/last-known pair uses a separately retained ordinary
-- numeric hand, never the restricted return or a parsed display string.
-- Reuse only the exact previously observed public reader/equipment epoch.
local function speedReceiptCurrent(r)
    return r.attackSpeedProof==true and r.speedGearEpoch==(UI.gearEpoch or 0)
        and r.speedFormEpoch==(UI.speedFormEpoch or 0)
        and plain(UnitAttackSpeed) and rawequal(r.speedProvider,UnitAttackSpeed)
        and plain(IsDualWielding) and rawequal(r.dualProvider,IsDualWielding)
        and plain(GetInventoryItemID) and rawequal(r.gearProvider,GetInventoryItemID)
        and plain(GetShapeshiftFormID) and rawequal(r.formProvider,GetShapeshiftFormID)
        and plain(GetShapeshiftForm) and rawequal(r.slotProvider,GetShapeshiftForm)
end
local function speedSeconds(v)
    return v and ("%.2f"):format(v) or "—"
end
local function mixedSpeedCurrent(row)
    if not (row.speedMixed or row.speedMixedPending) or not statContext or not speedReceiptCurrent(row)
        or call(IsDualWielding)~=true then return false end
    -- Defer the existing two weapon-slot reads for a partial candidate
    -- until it can actually paint. A later layout-only repaint validates
    -- only those two slots, not the entire equipped gear census.
    local context=attackSpeedEquipment(true)
    if not context or context~=row.speedExpectedContext then return false end
    local o,g=owner()
    local form=statContext()
    local currentOwner,currentGUID=owner()
    if o and o==row.speedOwner and g==row.speedGUID and form==row.speedForm
        and currentOwner==o and currentGUID==g and call(IsDualWielding)==true and speedReceiptCurrent(row) then
        row.attackSpeedContext=context
        return true
    end
end
local function applyMixedSpeed(row)
    local main,off,retained=row.speedCurrentMain,row.speedCurrentOff,row.speedRetained
    local m=main and speedSeconds(main) or speedSeconds(retained).."*"
    local h=off and speedSeconds(off) or speedSeconds(retained).."*"
    row.value=m.." / "..h.." s"
    row.detail=main and "Main hand is current. Off hand marked * is last known; not a live measurement."
        or "Off hand is current. Main hand marked * is last known; not a live measurement."
    row.stale=true;row.speedMixedPending=nil;row.speedMixed=true
end
-- A mixed receipt can become invalid after another native stat reader or
-- before a later layout-only repaint. Refresh only the ordinary speed
-- tuple, never another inventory census or a guessed/cached hand.
local function retireMixedSpeed(row)
    row.speedMixed,row.speedMixedPending,row.attackSpeedContext=nil,nil,nil
    local main,off
    if plain(UnitAttackSpeed) then main,off=numbers(UnitAttackSpeed,"player") end
    main=main and main>0 and main or nil
    off=off and off>0 and off or nil
    local dual=plain(IsDualWielding) and call(IsDualWielding)
    if dual~=true then off=nil end
    row.stale=nil;row.attackSpeedProof=nil;row.attackSpeedComplete=nil
    if main or off then
        row.value=speedSeconds(main)..(dual==true and (" / "..speedSeconds(off)) or "").." s"
        row.detail=dual==true and "Current main-hand / off-hand attack intervals in seconds."
            or "Current main-hand attack interval in seconds."
        if dual==true and (not main or not off) then row.detail=row.detail.." — means unavailable." end
    else
        row.value="—";row.detail="Attack speed is not currently readable.";row.stale=true
    end
end
local function attackSpeedRow(prior)
    local speedProvider,dualProvider,gearProvider=UnitAttackSpeed,IsDualWielding,GetInventoryItemID
    local formProvider,slotProvider=GetShapeshiftFormID,GetShapeshiftForm
    if not plain(speedProvider) or type(speedProvider)~="function" then return end
    local speedGearEpoch,speedFormEpoch=UI.gearEpoch or 0,UI.speedFormEpoch or 0
    local main,off=numbers(speedProvider,"player")
    main=main and main>0 and main or nil
    off=off and off>0 and off or nil
    local dual=call(dualProvider)
    if dual~=true then off=nil end
    local last=prior and prior[attackSpeedKey]
    local retained
    if last and dual==true and (main or off) and (not main or not off) then
        if main then retained=last.attackSpeedOff else retained=last.attackSpeedMain end
    end
    local pendingMixed=combatState()==true and number(retained) and retained>0 and last.attackSpeedContext
        and speedReceiptCurrent(last)
    local context
    if not pendingMixed then context=attackSpeedEquipment(dual) end
    local row={key=attackSpeedKey,label=fallbackLabel(attackSpeedKey),available=true,
        attackSpeedContext=context}
    if main or off then
        row.value=speedSeconds(main)..(dual==true and (" / "..speedSeconds(off)) or "").." s"
        row.detail=dual==true and "Current main-hand / off-hand attack intervals in seconds."
            or "Current main-hand attack interval in seconds."
        row.attackSpeedComplete=main~=nil and (dual==false or dual==true and off~=nil)
        if dual==true and (context or pendingMixed) and plain(dualProvider) and type(dualProvider)=="function"
            and plain(gearProvider) and type(gearProvider)=="function" and plain(formProvider) and plain(slotProvider) then
            row.attackSpeedProof=true
            row.speedGearEpoch,row.speedFormEpoch=speedGearEpoch,speedFormEpoch
            row.speedProvider,row.dualProvider,row.gearProvider=speedProvider,dualProvider,gearProvider
            row.formProvider,row.slotProvider=formProvider,slotProvider
            row.attackSpeedProof=speedReceiptCurrent(row)
            if row.attackSpeedProof and row.attackSpeedComplete then
                row.attackSpeedMain,row.attackSpeedOff=main,off
            end
        end
        if dual==true and (not main or not off) then
            row.detail=row.detail.." — means unavailable."
            if pendingMixed and speedReceiptCurrent(row) then
                row.speedOwner,row.speedGUID,row.speedForm=last.speedOwner,last.speedGUID,last.speedForm
                row.speedExpectedContext=last.attackSpeedContext
                row.speedCurrentMain,row.speedCurrentOff,row.speedRetained=main,off,retained
                row.speedMixedPending=true
            end
        end
    else
        local last=prior and prior[attackSpeedKey]
        if context and last and last.attackSpeedContext==context and text(last.value) then
            row.value=last.value.." *"
            row.detail="Last readable attack speed for the current form and weapons; not a live measurement."
        else
            row.value="—";row.detail="Attack speed is not currently readable."
        end
        row.stale=true
    end
    return row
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

-- Native Forever resistance rows (CharacterFrame.lua, 71619):
-- use the exact client atlas key and Enum.Damageclass, never a guessed ID.
local resistanceClasses={
    Arcane="DAMAGE_SCHOOL7",Fire="DAMAGE_SCHOOL3",Frost="DAMAGE_SCHOOL5",
    Nature="DAMAGE_SCHOOL4",Shadow="DAMAGE_SCHOOL6",
}
local primaryIndex={STRENGTH=1,AGILITY=2,STAMINA=3,INTELLECT=4,SPIRIT=5}
local resistancePrefix="atlas:UI-Character-Info-Resistance-"
-- Read the public numeric contracts directly; only use values whose complete
-- native definition is understood. Complex/unknown formats use the last
-- normal-state native snapshot. Do not call Blizzard formatters in combat.
local function directValue(identifier,key)
    local v,detail
    if primaryIndex[identifier] then
        local _,effective=numbers(UnitStat,"player",primaryIndex[identifier]);v=effective
    elseif identifier=="HEALTH" then v=numbers(UnitHealthMax,"player")
    elseif identifier=="POWER" then v=numbers(UnitPowerMax,"player")
    elseif identifier=="ALTERNATEMANA" then v=numbers(UnitPowerMax,"player",0)
    elseif identifier=="MOVESPEED" then
        local _,run,flight,swim=numbers(GetUnitSpeed,"player")
        local base=number(_G.BASE_MOVEMENT_SPEED)
        local flying,swimming=call(IsFlying),call(IsSwimming)
        if base and base>0 and type(flying)=="boolean" and type(swimming)=="boolean" then
            local speed
            if flying then speed=flight elseif swimming then speed=swim else speed=run end
            if speed and speed>=0 then return ("%.0f%%"):format(speed/base*100),speed/base*100 end
        end
    elseif identifier=="MAINHAND_DAMAGE" or identifier=="OFFHAND_DAMAGE" then
        local a,b,c,d=numbers(UnitDamage,"player")
        if identifier=="OFFHAND_DAMAGE" then a,b=c,d end
        if a and b and a>0 and b>=a then return floor(a).."-"..math.ceil(b) end
    elseif identifier=="RANGED_DAMAGE" then
        local _,a,b=numbers(UnitRangedDamage,"player")
        if a and b and a>0 and b>=a then return floor(a).."-"..math.ceil(b) end
    elseif identifier=="ARMOR" then local _,effective=numbers(UnitArmor,"player");v=effective
    elseif identifier=="DEFENSE" then
        local a,b=numbers(UnitDefenseSkill,"player");local lv=numbers(UnitLevel,"player")
        if a and b and lv and lv>=1 then
            v=max(0,a+b);return tostring(floor(v)).." / "..floor(lv*5),v
        end
    elseif identifier=="DODGE" then v=numbers(GetDodgeChance);detail="percent"
    elseif identifier=="PARRY" then v=numbers(GetParryChance);detail="percent"
    elseif identifier=="BLOCK" then v=numbers(GetBlockChance);detail="percent"
    elseif identifier=="CRITCHANCE" then
        local a,b,c=numbers(GetCritChance),numbers(GetRangedCritChance),numbers(GetSpellCritChance)
        if a and b and c then v=max(a,b,c);detail="percent" end
    elseif identifier=="HASTE" then
        local a,b,c=numbers(GetMeleeHaste),numbers(UnitSpellHaste,"player"),nil
        local ranged,ammo=numbers(GetRangedHaste)
        if a and b and ranged and ammo then v=max(a,b,ranged+ammo);detail="percent" end
    elseif identifier=="HITCHANCE" then
        local m=numbers(GetCombatRatingBonus,CR_HIT_MELEE)
        local r=numbers(GetCombatRatingBonus,CR_HIT_RANGED)
        local s=numbers(GetCombatRatingBonus,CR_HIT_SPELL)
        local a,b,c,d=numbers(GetHitModifier),numbers(GetOffhandHitModifier),numbers(GetRangedHitModifier),numbers(GetSpellHitModifier)
        if m and r and s and a and b and c and d then v=max(m+a,m+b,r+c,s+d);detail="percent" end
    elseif identifier=="ATTACK_AP" or identifier=="RANGED_ATTACK_AP" then
        -- The client can substitute spell power for AP. Use the simple
        -- public AP tuple only when that override is positively zero.
        if numbers(GetOverrideAPBySpellPower)==0 then
            local a,b,c=numbers(identifier=="ATTACK_AP" and UnitAttackPower or UnitRangedAttackPower,"player")
            if a and b and c then v=max(0,a+b+c) end
        end
    elseif key and key:sub(1,#resistancePrefix)==resistancePrefix then
        local school=key:sub(#resistancePrefix+1)
        local dm=resistanceClasses[school] and field(field(Enum,"Damageclass"),school)
        if number(dm) then local _,_,effective=numbers(UnitResistance,"player",dm);v=effective end
    end
    if not number(v) or v<0 then return end
    if detail=="percent" then return ("%.1f%%"):format(v),v end
    return text(call(BreakUpLargeNumbers,v)) or tostring(floor(v+.5)),v
end
-- Every formatter still receives fresh, independent label/value sinks.
-- The setter has no per-sink closure state.
local function setLayerText(self,v)
    if plain(v) then self.value=v else self.value=nil;self.restricted=true end
end
local function layerText()
    return {SetText=setLayerText,SetTextColor=noop}
end
local function materialize(raw,identifier,id,readOnlyCombat,key)
    local name=text(field(raw,"labelText"))
    if readOnlyCombat and not name then
        if identifier and labels[identifier] and identifier~="POWER" and identifier~="WEAPON_SKILL" then
            name=fallbackLabel(identifier,id)
        elseif key and key:sub(1,#resistancePrefix)==resistancePrefix then
            local token=resistanceClasses[key:sub(#resistancePrefix+1)]
            name=token and text(_G[token])
        end
    end
    -- On combat events the stock element's text may lag a direct current
    -- stat read. Use the independently ordinary exact live numeric contract
    -- where available; otherwise accept only ordinary stock display text.
    if readOnlyCombat then
        local direct,numeric=directValue(identifier,key)
        if direct then return (identifier=="POWER" and fallbackLabel(identifier,id)) or name or identifier and fallbackLabel(identifier,id),direct,nil,nil,numeric end
    end
    local value=text(field(raw,"valueText"))
    if value then
        return name,value,text(field(raw,"tooltip2"),1400),text(field(raw,"tooltip3"),1200),number(field(raw,"numericValue"))
    end
    if readOnlyCombat then return name or identifier and fallbackLabel(identifier,id) end
    if not plain(raw.valueText) then
        -- Independently permitted public numeric API results are safe to
        -- display even if the stock formatted text is inaccessible. Never
        -- invoke the formatter to recover inaccessible raw text.
        local direct,numeric=directValue(identifier,key)
        return name or identifier and fallbackLabel(identifier,id),direct,nil,nil,numeric
    end
    local info=field(_G.PAPERDOLL_STATINFO,identifier)
    local update=field(info,"updateFunc")
    if type(update)~="function" then return end
    -- Native stat formatters set text and local tooltip fields on this
    -- disposable sink. It has no access to the original frames or scripts.
    local sink={Label=layerText(),Value=layerText(),Show=noop,Hide=noop}
    local ok,numeric=pcall(update,sink,"player",id)
    if not ok or sink.Label.restricted or sink.Value.restricted then return end
    name=text(sink.Label.value) or name
    value=text(sink.Value.value)
    if not (name and value) then return end
    return (name:gsub("%s*:%s*$","")),value,text(sink.tooltip2,1400),text(sink.tooltip3,1200),number(sink.numericValue) or number(numeric)
end
local function insertWeaponSkills(groups,index,position,afterKey,data)
    local bySlot,counts={},{}
    for i=1,3 do
        local proof=field(data,i)
        local slot=number(field(proof,"slot"))
        local label=text(field(proof,"label"),100)
        local rank=number(field(proof,"rank"))
        if (slot==16 or slot==17 or slot==18) and label and rank and rank>=0 and rank%1==0 and not bySlot[slot] then
            bySlot[slot]={label=label,rank=rank}
            counts[label]=(counts[label] or 0)+1
        end
    end
    local section={key=equippedSkillSection,name="Weapon Skill",rows={},
        after=afterKey}
    local slotText={[16]=text(_G.INVTYPE_WEAPONMAINHAND) or "Main Hand",
        [17]=text(_G.INVTYPE_WEAPONOFFHAND) or "Off Hand",[18]=text(_G.INVTYPE_RANGED) or "Ranged"}
    for _,slot in ipairs(weaponSlots) do
        local proof=bySlot[slot]
        if proof then
            local id=equippedSkillSection..":"..slot
            local label=proof.label
            if counts[label]>1 then label=label.." ("..slotText[slot]..")" end
            local row={key=id,label=label,value=tostring(proof.rank),available=true,
                detail="Current weapon skill for the equipped "..slotText[slot].." slot."}
            section.rows[#section.rows+1]=row;index[id]=row
        end
    end
    if #section.rows>0 then table.insert(groups,position,section) end
    return #section.rows
end
-- Preserve only ordinary native schema descriptors, never a native
-- row object, tooltip function, secret valueText or native backing table.
local function copySchemaRows(rows)
    if not plain(rows) or type(rows)~="table" or #rows==0 or #rows>MAX_STATS then return end
    local result,seen={},{}
    for i=1,#rows do
        local raw=field(rows,i)
        local kind=field(raw,"isHeader")
        if kind==true then
            local name=text(field(raw,"name"))
            if not name then return end
            result[#result+1]={isHeader=true,name=name}
        elseif kind==false then
            local key=nativeKey(raw)
            local unit=field(raw,"unit")
            if not key or seen[key] or unit~=nil and unit~="player" then return end
            seen[key]=true
            result[#result+1]={isHeader=false,name=text(field(raw,"name")),id=number(field(raw,"id")),
                atlas=text(field(raw,"atlas")),labelText=text(field(raw,"labelText")),unit="player"}
        else return end
    end
    return result
end
-- A single inaccessible native descriptor must not erase other ordinary
-- rows. If the live schema is damaged, restore only the exact same-form
-- ordinary saved descriptors, replacing them with current readable native
-- rows by key. New readable rows are never suppressed by the cached schema.
-- Forever 71619 CharacterStatsPaneScrollBoxMixin:UpdateStats appends
-- this exact resistance section after every ordinary player category.
-- A readable prefix without that section is not proof the native
-- projection finished. Only a previously complete same-form schema
-- (supplied by statPrior) may supplement that incomplete projection.
local resistanceTail={"Arcane","Fire","Frost","Nature","Shadow"}
local function completeResistanceTail(rows)
    if type(rows)~="table" or #rows<6 or #rows>MAX_STATS then return false end
    local n=#rows
    local header=field(rows,n-5)
    if field(header,"isHeader")~=true or not text(field(header,"name")) then return false end
    for i,school in ipairs(resistanceTail) do
        local row=field(rows,n-5+i)
        if field(row,"isHeader")~=false or field(row,"atlas")~="UI-Character-Info-Resistance-"..school then return false end
    end
    return true
end
-- Capture only public ordinary equipped slot IDs; a readable nil is
-- empty and an opaque, failed or malformed result proves nothing.
-- Revalidate only the new prefix recovery path, not every paint.
local function prefixGearSignature()
    local fn=GetInventoryItemID
    if not plain(fn) or type(fn)~="function" then return end
    local parts={}
    for slot=1,19 do
        local ok,item=pcall(fn,"player",slot)
        if not ok or not plain(item) or item~=nil and (not number(item) or item<=0 or item%1~=0) then return end
        parts[slot]=item and tostring(item) or "-"
    end
    if plain(GetInventoryItemID) and rawequal(fn,GetInventoryItemID) then return table.concat(parts,":"),fn end
end
local function prefixGearCurrent(proof)
    if not proof or proof.epoch~=(UI.gearEpoch or 0) or not plain(GetInventoryItemID)
        or not rawequal(proof.provider,GetInventoryItemID) then return false end
    local signature,provider=prefixGearSignature()
    return signature~=nil and signature==proof.signature and provider==proof.provider and proof.epoch==(UI.gearEpoch or 0)
end
local function combatRows(pane,schema,schemaGear)
    local rows=field(pane,"elementData")
    if type(rows)~="table" or #rows==0 or #rows>MAX_STATS then return schema end
    local valid,index,seen={}, {}, {}
    local damaged=false
    for i=1,#rows do
        local raw=field(rows,i)
        local kind=field(raw,"isHeader")
        if kind==true and text(field(raw,"name")) then
            valid[#valid+1]=raw
        elseif kind==false then
            local key=nativeKey(raw)
            local unit=field(raw,"unit")
            if key and not seen[key] and (unit==nil or unit=="player") then
                seen[key]=true;index[key]=raw;valid[#valid+1]=raw
            else damaged=true end
        else damaged=true end
    end
    local prefixProof
    if not damaged then
        local version,build=call(GetBuildInfo)
        if version~="1.60.1" or tonumber(build)~=71619
            or not completeResistanceTail(schema) or completeResistanceTail(rows)
            or not prefixGearCurrent(schemaGear) then return rows end
        prefixProof=schemaGear
    end
    if type(schema)~="table" or #schema==0 then return valid end
    local merged,used={},{}
    for _,raw in ipairs(schema) do
        if #merged>=MAX_STATS then break end
        if field(raw,"isHeader")==true then
            merged[#merged+1]=raw
        else
            local key=nativeKey(raw)
            if key and not used[key] then
                used[key]=true;merged[#merged+1]=index[key] or raw
            end
        end
    end
    local name,added
    for _,raw in ipairs(valid) do
        if #merged>=MAX_STATS-1 then break end
        if field(raw,"isHeader")==true then name=text(field(raw,"name"));added=false
        else
            local key=nativeKey(raw)
            if key and not used[key] then
                if name and not added then merged[#merged+1]={isHeader=true,name=name};added=true end
                used[key]=true;merged[#merged+1]=raw
            end
        end
    end
    return merged,prefixProof,prefixProof and rows
end
-- Native UpdateStats has applied official class/form/rating visibility. Build
-- a display-only list from its rows and leave its ScrollBox data provider alone.
local function readNative(pane,readOnlyCombat,prior,schema,schemaGear)
    local rows,prefixProof,prefixRaw
    if readOnlyCombat then rows,prefixProof,prefixRaw=combatRows(pane,schema,schemaGear) end
    if not rows then rows=field(pane,"elementData") end
    if type(rows)~="table" or #rows==0 or #rows>MAX_STATS then return end
    local groups,index,activeGroup,found={},{},nil,0
    local genericHit
    local replaceWeaponSkill=showEquippedSkills()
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
            local label,value,detail,more,nativeNumber,stale
            local speed=key==attackSpeedKey and attackSpeedRow(prior)
            if speed then
                label,value,detail,stale=speed.label,speed.value,speed.detail,speed.stale
            elseif identifier=="WEAPON_SKILL" and replaceWeaponSkill then
                -- Keep its schema/key only until the equipped-slot section
                -- replaces it below. An unreadable redundant stock value
                -- must not veto unrelated stats or a verified equipped skill.
                label,value="",""
            else
                label,value,detail,more,nativeNumber=materialize(raw,identifier,id,readOnlyCombat,key)
                if not label or value==nil then
                    local last=prior and prior[key]
                    label=label or (last and last.label) or (identifier and fallbackLabel(identifier,id)) or text(field(raw,"labelText"))
                    if not label and not readOnlyCombat then return end
                    value=last and (last.value.." *") or "—"
                    stale=true
                    detail=last and "Last readable value in the current form before combat; not a live measurement."
                        or "This stat is not currently readable."
                    more,nativeNumber=nil,nil
                end
            end
            -- One unlabeled atlas cannot invalidate unrelated public rows.
            if label then
                local threshold=explicitHit[identifier]
                if identifier=="HITCHANCE" then
                    if genericHit==nil then genericHit=genericHitTarget() or false end
                    threshold=genericHit
                end
                local reached=not stale and hitCaption(value,threshold,nativeNumber) or nil
                activeGroup=activeGroup or group(text(_G.STAT_CATEGORY_GENERAL) or "General")
                local row=speed or {key=key,label=label,value=value,hitReached=reached,
                    hitHelp=identifier=="HITCHANCE" or explicitHit[identifier]~=nil,detail=detail,more=more,available=true,stale=stale}
                activeGroup.rows[#activeGroup.rows+1]=row;index[key]=row;found=found+1
            end
        else
            return
        end
    end
    if found==0 then return end
    local catalog=_G.PAPERDOLL_STATCATEGORIES
    -- The client has this formatter, but its Weapons category can omit
    -- the row. Add just the NQT view row, never mutate the stock schema.
    if type(UnitAttackSpeed)=="function" then
        local speed=index[attackSpeedKey] or attackSpeedRow(prior)
        local weapon,attack,previous,title
        local damageKeys={MAINHAND_DAMAGE=true,OFFHAND_DAMAGE=true,RANGED_DAMAGE=true,ATTACK_DAMAGE=true}
        for _,category in ipairs(type(catalog)=="table" and catalog or {}) do
            local list=field(category,"stats")
            if field(category,"unit")~="pet" and type(list)=="table" then
                for _,def in ipairs(list) do
                    if damageKeys[field(def,"stat")] then title=title or text(field(category,"categoryName")) end
                end
            end
        end
        for _,g in ipairs(groups) do
            for j=#g.rows,1,-1 do
                local r=g.rows[j]
                if r.key==attackSpeedKey then
                    previous=previous or g
                    table.remove(g.rows,j);found=found-1
                elseif damageKeys[r.key] then weapon=weapon or g
                elseif r.key=="ATTACK_AP" or r.key=="RANGED_ATTACK_AP" then attack=attack or g end
            end
        end
        if not weapon and title then
            for _,g in ipairs(groups) do if g.name==title then weapon=g;break end end
        end
        weapon=weapon or attack or previous or group(title or text(_G.STAT_CATEGORY_ATTACK) or "Weapons")
        local at=1
        for j,r in ipairs(weapon.rows) do if damageKeys[r.key] then at=j+1 end end
        table.insert(weapon.rows,at,speed);index[attackSpeedKey]=speed;found=found+1
    end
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
    local retry
    if replaceWeaponSkill then
        local after
        for i,g in ipairs(groups) do
            for j=#g.rows,1,-1 do
                local r=g.rows[j]
                local stat=r.key:match("^([^:]+)")
                if stat=="MAINHAND_DAMAGE" or stat=="OFFHAND_DAMAGE" or stat=="RANGED_DAMAGE" or stat==attackSpeedKey then after=after or i end
                if r.key=="WEAPON_SKILL" or r.key:match("^WEAPON_SKILL:") then
                    -- Keep Blizzard's own pane intact; the NQT view replaces
                    -- generic skill rows with the verified equipped-slot set.
                    index[r.key]=nil;table.remove(g.rows,j);found=found-1
                end
            end
        end
        local data,pending=call(AT.GetCharacterEquippedWeaponSkills)
        if type(data)=="table" then
            local position,afterKey=(after or #groups)+1,after and groups[after].key
            found=found+insertWeaponSkills(groups,index,position,afterKey,data)
            if type(pending)=="table" then retry={pending=pending,data=data,position=position,after=afterKey} end
        end
    end
    if type(catalog)=="table" then
        local waiting,indexCount=nil,found
        for _,category in ipairs(catalog) do
            local side,list=field(category,"unit"),field(category,"stats")
            if (side==nil or side=="player") and type(list)=="table" then
                for _,schema in ipairs(list) do
                    local identifier=field(schema,"stat")
                    local key,_,id=nativeKey({name=identifier,id=field(schema,"id")})
                    if key and not index[key] and indexCount<MAX_STATS and (identifier~="WEAPON_SKILL" or not replaceWeaponSkill) then
                        local row={key=key,label=fallbackLabel(identifier,id),available=false}
                        waiting=waiting or group("Not currently shown")
                        waiting.key="unavailable"
                        index[key]=row;waiting.rows[#waiting.rows+1]=row;indexCount=indexCount+1
                    end
                end
            end
        end
    end
    return groups,index,found,retry,prefixProof,prefixRaw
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
local statEventOwned,statEventRetry={},{}
local function statEventState(event)
    local method=eventFrame and eventFrame.IsEventRegistered
    if not plain(method) then return nil,true end
    if type(method)~="function" then return nil,false end
    local ok,v=pcall(method,eventFrame,event)
    if ok and plain(v) and type(v)=="boolean" then return v,true end
    return nil,true
end
local function setStatEvent(event,want)
    if not eventFrame then return end
    want=want==true
    local state,has=statEventState(event)
    if has and state==want or not has and (statEventOwned[event]==true)==want then
        statEventOwned[event]=want or nil;statEventRetry[event]=nil;return
    end
    local now=number(call(GetTime));local retry=statEventRetry[event]
    if retry and retry.want==want and (not now or not retry.at or now<retry.at) then return end
    local method=want and eventFrame.RegisterEvent or eventFrame.UnregisterEvent
    local ok,result=pcall(method,eventFrame,event)
    state,has=statEventState(event)
    if has and state==want or not has and ok and plain(result) and result~=false then
        statEventOwned[event]=want or nil;statEventRetry[event]=nil
    else statEventRetry[event]={want=want,at=now and now+.5} end
end
local statScript,statScriptRetry
local function syncStatScript(wanted)
    if not eventFrame then return end
    local function state()
        local fn=eventFrame.GetScript
        if not plain(fn) then return nil,true,false end
        if type(fn)~="function" then return nil,false end
        local ok,value=pcall(fn,eventFrame,"OnEvent")
        if ok and plain(value) then return value,true,true end
        return nil,true,false
    end
    local observed,has,known=state()
    if has and known and observed==wanted or not has and statScript==wanted then
        statScript=wanted;statScriptRetry=nil;return
    end
    local now=number(call(GetTime));local retry=statScriptRetry
    if retry and retry.want==wanted and (not now or not retry.at or now<retry.at) then return end
    local ok,result=pcall(eventFrame.SetScript,eventFrame,"OnEvent",wanted)
    observed,has,known=state()
    if has and known and observed==wanted or not has and ok and plain(result) and result~=false then
        statScript=wanted;statScriptRetry=nil
    else statScriptRetry={want=wanted,at=now and now+.5} end
end
local function clearWeaponLoad()
    UI.weaponLoad=nil
    if eventFrame then setStatEvent("ITEM_DATA_LOAD_RESULT",false) end
end
-- Volatile per-character history. Cache only the positively matching
-- form/resource/spec context; a value from another form is not a
-- valid last-known measurement for the current form.
statContext=function()
    local _,class=call(UnitClass,"player")
    if not text(class) then return end
    -- A stance-bar index and a form ID are distinct namespaces.
    -- Only an ordinary missing ID permits using the index as context.
    local form
    if type(GetShapeshiftFormID)=="function" then
        local ok,id=pcall(GetShapeshiftFormID)
        if not ok or not plain(id) or id~=nil and not number(id) then return end
        if id~=nil then form="id:"..id end
    end
    if not form then
        local slot=number(call(GetShapeshiftForm))
        if slot then form="slot:"..slot end
    end
    local _,power=call(UnitPowerType,"player")
    if not form or not text(power) then return end
    -- A readable nil from the native specialization function means no
    -- specialization selected (the stock pane uses it that way). A
    -- restricted value or thrown read is NOT evidence of the same spec.
    local specKey="none"
    local getSpec=field(C_SpecializationInfo,"GetSpecialization")
    if type(getSpec)=="function" then
        local ok,v=pcall(getSpec)
        if not ok or not plain(v) or v~=nil and not number(v) then return end
        if v~=nil then specKey=tostring(v) end
    elseif class=="DRUID" then
        -- Current Forever exposes this public API; an unavailable API
        -- leaves an ambiguous Druid cache scope rather than inventing one.
        return
    end
    local talentKey="none"
    if type(GetActiveTalentGroup)=="function" then
        local ok,v=pcall(GetActiveTalentGroup)
        if not ok or not plain(v) or v~=nil and not number(v) then return end
        if v~=nil then talentKey=tostring(v) end
    end
    return class..":"..tostring(form or "none")..":"..(text(power) or "none")..":"..specKey..":"..talentKey
end
local function statHistory(o,g)
    if not o or not g then return end
    local h=UI.statHistory
    if not h or h.owner~=o or h.guid~=g then
        h={owner=o,guid=g,forms={},order={}};UI.statHistory=h
    end
    return h
end
local function statPrior(o,g)
    local h=UI.statHistory
    if not (h and h.owner==o and h.guid==g) then return end
    local form=statContext()
    local current=form and h.forms[form]
    if current then return current.rows,current.schema,current.schemaGear end
end
local function rememberReadableStats(o,g,index,schema)
    if combatState()~=false or type(index)~="table" then return end
    local currentOwner,currentGuid=owner()
    if currentOwner~=o or currentGuid~=g then return end
    local form=statContext()
    local h=form and statHistory(o,g)
    if not h then return end
    local snap=h.forms[form]
    if not snap then
        if #h.order>=8 then h.forms[table.remove(h.order,1)]=nil end
        snap={rows={},form=form};h.forms[form]=snap;h.order[#h.order+1]=form
    end
    for key,r in pairs(index) do
        local label,value=text(r.label),text(r.value)
        if r.available and not r.stale and label and value and value~="—" then
            local old=snap.rows[key]
            -- History rows are immutable scalar snapshots. Preserve their
            -- identity only when every retained field is unchanged.
            if key~=attackSpeedKey then
                if not old or old.label~=label or old.value~=value then
                    snap.rows[key]={label=label,value=value}
                end
            elseif r.attackSpeedComplete and r.attackSpeedContext then
                local pair=number(r.attackSpeedMain) and number(r.attackSpeedOff) and speedReceiptCurrent(r)
                if not old or old.label~=label or old.value~=value
                    or old.attackSpeedContext~=r.attackSpeedContext
                    or pair and (old.attackSpeedMain~=r.attackSpeedMain or old.attackSpeedOff~=r.attackSpeedOff
                        or old.speedOwner~=o or old.speedGUID~=g or old.speedForm~=form or not speedReceiptCurrent(old)) then
                    local entry={label=label,value=value,attackSpeedContext=r.attackSpeedContext}
                    if pair then
                        entry.attackSpeedMain,entry.attackSpeedOff=r.attackSpeedMain,r.attackSpeedOff
                        entry.attackSpeedProof=true
                        entry.speedGearEpoch,entry.speedFormEpoch=r.speedGearEpoch,r.speedFormEpoch
                        entry.speedProvider,entry.dualProvider,entry.gearProvider=r.speedProvider,r.dualProvider,r.gearProvider
                        entry.formProvider,entry.slotProvider=r.formProvider,r.slotProvider
                        entry.speedOwner,entry.speedGUID,entry.speedForm=o,g,form
                    end
                    snap.rows[key]=entry
                end
            end
        end
    end
    if type(schema)=="table" and #schema>0 then
        snap.schema,snap.schemaGear=schema,nil
        if completeResistanceTail(schema) then
            -- At most one public gear census per ordinary owner/equipment
            -- epoch, even when frequent background stat events repaint.
            local epoch=UI.gearEpoch or 0
            if h.gearExaminedEpoch~=epoch then
                h.gearExaminedEpoch,h.gearReceipt=epoch,nil
                local signature,provider=prefixGearSignature()
                local currentOwner,currentGuid=owner()
                if signature and epoch==(UI.gearEpoch or 0) and currentOwner==o and currentGuid==g and statContext()==form then
                    h.gearReceipt={epoch=epoch,signature=signature,provider=provider}
                end
            end
            if h.gearReceipt and h.gearReceipt.epoch==epoch then snap.schemaGear=h.gearReceipt end
        end
    end
    if next(snap.rows) then h.latest=snap end
end
-- The native stock pane is not initialized, shown, refreshed or touched.
-- Its public player category descriptors are read to build an ephemeral
-- list and feed the same disposable normal-state stat formatter sink.
-- No stock frame pool, ScrollBox or protected UI operations are involved.
local function sampleBackgroundStats()
    if not isEnabled() or combatState()~=false then return end
    local o,g=owner()
    if not o then return end
    statHistory(o,g)
    local startForm=statContext()
    local catalog=field(_G,"PAPERDOLL_STATCATEGORIES")
    local schema,index,seen={}, {}, {}
    local count=0
    local spec=number(call(C_SpecializationInfo and C_SpecializationInfo.GetSpecialization))
    local role=spec and call(GetSpecializationRoleEnum,spec)
    local primary
    if spec then
        local _,_,_,_,_,p=numbers(C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo,
            spec,false,false,nil,call(UnitSex,"player"))
        primary=p
    end
    local function save(key,label,value)
        if count>=MAX_STATS or not key or seen[key] or not text(label) or not text(value) then return end
        seen[key]=true;count=count+1
        index[key]={available=true,label=label,value=value}
    end
    -- Direct ordinary APIs work even with a lazy-loaded character add-on.
    for identifier in pairs(labels) do
        local v=directValue(identifier,identifier)
        if v then save(identifier,fallbackLabel(identifier),v) end
    end
    local speed=attackSpeedRow()
    if speed and speed.attackSpeedComplete and speed.attackSpeedContext then index[attackSpeedKey]=speed end
    if type(catalog)=="table" then
        for _,cat in ipairs(catalog) do
            if combatState()~=false then return end
            local catUnit=field(cat,"unit")
            local name,list=text(field(cat,"categoryName")),field(cat,"stats")
            if (catUnit==nil or catUnit=="player") and name and type(list)=="table" then
                local began=false
                for _,def in ipairs(list) do
                    if combatState()~=false then return end
                    local identifier,id=field(def,"stat"),number(field(def,"id"))
                    local key=identifier and nativeKey({name=identifier,id=id})
                    local unit=field(def,"unit");local roles=field(def,"roles")
                    local show=unit==nil or unit=="player"
                    local preferred=number(field(def,"primary"))
                    if show and preferred and spec then show=primary~=nil and preferred==primary end
                    if show and type(roles)=="table" then
                        show=false
                        for _,v in pairs(roles) do if plain(v) and role~=nil and v==role then show=true;break end end
                    end
                    local predicate=field(def,"showFunc")
                    if show and type(predicate)=="function" then local v=call(predicate);show=v~=nil and v~=false end
                    if key and show and #schema<MAX_STATS-2 then
                        local raw={isHeader=false,name=identifier,id=id,unit="player"}
                        local label,value,numeric
                        if key==attackSpeedKey and speed then label,value=speed.label,speed.value
                        else
                            local detail,more
                            label,value,detail,more,numeric=materialize(raw,identifier,id,false,key)
                        end
                        local hideAt=number(field(def,"hideAt"))
                        if not (hideAt and numeric==hideAt) then
                            if not began then schema[#schema+1]={isHeader=true,name=name};began=true end
                            raw.labelText=label or fallbackLabel(identifier,id)
                            schema[#schema+1]=raw
                            if (key~=attackSpeedKey or not speed) and text(label) and text(value) then
                                index[key]={available=true,label=label,value=value}
                            end
                        end
                    end
                end
            end
        end
    end
    local resistanceHeader=text(_G.STAT_CATEGORY_RESISTANCE)
    local began=false
    for _,school in ipairs({"Arcane","Fire","Frost","Nature","Shadow"}) do
        local key=resistancePrefix..school
        local value=directValue(nil,key)
        local label=text(_G[resistanceClasses[school]])
        if label and value then
            save(key,label,value)
            if resistanceHeader and #schema<MAX_STATS-2 then
                if not began then schema[#schema+1]={isHeader=true,name=resistanceHeader};began=true end
                schema[#schema+1]={isHeader=false,atlas=key:sub(7),labelText=label,unit="player"}
            end
        end
    end
    local currentOwner,currentGuid=owner()
    if currentOwner==o and currentGuid==g and combatState()==false and startForm==statContext() then
        rememberReadableStats(o,g,index,schema)
    end
end
-- One native receipt per coalesced stat refresh. Rejected/secret/inline
-- timer registration cannot wedge pending work or replay a later callback.
-- A bounded immediate fallback is used only when the native timer is cold.
local function queueStatWork(pendingKey,fallbackKey,delay,work)
    local now=number(call(GetTime));local pending=UI[pendingKey]
    if pending then
        if now and pending.started and (now<pending.started or now-pending.started>=math.max(.5,delay*4)) then
            UI[pendingKey]=nil -- missed native callback; a fresh real event may replace it
        else
            if now and not pending.started then pending.started=now end
            return
        end
    end
    local token={started=now};UI[pendingKey]=token
    local arming,premature=true,false
    local function fire()
        if UI[pendingKey]~=token then return end
        if arming then premature=true;return end
        UI[pendingKey]=nil;work()
    end
    local ok,result
    if C_Timer and type(C_Timer.After)=="function" then ok,result=pcall(C_Timer.After,delay,fire) end
    arming=false
    if ok and plain(result) and result~=false and not premature then UI[fallbackKey]=nil;return end
    if UI[pendingKey]~=token then return end
    UI[pendingKey]=nil
    now=number(call(GetTime));local prior=UI[fallbackKey]
    if now then
        if type(prior)=="number" and now>=prior and now-prior<delay then return end
        UI[fallbackKey]=now
    else
        if prior~=nil then return end
        UI[fallbackKey]=true
    end
    work()
end
local function needsWarmStats()
    if not UI.groups or type(UI.index)~="table" then return true end
    for _,row in pairs(UI.index) do if row.stale then return true end end
    return false
end
local function warmStats(immediate)
    if not isEnabled() or combatState()~=false then return end
    if immediate then
        UI.warmPending,UI.warmFallbackAt=nil,nil
        sampleBackgroundStats();return
    end
    queueStatWork("warmPending","warmFallbackAt",.12,function()
        if isEnabled() and combatState()==false then sampleBackgroundStats() end
    end)
end
local function release(keepChrome)
    clearWeaponLoad()
    for _,p in pairs(UI.panels or {}) do
        for _,f in ipairs(p.cards) do
            hideTip(f);hideTip(f.check)
            f.data=nil;f:Hide()
        end
        if p.collapse then p.collapse:Hide();hideTip(p.collapse) end
        if p.combatNote then p.combatNote:Hide() end
        if p.dropCue then p.dropCue:Hide() end
        p.view,p.layout,p.categoryAnchor=nil,nil,nil
        p:Hide()
    end
    if not keepChrome then
        if UI.gear then UI.gear:Hide();hideTip(UI.gear) end
        if UI.stockButton then UI.stockButton:Hide();hideTip(UI.stockButton);UI.stockButton.anchor=nil end
    end
    UI.groups,UI.index,UI.live,UI.raw,UI.drag,UI.dropActive=nil,nil,nil,nil,nil,nil
    UI.flowPlan,UI.autoPlacement,UI.combatFrozen,UI.closedProjection,UI.combatReadonly,UI.projectedContext=nil,nil,nil,nil,nil,nil
end

local function exactProjection()
    local p=UI.panel
    if not (p and isEnabled() and UI.groups and not UI.stockMode and call(p.IsShown,p)==true) then return false end
    local ch,pane=stockPane()
    local paper=_G.PaperDollFrame
    local o,g=owner()
    if not (o and o==UI.owner and g==UI.guid and ch and ch==UI.character
        and pane and pane==UI.stock and paper and paper==UI.paper
        and call(p.GetParent,p)==pane and call(pane.GetUnit,pane)=="player"
        and field(ch,"activeSubframe")=="PaperDollFrame"
        and call(ch.IsRightPaneCollapsed,ch)~=true
        and call(InputUtil and InputUtil.IsGamepadUIEnabled)~=true) then return false end

    local side=paper.currentSideBar
    if not plain(side) or (side~=nil and side~=pane) then return end
    if number(call(pane.GetWidth,pane))~=p.anchorW or number(call(pane.GetHeight,pane))~=p.anchorH then return end
    return p,ch,paper,pane
end

local function closedProjection(ch,paper,pane)
    return call(ch.IsShown,ch)==false and call(paper.IsShown,paper)==true and call(pane.IsShown,pane)==true
end

-- Current native CharacterFrame close/reopen and equipped skill contracts
-- verified at Forever 71619, Gethe/wow-ui-source 2b3f09328bec9bc7ccc08aa3a15090d0307d86ac.
local function supportedCombatSkillProjection()
    local version,build=call(GetBuildInfo)
    build=tonumber(build)
    return version=="1.60.1" and (build==71427 or build==71542 or build==71619)
end

local function parkClosedProjection()
    if not UI.character or call(UI.character.IsShown,UI.character)~=false then return false end
    clearWeaponLoad()
    if not supportedCombatSkillProjection() then return false end
    local p,ch,paper,pane=exactProjection()
    if not (p and not UI.edit and closedProjection(ch,paper,pane)) then return false end
    -- A normal Character close hides these children through ancestry.
    -- Retain only our existing validated layout for a same-tab combat reopen.
    UI.closedProjection=true
    return true
end

local function keepCombatProjection()
    local context=statContext()
    if not context or UI.projectedContext~=context then return false end
    local p,ch,paper,pane=exactProjection()
    if not p then return false end
    if not (visible(ch) and visible(paper) and visible(pane)) then
        -- Native CharacterFrame OnHide clears currentSideBar. Its stock
        -- descendants hide via ancestry; retain only the same still-shown
        -- Character tab under that closed window, never a replacement tab.
        return (UI.combatFrozen==true or UI.closedProjection==true)
            and closedProjection(ch,paper,pane)
    end
    -- A visible projection must be freshly reconstructed. A failed read
    -- cannot certify previously live values even in the same form.
    return false
end

local function refreshCombatWeaponRows()
    if not (UI.combatFrozen or UI.closedProjection) or not showEquippedSkills() then return end
    -- Keep the exact existing player projection and frozen layout. Read
    -- only the three public equipped weapon slots and their skill lines;
    -- never refresh protected stock stats, create rows or move frames.
    if not exactProjection() then release();return end
    local verified={}
    if supportedCombatSkillProjection() then
        local needed=false
        for _,panel in pairs(UI.panels or {}) do
            for _,card in ipairs(panel.cards) do
                local key=card.data and card.data.key
                if key and key:sub(1,#equippedSkillSection+1)==equippedSkillSection..":" then needed=true;break end
            end
            if needed then break end
        end
        if needed then
            local proof=call(AT.GetCharacterEquippedWeaponSkills)
            if type(proof)=="table" then
                insertWeaponSkills({},verified,1,nil,proof)
            end
        end
    end
    for _,panel in pairs(UI.panels or {}) do
        for _,card in ipairs(panel.cards) do
            local key=card.data and card.data.key
            local prefix=equippedSkillSection..":"
            local n=key and key:sub(1,#prefix)==prefix and tonumber(key:sub(#prefix+1))
            if n and card.value then
                local current=verified[key]
                -- Re-evaluate both hands so same-skill labels stay correct
                -- after replacing either weapon. Unreadable identities or
                -- ranks must show no stale value.
                local label=current and current.label or n==16 and (text(_G.INVTYPE_WEAPONMAINHAND) or "Main Hand")
                    or n==17 and (text(_G.INVTYPE_WEAPONOFFHAND) or "Off Hand")
                    or n==18 and (text(_G.INVTYPE_RANGED) or "Ranged")
                if label then
                    card.label:SetText(label);card.value:SetText(current and current.value or "—")
                end
            end
        end
    end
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
    local parent=call(f.GetParent,f)
    local es=number(call(f.GetEffectiveScale,f)) or parent and number(call(parent.GetEffectiveScale,parent))
    local cs=number(call(character.GetEffectiveScale,character))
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

local strataRank={BACKGROUND=1,LOW=2,MEDIUM=3,HIGH=4,DIALOG=5,FULLSCREEN=6,FULLSCREEN_DIALOG=7,TOOLTIP=8}
local function characterTabLabel(v)
    return v and (v==_G.CHARACTER_FRAME_TAB_CHARACTER or v==_G.CHARACTER)
end
local function stockSpot(ch,cached)
    local frame=projectionBounds(ch,ch)
    if not frame then return end
    local modes,system,side=ch.ModeTabs,ch.TabSystem,_G.PaperDollSidebarTabs
    local seen,others,top={},{},{}
    local gear=UI.gear and visible(UI.gear) and UI.gear
    local g=projectionBounds(gear,ch)
    local right=projectionBounds(ch.RightPaneHost or UI.stock,ch)
    local gy=g and (g.t+g.b)*.5
    local function tab(f,witness,isTab,unknown)
        if not f or seen[f] then return end
        local a=projectionBounds(f,ch)
        if not a then return end
        local w,h=a.r-a.l,a.t-a.b
        local cy=(a.t+a.b)*.5
        local caption,tooltip=text(call(f.GetText,f)),text(f.tooltipText)
        local exact=witness or characterTabLabel(caption) or characterTabLabel(tooltip)
        if unknown and not exact and not (w>=14 and w<=40 and h>=14 and h<=40
            and w/h>=.66 and w/h<=1.55 and gy and abs(gy-cy)<=9
            and right and a.l>=right.l-42 and a.r<frame.r+2) then return end
        seen[f]=true;others[#others+1]=a
        -- Camelot also has a native side strip outside the Character edge.
        -- Only a verified Character tab may extend this admission band.
        if not isTab or a.t>frame.t or a.b<frame.t-145 or a.l<frame.l
            or a.l>frame.r+(exact and 28 or 12) then return end
        top[#top+1]={frame=f,a=a,row=not gy or abs(gy-cy)<=12,exact=exact,
            inside=a.r<=frame.r+2,cy=cy}
    end
    tab(modes and modes.CharacterTab,true,true)
    tab(ch.CharacterTab,true,true)
    tab(system and system.CharacterTab,true,true)
    tab(_G.CharacterFrameModeTab1,true,true)
    tab(_G.CharacterFrameTabCharacter,true,true)
    tab(ch.PetTab,false,true)
    tab(gear,false,false)
    tab(ch.CloseButton or _G.CharacterFrameCloseButton,false,false)
    tab(ch.RightPaneToggleButton or _G.CharacterFrameRightPaneToggleButton,false,false)
    for _,list in ipairs({modes and modes.Tabs or {},system and system.Tabs or {},side and side.Tabs or {}}) do
        for i=1,min(#list,12) do tab(list[i],false,true) end
    end
    for i=1,7 do
        tab(_G["CharacterFrameTab"..i],false,true)
        tab(_G["PaperDollSidebarTab"..i],false,true)
    end
    local hasCompactIdentity
    for _,a in ipairs(top) do if a.row and a.inside and a.exact then hasCompactIdentity=true;break end end
    if gy and not hasCompactIdentity then
        local counted,visited=0,{}
        local function children(container)
            if not container or visited[container] or counted>=40 or type(container.GetChildren)~="function" then return end
            visited[container]=true
            local t={pcall(container.GetChildren,container)}
            if not t[1] then return end
            for i=2,min(#t,25,41-counted) do
                local f=t[i]
                if f~=UI.stockButton then tab(f,false,true,true) end
                counted=counted+1
            end
        end
        -- Some Forever layouts build their compact tabs at runtime. The
        -- working gear already identifies the visible strip's row and Pet
        -- container; use that measured geometry, not fixed global indices.
        local pet=ch.PetTab
        if not pet and gear then local ok,_,a=pcall(gear.GetPoint,gear,1);if ok and a~=ch then pet=a end end
        children(pet and call(pet.GetParent,pet))
        children(system);children(modes);children(side);children(ch.RightPaneHost);children(ch)
    end
    table.sort(top,function(a,b)
        -- The Pet/gear row is only a fallback ruler, never evidence that
        -- its nearest icon is the Character button.
        if not not a.exact~=not not b.exact then return not not a.exact end
        if a.exact and a.inside~=b.inside then return a.inside end
        if a.row~=b.row then return a.row end
        if a.inside~=b.inside then return a.inside end
        return a.a.l<b.a.l
    end)

    local function openSpace(xr,y,size)
        local a={l=xr-size,r=xr,b=y-size*.5,t=y+size*.5}
        if not (a.l>=frame.l+4 and a.r<=frame.r-2 and a.t<frame.t-4 and a.b>frame.t-156) then return end
        for _,used in ipairs(others) do if intersects(a,used) then return end end
        return true
    end
    local w,h=frame.r-frame.l,frame.t-frame.b
    -- A mode flip can rebind or temporarily hide the native compact tab
    -- objects. Hold the measured place on the main Character frame, not
    -- an anchor attached to a tab whose lifetime we do not own.
    local anchor=top[1]
    if cached and not (anchor and anchor.exact) and cached.w==w and cached.h==h
        and openSpace(frame.l+cached.x,frame.t+cached.y,cached.size) then
        return cached.x,cached.y,cached.size,w,h,cached.reference
    end
    for _,space in ipairs({3,5,8,24,29,46,53,70}) do
        for size=20,14,-2 do
            local y=anchor and anchor.cy or gy or frame.t-44
            local xr=(anchor and anchor.a.l or right and right.l+18 or frame.r-111)-space
            -- Keep B on the frame's side of an external Character tab;
            -- never draw outside the main window onto another panel.
            if anchor and anchor.exact and anchor.a.l>frame.r then
                xr=min(xr,frame.r-2-space+3)
            end
            if openSpace(xr,y,size) then return xr-frame.l,y-frame.t,size,w,h,anchor and anchor.frame end
        end
    end
end
local function paintStockButton(b,hover)
    fill(b.bg,hover and {.11,.27,.44,1} or UI.stockMode and {.071,.218,.350,1} or {.023,.069,.129,1})
end
local function showStockButton()
    local b,ch=UI.stockButton,UI.character
    if not b or not ch then return end
    if not canShowChrome() then b:Hide();hideTip(b);return end
    local cached=b.anchor
    local x,y,size,w,h,reference=stockSpot(ch,cached)
    if not x then
        -- A one-frame unreadable owner rect cannot evict a rooted, still
        -- valid button. A measured collision, however, remains a refusal.
        if not cached or projectionBounds(ch,ch) then b:Hide();hideTip(b) end
        return
    end
    if not cached or cached.x~=x or cached.y~=y or cached.size~=size then
        b:ClearAllPoints();b:SetPoint("RIGHT",ch,"TOPLEFT",x,y);b:SetSize(size,size)
    end
    b.anchor={x=x,y=y,size=size,w=w,h=h,reference=reference}
    -- The native stock strip can be above the addon's stats layer. Keep
    -- at least the last established native stratum during a view switch.
    local z=call(b.GetFrameStrata,b)
    if not strataRank[z] or strataRank[z]<strataRank.HIGH or strataRank[z]>strataRank.DIALOG then z="HIGH" end
    local level=b:GetFrameLevel()
    for _,f in ipairs({ch,reference or ch,UI.stock or ch,ch.RightPaneHost or ch,UI.gear or ch}) do
        local s=call(f.GetFrameStrata,f)
        if strataRank[s] and strataRank[s]>strataRank[z] and strataRank[s]<=strataRank.DIALOG then z=s end
        level=max(level,(number(call(f.GetFrameLevel,f)) or 0)+9)
    end
    if call(b.GetFrameStrata,b)~=z then b:SetFrameStrata(z) end
    if b:GetFrameLevel()~=level then b:SetFrameLevel(level) end
    local u=size/20
    local run={{0,0,2,12},{2,0,5,2},{7,1,2,4},{2,5,5,2},{8,6,2,4},{2,10,6,2},{7,8,2,2}}
    for i,t in ipairs(b.mark) do
        local a=run[i];local slant=(12-a[2])*.12
        place(t,b,(4+a[1]+slant)*u,(4+a[2])*u,a[3]*u,a[4]*u)
    end
    paintStockButton(b,b:IsMouseOver())
    b:Show()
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
    local combat=combatState()
    if (combat~=false and not (combat==true and UI.combatReadonly and call(p.IsProtected,p)==false))
        or not (visible(p) and p.view) then return end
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
                if key and key~="unavailable" and key~=equippedSkillSection and not seen[key] then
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
        if g.key~="unavailable" and g.key~=equippedSkillSection and not seen[g.key] then
            local area=not manual and UI.autoPlacement and UI.autoPlacement[g.key] or "side"
            seen[g.key]=area;ordered[area][#ordered[area]+1]=g.key
        end
    end
    return ordered,native,field(raw,"belowRight")
end
local function sectionLists(dropActive)
    local order,native=readPlacement()
    local side,below={},{}
    local equipped=native[equippedSkillSection]
    for _,area in ipairs(sides) do
        local dest=dropActive and area=="below" and below or side
        for _,key in ipairs(order[area]) do
            if native[key] then
                dest[#dest+1]=native[key]
                if equipped and equipped.after==key then dest[#dest+1]=equipped;equipped=nil end
            end
        end
    end
    if equipped then
        local dest=dropActive and UI.autoPlacement and UI.autoPlacement[equippedSkillSection]=="below" and below or side
        dest[#dest+1]=equipped
    end
    if native.unavailable then side[#side+1]=native.unavailable end
    return side,below
end
local function allowedMove(key)
    if not (UI.edit and UI.dropActive and not UI.stockMode and key and key~="unavailable" and key~=equippedSkillSection and canOverlay()) then return end
    local o,g=owner()
    if o==UI.owner and g==UI.guid then return o,g end
end
local function moveCategory(key,area,target,after,column)
    local o=allowedMove(key)
    if not (o and (area=="side" or area=="below") and target~=key) then return end
    local order,native,savedRight=readPlacement()
    if not native[key] or target and not native[target] then return end
    local right
    if type(savedRight)=="table" then
        right={}
        for _,id in ipairs(order.below) do if field(savedRight,id)==true then right[id]=true end end
    end
    local lower=UI.panels.below
    if area=="below" and lower and lower.wide and (column or not right) then
        -- Freeze the actual visible split, not a new balance computed from the
        -- changed list. Keep the old flattened order for compact panels and saves.
        if not right then
            right={}
            for _,r in ipairs(lower.layout and lower.layout.rows or {}) do
                if r.categoryKey and r.col==2 then right[r.categoryKey]=true end
            end
        end
    end
    if right then
        if area=="below" then
            if column then right[key]=column==2 or nil
            elseif target then right[key]=right[target] end
        else right[key]=nil end
        order.belowRight=right
    end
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
    if px>=left and px<=right and py>=bottom and py<=top then return true,py<(bottom+top)*.5,px-left,top-py end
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
            local target,after,column
            local inView,_,x,y=hoverAt(p.viewport)
            if inView and p.layout then
                local l=p.layout
                local col=p.wide and (x>=(l.cardW+l.columnSpan)*.5 and 2 or 1) or 1
                if p.wide then column=col end
                y=y+(p.offset or 0)
                -- The geometry (including the blank space below the last
                -- row) is the authority, not recycled/partly clipped buttons.
                for _,r in ipairs(l.rows) do
                    local id=r.categoryKey or r.section
                    if r.col==col and id~="unavailable" and y<r.y+r.h then
                        target,after=r.attachedTo or id,r.attachedTo~=nil or not r.category or y>=r.y+r.h*.5
                        break
                    end
                end
            elseif p.wide and p.layout then
                local _,_,px=hoverAt(p)
                column=px and (px>=p.anchorW*.5 and 2 or 1)
            end
            moveCategory(drag.key,area,target,after,column)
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
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnDragStart",function(self)
        local key=self.data and self.data.categoryKey
        local o,g=allowedMove(key)
        if not o then return end
        hideTip(self)
        local receipt={}
        UI.drag={key=key,owner=o,guid=g,card=self,receipt=receipt}
        self.nqtDragging,self.nqtDragFinished=receipt,nil
        for _,root in pairs(UI.panels) do if visible(root) and root.dropCue then root.dropCue:Show() end end
    end)
    b:SetScript("OnMouseDown",function(self)
        -- A fresh hardware press cannot be the release of an older drag.
        -- This is also the fallback when the native zero-delay timer refuses.
        if self.nqtDragFinished and self.nqtDragFinished==self.nqtDragging then
            self.nqtDragging,self.nqtDragFinished=nil,nil
        end
    end)
    b:SetScript("OnDragStop",function(self)
        local receipt=self.nqtDragging
        if not receipt then return end
        local same=UI.drag and UI.drag.card==self and UI.drag.receipt==receipt
        if combatState()~=false then
            if same then
                UI.drag=nil
                for _,root in pairs(UI.panels or {}) do if root.dropCue then root.dropCue:Hide() end end
            end
            self.nqtDragging,self.nqtDragFinished=nil,nil
            return
        end
        if same then finishMove() end
        self.nqtDragFinished=receipt
        -- Suppress the release click only. A stale or rejected native timer
        -- must neither wedge this card nor clear a different drag receipt.
        if C_Timer and type(C_Timer.After)=="function" then
            local accepted,premature
            local ok,result=pcall(C_Timer.After,0,function()
                if accepted==nil then premature=true;return end
                if accepted and self.nqtDragging==receipt and self.nqtDragFinished==receipt then
                    self.nqtDragging,self.nqtDragFinished=nil,nil
                end
            end)
            accepted=ok and plain(result) and result~=false and not premature
        end
    end)
    b:SetScript("OnClick",function(self,mouseButton)
        if self.nqtDragging then return end
        local r=self.data
        if not r then return end
        if mouseButton=="RightButton" then
            if r.category and UI.edit and pane.area=="below" and pane.wide then
                moveCategory(r.categoryKey,"below",nil,nil,r.col==1 and 2 or 1)
            end
            return
        end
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
        if combatState()~=false then return end
        local data=b.data
        if data and data.category and not UI.edit then
            fill(b.bg,active)
            tip(frame,data.category,data.collapsed and "Click to expand this category." or "Click to collapse this category.")
            return
        end
        if data and data.category and allowedMove(data.categoryKey) then
            fill(b.bg,active)
            tip(frame,data.category,"Drag the heading to reorder or move this section.",
                pane.area=="side" and "Click to move below." or "Click to move to the side.",
                pane.area=="below" and pane.wide and "Right-click to move to the other column." or nil)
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
-- The projected lower rim is a relocation of the live art, not a newly
-- drawn border. Use full bounds, including negative NineSlice insets.
local function artBox(src,ch)
    if not src then return end
    local box=projectionBounds(src,ch)
    if box then return box end
    if type(src.GetRect)~="function" or call(src.IsShown,src)==false then return end
    local parent=call(src.GetParent,src)
    local scale=number(call(src.GetEffectiveScale,src)) or parent and number(call(parent.GetEffectiveScale,parent))
    local base=number(call(ch.GetEffectiveScale,ch))
    local ok,l,b,w,h=pcall(src.GetRect,src)
    if not (ok and scale and base and scale>0 and base>0 and number(l) and number(b)
        and number(w) and number(h) and w>0 and h>0) then return end
    local k=scale/base
    return {l=l*k,r=(l+w)*k,b=b*k,t=(b+h)*k}
end

local pieceNames={"BottomEdge","BottomLeftCorner","BottomRightCorner","LeftEdge","RightEdge"}
local otherNames={"Bottom","BottomLeft","BottomRight","Left","Right"}
-- Stock Camelot CharacterFrame inherits PortraitFrameBaseTemplate.
-- Use the actual metal NineSlice, not legacy similarly named UI-Frame assets.
local stockArt={"_UI-Frame-Metal-EdgeBottom","UI-Frame-Metal-CornerBottomLeft","UI-Frame-Metal-CornerBottomRight",
    "!UI-Frame-Metal-EdgeLeft","!UI-Frame-Metal-EdgeRight"}
local function artLayoutProxy(p,ch,outer)
    local util=_G.NineSliceUtil
    if not util or type(util.ApplyLayout)~="function" then return end
    local kind=outer and text(call(outer.GetFrameLayoutType,outer)) or text(ch.layoutType) or "PortraitFrameTemplate"
    local kit=outer and text(call(outer.GetFrameLayoutTextureKit,outer)) or text(ch.layoutTextureKit)
    local layout=call(util.GetLayout,kind) or field(_G.NineSliceLayouts,kind)
    if type(layout)~="table" then return end
    local proxy=p.rimProbe
    if not proxy then
        proxy=CreateFrame("Frame",nil,ch);proxy:EnableMouse(false);proxy:SetAlpha(0)
        p.rimProbe=proxy
    end
    local shown=outer and projectionBounds(outer,ch)
    local root=projectionBounds(ch,ch)
    local target=shown and root and math.abs(shown.l-root.l)<=18 and math.abs(shown.r-root.r)<=18
        and math.abs(shown.b-root.b)<=18 and outer or ch
    if proxy.rimTarget~=target then
        proxy:ClearAllPoints();proxy:SetAllPoints(target);proxy.rimTarget=target
    end
    if proxy.applied~=layout or proxy.rimKit~=kit then
        proxy.applied,proxy.rimKit=nil,kit
        proxy.layoutType=kind
        if not pcall(util.ApplyLayout,proxy,layout,kit) then return end
        proxy.applied=layout
    end
    return proxy
end
local function stockPortraitSlices(w)
    local d,style={},{}
    for i,name in ipairs(stockArt) do
        local a=call(C_Texture and C_Texture.GetAtlasInfo,name)
        if not (number(field(a,"width")) and number(field(a,"height")) and a.width>0 and a.height>0) then return end
        d[i]=a
        style[i]={atlas=name,alpha=1,horiz=a.tilesHorizontally==true,vert=a.tilesVertically==true}
    end
    -- Exact offsets/endpoints from Blizzard's PortraitFrameTemplate and
    -- SetupEdge rules, with dimensions coming from the current atlas.
    local l={l=-13,r=-13+d[2].width,b=-3,t=-3+d[2].height}
    local r={l=w+4-d[3].width,r=w+4,b=-3,t=-3+d[3].height}
    local bottom={l=l.r,r=r.l,b=-3,t=-3+d[1].height}
    return {bottom,l,r,{l=l.l,r=l.l+d[4].width,b=l.t},
        {l=r.r-d[5].width,r=r.r,b=r.t}},style
end
local function artSource(outer,index)
    local name=pieceNames[index]
    local src=outer and (call(outer.GetNineSlicePiece,outer,name) or outer[name] or outer[otherNames[index]])
    local atlas=src and text(call(src.GetAtlas,src))
    local file=src and call(src.GetTexture,src)
    if not (number(file) and file>0 or type(file)=="string" and file~="") then
        file=src and number(call(src.GetTextureFileID,src))
        if not (file and file>0) then file=nil end
    end
    if not atlas and not file then
        local fallback=stockArt[index]
        if not call(C_Texture and C_Texture.GetAtlasInfo,fallback) then return nil,src end
        atlas=fallback
    end
    local info=atlas and call(C_Texture and C_Texture.GetAtlasInfo,atlas)
    local function tile(horizontal)
        if not src then return not not field(info,horizontal and "tilesHorizontally" or "tilesVertically") end
        local v
        if horizontal then v=call(src.GetHorizTile or src.IsHorizTile,src)
        else v=call(src.GetVertTile or src.IsVertTile,src) end
        if type(v)=="boolean" then return v end
        if info then return field(info,horizontal and "tilesHorizontally" or "tilesVertically")==true end
        return index==1 and horizontal or index>=4 and not horizontal
    end
    local uv,rgba
    if src and type(src.GetTexCoord)=="function" then
        local v={pcall(src.GetTexCoord,src)}
        if v[1] and (#v==5 or #v==9) then
            uv={}
            for i=2,#v do if not number(v[i]) then uv=nil;break end;uv[#uv+1]=v[i] end
        end
    end
    if src and type(src.GetVertexColor)=="function" then
        local ok,r,g,b,a=pcall(src.GetVertexColor,src)
        if ok and number(r) and number(g) and number(b) and number(a) then rgba={r,g,b,a} end
    end
    return {atlas=atlas,file=file,uv=uv,rgba=rgba,horiz=tile(true),vert=tile(false),
        alpha=src and number(call(src.GetAlpha,src)) or 1,
        blend=src and text(call(src.GetBlendMode,src),20)},src
end

local function matchingTrim(a,b)
    if not (a and b) then return false end
    if a.atlas or b.atlas then return a.atlas~=nil and a.atlas==b.atlas end
    return a.file~=nil and a.file==b.file
end
local function observedRightRail(outer,ch,expected)
    if not outer then return end
    local art,src=artSource(outer,5)
    if not (src and matchingTrim(art,expected)) then return end
    local rect=artBox(src,ch)
    if rect then return rect.r end
    -- Some native texture handles expose their anchors but not usable
    -- screen bounds. Blizzard attaches the right edge at TOPRIGHT to
    -- the actual TopRightCorner's BOTTOMRIGHT. Read that exact anchor.
    local corner=call(outer.GetNineSlicePiece,outer,"TopRightCorner") or outer.TopRightCorner or outer.TopRight
    if not corner or type(src.GetPoint)~="function" then return end
    local ok,point,relative,relativePoint,x=pcall(src.GetPoint,src,1)
    if not (ok and plain(point) and plain(relative) and plain(relativePoint) and plain(x)
        and point=="TOPRIGHT" and relative==corner and relativePoint=="BOTTOMRIGHT") then return end
    local a=artBox(corner,ch)
    local scale=number(call(ch.GetEffectiveScale,ch))
    local parent=call(src.GetParent,src)
    local es=number(call(src.GetEffectiveScale,src)) or parent and number(call(parent.GetEffectiveScale,parent))
    if a and scale and scale>0 and es and es>0 and (x==nil or number(x)) then return a.r+(x or 0)*es/scale end
end

local function nativeArt(dst,art)
    if not art then dst:Hide();return end
    -- Do not seed with transparent vertex paint; only the stock texture
    -- and its own alpha should determine the visible corner silhouette.
    if art.atlas then dst:SetAtlas(art.atlas,false)
    else dst:SetTexture(art.file) end
    if art.uv then dst:SetTexCoord(unpack(art.uv))
    elseif not art.atlas then dst:SetTexCoord(0,1,0,1) end
    if dst.SetHorizTile then dst:SetHorizTile(art.horiz) end
    if dst.SetVertTile then dst:SetVertTile(art.vert) end
    if dst.SetBlendMode then dst:SetBlendMode(art.blend or "BLEND") end
    if dst.SetAlpha then dst:SetAlpha(art.alpha) end
    if dst.SetTexelSnappingBias then dst:SetTexelSnappingBias(0) end
    if dst.SetSnapToPixelGrid then dst:SetSnapToPixelGrid(false) end
    dst:SetVertexColor(unpack(art.rgba or {1,1,1,1}))
    dst:Show()
end

local function attachLowerArt(p)
    p.skinJoin,p.skinCurve={},{}
    for i=1,13 do
        p.skinJoin[i]=rect(p,"BACKGROUND",extensionBody)
        p.skinJoin[i]:SetDrawLayer("BACKGROUND",1);p.skinJoin[i]:Hide()
    end
    p.join=p.skinJoin[1]
    for i=1,8 do p.skinCurve[i]=rect(p,"BACKGROUND",extensionBody);p.skinCurve[i]:Hide() end
    p.innerFoot=rect(p,"BACKGROUND",extensionBody)
    p.lowerTrim={}
    for i=1,5 do
        p.lowerTrim[i]=p:CreateTexture(nil,(i==2 or i==3) and "ARTWORK" or "BORDER")
    end
end
local function positionLowerArt(p)
    local ch=UI.character
    local outer=ch.NineSlice
    local parentLevel=number(call(ch.GetFrameLevel,ch)) or 0
    local outerLevel=outer and number(call(outer.GetFrameLevel,outer))
    local level=max(parentLevel+507,(outerLevel or 0)+7)
    if p:GetFrameLevel()~=level then p:SetFrameLevel(level) end
    local strata=outer and call(outer.GetFrameStrata,outer) or call(ch.GetFrameStrata,ch)
    if not strataRank[strata] or strataRank[strata]<strataRank.HIGH then strata="HIGH" end
    if call(p.GetFrameStrata,p)~=strata then p:SetFrameStrata(strata) end


    local w=p.anchorW
    local root=projectionBounds(ch,ch)
    local function projected(source)
        if not (source and root) then return end
        local slices,style={},{}
        for i=1,5 do
            local art,region=artSource(source,i)
            local a=artBox(region,ch)
            if not (art and a and a.l>=root.l-40 and a.r<=root.r+40) then return end
            style[i]=art
            slices[i]={l=a.l-root.l,r=a.r-root.l,b=a.b-root.b,t=a.t-root.b}
        end
        local b,l,r,le,re=unpack(slices)
        if l.r<r.l and le.r<re.l and min(b.b,l.b,r.b)>-32 and max(b.t,l.t,r.t)<78 then return slices,style end
    end
    local slices,style=projected(outer)
    local origin="live"
    if not slices then
        slices,style=projected(artLayoutProxy(p,ch,outer))
        origin="layout"
    end
    if not slices then
        local kind=outer and text(call(outer.GetFrameLayoutType,outer)) or text(ch.layoutType)
        if not kind or kind=="PortraitFrameTemplate" then
            slices,style=stockPortraitSlices(w)
            origin="stock"
        end
    end

    local exact=slices~=nil
    local b,l,r,le,re
    if exact then b,l,r,le,re=unpack(slices) end
    if exact and origin~="live" and root then
        -- A missing unrelated piece can require the native template
        -- probe, but it must not replace a corroborated right rail with
        -- the probe's nominal x. Translate all joins as a single edge.
        local chartScale=number(call(ch.GetEffectiveScale,ch))
        local right=observedRightRail(outer,ch,style[5])
        local dx=right and (right-root.l-re.r)
        if dx and chartScale and chartScale>0 and abs(dx)*chartScale>.25
            and abs(dx)<=min(7,8/chartScale) and b.r+dx>b.l and r.l+dx>l.r then
            re.l,re.r=re.l+dx,re.r+dx
            r.l,r.r=r.l+dx,r.r+dx
            b.r=b.r+dx
        end
    end
    local key={origin,tostring(outer),w}
    for i=1,exact and 5 or 0 do
        local a,art=slices[i],style[i]
        for _,v in ipairs({a.l,a.r,a.b,a.t or 0,art.atlas or "",art.file or "",art.blend or "",art.alpha,
            tostring(art.horiz),tostring(art.vert)}) do key[#key+1]=v end
        for _,v in ipairs(art.uv or {}) do key[#key+1]=v end
        for _,v in ipairs(art.rgba or {}) do key[#key+1]=v end
    end

    local scale=number(call(ch.GetEffectiveScale,ch)) or 1
    local pixel=max(.55,min(1.4,1/scale))
    -- UV bounds describe the full metal atlas, including transparent
    -- padding. They can be dozens of units taller than the visible rule.
    -- Keep the rail geometry; opaque paint may cross the character edge
    -- by at most three screen pixels, whatever the atlas and UI scale.
    local railJoin=exact and max(.5,b.t+pixel) or 0
    local fence=min(4,3/max(.1,scale))
    local seam=min(railJoin,fence)
    local seamBottom=exact and min(-pixel,max(-fence,b.b-pixel)) or 0
    key[#key+1]=railJoin;key[#key+1]=seam;key[#key+1]=seamBottom;key[#key+1]=pixel
    local obstacles={}
    -- A low weapon button in the middle of the model may not erase the
    -- mask on the far left/right. Only its own horizontal span is clipped.
    if root and exact then
        for _,f in ipairs({_G.CharacterMainHandSlot or false,_G.CharacterSecondaryHandSlot or false,
            _G.CharacterRangedSlot or false,_G.CharacterAmmoSlot or false,
            UI.panel and UI.panel.collapse or false,UI.panel and UI.panel.viewport or false}) do
            local a=projectionBounds(f or nil,ch)
            if a and a.b-root.b<seam and a.t-root.b>seamBottom then
                a={l=a.l-root.l-pixel,r=a.r-root.l+pixel,b=a.b-root.b-pixel}
                obstacles[#obstacles+1]=a
                for _,n in ipairs({a.l,a.r,a.b}) do key[#key+1]=n end
            end
        end
    end
    key=table.concat(key,":")
    if p.artKey==key then return end
    p.artKey=key;p.layout=nil;p.rimOrigin=exact and origin or nil

    local function box(t,a,c,top,topY,floor,floorY)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",p,top,a,topY)
        t:SetPoint("BOTTOMRIGHT",p,floor,c-w,floorY)
    end
    local tl,tr,bl,br="TOPLEFT","TOPRIGHT","BOTTOMLEFT","BOTTOMRIGHT"
    -- SetPoint points relative to the matching edge so both outputs
    -- remain aligned when the content-sized extension becomes shorter.
    local function rim(t,a,c,topRelative,topY,bottomY)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",p,topRelative,a,topY)
        t:SetPoint("BOTTOMRIGHT",p,br,c-w,bottomY)
    end
    if not exact then
        -- A themed/nonstock frame without all five actual pieces has no
        -- authenticated outer contour. Keep the controls usable, but never
        -- paint synthetic borders or mask native artwork on guesses.
        p.trimFloor,p.trimPad=6,10
        box(p.bg,8,w-8,tl,0,br,3)
        for _,t in ipairs(p.skinJoin) do t:Hide() end
        for _,t in ipairs(p.skinCurve) do t:Hide() end
        p.innerFoot:Hide()
        for _,t in ipairs(p.lowerTrim) do t:Hide() end
        return
    end
    -- Size from the small opaque foot, not the padded atlas corners.
    -- The outer pieces below are unchanged; only the content box shrinks.
    local floorY=b.b+max(2,min(5,(b.t-b.b)*.46))
    p.trimFloor=max(5,min(10,math.ceil(max(0,floorY)+4)))
    p.trimPad=max(6,min(40,max(le.r,w-re.l)+2))

    for i,t in ipairs(p.lowerTrim) do nativeArt(t,style[i]) end
    -- Keep bottom edge endpoints, both corner rectangles, and exact
    -- edge-to-corner intersections identical to the native pieces.
    for i=1,3 do
        local a=slices[i];rim(p.lowerTrim[i],a.l,a.r,bl,a.t,a.b)
    end
    rim(p.lowerTrim[4],le.l,le.r,tl,railJoin,le.b)
    rim(p.lowerTrim[5],re.l,re.r,tl,railJoin,re.b)

    -- Opaque inset runs just under the visible bevel, rather than starting
    -- at the far edge of the texture's transparent/overlaid padding.
    local marginL=max(1.5,min(5,(le.r-le.l)*.22))
    local marginR=max(1.5,min(5,(re.r-re.l)*.22))
    local il,ir=le.l+marginL,re.r-marginR
    local radiusL=min(12,max(4,min(l.r-l.l,l.t-l.b)*.28))
    local radiusR=min(12,max(4,min(r.r-r.l,r.t-r.b)*.28))
    local roundedH=max(radiusL,radiusR)
    box(p.bg,il,ir,tl,0,br,floorY+roundedH-pixel*.4)
    box(p.innerFoot,il+radiusL-pixel*.25,ir-radiusR+pixel*.25,bl,floorY+roundedH+pixel*.5,br,floorY)
    p.innerFoot:Show()
    local function inward(radius,y)
        local drop=max(0,radius-y)
        return radius-math.sqrt(max(0,radius*radius-drop*drop))
    end
    -- These rows are only the background inside the native alpha contour.
    -- They depopulate just the small, rounded foot, not a whole atlas corner.
    for i,t in ipairs(p.skinCurve) do
        local low=(i-1)*roundedH/#p.skinCurve
        local high=i*roundedH/#p.skinCurve+pixel*.35
        box(t,il+inward(radiusL,low),ir-inward(radiusR,low),bl,floorY+high,br,floorY+low)
        t:Show()
    end

    -- The old horizontal edge runs through both corner interiors; bridge
    -- the entire inset on that one clipped join. No opaque part of the
    -- extension reaches into the stock character/model or the stat rows.
    local cuts={il,ir}
    for _,o in ipairs(obstacles) do
        if o.r>il and o.l<ir then
            cuts[#cuts+1]=max(il,o.l);cuts[#cuts+1]=min(ir,o.r)
        end
    end
    table.sort(cuts)
    local used=0
    for i=1,#cuts-1 do
        local x0,x1=cuts[i],cuts[i+1]
        if x1>x0 then
            local highest=seam
            for _,o in ipairs(obstacles) do
                if x0<o.r and x1>o.l then highest=min(highest,o.b) end
            end
            if highest>seamBottom then
                used=used+1
                local t=p.skinJoin[used]
                box(t,x0,x1,tl,highest,tr,seamBottom)
                t:Show()
            end
        end
    end
    for i=used+1,#p.skinJoin do p.skinJoin[i]:Hide() end
end
local function create(pane,area)
    local below=area=="below"
    local p=CreateFrame("Frame",below and "NQTCharacterStatsDropPanel" or "NQTCharacterStatsPanel",pane)
    if combatState()==true and not panelAllowed(p) then return end
    p.area,p.offset=area,0
    p:Hide()
    p:SetFrameLevel(pane:GetFrameLevel()+12)
    p:EnableMouse(true)
    p:EnableMouseWheel(true)
    p.bg=rect(p,"BACKGROUND",below and extensionBody or black);p.bg:SetAllPoints()
    if below then attachLowerArt(p) end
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
    if not below then
        p.combatNote=font(p,"GameFontDisableSmall",muted)
        p.combatNote:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",8,4)
        p.combatNote:SetText("Pre-combat values")
        p.combatNote:Hide()
    end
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
        local c=CreateFrame("Button",nil,p)
        p.collapse=c;c.strokes={}
        for i=1,4 do c.strokes[i]=rect(c,"ARTWORK",bronze) end
        c:SetScript("OnClick",function(self)
            if not (canOverlay() and visible(self) and UI.dropActive and not UI.edit) then return end
            local o,g=owner()
            if o and o==UI.owner and g==UI.guid then
                o.characterStatsDropCollapsed=field(o,"characterStatsDropCollapsed")~=true or nil
                hideTip(self);invalidate();repaint()
            end
        end)
        c:SetScript("OnEnter",function(self)
            for _,t in ipairs(self.strokes) do fill(t,light) end
            tip(self,self.folded and "Expand drop-down stats" or "Collapse drop-down stats")
        end)
        c:SetScript("OnLeave",function(self)
            for _,t in ipairs(self.strokes) do fill(t,bronze) end
            hideTip(self)
        end)
        c:Hide()
        local b=CreateFrame("Button","NQTCharacterStatsStockToggle",UI.character)
        b:EnableMouse(true);b:RegisterForClicks("LeftButtonUp")
        b:SetFrameLevel(UI.character:GetFrameLevel()+520)
        b.bg=rect(b,"BACKGROUND",{.023,.069,.129,1});b.bg:SetAllPoints()
        b.edge=rect(b,"BORDER",{.24,.56,.85,1})
        b.edge:SetPoint("BOTTOMLEFT");b.edge:SetPoint("BOTTOMRIGHT");b.edge:SetHeight(1)
        b.mark={}
        for i=1,7 do b.mark[i]=rect(b,"ARTWORK",{.41,.80,1,1}) end
        b:SetScript("OnClick",function(self)
            if not canShowChrome() or not visible(self) then return end
            local o,g=owner()
            if o~=UI.owner or not o or g~=UI.guid then refresh();return end
            hideTip(self);UI.stockMode=not UI.stockMode;UI.edit=false
            resetScroll();refresh()
            if GameTooltip and self:IsMouseOver() and visible(self) then
                tip(self,UI.stockMode and "Show NQT stats" or "Show Blizzard stats",
                    "Click to switch the Character stats view.")
            end
        end)
        b:SetScript("OnEnter",function(self)
            paintStockButton(self,true)
            tip(self,UI.stockMode and "Show NQT stats" or "Show Blizzard stats",
                "Click to switch the Character stats view.")
        end)
        b:SetScript("OnLeave",function(self) hideTip(self);paintStockButton(self,false) end)
        b:Hide()
        UI.stockButton=b
        p.normal=b -- compatibility handle, no footer Blizzard control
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
        if UI.settingScroll or (combatState()~=false and not (UI.combatReadonly and call(p.IsProtected,p)==false))
            or not number(v) or not visible(slider) then return end
        local off=max(0,min(p.limit or 0,(p.limit or 0)-floor(v+.5)))
        if off~=p.offset then p.offset=off;repaint() end
    end)
    p.slider=slider
    UI.panels=UI.panels or {}
    UI.panels[area]=p
    if below then return p end
    UI.panel=p
    return p
end

local function layout(p,w,h,scale,density,groups,measureOnly)
    local editing=not measureOnly and UI.edit
    local gap=floor(4*density+.5)
    local pad=max(p.trimPad or 6,floor(9*density+.5))
    local inner=w-2*pad
    for _,f in ipairs({p.empty,p.measure.label,p.measure.value,p.measure.heading}) do resizeFont(f,scale) end
    if p.restore then resizeFont(p.restore.text,scale) end
    local controlsH=p.restore and max(18,lineHeight(p.restore.text)+gap) or (p.trimFloor or 10)
    local bodyY=gap
    local footY=h-controlsH
    local bodyH=max(1,footY-bodyY-gap)
    local scrollW=11
    if not measureOnly then
         p.viewport:SetShown(not p.collapsed)
        place(p.viewport,p,pad,bodyY,inner,bodyH)
        place(p.slider,p,w-pad-scrollW,bodyY,scrollW,bodyH)
        if p.restore then
            p.restore:SetShown(editing)
            if editing then
                local sideW=fitText(p.restore.text,"Reset",nil,inner*.50)+2*gap+8
                place(p.restore,p,w-pad-sideW,footY+gap-1,sideW,controlsH-gap)
            end
            if p.collapse then place(p.collapse,p,w-pad-16,footY+(controlsH-16)*.5,16,16) end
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
                if not began then list[#list+1]={category=g.name,categoryKey=g.key,collapsed=folded,attachedTo=g.after};began=true end
                if not folded then
                    list[#list+1]={key=r.key,section=g.key,attachedTo=g.after,label=r.label,value=r.value,hitReached=r.hitReached,hitHelp=r.hitHelp,
                        detail=r.detail,more=r.more,available=r.available,off=off,stale=r.stale}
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
        local saved=field(field(UI.owner,"characterStatsPlacement"),"belowRight")
        if p.area=="below" and type(saved)=="table" then
            local ends={0,0}
            for _,r in ipairs(list) do
                local col=field(saved,r.attachedTo or r.categoryKey or r.section)==true and 2 or 1
                r.col,r.y=col,ends[col]
                ends[col]=ends[col]+r.h+rowGap
            end
            return max(0,max(ends[1],ends[2])-rowGap)
        end
        -- Keep categories contiguous. Prefer the natural section break with
        -- the shortest taller column; ties leave the first column fuller.
        local split,tall
        for i,r in ipairs(list) do
            if i>1 and r.category and not r.attachedTo then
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
        columnSpan=rowWidth+colGap,bodyY=bodyY,trimSpace=controlsH+gap}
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
    for i,g in ipairs(UI.groups) do
        local y=endings[g.key]
        if y then
            local nextGroup=UI.groups[i+1]
            local endOfPair=nextGroup and nextGroup.after==g.key and endings[nextGroup.key]
            if g.after and areas[g.after] then areas[g.key]=areas[g.after]
            elseif count>0 and (overflow or (endOfPair or y)>l.bodyH) then overflow=true;areas[g.key]="below"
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
    if p.area=="below" then
        -- Trim only surplus shell; keep a small drop target while editing.
        local contentHeight=l.bodyY+l.total+l.trimSpace
        if UI.edit then contentHeight=max(52,contentHeight+8) end
        local shownHeight=min(h,contentHeight)
        if not panelDimension(p,"GetHeight",shownHeight) then
            if not panelAllowed(p) then p.boundsReady=false;return false end
            UI.settingBounds=true
            local sized=panelWrite(p.SetHeight,p,shownHeight) and panelDimension(p,"GetHeight",shownHeight)
            UI.settingBounds=nil
            if not sized then p.boundsReady=false;return false end
        end
        p.renderedHeight=shownHeight
        l.bodyH=min(l.bodyH,max(1,shownHeight-l.bodyY-l.trimSpace))
        p.viewport:SetHeight(l.bodyH);p.slider:SetHeight(l.bodyH);p.columnDivider:SetHeight(l.bodyH)
    end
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
                f.value:SetTextColor(unpack((r.off or not r.available or r.stale) and muted or r.hitReached and hitGreen or bronze))
            end
            fill(f.bg,f.color)
        end
    end
    for i=used+1,#p.cards do
        local f=p.cards[i];f.data=nil;f:Hide();hideTip(f);hideTip(f.check)
    end
    return true
end
local function readonlyCombatPane()
    local ch,pane=stockPane()
    local paper=_G.PaperDollFrame
    local o,g=owner()
    if not (supportedCombatSkillProjection() and isEnabled() and o
        and visible(ch) and visible(paper) and visible(pane)
        and call(pane.GetUnit,pane)=="player" and field(ch,"activeSubframe")=="PaperDollFrame"
        and call(ch.IsRightPaneCollapsed,ch)~=true and call(InputUtil and InputUtil.IsGamepadUIEnabled)~=true) then return end
    local sidebar=paper.currentSideBar
    if not plain(sidebar) or (sidebar~=nil and sidebar~=pane) then return end
    -- The character UI can first load while combat is already active.
    -- Its exact current public player pane is an ordinary read-only
    -- identity receipt, independent of an installed native post-hook.
    -- Retain only a truly cold identity; never reuse a panel on a
    -- replacement native parent, and install hooks only after combat.
    local cold=not UI.character and not UI.stock and not UI.paper and not UI.panel
    if cold or UI.nativeRepairWaiting then
        if call(ch.IsForbidden,ch)~=false or call(pane.IsForbidden,pane)~=false
            or call(paper.IsForbidden,paper)~=false or call(ch.IsRightPaneCollapsed,ch)~=false
            or call(InputUtil and InputUtil.IsGamepadUIEnabled)~=false then return end
    end
    if cold then
        UI.character,UI.stock,UI.paper=ch,pane,paper
        UI.nativeRepairWaiting=true
    end
    if ch~=UI.character or pane~=UI.stock or paper~=UI.paper then return end
    return o,g,pane
end
local function repaintCombatReadonly()
    local p=UI.panel
    local o,g=readonlyCombatPane()
    if not (p and UI.groups and o==UI.owner and g==UI.guid and panelAllowed(p)) then return false end
    local w,h=panelBounds(p)
    if not (w and h and w>=158 and h>=177) or not setPanelBounds(p,w,h,false,false) then return false end
    local speed=UI.index and UI.index[attackSpeedKey]
    if speed and (speed.speedMixed or speed.speedMixedPending) then
        if not mixedSpeedCurrent(speed) then retireMixedSpeed(speed)
        elseif speed.speedMixedPending then applyMixedSpeed(speed) end
        local currentOwner,currentGUID=readonlyCombatPane()
        if currentOwner~=o or currentGUID~=g then return false end
    end
    local scale=settingScale("characterStatsTextScale",100,160)
    local density=settingScale("characterStatsLayoutScale",85,150)
    local lower=UI.panels and UI.panels.below
    local lw,lh,wide,collapsed=panelBounds(lower or {area="below"})
    if lw then measurePrimary(p,w,h,scale,density) end
    local groups,added=sectionLists(lw~=nil)
    local prefs=settings()
    local hasLower=false
    for _,group in ipairs(added) do
        for _,row in ipairs(group.rows) do
            if row.available and field(prefs,row.key)~=true then hasLower=true;break end
        end
        if hasLower then break end
    end
    UI.dropActive=lw~=nil and hasLower
    -- Every combat repaint uses the current schema and checked display
    -- values; never reuse a layout whose text or category set is stale.
    p.layout=nil
    p:Show();renderPanel(p,groups,scale,density)
    if UI.gear and call(UI.gear.IsProtected,UI.gear)==false then UI.gear:Hide() end
    if UI.stockButton and call(UI.stockButton.IsProtected,UI.stockButton)==false then UI.stockButton:Hide() end
    if p.collapse then p.collapse:Hide() end
    if p.restore then p.restore:Hide() end
    if p.dropCue then p.dropCue:Hide() end
    if UI.dropActive and not collapsed and not lower then
        local ok,result=pcall(create,UI.character,"below")
        if ok then lower=result end
    end
    local lowerReady=false
    if lower and panelAllowed(lower) then
        local resized=lower.anchorW~=lw or lower.anchorH~=lh
        if UI.dropActive and not collapsed and setPanelBounds(lower,lw,lh,wide,false) then
            -- Use the existing NQT artwork if securely prepared earlier;
            -- a cold combat extension uses its plain NQT-owned backdrop.
            -- Do not invoke stock layout proxy utilities in combat.
            if resized or not lower.artKey then
                lower.trimFloor,lower.trimPad=6,10
                lower.bg:ClearAllPoints();lower.bg:SetAllPoints(lower)
                for _,list in ipairs({lower.skinJoin,lower.skinCurve,lower.lowerTrim}) do
                    for _,t in ipairs(list or {}) do t:Hide() end
                end
                if lower.innerFoot then lower.innerFoot:Hide() end
                lower.artKey=nil
            end
            lower.bg:Show()
            lower.layout=nil
            lowerReady=renderPanel(lower,added,scale,density)
                and panelWrite(lower.Show,lower) and call(lower.IsShown,lower)==true
            if not lowerReady and panelAllowed(lower) then panelWrite(lower.Hide,lower) end
            if lower.dropCue then lower.dropCue:Hide() end
        elseif panelAllowed(lower) then panelWrite(lower.Hide,lower) end
    end
    if UI.dropActive and not collapsed and not lowerReady then
        -- Keep the currently readable stats in the existing scrollable
        -- primary panel during a refused lower geometry receipt. Do not
        -- rewrite the user's placement; the next native refresh restores it.
        p.layout=nil
        local all=sectionLists(false)
        renderPanel(p,all,scale,density)
        p.layout=nil -- do not reuse the emergency primary split after recovery
    end
    if p.combatNote then
        p.combatNote:SetText("* Last known  |  — Unavailable")
        p.combatNote:Show()
    end
    return true
end
repaint=function()
    local p=UI.panel
    if combatState()~=false then
        if UI.combatReadonly then repaintCombatReadonly() end
        return
    end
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
    p:Show();showGear();showStockButton()
    renderPanel(p,groups,scale,density)
    if p.collapse then
        p.collapse.folded=collapsed
        -- Four pixel rows make a real arrow, not a font glyph. The point
        -- faces down while open and up while collapsed, per this control.
        for i,t in ipairs(p.collapse.strokes) do
            local n=9-2*i
            place(t,p.collapse,(16-n)*.5,collapsed and 10-i or 5+i,n,1)
        end
        if not (dropActive and not UI.edit) then hideTip(p.collapse) end
        p.collapse:SetShown(dropActive and not UI.edit)
    end
    local lowerReady=false
    if lower then
        if dropActive and not collapsed and setPanelBounds(lower,w,h,wide,false) then
            positionLowerArt(lower)
            lowerReady=renderPanel(lower,added,scale,density)
                and panelWrite(lower.Show,lower) and call(lower.IsShown,lower)==true
            if not lowerReady and panelAllowed(lower) then panelWrite(lower.Hide,lower) end
            local mainControls=lower:GetFrameLevel()+13
            local chrome=call(lower.GetFrameStrata,lower)
            for _,c in ipairs({p.collapse,p.restore}) do
                if c:GetFrameLevel()~=mainControls then c:SetFrameLevel(mainControls) end
                if type(chrome)=="string" and chrome~="PARENT" and call(c.GetFrameStrata,c)~=chrome then c:SetFrameStrata(chrome) end
            end
        elseif panelAllowed(lower) then
            panelWrite(lower.Hide,lower);if lower.dropCue then lower.dropCue:Hide() end
        end
    end
    if dropActive and not collapsed and not lowerReady then
        p.layout=nil
        local all=sectionLists(false)
        renderPanel(p,all,scale,density)
        p.layout=nil -- do not reuse the emergency primary split after recovery
    end
end

local function showCombatReadonly()
    local o,g,pane=readonlyCombatPane()
    if not o or UI.stockMode then return false end
    if UI.owner~=o or UI.guid~=g then
        release();UI.owner,UI.guid,UI.edit,UI.stockMode=o,g,false,false
        resetScroll()
    end
    local context=statContext()
    local prior,schema,schemaGear=statPrior(o,g)
    local groups,index,live,_,prefixProof,prefixRaw=readNative(pane,true,prior,schema,schemaGear)
    if prefixProof then
        local currentOwner,currentGuid,currentPane=readonlyCombatPane()
        if currentOwner~=o or currentGuid~=g or currentPane~=pane then return false end
        local currentContext=statContext()
        local currentRaw=field(pane,"elementData")
        if currentContext~=context or prefixProof.epoch~=(UI.gearEpoch or 0)
            or not plain(GetInventoryItemID) or not rawequal(prefixProof.provider,GetInventoryItemID)
            or not rawequal(prefixRaw,currentRaw) or completeResistanceTail(currentRaw) then
            -- An ordinary read can dispatch equipment/form/native updates.
            -- Retire the exact old supplement before painting it. A fresh
            -- ordinary native projection needs no stale schema or values.
            groups,index,live=readNative(pane,true,nil)
            if not groups then return false end
            context=currentContext
        end
    end
    -- A same-character, same-form ordinary backup schema is valid for
    -- display only when the first native open has not yet populated it.
    if not groups and type(schema)=="table" then groups,index,live=readNative({elementData=schema},true,prior) end
    if not groups then return false end
    if not UI.panel then pcall(create,pane,"side") end
    if not (UI.panel and panelAllowed(UI.panel)) then return false end
    UI.groups,UI.index,UI.live,UI.raw=groups,index,live,field(pane,"elementData")
    UI.edit,UI.combatFrozen,UI.combatReadonly=false,true,true
    UI.flowPlan=nil;UI.panel.layout=nil;UI.drag=nil
    local shown=repaintCombatReadonly()
    if shown then UI.projectedContext=context end
    return shown
end
-- A temporary refusal by an NQT-owned display frame must not strand
-- the refresh latch or leave a partially painted statistic projection.
-- In combat, never touch a protected or forbidden frame to recover.
function UI.recoverRefreshFault()
    pcall(clearWeaponLoad)
    UI.groups,UI.index,UI.live,UI.raw,UI.drag,UI.dropActive=nil,nil,nil,nil,nil,nil
    UI.flowPlan,UI.autoPlacement,UI.combatFrozen,UI.closedProjection,UI.combatReadonly,UI.projectedContext=nil,nil,nil,nil,nil,nil
    UI.settingBounds,UI.settingScroll=nil,nil
    UI.faultMuted=UI.faultMuted or {}
    local function hideOwned(p)
        if not p or not panelAllowed(p) then return end
        pcall(p.Hide,p)
        if call(p.IsShown,p)~=false and call(p.IsProtected,p)==false and call(p.IsForbidden,p)==false then
            local alpha=number(call(p.GetAlpha,p))
            if alpha and alpha>0 and alpha<=1 and panelWrite(p.SetAlpha,p,0)
                and number(call(p.GetAlpha,p))==0 then UI.faultMuted[p]=alpha end
        end
    end
    for _,p in pairs(UI.panels or {}) do
        p.view,p.layout,p.categoryAnchor,p.boundsReady=nil,nil,nil,nil
        for _,f in ipairs(p.cards or {}) do f.data=nil;pcall(hideTip,f);pcall(hideTip,f.check) end
        hideOwned(p)
    end
    hideOwned(UI.gear);hideOwned(UI.stockButton)
end
function UI.restoreRefreshFaultViews()
    for p,alpha in pairs(UI.faultMuted or {}) do
        if panelAllowed(p) then
            local now=number(call(p.GetAlpha,p))
            -- Another owner changing the alpha cancels our exact receipt.
            if now~=nil and now~=0 then UI.faultMuted[p]=nil
            elseif now==0 and (call(p.IsShown,p)==false or UI.groups) then
                if panelWrite(p.SetAlpha,p,alpha) and number(call(p.GetAlpha,p))==alpha then
                    UI.faultMuted[p]=nil
                else
                    pcall(p.Hide,p)
                end
            end
        end
    end
end
function UI.refreshBody(nativeUpdated)
    local combat=combatState()
    if combat~=false then
        clearWeaponLoad()
        if combat~=true then release();return end
        if not showCombatReadonly() and not keepCombatProjection() then release() end
        return
    end
    if not nativeUpdated and parkClosedProjection() then return end
    UI.closedProjection=nil
    if UI.combatFrozen then
        UI.combatFrozen,UI.combatReadonly=nil,nil
        if UI.panel and UI.panel.combatNote then UI.panel.combatNote:SetText("Pre-combat values");UI.panel.combatNote:Hide() end
        nativeUpdated=true
    end
    local o,g=owner()
    if not (canShowChrome() and o) then release();return end
    if UI.owner~=o or UI.guid~=g then
        local pausedStock=UI.pausedStock
        UI.pausedStock=nil
        UI.owner,UI.guid=o,g
        UI.stockMode=pausedStock~=nil and pausedStock.owner==o and pausedStock.guid==g
        UI.edit=false;resetScroll();release()
    end
    if UI.stockMode or not canOverlay() then
        -- Clear only NQT's rows. Sidebar data and tab geometry can settle
        -- later than the main body; retain the exit/return control meanwhile.
        release(true)
        showGear();showStockButton()
        return
    end
    local raw=field(UI.stock,"elementData")
    local equipment=showEquippedSkills()==true
    -- Sliders only reflow the existing snapshot. The real stock update
    -- callback can repeat with the same table, so it forces a fresh read.
    if not nativeUpdated and UI.groups and raw==UI.raw and UI.equippedSkillOption==equipment and UI.projectedContext~=nil and UI.projectedContext==statContext() then repaint();return end
    clearWeaponLoad()
    local prior=statPrior(o,g)
    local groups,index,live,retry=readNative(UI.stock,false,prior)
    if groups then
        if not UI.panel then create(UI.stock,"side") end
        UI.groups,UI.index,UI.live,UI.raw,UI.equippedSkillOption=groups,index,live,raw,equipment
        UI.projectedContext=statContext()
        rememberReadableStats(o,g,index,copySchemaRows(raw))
        invalidate()
        UI.panel:Show()
        repaint()
        if retry and eventFrame and UI.groups==groups and visible(UI.panel) then
            retry.owner,retry.guid,retry.raw,retry.groups=o,g,raw,groups
            UI.weaponLoad=retry
            local itemWaiting,skillWaiting
            for _,pending in ipairs(retry.pending) do
                if pending.kind=="skill" then skillWaiting=true else itemWaiting=true end
            end
            if itemWaiting then setStatEvent("ITEM_DATA_LOAD_RESULT",true) end
            if skillWaiting and C_Timer and type(C_Timer.After)=="function" then
                -- One deferred exact-slot read for this same visible
                -- projection; no polling and no unrelated native stats.
                local accepted,premature
                local ok,result=pcall(C_Timer.After,.35,function()
                    if accepted==nil then premature=true;return end
                    if accepted and UI.weaponLoad==retry then UI.settleWeaponLoad(nil,nil,retry) end
                end)
                accepted=ok and plain(result) and result~=false and not premature
            end
        end
    else
        release(true);showGear();showStockButton()
    end
end
refresh=function(nativeUpdated)
    if not isEnabled() or UI.refreshing then return end
    UI.refreshing=true
    local ok=pcall(UI.refreshBody,nativeUpdated)
    if ok then pcall(UI.restoreRefreshFaultViews) else pcall(UI.recoverRefreshFault) end
    UI.refreshing=nil
end

-- Native observers are exact object/method receipts. A refused or
-- replaced hook is not proof of attachment; old callbacks are inert.
local statHooks=setmetatable({},{__mode="k"})
local event
local function observeStat(host,key,kind,callback)
    if not host then return false end
    local methods=statHooks[host]
    if not methods then methods={};statHooks[host]=methods end
    local name=kind..":"..key
    local old=methods[name]
    local fn=kind=="script" and host.HookScript or hooksecurefunc
    local current=kind=="script" and fn or host[key]
    if not plain(fn) or type(fn)~="function" or not plain(current) or type(current)~="function" then return false end
    if old and old.accepted and old.current==current and old.provider==fn then return true end
    local same=old and not old.accepted and old.current==current and old.provider==fn
    local now=number(call(GetTime))
    if same and (old.attempts>=4 or not now or not old.retryAt or now<old.retryAt) then return false end
    local attempts=same and old.attempts+1 or 1
    local receipt={provider=fn,current=current,attempts=attempts,retryAt=now and now+2^(attempts-1)}
    methods[name]=receipt
    local function handler(...)
        if methods[name]~=receipt or not receipt.accepted or not isEnabled() then return end
        if kind=="script" or kind=="method" then
            if select(1,...)~=host then return end
        end
        callback(...)
    end
    local ok,result
    if kind=="global" then ok,result=pcall(fn,key,handler)
    else ok,result=pcall(fn,host,key,handler) end
    local installed=kind=="script" and host.HookScript or host[key]
    if plain(installed) and type(installed)=="function" then
        -- Even explicit refusal can leave a wrapper behind. Retain its
        -- identity for the same bounded retry window, never adopt it.
        receipt.current=installed
        if ok and plain(result) and result~=false then receipt.accepted=true;return true end
    end
    return false
end
local function attach()
    local character,pane=stockPane()
    if not pane or UI.stock and UI.stock~=pane then return end
    if combatState()~=false then return UI.stock==pane and not UI.nativeRepairWaiting end
    if type(hooksecurefunc)~="function" then return end
    -- Native post-update is authoritative. A visible snapshot already
    -- refreshes the same readable history, so do not schedule a parallel
    -- full background formatter pass or retain an older queued repaint.
    local ok=observeStat(pane,"UpdateStats","method",function(self)
        if self~=UI.stock then return end
        if combatState()==false then
            if event then syncStatScript(event) end
            for ev,retry in pairs(statEventRetry) do setStatEvent(ev,retry.want) end
        end
        if combatState()==false and canOverlay() and not UI.stockMode then
            UI.warmPending,UI.statRepaintPending=nil,nil
            refresh(true)
            if needsWarmStats() then warmStats(false) end
        else
            if combatState()==false then warmStats(false) end
            if UI.combatFrozen or hasVisibleOwner() then refresh(true)
            elseif UI.closedProjection then release() end
        end
    end)
    if not ok then UI.nativeRepairWaiting=true;return end
    UI.stock,UI.character=pane,character
    local complete=true
    local function observe(host,key,kind,callback)
        if not observeStat(host,key,kind,callback) then complete=false end
    end
    local function switched() if UI.stock==pane and UI.character==character then refresh() end end
    observe(pane,"OnShow","script",switched)
    observe(pane,"OnHide","script",switched)
    local paper=_G.PaperDollFrame
    UI.paper=paper
    if paper and type(paper.HookScript)=="function" then
        observe(paper,"OnShow","script",switched)
        observe(paper,"OnHide","script",switched)
    end
    if type(_G.PaperDollFrame_SetSidebar)=="function" then observe(_G,"PaperDollFrame_SetSidebar","global",switched) end
    if type(_G.ToggleCharacter)=="function" then observe(_G,"ToggleCharacter","global",switched) end
    if type(character.SetRightPaneCollapsed)=="function" then
        observe(character,"SetRightPaneCollapsed","method",switched)
    end
    local function shifted()
        if not (UI.stock==pane and UI.character==character and UI.panel) then return end
        if canOverlay() and not UI.stockMode and UI.groups then UI.panel:Show();repaint()
        else refresh() end
    end
    observe(pane,"OnSizeChanged","script",shifted)
    observe(character,"OnSizeChanged","script",shifted)
    if type(_G.UpdateUIPanelPositions)=="function" then
        observe(_G,"UpdateUIPanelPositions","global",shifted)
    end
    observe(character,"OnHide","script",function()
        if UI.stock~=pane or UI.character~=character then return end
        UI.pausedStock=nil
        local combat=combatState()
        if combat==true and keepCombatProjection() or combat==false and parkClosedProjection() then return end
        UI.stockMode,UI.edit=false,false;resetScroll();release()
    end)
    UI.nativeRepairWaiting=not complete or nil
    return complete
end

function UI.settleWeaponLoad(itemID,ok,skillRetry)
    local retry=UI.weaponLoad
    if not retry then return end
    if skillRetry then
        if retry~=skillRetry then return end
    elseif not (number(itemID) and plain(ok) and ok==true) then return end
    local matches,remaining={},{}
    for _,pending in ipairs(retry.pending) do
        local match=skillRetry and pending.kind=="skill"
            or not skillRetry and pending.kind~="skill" and pending.id==itemID
        local to=match and matches or remaining
        to[#to+1]=pending
    end
    if #matches==0 then return end
    if UI.refreshing or not showEquippedSkills() or combatState()~=false then clearWeaponLoad();return end
    local p,ch,paper,pane=exactProjection()
    if not (p and visible(p) and visible(ch) and visible(paper) and visible(pane)
        and UI.owner==retry.owner and UI.guid==retry.guid
        and UI.groups==retry.groups and field(pane,"elementData")==retry.raw) then clearWeaponLoad();return end
    -- Consume each matching item or deferred skill receipt exactly once. Other cold
    -- slots may settle later and their receipts remain independently live.
    retry.pending=remaining
    if #remaining==0 then clearWeaponLoad() end
    local proved={}
    for _,pending in ipairs(matches) do
        local proof=call(AT.ResolveCharacterEquippedWeaponSkill,pending)
        if type(proof)=="table" and field(proof,"slot")==pending.slot then
            proved[#proved+1]=proof
        end
    end
    if #proved==0 then return end
    local section=UI.groups[retry.position]
    if section and section.key==equippedSkillSection then
        for _,row in ipairs(section.rows) do UI.index[row.key]=nil end
        UI.live=UI.live-#section.rows
        table.remove(UI.groups,retry.position)
    end
    -- This is our same projection, with only the freshly verified
    -- matching slots; do not call native stat formatters or reread an
    -- unrelated equipped slot. Re-label equal skills as a pair.
    for _,proof in ipairs(proved) do retry.data[#retry.data+1]=proof end
    UI.live=UI.live+insertWeaponSkills(UI.groups,UI.index,retry.position,retry.after,retry.data)
    invalidate();repaint()
end
local statEvents={
    PLAYER_EQUIPMENT_CHANGED=true,PLAYER_LEVEL_UP=true,UPDATE_SHAPESHIFT_FORM=true,UPDATE_SHAPESHIFT_FORMS=true,
    PLAYER_TALENT_UPDATE=true,ACTIVE_TALENT_GROUP_CHANGED=true,PLAYER_SPECIALIZATION_CHANGED=true,
    UNIT_STATS=true,UNIT_ATTACK_POWER=true,UNIT_RANGED_ATTACK_POWER=true,UNIT_DAMAGE=true,
    UNIT_MAXHEALTH=true,UNIT_MAXPOWER=true,COMBAT_RATING_UPDATE=true,PLAYER_DAMAGE_DONE_MODS=true,
    UNIT_RESISTANCES=true,UNIT_ATTACK_SPEED=true,UNIT_SPELL_HASTE=true,UNIT_DISPLAYPOWER=true,
}
local function queueStatRepaint()
    local observed=UI.character
    local coldPane
    if not observed and combatState()==true then observed,coldPane=stockPane() end
    if not visible(observed) then return end
    local o,g=owner()
    queueStatWork("statRepaintPending","statRepaintFallbackAt",.12,function()
        local a,b=owner()
        local same=UI.character==observed
        if coldPane and not UI.character and combatState()==true then
            local ch,pane=stockPane()
            same=ch==observed and pane==coldPane
        end
        if o and o==a and g==b and same and isEnabled() and visible(observed) then
            refresh(true)
            if combatState()==false and needsWarmStats() then warmStats(false) end
        end
    end)
end
event=function(_,ev,name,ok)
    if not isEnabled() then return end
    local method=UI.stock and field(UI.stock,"UpdateStats")
    local receipt=UI.stock and statHooks[UI.stock] and statHooks[UI.stock]["method:UpdateStats"]
    if combatState()==false and (UI.nativeRepairWaiting or receipt and type(method)=="function" and receipt.current~=method) then
        local now=number(call(GetTime))
        if not now or not UI.nativeRepairAt or now>=UI.nativeRepairAt then
            UI.nativeRepairAt=now and now+.5
            setStatEvent("ADDON_LOADED",not attach())
        end
    end
    if ev=="ITEM_DATA_LOAD_RESULT" then UI.settleWeaponLoad(name,ok);return end
    if ev=="ADDON_LOADED" and name~="Blizzard_UIPanels_Game" then return end
    if ev=="PLAYER_REGEN_DISABLED" then UI.combatEvent=true;UI.warmPending,UI.statRepaintPending,UI.statRepaintFallbackAt=nil,nil,nil;refresh();return end
    if ev=="PLAYER_REGEN_ENABLED" then
        UI.coldCombatPending,UI.coldCombatFallbackAt=nil,nil
        UI.combatEvent=nil
        UI.statRepaintPending,UI.statRepaintFallbackAt=nil,nil
        setStatEvent("ADDON_LOADED",not attach())
        if canOverlay() and not UI.stockMode then
            UI.warmPending=nil;refresh(true)
            if needsWarmStats() then warmStats(true) end
        else warmStats(true);refresh(true) end
        return
    end
    if ev=="SKILL_LINES_CHANGED" or statEvents[ev] then
        if ev=="PLAYER_EQUIPMENT_CHANGED" then UI.gearEpoch=(UI.gearEpoch or 0)+1 end
        -- A weapon swap (including another copy of the same item ID)
        -- invalidates only this last-known statistic in every cached form.
        if ev=="PLAYER_EQUIPMENT_CHANGED" and (not number(name) or name==16 or name==17) then
            for _,snap in pairs(UI.statHistory and UI.statHistory.forms or {}) do
                if snap.rows then snap.rows[attackSpeedKey]=nil end
            end
        end
        if ev:sub(1,5)=="UNIT_" or ev=="PLAYER_SPECIALIZATION_CHANGED" then
            if name~="player" then return end
        end
        if ev=="UPDATE_SHAPESHIFT_FORM" or ev=="UPDATE_SHAPESHIFT_FORMS" or ev=="PLAYER_SPECIALIZATION_CHANGED"
            or ev=="ACTIVE_TALENT_GROUP_CHANGED" or ev=="PLAYER_TALENT_UPDATE" or ev=="UNIT_DISPLAYPOWER" then
            UI.speedFormEpoch=(UI.speedFormEpoch or 0)+1
        end
        local combat=combatState()
        if combat==false then
            if canOverlay() and not UI.stockMode then
                UI.warmPending=nil;queueStatRepaint()
            else
                warmStats(false)
                if UI.closedProjection then release() end
            end
        elseif combat==true then
            clearWeaponLoad()
            queueStatRepaint()
        end
        return
    end
    if ev=="PLAYER_ENTERING_WORLD" or ev=="ADDON_LOADED" then
        UI.coldCombatPending,UI.coldCombatFallbackAt=nil,nil
        UI.statRepaintPending,UI.statRepaintFallbackAt=nil,nil
        warmStats(true)
    end
    AT.RefreshCharacterStats()
    if ev=="ADDON_LOADED" and combatState()==true and (not UI.panel or UI.nativeRepairWaiting) then
        -- The load notification can precede native show/data population.
        -- One owned next-frame observation, no polling or native refresh.
        local ch,pane=stockPane()
        local o,g=owner()
        if ch and pane and o then
            -- The first receipt may contain only a prefix of the native
            -- categories. One follow-up also covers a populated side panel.
            local paper=_G.PaperDollFrame
            local rows=UI.raw
            local count=type(rows)=="table" and #rows or 0
            local prior=UI.groups
            queueStatWork("coldCombatPending","coldCombatFallbackAt",.12,function()
                local a,b=owner()
                local currentCh,currentPane=stockPane()
                if isEnabled() and combatState()==true and a==o and b==g
                    and currentCh==ch and currentPane==pane and _G.PaperDollFrame==paper
                    and UI.groups==prior then
                    if not prior or not readonlyCombatPane() then refresh(true);return end
                    local data=field(pane,"elementData")
                    if not UI.panel or data~=rows or type(data)=="table" and #data~=count
                        or needsWarmStats() then refresh(true) end
                end
            end)
        end
    end
end

function AT.RefreshCharacterStats()
    if not isEnabled() then
        if eventFrame then
            for ev in pairs(statEvents) do setStatEvent(ev,false) end
            for _,ev in ipairs({"PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","SKILL_LINES_CHANGED",
                "PLAYER_ENTERING_WORLD","GAME_PAD_ACTIVE_CHANGED","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED",
                "ADDON_LOADED","ITEM_DATA_LOAD_RESULT"}) do setStatEvent(ev,false) end
            syncStatScript(nil)
        end
        if AT.db and AT.db.enabled==false and AT.db.characterStatsEdit==true then
            -- A master pause hides the controls without changing a deliberate
            -- Blizzard view choice for this same still-open Character sheet.
            if UI.stockMode and UI.owner and UI.guid then
                UI.pausedStock={owner=UI.owner,guid=UI.guid}
            end
        else
            UI.pausedStock=nil
        end
        UI.owner,UI.guid,UI.edit,UI.stockMode,UI.combatEvent=nil,nil,false,false,nil
        UI.statHistory,UI.warmPending,UI.statRepaintPending,UI.warmFallbackAt,UI.statRepaintFallbackAt=nil,nil,nil,nil,nil
        UI.coldCombatPending,UI.coldCombatFallbackAt=nil,nil
        resetScroll();release()
        return
    end
    if not eventFrame then
        eventFrame=CreateFrame("Frame")
    end
    syncStatScript(event)
    for ev in pairs(statEvents) do setStatEvent(ev,true) end
    for _,ev in ipairs({"PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD",
        "GAME_PAD_ACTIVE_CHANGED","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do setStatEvent(ev,true) end
    setStatEvent("SKILL_LINES_CHANGED",showEquippedSkills())
    if not showEquippedSkills() then clearWeaponLoad() end
    local waitingItem=false
    for _,pending in ipairs(UI.weaponLoad and UI.weaponLoad.pending or {}) do
        if pending.kind~="skill" then waitingItem=true;break end
    end
    setStatEvent("ITEM_DATA_LOAD_RESULT",waitingItem)
    setStatEvent("ADDON_LOADED",not attach())
    local o,g=owner()
    local history=UI.statHistory
    if o and (not history or history.owner~=o or history.guid~=g or not history.latest) then warmStats(true) end
    refresh()
end
