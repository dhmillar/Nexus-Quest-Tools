local _,AT=...
local nameplate=C_NamePlate
local current,visual,mask={},{},setmetatable({},{__mode="k"})
local maskedByUnit={}
local hooks=setmetatable({},{__mode="k"})
local pools=setmetatable({},{__mode="k"})
local eventFrame,writing,leasing,rangeActive,enemyNameActive
local publicPaintEpoch=0
local pump,maintain,pumpOn,timerPending
local discoveryEnabled,discoveryPending
local jobs,priority,healthWork,active={},{},{},{}
local retries,retryFirst,retryLast={},{},{friend={},enemy={}}
local census,censusSerial,refreshStyle,rosterPending
local healthReturn, healthTried={},{}
local armingHealth
local function newHealthBinding(u)
    if armingHealth and armingHealth.unit==u then armingHealth=nil end
    if healthReturn[u] then healthReturn[u]=nil end
    if healthTried[u] then healthTried[u]=nil end
end
local waiting,waitingWork={},{}
local observedTokenLimit=60
local discoveryProbe=1
local stockHooked
local sampledUnbound=setmetatable({},{__mode="k"})
local function append(q,node)
    node.prev,node.next=q.last,nil
    if q.last then q.last.next=node else q.first=node end
    q.last=node
end
local function detach(q,node)
    if node.prev then node.prev.next=node.next else q.first=node.next end
    if node.next then node.next.prev=node.prev else q.last=node.prev end
    node.prev,node.next=nil,nil
end
local function work()
    local want=census~=nil or rosterPending or priority.first~=nil or healthWork.first~=nil
    if want==pumpOn then return end
    pumpOn=want
    eventFrame:SetScript("OnUpdate",want and pump or nil)
end
local function discard(u)
    local row=jobs[u]
    if row then detach(row.queue,row);jobs[u]=nil end
end
local function enqueue(u,full,initial)
    local row=jobs[u]
    if row and initial then
        row.initial=true;row.classRecovery=nil;row.lostHealth=nil;row.friendWitness=nil
        if row.healthReturn and healthReturn[u]==row.healthReturn then healthReturn[u]=nil end
        row.healthReturn=nil
    end
    if row then
        if row.queue==priority or not full then return end
        detach(row.queue,row)
    else row={u=u,initial=initial};jobs[u]=row end
    local q=full and priority or healthWork
    row.queue=q;append(q,row);work()
end
local function forgetRetry(u)
    local row=retries[u]
    if row then detach(row.queue,row);retries[u]=nil end
end
local function forgetWaiting(u)
    local row=waiting[u]
    if row then detach(waitingWork,row);waiting[u]=nil end
end
local function scheduleMaintenance()
    if timerPending or not (active.first or retryFirst.first or retryLast.friend.first or retryLast.enemy.first or waitingWork.first)
        or not (C_Timer and type(C_Timer.After)=="function") then return end
    timerPending=true
    C_Timer.After(.15,function()
        timerPending=false
        maintain()
        scheduleMaintenance()
    end)
end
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
local enemyNameKey="UnitNameEnemyPlayerName"
local friendlyPlayerKey="nameplateShowFriendlyPlayers"
local neutralPlateActive,neutralPlateLast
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
-- The native Names checkbox and this player-only Nameplates checkbox
-- are separate. Request physical player plates for the explicit NQT
-- feature, without touching Friendly NPCs, Always Show, or world names.
-- Keep the old saved lease key so upgrades can release past ownership.
local function syncOutdoorPlayerPlates(active,selected)
    if writing then return end
    local d=AT.db
    if not d then return end
    local old=setting(friendlyPlayerKey)
    local owned=d.enemyNeutralPlateLease==true
    if old=="0" then
        -- The user or another addon changed the native checkbox. Yield
        -- even if it started on and we never owned the initial value.
        if active and (owned or neutralPlateLast=="1") then d.friendlyPlayerAllocationYield=true end
        if owned then d.enemyNeutralPlateLease=nil;owned=false end
    end
    if not selected then d.friendlyPlayerAllocationYield=nil end
    if not active then neutralPlateActive,neutralPlateLast=false,nil end
    if old~="0" and old~="1" then return end
    if active then neutralPlateLast=old end
    if safe(InCombatLockdown)==true then return end
    local target
    if active then
        if not neutralPlateActive and not d.friendlyPlayerAllocationYield and old=="0" then target="1" end
        neutralPlateActive=true
    elseif owned and old=="1" then target="0" end
    if not target then return end
    writing=true
    safe(C_CVar and C_CVar.SetCVar or SetCVar,friendlyPlayerKey,target)
    writing=nil
    if setting(friendlyPlayerKey)==target then
        d.enemyNeutralPlateLease=(target=="1") or nil
        if active then neutralPlateLast=target end
    end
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
    local owner=maskedByUnit[s.u]
    if owner then owner[region]=nil end
    if modifiable(s.plate) and (not region.IsForbidden or safe(region.IsForbidden,region)==false)
        and safe(region.GetAlpha,region)==0 then writeAlpha(region,s.alpha) end
