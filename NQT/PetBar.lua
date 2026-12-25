local _,AT=...
local bar,events,listening,anchoredPlate,anchoredToken
local tokenHint,removedPlate,recheck,bootstrapGeneration,cvarRetried
local healthColorCurve,renderStatus,followElapsed,healthElapsed
local refreshOwnHealth,ownHealthReady
local xpListening=false
local masked={}
local stockHooks=setmetatable({},{__mode="k"})
local confirmedToken
local namedDriver,namedElapsed,namedWatchScope
local ownHealthRefresh={}
local namedBars,namedCache={},setmetatable({},{__mode="k"})
local namedMasks,namedHooks,namedWriting={},setmetatable({},{__mode="k"})
local settingMode,leasePending,writing,rangeMode
local modernPetCVar="nameplateShowFriendlyPlayerPets"
local legacyPetCVar="nameplateShowFriendlyPets"
local function read(fn,unit,kind)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,unit)
    if ok and (not issecretvalue or not issecretvalue(value)) and type(value)==kind then return value end
end
local function finite(value)
    return value~=nil and value==value and math.abs(value)<math.huge
end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and (not issecretvalue or not issecretvalue(value)) then return value end
end
local function getPetCVar(key)
    return read(C_CVar and C_CVar.GetCVar or GetCVar,key,"string")
end
local function isCombat()
    return safe(InCombatLockdown)==true
end
local function outdoor()
    local inside=safe(IsInInstance)
    return inside~=true,inside==false
end
local function setPetCVar(key,value)
    if writing then return false end
    writing=true
    safe(C_CVar and C_CVar.SetCVar or SetCVar,key,value)
    writing=nil
    return getPetCVar(key)==value
end
local function syncPetCVar(wanted)
    local db=AT.db
    if not db or writing or wanted==settingMode and not leasePending then return end
    if isCombat() then
        leasePending=true
        if events then events:RegisterEvent("PLAYER_REGEN_ENABLED") end
        return
    end
    leasePending=nil
    settingMode=wanted
    local leased=db.petBarNameplateLease
    if leased==modernPetCVar or leased==legacyPetCVar then
        local current=getPetCVar(leased)
        -- A cold or restricted read is not an external edit. Keep the
        -- exact previous ownership record and retry on a later normal
        -- refresh; never infer the value or write to another category.
        if current~="0" and current~="1" then settingMode=nil;return end
        if current=="0" then db.petBarNameplateLease=nil
        elseif not wanted then
            if setPetCVar(leased,"0") then db.petBarNameplateLease=nil
            elseif getPetCVar(leased)==nil then settingMode=nil end
        end
    end
    if not wanted then return end
    -- Opt into only the companion category: do not change player/NPC plates
    -- or enable the old master switch on clients that require it.
    local key=getPetCVar(modernPetCVar)~=nil and modernPetCVar or legacyPetCVar
    if getPetCVar(key)=="0" and setPetCVar(key,"1") then db.petBarNameplateLease=key end
end
-- There is no pet-only distance knob. Lease the normal maximum only
-- with the player's express opt-in, and never overwrite a later edit.
local function syncNamedRange(wanted)
    local d=AT.db
    if not d or writing or isCombat() then return end
    local key="nameplateMaxDistance"
    local value=tonumber((getPetCVar(key)))
    local lease=d.petBarRangeLease
    if type(lease)~="table" then lease=nil end
    local prior=lease and tonumber(lease.prior)
    local applied=lease and tonumber(lease.applied)
    local validLease=prior and applied and prior>0 and applied>prior and applied<=45
    -- An unreadable native distance cannot establish either restoration
    -- or a later external edit. Keep a valid lease until a readable value
    -- arrives on an ordinary refresh, without forcing the CVar.
    if not value or value~=value or value<=0 or value>=math.huge then
        if not wanted then rangeMode=false end
        if validLease then return end
    end
    local owned=validLease and value==applied
    if not wanted then
        rangeMode=false
        if owned then setPetCVar(key,tostring(prior)) end
        if not owned or tonumber((getPetCVar(key)))==prior then d.petBarRangeLease=nil end
        return
    end
    if rangeMode then return end
    rangeMode=true
    if owned then return end
    d.petBarRangeLease=nil
    if not value or value<=0 or value>=45 then return end
    setPetCVar(key,"45")
    local final=tonumber((getPetCVar(key)))
    if final and final>value and final<=45 then d.petBarRangeLease={prior=value,applied=final} end
end
local function ownsUnit(unit)
    if issecretvalue and issecretvalue(unit) or type(unit)~="string" then return false end
    if unit=="player" or safe(UnitIsUnit,"player",unit)==true then return false end
    if unit=="pet" or safe(UnitIsUnit,"pet",unit)==true then return true end
    local pet=read(UnitGUID,"pet","string")
    return pet~=nil and pet==read(UnitGUID,unit,"string")
end
local function plateToken(frame)
    local token=frame.namePlateUnitToken
    if issecretvalue and issecretvalue(token) then return end
    if type(token)=="string" and token~="" then return token end
    token=frame.unitToken
    if (not issecretvalue or not issecretvalue(token)) and type(token)=="string" and token~="" then return token end
    local stock=frame.UnitFrame
    token=stock and stock.unit
    if (not issecretvalue or not issecretvalue(token)) and type(token)=="string" and token~="" then return token end
end
local function usable(plate)
    return plate and plate~=removedPlate and plate.IsForbidden and safe(plate.IsForbidden,plate)==false
        and safe(plate.IsVisible,plate)==true
