-- A display-only replacement for the health and casting artwork of an accessible dead
-- creature. Native public loot eligibility is the only source for the icon.
-- Never make a nameplate visible, change a CVar, target, interact or loot.
local _,AT=...
local active,driver
local rows,watch={},{}
local aliasRows,lootRows={},{}
local widgets=setmetatable({},{__mode="k"})
-- Hook only positively owned health artwork. Hooks are permanent but have
-- no authority after the lease is released or the unit/frame changes.
local leases,hooks=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
-- The native cast container is alpha-masked. A cast bar without a dedicated
-- container can animate its own alpha in the engine, so use a separate
-- display-only Hide lease and secure post-hooks; never manufacture a cast.
local castLeases,castHooks=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local hookEpoch,hookGeneration=0,0
local castEvents={UNIT_SPELLCAST_START=true,UNIT_SPELLCAST_STOP=true,UNIT_SPELLCAST_FAILED=true,
    UNIT_SPELLCAST_INTERRUPTED=true,UNIT_SPELLCAST_CHANNEL_START=true,UNIT_SPELLCAST_CHANNEL_STOP=true,
    UNIT_SPELLCAST_EMPOWER_START=true,UNIT_SPELLCAST_EMPOWER_STOP=true}
local castEnds={UNIT_SPELLCAST_STOP=true,UNIT_SPELLCAST_FAILED=true,
    UNIT_SPELLCAST_INTERRUPTED=true,UNIT_SPELLCAST_CHANNEL_STOP=true,UNIT_SPELLCAST_EMPOWER_STOP=true}
local events={"NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","UNIT_HEALTH","UNIT_FLAGS",
    "UNIT_FACTION","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_REGEN_ENABLED",
    "PLAYER_REGEN_DISABLED","LOOT_READY","LOOT_OPENED","LOOT_CLOSED","LOOT_SLOT_CLEARED",
    "PLAYER_TARGET_CHANGED","PLAYER_SOFT_INTERACT_CHANGED","UPDATE_MOUSEOVER_UNIT"}