end
local function hideArt(region,plate,u)
    if not plain(region) or type(region)~="table" or region==plate or not region.SetAlpha
        or region.IsForbidden and safe(region.IsForbidden,region)~=false then return end
    local old=mask[region]
    if old and (old.u~=u or old.plate~=plate) then unmask(region);old=nil end
    local a=safe(region.GetAlpha,region)
    if not finite(a) then return end
    if old and a==0 then return end
    if not old and a==0 then
        -- An already invisible region may still be shown by a later stock update.
        if not hooksecurefunc then return end
    end
    if old then old.alpha=a
    else
        local own=maskedByUnit[u]
        if not own then own=setmetatable({},{__mode="k"});maskedByUnit[u]=own end
        own[region]=true
        mask[region]={u=u,alpha=a,plate=plate}
    end
    if a~=0 then writeAlpha(region,0) end
    if hooksecurefunc and not hooks[region] then
        hooks[region]=true
        pcall(hooksecurefunc,region,"SetAlpha",function(self,alpha)
            local s=mask[self]
            if not s or applying==self or not plain(alpha) or not finite(alpha) or alpha<=0 then return end
            local f=visual[s.u]
            -- A stock alpha setter can run many times per frame. Use
            -- the exact overlay ownership already classified at events.
            if not f or f.owner~=s.u or f.plate~=s.plate or not available(s.plate)
                or safe(nameplate.GetNamePlateForUnit,s.u)~=s.plate
                or f.guid and safe(UnitGUID,s.u)~=f.guid then return end
            s.alpha=alpha;writeAlpha(self,0)
        end)
    end
end
local function forgetPublicPaint(f)
    f.publicHealth,f.publicHealthBar,f.publicHealthStock,f.publicHealthEpoch=nil,nil,nil,nil
end
local function clear(u)
    healthReturn[u]=nil
    current[u]=nil
    local f=visual[u]
    if f then
        if f.owner==u then
            forgetPublicPaint(f)
            f.layout,f.nextMaskAudit=nil,nil
            f:Hide();f.horde:Hide();f.owner,f.guid,f.classToken=nil,nil,nil
            if f.active then detach(active,f.active);f.active=nil end
        end
        visual[u]=nil
    end
    local owned=maskedByUnit[u]
    if owned then
        maskedByUnit[u]=nil
        for region in pairs(owned) do unmask(region) end
    end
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
local function paintHealth(bar,u,publicOnly,previousPublic,publicOwner)
    local hp,max=safe(UnitHealth,u),safe(UnitHealthMax,u)
    if finite(hp) and finite(max) and max>0 and (not publicOnly or hp>0) then
        local value=math.max(0,math.min(1,hp/max))
        if previousPublic~=value and publicOwner then publicOwner.publicHealth=nil end
        if previousPublic==nil then bar:SetMinMaxValues(0,1) end
        if previousPublic~=value then bar:SetValue(value) end
        return true,value
    end
    if publicOwner then publicOwner.publicHealth=nil end
    if publicOnly or type(UnitHealthPercent)~="function" or not CurveConstants or not CurveConstants.ScaleTo100 then return false end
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
local function publicPaintStock(plate)
    local native,plater,alternate=plate.UnitFrame,plate.unitFramePlater,plate.unitFrame
    if plain(native) and type(native)=="table" and plain(plater) and plater==nil
        and plain(alternate) and (alternate==nil or alternate==native) then return native end
end
local function rememberPublicPaint(f,u,plate,guid,value)
    if value==nil or visual[u]~=f or f.plate~=plate or f.owner~=u
        or type(guid)~="string" or guid=="" or f.guid~=guid then return end
    local native=publicPaintStock(plate)
    if native then
        f.publicHealth,f.publicHealthBar,f.publicHealthStock,f.publicHealthEpoch=value,f.bar,native,publicPaintEpoch
    end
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
    f.name,f.bar,f.horde,f.plate=name,bar,eagle,plate
    f:Hide();pools[plate]=f
    return f
end
local artFields={"UnitFrame","unitFramePlater","unitFrame","ActorNameSpecial","ActorTitleSpecial",
    "unitName","healthBar","HealthBar","nameText","castBar"}
local function maskOwned(plate,u,ok,...)
    if not ok then return end
    for i=1,math.min(32,select("#",...)) do hideArt((select(i,...)),plate,u) end
end
local function maskPlate(plate,u)
    -- Mask only this friendly player's unit art, never the native anchor,
    -- hitbox, NPC, pet, enemy, or another addon's global settings.
    for _,k in ipairs(artFields) do hideArt(plate[k],plate,u) end
    -- Attached third-party artwork can be safely attributed to this exact
    -- unit. Detached frames are left under their addon's control.
    if plate.GetChildren then maskOwned(plate,u,pcall(plate.GetChildren,plate)) end
    if plate.GetRegions then maskOwned(plate,u,pcall(plate.GetRegions,plate)) end
end
local function auditFriendlyMask(f,plate,u,force)
    local now=safe(GetTime)
    if force or not finite(now) or not f.nextMaskAudit or now>=f.nextMaskAudit then
        maskPlate(plate,u)
        f.nextMaskAudit=finite(now) and now+2.5 or nil
    end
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
local function readClass(u)
    if type(UnitClass)~="function" then return end
    local ok,label,klass,id=pcall(UnitClass,u)
    if not ok or not plain(klass) then return end
    return klass,klass==nil and plain(label) and plain(id) and label==nil and id==nil
end
local function onlyStockChild(stock,ok,...)
    return ok and select("#",...)==1 and plain((...)) and (...)==stock
end
local function noPlateRegions(ok,...)
    return ok and select("#",...)==0
