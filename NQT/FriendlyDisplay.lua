local _,AT=...
local nameplate=C_NamePlate
local current,visual,mask={},{},setmetatable({},{__mode="k"})
local hooks=setmetatable({},{__mode="k"})
local pools=setmetatable({},{__mode="k"})
local eventFrame,elapsed,writing,leasing,rangeActive,enemyNameActive
local pollPlates, polling
local events={}
local function setEvent(event, enabled)
    if enabled and not events[event] then
        local ok = pcall(eventFrame.RegisterEvent,eventFrame,event)
        if ok then events[event]=true end
    elseif not enabled and events[event] and eventFrame.UnregisterEvent then
        pcall(eventFrame.UnregisterEvent,eventFrame,event)
        events[event]=nil
    end
end
local function syncPlatePoll()
    if not eventFrame or not pollPlates then return end
    local want=next(current)~=nil
    if want~=polling then
        polling=want
        elapsed=0
        eventFrame:SetScript("OnUpdate",want and pollPlates or nil)
    end
end
local enemyNameKey="UnitNameEnemyPlayerName"
local friendlyPlayerKey="nameplateShowFriendlyPlayers"
local neutralPlateActive
local retries,retrySerial={},0
local key,rangeKey="nameplateShowFriends","nameplatePlayerMaxDistance"
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b=pcall(fn,...)
    if ok then
        if not plain(a) then a=nil end
        if not plain(b) then b=nil end
        return a,b
    end
end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,a=pcall(fn,...)
    if ok and plain(a) then return a end
end
local function finite(v) return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
local function friendOn()
    local d=AT.db
    return d and d.enabled~=false and (d.friendlyNames==true or d.friendlyBars==true)
end
local function enemyOn()
    local d=AT.db
    return d and d.enabled~=false and d.enemyPlayerNames==true
end
local function token(unit)
    return plain(unit) and type(unit)=="string" and unit:match("^nameplate%d+$")~=nil
end
local function outdoor() return safe(IsInInstance)==false end
local function enemyArea()
    local inside,kind=call(IsInInstance)
    return inside==false or (inside==true and (kind=="pvp" or kind=="arena"))
end
local function modifiable(plate)
    return plain(plate) and type(plate)=="table" and safe(plate.IsForbidden,plate)==false
end
local function available(plate)
    return modifiable(plate) and (not plate.IsVisible or safe(plate.IsVisible,plate)==true)
end
local function friendly(u)
    return token(u) and safe(UnitExists,u)==true and safe(UnitIsPlayer,u)==true
        and safe(UnitIsUnit,u,"player")~=true and safe(UnitIsFriend,"player",u)==true
        and safe(UnitCanAttack,"player",u)~=true
end
local function eligiblePlayer(u)
    return safe(UnitExists,u)==true and safe(UnitIsPlayer,u)==true and safe(UnitIsUnit,u,"player")~=true
end
local raceFaction={
    Human="Alliance",Dwarf="Alliance",NightElf="Alliance",Gnome="Alliance",
    Orc="Horde",Scourge="Horde",Tauren="Horde",Troll="Horde",
}
local function faction(u)
    local side=safe(UnitFactionGroup,u)
    if side=="Alliance" or side=="Horde" then return side end
    -- Unflagged overworld tokens can lack the faction query while still
    -- reporting their playable race. Use only faction-locked Forever races,
    -- and never make that inference in a battleground, arena, or dungeon.
    if outdoor() and (u=="player" or eligiblePlayer(u)) then
        local _,race=call(UnitRace,u)
        return raceFaction[race]
    end
end
local function otherFaction(u)
    local mine,theirs=faction("player"),faction(u)
    return mine~=nil and theirs~=nil and mine~=theirs
end
local function enemyPlayer(u)
    if not eligiblePlayer(u) or safe(UnitInParty,u)==true or safe(UnitInRaid,u) then return false end
    if otherFaction(u) then return true end
    return safe(UnitIsFriend,"player",u)~=true
        and (safe(UnitCanAttack,"player",u)==true or safe(UnitIsEnemy,"player",u)==true)