end
local function restoreArt(frame)
    local state=masked[frame]
    if not state then return end
    masked[frame]=nil
    if safe(frame.GetAlpha,frame)==0 then safe(frame.SetAlpha,frame,state.alpha) end
end
local function restoreAllArt()
    for frame in pairs(masked) do restoreArt(frame) end
end
local function restorePetLabels()
    for frame,state in pairs(masked) do if state.petLabel then restoreArt(frame) end end
end
local function maskArt(frame,plate,token,petLabel,own)
    if not frame or frame==plate then return end
    local guard=frame
    if petLabel then
        if frame.IsForbidden and safe(frame.IsForbidden,frame)~=false then return end
        guard=safe(frame.GetParent,frame)
    end
    if not guard or safe(guard.IsForbidden,guard)~=false
        or isCombat() and (safe(frame.IsProtected,frame)==true or safe(guard.IsProtected,guard)==true) then return end
    if masked[frame] and masked[frame].token~=token then restoreArt(frame) end
    local alpha=safe(frame.GetAlpha,frame)
    if finite(alpha) and alpha~=0 then
        safe(frame.SetAlpha,frame,0)
        if safe(frame.GetAlpha,frame)==0 then masked[frame]={token=token,alpha=alpha,petLabel=petLabel,own=own,plate=plate,guard=guard} end
    end
    if own and masked[frame] and not stockHooks[frame] and type(hooksecurefunc)=="function" then
        stockHooks[frame]=pcall(hooksecurefunc,frame,"SetAlpha",function(self,value)
            local state=masked[self]
            if not state or not state.own or state.plate~=anchoredPlate or not ownHealthReady
                or not AT.db or AT.db.enabled==false or AT.db.petBarEnabled~=true
                or not outdoor() or not usable(state.plate) or safe(bar and bar.IsShown,bar)~=true
                or (issecretvalue and issecretvalue(value)) or type(value)~="number" or value<=0
                or safe(state.guard.IsForbidden,state.guard)~=false
                or isCombat() and (safe(self.IsProtected,self)==true or safe(state.guard.IsProtected,state.guard)==true)
                or not ownsUnit(confirmedToken(state.plate)) then return end
            state.alpha=value
            safe(self.SetAlpha,self,0)
        end) or nil
    end
end
local function hideStockArt(plate,token)
    if not outdoor() or not usable(plate) then return end
    if type(token)~="string" or (issecretvalue and issecretvalue(token)) then return end
    local frame=plate.UnitFrame
    if frame and namedMasks[frame] then return end
    if frame and masked[frame] and masked[frame].token~=token then restoreArt(frame) end
    local own=ownsUnit(token)
    if not own then
        local guid=read(UnitGUID,token,"string")
        if not ((guid and guid:match("^Pet%-")) or safe(UnitIsOtherPlayersPet,token)==true)
            or safe(UnitIsFriend,"player",token)~=true then return end
    end
    maskArt(frame,plate,token,false,own)
    if own and type(frame)=="table" and safe(frame.IsForbidden,frame)==false then
        -- These stock art branches can fade independently of UnitFrame.
        local function hidePart(part)
            if (not issecretvalue or not issecretvalue(part)) and type(part)=="table" then
                maskArt(part,plate,token,true,true)
            end
        end
        for _,key in ipairs({"name","Name","HealthBar","healthBar","HealthBarsContainer","LevelFrame","PlayerLevelDiffFrame"}) do
            hidePart(frame[key])
        end
        local badge=frame.PlayerLevelDiffFrame
        if (not issecretvalue or not issecretvalue(badge)) and type(badge)=="table"
            and safe(badge.IsForbidden,badge)==false then
            hidePart(badge.playerLevelDiffText)
            hidePart(badge.playerLevelDiffIcon)
        end
    end
    -- Keep Plater's frame alpha under Plater's control. Its recurring plate
    -- updates rewrite that alpha, but leave the individual labels' opacity alone.
    if own and (plate.unitFramePlater or (plate.ActorNameSpecial and plate.ActorTitleSpecial)) then
        maskArt(plate.ActorNameSpecial,plate,token,true,true)
        maskArt(plate.ActorTitleSpecial,plate,token,true,true)
        maskArt(plate.unitName,plate,token,true,true)
    end
end
local function filterExistingPlates()
    local list=C_NamePlate and safe(C_NamePlate.GetNamePlates)
    for _,plate in ipairs(type(list)=="table" and list or {}) do
        if usable(plate) then
            local token=plateToken(plate)
            if not ownsUnit(token) then hideStockArt(plate,token) end
        end
    end
end
-- Resolve stock nameplates even before their Lua unit fields populate.
-- Only the exact client lookup (never frame position or a name match) can
-- stand in for missing identity. A contradictory owner always wins.
confirmedToken=function(plate)
    if not plate then return end
    local token=plateToken(plate)
    if token then return ownsUnit(token) and token or nil end
    if ownsUnit(tokenHint) and safe(C_NamePlate.GetNamePlateForUnit,tokenHint)==plate then return tokenHint end
    if outdoor() and safe(C_NamePlate.GetNamePlateForUnit,"pet")==plate then return "pet" end