end
local function stockHealthFrame(u,p)
    local d=AT.db
    if not stockHooked or not d or d.enabled==false or d.friendlyBars~=true or d.friendlyNames==true
        or safe(InCombatLockdown)~=false or not outdoor() or not modifiable(p)
        or safe(p.IsVisible,p)~=true or safe(p.IsProtected,p)~=false
        or safe(p.GetUnit,p)~=u or not plain(p.driverFrame) or p.driverFrame~=NamePlateDriverFrame
        or safe(p.GetUnitFrameTemplate,p)~="NamePlateUnitFrameTemplate" then return end
    local stock=p.UnitFrame
    if not modifiable(stock) or safe(stock.IsVisible,stock)~=true or safe(stock.IsProtected,stock)~=false
        or safe(stock.GetParent,stock)~=p or not plain(stock.unit) or stock.unit~=u then return end
    -- This wake is not allowed to acquire any third-party or detached art.
    for i=2,#artFields do
        local art=p[artFields[i]]
        if not plain(art) or (art~=nil and art~=stock) then return end
    end
    if not onlyStockChild(stock,pcall(p.GetChildren,p)) or not noPlateRegions(pcall(p.GetRegions,p)) then return end
    return stock
end
local function lostPublicHealth(u,p,f,guid,klass)
    if healthTried[u] or current[u]~="friend" or visual[u]~=f or f.owner~=u or f.plate~=p
        or f.healthVisible~=true or safe(f.IsVisible,f)~=true
        or type(guid)~="string" or guid=="" or f.guid~=guid or f.classToken~=klass then return end
    local stock=stockHealthFrame(u,p)
    local own=maskedByUnit[u]
    local s=stock and mask[stock]
    if not (s and own and own[stock] and next(own)==stock and next(own,stock)==nil
        and s.u==u and s.plate==p and finite(s.alpha) and s.alpha>0
        and safe(stock.GetAlpha,stock)==0) then return end
    return {unit=u,base=p,stock=stock,frame=f,guid=guid,class=klass,mode=refreshStyle,alpha=s.alpha}
end
local function healthStillOwned(u,lease)
    local p=lease.base
    return healthReturn[u]==lease and refreshStyle==lease.mode
        and not (current[u] or visual[u] or maskedByUnit[u] or lease.frame.owner)
        and pools[p]==lease.frame and stockHealthFrame(u,p)==lease.stock
        and not mask[lease.stock] and safe(lease.stock.GetAlpha,lease.stock)==lease.alpha and healthReturn[u]==lease
end
local function update(u,recovery,lostHealth,returnHealth)
    local plate=safe(nameplate.GetNamePlateForUnit,u)
    if returnHealth and (plate~=returnHealth.base or not healthStillOwned(u,returnHealth)) then return end
    if recovery and (plate~=recovery.plate or refreshStyle~=recovery.mode) then forgetRetry(u);return end
    if not available(plate) then
        if recovery then forgetRetry(u) else clear(u) end
        return
    end
    local style,source=mode(u,plate)
    if returnHealth and (style~="friend" or source~=u) then return end
    if recovery and (style~="friend" or source~=u) then forgetRetry(u);return end
    if not style then clear(u);return end
    local guid=safe(UnitGUID,u)
    if returnHealth and guid~=returnHealth.guid then return end
    if recovery and guid~=recovery.guid then forgetRetry(u);return end
    if current[u] and (current[u]~=style or visual[u].guid and visual[u].guid~=guid) then clear(u) end
    local previous=pools[plate]
    if previous and previous.owner and previous.owner~=u then clear(previous.owner) end
    local klass,empty=readClass(source)
    if returnHealth and klass~=returnHealth.class then return end
    if recovery and klass~=recovery.class then
        if not empty then forgetRetry(u) end
        return
    end
    local c=type(klass)=="string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[klass]
    if type(c)~="table" or not finite(c.r) or not finite(c.g) or not finite(c.b) then
        if returnHealth then return end
        if recovery then forgetRetry(u);return end
        if style~="enemy" then
            local f=visual[u]
            -- Leave native art intact; only a proven unchanged friendly
            -- binding may borrow the two ordinary finite retry slots.
            local lost=empty and f and f.plate==plate and f.owner==u and current[u]=="friend"
                and type(guid)=="string" and guid~="" and f.guid==guid and type(f.classToken)=="string"
                and {plate=plate,guid=guid,class=f.classToken,mode=refreshStyle}
            clear(u)
            return nil,lost
        end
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
    -- Preserve the previous ordinary gauge only for the same exact stock
    -- owner and paint epoch; restricted or changed bindings stay fresh.
    local stock=publicPaintStock(plate)
    local same=f.owner==u and type(guid)=="string" and guid~="" and f.guid==guid
        and f.publicHealthEpoch==publicPaintEpoch and stock and f.publicHealthStock==stock
        and f.publicHealthBar==f.bar and not returnHealth and f.healthVisible
    local priorPublic=same and f.publicHealth or nil
    if not same then forgetPublicPaint(f) end
    local bars,public
    if wantedBars then bars,public=paintHealth(f.bar,u,returnHealth~=nil,priorPublic,f)
    else forgetPublicPaint(f) end
    if returnHealth and (not bars or safe(nameplate.GetNamePlateForUnit,u)~=plate
        or safe(UnitGUID,u)~=guid or not healthStillOwned(u,returnHealth)) then return end
    if not names and not bars and not hideName then
        local lease=lostHealth and wantedBars and lostPublicHealth(u,plate,f,guid,klass)
        if lease then armingHealth=lease end
        clear(u)
        if lease and armingHealth==lease and refreshStyle==lease.mode
            and not (current[u] or visual[u] or mask[lease.stock])
            and safe(lease.stock.GetAlpha,lease.stock)==lease.alpha and armingHealth==lease then
            healthReturn[u]=lease
        end
        if armingHealth==lease then armingHealth=nil end
        return
    end
    healthReturn[u]=nil
    if visual[u] and visual[u]~=f then clear(u) end
    local fresh=f.owner~=u or f.guid~=guid or current[u]~=style or not f.layout
    visual[u],current[u],f.owner,f.guid,f.generation=f,style,u,guid,censusSerial
    f.classToken=style=="friend" and klass or nil
    if not f.active then f.active={u=u};append(active,f.active);scheduleMaintenance() end
    local l=fresh and {} or f.layout
    local font=STANDARD_TEXT_FONT or "Fonts\\ARIALN.TTF"
    local size=fontSize(d.friendlyNameSize,style=="enemy")
    local colorChanged=l.r~=c.r or l.g~=c.g or l.b~=c.b
    if names then
        if not l.names or l.font~=font or l.size~=size then f.name:SetFont(font,size,"OUTLINE") end
        if not l.names or l.text~=n then f.name:SetText(n) end
        if not l.names or colorChanged then f.name:SetTextColor(c.r,c.g,c.b) end
        if not l.names or l.bars~=(bars==true) then
            f.name:ClearAllPoints()
            f.name:SetPoint("BOTTOM",bars and f.bar or f,bars and "TOP" or "BOTTOM",0,bars and 2 or 0)
        end
    end
    local w,h=dimension(d.friendlyBarWidth,32,160,64),dimension(d.friendlyBarHeight,4,26,9)
    if bars then
        if not l.bars or l.w~=w or l.h~=h then f.bar:SetSize(w,h) end
        if not l.bars or colorChanged then f.bar:SetStatusBarColor(c.r,c.g,c.b) end
    end
    if style=="enemy" or fresh then syncEnemyBadge(f,style,source,u) end
    f.healthVisible=bars==true
    if fresh or l.names~=names then f.name:SetShown(names) end
    if fresh or l.bars~=(bars==true) then f.bar:SetShown(bars==true) end
    if fresh or safe(f.IsVisible,f)~=true then f:Show() end
    l.names,l.bars,l.font,l.size,l.text=names,bars==true,font,size,n
    l.r,l.g,l.b,l.w,l.h=c.r,c.g,c.b,w,h;f.layout=l
    if bars then rememberPublicPaint(f,u,plate,guid,public) end
    if returnHealth then hideArt(returnHealth.stock,plate,u)
    elseif style=="enemy" then maskEnemyName(plate,u)
    else auditFriendlyMask(f,plate,u,fresh) end
    return style
