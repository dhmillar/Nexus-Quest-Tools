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
local castEvents={UNIT_SPELLCAST_START=true,UNIT_SPELLCAST_STOP=true,UNIT_SPELLCAST_FAILED=true,
    UNIT_SPELLCAST_INTERRUPTED=true,UNIT_SPELLCAST_CHANNEL_START=true,UNIT_SPELLCAST_CHANNEL_STOP=true,
    UNIT_SPELLCAST_EMPOWER_START=true,UNIT_SPELLCAST_EMPOWER_STOP=true}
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
local function accessible(o)
    return o and get(o,"IsForbidden")==false
        and (not field(o,"CanBeAccessedInContext") or get(o,"CanBeAccessedInContext")==true)
end
local function writable(o)
    if not accessible(o) then return false end
    if field(o,"IsProtected") then return get(o,"IsProtected")==false end
    -- Older native texture/font-string regions may not expose IsProtected.
    local t=get(o,"GetObjectType")
    return (t=="Texture" or t=="FontString") and accessible(get(o,"GetParent"))
        and get(get(o,"GetParent"),"IsProtected")==false
end
local function plateFor(u) return call(C_NamePlate and C_NamePlate.GetNamePlateForUnit,u,false) end
local function bound(p)
    return get(p,"GetUnit") or field(p,"unitToken") or field(p,"namePlateUnitToken")
        or field(field(p,"UnitFrame"),"unit")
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
local barParts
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
            if mob and (receipt.kind=="alpha" or loot==true and get(part,"IsVisible")==true) then return false end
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
        alpha=old.alpha,size=old.size,width=old.width,height=old.height,index=#restoreList+1}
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
    if writable(part) then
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
        if writable(n.icon) then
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
local function stockParts(p,u,parts,castRoots)
    local stock=field(p,"UnitFrame")
    if not (accessible(stock) and get(stock,"GetParent")==p and field(stock,"unit")==u) then return end
    -- Forever 1.60.1.71619 uses CastBarsContainer.castBar, a separate
    -- dedicated sibling of HealthBarsContainer. Masking the outer container
    -- keeps the bar, icon, text and child fade animation invisible without
    -- touching the unit frame or the sibling WidgetContainer/quest marker.
    local castContainer=field(stock,"CastBarsContainer")
    local cast=field(castContainer,"castBar")
    if accessible(castContainer) and get(castContainer,"GetParent")==stock
        and accessible(cast) and get(cast,"GetParent")==castContainer then
        if writable(castContainer) then parts[castContainer]=true
        elseif writable(cast) then castRoots[cast]=true end
    elseif not castContainer then
        -- Older renderer: only a named, direct, exact owned cast frame.
        cast=field(stock,"castBar") or field(stock,"CastBar") or field(stock,"CastingBar")
        if writable(cast) and get(cast,"GetParent")==stock then castRoots[cast]=true end
    end
    local bars=field(stock,"HealthBarsContainer")
    local bar=field(bars,"healthBar") or field(stock,"healthBar") or field(stock,"HealthBar")
    if not (accessible(bar) and (get(bar,"GetParent")==stock
        or accessible(bars) and get(bars,"GetParent")==stock and get(bar,"GetParent")==bars)) then return stock end
    if writable(bars) and get(bars,"GetParent")==stock and get(bar,"GetParent")==bars then parts[bars]=true end
    if writable(bar) then parts[bar]=true end
    for _,k in ipairs({"healthBarBorder","HealthBarBorder","healthBarBackground","HealthBarBackground"}) do
        local item=field(stock,k)
        if writable(item) and (get(item,"GetParent")==stock or get(item,"GetParent")==bar) then parts[item]=true end
    end
    return stock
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
    local stock=stockParts(p,u,parts,castRoots)
    return parts,stock,castRoots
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
    local dead=call(UnitIsDead,r.u)
    if dead==nil then dead=call(UnitIsDeadOrGhost,r.u) end
    if dead~=true then return end
    local parts=barParts(p,r.u)
    if not parts[part] then return end
    if nativeWrite(part,"SetAlpha",0) and get(part,"GetAlpha")==0 then r.mask[part]=alpha end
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
    if type(hooksecurefunc)=="function" and not hooks[part] then
        hooks[part]=true
        pcall(hooksecurefunc,part,"SetAlpha",function(self,value)
            -- Our own zero write is ignored, including on recursive callbacks.
            if num(value) and value>0 and value<=1 then keepMasked(self) end
        end)
        if type(field(part,"Show"))=="function" then
            pcall(hooksecurefunc,part,"Show",keepMasked)
        end
        if type(field(part,"SetShown"))=="function" then
            pcall(hooksecurefunc,part,"SetShown",function(self,value)
                if plain(value) and value==true then keepMasked(self) end
            end)
        end
    end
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
    local dead=call(UnitIsDead,r.u)
    if dead==nil then dead=call(UnitIsDeadOrGhost,r.u) end
    if dead~=true then return end
    local _,_,castRoots=barParts(p,r.u)
    if not castRoots[part] then return end
    r.hidingCast=true;nativeWrite(part,"Hide");r.hidingCast=nil