for e in pairs(castEvents) do events[#events+1]=e end
local function plain(v) return type(issecretvalue)~="function" or not issecretvalue(v) end
local function call(f,...)
    if not plain(f) or type(f)~="function" then return end
    local ok,v=pcall(f,...);if ok and plain(v) then return v end
end
local function field(o,k)
    if not plain(o) or (type(o)~="table" and type(o)~="userdata") then return end
    return call(function() return o[k] end)
end
local function get(o,k,...) return call(field(o,k),o,...) end
local function write(o,k,...)
    local f=field(o,k)
    if type(f)~="function" then return false end
    local ok,res=pcall(f,o,...);return ok and plain(res) and res~=false
end
local function combatKnown()
    local state=call(InCombatLockdown)
    return state==true or state==false
end
local function nativeWrite(o,k,...)
    if not combatKnown() then return false end
    return write(o,k,...)
end
local function num(v) return plain(v) and type(v)=="number" and v==v and v>=0 and v<100000 end
local function token(u) return plain(u) and type(u)=="string" and u:match("^nameplate%d+$")~=nil end
local function ordinaryMember(o,k)
    if not plain(o) or (type(o)~="table" and type(o)~="userdata") then return false end
    local ok,v=pcall(function()return o[k]end)
    if ok and plain(v) then return true,v end
    return false
end
local function accessible(o)
    if not o or get(o,"IsForbidden")~=false then return false end
    local known,can=ordinaryMember(o,"CanBeAccessedInContext")
    return known and (can==nil or type(can)=="function" and call(can,o)==true)
end
local function writable(o)
    if not accessible(o) then return false end
    local known,protected=ordinaryMember(o,"IsProtected")
    if not known then return false end
    if protected~=nil then return type(protected)=="function" and call(protected,o)==false end
    -- Older native texture/font-string regions may not expose IsProtected.
    local t=get(o,"GetObjectType")
    return (t=="Texture" or t=="FontString") and accessible(get(o,"GetParent"))
        and get(get(o,"GetParent"),"IsProtected")==false
end
local function plateFor(u) return call(C_NamePlate and C_NamePlate.GetNamePlateForUnit,u,false) end
local function bound(p)
    if not accessible(p) then return end
    -- The current native GetUnit is authoritative. Its restricted, cold,
    -- malformed, or contradictory receipt must never fall through to a
    -- retained field on a pooled native frame.
    local function ordinaryField(o,k)
        if not plain(o) or (type(o)~="table" and type(o)~="userdata") then return nil,false end
        local ok,v=pcall(function()return o[k]end)
        if not ok or not plain(v) then return nil,false end
        return v,true
    end
    local getter,known=ordinaryField(p,"GetUnit")
    if not known then return end
    if getter~=nil then
        if type(getter)~="function" then return end
        local u=call(getter,p)
        if token(u) then return u end
        return
    end
    -- Allow a legacy ordinary absent getter only with coherent ordinary
    -- public fallback fields; current native method never uses this path.
    local found
    local function witness(o,k)
        local u,readable=ordinaryField(o,k)
        if not readable then return false end
        if u==nil then return true end
        if not token(u) or found and found~=u then return false end
        found=u;return true
    end
    if not witness(p,"unitToken") or not witness(p,"namePlateUnitToken") then return end
    local frame,readable=ordinaryField(p,"UnitFrame")
    if not readable or frame~=nil and not witness(frame,"unit") then return end
    return found
end
local function creatureGUID(g)
    if type(g)=="string" and #g<=128 and g:match("^Creature%-%d+%-") then return g end
end
local function guidFor(u) return creatureGUID(call(UnitGUID,u)) end
local function lootFor(g)
    if not g or type(CanLootUnit)~="function" or not plain(CanLootUnit) then return end
    -- Both flags are required, including the player's own right to loot.
    local ok,has,can=pcall(CanLootUnit,g)
    if ok and plain(has) and plain(can) and type(has)=="boolean" and type(can)=="boolean" then
        return has and can
    end
end
local function iconSize()
    local size=AT.db and AT.db.corpseLootIconSize
    return num(size) and math.max(24,math.min(64,math.floor(size+.5))) or 42
end
local barParts,nativeLootArt
local castDeathState,exactCastRow,hideCast
local restores,restoreList,restoreIndex={}, {}, 1
local function forgetRestore(part)
    local receipt=restores[part]
    if not receipt then return end
    restores[part]=nil
    local last=restoreList[#restoreList]
    restoreList[receipt.index]=last
    if last then last.index=receipt.index end
    restoreList[#restoreList]=nil
end
local function restoreOwner(receipt)
    local raw=call(UnitGUID,receipt.u)
    local p=plateFor(receipt.u)
    if call(UnitExists,receipt.u)==false or type(raw)=="string" and raw~=receipt.guid
        or p and p~=receipt.plate then return false end
    if raw~=receipt.guid or p~=receipt.plate or not accessible(p) then return end
    local u=bound(p)
    if token(u) and u~=receipt.u then return false end
    if u~=receipt.u then return end
    local parent=get(receipt.part,"GetParent")
    if parent and parent~=receipt.parent then return false end
    if parent~=receipt.parent or not writable(receipt.part) then return end
    local parts,stock=barParts(p,receipt.u)
    if receipt.kind=="alpha" then
        if parts[receipt.part]==true then return true end
        return -- current native structure can temporarily be unreadable
    end
    local nativeOwner=field(stock,"SoftTargetFrame")
    if nativeOwner==receipt.parent and field(nativeOwner,"Icon")==receipt.part
        and get(nativeOwner,"GetParent")==stock then return true end
end
local function restoreNativePart(receipt)
    local owned=restoreOwner(receipt)
    if owned==false then return true end
    if owned~=true then return false end
    local part=receipt.part
    -- The active renderer adopts its own pending receipt in maskPart/
    -- marker. Never first publish the old positive alpha or smaller icon
    -- on a still-dead exact current corpse; that would flash the health
    -- bar before the bounded active row receives its turn.
    local row=active and rows[receipt.u]
    if row and (not row.guid or row.guid==receipt.guid)
        and (not row.plate or row.plate==receipt.plate) then
        local dead=call(UnitIsDead,receipt.u)
        if dead==nil then dead=call(UnitIsDeadOrGhost,receipt.u) end
        if dead==true and call(UnitPlayerControlled,receipt.u)~=true then
            if receipt.kind=="alpha" and row.hostile then return false end
            local loot=lootFor(receipt.guid)
            local reaction=call(UnitReaction,"player",receipt.u)
            local mob=row.hostile or call(UnitCanAttack,"player",receipt.u)==true
                or loot==true or num(reaction) and reaction>=1 and reaction<=4
            if mob and (receipt.kind=="alpha" or loot==true and get(part,"IsVisible")==true
                and nativeLootArt and nativeLootArt(part)) then return false end
        end
    end
    if receipt.kind=="alpha" then
        local alpha=get(part,"GetAlpha")
        if not num(alpha) then return false end
        if alpha~=0 then return true end -- a newer ordinary native paint owns it
        return nativeWrite(part,"SetAlpha",receipt.alpha) and get(part,"GetAlpha")==receipt.alpha
    end
    local w,h=get(part,"GetWidth"),get(part,"GetHeight")
    if not (num(w) and num(h)) then return false end
    if w~=receipt.size or h~=receipt.size then return true end
    return nativeWrite(part,"SetSize",receipt.width,receipt.height)
        and get(part,"GetWidth")==receipt.width and get(part,"GetHeight")==receipt.height
end
local function queueRestore(r,part,parent,kind,old)
    if not (r.guid and r.plate and parent) or restores[part] then return end
    local receipt={u=r.u,guid=r.guid,plate=r.plate,part=part,parent=parent,kind=kind,
        alpha=old.alpha,size=old.size,width=old.width,height=old.height,
        nativeStock=r.nativeStock,row=r,index=#restoreList+1}
    if restoreOwner(receipt)==false then return end
    restores[part]=receipt;restoreList[#restoreList+1]=receipt
end
local function retryRestore()
    -- Exceptional releases only. Rotate up to 16 exact owned native art
    -- receipts, never a new nameplate census or native visibility request.
    for _=1,math.min(16,#restoreList) do
        if restoreIndex>#restoreList then restoreIndex=1 end
        local receipt=restoreList[restoreIndex]
        if not receipt then break end
        if restoreNativePart(receipt) then forgetRestore(receipt.part)
        else restoreIndex=restoreIndex+1 end
    end
end
local function stockShape(p)
    local driver=NamePlateDriverFrame
    return plain(driver) and driver and field(p,"driverFrame")==driver
        or field(p,"unitFrameTemplate")=="NamePlateUnitFrameTemplate"
end
local function immediateRelease(r,part,parent,kind,old)
    if not (r.guid and r.plate and parent) then return false end
    local receipt={u=r.u,guid=r.guid,plate=r.plate,part=part,parent=parent,kind=kind,
        alpha=old.alpha,size=old.size,width=old.width,height=old.height}
    local exact=restoreOwner(receipt)
    if exact==true then return true end
    if exact==nil then return nil end
    -- A known current stock child must release its own mask before the
    -- native pool reassigns it (secure clear observer below). Never make
    -- a stale positive alpha/size write on an ordinary new native owner.
    if r.nativeStock or stockShape(r.plate) then return false end
    -- Preserve the existing ordinary legacy/custom synchronous cleanup
    -- of our own still-zero art, but not a detached foreign attachment.
    local attached=get(part,"GetParent")
    if attached~=parent then return attached and false or nil end
    local current=plateFor(r.u)
    if current==r.plate and guidFor(r.u)==r.guid then
        local u=bound(current)
        if not token(u) then return nil end
        if u~=r.u then return false end
    end
    return true
end
local function undoAlpha(r,part)
    local old=r.mask and r.mask[part]
    local parent=r.maskParents and r.maskParents[part]
    if leases[part]==r then leases[part]=nil end
    if r.mask then r.mask[part]=nil end
    if r.maskParents then r.maskParents[part]=nil end
    if old==nil or old==0 then return end
    -- Existing synchronous cleanup of our last zero on ordinary reused
    -- health art remains needed for recycled living nameplates; if the
    -- release cannot be completed legally now, do not carry that authority
    -- forward to a different unit or native attachment.
    local release=immediateRelease(r,part,parent,"alpha",{alpha=old})
    if release==false then return end
    if release==true and writable(part) then
        local alpha=get(part,"GetAlpha")
        if num(alpha) then
            if alpha~=0 then return end
            if nativeWrite(part,"SetAlpha",old) and get(part,"GetAlpha")==old then return end
        end
    end
    queueRestore(r,part,parent,"alpha",{alpha=old})
end
local function undoNative(r)
    local n=r.native
    if n then
        local release=immediateRelease(r,n.icon,n.parent,"size",n)
        if release==false then r.native=nil;return end
        if release==true and writable(n.icon) then
            local w,h=get(n.icon,"GetWidth"),get(n.icon,"GetHeight")
            if num(w) and num(h) then
                if w~=n.size or h~=n.size then r.native=nil;return end
                if nativeWrite(n.icon,"SetSize",n.width,n.height) and get(n.icon,"GetWidth")==n.width
                    and get(n.icon,"GetHeight")==n.height then r.native=nil;return end
            end
        end
        queueRestore(r,n.icon,n.parent,"size",n)
    end
    r.native=nil
end
local function hideOverlay(r)
    local w=r.widget
    if w and w.owner==r then
        write(w.frame,"Hide");w.owner=nil
    end
    r.widget=nil
end
local function releaseCast(r,part)
    if castLeases[part]==r then castLeases[part]=nil end
    if r.castHidden then r.castHidden[part]=nil end
    -- Never call Show on a recycled frame or revive an interrupted cast.
    -- The native/Plater renderer owns visibility for the next actual cast.
end
local function clearVisual(r)
    hideOverlay(r);undoNative(r)
    for part in pairs(r.castHidden or {}) do releaseCast(r,part) end
    for part in pairs(r.mask or {}) do undoAlpha(r,part) end
end
local function release(u)
    local r=rows[u]
    if r then clearVisual(r) end
    rows[u],watch[u]=nil,nil
end
-- Only the ordinary absent native container can use the older direct
-- cast layout. A denied/opaque current parent is not an absent one.
local function nativeCastPair(stock)
    local known,container=ordinaryMember(stock,"CastBarsContainer")
    if not known then return end
    if container==nil then return nil,nil,true end
    if not accessible(container) or get(container,"GetParent")~=stock then return end
    local childOK,cast=ordinaryMember(container,"castBar")
    if childOK and accessible(cast) and get(cast,"GetParent")==container then return container,cast end
end
local function stockParts(p,u,parts,castRoots)
    local stock=field(p,"UnitFrame")
    if not (accessible(stock) and get(stock,"GetParent")==p and field(stock,"unit")==u) then return end
    -- Forever 1.60.1.71619 uses CastBarsContainer.castBar, a separate
    -- dedicated sibling of HealthBarsContainer. Use its ordinary parent
    -- alpha mask first; an exact independently editable cast can retain
    -- the existing child-only Hide path when that mask is ineffective.
    local castContainer,cast,legacy=nativeCastPair(stock)
    if castContainer then
        if writable(castContainer) then parts[castContainer]=true
        elseif writable(cast) then castRoots[cast]=true end
    elseif legacy then
        -- Older renderer: only a named, direct, exact owned cast frame.
        cast=field(stock,"castBar") or field(stock,"CastBar") or field(stock,"CastingBar")
        if writable(cast) and get(cast,"GetParent")==stock then castRoots[cast]=true end
    end
    local bars=field(stock,"HealthBarsContainer")
    local bar=field(bars,"healthBar") or field(stock,"healthBar") or field(stock,"HealthBar")
    if not (accessible(bar) and (get(bar,"GetParent")==stock
        or accessible(bars) and get(bars,"GetParent")==stock and get(bar,"GetParent")==bars)) then return stock,castContainer,cast end
    if writable(bars) and get(bars,"GetParent")==stock and get(bar,"GetParent")==bars then parts[bars]=true end
    if writable(bar) then parts[bar]=true end
    for _,k in ipairs({"healthBarBorder","HealthBarBorder","healthBarBackground","HealthBarBackground"}) do
        local item=field(stock,k)
        if writable(item) and (get(item,"GetParent")==stock or get(item,"GetParent")==bar) then parts[item]=true end
    end
    return stock,castContainer,cast
end
barParts=function(p,u)
    local parts,castRoots={},{}
    local custom=field(p,"unitFramePlater")
    local isLoaded=field(C_AddOns,"IsAddOnLoaded") or IsAddOnLoaded
    if custom and field(p,"unitFrame")==custom and call(isLoaded,"Plater")==true then
        local hp=field(custom,"healthBar")
        if accessible(custom) and field(custom,"PlateFrame")==p
            and field(custom,"namePlateUnitToken")==u and field(custom,"PlaterOnScreen")==true
            and get(custom,"IsVisible")==true then
            if field(hp,"unitFrame")==custom and field(hp,"PlateFrame")==p and writable(hp) then
                parts[hp]=true
                for _,k in ipairs({"healthBarBorder","HealthBarBorder","healthBarBackground","HealthBarBackground"}) do
                    local item=field(custom,k)
                    if writable(item) and (get(item,"GetParent")==custom or get(item,"GetParent")==hp) then parts[item]=true end
                end
            end
            -- Plater constructs castBar as a direct child of the live unit
            -- frame with reciprocal ownership. Its optional castBar2 is
            -- also a direct child but does not always have cached owner fields.
            local cast=field(custom,"castBar")
            if writable(cast) and get(cast,"GetParent")==custom
                and field(cast,"unitFrame")==custom and field(cast,"PlateFrame")==p then castRoots[cast]=true end
            local extra=field(custom,"castBar2")
            if extra~=cast and writable(extra) and get(extra,"GetParent")==custom
                and (field(extra,"unitFrame")==nil or field(extra,"unitFrame")==custom)
                and (field(extra,"PlateFrame")==nil or field(extra,"PlateFrame")==p) then castRoots[extra]=true end
        end
    end
    -- If Plater deliberately uses the stock renderer, these are the exact
    -- current native parts. Only health and cast artwork, never the unit
    -- frame, name, raid/quest marker, click area or other addon widgets.
    local stock,container,cast=stockParts(p,u,parts,castRoots)
    return parts,stock,castRoots,container,cast
end
-- Under a confirmed native corpse lease, a positively ineffective
-- parent mask or an exact independently drawn child is the only reason
-- to acquire an additional child-only Hide lease. Ordinary inherited
-- zero-alpha cast artwork gains no extra observer or native write.
local function nativeCastEscape(r,container,cast)
    if not container or not cast or not r.mask or r.mask[container]==nil or leases[container]~=r
        or not writable(container) or not writable(cast) then return false end
    local alpha,effective=get(container,"GetAlpha"),get(container,"GetEffectiveAlpha")
    if not num(alpha) or alpha>1 or not num(effective) or effective>1 then return false end
    local childAlpha=get(cast,"GetEffectiveAlpha")
    if not num(childAlpha) or childAlpha>1 then return false end
    if effective==0 then
        local known,ignore=ordinaryMember(cast,"IsIgnoringParentAlpha")
        local independent=known and call(ignore,cast)
        if independent~=true and not (independent==false and childAlpha>0) then return false end
    end
    if not accessible(r.plate) then return false end
    local protected=get(r.plate,"IsProtected")
    if protected~=false and protected~=true
        or protected==true and (call(InCombatLockdown)~=false
            or get(r.plate,"CanBeAccessedInContext")~=true) then return false end
    if not exactCastRow(r) or castDeathState(r.u)~=true then return false end
    local stock=field(r.plate,"UnitFrame")
    if not accessible(stock) or get(stock,"GetParent")~=r.plate or field(stock,"unit")~=r.u then return false end
    local current,child=nativeCastPair(stock)
    if current~=container or child~=cast or not writable(cast)
        or get(cast,"GetObjectType")~="StatusBar" then return false end
    local shown=get(cast,"IsShown")
    return shown==true or shown==false
end
-- Exact current native ClearUnit calls the attached stock child's
-- OnUnitCleared after both ordinary unit fields become nil and before
-- returning the child to its pool. Release only our existing masks/size
-- receipt on that unassigned exact stock child, never a custom actor.
local stockClearHooks=setmetatable({},{__mode="k"})
local stockClearAttempts=setmetatable({},{__mode="k"})
-- A secure registration can be temporarily refused. Retry only through
-- ordinary quarter-second refreshes, with a bounded per-owner budget.
-- A failed/partially installed post-hook never gains lease authority.
local function nextHookAttempt(old,r,provider)
    if old and old.accepted then return end
    local same=old and old.guid==r.guid and old.unit==r.u
        and old.generation==hookGeneration and old.provider==provider
    if same and (old.attempts>=4 or hookEpoch<old.retryAt) then return end
    local attempts=same and old.attempts+1 or 1
    return {guid=r.guid,unit=r.u,generation=hookGeneration,provider=provider,
        attempts=attempts,retryAt=hookEpoch+4*2^(attempts-1)}
end
local function acceptsHook(ok,result)
    return ok and plain(result) and (result==nil or result==true)
end
local function observeVisualHook(book,part,method,r,callback)
    local entries=book[part]
    if entries and entries[method] and entries[method].accepted then return end
    local provider=hooksecurefunc
    if not plain(provider) or type(provider)~="function" or type(field(part,method))~="function" then return end
    if not entries then entries={};book[part]=entries end
    local attempt=nextHookAttempt(entries[method],r,provider)
    if not attempt then return end
    entries[method]=attempt
    local ok,result=pcall(provider,part,method,function(self,...)
        if attempt.accepted and entries[method]==attempt then callback(self,...) end
    end)
    if acceptsHook(ok,result) then attempt.accepted=true end
end
local function clearField(o,k)
    if not plain(o) or (type(o)~="table" and type(o)~="userdata") then return false end
    local ok,v=pcall(function()return o[k]end)
    if ok and plain(v) then return true,v end
    return false
end
local function exactStockClear(p,stock,u,receipt)
    local base,mixin,driver=NamePlateBaseMixin,NamePlateUnitFrameMixin,NamePlateDriverFrame
    if not (plain(base) and type(base)=="table" and plain(mixin) and type(mixin)=="table"
        and plain(driver) and type(driver)=="table" and accessible(p) and accessible(stock)
        and get(p,"IsProtected")==false and get(stock,"IsProtected")==false
        and get(stock,"GetParent")==p) then return false end
    local getOK,baseGet=clearField(base,"GetUnit")
    local clearOK,baseClear=clearField(base,"ClearUnit")
    local stockOK,stockClear=clearField(mixin,"OnUnitCleared")
    local function equal(o,k,expected)
        local ok,v=clearField(o,k);return ok and v==expected
    end
    if not (getOK and type(baseGet)=="function" and clearOK and type(baseClear)=="function"
        and stockOK and type(stockClear)=="function"
        and equal(p,"driverFrame",driver) and equal(p,"unitFrameTemplate","NamePlateUnitFrameTemplate")
        and equal(p,"UnitFrame",stock) and equal(p,"GetUnit",baseGet)
        and equal(p,"ClearUnit",baseClear) and equal(stock,"OnUnitCleared",receipt and receipt.method or stockClear)) then return false end
    if type(issecurevariable)=="function" and (call(issecurevariable,p,"UnitFrame")~=true
        or call(issecurevariable,stock,"OnUnitCleared")~=true) then return false end
    local ok,current=pcall(baseGet,p)
    local childOK,child=clearField(stock,"unit")
    return ok and plain(current) and current==u and childOK and child==u
end
local function releaseClearedStock(stock,receipt)
    if stockClearHooks[stock]~=receipt or not combatKnown() then return end
    local p=get(stock,"GetParent")
    local r=receipt.row
    if not exactStockClear(p,stock,nil,receipt) or not r or rows[r.u]~=r
        or r.plate~=p or r.nativeStock~=stock or not r.guid then return end
    -- A positive different public current identity retires stale
    -- authority. Ordinary nil at this exact stock-clear boundary is OK;
    -- an opaque/errored receipt is not.
    local provider=field(C_NamePlate,"GetNamePlateForUnit")
    if not plain(UnitGUID) or type(UnitGUID)~="function" or type(provider)~="function" then return end
    local guidOK,guid=pcall(UnitGUID,r.u)
    local mapOK,mapped=pcall(provider,r.u,false)
    if not guidOK or not plain(guid) or guid~=nil and guid~=r.guid
        or not mapOK or not plain(mapped) or mapped~=nil and mapped~=p then return end
    local parts,casts={},{}
    if stockParts(p,nil,parts,casts)~=stock then return end
    hideOverlay(r)
    for part in pairs(parts)do
        local old=r.mask and r.mask[part]
        local parent=r.maskParents and r.maskParents[part]
        local deferred=restores[part]
        if (old==nil or leases[part]~=r) and deferred and deferred.kind=="alpha"
            and deferred.row==r and deferred.nativeStock==stock and deferred.guid==r.guid then
            old,parent=deferred.alpha,deferred.parent
        end
        if old~=nil and parent and get(part,"GetParent")==parent and writable(part) then
            local alpha=get(part,"GetAlpha")
            if num(alpha) and (alpha~=0 or old==0 or nativeWrite(part,"SetAlpha",old) and get(part,"GetAlpha")==old) then
                if leases[part]==r then leases[part]=nil end
                if r.mask then r.mask[part]=nil end
                if r.maskParents then r.maskParents[part]=nil end
                if deferred and deferred.row==r then forgetRestore(part) end
            end
        end
    end
    local nativeOwner=field(stock,"SoftTargetFrame")
    local icon=field(nativeOwner,"Icon")
    local n=r.native
    local pending=icon and restores[icon]
    if not n and pending and pending.kind=="size" and pending.row==r and pending.nativeStock==stock
        and pending.guid==r.guid then n=pending end
    if n and icon and (n.icon==icon or n.part==icon) and n.parent==nativeOwner
        and get(nativeOwner,"GetParent")==stock and get(icon,"GetParent")==nativeOwner and writable(icon) then
        local w,h=get(icon,"GetWidth"),get(icon,"GetHeight")
        if num(w) and num(h) and (w~=n.size or h~=n.size or nativeWrite(icon,"SetSize",n.width,n.height)
            and get(icon,"GetWidth")==n.width and get(icon,"GetHeight")==n.height) then
            r.native=nil
            if pending and pending.row==r then forgetRestore(icon) end
        end
    end
end
local function rememberNativeClear(p,stock,r)
    local receipt=stock and stockClearHooks[stock]
    -- No repeated native hook-layout proof on an unchanged exact active
    -- corpse. The secure callback revalidates stock identity at release.
    if receipt and receipt.row==r and r.nativeStock==stock then return end
    if not stock or not exactStockClear(p,stock,r.u,receipt) then return end
    if not receipt then
        local provider=hooksecurefunc
        if not plain(provider) or type(provider)~="function" then return end
        local attempt=nextHookAttempt(stockClearAttempts[stock],r,provider)
        if not attempt then return end
        stockClearAttempts[stock]=attempt
        receipt={}
        local hooked,result=pcall(provider,stock,"OnUnitCleared",function(self)
            if plain(self) and self==stock then releaseClearedStock(stock,receipt) end
        end)
        local readable,method=clearField(stock,"OnUnitCleared")
        if not acceptsHook(hooked,result) or not readable or type(method)~="function" then return end
        receipt.method=method;stockClearHooks[stock]=receipt;stockClearAttempts[stock]=nil
    end
    r.nativeStock=stock;receipt.row=r
end
-- Native renderer and third-party nameplate refreshes may publish a positive
-- alpha after this addon's health event, between the corpse polling ticks.
-- Suppress that visual repaint synchronously using a secure post-hook; never
-- override the original method, hide the plate itself, or touch protected art.
local function keepMasked(part)
    local r=leases[part]
    if not active or not r or rows[r.u]~=r or not r.mask or r.mask[part]==nil then return end
    if not combatKnown() then hideOverlay(r);return end
    local alpha=get(part,"GetAlpha")
    if not num(alpha) or alpha<=0 or alpha>1 or not writable(part) then return end
    local p=plateFor(r.u)
    if p~=r.plate or not accessible(p) or bound(p)~=r.u or guidFor(r.u)~=r.guid
        or call(UnitExists,r.u)~=true or call(UnitIsPlayer,r.u)~=false
        or call(UnitPlayerControlled,r.u)==true then return end
    if castDeathState(r.u)~=true then hideOverlay(r);return end
    local parts,_,_,container,cast=barParts(p,r.u)
    if not parts[part] then return end
    if nativeWrite(part,"SetAlpha",0) and get(part,"GetAlpha")==0 then r.mask[part]=alpha end
    if part==container and nativeCastEscape(r,container,cast) then hideCast(r,cast) end
end
local function keepMaskedAlpha(self,value)
    if num(value) and value>0 and value<=1 then keepMasked(self) end
end
local function keepMaskedShown(self,value)
    if plain(value) and value==true then keepMasked(self) end
end
local function maskPart(r,part)
    if not writable(part) then return end
    local alpha=get(part,"GetAlpha")
    if not num(alpha) or alpha>1 then return end
    if leases[part] and leases[part]~=r then
        undoAlpha(leases[part],part)
        alpha=get(part,"GetAlpha")
        if not num(alpha) or alpha>1 then return end
    end
    leases[part]=r
    r.mask=r.mask or {};r.maskParents=r.maskParents or {}
    local pending=restores[part]
    if pending then
        local owned=restoreOwner(pending)
        if owned==false then forgetRestore(part)
        elseif owned==true and pending.kind=="alpha" and pending.guid==r.guid and pending.plate==r.plate then
            if alpha==0 then r.mask[part]=pending.alpha;r.maskParents[part]=pending.parent end
            forgetRestore(part)
        end
    end
    if r.mask[part]==nil then r.mask[part]=alpha;r.maskParents[part]=get(part,"GetParent") end
    observeVisualHook(hooks,part,"SetAlpha",r,keepMaskedAlpha)
    observeVisualHook(hooks,part,"Show",r,keepMasked)
    observeVisualHook(hooks,part,"SetShown",r,keepMaskedShown)
    if alpha~=0 and nativeWrite(part,"SetAlpha",0) and get(part,"GetAlpha")==0 then
        r.mask[part]=alpha
    end
end
-- Cast fades can be native animations that don't call Lua SetAlpha.
-- Hide only the exact unprotected standalone cast display and keep it
-- hidden when the renderer re-shows after an interrupt/death notification.
local function keepCastHidden(part)
    local r=castLeases[part]
    if not active or not r or rows[r.u]~=r or not r.castHidden or not r.castHidden[part]
        or r.hidingCast or not writable(part) or get(part,"IsShown")~=true then return end
    local p=plateFor(r.u)
    if p~=r.plate or not accessible(p) or bound(p)~=r.u or guidFor(r.u)~=r.guid
        or call(UnitExists,r.u)~=true or call(UnitIsPlayer,r.u)~=false
        or call(UnitPlayerControlled,r.u)==true then return end
    if castDeathState(r.u)~=true then hideOverlay(r);return end
    local _,_,castRoots,container,cast=barParts(p,r.u)
    if not castRoots[part] and (part~=cast or not nativeCastEscape(r,container,cast)) then return end
    r.hidingCast=true;nativeWrite(part,"Hide");r.hidingCast=nil
end
local function keepCastShown(self,value)
    if plain(value) and value==true then keepCastHidden(self) end
end
hideCast=function(r,part)
    if not writable(part) then return end
    local old=castLeases[part]
    if old and old~=r then releaseCast(old,part) end
    castLeases[part]=r;r.castHidden=r.castHidden or {};r.castHidden[part]=true
    observeVisualHook(castHooks,part,"Show",r,keepCastHidden)
    observeVisualHook(castHooks,part,"SetShown",r,keepCastShown)
    keepCastHidden(part)
end
local function markerWrite(o,k,...)
    local known,fn=clearField(o,k)
    if not known or type(fn)~="function" then return false end
    local ok,result=pcall(fn,o,...)
    return acceptsHook(ok,result)
end
local bagArt="Interface\\Icons\\INV_Misc_Bag_08"
local function texturePath(v)
    return type(v)=="string" and v~="" and v:lower():gsub("\\","/"):gsub("%.blp$","") or nil
end
local function textureState(icon)
    local hasRead,asset=false,nil
    for _,k in ipairs({"GetTexture","GetTextureFilePath"})do
        local known,fn=clearField(icon,k)
        if not known then return "unknown" end
        if fn~=nil then
            if type(fn)~="function" then return "unknown" end
            local ok,v=pcall(fn,icon)
            if not ok or not plain(v) then return "unknown" end
            hasRead=true
            local path=texturePath(v)
            if path then
                if type(asset)=="string" and asset~=path then return "unknown" end
                asset=path
            elseif type(v)=="number" and v>0 and v<math.huge and v%1==0 then
                local path=texturePath(call(C_Texture and C_Texture.GetFilenameFromFileDataID,v))
                if type(asset)=="string" and path and asset~=path then return "unknown" end
                asset=path or asset or v
            elseif v~=nil and v~="" and v~=0 then return "unknown" end
        end
    end
    if not hasRead then return "legacy" end
    if asset then return "asset",asset end
    return "blank"
end
-- Native cursor selection can prefer quest punctuation over loot even
-- for a positively lootable corpse. Never copy that art into an NQT
-- overlay or enlarge a native quest glyph simply because loot is allowed.
nativeLootArt=function(icon)
    local state,asset=textureState(icon)
    if state=="unknown" then return false end
    local known,getter=clearField(icon,"GetAtlas")
    if not known or getter~=nil and type(getter)~="function" then return false end
    if getter then
        local ok,value=pcall(getter,icon)
        if not ok or not plain(value) then return false end
        if type(value)=="string" and value~="" then
            local cue=value:lower():match("^cursor_crosshair_(.-)_%d+$") or value:lower():match("^cursor_crosshair_(.+)$")
            return cue=="lootall" or cue=="pickup"
        elseif value~=nil and value~="" then return false end
    end
    return state=="asset" and (asset=="interface/cursor/lootall" or asset=="interface/cursor/pickup")
end
local function setMarkerTexture(w,r)
    local state=textureState(w.icon)
    if state=="legacy" then
        if markerWrite(w.icon,"SetTexture",bagArt) then w.artState="legacy";return true end
        return false
    end
    if state=="unknown" then return false end
    -- The exact positive native loot eligibility has already been proven
    -- by update(). The addon-owned replacement is always the standard bag.
    if not markerWrite(w.icon,"SetTexture",nil) or textureState(w.icon)~="blank"
        or not markerWrite(w.icon,"SetTexture",bagArt) then return false end
    local actual,asset=textureState(w.icon)
    if actual~="asset" or asset~=texturePath(bagArt) then return false end
    w.artState,w.art=actual,asset
    return true
end
local function markerArtReady(w)
    local state,asset=textureState(w.icon)
    return w.artState==state and (state=="legacy" or state=="asset" and asset==w.art)
end
local function markerPointMatches(f,p)
    local known,fn=clearField(f,"GetPoint")
    if not known then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local ok,a,b,c,d,e=pcall(fn,f,1)
    return ok and plain(a) and plain(b) and plain(c) and plain(d) and plain(e)
        and a=="BOTTOM" and b==p and c=="TOP" and d==0 and e==6
end
local function prepareMarker(w,p)
    local f=w.frame
    if not accessible(f) or get(f,"IsProtected")~=false or get(f,"GetParent")~=p then return false end
    if not w.ready or not markerPointMatches(f,p) then
        w.ready=nil
        if not markerWrite(f,"Hide") or get(f,"IsShown")~=false or not markerWrite(f,"EnableMouse",false) then return false end
        local known,clear=clearField(f,"ClearAllPoints")
        if not known or clear~=nil and not markerWrite(f,"ClearAllPoints") then return false end
        if not markerWrite(f,"SetPoint","BOTTOM",p,"TOP",0,6) or not markerPointMatches(f,p) then return false end
        if not w.icon then w.icon=get(f,"CreateTexture",nil,"OVERLAY") end
        if not accessible(w.icon) or get(w.icon,"GetParent")~=f or not markerWrite(w.icon,"SetAllPoints",f) then return false end
        w.ready=true
    end
    return accessible(w.icon) and get(w.icon,"GetParent")==f
end
local function newMarkerDraft(p,r)
    if r.overlayRefused then return end
    local f=call(CreateFrame,"Frame",nil,p)
    if not plain(f) or type(f)~="table" and type(f)~="userdata" then r.overlayRefused=true;return end
    local w={frame=f,draftGeneration=hookGeneration}
    widgets[p]=w
    return w
end
local function marker(p,r,stock,loot)
    local nativeOwner=field(stock,"SoftTargetFrame")
    local native=field(nativeOwner,"Icon")
    if native and not (accessible(nativeOwner) and get(nativeOwner,"GetParent")==stock
        and accessible(native) and get(native,"GetParent")==nativeOwner) then
        -- Native region identity is unavailable: leave it untouched, and
        -- don't create a potentially duplicate replacement.
        hideOverlay(r);undoNative(r);return
    end
    local visible=accessible(native) and get(native,"IsVisible")
    local alpha=accessible(native) and (field(native,"GetEffectiveAlpha")
        and get(native,"GetEffectiveAlpha") or get(native,"GetAlpha"))
    local nativeVisible=visible==true and num(alpha) and alpha>0
    if not loot then hideOverlay(r);undoNative(r);return end
    local size=iconSize()
    if nativeVisible then
        -- Preserve any native quest, service, hostile or unreadable art
        -- at its native size. Only a positively identified loot cursor
        -- can replace our own bag and receive the enlargement lease.
        if not nativeLootArt(native) then hideOverlay(r);undoNative(r);return end
        -- The shown native loot/interact cursor already occupies this
        -- corpse's marker. Enlarge it instead of drawing a second icon.
        hideOverlay(r)
        if r.native and (r.native.icon~=native or r.native.size~=size
            or get(native,"GetWidth")~=r.native.size or get(native,"GetHeight")~=r.native.size) then undoNative(r) end
        if not r.native and writable(native) then
            local pending=restores[native]
            if pending then
                local owned=restoreOwner(pending)
                if owned==false then forgetRestore(native)
                elseif owned==true and pending.kind=="size" and pending.guid==r.guid and pending.plate==r.plate then
                    if get(native,"GetWidth")==pending.size and get(native,"GetHeight")==pending.size then
                        r.native={icon=native,parent=pending.parent,width=pending.width,height=pending.height,size=pending.size}
                    end
                    forgetRestore(native)
                end
            end
            local w,h=get(native,"GetWidth"),get(native,"GetHeight")
            if not r.native and num(w) and num(h) and w>0 and h>0 and w<size and h<size
                and nativeWrite(native,"SetSize",size,size) and get(native,"GetWidth")==size and get(native,"GetHeight")==size then
                r.native={icon=native,parent=nativeOwner,width=w,height=h,size=size}
            end
        end
        return
    end
    undoNative(r)
    -- If an existing native region is unreadable, do not risk drawing
    -- a competing second icon over it.
    if native and (not accessible(native) or visible==nil or visible==true and not num(alpha)) then
        hideOverlay(r);return
    end
    if not accessible(p) or get(p,"IsVisible")~=true or get(p,"IsAnchoringRestricted")==true then
        hideOverlay(r);return
    end
    local w=widgets[p]
    if not w then
        -- Retain exactly one same-plate draft. A temporary native anchor
        -- or texture refusal must not leak a frame every polling tick.
        w=newMarkerDraft(p,r)
    end
    if not w then return end
    if not prepareMarker(w,p) then
        -- An already hidden draft that remains unrepairable following
        -- an ordinary native world/combat context transition may retire
        -- once. Never replace an uncertain/visible old draft.
        if not w.ready and w.draftGeneration~=hookGeneration and get(w.frame,"IsShown")==false then
            if w.owner then w.owner.widget=nil;w.owner=nil end
            w=newMarkerDraft(p,r)
        else hideOverlay(r);return end
        if not w or not prepareMarker(w,p) then hideOverlay(r);return end
    end
    if w.owner~=r then
        if w.owner then w.owner.widget=nil end
        w.owner,r.widget=r,w
        w.artState,w.art=nil,nil
    end
    if not markerArtReady(w) then
        if not markerWrite(w.frame,"Hide") or get(w.frame,"IsShown")~=false or not setMarkerTexture(w,r) then
            hideOverlay(r);return
        end
    end
    if w.size~=size or get(w.frame,"GetWidth")~=size or get(w.frame,"GetHeight")~=size then
        if not markerWrite(w.frame,"SetSize",size,size) or get(w.frame,"GetWidth")~=size or get(w.frame,"GetHeight")~=size then
            hideOverlay(r);return
        end
        w.size=size
    end
    if get(w.frame,"IsShown")~=true and not markerWrite(w.frame,"Show") or get(w.frame,"IsShown")~=true then
        hideOverlay(r);return
    end
end
-- Ordinary native death receipt: a secret or failed method/result is
-- not the same as an ordinary absent legacy method or nil return.
castDeathState=function(u)
    local provider=UnitIsDead
    if not plain(provider) then return end
    if provider~=nil then
        if type(provider)~="function" then return end
        local ok,v=pcall(provider,u)
        if not ok or not plain(v) then return end
        if v~=nil then if type(v)=="boolean" then return v end;return end
    end
    local other=UnitIsDeadOrGhost
    if not plain(other) or type(other)~="function" then return end
    local ok,v=pcall(other,u)
    if ok and plain(v) and type(v)=="boolean" then return v end
end
exactCastRow=function(r)
    if not r or not r.guid or not r.plate or rows[r.u]~=r or not combatKnown() then return false end
    local p=plateFor(r.u)
    return p==r.plate and accessible(p) and bound(p)==r.u and guidFor(r.u)==r.guid
        and call(UnitExists,r.u)==true and call(UnitIsPlayer,r.u)==false
        and call(UnitPlayerControlled,r.u)==false
end
local function stopCastRetry(r)
    r.castDeathRetry=nil;watch[r.u]=nil
end
local function update(u,onRetryTick,castEvidence)
    local r=rows[u]
    if not r then return end
    local pending=r.castDeathRetry
    local strictCast=castEvidence or pending~=nil
    if pending then
        local t=call(GetTime)
        if not exactCastRow(r) or r.guid~=pending.guid or r.plate~=pending.plate
            or type(t)~="number" or t~=t or t<0 or t>=math.huge
            or t<pending.started or t>=pending.expires then stopCastRetry(r);return end
        local dead=castDeathState(u)
        if dead==true then r.castDeathRetry=nil -- normal exact corpse renderer below
        elseif dead~=false then stopCastRetry(r);return
        else
            local hp=call(UnitHealth,u)
            if hp~=0 then
                if type(hp)=="number" and hp>0 then r.castDeathSpent=nil end
                stopCastRetry(r);return
            end
            -- Positive zero is only a bounded confirmation request.
            -- It must never hide an interrupted living cast/bar.
            if onRetryTick then pending.left=pending.left-1 end
            if pending.left<=0 then stopCastRetry(r) else watch[u]=true end
            return
        end
    end
    local raw=call(UnitGUID,u)
    local g=creatureGUID(raw)
    -- Native player/pet/object GUIDs are ordinary negative evidence.
    -- Retire them immediately instead of wasting the delayed-frame retry
    -- on a crowd of friendly player nameplates.
    if type(raw)=="string" and not g or call(UnitIsPlayer,u)==true then release(u);return end
    local p=plateFor(u)
    if not (accessible(p) and bound(p)==u and g and call(UnitExists,u)==true and call(UnitIsPlayer,u)==false) then
        clearVisual(r)
        if r.retry>0 then r.retry=r.retry-1;watch[u]=true else watch[u]=nil end
        return
    end
    if r.guid and (r.guid~=g or r.plate~=p) then
        clearVisual(r);r.hostile=nil;r.overlayRefused=nil;r.deadRetry=nil;r.nativeStock=nil
        r.castDeathRetry=nil;r.castDeathSpent=nil
    end
    r.guid,r.plate=g,p
    if type(UnitPlayerControlled)=="function" and call(UnitPlayerControlled,u)==true then release(u);return end
    local dead=castDeathState(u)
    if dead==nil then
        -- Preserve the exact old native lease until ordinary owner/death
        -- evidence returns. An unavailable primary death API is neither
        -- living nor dead, and cannot grant native writes or restoration.
        hideOverlay(r)
        if pending then stopCastRetry(r)
        elseif not strictCast then
            if r.retry>0 then r.retry=r.retry-1;watch[u]=true else watch[u]=nil end
        end
        return
    end
    if dead~=true then
        clearVisual(r)
        if dead==false then
            r.hostile=call(UnitCanAttack,"player",u)==true or r.hostile
            if (r.deadRetry or 0)>0 then r.deadRetry=r.deadRetry-1;watch[u]=true else watch[u]=nil end
        elseif r.retry>0 then r.retry=r.retry-1;watch[u]=true else watch[u]=nil end
        return
    end
    local loot=lootFor(g)
    local reaction=call(UnitReaction,"player",u)
    local mob=r.hostile or call(UnitCanAttack,"player",u)==true or loot==true
        or num(reaction) and reaction>=1 and reaction<=4
    if not mob then clearVisual(r);watch[u]=nil;return end
    -- This stays current after a loot is taken or a different mob reuses
    -- the plate. Poll only the exposed, positively dead creature rows.
    r.hostile=true;watch[u]=true
    -- Keep exact receipt ownership for ordinary recovery, but do not
    -- repaint native regions or draw detached competing art while the
    -- native combat contract is temporarily unavailable.
    if not combatKnown() then hideOverlay(r);return end
    -- A confirmed native corpse can coexist with a stale NQT threat label
    -- if death settled on this bounded retry after the last threat event.
    -- The optional sibling owns and validates removal of its own art only.
    if type(AT.HideEnemyThreatForCorpse)=="function" then call(AT.HideEnemyThreatForCorpse,u,p,g) end
    local parts,stock,castRoots,container,cast=barParts(p,u)
    rememberNativeClear(p,stock,r)
    for part in pairs(r.mask or {}) do if not parts[part] then undoAlpha(r,part) end end
    for part in pairs(parts) do maskPart(r,part) end
    if nativeCastEscape(r,container,cast) then castRoots[cast]=true end
    for part in pairs(r.castHidden or {}) do if not castRoots[part] then releaseCast(r,part) end end
    for part in pairs(castRoots) do hideCast(r,part) end
    marker(p,r,stock,loot==true)
end
local elapsed,ticking,watchIndex=0,false,1
local function onTick(_,dt)
    elapsed=elapsed+dt
    if elapsed<.25 then return end
    elapsed=0;hookEpoch=hookEpoch+1
    -- No live-nameplate census or scan on every frame.
    local batch={}
    for u in pairs(watch) do batch[#batch+1]=u end
    if #batch>0 then
        table.sort(batch)
        if watchIndex>#batch then watchIndex=1 end
        for _=1,math.min(32,#batch) do
            update(batch[watchIndex],true);watchIndex=watchIndex%#batch+1
        end
    end
    retryRestore()
    if not next(watch) and #restoreList==0 then driver:SetScript("OnUpdate",nil);ticking=false end
end
local function wake()
    if driver and not ticking and (next(watch) or #restoreList>0) then driver:SetScript("OnUpdate",onTick);ticking=true end
end
local function add(u)
    if not token(u) then return end
    release(u);rows[u]={u=u,retry=8,mask={}}
    update(u);wake()
end
local function clear()
    for u in pairs(rows) do release(u) end
    if driver then driver:SetScript("OnUpdate",nil) end
    elapsed,ticking,watchIndex=0,false,1
    aliasRows,lootRows={},{}
    wake()
end
local function seed()
    local list=call(C_NamePlate and C_NamePlate.GetNamePlates)
    if type(list)~="table" then return end
    -- Native driver uses pairs over this ordinary public table, not a
    -- dense array. Adopt only exact current accessible owner tokens in
    -- the existing bounded one-time seed; no extra scan or polling.
    local cursor
    for _=1,1024 do
        local ok,key,p=pcall(next,list,cursor)
        if not ok or not plain(key) or key==nil then return end
        cursor=key
        if plain(p) and (type(p)=="table" or type(p)=="userdata") then
            local u=bound(p)
            if token(u) and plateFor(u)==p and not rows[u] then add(u) end
        end
    end
end
-- Ordinary aliases are only evidence for the currently exposed native
-- plate. Remember the previous exact identity so moving the soft target
-- also clears its former native cursor lease, without scanning all corpses.
local aliases={"target","softinteract","mouseover"}
local function aliasReceipt(alias)
    local g=guidFor(alias)
    if not g then return end
    local p=plateFor(alias)
    if not accessible(p) then return end
    local u=bound(p)
    local r=token(u) and rows[u]
    if r and plateFor(u)==p and guidFor(u)==g then
        return {u=u,row=r,plate=p,guid=g}
    end
end
local function refreshEvent(e)
    local todo={}
    local function retain(r)
        if r and rows[r.u]==r.row and plateFor(r.u)==r.plate and guidFor(r.u)==r.guid then
            todo[r.u]=true
        end
    end
    local current={}
    for _,alias in ipairs(aliases) do
        retain(aliasRows[alias])
        local receipt=aliasReceipt(alias)
        current[alias]=receipt
        retain(receipt)
    end
    aliasRows=current
    local lootEvent=e=="LOOT_READY" or e=="LOOT_OPENED" or e=="LOOT_CLOSED" or e=="LOOT_SLOT_CLEARED"
    if lootEvent then
        -- An exact focus may disappear before the last loot event. Refresh
        -- those still exposed former focus rows too; no assumption that an
        -- alias was the actual loot source and no inventory/slot inspection.
        for _,alias in ipairs(aliases) do retain(lootRows[alias]) end
        if e=="LOOT_READY" then lootRows=current
        elseif e=="LOOT_OPENED" then
            for _,alias in ipairs(aliases) do
                if current[alias] then lootRows[alias]=current[alias] end
            end
        elseif e=="LOOT_CLOSED" then lootRows={} end
    end
    -- Small ordinary encounters retain immediate updates. In a crowd,
    -- ambiguous notifications do not each synchronously traverse the watch;
    -- the existing 32-per-quarter-second rotation checks native loot state.
    local small={}
    for id in pairs(watch) do
        small[#small+1]=id
        if #small>8 then break end
    end
    if #small<=8 then for _,id in ipairs(small) do todo[id]=true end end
    for id in pairs(todo) do update(id) end
    wake()
end
local function refreshHealthRow(u,e)
    if e=="UNIT_HEALTH" and rows[u] and rows[u].castDeathSpent then
        local hp=call(UnitHealth,u)
        if type(hp)=="number" and hp>0 then rows[u].castDeathSpent=nil end
    end
    update(u)
    -- A readable zero can precede the native death flag. It only arms
    -- the same bounded retry for an exact existing hostile row, never
    -- hides a living bar or decides that a mob is dead.
    if e=="UNIT_HEALTH" and rows[u] and rows[u].hostile and not watch[u]
        and call(UnitHealth,u)==0 and castDeathState(u)==false then rows[u].deadRetry=4;watch[u]=true end
    wake()
end
-- A cast termination may precede the ordinary native death bit, even
-- after the earlier zero-health event. Confirm only an exact existing
-- hostile row with ordinary positive-zero health; never infer death.
local function castRowEvent(r,e)
    if not r then return end
    local u=r.u
    local dead=castDeathState(u)
    if dead==true or next(r.mask or {}) or next(r.castHidden or {}) then update(u,false,true);wake();return end
    if not castEnds[e] or dead~=false or not r.hostile or not exactCastRow(r) then return end
    local hp=call(UnitHealth,u)
    if type(hp)=="number" and hp>0 then r.castDeathSpent=nil;return end
    if hp~=0 or r.castDeathSpent or r.castDeathRetry then return end
    local t=call(GetTime)
    if type(t)~="number" or t~=t or t<0 or t>=math.huge then return end
    r.castDeathSpent=true
    r.castDeathRetry={guid=r.guid,plate=r.plate,left=4,started=t,expires=t+1.25}
    watch[u]=true;wake()
end
local function castAliasRow(alias)
    local exact=aliasReceipt(alias)
    if exact then return exact.row end
    -- Only ordinary nil map permits the existing row lookup fallback;
    -- never adopt a conflicting, secret, rejected or inaccessible alias.
    local provider=field(C_NamePlate,"GetNamePlateForUnit")
    if type(provider)~="function" then return end
    local ok,p=pcall(provider,alias,false)
    if not ok or not plain(p) or p~=nil then return end
    local g=guidFor(alias)
    if not g then return end
    local found,count
    count=0
    for _,r in pairs(rows) do
        count=count+1;if count>1024 then return end
        if r.guid==g and exactCastRow(r) and call(UnitIsUnit,alias,r.u)==true then
            if found then return end
            found=r
        end
    end
    return found
end
local function event(_,e,u)
    if not active then return end
    if e=="NAME_PLATE_UNIT_ADDED" then add(u)
    elseif e=="NAME_PLATE_UNIT_REMOVED" then if token(u) then release(u);wake() end
    elseif e=="PLAYER_LEAVING_WORLD" then clear()
    elseif e=="PLAYER_ENTERING_WORLD" then hookGeneration=hookGeneration+1;clear();seed()
    elseif castEvents[e] then
        -- Ignore party/player cast traffic. Reconcile only an exact exposed
        -- row; live interrupts never authorize hiding a cast. A genuine new
        -- cast on a recycled living unit restores any old corpse masks.
        if token(u) and rows[u] then
            castRowEvent(rows[u],e)
        elseif plain(u) and (u=="target" or u=="mouseover" or u=="softinteract") then
            local dead=castDeathState(u)
            if dead==true or castEnds[e] and dead==false and call(UnitHealth,u)==0 then castRowEvent(castAliasRow(u),e) end
        end
    elseif token(u) and rows[u] then
        refreshHealthRow(u,e)
    elseif e=="UNIT_HEALTH" or e=="UNIT_FLAGS" or e=="UNIT_FACTION" then
        -- Some variants report a target alias instead of a nameplate token.
        -- For the early zero-health path require the same exact accessible
        -- native plate/token/GUID receipt used by cursor notifications, and
        -- re-read health on that nameplate before arming a bounded retry.
        if plain(u) and (u=="target" or u=="mouseover" or u=="softinteract") then
            local dead=castDeathState(u)
            if dead==true or dead==false and e=="UNIT_HEALTH" and call(UnitHealth,u)==0 then
                local receipt=aliasReceipt(u)
                if receipt then refreshHealthRow(receipt.u,e)
                elseif dead==true then
                    -- Preserve the existing exact-GUID recovery for a
                    -- confirmed dead alias whose direct plate API is cold.
                    local g=guidFor(u)
                    if g then for id,row in pairs(rows) do if row.guid==g then update(id);break end end;wake() end
                end
            end
        end
    elseif e=="PLAYER_REGEN_ENABLED" or e=="PLAYER_REGEN_DISABLED" then
        hookGeneration=hookGeneration+1
        for id,row in pairs(rows) do row.overlayRefused=nil;update(id) end
        wake()
    else
        refreshEvent(e)
    end
end
function AT.RefreshCorpseLootPlates()
    local wanted=AT.db and AT.db.enabled~=false and AT.db.corpseLootPlates==true
        and C_NamePlate and type(CreateFrame)=="function" and true or false
    if wanted==active then
        if wanted then for u in pairs(watch) do update(u) end;wake() end
        return
    end
    active=wanted
    if wanted then
        if not driver then driver=CreateFrame("Frame");driver:SetScript("OnEvent",event) end
        -- Missing optional events in a different client must not abort
        -- login or subsequent module initialization.
        for _,e in ipairs(events) do pcall(driver.RegisterEvent,driver,e) end
        seed()
    elseif driver then
        driver:UnregisterAllEvents();clear()
    end
end