end
local function updateHealth(u)
    local f=visual[u]
    if current[u]~="friend" or not f then return end
    local p=safe(nameplate.GetNamePlateForUnit,u)
    if not available(p) or p~=f.plate or f.guid and safe(UnitGUID,u)~=f.guid then
        clear(u)
        if available(p) then enqueue(u,true) end
        return
    end
    -- A health-only notification shouldn't set a font, move an anchor,
    -- or enumerate a Plater hierarchy. A validity transition still
    -- needs the normal layout decision (name/bar visibility).
    local bar,guid,epoch=f.bar,f.guid,publicPaintEpoch
    local stock=f.owner==u and type(guid)=="string" and guid~="" and publicPaintStock(p)
    local same=f.healthVisible and stock and f.publicHealthEpoch==epoch
        and f.publicHealthBar==bar and f.publicHealthStock==stock
    local previous=same and f.publicHealth or nil
    if not same and f.publicHealth~=nil then forgetPublicPaint(f) end
    local ok,public
    if AT.db.friendlyBars==true then
        ok,public=paintHealth(bar,u,false,previous,f)
    elseif f.publicHealth~=nil then forgetPublicPaint(f) end
    local bars=ok==true
    if bars and public~=nil and stock and publicPaintEpoch==epoch and visual[u]==f
        and f.owner==u and f.guid==guid and f.bar==bar and f.plate==p then
        if not same then f.publicHealthBar,f.publicHealthStock,f.publicHealthEpoch=bar,stock,epoch end
        if f.publicHealth~=public then f.publicHealth=public end
    elseif f.publicHealth~=nil then forgetPublicPaint(f) end
    if bars~=f.healthVisible then
        local candidate=not bars and f.healthVisible and not jobs[u] and not healthTried[u]
        enqueue(u,true)
        if candidate then jobs[u].lostHealth=true end
    end
end
local function learnTokenBound(u)
    local i=tonumber(u:match("^nameplate(%d+)$"))
    -- This caps work, not the number of plates the client may provide.
    if i and i>observedTokenLimit then observedTokenLimit=math.min(1024,i) end
end
local function exactToken(p,u,peek)
    if token(u) and safe(nameplate.GetNamePlateForUnit,u)==p then
        if not peek then learnTokenBound(u) end
        return u
    end
end
local function plateToken(p,peek)
    if not modifiable(p) then return end
    -- Blizzard's base frame:GetUnit() is public. Still round-trip every
    -- candidate (including wrappers): a stale field is never authority,
    -- and a stale first field must not hide a valid later one.
    local u=exactToken(p,safe(p.GetUnit,p),peek) or exactToken(p,p.unitToken,peek)
        or exactToken(p,p.namePlateUnitToken,peek)
    if u then return u end
    local native=p.UnitFrame
    if plain(native) and type(native)=="table" then
        u=exactToken(p,native.unit,peek) or exactToken(p,native.namePlateUnitToken,peek)
        if u then return u end
    end
    local owned=pools[p]
    if owned then return exactToken(p,owned.owner,peek) end
end
local function maybeLateFriendly(u,p)
    if not friendOn() or not outdoor() or not modifiable(p) then return end
    if friendly(u) then return true end
    -- A native binding with no identity yet may still become ready.
    -- A verified NPC, enemy, our player, or opposite-faction player
    -- is not work owed by the friendly renderer.
    local known=safe(UnitExists,u)
    local player=safe(UnitIsPlayer,u)
    if known==true and player==false or safe(UnitIsUnit,u,"player")==true
        or safe(UnitCanAttack,"player",u)==true or player==true and otherFaction(u) then return end
    return known~=true or player==nil or safe(UnitIsFriend,"player",u)==nil
