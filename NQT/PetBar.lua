local _,AT=...
local bar,events,listening,anchoredPlate,anchoredToken
local tokenHint,removedPlate,recheck,bootstrapGeneration,cvarRetried
local missAt,missAPI,missProvider
local healthColorCurve,renderStatus,followElapsed,healthElapsed
local refreshOwnHealth,ownHealthReady,ownArtReady
local xpListening=false
local masked={}
local anchors=setmetatable({},{__mode="k"})
local stockHooks=setmetatable({},{__mode="k"})
local sharedOwnAlpha,sharedNamedAlpha=setmetatable({},{__mode="k"}),setmetatable({},{__mode="k"})
local confirmedToken
local namedDriver,namedElapsed,namedWatchScope
local ownHealthRefresh={}
local namedBars,namedCache={},setmetatable({},{__mode="k"})
local namedMasks,namedHooks,namedWriting={},setmetatable({},{__mode="k"})
local filteredBars,updateFiltered,dropFiltered={},nil,nil
local pendingNativePetAdd={}
local settingMode,leasePending,writing
local petRetryAt,recoveryListening,pendingPetApply
local modernPetCVar="nameplateShowFriendlyPlayerPets"
local legacyPetCVar="nameplateShowFriendlyPets"
local function read(fn,unit,kind)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,unit)
    if ok and (not issecretvalue or not issecretvalue(value)) and type(value)==kind then return value end
end
local function finite(value)
    return (not issecretvalue or not issecretvalue(value)) and type(value)=="number" and value==value and math.abs(value)<math.huge
end
local function safe(fn,...)
    if type(fn)~="function" then return end
    local ok,value=pcall(fn,...)
    if ok and (not issecretvalue or not issecretvalue(value)) then return value end
end
local function ordinary(v)return not issecretvalue or not issecretvalue(v)end
local function cvarProvider(name,legacy)
    if not ordinary(C_CVar) then return nil,false end
    if C_CVar~=nil then
        if type(C_CVar)~="table" then return nil,false end
        local ok,value=pcall(function()return C_CVar[name]end)
        if not ok or not ordinary(value) or value~=nil and type(value)~="function" then return nil,false end
        if type(value)=="function" then return value,true end
    end
    if ordinary(legacy) and type(legacy)=="function" then return legacy,false end
end
local function cvarsReady()
    if not ordinary(C_CVar) then return false end
    if C_CVar==nil then return true end
    if type(C_CVar)~="table" then return false end
    local ok,loaded=pcall(function()return C_CVar.AreCVarsLoaded end)
    if not ok or not ordinary(loaded) then return false end
    return loaded==nil or type(loaded)=="function" and safe(loaded)==true
end
local function getPetCVar(key)
    if not cvarsReady() then return nil,false end
    local getter=cvarProvider("GetCVar",GetCVar)
    if not getter then return nil,false end
    local ok,value=pcall(getter,key)
    if not ok or not ordinary(value) or value~=nil and type(value)~="string" then return nil,false end
    return value,true
end
local function isCombat()
    return safe(InCombatLockdown)~=false
end
local function outdoor()
    local inside=safe(IsInInstance)
    return inside==false,inside==false,type(inside)=="boolean"
end
local function setPetCVar(key,value)
    if writing or isCombat() or not cvarsReady() or type(value)~="string" then return false,false end
    local setter,current=cvarProvider("SetCVar",SetCVar)
    if not setter then return false,false end
    writing=true
    local ok,result=pcall(setter,key,value)
    writing=nil
    -- Current native C_CVar returns a non-nullable success boolean;
    -- only a genuinely absent current API can use legacy void success.
    local accepted=ok and ordinary(result) and (current and result==true or not current and result~=false)
    return accepted and getPetCVar(key)==value,accepted
end
local function clock()
    local now=safe(GetTime)
    return type(now)=="number" and finite(now) and now>=0 and now or nil
end
local function waitReceipt(retry)
    local now=clock()
    return retry and (not now or retry==true or now<retry)
end
local function retryAfter()
    local now=clock();return now and now+1 or true
end
local function beginPetSettlement(key)
    local now=clock()
    local receipt={key=key,deadline=now and now+1 or nil}
    pendingPetApply=receipt
    leasePending=true
    -- Accepted native write, old/cold readback: wait once for ordinary
    -- settlement. A rejected timer cannot own an asynchronous callback;
    -- native lifecycle/readback may still settle the same exact receipt.
    local timer=C_Timer and C_Timer.After
    if type(timer)~="function" then return end
    local accepted,premature,consumed
    local ok,result=pcall(timer,1,function()
        if accepted==nil then premature=true;return end
        if not accepted or consumed or pendingPetApply~=receipt then return end
        consumed=true;receipt.expired=true
        AT.RefreshPetBar()
    end)
    accepted=ok and ordinary(result) and result~=false and not premature
end
local function syncPetCVar(wanted)
    local db=AT.db
    if not db or writing or wanted==settingMode and not leasePending then return end
    local leased=db.petBarNameplateLease
    local owned=leased==modernPetCVar or leased==legacyPetCVar
    if isCombat() then
        leasePending=wanted or owned
        return
    end
    if wanted==settingMode and waitReceipt(petRetryAt) then return end
    petRetryAt,leasePending=nil,nil
    settingMode=wanted
    if owned then
        local current,observed=getPetCVar(leased)
        if pendingPetApply and pendingPetApply.key==leased then
            local receipt=pendingPetApply
            if current=="1" then pendingPetApply=nil
            elseif current=="0" then
                local now=clock()
                if not receipt.expired and (not receipt.deadline or not now or now<receipt.deadline) then
                    leasePending=true;return
                end
                -- Old value after the bounded settlement interval: retire
                -- the conditional ownership, never reissue on health ticks.
                pendingPetApply=nil;db.petBarNameplateLease=nil;return
            elseif observed and current~=nil then
                pendingPetApply=nil;db.petBarNameplateLease=nil;return
            else leasePending=true;return end
        end
        -- A cold native read cannot prove an external edit or authorize
        -- restoration. Keep only the exact existing lease for later.
        if current~="0" and current~="1" then
            if observed and current~=nil then db.petBarNameplateLease=nil;return end
            leasePending=true;return
        end
        if current=="0" then db.petBarNameplateLease=nil
        elseif not wanted then
            local applied=setPetCVar(leased,"0")
            local after=getPetCVar(leased)
            if applied or after=="0" then db.petBarNameplateLease=nil
            else leasePending=true;petRetryAt=retryAfter() end
            return
        end
    end
    if not wanted then return end
    -- Opt into only the companion category. Fall back to the legacy pet
    -- key only after an ordinary absent current-key response, never when
    -- the current provider is temporarily unreadable.
    local key=modernPetCVar
    local value,observed=getPetCVar(key)
    if not observed then leasePending=true;return end
    if value==nil then key=legacyPetCVar;value,observed=getPetCVar(key) end
    if not observed then leasePending=true;return end
    if value=="0" then
        local applied,accepted=setPetCVar(key,"1")
        if accepted then
            -- The accepted exact prior 0/target 1 write can retain a
            -- conditional receipt until ordinary readback becomes known.
            db.petBarNameplateLease=key
            if not applied then beginPetSettlement(key) end
        end
    end
end
local function ownsUnit(unit)
    if issecretvalue and issecretvalue(unit) or type(unit)~="string" then return false end
    if unit=="player" or safe(UnitIsUnit,"player",unit)==true then return false end
    if unit=="pet" or safe(UnitIsUnit,"pet",unit)==true then return true end
    local pet=read(UnitGUID,"pet","string")
    return pet~=nil and pet==read(UnitGUID,unit,"string")
end
-- A Pet- GUID is not, by itself, proof of another player's pet
-- while our own pet identity is cold. Both named and filtered stock
-- categories must use the same positive other-owner receipt.
local function positiveOtherPet(guid,other)
    if other==true or read(UnitExists,"pet","boolean")==false then return true end
    local ownGuid=read(UnitGUID,"pet","string")
    return type(guid)=="string" and guid~="" and ownGuid and ownGuid~="" and ownGuid~=guid
end
-- A documented player minion also covers guardians/totems that use a
-- Creature GUID and are not exposed through UnitIsOtherPlayersPet.
-- Only positive ordinary native minion/control and a negative exact
-- player owner/controller receipt qualify; do not infer from names,
-- creature kind, reaction or the absence of an active player pet.
local function otherPetIdentity(unit,guid,other)
    if other==true or type(guid)=="string" and guid:match("^Pet%-") then
        return positiveOtherPet(guid,other)
    end
    return other==false and type(guid)=="string"
        and guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-%x+$")~=nil
        and read(UnitExists,unit,"boolean")==true and safe(UnitIsPlayer,unit)==false
        and safe(UnitIsFriend,"player",unit)==true and safe(UnitCanAttack,"player",unit)==false
        and safe(UnitIsMinion,unit)==true and safe(UnitPlayerControlled,unit)==true
        and safe(UnitIsOwnerOrControllerOfUnit,"player",unit)==false
        and read(UnitGUID,unit,"string")==guid
end
local function nativeMember(frame,key)
    if not ordinary(frame) or type(frame)~="table" then return false end
    local ok,v=pcall(function()return frame[key]end)
    if not ok or not ordinary(v) then return false end
    return true,v
end
local function sameNativePlate(token,plate)
    local current=C_NamePlate and safe(C_NamePlate.GetNamePlateForUnit,token,false)
    return ordinary(current) and type(current)=="table" and rawequal(current,plate)
end
local function plateToken(frame)
    local ok,method=nativeMember(frame,"GetUnit")
    if not ok then return nil,false end
    if type(method)=="function" then
        local token=safe(method,frame)
        -- Current native GetUnit is authoritative. A rejected or missing
        -- identity cannot be repaired with stale Lua fields or old aliases.
        if type(token)~="string" or token=="" or not sameNativePlate(token,frame) then return nil,false end
        return token,true,true
    elseif method~=nil then return nil,false end
    -- Legacy genuinely absent GetUnit can expose one ordinary Lua alias.
    -- Contradictory fields are never positive identity evidence.
    local chosen
    for _,key in ipairs({"namePlateUnitToken","unitToken"})do
        local seen,token=nativeMember(frame,key)
        if not seen or token~=nil and (type(token)~="string" or token=="") then return nil,false end
        if token and chosen and chosen~=token then return nil,false end
        chosen=token or chosen
    end
    local seen,stock=nativeMember(frame,"UnitFrame")
    if not seen then return nil,false end
    if stock~=nil then
        local known,token=nativeMember(stock,"unit")
        if not known or token~=nil and (type(token)~="string" or token=="") then return nil,false end
        if token and chosen and chosen~=token then return nil,false end
        chosen=token or chosen
    end
    return chosen,true,false
end
local function plateAccessible(plate)
    if not ordinary(plate) or type(plate)~="table" then return false end
    local known,forbidden=nativeMember(plate,"IsForbidden")
    if not known or safe(forbidden,plate)~=false then return false end
    local ok,access=nativeMember(plate,"CanBeAccessedInContext")
    return ok and (access==nil or safe(access,plate)==true)
end
-- The protected native base is a read-only identity anchor. Positive
-- ordinary context and OOC state permit inspecting it, not changing it.
local function petRootRead(plate)
    if not plateAccessible(plate) then return end
    local known,method=nativeMember(plate,"IsProtected")
    if not known then return end
    local protected=safe(method,plate)
    if protected==false then return true,false end
    if protected==true and safe(InCombatLockdown)==false then
        local read,access=nativeMember(plate,"CanBeAccessedInContext")
        if read and type(access)=="function" and safe(access,plate)==true then return true,true end
    end
end
local function usable(plate)
    if not plateAccessible(plate) or plate==removedPlate then return false end
    local visible,shown=nativeMember(plate,"IsVisible")
    if not visible or safe(shown,plate)~=true then return false end
    local known,alpha=nativeMember(plate,"GetEffectiveAlpha")
    if not known then return false end
    if alpha~=nil then
        local a=safe(alpha,plate)
        if type(a)~="number" or not finite(a) or a<=0 or a>1 then return false end
    end
    return true
end
local function artFlag(frame,key,expected,optional)
    local ok,method=nativeMember(frame,key)
    return ok and (method==nil and optional or safe(method,frame)==expected)