end
local function petPlate()
    if not C_NamePlate then return end
    local plate=safe(C_NamePlate.GetNamePlateForUnit,"pet")
    if usable(plate) then
        local token=confirmedToken(plate)
        if token then return plate,token end
    end
    if ownsUnit(tokenHint) then
        plate=safe(C_NamePlate.GetNamePlateForUnit,tokenHint)
        if usable(plate) then
            local token=confirmedToken(plate)
            if token then return plate,token end
        end
    end
    local list=safe(C_NamePlate.GetNamePlates)
    for _,candidate in ipairs(type(list)=="table" and list or {}) do
        if usable(candidate) then
            local token=plateToken(candidate)
            if token and ownsUnit(token) then return candidate,token end
        end
    end
end
-- Restrict to known friendly-target cleanses, never offensive purges or self cleanses.
local spells={{527,"Magic"},{988,"Magic"},{528,"Disease"},{552,"Disease"},
    {1152,"Poison","Disease"},{4987,"Magic","Poison","Disease"},{475,"Curse"},
    {2782,"Curse"},{8946,"Poison"},{2893,"Poison"},{526,"Poison"},{2870,"Disease"}}
local known,ownMend
local function learned(id)
    return safe(IsPlayerSpell,id)==true or safe(IsSpellKnown,id)==true or safe(C_SpellBook and C_SpellBook.IsSpellKnown,id,Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player)==true
end
local mendTypes={Poison=true,Magic=true,Disease=true,Curse=true}
local function public(v) return not issecretvalue or not issecretvalue(v) end
-- Blizzard 71619 secret predicates must be checked before reading an aura.
-- A pcall around a forbidden aura read does not prevent LUA_WARNING/taint.
local function auraAllowed(predicate,...)
    local secrets=C_Secrets
    if not secrets then
        local build=safe(function() local _,b=GetBuildInfo();return b end)
        return not (tonumber(build) and tonumber(build)>=71542)
    end
    if safe(secrets.HasSecretRestrictions)==false then return true end
    if safe(secrets.ShouldAurasBeSecret)~=false then return false end
    return safe(secrets[predicate],...)==false
end
local function getIcon(unit)
    if not known then
        known={}
        ownMend=learned(136) and (learned(19572) or learned(19573))
        for _,s in ipairs(spells) do
            if learned(s[1]) then
                for i=2,#s do known[s[i]]=true end
            end
        end
    end
    local chanceOnly=unit=="pet" and ownMend
    if not next(known) and not chanceOnly then return end
    for i=1,40 do
        local icon,kind
        local filter=chanceOnly and "HARMFUL" or "HARMFUL|RAID"
        if not auraAllowed("ShouldUnitAuraIndexBeSecret",unit,i,filter) then return end
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local a=safe(C_UnitAuras.GetAuraDataByIndex,unit,i,filter)
            if not public(a) or type(a)~="table" then return end
            icon,kind=a.icon,a.dispelName
        elseif UnitDebuff then
            local n,b,c,d,e=UnitDebuff(unit,i,not chanceOnly and "RAID" or nil)
            if not public(n) or not n then return end
            if public(d) and type(d)=="string" then icon,kind=b,d else icon,kind=c,e end
        else return end
        if public(kind) and type(kind)=="string" and (known[kind] or chanceOnly and mendTypes[kind]) and public(icon) and
            (type(icon)=="number" and icon>0 or type(icon)=="string" and icon~="") then return icon end
    end
end
local function paintDispel(display,unit)
    if not display then return end
    local icon=unit and safe(getIcon,unit)
    if not icon then if display.dispel then display.dispel:Hide() end;return end
    if not display.dispel then
        display.dispel=display:CreateTexture(nil,"OVERLAY")
        display.dispel:SetPoint("BOTTOM",display.petName,"TOP",0,2)
    end
    local size=math.min(24,math.max(14,(display.petHeight or 8)+9))
    display.dispel:SetSize(size,size);display.dispel:SetTexture(icon);display.dispel:Show()
end
local function detach()
    restorePetLabels()
    if not bar then return end
    paintDispel(bar,nil)
    if bar.xp then bar.xp:Hide() end
    bar:Hide()
    if anchoredPlate then
        bar:ClearAllPoints()
        events:SetScript("OnUpdate",nil)
    end
    anchoredPlate,anchoredToken,ownHealthReady=nil,nil,nil