end
local function rememberWaiting(u,knownGuid)
    local p=safe(nameplate.GetNamePlateForUnit,u)
    -- NAME_PLATE_UNIT_ADDED can arrive before the stock driver makes its
    -- native frame available. Existing fast waves cannot observe a later
    -- silent allocation. Retain only an exact, already public friendly
    -- player's GUID, never an invented frame or an unresolved unit.
    local awaitingBinding
    if p==nil then
        local guid=safe(UnitGUID,u)
        if not (friendOn() and outdoor() and friendly(u) and type(guid)=="string" and guid~=""
            and (not knownGuid or knownGuid==guid)) then forgetWaiting(u);return end
        knownGuid,awaitingBinding=guid,true
    elseif not maybeLateFriendly(u,p) then forgetWaiting(u);return end
    local now=safe(GetTime)
    if not finite(now) then return end
    local row=waiting[u]
    if row and row.plate==p then return end
    if row then forgetWaiting(u) end
    row={u=u,plate=p,due=now+1.4,delay=1.4,guid=knownGuid,expires=knownGuid and now+12,
        awaitingBinding=awaitingBinding}
    waiting[u]=row
    append(waitingWork,row)
    scheduleMaintenance()
end
local function retryMode(u,style)
    local enemy=enemyOn() and enemyArea()
    local friend=friendOn() and outdoor()
    if style=="friend" or not enemy and not friend then return end
    if not style and safe(UnitExists,u)==true and safe(UnitIsPlayer,u)==false then return end
    return (not style and friend) and "friend" or enemy and "enemy"
end
local function retryUnit(u,style,recovery)
    if retries[u] then return end
    local mode=recovery and "friend" or retryMode(u,style)
    if not mode then return end
    if not recovery then
        local p=safe(nameplate.GetNamePlateForUnit,u)
        if p and not modifiable(p) then return end
    end
    local now=safe(GetTime)
    if not finite(now) then return end
    -- A plate can be valid before unit class/name/visibility is ready.
    -- Retry finitely even with enemy styling off; native name/faction
    -- events remain another path to becoming ready.
    local row={u=u,first=now+.2,last=now+(mode=="friend" and 1.1 or .65),
        queue=retryFirst,kind=mode,classRecovery=recovery}
    retries[u]=row;append(retryFirst,row);scheduleMaintenance()
end
local function enqueueRetry(row)
    if not row.classRecovery then enqueue(row.u,true);return end
    if jobs[row.u] or visual[row.u] then return end
    enqueue(row.u,true)
    jobs[row.u].classRecovery=row.classRecovery
end
local function beginCensus(findOnly,rosterOnly)
    if not findOnly then censusSerial=(censusSerial or 0)+1 end
    census={seen={},unknown=0,total=0,id=censusSerial,findOnly=findOnly,rosterOnly=rosterOnly}
end
local function scheduleDiscovery()
    if not discoveryEnabled or discoveryPending or not (C_Timer and type(C_Timer.After)=="function") then return end
    discoveryPending=true
    C_Timer.After(2.5,function()
        discoveryPending=false
        if not discoveryEnabled or not friendOn() or not outdoor() then return end
        if not census then beginCensus(true);work() end
        scheduleDiscovery()
    end)
end
function AT.RefreshFriendlyDisplay()
    if not eventFrame then return end
    if armingHealth then armingHealth=nil end
    healthReturn={}
    publicPaintEpoch=publicPaintEpoch+1
    local outside=outdoor()
    local friendlyHere=outside and friendOn()
    discoveryEnabled=friendlyHere
    scheduleDiscovery()
    local show=friendlyHere or (enemyOn() and enemyArea())
    local any=friendOn() or enemyOn()
    syncVisibility(friendlyHere)
    -- End the outdoor lease before entering dungeon-native settings.
    if not outside then syncOutdoorPlayerPlates(false,any) end
    syncDungeonNative()
    if outside then syncOutdoorPlayerPlates(any,any) end
    syncEnemyNames()
    syncRange(show and outside)
    local d=AT.db
    local pending=d and (d.friendlyRangeLease or d.friendlyDisplayLease or d.friendlyDungeonLease
        or d.enemyNeutralPlateLease or d.enemyNativeNameLease)
    setEvent("PLAYER_ENTERING_WORLD",any)
    setEvent("PLAYER_REGEN_ENABLED",any or pending)
    setEvent("CVAR_UPDATE",outside and any)
    setEvent("GROUP_ROSTER_UPDATE",friendlyHere)
    setEvent("NAME_PLATE_UNIT_ADDED",show)
    setEvent("NAME_PLATE_UNIT_REMOVED",show)
    setEvent("NAME_PLATE_CREATED",show)
    setEvent("UNIT_NAME_UPDATE",show)
    setEvent("UNIT_FACTION",show)
    setEvent("UNIT_HEALTH",friendlyHere and d.friendlyBars==true)
    setEvent("UNIT_MAXHEALTH",friendlyHere and d.friendlyBars==true)
    local enemyHere=enemyOn() and enemyArea()
    setEvent("PLAYER_FLAGS_CHANGED",enemyHere)
    setEvent("PLAYER_TARGET_CHANGED",show)
    setEvent("UPDATE_MOUSEOVER_UNIT",show)
    if not show then
        census,rosterPending=nil,nil
        priority,healthWork,jobs={},{},{}
        retryFirst,retryLast,retries={},{friend={},enemy={}},{}
        waiting,waitingWork={},{}
        for u in pairs(current) do clear(u) end
        for region in pairs(mask) do unmask(region) end
        work()
        return
    end
    -- Settings/world changes share one census. Clear an area or
    -- mode that's intentionally disabled immediately; style the next
    -- visible state on the same bounded queue as native add events.
    if not friendlyHere then waiting,waitingWork={},{} end
    if not friendlyHere or not enemyHere then
        for u,style in pairs(current) do
            if style=="friend" and not friendlyHere or style=="enemy" and not enemyHere then clear(u) end
        end
    end
    local style=table.concat({friendlyHere and "f" or "-",enemyHere and "e" or "-",
        d.friendlyNames==true and "n" or "-", d.friendlyBars==true and "b" or "-",
        tostring(d.friendlyNameSize),tostring(d.friendlyBarWidth),tostring(d.friendlyBarHeight)},"/")
    if not census or style~=refreshStyle then beginCensus() end
    refreshStyle=style
    work()