end
local function artWritable(frame,guard)
    local lock=safe(InCombatLockdown)
    if lock~=false and lock~=true then return false end
    if not artFlag(guard,"IsForbidden",false,false)
        or not artFlag(frame,"IsForbidden",false,frame~=guard)
        or not artFlag(frame,"CanBeAccessedInContext",true,true)
        or not artFlag(guard,"CanBeAccessedInContext",true,true) then return false end
    if lock==true and (not artFlag(frame,"IsProtected",false,true) or not artFlag(guard,"IsProtected",false,true)) then return false end
    return true
end
local function artWrite(frame,guard,value)
    if not artWritable(frame,guard) then return false end
    local ok,method=nativeMember(frame,"SetAlpha")
    if not ok or type(method)~="function" then return false end
    if type(AT.NQTStockAlphaRestoreMethod)=="function" then
        local exact,known=AT.NQTStockAlphaRestoreMethod(frame)
        if known then if not exact then return false end;method=exact end
    end
    local accepted,result=pcall(method,frame,value)
    return accepted and ordinary(result) and result~=false and safe(frame.GetAlpha,frame)==value
end
local otherLevelParts={
    {"PlayerLevelDiffFrame",{{"playerLevelDiffText","FontString"},{"playerLevelDiffIcon","Texture"},
        {"highLevelTexture","Texture"},{"selectedBorder","Texture"}}},
    {"LevelFrame",{{"LevelText","FontString"},{"HighLevelTexture","Texture"}}}
}
local function otherLevelArt(stock,visit)
    local function exact(parent,key,kind)
        local known,part=nativeMember(parent,key)
        if not known or type(part)~="table" then return end
        if not artFlag(part,"IsForbidden",false,false)
            or not artFlag(part,"CanBeAccessedInContext",true,true)
            or not artFlag(part,"IsProtected",false,kind~="Frame") then return end
        local read,getParent=nativeMember(part,"GetParent")
        local typeOK,getType=nativeMember(part,"GetObjectType")
        if not read or safe(getParent,part)~=parent or not typeOK or safe(getType,part)~=kind then return end
        return part
    end
    for _,row in ipairs(otherLevelParts)do
        local level=exact(stock,row[1],"Frame")
        if level then
            if visit(level) then return level end
            for _,spec in ipairs(row[2])do
                local part=exact(level,spec[1],spec[2])
                if part and visit(part) then return part end
            end
        end
    end
end
local function attachedPart(frame,state)
    local p=state.plate
    local known,stock=nativeMember(p,"UnitFrame")
    if not known then return end
    if state.otherLevel then
        if type(stock)=="table" and safe(stock.GetParent,stock)==p then
            return otherLevelArt(stock,function(part)return part==frame end)==frame
        end
        return
    end
    if not state.petLabel then return stock==frame end
    local parentOK,parentMethod=nativeMember(frame,"GetParent")
    if not parentOK then return end
    if type(parentMethod)=="function" then
        local parent=safe(parentMethod,frame)
        if parent and parent~=state.guard then return false end
        if not parent then return end
    end
    local cold=false
    local function memberMatches(owner,key)
        if not owner then return false end
        local ok,v=nativeMember(owner,key);if not ok then cold=true;return false end
        return v==frame
    end
    for _,key in ipairs({"name","Name","HealthBar","healthBar","HealthBarsContainer","LevelFrame","PlayerLevelDiffFrame"})do
        if memberMatches(stock,key) then return true end
    end
    local badgeOK,badge=nativeMember(stock,"PlayerLevelDiffFrame")
    if not badgeOK then cold=true end
    if memberMatches(badge,"playerLevelDiffText") or memberMatches(badge,"playerLevelDiffIcon") then return true end
    for _,key in ipairs({"ActorNameSpecial","ActorTitleSpecial","unitName"})do
        if memberMatches(p,key) then return true end
    end
    if not cold then return false end
end
local function ordinaryRemovalWitness(plate,state,token,observed)
    local known,method=nativeMember(plate,"GetUnit")
    if not known then return false end
    if method==nil then return observed==true end -- genuinely legacy surface
    if type(method)~="function" then return false end
    local ok,current=pcall(method,plate)
    -- Current native nil/opaque/restricted/rejected binding is not an
    -- ordinary removal witness. Current stock pool cleanup is instead
    -- observed only at its documented exact ClearUnit hook below.
    return ok and ordinary(current) and type(current)=="string" and current==state.token
end
local rememberStockClear
local function clearReceiptCurrent(state)
    if not state.clearReceipt or type(AT.NQTNativeStockClearMethod)~="function" then return true end
    local known,stock=nativeMember(state.plate,"UnitFrame")
    local originalOK,original=nativeMember(NamePlateUnitFrameMixin,"OnUnitCleared")
    return known and originalOK and type(stock)=="table"
        and AT.NQTNativeStockClearMethod(stock,original)==state.clearReceipt.method
end
local function artOwner(frame,state,removal)
    if not ordinary(state.plate) or type(state.plate)~="table" then return false end
    local p=state.plate
    local mapped=C_NamePlate and safe(C_NamePlate.GetNamePlateForUnit,state.token,false)
    if type(mapped)=="table" and not rawequal(mapped,p) then return false end
    local guid=read(UnitGUID,state.token,"string")
    if guid and guid~=state.guid then return false end
    local token,observed=plateToken(p)
    local exact=false
    if observed and token then
        local current=read(UnitGUID,token,"string")
        if current and current~=state.guid then return false end
        if current==state.guid and (token==state.token or guid==state.guid and rawequal(mapped,p)
            and sameNativePlate(token,p) and safe(UnitIsUnit,state.token,token)==true) then
            state.token=token;exact=true
        end
    elseif observed and not token and state.token=="pet" and guid==state.guid and sameNativePlate("pet",p) then
        exact=true
    else
        -- Positive contrary native identity wins even when its reverse
        -- mapping was rejected. No restoration from a stale Lua field.
        local known,method=nativeMember(p,"GetUnit")
        if known and type(method)=="function" then
            local raw=safe(method,p)
            if type(raw)=="string" and raw~=state.token then
                local current=read(UnitGUID,raw,"string")
                if current and current~=state.guid then return false end
            end
        end
    end
    local attached=attachedPart(frame,state)
    if attached==false then return false end
    if attached~=true or not exact and not (removal and ordinaryRemovalWitness(p,state,token,observed)) then return end
    return true
end
local function independentOwnerChanged(state)
    local mapped=C_NamePlate and safe(C_NamePlate.GetNamePlateForUnit,state.token,false)
    local guid=read(UnitGUID,state.token,"string")
    return type(mapped)=="table" and not rawequal(mapped,state.plate) or guid and guid~=state.guid
end
local function restoreArt(frame,removal)
    local state=masked[frame]
    if not state then return true end
    state.restore=true
    if not plateAccessible(state.plate) then
        if independentOwnerChanged(state) then masked[frame]=nil;return true end
        return false
    end
    local owned=artOwner(frame,state,removal)
    if owned==false then masked[frame]=nil;return true end
    if owned~=true or not artWritable(frame,state.guard) then return false end
    local alpha=safe(frame.GetAlpha,frame)
    if type(alpha)~="number" or not finite(alpha) then return false end
    if alpha~=0 then masked[frame]=nil;return true end
    if waitReceipt(state.retryAt) then return false end
    if artWrite(frame,state.guard,state.alpha) then masked[frame]=nil;return true end
    state.retryAt=retryAfter();return false
end
local function restoreAllArt()
    for frame in pairs(masked) do restoreArt(frame) end
end
local function restoreOwnArt()
    for frame,state in pairs(masked) do if state.own then restoreArt(frame) end end
end
local function hasPendingOwnArt()
    for _,state in pairs(masked)do if state.restore then return true end end
    for _,state in pairs(namedMasks)do if state.restore then return true end end
    return false
end
local function otherLevelWanted(frame,state)
    local d=AT.db
    if not state.otherLevel or not d or d.enabled==false or d.petBarEnabled~=true
        or not outdoor() or read(UnitExists,"pet","boolean")~=true or ownsUnit(state.token)
        or not usable(state.plate) or safe(UnitIsFriend,"player",state.token)~=true
        or safe(UnitCanAttack,"player",state.token)~=false or read(UnitGUID,state.token,"string")~=state.guid
        or not otherPetIdentity(state.token,state.guid,safe(UnitIsOtherPlayersPet,state.token))
        or artOwner(frame,state)~=true or not artWritable(frame,state.guard)
        or not state.clearReceipt or not clearReceiptCurrent(state) then return false end
    local stock=state.clearReceipt.stock
    return stock and not namedMasks[stock] and safe(stock.GetAlpha,stock)==0
end
local function maskArt(frame,plate,token,petLabel,own,otherLevel)
    if safe(UnitCanAttack,"player",token)~=false then return false end
    if not plateAccessible(plate) or not ordinary(frame) or type(frame)~="table" or frame==plate then return false end
    local guard=frame
    if petLabel then guard=safe(frame.GetParent,frame) end
    if not guard or not artWritable(frame,guard) then return false end
    local guid=read(UnitGUID,token,"string")
    if not guid or guid=="" then return false end
    local state=masked[frame]
    if otherLevel and state and not state.otherLevel then return false end
    if state and (state.guid~=guid or state.plate~=plate or state.token~=token) then
        restoreArt(frame);state=masked[frame]
        if state then return false end
    end
    local alpha=safe(frame.GetAlpha,frame)
    if type(alpha)~="number" or not finite(alpha) or alpha<0 or alpha>1 then return false end
    if state and state.restore then
        if artOwner(frame,state)~=true then return false end
        state.restore,state.retryAt=nil,nil
    end
    if state and type(AT.NQTObserveStockClear)=="function" and rememberStockClear(frame,state)==false then
        restoreArt(frame);return false
    end
    if otherLevel and state and not otherLevelWanted(frame,state) then restoreArt(frame);return false end
    if alpha~=0 then
        local pending={token=token,guid=guid,alpha=alpha,petLabel=petLabel,own=own,otherLevel=otherLevel==true,plate=plate,guard=guard}
        if rememberStockClear and type(AT.NQTObserveStockClear)=="function"
            and rememberStockClear(frame,pending)==false then return false end
        if otherLevel and (type(AT.NQTObserveStockAlpha)~="function" or not otherLevelWanted(frame,pending)) then return false end
        if (own or otherLevel) and pending.clearReceipt and pending.clearReceipt.stock and type(AT.NQTObserveStockAlpha)=="function" then
            -- Establish the shared native observer before a protected or
            -- foreign-replaced alpha setter could be touched. Subscribe
            -- the real callback below in the same ordinary call.
            local method=AT.NQTObserveStockAlpha(frame,pending.clearReceipt.stock,"pet-own",stockHooks[frame] or function()end)
            if type(method)~="function" then return false end
        end
        if own and pending.clearReceipt and pending.clearReceipt.stock then
            if not ownsUnit(token) or not outdoor() or not AT.db or AT.db.enabled==false
                or AT.db.petBarEnabled~=true or artOwner(frame,pending)~=true
                or not clearReceiptCurrent(pending) or rememberStockClear(frame,pending)~=true then return false end
        end
        if otherLevel and not otherLevelWanted(frame,pending) then return false end
        if safe(UnitCanAttack,"player",token)~=false or not artWrite(frame,guard,0) then return false end
        masked[frame]=pending
        if rememberStockClear and type(AT.NQTObserveStockClear)~="function" then rememberStockClear(frame,pending) end
    end
    local share=masked[frame] and masked[frame].clearReceipt and masked[frame].clearReceipt.stock
        and type(AT.NQTObserveStockAlpha)=="function" and masked[frame].clearReceipt.stock
    local refreshShared=share and (not sharedOwnAlpha[frame] or AT.NQTStockAlphaMethod(frame,share)~=sharedOwnAlpha[frame])
    if (own or otherLevel) and masked[frame] and (not stockHooks[frame] or refreshShared) and type(hooksecurefunc)=="function" then
        local function onAlpha(self,value)
            local state=masked[self]
            if state and state.otherLevel then
                if stockHooks[self]~=onAlpha or state.restore or not ordinary(value) or not finite(value) or value<=0 or value>1 then return end
                if not otherLevelWanted(self,state) then restoreArt(self);return end
                state.alpha=value
                if not artWrite(self,state.guard,0) then restoreArt(self) end
                return
            end
            if stockHooks[self]~=onAlpha or not state or state.restore or not state.own or state.plate~=anchoredPlate or not ownHealthReady
                or not AT.db or AT.db.enabled==false or AT.db.petBarEnabled~=true
                or not outdoor() or not usable(state.plate) or safe(UnitCanAttack,"player",state.token)~=false or safe(bar and bar.IsShown,bar)~=true
                or not ordinary(value) or type(value)~="number" or value<=0 or not finite(value)
                or artOwner(self,state)~=true or not artWritable(self,state.guard) then return end
            if not clearReceiptCurrent(state) then
                ownArtReady=false;bar:Hide();restoreOwnArt();return
            end
            state.alpha=value
            if not artWrite(self,state.guard,0) then
                ownArtReady=false;bar:Hide();restoreOwnArt()
            end
        end
        if share then
            local method=AT.NQTObserveStockAlpha(frame,share,"pet-own",onAlpha)
            if type(method)=="function" then stockHooks[frame],sharedOwnAlpha[frame]=onAlpha,method
            else restoreArt(frame);return false end
        else
            local ok,result=pcall(hooksecurefunc,frame,"SetAlpha",onAlpha)
            if ok and ordinary(result) and result~=false then stockHooks[frame]=onAlpha end
        end
    end
    return true