end
local function enemySource(u,plate)
    if enemyPlayer(u) then return u end
    if not available(plate) then return end
    -- A yellow-name plate can have incomplete data on its nameplate token.
    -- Only use an alternate public token if WoW maps it to this exact plate.
    local plateIsPlayer=safe(UnitIsPlayer,u)
    if plateIsPlayer==false and safe(UnitExists,u)==true then return end
    for _,candidate in ipairs({"target","mouseover"}) do
        if (safe(nameplate.GetNamePlateForUnit,candidate)==plate or safe(UnitIsUnit,u,candidate)==true)
            and enemyPlayer(candidate) then return candidate end
    end
end
local function mode(u,plate)
    if not token(u) then return end
    if enemyOn() and enemyArea() then
        local source=enemySource(u,plate)
        if source then return "enemy",source end
    end
    if friendOn() and outdoor() and friendly(u) then return "friend",u end
end
local function setting(name)
    return safe(C_CVar and C_CVar.GetCVar or GetCVar,name or key)
end
local function syncRange(active)
    if writing or safe(InCombatLockdown)==true then return end
    local d=AT.db
    if not d then return end
    local present=setting(rangeKey)
    local v=tonumber(present)
    local lease=d.friendlyRangeLease
    if type(lease)~="table" then lease=nil end
    local original=lease and tonumber(lease.prior)
    local applied=lease and tonumber(lease.applied)
    if not active then
        rangeActive=false
        if original and original>0 and original<45 and applied and v==applied and applied>original then
            writing=true
            safe(C_CVar and C_CVar.SetCVar or SetCVar,rangeKey,tostring(original))
            writing=nil
            if tonumber((setting(rangeKey)))==original then d.friendlyRangeLease=nil end
        else d.friendlyRangeLease=nil end
        return
    end
    if rangeActive then return end
    rangeActive=true
    if lease and v==applied then return end
    if lease then d.friendlyRangeLease=nil end
    -- This is the public player-only distance setting. Do not change the
    -- general cap, bypass the client limit, or manufacture off-range anchors.
    if not v or v<=0 or v>=45 then return end
    writing=true
    safe(C_CVar and C_CVar.SetCVar or SetCVar,rangeKey,"45")
    writing=nil
    local final=tonumber((setting(rangeKey)))
    if final and final>v and final<=45 then d.friendlyRangeLease={prior=v,applied=final} end
end
local function syncVisibility(active)
    if writing or safe(InCombatLockdown)==true then return end
    local db=AT.db
    if not db then return end
    local old=setting()
    local value
    if active and not leasing and old=="0" then value="1"
    elseif not active and db.friendlyDisplayLease==true and old=="1" then value="0" end
    leasing=active
    if not value then
        if not active and old~="1" then db.friendlyDisplayLease=nil end
        return
    end
    writing=true
    safe(C_CVar and C_CVar.SetCVar or SetCVar,key,value)
    writing=nil
    if setting()==value then db.friendlyDisplayLease=(value=="1") or nil end
end
-- Use only Blizzard's player-specific native controls on protected plates.
-- No addon regions, visibility hooks, or anchor edits inside these instances.
local dungeonPlayerCVars={"nameplateShowFriendlyPlayers",
    "nameplateShowOnlyNameForFriendlyPlayerUnits","nameplateUseClassColorForFriendlyPlayerUnitNames"}