end
local function censusOwner(c,p,u)
    local f=visual[u]
    if c.findOnly and not f then
        -- The recurring recovery sweep is solely for visible, real player
        -- frames. Do not enqueue known NPCs or hidden native anchors.
        if not available(p) or safe(UnitExists,u)==true and safe(UnitIsPlayer,u)==false then return end
    end
    if not f or f.plate~=p or not c.findOnly and f.generation~=c.id then enqueue(u,true,not f)
    elseif c.rosterOnly and (not available(p) or mode(u,p)~=current[u]
        or f.guid and safe(UnitGUID,u)~=f.guid) then
        enqueue(u,true)
    end
end
local function scanCensus(c)
    if not c.plates then
        local plates=safe(nameplate.GetNamePlates)
        c.plates=type(plates)=="table" and plates or {}
    end
    if not c.enumerated then
        -- This API returns a table (Blizzard itself uses pairs), not an
        -- array contract. Take bounded steps without copying it per event.
        local ok,k,p=pcall(next,c.plates,c.cursor)
        if not ok then census=nil;return end
        c.cursor=k
        if k~=nil then
            c.total=c.total+1
            local u=plateToken(p)
            if u then censusOwner(c,p,u)
            elseif modifiable(p) and not c.seen[p] then c.seen[p]=true;c.unknown=c.unknown+1 end
            return
        end
        c.enumerated=true
        c.limit=math.min(1024,math.max(c.total,observedTokenLimit))
        -- A sparse fieldless native frame can be beyond the highest
        -- observed token. Search a rotating 64-token window only when
        -- the exact enumeration actually contains unresolved frames.
        -- Never require a guessed unit or manufacture a missing plate.
        if c.findOnly and c.unknown>0 then
            c.fallback=discoveryProbe
            c.limit=math.min(1024,discoveryProbe+63)
        end
    end
    if c.unknown>0 and (c.fallback or 1)<=c.limit then
        -- An exact round-trip to one of the enumerated physical frames is
        -- still required. Observed tokens and snapshot size bound probing.
        local i=c.fallback or 1
        c.fallback=i+1
        local u="nameplate"..i
        local p=safe(nameplate.GetNamePlateForUnit,u)
        if p and c.seen[p] then
            censusOwner(c,p,u)
            c.seen[p]=nil;c.unknown=c.unknown-1
        end
    else
        if c.findOnly then
            if c.unknown>0 and c.limit<1024 then discoveryProbe=c.limit+1
            else discoveryProbe=1 end
        end
        census=nil
    end
end
local function checkWaiting(now)
    local stop=waitingWork.last
    for _=1,12 do
        local row=waitingWork.first
        if not row then break end
        detach(waitingWork,row);append(waitingWork,row)
        local u=row.u
        if row.due<=now then
            local p=safe(nameplate.GetNamePlateForUnit,u)
            if row.awaitingBinding then
                if current[u] or row.expires<=now or not (friendOn() and outdoor() and friendly(u)
                    and safe(UnitGUID,u)==row.guid) then forgetWaiting(u)
                elseif modifiable(p) then
                    -- The exact same GUID finally has a real, readable
                    -- native frame. Convert to the existing binding
                    -- witness without renewing the original deadline.
                    row.plate,row.awaitingBinding=p,nil
                end
            end
            if waiting[u]==row then
                if not row.awaitingBinding and (p~=row.plate or current[u] or not maybeLateFriendly(u,p)
                    or row.guid and (row.expires<=now or safe(UnitGUID,u)~=row.guid)) then forgetWaiting(u)
                else
                    -- Continue only under the existing rotating shared
                    -- budget. A missing/protected frame gets no art and
                    -- no census. Once bound, normal ownership checks apply.
                    row.delay=math.min(3,row.delay*1.5)
                    row.due=now+row.delay
                    if not row.awaitingBinding and available(p) then
                        if not row.guid then enqueue(u,true)
                        elseif not jobs[u] then
                            enqueue(u,true)
                            jobs[u].friendWitness=row
                        end
                    end
                end
            end
        end
        if row==stop then break end
    end