end
local protectedOtherLevelWanted
local protectedOtherLevelDeferred
local function hideStockArt(plate,token)
    if not outdoor() then return true end
    if not usable(plate) then return false end
    if type(token)~="string" or (issecretvalue and issecretvalue(token)) then return end
    local current,observed=plateToken(plate)
    if not observed or current and current~=token
        or not current and (not ownsUnit(token) or not sameNativePlate(token,plate)) then return false end
    local frame=plate.UnitFrame
    if frame and namedMasks[frame] then return false end
    if frame and masked[frame] and masked[frame].token~=token then restoreArt(frame) end
    local own=ownsUnit(token)
    if safe(UnitCanAttack,"player",token)~=false then return end
    if not own then
        local guid=read(UnitGUID,token,"string")
        local other=safe(UnitIsOtherPlayersPet,token)
        if safe(UnitIsFriend,"player",token)~=true or not otherPetIdentity(token,guid,other) then return end
        if type(AT.NQTMaskProtectedLevelBadge)=="function" and protectedOtherLevelWanted
            and protectedOtherLevelWanted(token,plate,guid) then
            if safe(InCombatLockdown)==true then protectedOtherLevelDeferred=true
            else AT.NQTMaskProtectedLevelBadge("pet",plate,token,guid,protectedOtherLevelWanted) end
        end
    elseif type(AT.NQTRetireProtectedLevelBadge)=="function" then
        AT.NQTRetireProtectedLevelBadge(plate,"pet")
    end
    if frame and not maskArt(frame,plate,token,false,own) then
        if own then restoreOwnArt() end
        return false
    end
    if not own and type(frame)=="table" and safe(frame.GetAlpha,frame)==0 and not namedMasks[frame] then
        -- The existing unlisted-pet filter already owns/suppresses its
        -- stock frame. Some native level art ignores that opacity; add
        -- only exact independently visible level leaves/containers.
        otherLevelArt(frame,function(part)
            local prior=masked[part]
            local read,ignore=nativeMember(part,"IsIgnoringParentAlpha")
            local good,effective=nativeMember(part,"GetEffectiveAlpha")
            local alpha=good and safe(effective,part)
            if prior and prior.otherLevel or read and safe(ignore,part)==true or finite(alpha) and alpha>0 and alpha<=1 then
                maskArt(part,plate,token,true,false,true)
            end
        end)
    end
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
    return true
end
local function filterExistingPlates()
    local list=C_NamePlate and safe(C_NamePlate.GetNamePlates)
    if type(list)~="table" or not updateFiltered then return end
    local seen,key={}
    for _=1,2048 do
        local ok,nextKey,plate=pcall(next,list,key)
        if not ok or not ordinary(nextKey) then return end
        if nextKey==nil then
            for p in pairs(filteredBars)do if not seen[p] then dropFiltered(p) end end
            return
        end
        key=nextKey
        if petRootRead(plate) and usable(plate) then
            local token=plateToken(plate)
            if token then seen[plate]=true;updateFiltered(token,plate) end
        end
    end
end
-- Resolve stock nameplates even before their Lua unit fields populate.
-- Only the exact client lookup (never frame position or a name match) can
-- stand in for missing identity. A contradictory owner always wins.
confirmedToken=function(plate)
    if not plate then return end
    local token,observed=plateToken(plate)
    if not observed then return end
    if token then return ownsUnit(token) and safe(UnitCanAttack,"player",token)==false and token or nil end
    if ownsUnit(tokenHint) and safe(UnitCanAttack,"player",tokenHint)==false and sameNativePlate(tokenHint,plate) then return tokenHint end
    if outdoor() and safe(UnitCanAttack,"player","pet")==false and sameNativePlate("pet",plate) then return "pet" end
end
local function clearPetMiss()
    missAt,missAPI,missProvider=nil,nil,nil