local yieldedDungeonKeys={}
local function syncDungeonNative()
    if writing or safe(InCombatLockdown)==true then return end
    local d=AT.db
    if not d then return end
    local inside,kind=call(IsInInstance)
    local names=d.friendlyNames==true and d.friendlyNameSize~=0
    local bars=d.friendlyBars==true
    local active=inside==true and (kind=="party" or kind=="raid") and friendOn() and (names or bars)
    local desired={"1",bars and "0" or "1",names and "1" or nil}
    local lease=type(d.friendlyDungeonLease)=="table" and d.friendlyDungeonLease or {}
    local set=C_CVar and C_CVar.SetCVar or SetCVar
    if not set then return end
    for i,cvar in ipairs(dungeonPlayerCVars) do
        local old=setting(cvar)
        local before=lease[cvar]
        local valid=type(before)=="table" and (before.prior=="0" or before.prior=="1")
            and (before.applied=="0" or before.applied=="1")
        local target=active and desired[i] or nil
        if valid and old~=before.applied then
            -- Another addon or the player changed it: yield until next visit.
            lease[cvar]=nil;valid=false;yieldedDungeonKeys[cvar]=true
        end
        if not target then
            if valid then
                writing=true;safe(set,cvar,before.prior);writing=false
                if setting(cvar)==before.prior then lease[cvar]=nil end
            else lease[cvar]=nil end
        elseif (old=="0" or old=="1") and old~=target and not yieldedDungeonKeys[cvar] then
            writing=true;safe(set,cvar,target);writing=false
            if setting(cvar)==target then lease[cvar]={prior=valid and before.prior or old,applied=target} end
        end
    end
    if not active then yieldedDungeonKeys={} end
    d.friendlyDungeonLease=next(lease) and lease or nil
end
local function syncEnemyNames()
    if writing or safe(InCombatLockdown)==true then return end
    local d=AT.db
    if not d then return end
    local active=enemyOn()
    local currentValue=setting(enemyNameKey)
    if active then
        if enemyNameActive then return end
        enemyNameActive=true
        if currentValue~="0" then return end
        writing=true
        safe(C_CVar and C_CVar.SetCVar or SetCVar,enemyNameKey,"1")
        writing=nil
        if setting(enemyNameKey)=="1" then d.enemyNativeNameLease=true end
    else
        enemyNameActive=false
        if not d.enemyNativeNameLease then return end
        if currentValue=="1" then
            writing=true
            safe(C_CVar and C_CVar.SetCVar or SetCVar,enemyNameKey,"0")
            writing=nil
            if setting(enemyNameKey)~="0" then return end
        end
        if currentValue~=nil then d.enemyNativeNameLease=nil end
    end
end
-- WoW can supply non-hostile players through the native player plate setting.
-- Never enable the shared enemy-unit setting or change NPC visibility.
local function syncNeutralPlayerPlates(active)
    if writing or safe(InCombatLockdown)==true then return end
    local d=AT.db
    if not d then return end
    local old=setting(friendlyPlayerKey)
    local target
    if active and not neutralPlateActive and old=="0" then target="1"
    elseif not active and d.enemyNeutralPlateLease==true and old=="1" then target="0" end
    neutralPlateActive=active
    if not target then
        if not active and old~="1" then d.enemyNeutralPlateLease=nil end
        return
    end
    writing=true
    safe(C_CVar and C_CVar.SetCVar or SetCVar,friendlyPlayerKey,target)
    writing=false
    if setting(friendlyPlayerKey)==target then d.enemyNeutralPlateLease=(target=="1") or nil end
end
local applying
local function writeAlpha(region,alpha)
    applying=region
    safe(region.SetAlpha,region,alpha)
    applying=nil
end
local function unmask(region)
    local s=mask[region]
    if not s then return end
    mask[region]=nil
    if modifiable(s.plate) and (not region.IsForbidden or safe(region.IsForbidden,region)==false)
        and safe(region.GetAlpha,region)==0 then writeAlpha(region,s.alpha) end