end
maintain=function()
    local now=safe(GetTime)
    if finite(now) then
        -- Two FIFO deadline waves; no timer closure per crowded token.
        local function enabled(row)
            if row.classRecovery and refreshStyle~=row.classRecovery.mode then return false end
            return row.kind=="friend" and friendOn() and outdoor() or row.kind=="enemy" and enemyOn() and enemyArea()
        end
        -- FIFO first wave (.2 s); later waves have separate deadlines
        -- so a delayed friendly can't hold a due hostile refresh behind it.
        for _=1,24 do
            local row=retryFirst.first
            if not row or row.first>now then break end
            local ready=enabled(row)
            if row.classRecovery and not ready then forgetRetry(row.u)
            else
                detach(retryFirst,row)
                row.queue=retryLast[row.kind];append(row.queue,row)
                if ready then enqueueRetry(row) end
            end
        end
        for _,q in pairs(retryLast) do
            for _=1,12 do
                local row=q.first
                if not row or row.last>now then break end
                forgetRetry(row.u)
                if enabled(row) then enqueueRetry(row) end
            end
        end
    end
    if finite(now) then checkWaiting(now) end
    -- Secure SetAlpha hooks already keep known regions masked. A small
    -- rotating sample covers genuinely late stock/Plater attachments;
    -- no frame-by-frame or half-second global maintenance sweep.
    local stop=active.last
    for _=1,12 do
        local node=active.first
        if not node then break end
        detach(active,node);append(active,node)
        local u=node.u
        local f=visual[u]
        local p=safe(nameplate.GetNamePlateForUnit,u)
        if not f or not available(p) or p~=f.plate then
            clear(u)
            if p and modifiable(p) then enqueue(u,true,true) end
        else
            local style,source=mode(u,p)
            local guid=f.guid and safe(UnitGUID,u)
            if style~=current[u] or f.guid and guid~=f.guid then
                local waitingGuid=not style and current[u]=="friend" and type(guid)=="string"
                    and guid~="" and guid==f.guid and guid
                clear(u)
                if style then enqueue(u,true)
                elseif waitingGuid then rememberWaiting(u,waitingGuid) end
            elseif style=="enemy" then syncEnemyBadge(f,style,source,u);maskEnemyName(p,u)
            else auditFriendlyMask(f,p,u,false) end
        end
        if node==stop then break end
    end
end
pump=function()
    -- Roster batches coalesce behind any established discovery/settings sweep.
    if not census and rosterPending then
        rosterPending=nil
        if friendOn() and outdoor() then beginCensus(true,true) end
    end
    local start=safe(debugprofilestop)
    local function spent()
        local now=start and safe(debugprofilestop)
        return finite(start) and finite(now) and now-start>=1.75
    end
    local scanned=0
    for i=1,16 do
        local q=(i%5==0 and healthWork.first and healthWork)
            or (priority.first and priority) or healthWork
        local row=q.first
        if census and scanned<10 and (i%4==1 or not row) then
            scanCensus(census);scanned=scanned+1
        elseif row then
            discard(row.u)
            if q==priority then
                if row.healthReturn then
                    if healthReturn[row.u]==row.healthReturn then
                        update(row.u,nil,nil,row.healthReturn)
                        if healthReturn[row.u]==row.healthReturn then healthReturn[row.u]=nil end
                    end
                else
                    local witness=row.friendWitness
                    local style,lostClass
                    local now=witness and safe(GetTime)
                    if not witness or waiting[row.u]==witness and finite(now) and now<witness.expires
                        and safe(nameplate.GetNamePlateForUnit,row.u)==witness.plate
                        and safe(UnitGUID,row.u)==witness.guid and maybeLateFriendly(row.u,witness.plate) then
                        style,lostClass=update(row.u,row.classRecovery,row.lostHealth)
                    elseif waiting[row.u]==witness then forgetWaiting(row.u) end
                    if style then forgetWaiting(row.u) end
                    if style=="friend" then forgetRetry(row.u)
                    elseif lostClass then retryUnit(row.u,nil,lostClass)
                    elseif row.initial then
                        retryUnit(row.u,style)
                        if not style then rememberWaiting(row.u) end
                    end
                end
            else updateHealth(row.u) end
        else break end
        if spent() then break end
    end
    work()
end
local function wakePlate(u,p)
    if not token(u) or not p or not modifiable(p) then return end
    if not (friendOn() and outdoor() or enemyOn() and enemyArea()) then return end
    local f=visual[u]
    local guid=f and safe(UnitGUID,u)
    if f and f.plate==p and f.guid==guid then return end
    if f then clear(u) end
    local old=pools[p] and pools[p].owner
    if old and old~=u then
        forgetRetry(old);forgetWaiting(old);discard(old);clear(old)
    end
    enqueue(u,true,true)
end
local function discoverUnbound(p)
    -- At most one bounded discovery for the same unresolved frame in a
    -- short window. Neither hover nor frame creation restyles a crowd.
    if not modifiable(p) or census then return end
    local now=safe(GetTime)
    if not finite(now) or sampledUnbound[p] and now-sampledUnbound[p]<3 then return end
    sampledUnbound[p]=now
    beginCensus(true);work()
end
local function attachStockWitness()
    local f=NamePlateDriverFrame
    if stockHooked or not plain(f) or type(f)~="table"
        or type(f.OnNamePlateAdded)~="function" or type(hooksecurefunc)~="function" then return end
    -- The stock driver calls this after acquiring/reassigning its frame.
    -- Do not hook forbidden events, change driver behavior or mutate an
    -- anchor. This merely wakes our existing coalesced exact-unit path.
    stockHooked=pcall(hooksecurefunc,f,"OnNamePlateAdded",function(_,u)
        if not token(u) then return end
        learnTokenBound(u)
        newHealthBinding(u)
        -- Keep the bounded token witness for a later enabled census.
        if not friendOn() and not enemyOn() and not active.first and not pumpOn and not timerPending then return end
        wakePlate(u,safe(nameplate.GetNamePlateForUnit,u))
    end)