end
local function petPlate()
    if not C_NamePlate then return end
    local function found(plate)
        if not usable(plate) then return end
        local token=confirmedToken(plate)
        if token then
            -- Exact witnessed native alias survives frequent health events,
            -- but is reverse-revalidated before its next use.
            if token~="pet" then tokenHint=token end
            clearPetMiss()
            return plate,token
        end
    end
    local plate,token=found(safe(C_NamePlate.GetNamePlateForUnit,"pet"))
    if plate then return plate,token end
    if ownsUnit(tokenHint) then
        plate,token=found(safe(C_NamePlate.GetNamePlateForUnit,tokenHint))
        if plate then return plate,token end
    end
    local known,provider=nativeMember(C_NamePlate,"GetNamePlates")
    if not known or type(provider)~="function" then return end
    local now=clock()
    if missAt and missAPI==C_NamePlate and missProvider==provider then
        if not now or type(missAt)=="number" and now>=missAt and now-missAt<.25 then return end
    end
    -- A cold list is rechecked on fresh native lifecycle/settings or a
    -- bounded later health observation, not every pet health packet.
    missAt,missAPI,missProvider=now or true,C_NamePlate,provider
    local list=safe(provider,false)
    local count=0
    for _,candidate in pairs(type(list)=="table" and list or {}) do
        count=count+1;if count>2048 then return end
        if usable(candidate) then
            local token,observed,native=plateToken(candidate)
            if observed and token and ownsUnit(token) and safe(UnitCanAttack,"player",token)==false then
                local reverse=sameNativePlate(token,candidate)
                -- Current GetUnit always owes exact reverse proof. Genuine
                -- legacy field-only list entries retain their prior visible
                -- census fallback, but only reverse proof may cache an alias.
                if reverse or not native then
                    if reverse and token~="pet" then tokenHint=token end
                    clearPetMiss()
                    return candidate,token
                end
            end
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
    restoreOwnArt()
    if not bar then return end
    paintDispel(bar,nil)
    if bar.xp then bar.xp:Hide() end
    bar:Hide()
    if anchoredPlate then
        anchors[bar]=nil;pcall(bar.ClearAllPoints,bar)
        events:SetScript("OnUpdate",nil)
    end
    anchoredPlate,anchoredToken,ownHealthReady,ownArtReady=nil,nil,nil,nil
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
-- Detached addon-owned geometry: native receipt or legal stock fallback.
local function ownGeometry(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and ordinary(result) and result~=false
end
local function pointMatches(display,point,relative,anchor,x,y)
    local known,method=nativeMember(display,"GetPoint")
    if not known then return false end
    if method==nil then return true end -- genuine older surface
    if type(method)~="function" then return false end
    local ok,a,b,c,d,e=pcall(method,display,1)
    return ok and ordinary(a) and ordinary(b) and ordinary(c) and ordinary(d) and ordinary(e)
        and a==point and rawequal(b,relative) and c==anchor and finite(d) and finite(e)
        and math.abs(d-x)<=.01 and math.abs(e-y)<=.01
end
local function setOwnAnchor(display,plate,point,relative,anchor,x,y)
    local previous=anchors[display]
    if previous and previous.plate==plate and previous.relative==relative and previous.anchor==anchor
        and previous.x==x and previous.y==y and pointMatches(display,point,relative,anchor,x,y) then return true end
    anchors[display]=nil
    if not ownGeometry(display.ClearAllPoints,display) or not ownGeometry(display.SetPoint,display,point,relative,anchor,x,y)
        or not pointMatches(display,point,relative,anchor,x,y) then return false end
    anchors[display]={plate=plate,relative=relative,anchor=anchor,x=x,y=y}
    return true
end
local function positionPet(plate,display)
    display=display or bar
    local known,parentGetter=nativeMember(display,"GetParent")
    if not known or parentGetter~=nil and (type(parentGetter)~="function" or not rawequal(safe(parentGetter,display),UIParent)) then
        anchors[display]=nil;return false
    end
    if not usable(plate) then return false end
    local c,center=nativeMember(plate,"GetCenter")
    local t,top=nativeMember(plate,"GetTop")
    local z,scaleMethod=nativeMember(plate,"GetEffectiveScale")
    if not c or not t or not z then return false end
    if center==nil and top==nil and scaleMethod==nil then
        return setOwnAnchor(display,plate,"BOTTOM",plate,"TOP",0,2)
    end
    if type(center)~="function" or type(top)~="function" or type(scaleMethod)~="function" then return false end
    local x,y=safe(center,plate),safe(top,plate)
    local scale,root=safe(scaleMethod,plate),safe(UIParent.GetEffectiveScale,UIParent)
    local w,h=safe(UIParent.GetWidth,UIParent),safe(UIParent.GetHeight,UIParent)
    if not (finite(x) and finite(y) and finite(scale) and scale>0 and finite(root) and root>0
        and finite(w) and finite(h) and w>0 and h>0) then return false end
    x,y=x*scale/root,y*scale/root+3
    if not finite(x) or not finite(y) or x<0 or x>w or y<0 or y>h then return false end
    return setOwnAnchor(display,plate,"BOTTOM",UIParent,"BOTTOMLEFT",x,y)
end
local function bindToPlate(plate,token)
    if anchoredPlate==plate then anchoredToken=token;return positionPet(plate) end
    detach()
    -- A UIParent child cannot inherit the stock nameplate's hidden art.
    local positioned=positionPet(plate)
    followElapsed,healthElapsed,ownHealthReady,ownArtReady=0,positioned and 0 or .16,nil,nil
    events:SetScript("OnUpdate",function(_,dt)
        followElapsed,healthElapsed=followElapsed+dt,healthElapsed+dt
        if followElapsed<.04 then return end
        followElapsed=0
        local currentToken=usable(plate) and confirmedToken(plate)
        if not usable(plate) or not ownsUnit(currentToken) then
            if not outdoor() then AT.RefreshPetBar()
            else bar:Hide();restoreOwnArt() end
        elseif positionPet(plate) then
            -- Keep health fresh even when the pet-token event is missed.
            if healthElapsed>=.16 then
                healthElapsed=0
                local wasReady=ownHealthReady
                local ready=refreshOwnHealth()
                if ready then
                    if not wasReady then bar.petName:SetText(read(UnitName,"pet","string") or "") end
                    -- A still-healthy bar also needs to reclaim stock art
                    -- after WoW refreshes opacity or swaps a child region.
                    ownArtReady=hideStockArt(plate,currentToken)==true
                elseif wasReady then
                    ownArtReady=false;restoreOwnArt()
                end
            end
            if ownHealthReady and ownArtReady then bar:Show() else bar:Hide() end
        else ownArtReady=false;bar:Hide();restoreOwnArt();healthElapsed=.16 end
    end)
    anchoredPlate,anchoredToken=plate,token
    return positioned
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
local function readback(display,method,expected)
    local known,fn=nativeMember(display,method)
    if not known then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local ok,value=pcall(fn,display)
    return ok and ordinary(value) and (type(expected)=="number" and finite(value) and math.abs(value-expected)<=.001
        or type(expected)~="number" and value==expected)
end
local function paintNativeHealth(display,unit,showPercent)
    if type(UnitHealthPercent)~="function" or not CurveConstants or not CurveConstants.ScaleTo100 then return false end
    local ok,percent=pcall(UnitHealthPercent,unit,false,CurveConstants.ScaleTo100)
    if not ok then return false end
    if not (issecretvalue and issecretvalue(percent)) then
        return type(percent)=="number" and finite(percent) and paintPublicPercent(display,percent,showPercent)
    end
    -- Native protected value is passed only to its documented display
    -- surface, never read back to Lua, compared, or used for arithmetic.
    display.lastPublicPercent,display.lastPublicLow,display.lastPublicText=nil,nil,nil
    if not ownGeometry(display.SetValue,display,percent) then return false end
    if not showPercent or not ownGeometry(display.label.SetFormattedText,display.label,"%.0f%%",percent) then
        if not ownGeometry(display.label.SetText,display.label,"") then return false end
    end
    local colorOK=pcall(function()
        if not healthColorCurve then
            local curve=C_CurveUtil.CreateColorCurve()
            curve:SetType(Enum.LuaCurveType.Step)
            curve:AddPoint(0,CreateColor(.79,.12,.16,1))
            curve:AddPoint(.5,CreateColor(.19,1,.20,1))
            healthColorCurve=curve
        end
        local color=UnitHealthPercent(unit,false,healthColorCurve)
        if not ownGeometry(display.SetStatusBarColor,display,color:GetRGBA()) then error("native color unavailable") end
        local r,g,b,a=color:GetRGBA()
        for _,edge in ipairs(display.edge) do ownGeometry(edge.SetColorTexture,edge,r,g,b,a) end
    end)
    if not colorOK then
        if not ownGeometry(display.SetStatusBarColor,display,.67,.67,.67) then return false end
        for _,edge in ipairs(display.edge) do ownGeometry(edge.SetColorTexture,edge,.48,.48,.48,.95) end
    end
    return true
end
paintPublicPercent=function(display,percent,showPercent)
    percent=math.max(0,math.min(100,percent))
    local low=percent<50
    if display.lastPublicLow~=low then
        if low then
            if not ownGeometry(display.SetStatusBarColor,display,.79,.12,.16) then return false end
        elseif not ownGeometry(display.SetStatusBarColor,display,.19,1,.20) then return false end
        for _,edge in ipairs(display.edge) do
            if low then
                if not ownGeometry(edge.SetColorTexture,edge,.85,.26,.27,.95) then return false end
            elseif not ownGeometry(edge.SetColorTexture,edge,.26,.51,.37,.95) then return false end
        end
        display.lastPublicLow=low
    end
    if display.lastPublicPercent~=percent or not readback(display,"GetValue",percent) then
        display.lastPublicPercent=nil
        if not ownGeometry(display.SetValue,display,percent) or not readback(display,"GetValue",percent) then return false end
        display.lastPublicPercent=percent
    end
    local text=showPercent and ("%d%%"):format(math.floor(percent)) or ""
    if display.lastPublicText~=text or not readback(display.label,"GetText",text) then
        display.lastPublicText=nil
        if not ownGeometry(display.label.SetText,display.label,text) or not readback(display.label,"GetText",text) then return false end
        display.lastPublicText=text
    end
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
protectedOtherLevelWanted=function(token,plate,guid)
    local d=AT.db
    if not d or d.enabled==false or not outdoor()
        or (not next(namesWanted) and (d.petBarEnabled~=true or read(UnitExists,"pet","boolean")~=true))
        or ownsUnit(token)
        or read(UnitExists,token,"boolean")~=true or safe(UnitIsPlayer,token)~=false
        or safe(UnitIsFriend,"player",token)~=true or safe(UnitCanAttack,"player",token)~=false
        or read(UnitGUID,token,"string")~=guid or not otherPetIdentity(token,guid,safe(UnitIsOtherPlayersPet,token))
        or not rawequal(safe(C_NamePlate.GetNamePlateForUnit,token,false),plate) then return false end
    if next(namesWanted) then
        local key=nameKey(read(UnitName,token,"string"))
        if not key or namesWanted[key] then return false end
    end
    return true
end
local function recoverProtectedOtherLevels()
    if not protectedOtherLevelDeferred or safe(InCombatLockdown)~=false then return end
    protectedOtherLevelDeferred=nil
    if not AT.db or AT.db.enabled==false or AT.db.petBarEnabled~=true or not outdoor()
        or read(UnitExists,"pet","boolean")~=true or type(AT.NQTMaskProtectedLevelBadge)~="function" then return end
    -- One public snapshot on the already subscribed combat-exit event,
    -- only after an ordinary positive other-pet discovery in combat. No
    -- timer, ongoing scan, native health/name edit or retained old token.
    local list=C_NamePlate and safe(C_NamePlate.GetNamePlates)
    if not ordinary(list) or type(list)~="table" then return end
    local key
    for _=1,200 do
        local ok,nextKey,plate=pcall(next,list,key)
        if not ok or not ordinary(nextKey) or nextKey==nil then return end
        key=nextKey
        if usable(plate) and artFlag(plate,"IsProtected",true,false) then
            local token,known=plateToken(plate)
            local guid=token and read(UnitGUID,token,"string")
            if known and guid and protectedOtherLevelWanted(token,plate,guid) then
                AT.NQTMaskProtectedLevelBadge("pet",plate,token,guid,protectedOtherLevelWanted)
            end
        end
    end
end

local function otherPet(token,plate)
    if not petRootRead(plate) or not usable(plate) or plateToken(plate)~=token or ownsUnit(token)
        or safe(UnitIsFriend,"player",token)~=true then return end
    local player,attack=safe(UnitIsPlayer,token),safe(UnitCanAttack,"player",token)
    if player~=false or attack~=false then return end
    if type(AT.NQTObserveStockClear)=="function" then
        local known,template=nativeMember(plate,"unitFrameTemplate")
        if not known or template=="NamePlateUnitFrameTemplate" and (player~=false or attack~=false) then return end
    end
    local guid=read(UnitGUID,token,"string")
    local other=safe(UnitIsOtherPlayersPet,token)
    if not otherPetIdentity(token,guid,other) then return end
    if safe(C_NamePlate.GetNamePlateForUnit,token)~=plate then return end
    if type(guid)~="string" or guid=="" then return end
    local name=read(UnitName,token,"string")
    local key=nameKey(name)
    -- Names are necessary only for the user-selected named-pet
    -- exception. An ordinary exact other-owner receipt is sufficient
    -- for own-only filtering, even if the public name has not loaded.
    return name,guid,key
end
local function matchNamed(token,plate)
    local name,guid,key=otherPet(token,plate)
    if key and namesWanted[key] then return name,guid end
end
local function matchUnlisted(token,plate)
    if not outdoor() or not AT.db or AT.db.enabled==false
        or AT.db.petBarEnabled~=true and not next(namesWanted) then return end
    local name,guid,key=otherPet(token,plate)
    if not guid then return end
    if next(namesWanted) then
        -- Do not suppress an unreadable name when a user has expressly
        -- configured exceptions; it could be one of the chosen names.
        if not key or namesWanted[key] then return end
    elseif read(UnitExists,token,"boolean")~=true
        or safe(UnitIsPlayer,token)~=false or safe(UnitCanAttack,"player",token)~=false then return end
    -- All callers need an ordinary truthy admission token, not the
    -- unsupplied name itself. Never manufacture a name or GUID.
    return name or "",guid
end
local function namedGuard(region,plate)
    if not ordinary(region) or type(region)~="table" or region==plate then return end
    local has,method=nativeMember(region,"IsForbidden")
    if not has then return end
    if method~=nil then return region end
    local parent=safe(region.GetParent,region)
    if type(parent)=="table" then return parent end
end
-- Exact native XML/Lua health, name and level surfaces. Some art can
-- ignore a parent's alpha; a masked UnitFrame alone is not a complete
-- visual filter. Enumerate named attached stock parts, never arbitrary
-- children or another renderer's parent.
local namedHealthParts={"barTexture","bgTexture","selectedBorder","deselectedOverlay","Text","LeftText","RightText"}
local namedStockParts={"name","PlayerLevelDiffFrame","LevelFrame","AurasFrame","ClassificationFrame","RaidTargetFrame"}
local namedClassicLevelParts={"LevelText","HighLevelTexture"}
local namedDiffLevelParts={"playerLevelDiffText","playerLevelDiffIcon","highLevelTexture"}
local function namedStockArt(stock,visit)
    local function attached(parent,key)
        local known,part=nativeMember(parent,key)
        if known and type(part)=="table" and safe(part.GetParent,part)==parent then
            if visit(part) then return part end
            return nil,part
        end
    end
    local found,group=attached(stock,"HealthBarsContainer")
    if found then return found end
    local bar
    if group then
        found,bar=attached(group,"healthBar")
        if found then return found end
        if bar then
            for _,key in ipairs(namedHealthParts)do
                found=attached(bar,key);if found then return found end
            end
            local known,highlight=nativeMember(stock,"selectionHighlight")
            if known and type(highlight)=="table" and safe(highlight.GetParent,highlight)==bar and visit(highlight) then return highlight end
        end
    end
    for _,key in ipairs(namedStockParts)do
        local part
        found,part=attached(stock,key);if found then return found end
        if part and (key=="PlayerLevelDiffFrame" or key=="LevelFrame") then
            local keys=key=="LevelFrame" and namedClassicLevelParts or namedDiffLevelParts
            for _,child in ipairs(keys)do found=attached(part,child);if found then return found end end
            if key=="PlayerLevelDiffFrame" then
                -- Native level selection outline can ignore its parent alpha.
                local known,border=nativeMember(part,"selectedBorder")
                if known and type(border)=="table" and safe(border.GetParent,border)==part
                    and safe(border.GetObjectType,border)=="Texture"
                    and artFlag(border,"IsForbidden",false,false)
                    and artFlag(border,"CanBeAccessedInContext",true,true)
                    and artFlag(border,"IsProtected",false,true)
                    and visit(border) then return border end
            end
        end
    end
end
local function namedAttached(region,state)
    local p=state.plate
    local cold=false
    local function same(parent,key)
        if parent==nil then return false end
        local known,value=nativeMember(parent,key)
        if not known then cold=true;return false end
        return rawequal(region,value)
    end
    if same(p,"UnitFrame") or same(p,"ActorNameSpecial") or same(p,"ActorTitleSpecial") or same(p,"unitName") then return true end
    local stockOK,stock=nativeMember(p,"UnitFrame")
    if not stockOK then cold=true
    elseif type(stock)=="table" and safe(stock.GetParent,stock)==p
        and namedStockArt(stock,function(part)return part==region end)==region then return true end
    local known,custom=nativeMember(p,"unitFramePlater")
    if not known then cold=true
    elseif type(custom)=="table" then
        for _,key in ipairs({"healthBar","HealthBar","ActorNameSpecial","ActorTitleSpecial","unitName","nameText","actorLevel"})do
            if same(custom,key) then return true end
        end
    end
    if not cold then return false end
end
local function namedOwner(region,state,removal)
    local p=state.plate
    if not petRootRead(p) then return end
    local token,observed=plateToken(p)
    local mapped=C_NamePlate and safe(C_NamePlate.GetNamePlateForUnit,state.token,false)
    if type(mapped)=="table" and not rawequal(mapped,p) then return false end
    local guid=read(UnitGUID,state.token,"string")
    if guid and guid~=state.guid then return false end
    if observed and token and token~=state.token then
        local current=read(UnitGUID,token,"string")
        if current and current~=state.guid then return false end
        if current==state.guid and guid==state.guid and rawequal(mapped,p) and sameNativePlate(token,p)
            and safe(UnitIsUnit,state.token,token)==true then state.token=token end
    elseif not observed then
        local known,method=nativeMember(p,"GetUnit")
        if known and type(method)=="function" then
            local raw=safe(method,p)
            if type(raw)=="string" then
                local current=read(UnitGUID,raw,"string")
                if current and current~=state.guid then return false end
            end
        end
    end
    local attached=namedAttached(region,state)
    if attached==false then return false end
    if attached~=true or not (removal and ordinaryRemovalWitness(p,state,token,observed))
        and (guid~=state.guid or not rawequal(mapped,p) or not observed or not token or token~=state.token) then return end
    return true
end
local function forgetNamedArt(region,state)
    if namedMasks[region]~=state then return end
    namedMasks[region]=nil;state.entry.art[region]=nil
end
local function writeNamedAlpha(region,state,value)
    if state.entry.admission and state.entry.admission(state.guid)~=true then return false end
    if not plateAccessible(state.plate) then return false end
    namedWriting=region
    local accepted=artWrite(region,state.guard,value)
    namedWriting=nil
    return accepted
end
local function releaseNamedArt(region,state,removal)
    if namedMasks[region]~=state then return true end
    state.restore=true
    if not plateAccessible(state.plate) then
        if independentOwnerChanged(state) then forgetNamedArt(region,state);return true end
        return false
    end
    local exact=namedOwner(region,state,removal)
    if exact==false then forgetNamedArt(region,state);return true end
    if exact~=true or not artWritable(region,state.guard) then return false end
    local alpha=safe(region.GetAlpha,region)
    if not finite(alpha) then return false end
    if alpha~=0 then forgetNamedArt(region,state);return true end
    if waitReceipt(state.retryAt) then return false end
    if writeNamedAlpha(region,state,state.alpha) then forgetNamedArt(region,state);return true end
    state.retryAt=retryAfter();return false
end
local function releaseNamedArts(entry,removal)
    if entry.admission and entry.admission(entry.guid)~=true then return end
    for region,state in pairs(entry.art) do releaseNamedArt(region,state,removal) end
end
local function restorePendingNamedArts()
    for region,state in pairs(namedMasks)do if state.restore then releaseNamedArt(region,state) end end
end
local function hideNamedArt(entry,region)
    if entry.admission and entry.admission(entry.guid)~=true then return false end
    local guard=namedGuard(region,entry.plate)
    local rootOK,protectedRoot=petRootRead(entry.plate)
    if not rootOK or not guard or not artWritable(region,guard)
        or protectedRoot and (guard==entry.plate or not artFlag(guard,"IsProtected",false,false)
            or not artFlag(region,"IsProtected",false,region~=guard)) then return false end
    local s=namedMasks[region]
    if s and s.entry~=entry then
        if entry.admission then return false end -- no other receipt cleanup from faction admission
        releaseNamedArt(region,s);s=namedMasks[region]
        if s then return false end
    end
    local alpha=safe(region.GetAlpha,region)
    if not finite(alpha) or alpha<0 or alpha>1 then return false end
    if s and s.restore then
        if namedOwner(region,s)~=true then return false end
        s.restore,s.retryAt=nil,nil
    end
    local inherited=masked[region]
    if inherited then
        if entry.admission then return false end
        if inherited.token~=entry.token or inherited.guid~=entry.guid or inherited.plate~=entry.plate then return false end
        if alpha==0 and artOwner(region,inherited)==true then
            s={entry=entry,plate=entry.plate,token=entry.token,guid=entry.guid,guard=guard,alpha=inherited.alpha}
            if rememberStockClear and type(AT.NQTObserveStockClear)=="function"
                and rememberStockClear(region,s)==false then return false end
            entry.art[region],namedMasks[region]=s,s;masked[region]=nil
        elseif alpha~=0 then masked[region]=nil
        else return false end
    end
    if alpha~=0 then
        local pending={entry=entry,plate=entry.plate,token=entry.token,guid=entry.guid,guard=guard,alpha=alpha}
        if entry.admission and entry.admission(entry.guid)~=true then return false end
        if rememberStockClear and type(AT.NQTObserveStockClear)=="function"
            and rememberStockClear(region,pending)==false then return false end
        if pending.clearReceipt and pending.clearReceipt.stock and type(AT.NQTObserveStockAlpha)=="function" then
            if entry.admission and entry.admission(entry.guid)~=true then return false end
            local method=AT.NQTObserveStockAlpha(region,pending.clearReceipt.stock,"pet-named",namedHooks[region] or function()end)
            if type(method)~="function" then return false end
        end
        -- The shared observer calls the stock setter to prove delivery.
        -- It can dispatch a synchronous clear, owner change or preference
        -- update. Never apply the prior pet's zero to its replacement.
        if pending.clearReceipt and pending.clearReceipt.stock then
            local current=entry.filtered and filteredBars or namedBars
            local match=entry.filtered and matchUnlisted or matchNamed
            local _,guid=match(entry.token,entry.plate)
            if current[entry.plate]~=entry or guid~=entry.guid or not outdoor()
                or not AT.db or AT.db.enabled==false
                or namedOwner(region,pending)~=true or not clearReceiptCurrent(pending)
                or entry.admission and entry.admission(entry.guid)~=true
                or rememberStockClear(region,pending)~=true then return false end
        end
        if not writeNamedAlpha(region,pending,0) then return false end
        s=pending;entry.art[region],namedMasks[region]=s,s
    end
    if s and entry.admission and entry.admission(entry.guid)~=true then return false end
    if s and rememberStockClear and rememberStockClear(region,s)==false
        and type(AT.NQTObserveStockClear)=="function" then
        releaseNamedArt(region,s);return false
    end
    local share=s and s.clearReceipt and s.clearReceipt.stock
        and type(AT.NQTObserveStockAlpha)=="function" and s.clearReceipt.stock
    local refreshShared=share and (not sharedNamedAlpha[region] or AT.NQTStockAlphaMethod(region,share)~=sharedNamedAlpha[region])
    if s and type(hooksecurefunc)=="function" and (not namedHooks[region] or refreshShared) then
        local function onAlpha(self,newAlpha)
            local state=namedMasks[self]
            if namedHooks[self]~=onAlpha or namedWriting==self or not state or state.restore
                or not finite(newAlpha) or newAlpha<=0 or newAlpha>1 then return end
            local owner=state.entry
            local exact
            if owner.filtered then
                exact=filteredBars[owner.plate]==owner and matchUnlisted(owner.token,owner.plate)
            else
                exact=namedBars[owner.plate]==owner and matchNamed(owner.token,owner.plate)
            end
            if not exact or namedOwner(self,state)~=true or not artWritable(self,state.guard) then return end
            if not clearReceiptCurrent(state) then
                if owner.display then owner.display:Hide() end
                releaseNamedArts(owner);return
            end
            state.alpha=newAlpha
            if not writeNamedAlpha(self,state,0) then
                if owner.display then owner.display:Hide() end
                releaseNamedArts(owner)
            end
        end
        if share then
            local method=AT.NQTObserveStockAlpha(region,share,"pet-named",onAlpha)
            if type(method)=="function" then namedHooks[region],sharedNamedAlpha[region]=onAlpha,method
            else releaseNamedArt(region,s);return false end
        else
            local ok,result=pcall(hooksecurefunc,region,"SetAlpha",onAlpha)
            if ok and ordinary(result) and result~=false then namedHooks[region]=onAlpha end
        end
    end
    return true
end
-- Exact current stock pool transition: base ClearUnit sets both native
-- unit fields nil and invokes the original child OnUnitCleared before release.
-- A plain addon removal event cannot provide this proof.
local stockClearHooks=setmetatable({},{__mode="k"})
local function exactStockClear(plate,stock,unit,receipt)
    local base,mixin,driver=NamePlateBaseMixin,NamePlateUnitFrameMixin,NamePlateDriverFrame
    if not ordinary(base) or type(base)~="table" or not ordinary(mixin) or type(mixin)~="table"
        or not ordinary(driver) or type(driver)~="table" or not petRootRead(plate) or not artWritable(stock,stock) then return false end
    local function equal(obj,key,expected)
        local known,v=nativeMember(obj,key);return known and rawequal(v,expected)
    end
    local g,get=nativeMember(base,"GetUnit")
    local c,clear=nativeMember(base,"ClearUnit")
    local h,childClear=nativeMember(mixin,"OnUnitCleared")
    local expected=receipt and receipt.method or childClear
    if not receipt and type(AT.NQTNativeStockClearMethod)=="function" then
        expected=AT.NQTNativeStockClearMethod(stock,childClear)
    end
    if not (g and type(get)=="function" and c and type(clear)=="function" and h and type(childClear)=="function"
        and equal(plate,"driverFrame",driver) and equal(plate,"unitFrameTemplate","NamePlateUnitFrameTemplate")
        and equal(plate,"UnitFrame",stock) and equal(plate,"ClearUnit",clear)
        and type(expected)=="function" and equal(stock,"OnUnitCleared",expected)
        and artFlag(stock,"IsProtected",false,false)
        and rawequal(safe(stock.GetParent,stock),plate)) then return false end
    if type(issecurevariable)=="function" and (safe(issecurevariable,plate,"UnitFrame")~=true
        or safe(issecurevariable,stock,"OnUnitCleared")~=true) then return false end
    if not equal(stock,"unit",unit) then return false end
    local readable,public=nativeMember(plate,"GetUnit")
    if not readable or public~=nil and public~=get then return false end
    if public==nil then
        -- Ordinary absence is distinct from denied/thrown native reads.
        -- As in the native NPC path, require the exact attached child,
        -- noncontradictory fields and current native token mapping.
        local token,observed=plateToken(plate)
        return observed and token==unit and (unit==nil or sameNativePlate(unit,plate))
    end
    local ok,value=pcall(get,plate)
    return ok and ordinary(value) and value==unit
end
local function stockPart(region,state,stock)
    if region==stock then return true end
    if state.otherLevel then return otherLevelArt(stock,function(part)return part==region end)==region end
    if state.entry and namedStockArt(stock,function(part)return part==region end)==region then return true end
    local parent=safe(region.GetParent,region)
    if parent==stock then return state.entry and namedAttached(region,state)==true or not state.entry and attachedPart(region,state)==true end
    local known,badge=nativeMember(stock,"PlayerLevelDiffFrame")
    if not state.entry and known and type(badge)=="table" and parent==badge and safe(badge.GetParent,badge)==stock then
        return attachedPart(region,state)==true
    end
    return false
end
local function releaseClearedStock(stock,receipt)
    if stockClearHooks[stock]~=receipt then return end
    local plate=safe(stock.GetParent,stock)
    local independent=receipt.protectedRoot and (safe(InCombatLockdown)~=false or not petRootRead(plate))
    if independent then
        local lock=safe(InCombatLockdown)
        local known,unit=nativeMember(stock,"unit")
        local methodKnown,method=nativeMember(stock,"OnUnitCleared")
        if (lock~=true and lock~=false) or plate~=receipt.plate or not artWritable(stock,stock)
            or not artFlag(stock,"IsProtected",false,false) or not known or unit~=nil
            or not methodKnown or method~=receipt.method then return end
    elseif not exactStockClear(plate,stock,nil,receipt) then return end
    for region,state in pairs(receipt.owned)do
        local own=masked[region]==state;local named=namedMasks[region]==state
        if not own and not named then receipt.owned[region]=nil
        elseif state.plate==plate and state.clearReceipt==receipt and type(state.guid)=="string" and state.guid~=""
            and (independent and (region==stock or state.entry and namedStockArt(stock,function(part)return part==region end)==region)
                or not independent and stockPart(region,state,stock)) and artWritable(region,state.guard) then
            local alpha=safe(region.GetAlpha,region)
            if finite(alpha) then
                state.restore=true
                local restored=alpha~=0 or (independent and artWrite(region,state.guard,state.alpha)
                    or not independent and (named and writeNamedAlpha(region,state,state.alpha) or own and artWrite(region,state.guard,state.alpha)))
                if restored then
                    if own then masked[region]=nil else forgetNamedArt(region,state) end
                    receipt.owned[region]=nil
                end
            end
        end
    end
end
rememberStockClear=function(region,state)
    local plate=state.plate
    local rootOK,protectedRoot=petRootRead(plate)
    if not rootOK then return false end
    local known,stock=nativeMember(plate,"UnitFrame")
    if not known or type(stock)~="table" or not stockPart(region,state,stock) then return end
    if protectedRoot and not state.entry then return false end
    local receipt=stockClearHooks[stock]
    local templateKnown,template=nativeMember(plate,"unitFrameTemplate")
    local sharedExact=type(AT.NQTObserveStockClear)=="function" and templateKnown and template=="NamePlateUnitFrameTemplate"
    if receipt==false then if sharedExact then return false end;return end
    if receipt and not exactStockClear(plate,stock,state.token,receipt)
        and exactStockClear(plate,stock,state.token,nil) then stockClearHooks[stock]=nil;receipt=nil end
    if not exactStockClear(plate,stock,state.token,receipt) then if sharedExact then return false end;return end
    if not receipt then
        if type(hooksecurefunc)~="function" then if sharedExact then return false end;return end
        receipt={owned=setmetatable({},{__mode="k"})}
        local function observer(self)
            if rawequal(self,stock) then releaseClearedStock(stock,receipt) end
        end
        local method
        if type(AT.NQTObserveStockClear)=="function" then
            local known,original=nativeMember(NamePlateUnitFrameMixin,"OnUnitCleared")
            if not known then return false end
            method=AT.NQTObserveStockClear(stock,original,"pet",observer)
            if type(method)~="function" then return false end
        else
            local ok,result=pcall(hooksecurefunc,stock,"OnUnitCleared",observer)
            local readable
            readable,method=nativeMember(stock,"OnUnitCleared")
            if not ok or not ordinary(result) or result==false or not readable or type(method)~="function" then stockClearHooks[stock]=false;return end
        end
        receipt.method=method;receipt.stock=stock;stockClearHooks[stock]=receipt
    end
    local rootOK,protectedRoot=petRootRead(plate)
    if not rootOK then return false end
    receipt.plate,receipt.protectedRoot=plate,protectedRoot
    state.clearReceipt=receipt;receipt.owned[region]=state
    return true
end
-- Plater v664 keeps its own frame allocated when that actor module
-- is disabled, but hides it and attaches a visible anchor to the exact
-- Blizzard HealthBarsContainer.healthBar. This is a stock renderer,
-- not permission to touch Plater's hidden custom actor or native root.
local function hiddenPlaterStock(p,custom,stock,unit)
    local function same(parent,key,value)
        local known,v=nativeMember(parent,key);return known and rawequal(v,value)
    end
    local known,version=nativeMember(Plater,"versionString")
    local addonKnown,loaded=nativeMember(C_AddOns,"IsAddOnLoaded")
    if not known or version~="Plater-v664-Forever" or not addonKnown or safe(loaded,"Plater")~=true
        or type(custom)~="table" or not plateAccessible(custom)
        or not same(p,"unitFrame",custom) or not same(custom,"PlateFrame",p)
        or not same(custom,"PlaterOnScreen",false) or safe(custom.IsShown,custom)~=false
        or not same(stock,"unit",unit) or safe(stock.GetParent,stock)~=p then return false end
    local groupKnown,group=nativeMember(stock,"HealthBarsContainer")
    local barKnown,bar=nativeMember(group,"healthBar")
    local anchorKnown,anchor=nativeMember(p,"PlaterAnchorFrame")
    return groupKnown and barKnown and anchorKnown
        and type(group)=="table" and type(bar)=="table" and type(anchor)=="table"
        and plateAccessible(group) and plateAccessible(bar) and plateAccessible(anchor)
        and safe(group.GetParent,group)==stock and safe(bar.GetParent,bar)==group
        and same(stock,"healthBar",bar) and safe(bar.IsVisible,bar)==true
        and artFlag(bar,"IsProtected",false,false)
        and safe(anchor.IsVisible,anchor)==true and safe(anchor.GetParent,anchor)==bar
end
local function replaceNamedArt(entry)
    if not outdoor() then releaseNamedArts(entry);return true end
    local p=entry.plate
    local rootOK,protectedRoot=petRootRead(p)
    if not rootOK then return false end
    local stockOK,stock=nativeMember(p,"UnitFrame")
    local customOK,custom=nativeMember(p,"unitFramePlater")
    if not stockOK or not customOK then return false end
    if protectedRoot then
        if type(stock)~="table" or not artFlag(stock,"IsProtected",false,false)
            or type(AT.NQTObserveStockClear)~="function" then return false end
        if custom~=nil then
            if not entry.filtered or not hiddenPlaterStock(p,custom,stock,entry.token) then return false end
            custom=nil -- positively hidden Plater actor remains untouched
        end
    end
    if issecretvalue and issecretvalue(custom) then custom=nil end
    if not ordinary(stock) or stock~=nil and stock~=custom and not hideNamedArt(entry,stock) then releaseNamedArts(entry);return false end
    if type(stock)=="table" and stock~=custom and safe(stock.GetParent,stock)==p then
        local native=false
        local failed=false
        local function independent(part)
            if safe(part.IsIgnoringParentAlpha,part)==true then return true end
            local alpha=safe(part.GetEffectiveAlpha,part)
            return type(alpha)=="number" and finite(alpha) and alpha>0 and alpha<=1
        end
        -- An exact current receipt must already own the native stock
        -- parent. No extra lease on custom/legacy or denied stock surfaces.
        local owner=entry.art[stock]
        native=owner and owner.clearReceipt and clearReceiptCurrent(owner)
        if native then
            namedStockArt(stock,function(part)
                -- Healthy alpha-zero children require no fresh hook or
                -- lease work. Existing post-hooks handle ordinary repaint;
                -- the retained scanner catches any native direct repaint.
                -- A confirmed-other-pet filter has no replacement bar.
                -- Never touch a protected, forbidden or unreadable leaf
                -- to obtain an all-or-nothing named-display transaction.
                -- Ordinary independently writable siblings remain eligible.
                if entry.filtered and (not artFlag(part,"IsProtected",false,true)
                    or not artFlag(part,"IsForbidden",false,true)
                    or not artFlag(part,"CanBeAccessedInContext",true,true)) then failed=true;return end
                local alpha=safe(part.GetAlpha,part)
                if finite(alpha) and alpha>0 and alpha<=1 and independent(part) then
                    if not hideNamedArt(entry,part) then failed=true end
                end
            end)
        end
        -- Only a named replacement requires an atomic stock-art swap.
        -- Filter-only other pets retain accepted, independently authorized
        -- masks when a sibling leaf refuses; do not retry through its parent.
        if failed then
            if not entry.filtered then releaseNamedArts(entry);return false end
            local _,guid=matchUnlisted(entry.token,p)
            if filteredBars[p]~=entry or guid~=entry.guid or not owner or entry.art[stock]~=owner
                or namedOwner(stock,owner)~=true or not clearReceiptCurrent(owner)
                or safe(stock.GetAlpha,stock)~=0 then releaseNamedArts(entry);return false end
        end
    end
    -- Leave the native anchor and Plater's parent opacity alone. Only cover
    -- the attached health/name/level art for this exact matching pet.
    if not protectedRoot then
        hideNamedArt(entry,p.ActorNameSpecial)
        hideNamedArt(entry,p.ActorTitleSpecial)
        hideNamedArt(entry,p.unitName)
    end
    if (not issecretvalue or not issecretvalue(custom)) and type(custom)=="table" then
        for _,key in ipairs({"healthBar","HealthBar"})do
            local known,part=nativeMember(custom,key)
            if not known or part~=nil and not hideNamedArt(entry,part) then releaseNamedArts(entry);return false end
        end
        hideNamedArt(entry,custom.ActorNameSpecial)
        hideNamedArt(entry,custom.ActorTitleSpecial)
        hideNamedArt(entry,custom.unitName)
        hideNamedArt(entry,custom.nameText)
        hideNamedArt(entry,custom.actorLevel)
    end
    return true
end
local function dropNamed(plate,removal)
    local entry=namedBars[plate]
    if not entry then return end
    namedBars[plate]=nil
    releaseNamedArts(entry,removal)
    paintDispel(entry.display,nil)
    entry.display:Hide()
    anchors[entry.display]=nil;pcall(entry.display.ClearAllPoints,entry.display)
end
-- A named-only user still enables WoW's global companion category to
-- expose native anchors. Suppress only exact, positively identified
-- unlisted friendly pets using the same existing art ownership receipts.
-- Do not hide the native anchor, change other addons' settings, or write
-- any art the existing native accessibility checks reject.
dropFiltered=function(plate,removal)
    local entry=filteredBars[plate]
    if not entry then return end
    filteredBars[plate]=nil
    if type(AT.NQTRetireProtectedLevelBadge)=="function" then
        AT.NQTRetireProtectedLevelBadge(plate,"pet")
    end
    releaseNamedArts(entry,removal)
end
updateFiltered=function(token,plate,admission)
    local active=filteredBars[plate]
    if active and active.admission then return end
    local name,guid=matchUnlisted(token,plate)
    if admission and (not name or filteredBars[plate] or admission(guid)~=true) then return end
    if not name then dropFiltered(plate);return end
    local e=filteredBars[plate]
    if not e or e.token~=token or e.guid~=guid then
        dropFiltered(plate)
        e={filtered=true,token=token,guid=guid,plate=plate,art={}}
        filteredBars[plate]=e
    end
    -- The native faction-event receipt covers only this synchronous
    -- admission. Ordinary refresh and later owner callbacks are unchanged.
    e.admission=admission
    replaceNamedArt(e)
    if admission then
        e.admission=nil
        if filteredBars[plate]==e and not next(e.art) then filteredBars[plate]=nil end
        -- Do not start a new Core level-only observer transaction from
        -- this event. A pre-masked stock with independent level art can
        -- still use the original ordinary refresh/regen path.
        return
    end
    e.admission=nil
    -- The named-only filter can have a positive unlisted pet even when
    -- the player's own pet does not exist. Its protected native root
    -- remains read-only; use the existing exact level-only Core boundary.
    if type(AT.NQTMaskProtectedLevelBadge)=="function" and safe(InCombatLockdown)==false then
        local now=safe(GetTime)
        if finite(now) and (not e.nextLevelAudit or now>=e.nextLevelAudit or now<e.nextLevelAudit-2.5) then
            e.nextLevelAudit=now+2.5
            if artFlag(plate,"IsProtected",true,false) and protectedOtherLevelWanted(token,plate,guid) then
                AT.NQTMaskProtectedLevelBadge("pet",plate,token,guid,protectedOtherLevelWanted)
            end
        end
    end
end
local function updateNamed(token,plate)
    local name,guid=matchNamed(token,plate)
    if not name then dropNamed(plate);updateFiltered(token,plate);return end
    dropFiltered(plate)
    local e=namedBars[plate]
    if not e or e.token~=token or e.guid~=guid then
        dropNamed(plate)
        local display=namedCache[plate]
        if not display then
            local ok,newBar=pcall(createBar)
            if not ok then return end
            display=newBar
            namedCache[plate]=display
        end
        e={display=display,token=token,guid=guid,plate=plate,art={}}
        namedBars[plate]=e
    end
    local d=e.display
    if not positionPet(plate,d) then releaseNamedArts(e);d:Hide();return end
    if not paintHealth(d,token,read(UnitHealth,token,"number"),read(UnitHealthMax,token,"number")) then releaseNamedArts(e);d:Hide();return end
    if e.name~=name then d.petName:SetText(name);e.name=name;paintDispel(d,token) end
    if replaceNamedArt(e) then d:Show() else d:Hide();releaseNamedArts(e) end
end
local observerUnknown={}
local function observerState(frame,reader,key)
    local ok,fn=pcall(function()return frame[reader] end)
    if not ok or not ordinary(fn) then return observerUnknown,true end
    if fn==nil then return nil,false end
    if type(fn)~="function" then return observerUnknown,true end
    local good,v=pcall(fn,frame,key)
    if good and ordinary(v) then return v,true end
    return observerUnknown,true
end
local function observerWrite(frame,receipt,kind,key,wanted)
    local reader,writer,arg
    if kind=="event" then
        reader="IsEventRegistered";writer=wanted and "RegisterEvent" or "UnregisterEvent"
    else reader="GetScript";writer="SetScript";arg=wanted end
    local observed,available=observerState(frame,reader,key)
    local id=kind..":"..key
    local old=receipt[id]
    if available and observed==wanted and (kind=="event" or wanted~=nil or observed==nil)
        or not available and old and old.confirmed and old.wanted==wanted then
        receipt[id]={confirmed=true,wanted=wanted};return true
    end
    -- Missing native script readback is distinguishable from nil. A
    -- present script reader that throws/returns opaque is not evidence
    -- that a nonnil handler is armed, or that a requested nil is clear.
    local t=clock()
    if old and old.wanted==wanted and not old.confirmed and old.at~=nil
        and (not t or old.at==true or type(old.at)=="number" and t>=old.at and t-old.at<.5) then return false end
    receipt[id]={wanted=wanted,at=t or true}
    local fn=frame[writer]
    local good,value;if kind=="event" then good,value=pcall(fn,frame,key)
    else good,value=pcall(fn,frame,key,arg) end
    local actual,has=observerState(frame,reader,key)
    local confirmed=has and actual==wanted or not has and good and ordinary(value) and value~=false
    if confirmed then receipt[id]={confirmed=true,wanted=wanted};return true end
    return false
end
local namedReceipt,xpReceipt={},{}
local namedActive,namedEvent,namedUpdate
local function nativeObserverHas(frame,receipt,kind,key,wanted)
    local observed,available=observerState(frame,kind=="event" and "IsEventRegistered" or "GetScript",key)
    local old=receipt[kind..":"..key]
    if available then return observed==wanted end
    return old and old.confirmed and old.wanted==wanted
end
local function namedReady()
    return namedActive and namedDriver and AT.db and AT.db.enabled~=false and next(namesWanted)
        and nativeObserverHas(namedDriver,namedReceipt,"script","OnEvent",namedEvent)
        and nativeObserverHas(namedDriver,namedReceipt,"script","OnUpdate",namedUpdate)
        and nativeObserverHas(namedDriver,namedReceipt,"event","NAME_PLATE_UNIT_ADDED",true)
        and nativeObserverHas(namedDriver,namedReceipt,"event","NAME_PLATE_UNIT_REMOVED",true)
end
local function syncPetXP(wanted)
    local accepted=observerWrite(events,xpReceipt,"event","UNIT_PET_EXPERIENCE",wanted)
    xpListening=wanted and accepted or false
    if not xpListening and bar and bar.xp then bar.xp:Hide() end
end
-- Only a successfully scanned, currently armed named observer can stand
-- in for an unrelated own-health refresh. Options and lifecycle events
-- still take the full synchronous path.
local function namedWatchCurrent(scope)
    local api,db,owner=C_NamePlate,AT.db,AT.char
    return namedReady() and scope and public(api) and type(api)=="table" and rawequal(api,scope.api)
        and rawequal(api.GetNamePlates,scope.list) and rawequal(api.GetNamePlateForUnit,scope.byUnit)
        and rawequal(UnitGUID,scope.guid) and rawequal(UnitName,scope.name) and rawequal(UnitIsUnit,scope.unit)
        and public(db) and type(db)=="table" and rawequal(db,scope.db)
        and public(owner) and type(owner)=="table" and rawequal(owner,scope.owner)
        and public(db.petBarFriendlyNames) and db.petBarFriendlyNames==scope.names
        and public(db.petBarWidth) and db.petBarWidth==scope.width
        and public(db.petBarHeight) and db.petBarHeight==scope.height
        and public(db.petBarShowPercent) and db.petBarShowPercent==scope.percent
end
local function clearNamed(keepFiltered)
    namedWatchScope=nil
    for plate in pairs(namedBars)do dropNamed(plate) end
    if not keepFiltered then for plate in pairs(filteredBars)do dropFiltered(plate) end end
end
local function scanNamed()
    if not namedReady() then clearNamed();return end
    restorePendingNamedArts()
    local list=safe(C_NamePlate and C_NamePlate.GetNamePlates)
    local seen={}
    local function recheckTracked()
        namedWatchScope=nil
        -- An unavailable census is not evidence of a removed plate.
        -- Recheck only existing receipts by their exact current native
        -- token, never enumerate arbitrary unknown providers.
        for plate,e in pairs(namedBars) do
            local name,guid=matchNamed(e.token,plate)
            if not name or guid~=e.guid then dropNamed(plate) end
        end
        for plate,e in pairs(filteredBars) do
            local name,guid=matchUnlisted(e.token,plate)
            if not name or guid~=e.guid then dropFiltered(plate) end
        end
    end
    if not ordinary(list) or type(list)~="table" then recheckTracked();return end
    if type(list)=="table" then
        -- Native nameplate census is a generic table, not necessarily
        -- a dense array. Retire an absent lease only after a complete,
        -- ordinary bounded census; never drop masks on a refused read.
        local key,complete
        for _=1,2048 do
            local ok,nextKey,plate=pcall(next,list,key)
            if not ok or not ordinary(nextKey) then recheckTracked();return end
            if nextKey==nil then complete=true;break end
            key=nextKey
            if ordinary(plate) and not seen[plate] and petRootRead(plate) and usable(plate) then
                local token=plateToken(plate)
                if token then seen[plate]=true;updateNamed(token,plate) end
            end
        end
        if not complete then recheckTracked();return end
    end
    for plate in pairs(namedBars)do if not seen[plate] then dropNamed(plate)end end
    for plate in pairs(filteredBars)do if not seen[plate] then dropFiltered(plate)end end
    if type(list)~="table" then namedWatchScope=nil;return end
    return true
end
namedEvent=function(_,event,token)
    if not namedReady() then clearNamed();return end
    if type(token)~="string" or issecretvalue and issecretvalue(token) then return end
    if event=="NAME_PLATE_UNIT_REMOVED" then
        for plate,e in pairs(namedBars)do if e.token==token then dropNamed(plate,true) end end
        for plate,e in pairs(filteredBars)do if e.token==token then dropFiltered(plate,true) end end
    else
        local p=safe(C_NamePlate and C_NamePlate.GetNamePlateForUnit,token)
        if p and petRootRead(p) then updateNamed(token,p) end
    end
end
namedUpdate=function(_,dt)
    if not namedReady() then clearNamed();return end
    namedElapsed=namedElapsed+dt
    if namedElapsed>=.12 then namedElapsed=0;scanNamed() end
end
local function syncNamed(wanted)
    namedWatchScope=nil
    namedActive=not not wanted
    if not wanted then
        clearNamed(AT.db and AT.db.enabled~=false and AT.db.petBarEnabled==true and outdoor())
        if namedDriver then
            observerWrite(namedDriver,namedReceipt,"event","NAME_PLATE_UNIT_ADDED",false)
            observerWrite(namedDriver,namedReceipt,"event","NAME_PLATE_UNIT_REMOVED",false)
            observerWrite(namedDriver,namedReceipt,"script","OnEvent",nil)
            observerWrite(namedDriver,namedReceipt,"script","OnUpdate",nil)
        end
        return
    end
    if not namedDriver then
        local ok,frame=pcall(CreateFrame,"Frame")
        if not ok or not ordinary(frame) or type(frame)~="table" then return end
        namedDriver=frame
    end
    observerWrite(namedDriver,namedReceipt,"script","OnEvent",namedEvent)
    observerWrite(namedDriver,namedReceipt,"script","OnUpdate",namedUpdate)
    observerWrite(namedDriver,namedReceipt,"event","NAME_PLATE_UNIT_ADDED",true)
    observerWrite(namedDriver,namedReceipt,"event","NAME_PLATE_UNIT_REMOVED",true)
    if not namedReady() then clearNamed();return end
    namedElapsed=0
    if scanNamed() then
        local api,db,owner=C_NamePlate,AT.db,AT.char
        if public(api) and type(api)=="table" and public(owner) and type(owner)=="table"
            and type(api.GetNamePlates)=="function" and type(api.GetNamePlateForUnit)=="function"
            and public(db.petBarFriendlyNames) and type(db.petBarFriendlyNames)=="string"
            and public(db.petBarWidth) and public(db.petBarHeight)
            and public(db.petBarShowPercent) then
            namedWatchScope={api=api,list=api.GetNamePlates,byUnit=api.GetNamePlateForUnit,
                guid=UnitGUID,name=UnitName,unit=UnitIsUnit,db=db,owner=owner,names=db.petBarFriendlyNames,
                width=db.petBarWidth,height=db.petBarHeight,percent=db.petBarShowPercent}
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
-- The aura event can arrive between native pool ownership change and
-- our existing nameplate scan. Do not repaint a recycled entry or read
-- another unit's aura into a saved named-pet display.
local function ownDispelCurrent()
    if not anchoredPlate then return end
    if usable(anchoredPlate) and confirmedToken(anchoredPlate) then paintDispel(bar,"pet")
    else
        ownArtReady=false
        paintDispel(bar,nil)
        if bar then bar:Hide() end
        restoreOwnArt()
    end
end
local function namedDispelCurrent(e)
    local _,guid=matchNamed(e.token,e.plate)
    if guid~=e.guid then dropNamed(e.plate);return end
    paintDispel(e.display,e.token)
end
local function auraAlias(unit,token)
    local secrets=C_Secrets
    if secrets then
        local comparable=secrets.CanCompareUnitTokens
        local restricted=safe(secrets.HasSecretRestrictions)~=false
        if type(comparable)=="function" then
            if safe(comparable,unit,token)~=true then return false end
        elseif restricted then return false end
        if restricted and safe(secrets.ShouldUnitComparisonBeSecret,unit,token)~=false then return false end
    end
    return safe(UnitIsUnit,unit,token)==true
end
-- NAME_PLATE_UNIT_ADDED is also listened to by the native driver,
-- which acquires and binds UnitFrame inside its event handler. Our
-- own-only filter has no census ticker. If we see the exact friendly
-- other pet before that ordinary binding exists, recheck once afterward.
-- Unknown/refused identity and denied roots never authorize a write.
local function deferNativePetAdd(token,plate)
    local rootOK,protectedRoot=petRootRead(plate)
    if not ordinary(token) or type(token)~="string" or not token:match("^nameplate%d+$")
        or pendingNativePetAdd[token] or not outdoor() or safe(InCombatLockdown)~=false
        or not AT.db or AT.db.enabled==false or AT.db.petBarEnabled~=true or next(namesWanted)
        or not rootOK or not sameNativePlate(token,plate) or ownsUnit(token)
        or read(UnitExists,token,"boolean")~=true or safe(UnitIsPlayer,token)~=false
        or safe(UnitIsFriend,"player",token)~=true or safe(UnitCanAttack,"player",token)~=false then return end
    local guid=read(UnitGUID,token,"string")
    if not guid or guid=="" or not otherPetIdentity(token,guid,safe(UnitIsOtherPlayersPet,token)) then return end
    local known,get=nativeMember(plate,"GetUnit")
    if not known or type(get)~="function" then return end
    local ok,current=pcall(get,plate)
    local stockKnown,stock=nativeMember(plate,"UnitFrame")
    if not ok or not ordinary(current) or current~=nil and current~=token
        or not stockKnown then return end
    if stock~=nil then
        -- Plater-v664 prepares its stock fallback's anchor after .1s
        -- when the custom actor is hidden. An exact ordinary pre-anchor
        -- can receive a single event receipt; the callback still needs
        -- the original full hiddenPlaterStock proof before masking.
        local versionOK,version=nativeMember(Plater,"versionString")
        local addonOK,loaded=nativeMember(C_AddOns,"IsAddOnLoaded")
        local customOK,custom=nativeMember(plate,"unitFramePlater")
        local actorOK,actor=nativeMember(plate,"unitFrame")
        local ownerOK,owner=nativeMember(custom,"PlateFrame")
        local screenOK,screen=nativeMember(custom,"PlaterOnScreen")
        local anchorOK,anchor=nativeMember(plate,"PlaterAnchorFrame")
        if not protectedRoot or current~=token or not versionOK or version~="Plater-v664-Forever" or not addonOK
            or safe(loaded,"Plater")~=true or not customOK or not actorOK or not rawequal(actor,custom)
            or not plateAccessible(custom) or not ownerOK or not rawequal(owner,plate)
            or not screenOK or screen~=false or safe(custom.IsShown,custom)~=false
            or not anchorOK or not plateAccessible(anchor) or safe(anchor.GetParent,anchor)~=plate
            or not plateAccessible(stock) or safe(stock.GetParent,stock)~=plate
            or hiddenPlaterStock(plate,custom,stock,token) then return end
    end
    local after=C_Timer and C_Timer.After
    if not ordinary(after) or type(after)~="function" then return end
    local db,api,owner=AT.db,C_NamePlate,AT.char
    local lookup,guidReader,nameReader,attackReader,friendReader=api.GetNamePlateForUnit,UnitGUID,UnitName,UnitCanAttack,UnitIsFriend
    local ticket={}
    pendingNativePetAdd[token]=ticket
    local queued,result=pcall(after,.2,function()
        if pendingNativePetAdd[token]~=ticket then return end
        pendingNativePetAdd[token]=nil
        if AT.db~=db or AT.char~=owner or db.enabled==false or db.petBarEnabled~=true
            or not ordinary(db.petBarFriendlyNames) or next((nameList(db.petBarFriendlyNames))) or C_NamePlate~=api
            or api.GetNamePlateForUnit~=lookup or UnitGUID~=guidReader or UnitName~=nameReader
            or UnitCanAttack~=attackReader or UnitIsFriend~=friendReader or not outdoor() or safe(InCombatLockdown)~=false
            or read(UnitGUID,token,"string")~=guid or not petRootRead(plate)
            or not sameNativePlate(token,plate) or plateToken(plate)~=token then return end
        updateFiltered(token,plate)
    end)
    if not queued or not ordinary(result) or result==false then pendingNativePetAdd[token]=nil end
end
local function petEvent(_,event,unit)
    if writing then return end
    if event=="UNIT_AURA" then
        if not public(unit) or type(unit)~="string" then return end
        if anchoredPlate and (unit=="pet" or unit==anchoredToken) then ownDispelCurrent() end
        -- The own bar has already been refreshed. With no rendered named
        -- pets there is no recipient for GUID/alias matching.
        if not next(namedBars) then return end
        -- Most aura events are unrelated ordinary GUIDs. Read once,
        -- rather than comparing every visible named pet to every unit.
        local guid=read(UnitGUID,unit,"string")
        if guid=="" then guid=nil end
        for _,e in pairs(namedBars) do
            if unit==e.token or guid and guid==e.guid or not guid and auraAlias(unit,e.token) then namedDispelCurrent(e) end
        end
        return
    elseif event=="SPELLS_CHANGED" or event=="PLAYER_TALENT_UPDATE" or event=="ACTIVE_TALENT_GROUP_CHANGED" then
        known=nil
        ownDispelCurrent()
        for _,e in pairs(namedBars) do namedDispelCurrent(e) end
        return
    elseif event=="CVAR_UPDATE" then
        if type(unit)=="string" and (not issecretvalue or not issecretvalue(unit)) then
            local key=unit:lower()
            local category=key==modernPetCVar:lower() or key==legacyPetCVar:lower()
            if leasePending and category then
                petRetryAt=nil
                AT.RefreshPetBar();return
            end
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
        syncNamed(false)
        for plate in pairs(filteredBars)do dropFiltered(plate) end
        restoreAllArt()
        return
    elseif event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_REGEN_DISABLED" then
        if event=="PLAYER_REGEN_ENABLED" then
            petRetryAt=nil
            for _,state in pairs(masked)do if state.restore then state.retryAt=nil end end
            for _,state in pairs(namedMasks)do if state.restore then state.retryAt=nil end end
        end
        AT.RefreshPetBar()
        if event=="PLAYER_REGEN_ENABLED" then recoverProtectedOtherLevels() end
        return
    elseif event=="NAME_PLATE_UNIT_ADDED" then
        if not ownsUnit(unit) then
            if AT.db.petBarEnabled==true and C_NamePlate and not next(namesWanted) then
                local candidate=safe(C_NamePlate.GetNamePlateForUnit,unit,false)
                if candidate and petRootRead(candidate) then
                    updateFiltered(unit,candidate)
                    deferNativePetAdd(unit,candidate)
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
        if ordinary(unit) and type(unit)=="string" then pendingNativePetAdd[unit]=nil end
        if not next(namesWanted) then
            for plate,e in pairs(filteredBars)do if e.token==unit then dropFiltered(plate,true) end end
        end
        for frame,state in pairs(masked) do if state.token==unit then restoreArt(frame,true) end end
        if unit==anchoredToken or unit==tokenHint or ownsUnit(unit)
            or anchoredToken=="pet" and not confirmedToken(anchoredPlate) then
            if anchoredPlate and anchoredToken=="pet" then restoreArt(anchoredPlate.UnitFrame,true) end
            removedPlate,tokenHint=anchoredPlate,nil
            detach()
            if not outdoor() then AT.RefreshPetBar() end
        end
    elseif event=="UNIT_PET_EXPERIENCE" then
        refreshPetXP()
    elseif event=="PLAYER_ENTERING_WORLD" or event=="UNIT_PET" and unit=="player" then
        pendingNativePetAdd={}
        tokenHint,removedPlate,cvarRetried=nil,nil,nil
        detach()
        restoreAllArt()
        AT.RefreshPetBar()
        scheduleBootstrap()
    elseif event=="UNIT_FACTION" then
        -- A positively friendly other pet may become eligible without
        -- a new ADD or name event. This wake only admits a new exact
        -- ordinary own-only filter; never retire or repaint a hostile
        -- plate, an existing lease, a named exception or a cold owner.
        local db,character,api=AT.db,AT.char,C_NamePlate
        if not ordinary(unit) or type(unit)~="string" or not unit:match("^nameplate%d+$")
            or not db or db.enabled==false or db.petBarEnabled~=true or next(namesWanted)
            or not ordinary(db.petBarFriendlyNames) or next((nameList(db.petBarFriendlyNames)))
            or not outdoor() or safe(InCombatLockdown)~=false or not ordinary(api) or type(api)~="table"
            or safe(UnitIsFriend,"player",unit)~=true or safe(UnitCanAttack,"player",unit)~=false
            or safe(UnitIsPlayer,unit)~=false or ownsUnit(unit) then return end
        local guid,other=read(UnitGUID,unit,"string"),safe(UnitIsOtherPlayersPet,unit)
        if not guid or not (guid:match("^Pet%-%d+%-%d+%-%d+%-%d+%-%d+%-%x+$")
            or guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-%x+$"))
            or not (other==true or other==false and guid:match("^Creature%-")
            and otherPetIdentity(unit,guid,other)) then return end
        local known,lookup=nativeMember(api,"GetNamePlateForUnit")
        if not known or type(lookup)~="function" then return end
        local plate=safe(lookup,unit,false)
        if not plate or filteredBars[plate] or not petRootRead(plate) then return end
        local stockOK,stock=nativeMember(plate,"UnitFrame")
        local customOK,custom=nativeMember(plate,"unitFramePlater")
        if not stockOK or not customOK or type(stock)~="table" then return end
        local function stockCurrent()
            local readable,protectedRoot=petRootRead(plate)
            if not readable then return false end
            local hasStock,currentStock=nativeMember(plate,"UnitFrame")
            local hasCustom,currentCustom=nativeMember(plate,"unitFramePlater")
            return hasStock and hasCustom and rawequal(currentStock,stock) and rawequal(currentCustom,custom)
                and plateAccessible(stock) and artFlag(stock,"IsProtected",false,false)
                and safe(stock.GetParent,stock)==plate
                and (custom==nil or protectedRoot and hiddenPlaterStock(plate,custom,stock,unit))
        end
        if not stockCurrent() then return end
        local function admit(current)
            return current==guid and AT.db==db and AT.char==character
                and db.enabled~=false and db.petBarEnabled==true
                and ordinary(C_NamePlate) and rawequal(C_NamePlate,api)
                and rawequal(select(2,nativeMember(api,"GetNamePlateForUnit")),lookup)
                and not next(namesWanted)
                and ordinary(db.petBarFriendlyNames) and not next((nameList(db.petBarFriendlyNames)))
                and safe(InCombatLockdown)==false and safe(UnitIsOtherPlayersPet,unit)==other
                and otherPetIdentity(unit,guid,other) and read(UnitGUID,unit,"string")==guid
                and safe(UnitIsFriend,"player",unit)==true and safe(UnitCanAttack,"player",unit)==false
                and not ownsUnit(unit) and sameNativePlate(unit,plate) and plateToken(plate)==unit
                and stockCurrent()
                and safe(UnitIsFriend,"player",unit)==true and safe(UnitCanAttack,"player",unit)==false
        end
        local name,current=matchUnlisted(unit,plate)
        if name and not filteredBars[plate] and admit(current) then
            updateFiltered(unit,plate,admit)
        end
        return
    elseif event=="UNIT_NAME_UPDATE" and ordinary(unit) and type(unit)=="string" and unit~="pet" then
        -- The native ADD can precede its ordinary name/GUID receipt.
        -- A later native nameplate-name event is a bounded identity wake,
        -- not a timer or a repeated scan of all visible plates.
        if unit:match("^nameplate%d+$") and AT.db and AT.db.enabled~=false and AT.db.petBarEnabled==true
            and not next(namesWanted) and C_NamePlate then
            local plate=safe(C_NamePlate.GetNamePlateForUnit,unit,false)
            if plate and petRootRead(plate) then updateFiltered(unit,plate) end
        end
    elseif (event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_NAME_UPDATE") and ordinary(unit) and unit=="pet" then
        AT.RefreshPetBar(event~="UNIT_NAME_UPDATE" and ownHealthRefresh or nil)
    end
end
function AT.RefreshPetBar(reason)
    if not events or writing then return end
    if reason~=ownHealthRefresh then clearPetMiss() end
    local addonEnabled=AT.db and AT.db.enabled~=false
    local enabled=addonEnabled and AT.db.petBarEnabled==true
    local wantXP=enabled and wantsPetXP() or false
    namesWanted=nameList(addonEnabled and AT.db.petBarFriendlyNames)
    if type(AT.NQTRefreshProtectedLevelBadges)=="function" then AT.NQTRefreshProtectedLevelBadges("pet") end
    local named=next(namesWanted)~=nil and C_NamePlate~=nil
    -- The native pet category is not a substitute for an inaccessible
    -- overhead bar in instances. Release only the setting NQT enabled.
    local isOutdoor,knownOutdoor,zoneKnown=outdoor()
    local ownWanted=enabled and isOutdoor and read(UnitExists,"pet","boolean")==true or false
    -- Unknown zone state is not proof an active feature should change its
    -- native settings. Explicit opt-out can still release accepted leases.
    if zoneKnown or not enabled and not named then
        syncPetCVar(ownWanted or named and isOutdoor)
    end
    local scope=reason==ownHealthRefresh and ownWanted and knownOutdoor and named and ownHealthReady
        and anchoredPlate and not namedBars[anchoredPlate] and public(anchoredToken)
        and type(anchoredToken)=="string" and anchoredToken~="pet" and namedWatchScope
    local deferNamed=scope and namedWatchCurrent(scope)
    restorePendingNamedArts()
    if not deferNamed then syncNamed(named) end
    if enabled and isOutdoor and not named and reason~=ownHealthRefresh then filterExistingPlates() end
    if not enabled or not isOutdoor or named then pendingNativePetAdd={} end
    if not ownWanted then restoreAllArt() end
    if not enabled and not named then
        bootstrapGeneration=(bootstrapGeneration or 0)+1
        if listening then events:UnregisterAllEvents();listening=nil;recoveryListening=nil end
        -- Disabled widgets perform no periodic work. Keep only native
        -- lifecycle notices needed to retire an exact accepted lease.
        if leasePending or hasPendingOwnArt() then
            if not recoveryListening then
                for _,e in ipairs({"CVAR_UPDATE","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD"})do pcall(events.RegisterEvent,events,e)end
                recoveryListening=true
            end
        elseif recoveryListening then events:UnregisterAllEvents();recoveryListening=nil end
        syncPetXP(false)
        detach()
        tokenHint,removedPlate,cvarRetried=nil,nil,nil
        return
    end
    if not listening then
        if recoveryListening then events:UnregisterAllEvents();recoveryListening=nil end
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
        events:RegisterEvent("UNIT_NAME_UPDATE")
        pcall(events.RegisterEvent,events,"UNIT_FACTION")
        events:RegisterUnitEvent("UNIT_HEALTH","pet")
        events:RegisterUnitEvent("UNIT_MAXHEALTH","pet")
        listening=true
    end
    -- The main observer may have reset all registrations while changing
    -- its lifecycle mode. Own XP is bound only after that reset.
    syncPetXP(wantXP)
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
    if not bindToPlate(plate,token) then
        renderStatus="could not position the bar";ownArtReady=false;bar:Hide();restoreOwnArt();return
    end
    refreshPetXP()
    local healthReady,publicHealth=refreshOwnHealth()
    if deferNamed and (not publicHealth or not namedWatchCurrent(scope)) then syncNamed(named) end
    if not healthReady then
        ownArtReady=false;bar:Hide()
        restoreOwnArt()
        return
    end
    bar.petName:SetText(read(UnitName,"pet","string") or "")
    paintDispel(bar,"pet")
    ownArtReady=hideStockArt(plate,token or "pet")==true
    renderStatus=nil
    if ownArtReady then bar:Show() else bar:Hide();restoreOwnArt() end
end
local function statusText()
    if not AT.db or AT.db.enabled==false or AT.db.petBarEnabled~=true then return "off in Classes > Smart Buff" end
    if read(UnitExists,"pet","boolean")~=true then return "no active pet" end
    -- Never substitute a stationary HUD or an unverified world anchor.
    local category=getPetCVar(modernPetCVar) or getPetCVar(legacyPetCVar)
    clearPetMiss()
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