end
local function hideArt(region,plate,u)
    if not plain(region) or type(region)~="table" or region==plate or not region.SetAlpha
        or region.IsForbidden and safe(region.IsForbidden,region)~=false then return end
    local old=mask[region]
    if old and old.u~=u then unmask(region);old=nil end
    local a=safe(region.GetAlpha,region)
    if not finite(a) then return end
    if old and a==0 then return end
    if not old and a==0 then
        -- An already invisible region may still be shown by a later stock update.
        if not hooksecurefunc then return end
    end
    mask[region]={u=u,alpha=a,plate=plate}
    if a~=0 then writeAlpha(region,0) end
    if hooksecurefunc and not hooks[region] then
        hooks[region]=true
        pcall(hooksecurefunc,region,"SetAlpha",function(self,alpha)
            local s=mask[self]
            if not s or applying==self or not plain(alpha) or not finite(alpha) or alpha<=0 then return end
            if mode(s.u,s.plate)~=current[s.u] or not current[s.u] or not available(s.plate)
                or safe(nameplate.GetNamePlateForUnit,s.u)~=s.plate then return end
            s.alpha=alpha;writeAlpha(self,0)
        end)
    end
end
local function clear(u)
    current[u]=nil
    local f=visual[u]
    if f then if f.owner==u then f:Hide();f.horde:Hide();f.owner=nil end;visual[u]=nil end
    for region,s in pairs(mask) do if s.u==u then unmask(region) end end
    syncPlatePoll()
end
local function fontSize(v,enemy)
    if not finite(v) or (enemy and v==0) then return 16 end
    return math.min(26,math.max(enemy and 10 or 1,math.floor(v+.5)))
end
local function dimension(v,min,max,default)
    if not finite(v) then return default end
    return math.floor(math.min(max,math.max(min,v))+.5)
end
local function nameText(u)
    local first,last=call(UnitName,u)
    local full,ending=call(UnitFullName,u)
    local function named(s) return type(s)=="string" and s:find("%S")~=nil end
    -- The Forever client exposes a two-part name on ordinary unit queries.
    -- Never add a duplicate surname if one API returned the assembled name.
    if named(full) and full:find("%s") then return full end
    if named(first) and first:find("%s") then return first end
    if named(first) and named(last) and first~=last then return first.." "..last end
    if named(full) and named(ending) and full~=ending then return full.." "..ending end
    local shown=safe(GetUnitName,u,false)
    if named(shown) and shown:find("%s") then return shown end
    return first or full or shown
end
local function paintHealth(bar,u)
    local hp,max=safe(UnitHealth,u),safe(UnitHealthMax,u)
    if finite(hp) and finite(max) and max>0 then
        bar:SetMinMaxValues(0,1)
        bar:SetValue(math.max(0,math.min(1,hp/max)))
        return true
    end
    if type(UnitHealthPercent)~="function" or not CurveConstants or not CurveConstants.ScaleTo100 then return false end
    -- Use WoW's display API unchanged, just like Pet Bar. Never inspect or
    -- do any Lua arithmetic on a restricted health value.
    local success,painted=pcall(function()
        local v=UnitHealthPercent(u,false,CurveConstants.ScaleTo100)
        if plain(v) and not finite(v) then return false end
        bar:SetMinMaxValues(0,100)
        bar:SetValue(v)
        return true
    end)
    return success and painted==true
end
local function attach(plate)
    local f=pools[plate]
    if f then return f end
    f=CreateFrame("Frame",nil,UIParent)
    if not pcall(f.SetPoint,f,"BOTTOM",plate,"TOP",0,1) then f:Hide();return end
    f:SetSize(1,1);f:EnableMouse(false);f:SetFrameStrata("MEDIUM");f:SetFrameLevel(20)
    local bar=CreateFrame("StatusBar",nil,f)
    bar:EnableMouse(false)
    bar:SetPoint("BOTTOM",f,"BOTTOM",0,0)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetMinMaxValues(0,1)
    local backdrop=bar:CreateTexture(nil,"BACKGROUND")
    backdrop:SetPoint("TOPLEFT",-1,1);backdrop:SetPoint("BOTTOMRIGHT",1,-1)
    backdrop:SetColorTexture(.025,.022,.02,1)
    local name=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    name:SetJustifyH("CENTER")
    local eagle=f:CreateTexture(nil,"OVERLAY")
    eagle:SetTexture("Interface\\TargetingFrame\\UI-PVP-Horde")
    eagle:SetPoint("RIGHT",name,"LEFT",-3,0)
    eagle:Hide()
    f.name,f.bar,f.horde=name,bar,eagle
    f:Hide();pools[plate]=f
    return f