end
local function hideCast(r,part)
    if not writable(part) then return end
    local old=castLeases[part]
    if old and old~=r then releaseCast(old,part) end
    castLeases[part]=r;r.castHidden=r.castHidden or {};r.castHidden[part]=true
    if type(hooksecurefunc)=="function" and not castHooks[part] then
        castHooks[part]=true
        if type(field(part,"Show"))=="function" then pcall(hooksecurefunc,part,"Show",keepCastHidden) end
        if type(field(part,"SetShown"))=="function" then
            pcall(hooksecurefunc,part,"SetShown",function(self,value)
                if plain(value) and value==true then keepCastHidden(self) end
            end)
        end
    end
    keepCastHidden(part)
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
        if r.overlayRefused then return end
        local f=call(CreateFrame,"Frame",nil,p)
        if not accessible(f) or get(f,"IsProtected")~=false then r.overlayRefused=true;return end
        write(f,"Hide")
        if not write(f,"EnableMouse",false) or not write(f,"SetPoint","BOTTOM",p,"TOP",0,6) then r.overlayRefused=true;return end
        local tex=get(f,"CreateTexture",nil,"OVERLAY")
        if not accessible(tex) or not write(tex,"SetAllPoints",f) then r.overlayRefused=true;return end
        w={frame=f,icon=tex};widgets[p]=w
    end
    if w.owner~=r then
        if w.owner then w.owner.widget=nil end
        w.owner,r.widget=r,w
        -- Use the native cursor art when exposed, otherwise a standard
        -- game bag icon, never an invented lootability signal.
        if call(SetUnitCursorTexture,w.icon,r.u,nil,nil,true)~=true then
            if not write(w.icon,"SetTexture","Interface\\Icons\\INV_Misc_Bag_08") then
                hideOverlay(r);return
            end
        end
    end
    if w.size~=size then
        if not write(w.frame,"SetSize",size,size) then hideOverlay(r);return end
        w.size=size
    end
    if get(w.frame,"IsShown")~=true and not write(w.frame,"Show") then hideOverlay(r) end
end
local function update(u)
    local r=rows[u]
    if not r then return end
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
        clearVisual(r);r.hostile=nil;r.overlayRefused=nil;r.deadRetry=nil
    end
    r.guid,r.plate=g,p
    if type(UnitPlayerControlled)=="function" and call(UnitPlayerControlled,u)==true then release(u);return end
    local dead=call(UnitIsDead,u)
    if dead==nil then dead=call(UnitIsDeadOrGhost,u) end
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
    local parts,stock,castRoots=barParts(p,u)
    for part in pairs(r.mask or {}) do if not parts[part] then undoAlpha(r,part) end end
    for part in pairs(r.castHidden or {}) do if not castRoots[part] then releaseCast(r,part) end end
    for part in pairs(parts) do maskPart(r,part) end
    for part in pairs(castRoots) do hideCast(r,part) end
    marker(p,r,stock,loot==true)
end
local elapsed,ticking,watchIndex=0,false,1
local function onTick(_,dt)
    elapsed=elapsed+dt
    if elapsed<.25 then return end
    elapsed=0
    -- No live-nameplate census or scan on every frame.
    local batch={}
    for u in pairs(watch) do batch[#batch+1]=u end
    if #batch>0 then
        table.sort(batch)
        if watchIndex>#batch then watchIndex=1 end
        for _=1,math.min(32,#batch) do
            update(batch[watchIndex]);watchIndex=watchIndex%#batch+1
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
    for _,p in ipairs(list) do
        local u=bound(p)
        if token(u) and plateFor(u)==p and not rows[u] then add(u) end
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
    update(u)
    -- A readable zero can precede the native death flag. It only arms
    -- the same bounded retry for an exact existing hostile row, never
    -- hides a living bar or decides that a mob is dead.
    if e=="UNIT_HEALTH" and rows[u] and rows[u].hostile and not watch[u]
        and call(UnitHealth,u)==0 then rows[u].deadRetry=4;watch[u]=true end
    wake()
end
local function event(_,e,u)
    if not active then return end
    if e=="NAME_PLATE_UNIT_ADDED" then add(u)
    elseif e=="NAME_PLATE_UNIT_REMOVED" then if token(u) then release(u);wake() end
    elseif e=="PLAYER_LEAVING_WORLD" then clear()
    elseif e=="PLAYER_ENTERING_WORLD" then clear();seed()
    elseif castEvents[e] then
        -- Ignore party/player cast traffic. Reconcile only an exact exposed
        -- row; live interrupts never authorize hiding a cast. A genuine new
        -- cast on a recycled living unit restores any old corpse masks.
        if token(u) and rows[u] then
            local r=rows[u]
            if call(UnitIsDead,u)==true or next(r.mask or {}) or next(r.castHidden or {}) then update(u);wake() end
        elseif plain(u) and (u=="target" or u=="mouseover" or u=="softinteract") and call(UnitIsDead,u)==true then
            local receipt=aliasReceipt(u)
            if receipt then update(receipt.u);wake() end
        end
    elseif token(u) and rows[u] then
        refreshHealthRow(u,e)
    elseif e=="UNIT_HEALTH" or e=="UNIT_FLAGS" or e=="UNIT_FACTION" then
        -- Some variants report a target alias instead of a nameplate token.
        -- For the early zero-health path require the same exact accessible
        -- native plate/token/GUID receipt used by cursor notifications, and
        -- re-read health on that nameplate before arming a bounded retry.
        if plain(u) and (u=="target" or u=="mouseover" or u=="softinteract") then
            local dead=call(UnitIsDead,u)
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