end
function AT.InitFriendlyDisplay()
    if eventFrame or not nameplate or not CreateFrame then return end
    eventFrame=CreateFrame("Frame")
    attachStockWitness()
    eventFrame:SetScript("OnEvent",function(_,e,u)
        if e=="CVAR_UPDATE" then
            if not writing and outdoor() and plain(u) and type(u)=="string"
                and u:lower()=="nameplateshowfriendlyplayers" and (friendOn() or enemyOn()) then
                syncOutdoorPlayerPlates(true,true)
            end
            return
        end
        if e=="GROUP_ROSTER_UPDATE" then
            -- Recheck disposition and rediscover newly eligible tokens; don't
            -- invalidate health gauges or lay out every unchanged player.
            if friendOn() and outdoor() then rosterPending=true;work() end
            return
        end
        if e=="PLAYER_ENTERING_WORLD" or e=="PLAYER_REGEN_ENABLED" then
            if e=="PLAYER_ENTERING_WORLD" then
                census,rosterPending=nil,nil;observedTokenLimit=60;discoveryProbe=1
                attachStockWitness()
            end
            AT.RefreshFriendlyDisplay();return
        end
        if e=="NAME_PLATE_CREATED" then
            local p=u
            if modifiable(p) then
                local known=plateToken(p)
                if known then wakePlate(known,p)
                else discoverUnbound(p) end
            end
            return
        end
        if e=="PLAYER_TARGET_CHANGED" or e=="UPDATE_MOUSEOVER_UNIT" then
            local proxy=e=="PLAYER_TARGET_CHANGED" and "target" or "mouseover"
            local enemy=enemyOn() and enemyArea() and enemyPlayer(proxy)
            local friend=friendOn() and outdoor() and eligiblePlayer(proxy)
                and safe(UnitIsFriend,"player",proxy)==true and safe(UnitCanAttack,"player",proxy)~=true
            if not enemy and not friend then return end
            local p=safe(nameplate.GetNamePlateForUnit,proxy)
            local unit=plateToken(p)
            if enemy and unit then enqueue(unit,true,true)
            elseif friend and unit then wakePlate(unit,p)
            elseif modifiable(p) then discoverUnbound(p) end
            return
        end
        if not token(u) then return end
        learnTokenBound(u)
        if e=="NAME_PLATE_UNIT_REMOVED" then
            newHealthBinding(u)
            forgetRetry(u);forgetWaiting(u);discard(u);clear(u);work();return
        end
        if e=="NAME_PLATE_UNIT_ADDED" then
            newHealthBinding(u)
            forgetRetry(u);forgetWaiting(u);discard(u);clear(u)
            local p=safe(nameplate.GetNamePlateForUnit,u)
            local prior=modifiable(p) and pools[p]
            if prior and prior.owner and prior.owner~=u then
                local old=prior.owner
                forgetRetry(old);forgetWaiting(old);discard(old);clear(old)
            end
            if not (safe(UnitExists,u)==true and safe(UnitIsPlayer,u)==false) then enqueue(u,true,true) end
        elseif e=="UNIT_HEALTH" or e=="UNIT_MAXHEALTH" then
            if current[u]=="friend" then enqueue(u,false)
            elseif healthReturn[u] and not healthTried[u] then
                -- Consume on the first existing same-token event, even if its value or owner is refused.
                healthTried[u]=true
                if jobs[u] then healthReturn[u]=nil
                else
                    enqueue(u,true)
                    jobs[u].healthReturn=healthReturn[u]
                end
            end
        elseif current[u] or e=="UNIT_NAME_UPDATE" or e=="UNIT_FACTION" or e=="PLAYER_FLAGS_CHANGED" then
            if current[u] or not (safe(UnitExists,u)==true and safe(UnitIsPlayer,u)==false) then enqueue(u,true,not current[u]) end
        end
    end)
    if type(SlashCmdList)=="table" then
        SLASH_NQTFRIENDLY1="/nqtfriendly"
        SlashCmdList.NQTFRIENDLY=function()
            -- An explicit read-only snapshot, never a normal render cost.
            local plates=safe(nameplate.GetNamePlates)
            local listed,drawn,eligible,unbound=0,0,0,0
            if type(plates)=="table" then
                for _,p in pairs(plates) do
                    if modifiable(p) then
                        listed=listed+1
                        local u=plateToken(p,true)
                        if not u then unbound=unbound+1
                        elseif friendly(u) then
                            eligible=eligible+1
                            local f=visual[u]
                            if f and f.plate==p and current[u]=="friend" and safe(f.IsVisible,f)==true then drawn=drawn+1 end
                        end
                    end
                end
            end
            local hint
            if not friendOn() then hint="Friendly styling disabled"
            elseif not outdoor() then hint="This area uses Blizzard's native rules"
            else hint="Only accessible native nameplates can use the NQT style" end
            print(("NQT Friendly: %s. Client frames %d; identified friendly players %d; NQT styled %d; unresolved frame bindings %d."):format(
                hint,listed,eligible,drawn,unbound))
            local proxy=safe(UnitExists,"target")==true and "target" or "mouseover"
            local p=safe(nameplate.GetNamePlateForUnit,proxy)
            local u=plateToken(p,true)
            local f=u and visual[u]
            local state=not eligiblePlayer(proxy) and "no other player selected"
                or not modifiable(p) and "no accessible nameplate from WoW"
                or not available(p) and "native nameplate not visible"
                or not u and "native nameplate exists, unit binding unresolved"
                or not friendly(u) and "not a verified friendly player"
                or f and f.plate==p and current[u]=="friend" and safe(f.IsVisible,f)==true and "styled"
                or waiting[u] and "native nameplate pending display data"
                or "native friendly nameplate not styled"
            print(("NQT Friendly %s: %s. WoW player plates %s, overhead player names %s, player distance %s."):format(
                proxy,state,setting(friendlyPlayerKey) or "?",setting("UnitNameFriendlyPlayerName") or "?",
                setting(rangeKey) or "?"))
        end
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