end
local function maskPlate(plate,u)
    -- Mask only this friendly player's unit art, never the native anchor,
    -- hitbox, NPC, pet, enemy, or another addon's global settings.
    for _,k in ipairs({"UnitFrame","unitFramePlater","unitFrame","ActorNameSpecial","ActorTitleSpecial","unitName","healthBar","HealthBar","nameText","castBar"}) do
        hideArt(plate[k],plate,u)
    end
    local function maskOwned(ok,...)
        if not ok then return end
        for i=1,math.min(32,select("#",...)) do hideArt((select(i,...)),plate,u) end
    end
    -- Attached third-party artwork can be safely attributed to this exact
    -- unit. Detached frames are left under their addon's control.
    if plate.GetChildren then maskOwned(pcall(plate.GetChildren,plate)) end
    if plate.GetRegions then maskOwned(pcall(plate.GetRegions,plate)) end
end
local function maskEnemyName(plate,u)
    local stock,custom=plate.UnitFrame,plate.unitFramePlater
    if plain(stock) and type(stock)=="table" then
        hideArt(stock.name,plate,u);hideArt(stock.Name,plate,u);hideArt(stock.nameText,plate,u)
    end
    if plain(custom) and type(custom)=="table" then
        hideArt(custom.unitName,plate,u);hideArt(custom.nameText,plate,u)
        hideArt(custom.ActorNameSpecial,plate,u);hideArt(custom.ActorTitleSpecial,plate,u)
    end
    hideArt(plate.ActorNameSpecial,plate,u)
    hideArt(plate.ActorTitleSpecial,plate,u)
    hideArt(plate.unitName,plate,u)
    hideArt(plate.nameText,plate,u)
end
local function syncEnemyBadge(f,style,source,u)
    if style~="enemy" then f.horde:Hide();return end
    local side,mine=faction(source),faction("player")
    if not side and source~=u then side=faction(u) end
    if not side then
        local plate=safe(nameplate.GetNamePlateForUnit,u)
        for _,alias in ipairs({"target","mouseover"}) do
            if eligiblePlayer(alias) and (safe(nameplate.GetNamePlateForUnit,alias)==plate or safe(UnitIsUnit,u,alias)==true) then
                side=faction(alias)
                if side then break end
            end
        end
    end
    local show=side~=nil and mine~=nil and side~=mine
    if show then
        local size=math.max(18,fontSize(AT.db.friendlyNameSize,true)+4)
        if side~=f.badgeSide then
            f.horde:SetTexture(side=="Horde" and "Interface\\TargetingFrame\\UI-PVP-Horde" or "Interface\\TargetingFrame\\UI-PVP-Alliance")
            f.badgeSide=side
        end
        if size~=f.badgeSize then f.horde:SetSize(size,size);f.badgeSize=size end
    end
    f.horde:SetShown(show)