end
local function createBar()
    local bar=CreateFrame("StatusBar",nil,UIParent)
    bar:SetFrameStrata("MEDIUM")
    bar:SetSize(74,8)
    bar:SetMinMaxValues(0,100)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:EnableMouse(false)
    local bg=bar:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(bar);bg:SetColorTexture(.035,.045,.04,.88)
    bar.edge={}
    local function edge(a,b,horizontal)
        local line=bar:CreateTexture(nil,"OVERLAY")
        line:SetPoint(a,bar,a);line:SetPoint(b,bar,b)
        if horizontal then line:SetHeight(1) else line:SetWidth(1) end
        bar.edge[#bar.edge+1]=line
    end
    edge("TOPLEFT","TOPRIGHT",true)
    edge("BOTTOMLEFT","BOTTOMRIGHT",true)
    edge("TOPLEFT","BOTTOMLEFT",false)
    edge("TOPRIGHT","BOTTOMRIGHT",false)
    local label=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    label:SetPoint("CENTER")
    label:SetShadowOffset(1,-1)
    local face=label:GetFont()
    if face then label:SetFont(face,8,"OUTLINE") end
    bar.label=label
    local name=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    name:SetPoint("BOTTOM",bar,"TOP",0,3)
    name:SetShadowOffset(1,-1)
    if face then name:SetFont(face,11,"OUTLINE") end
    bar.petName=name
    bar:Hide()
    return bar
end
local function wantsPetXP()
    if AT.db.hunterPetXP~=true or type(GetPetExperience)~="function" or type(UnitClass)~="function" then return false end
    local ok,_,class=pcall(UnitClass,"player")
    return ok and (not issecretvalue or not issecretvalue(class)) and class=="HUNTER"
end
local function refreshPetXP()
    if not bar then return end
    local xp=bar.xp
    local ok,current,needed
    if xpListening and anchoredPlate then ok,current,needed=pcall(GetPetExperience) end
    if not ok or (issecretvalue and (issecretvalue(current) or issecretvalue(needed)))
        or type(current)~="number" or type(needed)~="number"
        or not finite(current) or not finite(needed) or current<0 or needed<=0 then
        if xp then xp:Hide() end
        return
    end
    if not xp then
        xp=CreateFrame("StatusBar",nil,bar)
        xp:SetPoint("TOPLEFT",bar,"BOTTOMLEFT",0,-2)
        xp:SetPoint("TOPRIGHT",bar,"BOTTOMRIGHT",0,-2)
        xp:SetHeight(3)
        xp:EnableMouse(false)
        xp:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        xp:SetStatusBarColor(.19,.60,1)
        local bg=xp:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(xp)
        bg:SetColorTexture(.04,.10,.20,.92)
        bar.xp=xp
    end
    xp:SetMinMaxValues(0,needed)
    xp:SetValue(math.min(current,needed))
    xp:Show()
end
local function screenAnchor(plate,display)
    display=display or bar
    if not usable(plate) then return false end
    local x,y=safe(plate.GetCenter,plate),safe(plate.GetTop,plate)
    local scale,root=safe(plate.GetEffectiveScale,plate),safe(UIParent.GetEffectiveScale,UIParent)
    local w,h=safe(UIParent.GetWidth,UIParent),safe(UIParent.GetHeight,UIParent)
    if not (finite(x) and finite(y) and finite(scale) and scale>0 and finite(root) and root>0
        and finite(w) and finite(h)) then return false end
    x,y=x*scale/root,y*scale/root+3
    if x<0 or x>w or y<0 or y>h then return false end
    display:ClearAllPoints()
    display:SetPoint("BOTTOM",UIParent,"BOTTOMLEFT",x,y)
    return true
end
local function bindToPlate(plate,token)
    if anchoredPlate==plate then anchoredToken=token;return true end
    detach()
    -- A UIParent child cannot inherit the stock nameplate's hidden art.
    local followsCoordinates=screenAnchor(plate)
    if not followsCoordinates and not pcall(bar.SetPoint,bar,"BOTTOM",plate,"TOP",0,2) then return false end
    followElapsed,healthElapsed,ownHealthReady=0,0,nil
    events:SetScript("OnUpdate",function(_,dt)
        followElapsed,healthElapsed=followElapsed+dt,healthElapsed+dt
        if followElapsed<.04 then return end
        followElapsed=0
        local currentToken=usable(plate) and confirmedToken(plate)
        if not usable(plate) or not ownsUnit(currentToken) then
            if not outdoor() then AT.RefreshPetBar()
            else bar:Hide();restorePetLabels() end
        elseif not followsCoordinates or screenAnchor(plate) then
            -- Keep health fresh even when the pet-token event is missed.
            if healthElapsed>=.16 then
                healthElapsed=0
                local wasReady=ownHealthReady
                local ready=refreshOwnHealth()
                if ready then
                    if not wasReady then bar.petName:SetText(read(UnitName,"pet","string") or "") end
                    -- A still-healthy bar also needs to reclaim stock art
                    -- after WoW refreshes opacity or swaps a child region.
                    hideStockArt(plate,currentToken)
                elseif wasReady then
                    restorePetLabels()
                end
            end
            if ownHealthReady then bar:Show() else bar:Hide() end
        else bar:Hide() end
    end)
    anchoredPlate,anchoredToken=plate,token
    return true
end
local function applyAppearance(display)
    local d=AT.db or {}
    local w=math.floor(math.max(32,math.min(160,tonumber(d.petBarWidth) or 74))+.5)
    local h=math.floor(math.max(4,math.min(24,tonumber(d.petBarHeight) or 8))+.5)
    if display.petWidth~=w or display.petHeight~=h then
        display:SetSize(w,h)
        display.petWidth,display.petHeight=w,h
    end
    return d.petBarShowPercent~=false
end
local paintPublicPercent
local function paintNativeHealth(display,unit,showPercent)
    if type(UnitHealthPercent)~="function" or not CurveConstants or not CurveConstants.ScaleTo100 then return false end
    local ok,percent=pcall(UnitHealthPercent,unit,false,CurveConstants.ScaleTo100)
    if not ok then return false end
    if not (issecretvalue and issecretvalue(percent)) then
        return type(percent)=="number" and finite(percent) and paintPublicPercent(display,percent,showPercent)
    end
    -- Color and numeric display are independent; a curve failure is not
    -- a reason to retain a stale health value.
    if not pcall(display.SetValue,display,percent) then return false end
    if not showPercent or not pcall(display.label.SetFormattedText,display.label,"%.0f%%",percent) then display.label:SetText("") end
    local colorOK=pcall(function()
        if not healthColorCurve then
            local curve=C_CurveUtil.CreateColorCurve()
            curve:SetType(Enum.LuaCurveType.Step)
            curve:AddPoint(0,CreateColor(.79,.12,.16,1))
            curve:AddPoint(.5,CreateColor(.19,1,.20,1))
            healthColorCurve=curve
        end
        -- Use the client display surfaces without converting restricted values in Lua.
        local color=UnitHealthPercent(unit,false,healthColorCurve)
        display:SetStatusBarColor(color:GetRGBA())
        local r,g,b,a=color:GetRGBA()
        for _,edge in ipairs(display.edge) do pcall(edge.SetColorTexture,edge,r,g,b,a) end
    end)
    if not colorOK then
        display:SetStatusBarColor(.67,.67,.67)
        for _,edge in ipairs(display.edge) do edge:SetColorTexture(.48,.48,.48,.95) end
    end
    return true
end
paintPublicPercent=function(display,percent,showPercent)
    percent=math.max(0,math.min(100,percent))
    local low=percent<50
    if low then display:SetStatusBarColor(.79,.12,.16)
    else display:SetStatusBarColor(.19,1,.20) end
    for _,edge in ipairs(display.edge) do
        if low then edge:SetColorTexture(.85,.26,.27,.95)
        else edge:SetColorTexture(.26,.51,.37,.95) end
    end
    display:SetValue(percent)
    display.label:SetText(showPercent and ("%d%%"):format(math.floor(percent)) or "")
    return true
end
local function paintHealth(display,unit,health,maximum)
    local showPercent=applyAppearance(display)
    if finite(health) and finite(maximum) and maximum>0 then
        return paintPublicPercent(display,100*(math.max(0,math.min(maximum,health))/maximum),showPercent)
    end
    return paintNativeHealth(display,unit,showPercent)
end
refreshOwnHealth=function()
    local health=read(UnitHealth,"pet","number")
    local maximum=read(UnitHealthMax,"pet","number")
    ownHealthReady=paintHealth(bar,"pet",health,maximum)==true
    renderStatus=not ownHealthReady and "WoW did not supply a displayable health value" or nil
    return ownHealthReady,finite(health) and finite(maximum) and maximum>0
end

local function nameKey(s)
    if type(s)~="string" or (issecretvalue and issecretvalue(s)) then return end
    s=s:match("^%s*(.-)%s*$")
    if s~="" and #s<=64 and not s:find("[%c|]") then return (strlower or string.lower)(s) end
end
local function nameList(raw)
    local found,names={},{}
    if type(raw)~="string" then return found,names end
    for part in raw:sub(1,800):gmatch("[^,]+") do
        local key=nameKey(part)
        if key and not found[key] then
            names[#names+1]=part:match("^%s*(.-)%s*$")
            found[key]=true
            if #names==12 then break end
        end
    end
    return found,names
end
function AT.GetFriendlyPetBarCount()
    local _,list=nameList(AT.db and AT.db.petBarFriendlyNames)
    return #list
end
function AT.SetFriendlyPetBarNames(raw,append)
    if append then raw=(AT.db.petBarFriendlyNames or "")..","..(type(raw)=="string" and raw or "") end
    local _,names=nameList(raw)
    AT.db.petBarFriendlyNames=table.concat(names,", ")
    AT.RefreshPetBar()
    return AT.db.petBarFriendlyNames
end
local namesWanted={}
local function matchNamed(token,plate)
    if not usable(plate) or plateToken(plate)~=token or ownsUnit(token)
        or safe(UnitIsPlayer,token)==true or safe(UnitCanAttack,"player",token)==true
        or safe(UnitIsFriend,"player",token)~=true then return end
    local guid=read(UnitGUID,token,"string")
    if not (safe(UnitIsOtherPlayersPet,token)==true or guid and guid:match("^Pet%-")) then return end
    if safe(C_NamePlate.GetNamePlateForUnit,token)~=plate then return end
    local name=read(UnitName,token,"string")
    local key=nameKey(name)
    if key and namesWanted[key] then return name end
end
local function allowNamedArt(region,plate)
    if (issecretvalue and issecretvalue(region)) or type(region)~="table" or region==plate
        or type(region.SetAlpha)~="function" then return false end
    if region.IsForbidden then return safe(region.IsForbidden,region)==false end
    local parent=safe(region.GetParent,region)
    return parent and safe(parent.IsForbidden,parent)==false
end
local function writeNamedAlpha(region,value)
    namedWriting=region
    safe(region.SetAlpha,region,value)
    namedWriting=nil
end
local function releaseNamedArt(region,state)
    if namedMasks[region]~=state then return end
    namedMasks[region]=nil
    state.entry.art[region]=nil
    if allowNamedArt(region,state.entry.plate) and safe(region.GetAlpha,region)==0 then
        writeNamedAlpha(region,state.alpha)
    end
end
local function releaseNamedArts(entry)
    for region,state in pairs(entry.art) do releaseNamedArt(region,state) end
end
local function hideNamedArt(entry,region)
    if not allowNamedArt(region,entry.plate) then return end
    local s=namedMasks[region]
    if s and s.entry~=entry then releaseNamedArt(region,s);s=nil end
    local alpha=safe(region.GetAlpha,region)
    if not finite(alpha) then return end
    local inherited=masked[region]
    if inherited and inherited.token==entry.token then
        masked[region]=nil
        alpha=alpha==0 and inherited.alpha or alpha
    end
    if not s then
        s={entry=entry,alpha=alpha}
        entry.art[region],namedMasks[region]=s,s
    elseif alpha>0 then s.alpha=alpha end
    if safe(region.GetAlpha,region)~=0 then writeNamedAlpha(region,0) end
    if hooksecurefunc and not namedHooks[region] then
        namedHooks[region]=pcall(hooksecurefunc,region,"SetAlpha",function(self,newAlpha)
            local state=namedMasks[self]
            if namedWriting==self or not state or (issecretvalue and issecretvalue(newAlpha))
                or type(newAlpha)~="number" or not finite(newAlpha) or newAlpha<=0 then return end
            local owner=state.entry
            if not matchNamed(owner.token,owner.plate) then return end
            state.alpha=newAlpha
            writeNamedAlpha(self,0)
        end) or nil
    end
end
local function replaceNamedArt(entry)
    if not outdoor() then releaseNamedArts(entry);return end
    local p=entry.plate
    local stock,custom=p.UnitFrame,p.unitFramePlater
    if issecretvalue and issecretvalue(custom) then custom=nil end
    if (not issecretvalue or not issecretvalue(stock)) and stock~=custom then hideNamedArt(entry,stock) end
    -- Leave the native anchor and Plater's parent opacity alone. Only cover
    -- the attached health/name/level art for this exact matching pet.
    hideNamedArt(entry,p.ActorNameSpecial)
    hideNamedArt(entry,p.ActorTitleSpecial)
    hideNamedArt(entry,p.unitName)
    if (not issecretvalue or not issecretvalue(custom)) and type(custom)=="table" then
        hideNamedArt(entry,custom.healthBar)
        hideNamedArt(entry,custom.HealthBar)
        hideNamedArt(entry,custom.ActorNameSpecial)
        hideNamedArt(entry,custom.ActorTitleSpecial)
        hideNamedArt(entry,custom.unitName)
        hideNamedArt(entry,custom.nameText)
        hideNamedArt(entry,custom.actorLevel)
    end
end
local function dropNamed(plate)
    local entry=namedBars[plate]
    if not entry then return end
    namedBars[plate]=nil
    releaseNamedArts(entry)
    paintDispel(entry.display,nil)
    entry.display:Hide()
    entry.display:ClearAllPoints()
end
local function updateNamed(token,plate)
    local name=matchNamed(token,plate)
    if not name then dropNamed(plate);return end
    local e=namedBars[plate]
    if not e or e.token~=token then
        dropNamed(plate)
        local display=namedCache[plate]
        if not display then
            local ok,newBar=pcall(createBar)
            if not ok then return end
            display=newBar
            namedCache[plate]=display
        end
        e={display=display,token=token,plate=plate,art={}}
        namedBars[plate]=e
    end
    local d=e.display
    if not screenAnchor(plate,d) then
        if e.screen~=false then
            d:ClearAllPoints()
            if not pcall(d.SetPoint,d,"BOTTOM",plate,"TOP",0,2) then releaseNamedArts(e);d:Hide();return end
            e.screen=false
        end
    else e.screen=true end
    if not paintHealth(d,token,read(UnitHealth,token,"number"),read(UnitHealthMax,token,"number")) then releaseNamedArts(e);d:Hide();return end
    if e.name~=name then d.petName:SetText(name);e.name=name;paintDispel(d,token) end
    replaceNamedArt(e)
    d:Show()
end
-- Only a successfully scanned, currently armed named observer can stand
-- in for an unrelated own-health refresh. Options and lifecycle events
-- still take the full synchronous path.
local function namedWatchCurrent(scope)
    local api,db,owner=C_NamePlate,AT.db,AT.char
    return scope and public(api) and type(api)=="table" and rawequal(api,scope.api)
        and rawequal(api.GetNamePlates,scope.list) and rawequal(api.GetNamePlateForUnit,scope.byUnit)
        and rawequal(UnitGUID,scope.guid) and rawequal(UnitName,scope.name) and rawequal(UnitIsUnit,scope.unit)
        and public(db) and type(db)=="table" and rawequal(db,scope.db)
        and public(owner) and type(owner)=="table" and rawequal(owner,scope.owner)
        and public(db.petBarFriendlyNames) and db.petBarFriendlyNames==scope.names
        and public(db.petBarWidth) and db.petBarWidth==scope.width
        and public(db.petBarHeight) and db.petBarHeight==scope.height
        and public(db.petBarShowPercent) and db.petBarShowPercent==scope.percent
        and public(db.petBarExtendedRange) and db.petBarExtendedRange==scope.extended
end
local function syncNamed(wanted)
    namedWatchScope=nil
    if not wanted then
        for plate in pairs(namedBars) do dropNamed(plate) end
        if namedDriver then namedDriver:UnregisterAllEvents();namedDriver:SetScript("OnUpdate",nil) end
        return
    end
    if not namedDriver then
        namedDriver=CreateFrame("Frame")
        namedDriver:SetScript("OnEvent",function(_,event,token)
            if type(token)~="string" or issecretvalue and issecretvalue(token) then return end
            if event=="NAME_PLATE_UNIT_REMOVED" then
                for plate,e in pairs(namedBars) do if e.token==token then dropNamed(plate) end end
            else
                local p=safe(C_NamePlate.GetNamePlateForUnit,token)
                if p then updateNamed(token,p) end
            end
        end)
    end
    namedDriver:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    namedDriver:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    local function scan()
        local list=safe(C_NamePlate.GetNamePlates)
        local seen={}
        if type(list)=="table" then
            for _,plate in ipairs(list) do
                if usable(plate) then
                    local token=plateToken(plate)
                    if token then seen[plate]=true;updateNamed(token,plate) end
                end
            end
        end
        for plate in pairs(namedBars) do if not seen[plate] then dropNamed(plate) end end
        if type(list)~="table" then namedWatchScope=nil;return end
        return true
    end
    namedElapsed=0
    namedDriver:SetScript("OnUpdate",function(_,dt)
        namedElapsed=namedElapsed+dt
        if namedElapsed>=.12 then namedElapsed=0;scan() end
    end)
    if scan() then
        local api,db,owner=C_NamePlate,AT.db,AT.char
        if public(api) and type(api)=="table" and public(owner) and type(owner)=="table"
            and type(api.GetNamePlates)=="function" and type(api.GetNamePlateForUnit)=="function"
            and public(db.petBarFriendlyNames) and type(db.petBarFriendlyNames)=="string"
            and public(db.petBarWidth) and public(db.petBarHeight)
            and public(db.petBarShowPercent) and public(db.petBarExtendedRange) then
            namedWatchScope={api=api,list=api.GetNamePlates,byUnit=api.GetNamePlateForUnit,
                guid=UnitGUID,name=UnitName,unit=UnitIsUnit,db=db,owner=owner,names=db.petBarFriendlyNames,
                width=db.petBarWidth,height=db.petBarHeight,percent=db.petBarShowPercent,extended=db.petBarExtendedRange}
        end
    end
end

local function scheduleBootstrap()
    if not (C_Timer and C_Timer.After and AT.db and AT.db.enabled~=false and (AT.db.petBarEnabled==true or next(namesWanted))) then return end
    local generation=(bootstrapGeneration or 0)+1
    bootstrapGeneration=generation
    for _,delay in ipairs({.15,.6,1.5,4}) do
        C_Timer.After(delay,function()
            if bootstrapGeneration~=generation or not AT.db or AT.db.enabled==false or (AT.db.petBarEnabled~=true and not next(namesWanted)) then return end
            -- Other nameplate addons can apply their saved CVars after PLAYER_ENTERING_WORLD.
            if outdoor() and (read(UnitExists,"pet","boolean")==true or next(namesWanted))
                and (getPetCVar(modernPetCVar) or getPetCVar(legacyPetCVar))=="0" then settingMode=nil end
            AT.RefreshPetBar()
        end)
    end
end
local function petEvent(_,event,unit)
    if writing then return end
    if event=="UNIT_AURA" then
        if not public(unit) or type(unit)~="string" then return end
        if anchoredPlate and (unit=="pet" or unit==anchoredToken) then paintDispel(bar,"pet") end
        for _,e in pairs(namedBars) do
            if unit==e.token or safe(UnitIsUnit,unit,e.token) then paintDispel(e.display,e.token) end
        end
        return
    elseif event=="SPELLS_CHANGED" or event=="PLAYER_TALENT_UPDATE" or event=="ACTIVE_TALENT_GROUP_CHANGED" then
        known=nil
        if anchoredPlate then paintDispel(bar,"pet") end
        for _,e in pairs(namedBars) do paintDispel(e.display,e.token) end
        return
    elseif event=="CVAR_UPDATE" then
        if type(unit)=="string" and (not issecretvalue or not issecretvalue(unit)) then
            local key=unit:lower()
            if not cvarRetried and (key==modernPetCVar:lower() or key==legacyPetCVar:lower()) and getPetCVar(unit)=="0" then
                cvarRetried=true
                settingMode=nil
                scheduleBootstrap()
            end
        end
        return
    elseif event=="PLAYER_LOGOUT" then
        bootstrapGeneration=nil
        syncPetCVar(false)
        syncNamedRange(false)
        syncNamed(false)
        restoreAllArt()
        return
    elseif event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_REGEN_DISABLED" then
        AT.RefreshPetBar()
        return
    elseif event=="NAME_PLATE_UNIT_ADDED" then
        if not ownsUnit(unit) then
            if AT.db.petBarEnabled==true and C_NamePlate and read(UnitExists,"pet","boolean")==true then
                local candidate=safe(C_NamePlate.GetNamePlateForUnit,unit)
                if usable(candidate) and confirmedToken(candidate) then
                    AT.RefreshPetBar()
                else
                    hideStockArt(candidate,unit)
                end
            end
            return
        end
        tokenHint,removedPlate=unit,nil
        AT.RefreshPetBar()
        if not anchoredPlate and not recheck and C_Timer and C_Timer.After then
            recheck=true
            C_Timer.After(0,function() recheck=nil;AT.RefreshPetBar() end)
        end
    elseif event=="NAME_PLATE_UNIT_REMOVED" then
        for frame,state in pairs(masked) do if state.token==unit then restoreArt(frame) end end
        if unit==anchoredToken or unit==tokenHint or ownsUnit(unit)
            or anchoredToken=="pet" and not confirmedToken(anchoredPlate) then
            if anchoredPlate and anchoredToken=="pet" then restoreArt(anchoredPlate.UnitFrame) end
            removedPlate,tokenHint=anchoredPlate,nil
            detach()
            if not outdoor() then AT.RefreshPetBar() end
        end
    elseif event=="UNIT_PET_EXPERIENCE" then
        refreshPetXP()
    elseif event=="PLAYER_ENTERING_WORLD" or event=="UNIT_PET" and unit=="player" then
        tokenHint,removedPlate,cvarRetried=nil,nil,nil
        detach()
        restoreAllArt()
        AT.RefreshPetBar()
        if AT.db.petBarEnabled==true and outdoor() and read(UnitExists,"pet","boolean")==true then filterExistingPlates() end
        scheduleBootstrap()
    elseif (event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_NAME_UPDATE") and unit=="pet" then
        AT.RefreshPetBar(event~="UNIT_NAME_UPDATE" and ownHealthRefresh or nil)
    end
end
function AT.RefreshPetBar(reason)
    if not events or writing then return end
    local addonEnabled=AT.db and AT.db.enabled~=false
    local enabled=addonEnabled and AT.db.petBarEnabled==true
    local wantXP=enabled and wantsPetXP() or false
    if wantXP~=xpListening then
        xpListening=wantXP
        if wantXP then events:RegisterEvent("UNIT_PET_EXPERIENCE")
        else events:UnregisterEvent("UNIT_PET_EXPERIENCE");if bar and bar.xp then bar.xp:Hide() end end
    end
    namesWanted=nameList(addonEnabled and AT.db.petBarFriendlyNames)
    local named=next(namesWanted)~=nil and C_NamePlate~=nil
    -- The native pet category is not a substitute for an inaccessible
    -- overhead bar in instances. Release only the setting NQT enabled.
    local isOutdoor,knownOutdoor
    if enabled then isOutdoor,knownOutdoor=outdoor() end
    local ownWanted=isOutdoor and read(UnitExists,"pet","boolean")==true or false
    syncPetCVar(ownWanted or named and outdoor())
    syncNamedRange(named and outdoor() and AT.db.petBarExtendedRange==true)
    local scope=reason==ownHealthRefresh and ownWanted and knownOutdoor and named and ownHealthReady
        and anchoredPlate and not namedBars[anchoredPlate] and public(anchoredToken)
        and type(anchoredToken)=="string" and anchoredToken~="pet" and namedWatchScope
    local deferNamed=scope and namedWatchCurrent(scope)
    if not deferNamed then syncNamed(named) end
    if not ownWanted then restoreAllArt() end
    if not enabled and not named then
        bootstrapGeneration=(bootstrapGeneration or 0)+1
        if not leasePending and not (AT.db and AT.db.petBarRangeLease and isCombat()) then events:UnregisterAllEvents();listening=nil end
        detach()
        tokenHint,removedPlate,cvarRetried=nil,nil,nil
        return
    end
    if not listening then
        events:RegisterEvent("UNIT_AURA")
        events:RegisterEvent("SPELLS_CHANGED")
        pcall(events.RegisterEvent,events,"PLAYER_TALENT_UPDATE")
        pcall(events.RegisterEvent,events,"ACTIVE_TALENT_GROUP_CHANGED")
        events:RegisterEvent("PLAYER_ENTERING_WORLD")
        events:RegisterEvent("PLAYER_LOGOUT")
        events:RegisterEvent("CVAR_UPDATE")
        events:RegisterEvent("PLAYER_REGEN_ENABLED")
        events:RegisterEvent("PLAYER_REGEN_DISABLED")
        events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
        events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
        events:RegisterUnitEvent("UNIT_PET","player")
        events:RegisterUnitEvent("UNIT_NAME_UPDATE","pet")
        events:RegisterUnitEvent("UNIT_HEALTH","pet")
        events:RegisterUnitEvent("UNIT_MAXHEALTH","pet")
        listening=true
        if ownWanted then filterExistingPlates() end
    end
    if not enabled or read(UnitExists,"pet","boolean")~=true then
        if deferNamed then syncNamed(named) end
        detach()
        return
    end
    local plate,token=petPlate()
    if deferNamed and (plate~=anchoredPlate or token~=anchoredToken or not namedWatchCurrent(scope)) then
        syncNamed(named)
        deferNamed=nil
    end
    if not plate then detach();return end
    if not bar then
        local ok,made=pcall(createBar)
        if not ok then renderStatus="could not create the bar";return end
        bar=made
    end
    if not bindToPlate(plate,token) then renderStatus="could not position the bar";return end
    refreshPetXP()
    local healthReady,publicHealth=refreshOwnHealth()
    if deferNamed and (not publicHealth or not namedWatchCurrent(scope)) then syncNamed(named) end
    if not healthReady then
        bar:Hide()
        restorePetLabels()
        return
    end
    bar.petName:SetText(read(UnitName,"pet","string") or "")
    paintDispel(bar,"pet")
    hideStockArt(plate,token or "pet")
    renderStatus=nil
    bar:Show()
end
local function statusText()
    if not AT.db or AT.db.enabled==false or AT.db.petBarEnabled~=true then return "off in Classes > Smart Buff" end
    if read(UnitExists,"pet","boolean")~=true then return "no active pet" end
    -- Never substitute a stationary HUD or an unverified world anchor.
    local category=getPetCVar(modernPetCVar) or getPetCVar(legacyPetCVar)
    local plate=petPlate()
    if not plate then
        return "friendly pet category: "..(category or "not exposed").."; no usable pet nameplate"
    end
    if renderStatus then return "pet nameplate found; "..renderStatus end
    return safe(bar and bar.IsVisible,bar)==true and "visible" or "pet nameplate found; bar not visible"
end
function AT.InitPetBar()
    if events or not CreateFrame or not UIParent then return end
    events=CreateFrame("Frame")
    events:SetScript("OnEvent",petEvent)
    if type(SlashCmdList)=="table" then
        SLASH_NQTPETBAR1="/nqtpet"
        SlashCmdList.NQTPETBAR=function() print("NQT Pet Bar: "..statusText()) end
    end
    AT.RefreshPetBar()
    scheduleBootstrap()
end