end
local function update(u)
    local plate=safe(nameplate.GetNamePlateForUnit,u)
    if not available(plate) then clear(u);return end
    local style,source=mode(u,plate)
    if not style then clear(u);return end
    if current[u] and current[u]~=style then clear(u) end
    local previous=pools[plate]
    if previous and previous.owner and previous.owner~=u then clear(previous.owner) end
    local klass=select(2,call(UnitClass,source))
    local c=type(klass)=="string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[klass]
    if type(c)~="table" or not finite(c.r) or not finite(c.g) or not finite(c.b) then
        if style~="enemy" then clear(u);return end
        c={r=1,g=.79,b=.19}
    end
    local d=AT.db
    local wantedBars=style=="friend" and d.friendlyBars==true
    local hideName=style=="friend" and d.friendlyNames==true and d.friendlyNameSize==0
    local n=(style=="enemy" or d.friendlyNames==true and not hideName) and (nameText(source) or (source~=u and nameText(u)))
    local names=type(n)=="string" and n~=""
    if not names and not wantedBars and not hideName then clear(u);return end
    local f=attach(plate)
    if not f then clear(u);return end
    local bars=wantedBars and paintHealth(f.bar,u)
    if not names and not bars and not hideName then clear(u);return end
    if visual[u] and visual[u]~=f then clear(u) end
    visual[u],current[u],f.owner=f,style,u
    if names then
        f.name:SetFont(STANDARD_TEXT_FONT or "Fonts\\ARIALN.TTF",fontSize(d.friendlyNameSize,style=="enemy"),"OUTLINE")
        f.name:SetText(n);f.name:SetTextColor(c.r,c.g,c.b)
        f.name:ClearAllPoints()
        f.name:SetPoint("BOTTOM",bars and f.bar or f,bars and "TOP" or "BOTTOM",0,bars and 2 or 0)
    end
    if bars then
        f.bar:SetSize(dimension(d.friendlyBarWidth,32,160,64),dimension(d.friendlyBarHeight,4,26,9))
        f.bar:SetStatusBarColor(c.r,c.g,c.b)
    end
    syncEnemyBadge(f,style,source,u)
    f.name:SetShown(names);f.bar:SetShown(bars);f:Show()
    if style=="enemy" then maskEnemyName(plate,u) else maskPlate(plate,u) end
    syncPlatePoll()
end
function AT.RefreshFriendlyDisplay()
    if not eventFrame then return end
    local friendlyHere=outdoor() and friendOn()
    local show=friendlyHere or (enemyOn() and enemyArea())
    syncVisibility(friendlyHere)
    -- End the outdoor lease before entering dungeon-native settings.
    if not outdoor() then syncNeutralPlayerPlates(false) end
    syncDungeonNative()
    if outdoor() then syncNeutralPlayerPlates(enemyOn() or (friendlyHere and AT.db.enemyNeutralPlateLease==true)) end
    syncEnemyNames()
    syncRange(show and outdoor())
    local any=friendOn() or enemyOn()
    local d=AT.db
    local pending=d and (d.friendlyRangeLease or d.friendlyDisplayLease or d.friendlyDungeonLease
        or d.enemyNeutralPlateLease or d.enemyNativeNameLease)
    setEvent("PLAYER_ENTERING_WORLD",any)
    setEvent("PLAYER_REGEN_ENABLED",any or pending)
    setEvent("GROUP_ROSTER_UPDATE",friendlyHere)
    setEvent("NAME_PLATE_UNIT_ADDED",show)
    setEvent("NAME_PLATE_UNIT_REMOVED",show)
    setEvent("UNIT_NAME_UPDATE",show)
    setEvent("UNIT_FACTION",show)
    setEvent("UNIT_HEALTH",friendlyHere and d.friendlyBars==true)
    setEvent("UNIT_MAXHEALTH",friendlyHere and d.friendlyBars==true)
    local enemyHere=enemyOn() and enemyArea()
    setEvent("PLAYER_FLAGS_CHANGED",enemyHere)
    setEvent("PLAYER_TARGET_CHANGED",enemyHere)
    setEvent("UPDATE_MOUSEOVER_UNIT",enemyHere)
    if not show then
        for u in pairs(current) do clear(u) end
        for u in pairs(retries) do retries[u]=nil end
        for region in pairs(mask) do unmask(region) end
        return
    end
    for u in pairs(current) do update(u) end
    -- A bounded refresh handles existing stock plates with missing Lua unit fields.
    local plates=safe(nameplate.GetNamePlates)
    if type(plates)~="table" or not next(plates) then return end
    local seen={}
    for _,p in ipairs(plates) do
        if available(p) then
            local u=p.namePlateUnitToken or p.unitToken or (p.UnitFrame and (p.UnitFrame.unit or p.UnitFrame.namePlateUnitToken))
            if token(u) and safe(nameplate.GetNamePlateForUnit,u)==p then update(u)
            else seen[p]=true end
        end
    end
    if next(seen) then
        for i=1,60 do
            local u="nameplate"..i
            local p=safe(nameplate.GetNamePlateForUnit,u)
            if p and seen[p] then update(u);seen[p]=nil;if not next(seen) then break end end
        end
    end
end
local function retryNewEnemy(u)
    if not enemyOn() or not enemyArea() or not C_Timer or not C_Timer.After then return end
    retrySerial=retrySerial+1
    local seq=retrySerial
    retries[u]=seq
    local function retry(last)
        if retries[u]~=seq then return end
        if last then retries[u]=nil end
        if enemyOn() and enemyArea() then update(u) end
    end
    C_Timer.After(.2,function()retry(false)end)
    C_Timer.After(.65,function()retry(true)end)
end
function AT.InitFriendlyDisplay()
    if eventFrame or not nameplate or not CreateFrame then return end
    eventFrame=CreateFrame("Frame")
    eventFrame:SetScript("OnEvent",function(_,e,u)
        if e=="PLAYER_ENTERING_WORLD" or e=="PLAYER_REGEN_ENABLED" or e=="GROUP_ROSTER_UPDATE" then AT.RefreshFriendlyDisplay();return end
        if e=="PLAYER_TARGET_CHANGED" or e=="UPDATE_MOUSEOVER_UNIT" then
            local proxy=e=="PLAYER_TARGET_CHANGED" and "target" or "mouseover"
            if enemyOn() and enemyArea() and enemyPlayer(proxy) then
                local p=safe(nameplate.GetNamePlateForUnit,proxy)
                if available(p) then
                    local unitFrame=p.UnitFrame
                    local unit=p.namePlateUnitToken or p.unitToken or (plain(unitFrame) and type(unitFrame)=="table" and (unitFrame.unit or unitFrame.namePlateUnitToken))
                    if token(unit) and safe(nameplate.GetNamePlateForUnit,unit)==p then update(unit)
                    else AT.RefreshFriendlyDisplay() end
                else AT.RefreshFriendlyDisplay() end
            end
            return
        end
        if not token(u) then return end
        if e=="NAME_PLATE_UNIT_REMOVED" then retries[u]=nil;clear(u);return end
        if e=="NAME_PLATE_UNIT_ADDED" then retries[u]=nil;clear(u);update(u);retryNewEnemy(u)
        elseif current[u] or e=="UNIT_NAME_UPDATE" or e=="UNIT_FACTION" or e=="PLAYER_FLAGS_CHANGED" then update(u) end
    end)
    pollPlates=function(_,delta)
        if not next(current) then return end
        elapsed=(elapsed or 0)+delta
        if elapsed<.5 then return end
        elapsed=0
        for u in pairs(current) do
            local f=visual[u]
            local p=safe(nameplate.GetNamePlateForUnit,u)
            local style,source=mode(u,p)
            if not available(p) or pools[p]~=f or style~=current[u] then clear(u)
            elseif style=="enemy" then syncEnemyBadge(f,style,source,u);maskEnemyName(p,u)
            else maskPlate(p,u) end
        end
    end
    if type(SlashCmdList)=="table" then
        SLASH_NQTENEMY1="/nqtenemy"
        SlashCmdList.NQTENEMY=function()
            local plate=safe(nameplate.GetNamePlateForUnit,"target")
            local shown=available(plate) and pools[plate]
            local function yes(v) return v and "yes" or "no" end
            print(("NQT Enemy Names: %s; WoW player names: %s; enemy plates: %s; friendly player plates: %s; custom area: %s; player/opposing faction/name/editable plate/drawn: %s/%s/%s/%s/%s."):format(
                enemyOn() and "on" or "off",setting(enemyNameKey) or "?",
                setting("nameplateShowEnemies") or "?",setting(friendlyPlayerKey) or "?",yes(enemyArea()),yes(eligiblePlayer("target")),
                yes(otherFaction("target")),yes(nameText("target")),yes(available(plate)),
                yes(shown and shown.owner and current[shown.owner]=="enemy")))
        end
    end
    AT.RefreshFriendlyDisplay()
end

