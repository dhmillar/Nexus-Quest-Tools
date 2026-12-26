local _,AT=...
local nameplate=C_NamePlate
local current,visual,mask={},{},setmetatable({},{__mode="k"})
local maskedByUnit={}
local released,restoreWork=setmetatable({},{__mode="k"}),{}
local hooks=setmetatable({},{__mode="k"})
local hookGeneration=0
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
local stockHooked,stockWitness,attachStockWitness,currentDrawable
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
local function nativeReceipt(fn,...)
    if type(fn)~="function" then return nil,false end
    local ok,value=pcall(fn,...)
    if not ok or issecretvalue and issecretvalue(value) then return nil,true,false end
    return value,true,true
end
local pumpRetry
local function work()
    local want=census~=nil or rosterPending or priority.first~=nil or healthWork.first~=nil
    local expected=want and pump or nil
    local actual,has,known=nativeReceipt(eventFrame.GetScript,eventFrame,"OnUpdate")
    if has and known and actual==expected or not has and want==pumpOn then
        pumpOn=want;pumpRetry=nil;return
    end
    local now=nativeReceipt(GetTime)
    if pumpRetry and pumpRetry.want==want and (type(now)~="number" or type(pumpRetry.at)~="number" or now<pumpRetry.at) then return end
    local ok,result=pcall(eventFrame.SetScript,eventFrame,"OnUpdate",expected)
    actual,has,known=nativeReceipt(eventFrame.GetScript,eventFrame,"OnUpdate")
    if has and known and actual==expected or not has and ok and result~=false
        and (not issecretvalue or not issecretvalue(result)) then
        pumpOn=want;pumpRetry=nil
    else
        pumpOn=false
        pumpRetry={want=want,at=type(now)=="number" and now+.25 or nil}
    end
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
local function ticketExpired(ticket)
    local now=nativeReceipt(GetTime)
    return ticket and type(now)=="number" and now==now and type(ticket.deadline)=="number"
        and (now>=ticket.deadline or now<ticket.started)
end
local function scheduleMaintenance()
    if ticketExpired(timerPending) then timerPending=nil end
    if timerPending or not (active.first or retryFirst.first or retryLast.friend.first or retryLast.enemy.first or waitingWork.first or restoreWork.first)
        or not (C_Timer and type(C_Timer.After)=="function") then return end
    local delay=(active.first or retryFirst.first or retryLast.friend.first or retryLast.enemy.first or waitingWork.first) and .15 or .5
    local now=nativeReceipt(GetTime)
    local ticket={started=type(now)=="number" and now or nil,deadline=type(now)=="number" and now+delay+1 or nil}
    local arming=true
    timerPending=ticket
    local ok,result=pcall(C_Timer.After,delay,function()
        if timerPending~=ticket then return end
        timerPending=nil
        if arming then return end -- rejected synchronous scheduler, no recursive work
        maintain()
        scheduleMaintenance()
    end)
    arming=false
    if timerPending==ticket and (not ok or issecretvalue and issecretvalue(result) or result==false) then timerPending=nil end
end
local events={}
local eventRetry={}
local function setEvent(event, enabled)
    enabled=enabled==true
    local actual,has,known=nativeReceipt(eventFrame.IsEventRegistered,eventFrame,event)
    if has and known and actual==enabled or not has and (events[event]==true)==enabled then
        events[event]=enabled or nil;eventRetry[event]=nil;return
    end
    local now=nativeReceipt(GetTime)
    local retry=eventRetry[event]
    if retry and retry.enabled==enabled and (type(now)~="number" or type(retry.at)~="number" or now<retry.at) then return end
    local method=enabled and eventFrame.RegisterEvent or eventFrame.UnregisterEvent
    local ok,result=pcall(method,eventFrame,event)
    actual,has,known=nativeReceipt(eventFrame.IsEventRegistered,eventFrame,event)
    if has and known and actual==enabled or not has and ok and result~=false
        and (not issecretvalue or not issecretvalue(result)) then
        events[event]=enabled or nil;eventRetry[event]=nil
    else eventRetry[event]={enabled=enabled,at=type(now)=="number" and now+.5 or nil} end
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
-- A native frame's member lookup can be refused before its method is
-- invoked. Keep the protected lookup separate from the protected call so
-- a withheld method cannot abort the census or authorize another frame.
-- A shared accessor avoids allocating a closure per plate/poll.
local function readMember(object,key) return object[key] end
local function framePredicate(object,key,expected,allowAbsent)
    local ok,method=pcall(readMember,object,key)
    if not ok or not plain(method) then return false end
    if method==nil then return allowAbsent==true end
    return type(method)=="function" and safe(method,object)==expected
end
local function modifiable(plate)
    return plain(plate) and type(plate)=="table"
        and framePredicate(plate,"IsForbidden",false,false)
        and framePredicate(plate,"CanBeAccessedInContext",true,true)
end
local function available(plate)
    return modifiable(plate) and framePredicate(plate,"IsVisible",true,true)
end
-- Current stock native plate identity must agree with Blizzard's exact
-- driver/template and authoritative NamePlateBaseMixin.GetUnit. Legacy
-- or custom frames can keep their independent reverse-binding path;
-- a current native getter's unknown or different receipt cannot borrow it.
local function stockBindingState(plate,u)
    local driver,base=NamePlateDriverFrame,NamePlateBaseMixin
    if not plain(driver) then return nil,true end
    if not driver then return true,false end
    local function ordinaryField(o,k)
        if not plain(o) or type(o)~="table" then return nil,false end
        local ok,v=pcall(function()return o[k]end)
        if not ok or not plain(v) then return nil,false end
        return v,true
    end
    local owner,known=ordinaryField(plate,"driverFrame")
    local template,readable=ordinaryField(plate,"unitFrameTemplate")
    if not known or not readable then return nil,true end
    if owner~=driver and template~="NamePlateUnitFrameTemplate" then return true,false end
    if owner~=driver or template~="NamePlateUnitFrameTemplate" or not plain(base) or not base then return nil,true end
    local getter,ok=ordinaryField(plate,"GetUnit")
    local original,stockOK=ordinaryField(base,"GetUnit")
    if not ok or not stockOK or type(original)~="function" then return nil,true end
    if getter==nil then
        -- An ordinary absent method is not an unreadable result. Preserve
        -- sparse/older compatible frames only with the exact current stock
        -- child, its own ordinary unit token and positive parent roundtrip.
        local child,knownChild=ordinaryField(plate,"UnitFrame")
        local parent,parentOK=ordinaryField(child,"GetParent")
        local childUnit,unitOK=ordinaryField(child,"unit")
        if knownChild and parentOK and type(parent)=="function"
            and safe(parent,child)==plate and unitOK and token(childUnit) then
            return childUnit==u,true,childUnit
        end
        return nil,true
    end
    if getter~=original then return nil,true end
    local current=safe(getter,plate)
    if not token(current) then return nil,true end
    return current==u,true,current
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
    if not token(u) or stockBindingState(plate,u)~=true then return end
    if enemyOn() and enemyArea() then
        local source=enemySource(u,plate)
        if source then return "enemy",source end
    end
    if friendOn() and outdoor() and friendly(u) then return "friend",u end
end
local function setting(name)
    return safe(C_CVar and C_CVar.GetCVar or GetCVar,name or key)
end
local function combatKnown()
    local locked=safe(InCombatLockdown)
    return locked==true or locked==false
end
local function setFriendlyCVar(name,value)
    if writing or safe(InCombatLockdown)~=false then return false end
    local native
    if not plain(C_CVar) then return false end
    if C_CVar~=nil then
        if type(C_CVar)~="table" then return false end
        local ok,value=pcall(function()return C_CVar.SetCVar end)
        if not ok or not plain(value) or value~=nil and type(value)~="function" then return false end
        native=value
    end
    local current=type(native)=="function"
    local set=current and native or SetCVar
    if not plain(set) or type(set)~="function" then return false end
    writing=true
    local ok,result=pcall(set,name,value)
    writing=nil
    -- The current native setter documents a non-nullable success bool.
    -- A void ordinary return is accepted only from the legacy global API.
    return ok and plain(result) and (current and result==true or not current and result~=false)
end
-- Cold native reads are not native preference changes. Retain only the
-- narrowly relevant CVar notification until the ordinary receipt recovers.
local cvarCold={}
local function readCVarState(cvar,valid)
    if valid then cvarCold[cvar]=nil else cvarCold[cvar]=true end
    return valid
end
local function hasNativeLease()
    local d=AT.db
    return d and (d.friendlyRangeLease or d.friendlyDisplayLease or d.friendlyDungeonLease
        or d.enemyNeutralPlateLease or d.enemyNativeNameLease)
end
local function syncRange(active)
    if writing or safe(InCombatLockdown)~=false then return end
    local d=AT.db
    if not d then return end
    local present=setting(rangeKey)
    local v=tonumber(present)
    if not readCVarState(rangeKey,finite(v) and v>0) then return end
    local lease=d.friendlyRangeLease
    if type(lease)~="table" then lease=nil end
    local original=lease and tonumber(lease.prior)
    local applied=lease and tonumber(lease.applied)
    if not active then
        rangeActive=false
        if original and original>0 and original<45 and applied and v==applied and applied>original then
            if setFriendlyCVar(rangeKey,tostring(original)) and tonumber((setting(rangeKey)))==original then d.friendlyRangeLease=nil end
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
    if not setFriendlyCVar(rangeKey,"45") then rangeActive=false;return end
    local final=tonumber((setting(rangeKey)))
    if final and final>v and final<=45 then d.friendlyRangeLease={prior=v,applied=final} end
end
local function syncVisibility(active)
    if writing or safe(InCombatLockdown)~=false then return end
    local db=AT.db
    if not db then return end
    local old=setting()
    if not readCVarState(key,old=="0" or old=="1") then return end
    local value
    if active and not leasing and old=="0" then value="1"
    elseif not active and db.friendlyDisplayLease==true and old=="1" then value="0" end
    leasing=active
    if not value then
        if not active and old~="1" then db.friendlyDisplayLease=nil end
        return
    end
    if setFriendlyCVar(key,value) and setting()==value then db.friendlyDisplayLease=(value=="1") or nil
    elseif active then leasing=false end
end
-- Blizzard exposes a player-only Show Only Name control for every
-- friendly player nameplate, not only protected instance plates.
-- Use it as a native backstop when the requested outdoor display is
-- names-only; a delayed or inaccessible custom overlay must not restore
-- the Blizzard health bar. No native region edits inside instances.
local dungeonPlayerCVars={"nameplateShowFriendlyPlayers",
    "nameplateShowOnlyNameForFriendlyPlayerUnits","nameplateUseClassColorForFriendlyPlayerUnitNames"}
local yieldedDungeonKeys={}
local nativePlayerStyleScope
-- Only current-scope ordinary observations can establish that the player
-- or another addon changed an already applied lease. Persisted metadata
-- from a previous login is not a current-session override receipt.
local nativePlayerStyleObserved={}
local function syncDungeonNative(only)
    if writing or safe(InCombatLockdown)~=false then return end
    local d=AT.db
    if not d then return end
    local inside,kind=call(IsInInstance)
    if inside~=true and inside~=false then return end
    local names=d.friendlyNames==true and d.friendlyNameSize~=0
    local bars=d.friendlyBars==true
    local dungeon=inside==true and (kind=="party" or kind=="raid") and friendOn() and (names or bars)
    local overworld=inside==false and friendOn() and names and not bars
    local scope=dungeon and "dungeon" or overworld and "outdoor" or nil
    if scope~=nativePlayerStyleScope then
        yieldedDungeonKeys={};nativePlayerStyleObserved={};nativePlayerStyleScope=scope
    end
    local active=scope~=nil
    -- The existing outdoor allocation lease owns the first CVar. Outside,
    -- request only the native name-only and class-color controls.
    local desired={dungeon and "1" or nil,dungeon and (bars and "0" or "1") or overworld and "1" or nil,
        active and names and "1" or nil}
    local lease=type(d.friendlyDungeonLease)=="table" and d.friendlyDungeonLease or {}
    local set=C_CVar and C_CVar.SetCVar or SetCVar
    if not set then return end
    for i,cvar in ipairs(dungeonPlayerCVars) do
      if not only or only==cvar then
        local old=setting(cvar)
        local before=lease[cvar]
        local valid=type(before)=="table" and (before.prior=="0" or before.prior=="1")
            and (before.applied=="0" or before.applied=="1")
        local target=active and desired[i] or nil
        if readCVarState(cvar,old=="0" or old=="1") then
        local observedHere=nativePlayerStyleObserved[cvar]==true
        nativePlayerStyleObserved[cvar]=true
        if valid and old~=before.applied then
            -- A persisted lease whose native setting changed before this
            -- scope began is stale, not a live user override. Forget its
            -- prior value and request the explicitly selected mode once.
            -- A later ordinary mismatch in this scope still yields.
            lease[cvar]=nil;valid=false
            if observedHere then yieldedDungeonKeys[cvar]=true end
        end
        if not target then
            if valid then
                if setFriendlyCVar(cvar,before.prior) and setting(cvar)==before.prior then lease[cvar]=nil end
            else lease[cvar]=nil end
        elseif (old=="0" or old=="1") and old~=target and not yieldedDungeonKeys[cvar] then
            if setFriendlyCVar(cvar,target) and setting(cvar)==target then
                lease[cvar]={prior=valid and before.prior or old,applied=target}
            else
                -- A native refusal/readback disagreement may recover at the
                -- next ordinary CVar notification, never through a write loop.
                cvarCold[cvar]=true
            end
        end
        end
      end
    end
    if not active then yieldedDungeonKeys={} end
    d.friendlyDungeonLease=next(lease) and lease or nil
end
local function syncEnemyNames()
    if writing or safe(InCombatLockdown)~=false then return end
    local d=AT.db
    if not d then return end
    local active=enemyOn()
    local currentValue=setting(enemyNameKey)
    if not readCVarState(enemyNameKey,currentValue=="0" or currentValue=="1") then return end
    if active then
        if enemyNameActive then return end
        enemyNameActive=true
        if currentValue~="0" then return end
        if setFriendlyCVar(enemyNameKey,"1") and setting(enemyNameKey)=="1" then d.enemyNativeNameLease=true
        else enemyNameActive=false end
    else
        enemyNameActive=false
        if not d.enemyNativeNameLease then return end
        if currentValue=="1" then
            if not setFriendlyCVar(enemyNameKey,"0") or setting(enemyNameKey)~="0" then return end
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
    if not readCVarState(friendlyPlayerKey,old=="0" or old=="1") then return end
    if active then neutralPlateLast=old end
    if safe(InCombatLockdown)~=false then return end
    local target
    if active then
        if not neutralPlateActive and not d.friendlyPlayerAllocationYield and old=="0" then target="1" end
        neutralPlateActive=true
    elseif owned and old=="1" then target="0" end
    if not target then return end
    if setFriendlyCVar(friendlyPlayerKey,target) and setting(friendlyPlayerKey)==target then
        d.enemyNeutralPlateLease=(target=="1") or nil
        if active then neutralPlateLast=target end
    elseif active then neutralPlateActive=false end
end
local applying
local function regionWritable(plate,region)
    return modifiable(plate) and plain(region) and type(region)=="table"
        and framePredicate(region,"IsForbidden",false,true)
        and framePredicate(region,"IsProtected",false,true)
        and framePredicate(region,"CanBeAccessedInContext",true,true)
        and framePredicate(plate,"CanBeAccessedInContext",true,true)
end
local friendlyPrimaryFields={"UnitFrame","unitFramePlater","unitFrame","healthBar","HealthBar"}
local function stockFriendlyWritable(plate)
    -- Our independent friendly caption is only a replacement when its
    -- primary exposed native artwork can actually be masked safely.
    for _,k in ipairs(friendlyPrimaryFields)do
        local ok,region=pcall(function()return plate[k]end)
        if not ok or not plain(region) then return false end
        if region and not regionWritable(plate,region) then return false end
    end
    return true
end
local function writeAlpha(region,alpha)
    if not combatKnown() then return end
    local readable,method=pcall(function()return region.SetAlpha end)
    if not readable or not plain(method) or type(method)~="function" then return end
    if type(AT.NQTStockAlphaRestoreMethod)=="function" then
        local exact,known=AT.NQTStockAlphaRestoreMethod(region)
        if known then if not exact then return end;method=exact end
    end
    applying=region
    safe(method,region,alpha)
    applying=nil
end
local function forgetReleased(region)
    local row=released[region]
    if row then detach(restoreWork,row);released[region]=nil end
end
-- A deferred restore may touch only the same exposed stock/attached
-- artwork, not a newly recycled frame. No native pool or map census here.
local restoreDirectFields={"UnitFrame","unitFramePlater","unitFrame","ActorNameSpecial","ActorTitleSpecial","unitName","healthBar","HealthBar","nameText","castBar"}
local function restoreAttachment(region,plate)
    if not plain(region) or not plain(plate)
        or not framePredicate(plate,"CanBeAccessedInContext",true,true) then return end
    for _,k in ipairs(restoreDirectFields)do
        local ok,part=pcall(function()return plate[k]end)
        if ok and plain(part) and part==region then return true end
    end
    local current=region
    for _=1,5 do
        local ok,fn=pcall(function()return current.GetParent end)
        if not ok or not plain(fn) or type(fn)~="function" then return end
        local readable,parent=pcall(fn,current)
        if not readable or not plain(parent) then return end
        if parent==nil or parent==UIParent then return false end
        if type(parent)~="table" then return end
        if parent==plate then return true end
        if parent==current then return end
        current=parent
    end
end
local function restoreIdentity(region,s)
    if type(s.guid)~="string" or s.guid=="" then return false end
    local plate=safe(nameplate.GetNamePlateForUnit,s.u,false)
    local guid=safe(UnitGUID,s.u)
    if safe(UnitExists,s.u)==false or plate and plate~=s.plate or type(guid)=="string" and guid~=s.guid then return false end
    if plate==s.plate and guid==s.guid and modifiable(plate) then
        local native=stockBindingState(plate,s.u)
        if native==false then return false end
        if native==true then return restoreAttachment(region,plate) end
    end
end
local function queueReleased(region,s)
    if not finite(s.alpha) or s.alpha<=0 or restoreIdentity(region,s)==false then return end
    local row=released[region]
    if not row then
        s.region=region;s.retryDelay=.25;s.retryAt=nil;released[region]=s;append(restoreWork,s)
    end
    scheduleMaintenance()
end
local function retryReleased(force)
    local now=safe(GetTime)
    local stop=restoreWork.last
    for _=1,12 do
        local row=restoreWork.first
        if not row then break end
        detach(restoreWork,row);append(restoreWork,row)
        if force or not finite(now) or not row.retryAt or now>=row.retryAt then
            local region=row.region
            local identity=restoreIdentity(region,row)
            if identity==false then forgetReleased(region)
            elseif identity==true and regionWritable(row.plate,region) then
                local alpha=safe(region.GetAlpha,region)
                if finite(alpha) then
                    if alpha~=0 then forgetReleased(region)
                    else
                        writeAlpha(region,row.alpha)
                        if safe(region.GetAlpha,region)==row.alpha then forgetReleased(region) end
                    end
                end
            end
            if released[region]==row and finite(now) then
                row.retryAt=now+row.retryDelay;row.retryDelay=math.min(3,row.retryDelay*1.5)
            end
        end
        if row==stop then break end
    end
end
local function unmask(region)
    local s=mask[region]
    if not s then return end
    mask[region]=nil
    local owner=maskedByUnit[s.u]
    if owner then owner[region]=nil end
    if not finite(s.alpha) or s.alpha<=0 then return end
    local alpha=safe(region.GetAlpha,region)
    if finite(alpha) and alpha~=0 then return end -- newer native/addon repaint owns it
    local identity=restoreIdentity(region,s)
    if identity==false then return end -- the stock region now belongs to a different unit
    if alpha==0 and identity==true and regionWritable(s.plate,region) then
        writeAlpha(region,s.alpha)
        if safe(region.GetAlpha,region)==s.alpha then return end
    end
    queueReleased(region,s)
end
-- Native 71619 clears its exact child unit before returning that stock
-- frame to the pool. A secure post-observer releases only our already
-- owned alpha-zero receipt while that same stock frame is still attached
-- and positively has no new unit; ordinary later recycled GUIDs cannot
-- inherit a stale restore. No protected/foreign frame or native visibility
-- change is authorized by this hook.
local stockClearHooks=setmetatable({},{__mode="k"})
local stockClearAttempts=setmetatable({},{__mode="k"})
local function nextHookAttempt(old,u,guid,provider)
    if old and old.accepted then return end
    local same=old and old.u==u and old.guid==guid and old.generation==hookGeneration and old.provider==provider
    local now=safe(GetTime)
    if same and (old.attempts>=4 or not finite(now) or not old.retryAt or now<old.retryAt) then return end
    local attempts=same and old.attempts+1 or 1
    return {u=u,guid=guid,generation=hookGeneration,provider=provider,attempts=attempts,
        retryAt=finite(now) and now+2^(attempts-1) or nil}
end
local function acceptsHook(ok,result)
    return ok and plain(result) and (result==nil or result==true)
end
local nativeStockNameFields={"name","Name","nameText"}
local function ordinaryField(obj,key)
    local ok,v=pcall(function()return obj[key]end)
    return ok and plain(v),v
end
local function exactStockClear(plate,stock,u,receipt)
    local base,mixin,driver=NamePlateBaseMixin,NamePlateUnitFrameMixin,NamePlateDriverFrame
    if not (plain(base) and type(base)=="table" and plain(mixin) and type(mixin)=="table"
        and plain(driver) and type(driver)=="table" and modifiable(plate) and modifiable(stock)) then return false end
    local function equal(obj,key,expected)
        local ok,v=ordinaryField(obj,key)
        return ok and v==expected
    end
    local baseGet,baseClear,stockClear
    local getOK,clearOK,stockOK
    getOK,baseGet=ordinaryField(base,"GetUnit")
    clearOK,baseClear=ordinaryField(base,"ClearUnit")
    stockOK,stockClear=ordinaryField(mixin,"OnUnitCleared")
    local expected=receipt and receipt.method or stockClear
    if not receipt and type(AT.NQTNativeStockClearMethod)=="function" then
        expected=AT.NQTNativeStockClearMethod(stock,stockClear)
    end
    if not (getOK and type(baseGet)=="function" and clearOK and type(baseClear)=="function"
        and stockOK and type(stockClear)=="function"
        and equal(plate,"driverFrame",driver) and equal(plate,"unitFrameTemplate","NamePlateUnitFrameTemplate")
        and equal(plate,"UnitFrame",stock) and equal(plate,"GetUnit",baseGet)
        and equal(plate,"ClearUnit",baseClear)
        and type(expected)=="function" and equal(stock,"OnUnitCleared",expected)) then return false end
    local pOK,plateProtected=ordinaryField(plate,"IsProtected")
    local sOK,stockProtected=ordinaryField(stock,"IsProtected")
    local parentOK,parentMethod=ordinaryField(stock,"GetParent")
    if not (pOK and safe(plateProtected,plate)==false and sOK and safe(stockProtected,stock)==false
        and parentOK and safe(parentMethod,stock)==plate) then return false end
    if type(issecurevariable)=="function" and (safe(issecurevariable,plate,"UnitFrame")~=true
        or safe(issecurevariable,stock,"OnUnitCleared")~=true) then return false end
    local ok,unit=pcall(baseGet,plate)
    local readable,childUnit=ordinaryField(stock,"unit")
    return ok and plain(unit) and unit==u and readable and childUnit==u
end
-- Current Blizzard UpdateShowOnlyName names these exact children. All
-- parent/field/ordinary checks are independent: an unavailable aura frame
-- cannot prevent suppression of a known health/level visual, or vice versa.
local nativeOnly={}
nativeOnly.fields={"AurasFrame","ClassificationFrame","RaidTargetFrame","PlayerLevelDiffFrame","LevelFrame"}
-- Pinned native NamePlates XML and Camelot level template expose these
-- exact attached leaf surfaces. Independent alpha can outlive a hidden
-- stock or level parent; never touch unrelated native name/quest artwork.
nativeOnly.levelParts={
    PlayerLevelDiffFrame={{"playerLevelDiffText","FontString"},{"playerLevelDiffIcon","Texture"},
        {"highLevelTexture","Texture"},{"selectedBorder","Texture"}},
    LevelFrame={{"LevelText","FontString"},{"HighLevelTexture","Texture"}}
}
nativeOnly.nested={{"HealthBarsContainer","healthBar"},{"CastBarsContainer","castBar"}}
nativeOnly.leases=setmetatable({},{__mode="k"})
function nativeOnly.name(plate,stock)
    local ok,name=ordinaryField(stock,"name")
    if ok and type(name)=="table" and safe(name.GetParent,name)==stock
        and regionWritable(plate,name) then return name end
end
function nativeOnly.each(plate,stock,visit)
    local name=nativeOnly.name(plate,stock)
    if not name then return end -- prove the native name is a separate direct sibling
    for _,keys in ipairs(nativeOnly.nested) do
        local ok,group=ordinaryField(stock,keys[1])
        if ok and type(group)=="table" and group~=name and safe(group.GetParent,group)==stock
            and regionWritable(plate,group) then
            local known,child=ordinaryField(group,keys[2])
            if known and type(child)=="table" and child~=name and safe(child.GetParent,child)==group
                and regionWritable(plate,child) then
                if visit(child) then return child end
            end
        end
    end
    for _,key in ipairs(nativeOnly.fields) do
        local ok,child=ordinaryField(stock,key)
        if ok and type(child)=="table" and child~=name and safe(child.GetParent,child)==stock
            and regionWritable(plate,child) then
            if visit(child) then return child end
            for _,spec in ipairs(nativeOnly.levelParts[key] or {})do
                local known,leaf=ordinaryField(child,spec[1])
                if known and type(leaf)=="table" and leaf~=name and regionWritable(plate,leaf) then
                    local parentOK,parent=ordinaryField(leaf,"GetParent")
                    local typeOK,getType=ordinaryField(leaf,"GetObjectType")
                    if parentOK and safe(parent,leaf)==child and typeOK and safe(getType,leaf)==spec[2] then
                        if visit(leaf,true) then return leaf end
                    end
                end
            end
        end
    end
end
function nativeOnly.stock(plate,u,guid)
    local d=AT.db
    if not (d and friendOn() and outdoor() and d.friendlyNames==true
        and d.friendlyNameSize~=0 and d.friendlyBars~=true and combatKnown()
        and type(guid)=="string" and guid~="" and available(plate)
        and safe(nameplate.GetNamePlateForUnit,u)==plate and safe(UnitGUID,u)==guid
        and safe(UnitIsUnit,u,"player")==false and safe(UnitCanAttack,"player",u)==false
        and friendly(u) and not otherFaction(u) and stockBindingState(plate,u)==true) then return end
    local ok,stock=ordinaryField(plate,"UnitFrame")
    if not ok or type(stock)~="table" or not regionWritable(plate,stock) then return end
    local receipt=stockClearHooks[stock]
    if not exactStockClear(plate,stock,u,receipt) and not exactStockClear(plate,stock,u,nil) then return end
    local name=nativeOnly.name(plate,stock)
    if name then return stock,name end
end
local function barOnlyWanted(plate,u,guid,region)
    local stock=nativeOnly.stock(plate,u,guid)
    if stock then return nativeOnly.each(plate,stock,function(part)return part==region end) end
end
-- A fallback native name lease uses ordinary font and color receipts only.
-- Never overwrite the font path or flags with a guessed value. Restoration
-- is conditional on the exact original attachment and our last applied tuple.
function nativeOnly.font(name)
    local known,fn=ordinaryField(name,"GetFont")
    if not known or type(fn)~="function" then return end
    local ok,path,size,flags=pcall(fn,name)
    if ok and plain(path) and plain(size) and plain(flags) and type(path)=="string"
        and path~="" and finite(size) and size>0 and type(flags)=="string" then return {path,size,flags} end
end
function nativeOnly.color(name)
    local known,fn=ordinaryField(name,"GetTextColor")
    if not known or type(fn)~="function" then return end
    local ok,r,g,b,a=pcall(fn,name)
    if ok and plain(r) and plain(g) and plain(b) and plain(a)
        and finite(r) and finite(g) and finite(b) and finite(a) then return {r,g,b,a} end
end
function nativeOnly.same(a,b)
    if not a or not b or #a~=#b then return false end
    for i=1,#a do
        if a[i]~=b[i] and not (finite(a[i]) and finite(b[i]) and math.abs(a[i]-b[i])<=.00001) then return false end
    end
    return true
end
function nativeOnly.write(name,key,tuple,reader)
    if not tuple then return false end
    local known,fn=ordinaryField(name,key)
    if not known or type(fn)~="function" then return false end
    local before=reader(name)
    if not before then return false end
    local ok,result=pcall(fn,name,unpack(tuple))
    local after=reader(name)
    if ok and plain(result) and result~=false and nativeOnly.same(after,tuple) then return true end
    -- A declined native setter might still have changed ordinary artwork.
    -- Restore the pre-call tuple only when the new tuple is readable.
    if after and not nativeOnly.same(before,after) then pcall(fn,name,unpack(before)) end
    return false
end
function nativeOnly.restore(stock,cleared)
    local row=nativeOnly.leases[stock]
    if not row then return end
    local name=row.name
    if nativeOnly.name(row.plate,stock)~=name or not combatKnown() then return end
    if not cleared and restoreIdentity(name,row)~=true then
        if restoreIdentity(name,row)==false then nativeOnly.leases[stock]=nil end
        return
    end
    if row.appliedFont and nativeOnly.same(nativeOnly.font(name),row.appliedFont) then
        if not nativeOnly.write(name,"SetFont",row.originalFont,nativeOnly.font) then return end
    end
    if row.appliedColor and nativeOnly.same(nativeOnly.color(name),row.appliedColor) then
        if not nativeOnly.write(name,"SetTextColor",row.originalColor,nativeOnly.color) then return end
    end
    nativeOnly.leases[stock]=nil
end
local function nativeStockArtwork(stock,region)
    if stock==region then return true end
    local parentOK,plate=ordinaryField(stock,"GetParent")
    local p=parentOK and safe(plate,stock)
    if p and nativeOnly.each(p,stock,function(part)return part==region end) then return true end
    local ok,parent=ordinaryField(region,"GetParent")
    if not ok or safe(parent,region)~=stock then return false end
    for _,k in ipairs(nativeStockNameFields)do
        local ok,piece=ordinaryField(stock,k)
        if ok and piece==region then return true end
    end
    return false
end
local function releaseClearedStock(stock,receipt)
    if stockClearHooks[stock]~=receipt then return end
    local ok,parent=ordinaryField(stock,"GetParent")
    local plate=ok and safe(parent,stock)
    if not exactStockClear(plate,stock,nil,receipt) then return end
    local f=pools[plate]
    local u=f and f.owner
    nativeOnly.restore(stock,true)
    local directLease
    nativeOnly.each(plate,stock,function(part)
        local lease=mask[part]
        if lease and lease.barOnly and lease.plate==plate then directLease=lease;return true end
    end)
    if not token(u) or visual[u]~=f or f.plate~=plate or type(f.guid)~="string" or f.guid=="" then
        if not directLease or not directLease.barOnly or directLease.plate~=plate then return end
        u=directLease.u
    end
    local owner=maskedByUnit[u]
    if not owner then return end
    local function release(region)
        if not region or not nativeStockArtwork(stock,region) then return end
        local s=mask[region]
        if not s or s.u~=u or s.plate~=plate or s.nativeStock~=stock
            or (not s.barOnly and (not f or s.guid~=f.guid))
            or not regionWritable(plate,region) then return end
        local a=safe(region.GetAlpha,region)
        if not finite(a) then return end
        if a==0 and finite(s.alpha) and s.alpha>0 then
            writeAlpha(region,s.alpha)
            if safe(region.GetAlpha,region)~=s.alpha then return end
        end
        mask[region]=nil;owner[region]=nil
    end
    release(stock)
    nativeOnly.each(plate,stock,function(part)release(part)end)
    for _,k in ipairs(nativeStockNameFields)do
        local ok,region=ordinaryField(stock,k)
        if ok and plain(region) and type(region)=="table" then release(region) end
    end
end
local function rememberNativeStock(plate,u,region,row)
    if not row or type(row.guid)~="string" or row.guid=="" then return end
    local ok,stock=ordinaryField(plate,"UnitFrame")
    if not ok or type(stock)~="table" or not nativeStockArtwork(stock,region) then return end
    local receipt=stockClearHooks[stock]
    -- The original, exact native method can be reinstalled by the pool.
    -- Only that positively identified replacement permits a new observer.
    if receipt and not exactStockClear(plate,stock,u,receipt)
        and exactStockClear(plate,stock,u,nil) then
        stockClearHooks[stock]=nil;receipt=nil
    end
    if not exactStockClear(plate,stock,u,receipt) then
        -- A previously rejected exact stock registration (including an
        -- installation that left an unrecognized wrapper) cannot authorize
        -- a new native mask. Preserve the existing ordinary binding
        -- fallback for stock/custom layouts not eligible for this observer.
        if stockClearAttempts[stock] then return false end
        local known,template=ordinaryField(plate,"unitFrameTemplate")
        if type(AT.NQTObserveStockClear)=="function" and known and template=="NamePlateUnitFrameTemplate" then return false end
        return
    end
    if not receipt then
        local provider=hooksecurefunc
        if not plain(provider) or type(provider)~="function" then return false end
        local attempt=nextHookAttempt(stockClearAttempts[stock],u,row.guid,provider)
        if not attempt then return false end
        stockClearAttempts[stock]=attempt
        receipt={}
        local function observer(self)
            if plain(self) and self==stock then releaseClearedStock(stock,receipt) end
        end
        local readable,method
        if type(AT.NQTObserveStockClear)=="function" then
            local known,original=ordinaryField(NamePlateUnitFrameMixin,"OnUnitCleared")
            if not known then return false end
            method=AT.NQTObserveStockClear(stock,original,"friendly",observer)
            if type(method)~="function" then return false end
        else
            local hooked,result=pcall(provider,stock,"OnUnitCleared",observer)
            readable,method=ordinaryField(stock,"OnUnitCleared")
            if not acceptsHook(hooked,result) or not readable or type(method)~="function" then return false end
        end
        receipt.method=method
        stockClearHooks[stock]=receipt;stockClearAttempts[stock]=nil
    end
    row.nativeStock=stock
    return true
end
local function primaryArt(plate,region)
    for _,k in ipairs(friendlyPrimaryFields)do
        local ok,part=ordinaryField(plate,k)
        if ok and part==region then return true end
    end
    return false
end
local ownAccessChecks={{"IsForbidden",false},{"CanBeAccessedInContext",true},{"CanChangeProtectedState",true}}
local function ownMutable(region)
    if not plain(region) or type(region)~="table" and type(region)~="userdata" then return false end
    for _,check in ipairs(ownAccessChecks)do
        local known,fn=ordinaryField(region,check[1])
        if not known or fn~=nil and (type(fn)~="function" or safe(fn,region)~=check[2]) then return false end
    end
    local known,fn=ordinaryField(region,"IsProtected")
    if not known then return false end
    if fn~=nil then
        local state=safe(fn,region)
        if state~=false and (state~=true or safe(InCombatLockdown)~=false) then return false end
    end
    return true
end
local function hideOwned(region)
    if not ownMutable(region) then return false end
    local known,fn=ordinaryField(region,"Hide")
    if not known or type(fn)~="function" then return false end
    local ok,result=pcall(fn,region)
    return ok and plain(result) and result~=false
end
local function markPrimaryRefusal(f,s)
    if s.primary and current[s.u]=="friend" then
        f.maskReady=false;f.nextMaskAudit=nil
        hideOwned(f) -- only our own detached overlay; native art stays untouched
    end
end
local function keepFriendlyMasked(self,alpha)
    local s=mask[self]
    if not s or applying==self or not plain(alpha) or not finite(alpha) or alpha<=0 then return end
    if s.nativeStock and type(AT.NQTNativeStockClearMethod)=="function" then
        local receipt=stockClearHooks[s.nativeStock]
        local known,original=ordinaryField(NamePlateUnitFrameMixin,"OnUnitCleared")
        if not receipt or not known or AT.NQTNativeStockClearMethod(s.nativeStock,original)~=receipt.method then
            unmask(self);return
        end
    end
    if s.barOnly then
        if barOnlyWanted(s.plate,s.u,s.guid,self) then
            s.alpha=alpha;writeAlpha(self,0)
        elseif plain(alpha) and finite(alpha) then unmask(self) end
        return
    end
    local f=visual[s.u]
    -- A stock alpha setter can run many times per frame. Use
    -- the exact overlay ownership already classified at events.
    if not f or f.owner~=s.u or f.plate~=s.plate or not available(s.plate)
        or safe(nameplate.GetNamePlateForUnit,s.u)~=s.plate
        or f.guid and safe(UnitGUID,s.u)~=f.guid then return end
    local known,parent=ordinaryField(f,"GetParent")
    if not known or parent~=nil and (type(parent)~="function" or safe(parent,f)~=UIParent)
        or safe(f.IsVisible,f)~=true then
        f.maskReady=false;f.nextMaskAudit=nil;hideOwned(f);return
    end
    if stockBindingState(s.plate,s.u)~=true then
        f.maskReady=false;f.nextMaskAudit=nil;hideOwned(f);return
    end
    if current[s.u]=="friend" and not (friendOn() and outdoor() and friendly(s.u)) then
        f.maskReady=false;f.nextMaskAudit=nil;hideOwned(f);enqueue(s.u,true,true);return
    end
    -- Immediate native repaint must not hide stock art when our detached
    -- replacement has lost a drawable texture, layout or class color.
    if f.layout and currentDrawable and not currentDrawable(f) then
        f.maskReady=false;f.nextMaskAudit=nil;hideOwned(f);enqueue(s.u,true,true);return
    end
    if not regionWritable(s.plate,self) then markPrimaryRefusal(f,s);return end
    s.alpha=alpha;writeAlpha(self,0)
    if s.primary and safe(self.GetAlpha,self)~=0 then markPrimaryRefusal(f,s) end
end
local function ensureFriendlyHook(region,u,guid,stock)
    local accepted=hooks[region]
    local readable,method=ordinaryField(region,"SetAlpha")
    if not readable or type(method)~="function" then return false end
    if accepted and accepted.accepted then
        if accepted.method==method and (not stock or type(AT.NQTStockAlphaMethod)~="function"
            or AT.NQTStockAlphaMethod(region,stock)==method) then return true end
        -- A recycled or repainted native frame can replace its setter and
        -- thereby discard the secure post-hook. Retire our old callback.
        hooks[region]=nil;accepted=nil
    end
    local provider=hooksecurefunc
    if not plain(provider) or type(provider)~="function" then return false end
    local shared=stock and type(AT.NQTObserveStockAlpha)=="function"
    -- The common exact observer owns its own bounded refusal window.
    -- A local stale attempt must not block a positive native callable reset.
    local attempt=shared and {} or nextHookAttempt(accepted,u,guid,provider)
    if not attempt then return false end
    hooks[region]=attempt
    local function observer(self,alpha)
        if hooks[region]==attempt and attempt.accepted then
            attempt.observed=true
            keepFriendlyMasked(self,alpha)
        end
    end
    local installed
    if stock and type(AT.NQTObserveStockAlpha)=="function" then
        installed=AT.NQTObserveStockAlpha(region,stock,"friendly",observer)
        if type(installed)=="function" then attempt.accepted=true;attempt.method=installed;return true end
    else
        local ok,result=pcall(provider,region,"SetAlpha",observer)
        local readable
        readable,installed=ordinaryField(region,"SetAlpha")
        if acceptsHook(ok,result) and readable and type(installed)=="function" then
            attempt.accepted=true;attempt.method=installed;return true
        end
    end
    return false
end
local function observerPaint(region)
    local witness=hooks[region]
    if not witness or not witness.accepted then return false end
    if not witness.observed then
        -- A successful call return is not the secure post-hook itself.
        -- A same-value native alpha write proves this exact local callback
        -- without making currently hidden artwork visible.
        writeAlpha(region,0)
        if not witness.observed then witness.accepted=false;return false end
    end
    return true
end
local function hideArt(region,plate,u,barGuid)
    if not plain(region) or type(region)~="table" or region==plate
        or not regionWritable(plate,region) or type(region.SetAlpha)~="function"
        or stockBindingState(plate,u)~=true then return end
    local deferred=released[region]
    if deferred then
        local identity=restoreIdentity(region,deferred)
        if identity==false then forgetReleased(region)
        elseif identity==true and deferred.u==u and deferred.plate==plate then
            local alpha=safe(region.GetAlpha,region)
            if finite(alpha) then
                forgetReleased(region)
                if alpha==0 then
                    local own=maskedByUnit[u]
                    if not own then own=setmetatable({},{__mode="k"});maskedByUnit[u]=own end
                    own[region]=true;mask[region]=deferred;deferred.region=nil
                end
            else return end
        else return end
    end
    local old=mask[region]
    if old and (old.u~=u or old.plate~=plate) then unmask(region);old=nil end
    local a=safe(region.GetAlpha,region)
    if not finite(a) then return end
    local row=old or {u=u,alpha=a,plate=plate,guid=barGuid or visual[u] and visual[u].guid}
    if barGuid then row.barOnly=true end
    if old and a==0 then
        local remembered=rememberNativeStock(plate,u,region,row)
        if remembered~=false and ensureFriendlyHook(region,u,row.guid,row.nativeStock) then observerPaint(region)
        elseif (remembered==false or row.nativeStock) and type(AT.NQTObserveStockClear)=="function" then unmask(region) end
        return
    end
    -- Do not suppress the native nameplate until the actual observer can
    -- maintain the alpha lease and, for exact stock, release it before
    -- native pooling. Existing discovery retries a refused owner.
    local remembered=rememberNativeStock(plate,u,region,row)
    if remembered==false then
        if old and type(AT.NQTObserveStockClear)=="function" then unmask(region) end
        return
    end
    if not ensureFriendlyHook(region,u,row.guid,row.nativeStock) then
        if old and row.nativeStock and type(AT.NQTObserveStockAlpha)=="function" then unmask(region) end
        return
    end
    if old then old.alpha=a
    else
        local own=maskedByUnit[u]
        if not own then own=setmetatable({},{__mode="k"});maskedByUnit[u]=own end
        own[region]=true
        mask[region]=row
    end
    mask[region].primary=primaryArt(plate,region)
    if a~=0 then writeAlpha(region,0) end
    observerPaint(region)
end
local function forgetPublicPaint(f)
    f.publicHealth,f.publicHealthBar,f.publicHealthStock,f.publicHealthEpoch=nil,nil,nil,nil
end
local function clear(u,retireBar)
    if retireBar then
        local plate=safe(nameplate.GetNamePlateForUnit,u)
        local ok,stock
        if plate then ok,stock=ordinaryField(plate,"UnitFrame") end
        -- A removal may already have lost the binding; the exact native
        -- pool-clear observer remains the authoritative restoration path.
        if ok and stock then nativeOnly.restore(stock) end
    end
    healthReturn[u]=nil
    current[u]=nil
    local f=visual[u]
    if f then
        if f.owner==u then
            forgetPublicPaint(f)
            f.layout,f.nextMaskAudit,f.maskReady=nil,nil,nil
            hideOwned(f);hideOwned(f.horde);f.owner,f.guid,f.classToken=nil,nil,nil
            if f.active then detach(active,f.active);f.active=nil end
        end
        visual[u]=nil
    end
    local owned=maskedByUnit[u]
    if owned then
        for region in pairs(owned) do
            local lease=mask[region]
            if retireBar or not lease or not lease.barOnly
                or not barOnlyWanted(lease.plate,u,lease.guid,region) then unmask(region) end
        end
        if not next(owned) then maskedByUnit[u]=nil end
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
local function ownWrite(region,method,...)
    if not ownMutable(region) then return false end
    local known,fn=ordinaryField(region,method)
    if not known or type(fn)~="function" then return false end
    local ok,result=pcall(fn,region,...)
    return ok and plain(result) and result~=false
end
local function ownRange(bar,lo,hi,verify)
    if not ownWrite(bar,"SetMinMaxValues",lo,hi) then return false end
    if not verify then return true end
    local known,get=ordinaryField(bar,"GetMinMaxValues")
    if not known then return false end
    if get==nil then return true end
    if type(get)~="function" then return false end
    local ok,a,b=pcall(get,bar)
    return ok and plain(a) and plain(b) and a==lo and b==hi
end
local function ownBarValue(bar,value,verify)
    if not ownWrite(bar,"SetValue",value) then return false end
    if not verify then return true end
    local known,get=ordinaryField(bar,"GetValue")
    if not known then return false end
    if get==nil then return true end
    if type(get)~="function" then return false end
    local seen=safe(get,bar)
    return finite(seen) and math.abs(seen-value)<.00001
end
local function paintHealth(bar,u,publicOnly,previousPublic,publicOwner)
    local hp,max=safe(UnitHealth,u),safe(UnitHealthMax,u)
    if finite(hp) and finite(max) and max>0 and (not publicOnly or hp>0) then
        local value=math.max(0,math.min(1,hp/max))
        if previousPublic~=value and publicOwner then publicOwner.publicHealth=nil end
        if previousPublic==nil and not ownRange(bar,0,1,true) then return false,nil,true end
        if previousPublic~=value and not ownBarValue(bar,value,true) then return false,nil,true end
        return true,value
    end
    if publicOwner then publicOwner.publicHealth=nil end
    if publicOnly or type(UnitHealthPercent)~="function" or not CurveConstants or not CurveConstants.ScaleTo100 then return false end
    -- Use WoW's display API unchanged, just like Pet Bar. Never inspect or
    -- do any Lua arithmetic on a restricted health value, nor read back
    -- an opaque bar. An actual native rejected sink still cannot be drawn.
    local success,v=pcall(UnitHealthPercent,u,false,CurveConstants.ScaleTo100)
    if not success then return false end
    local ordinary=plain(v)
    if ordinary and not finite(v) then return false end
    if not ownRange(bar,0,100,ordinary) or not ownBarValue(bar,v,ordinary) then return false,nil,true end
    return true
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
-- Native stock art is not ours to suppress until our independently
-- owned replacement has a positive drawable receipt. The real client
-- exposes these getters; older custom/mock objects with absent getters
-- keep the previous explicit setter-receipt compatibility path.
local function ownParent(region,parent)
    local known,fn=ordinaryField(region,"GetParent")
    return known and (fn==nil or type(fn)=="function" and safe(fn,region)==parent)
end
local function ownPointMatch(region,edge,relative,relEdge,x,y)
    local known,fn=ordinaryField(region,"GetPoint")
    if not known then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local countKnown,count=ordinaryField(region,"GetNumPoints")
    if not countKnown or count~=nil and (type(count)~="function" or safe(count,region)~=1) then return false end
    local ok,a,b,c,d,e=pcall(fn,region,1)
    return ok and plain(a) and plain(b) and plain(c) and plain(d) and plain(e)
        and a==edge and b==relative and c==relEdge and finite(d) and finite(e)
        and math.abs(d-x)<.01 and math.abs(e-y)<.01
end
local function ownPoint(region,edge,relative,relEdge,x,y)
    return ownWrite(region,"ClearAllPoints") and ownWrite(region,"SetPoint",edge,relative,relEdge,x,y)
        and ownPointMatch(region,edge,relative,relEdge,x,y)
end
local function ownSizeMatch(region,w,h)
    local known,fn=ordinaryField(region,"GetSize")
    if not known then return false end
    if fn==nil then return true end
    if type(fn)~="function" then return false end
    local ok,a,b=pcall(fn,region)
    return ok and plain(a) and plain(b) and finite(a) and finite(b) and math.abs(a-w)<.01 and math.abs(b-h)<.01
end
local function ownSize(region,w,h)
    return ownWrite(region,"SetSize",w,h) and ownSizeMatch(region,w,h)
end
local function ownFont(region,path,size,flags)
    if not ownMutable(region) then return false end
    local known,fn=ordinaryField(region,"SetFont")
    local readable,get=ordinaryField(region,"GetFont")
    if not known or not readable or type(fn)~="function" then return false end
    local ok,result=pcall(fn,region,path,size,flags)
    if not ok or not plain(result) or result==false then return false end
    if get==nil then return true end
    if type(get)~="function" or result~=true then return false end
    local read,p,h,f=pcall(get,region)
    return read and plain(p) and plain(h) and plain(f) and type(p)=="string"
        and p:lower():gsub("\\","/")==path:lower():gsub("\\","/")
        and finite(h) and math.abs(h-size)<.01 and (f or "")==flags
end
local function ownText(region,value)
    if not ownWrite(region,"SetText",value) then return false end
    local known,fn=ordinaryField(region,"GetText")
    return known and (fn==nil or type(fn)=="function" and safe(fn,region)==value)
end
local function ownShown(region,value)
    if not ownWrite(region,"SetShown",value) then return false end
    local known,fn=ordinaryField(region,"IsShown")
    return known and (fn==nil or type(fn)=="function" and safe(fn,region)==value)
end
local function ownVisible(region)
    local known,fn=ordinaryField(region,"IsVisible")
    if not known or fn~=nil and (type(fn)~="function" or safe(fn,region)~=true) then return false end
    local readable,get=ordinaryField(region,"GetEffectiveAlpha")
    if not readable then return false end
    if get==nil then readable,get=ordinaryField(region,"GetAlpha") end
    if not readable then return false end
    if get==nil then return true end
    local alpha=safe(get,region)
    return finite(alpha) and alpha>0 and alpha<=1
end
-- Keep one hidden draft for an inaccessible or refused owned child. A nil,
-- opaque or throwing native constructor never becomes a cached region.
local function newOwned(parent,method,...)
    if not ownMutable(parent) then return end
    local known,ctor=ordinaryField(parent,method)
    if not known or type(ctor)~="function" then return end
    local region=safe(ctor,parent,...)
    if ownMutable(region) and ownParent(region,parent) then return region end
end
local barTexturePath="Interface\\Buttons\\WHITE8X8"
local function fillMatches(f)
    local bar=f.bar
    local known,get=ordinaryField(bar,"GetStatusBarTexture")
    if not known then return false end
    if get==nil then return f.barTextureReady==true end -- older compatible adapters
    if type(get)~="function" then return false end
    local fill=safe(get,bar)
    if not ownMutable(fill) or not ownParent(fill,bar) then return false end
    local readable,texture=ordinaryField(fill,"GetTexture")
    if not readable then return false end
    if texture==nil then return f.barTextureCompat==true end
    if type(texture)~="function" then return false end
    local actual=safe(texture,fill)
    if type(actual)=="string" then return actual:lower():gsub("\\","/"):gsub("%.blp$","")==barTexturePath:lower():gsub("\\","/") end
    if finite(actual) and actual>0 then
        -- Resolve numeric assets through native public path evidence; never
        -- assume a numeric FileDataID is the intended white fill.
        local expected=safe(GetFileIDFromPath,barTexturePath)
        if not finite(expected) or expected<=0 then expected=safe(GetFileIDFromPath,barTexturePath..".blp") end
        return finite(expected) and expected>0 and actual==expected
    end
    return false
end
local function colorMatches(region,getter,r,g,b)
    local known,get=ordinaryField(region,getter)
    if not known then return false end
    if get==nil then return true end -- older adapter lacks native readback
    if type(get)~="function" then return false end
    local ok,rr,gg,bb,aa=pcall(get,region)
    return ok and plain(rr) and plain(gg) and plain(bb) and plain(aa)
        and finite(rr) and finite(gg) and finite(bb) and math.abs(rr-r)<.0001
        and math.abs(gg-g)<.0001 and math.abs(bb-b)<.0001
        and (aa==nil or finite(aa) and aa>0 and aa<=1)
end
local function ownColor(region,setter,getter,r,g,b)
    return ownWrite(region,setter,r,g,b) and colorMatches(region,getter,r,g,b)
end
local function attach(plate,wantedBars)
    local f=pools[plate]
    if not f then
        f=safe(CreateFrame,"Frame",nil,UIParent)
        if not ownMutable(f) or not ownParent(f,UIParent) then return end
        f.plate=plate;pools[plate]=f -- retain one uncached hidden root draft
    end
    if not ownParent(f,UIParent) then hideOwned(f);return end
    if not f.rootConfigured then
        if not (hideOwned(f) and ownWrite(f,"EnableMouse",false)
            and ownWrite(f,"SetFrameStrata","MEDIUM") and ownWrite(f,"SetFrameLevel",20)) then hideOwned(f);return end
        f.rootConfigured=true
    end
    if not f.rootPoint or not ownPointMatch(f,"BOTTOM",plate,"TOP",0,1) then
        f.rootPoint=ownPoint(f,"BOTTOM",plate,"TOP",0,1)
        if not f.rootPoint then hideOwned(f);return end
    end
    if not f.rootSize or not ownSizeMatch(f,1,1) then
        f.rootSize=ownSize(f,1,1)
        if not f.rootSize then hideOwned(f);return end
    end
    local bar=f.bar
    if not bar then
        bar=safe(CreateFrame,"StatusBar",nil,f)
        if not ownMutable(bar) or not ownParent(bar,f) then hideOwned(f);return end
        f.bar=bar
    end
    if not ownParent(bar,f) then hideOwned(f);return end
    if not f.barConfigured then
        if not ownWrite(bar,"EnableMouse",false) then hideOwned(f);return end
        f.barConfigured=true
    end
    if wantedBars and (not f.barPoint or not ownPointMatch(bar,"BOTTOM",f,"BOTTOM",0,0)) then
        f.barPoint=ownPoint(bar,"BOTTOM",f,"BOTTOM",0,0)
        if not f.barPoint then hideOwned(f);return end
    end
    if wantedBars and not fillMatches(f) then
        f.barTextureReady,f.barTextureCompat=false,false
        if not ownMutable(bar) then hideOwned(f);return end
        local known,set=ordinaryField(bar,"SetStatusBarTexture")
        if not known or type(set)~="function" then hideOwned(f);return end
        local ok,result=pcall(set,bar,barTexturePath)
        if not ok or not plain(result) or result==false then hideOwned(f);return end
        f.barTextureReady=true;f.barTextureCompat=result==true
        if not fillMatches(f) then f.barTextureReady,f.barTextureCompat=false,false;hideOwned(f);return end
    end
    if not f.backdrop then f.backdrop=newOwned(bar,"CreateTexture",nil,"BACKGROUND") end
    if not f.backdrop then hideOwned(f);return end
    if not f.backdropReady then
        if not (ownWrite(f.backdrop,"ClearAllPoints") and ownWrite(f.backdrop,"SetPoint","TOPLEFT",-1,1)
            and ownWrite(f.backdrop,"SetPoint","BOTTOMRIGHT",1,-1)
            and ownWrite(f.backdrop,"SetColorTexture",.025,.022,.02,1)) then hideOwned(f);return end
        f.backdropReady=true
    end
    if not f.name then f.name=newOwned(f,"CreateFontString",nil,"OVERLAY","GameFontNormal") end
    if not f.name then hideOwned(f);return end
    if not f.nameReady then
        if not ownWrite(f.name,"SetJustifyH","CENTER") then hideOwned(f);return end
        f.nameReady=true
    end
    if not f.horde then f.horde=newOwned(f,"CreateTexture",nil,"OVERLAY") end
    if not f.horde then hideOwned(f);return end
    if not f.badgeReady then
        if not (ownWrite(f.horde,"SetTexture","Interface\\TargetingFrame\\UI-PVP-Horde")
            and ownWrite(f.horde,"ClearAllPoints") and ownWrite(f.horde,"SetPoint","RIGHT",f.name,"LEFT",-3,0)
            and hideOwned(f.horde)) then hideOwned(f);return end
        f.badgeReady=true
    end
    if not ownParent(f.backdrop,bar) or not ownParent(f.name,f) or not ownParent(f.horde,f) then hideOwned(f);return end
    return f
end
currentDrawable=function(f)
    local l=f.layout
    if not l or not ownParent(f,UIParent) or not ownVisible(f)
        or not ownPointMatch(f,"BOTTOM",f.plate,"TOP",0,1) or not ownSizeMatch(f,1,1) then return false end
    if l.names then
        if not ownParent(f.name,f) or not ownVisible(f.name)
            or not colorMatches(f.name,"GetTextColor",l.r,l.g,l.b)
            or not ownPointMatch(f.name,"BOTTOM",l.bars and f.bar or f,l.bars and "TOP" or "BOTTOM",0,l.bars and 2 or 0) then return false end
    end
    if l.bars then
        if not ownParent(f.bar,f) or not ownVisible(f.bar)
            or not fillMatches(f) or not colorMatches(f.bar,"GetStatusBarColor",l.r,l.g,l.b)
            or not ownPointMatch(f.bar,"BOTTOM",f,"BOTTOM",0,0) or not ownSizeMatch(f.bar,l.w,l.h) then return false end
    end
    return true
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
local function maskAccepted(region,plate,u)
    local owned=mask[region]
    local witness=hooks[region]
    return owned and owned.u==u and owned.plate==plate and witness and witness.accepted and witness.observed
        and safe(region.GetAlpha,region)==0
end
local function primaryMaskAccepted(plate,u)
    for _,k in ipairs(friendlyPrimaryFields)do
        local ok,region=ordinaryField(plate,k)
        if not ok or region~=nil and not maskAccepted(region,plate,u) then return false end
    end
    return true
end
local function auditFriendlyMask(f,plate,u,force)
    local now=safe(GetTime)
    if force or not finite(now) or not f.nextMaskAudit or now>=f.nextMaskAudit then
        maskPlate(plate,u)
        f.maskReady=primaryMaskAccepted(plate,u)
        f.nextMaskAudit=finite(now) and now+2.5 or nil
    end
    return f.maskReady==true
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
    if style~="enemy" then hideOwned(f.horde);return end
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
-- An ordinary empty nameplate class/name is not a secret receipt. A
-- selected/hovered public alias can fill that cold value only when the
-- current GUID and exact native plate/UnitIsUnit relationship both agree.
-- Never borrow identity from a name, a restricted GUID/class, or a proxy
-- that could be the player, an attackable unit, or a different faction.
function nativeOnly.aliases(u,plate,guid,visit)
    if type(guid)~="string" or guid=="" or not available(plate)
        or not friendly(u) or otherFaction(u) or safe(UnitIsUnit,u,"player")~=false
        or safe(UnitCanAttack,"player",u)~=false
        or safe(nameplate.GetNamePlateForUnit,u)~=plate
        or safe(UnitGUID,u)~=guid or stockBindingState(plate,u)~=true then return end
    for _,alias in ipairs({"target","mouseover"}) do
        if eligiblePlayer(alias) and safe(UnitIsUnit,alias,"player")==false
            and safe(UnitIsFriend,"player",alias)==true
            and safe(UnitCanAttack,"player",alias)==false and not otherFaction(alias)
            and safe(UnitGUID,alias)==guid
            and (safe(UnitIsUnit,u,alias)==true or safe(nameplate.GetNamePlateForUnit,alias)==plate) then
            local proof=visit(alias)
            if proof~=nil then return proof,alias end
        end
    end
end
function nativeOnly.publicNameEmpty(u)
    local seen=false
    for _,method in ipairs({"UnitName","UnitFullName","GetUnitName"}) do
        local fn=_G[method]
        if plain(fn) and type(fn)=="function" then
            seen=true
            local ok,a,b
            if method=="GetUnitName" then ok,a,b=pcall(fn,u,false) else ok,a,b=pcall(fn,u) end
            if not ok or not plain(a) or not plain(b)
                or a~=nil and (type(a)~="string" or a:find("%S"))
                or b~=nil and (type(b)~="string" or b:find("%S")) then return false end
        end
    end
    return seen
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
local function updateOverlay(u,recovery,lostHealth,returnHealth)
    if not combatKnown() then clear(u);return end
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
    if not style or style=="friend" and not stockFriendlyWritable(plate) then clear(u);return end
    local guid=safe(UnitGUID,u)
    if returnHealth and guid~=returnHealth.guid then return end
    if recovery and guid~=recovery.guid then forgetRetry(u);return end
    if current[u] and (current[u]~=style or visual[u].guid and visual[u].guid~=guid) then clear(u) end
    local previous=pools[plate]
    if previous and previous.owner and previous.owner~=u then clear(previous.owner) end
    local klass,empty=readClass(source)
    if style=="friend" and source==u and empty then
        local found=nativeOnly.aliases(u,plate,guid,function(candidate)
            local token=readClass(candidate)
            if type(token)=="string" and token~="" then return token end
        end)
        if found then klass,empty=found,false end
    end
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
    if style=="friend" and source==u and d.friendlyNames==true and not hideName
        and (type(n)~="string" or not n:find("%S")) and nativeOnly.publicNameEmpty(u) then
        n=nativeOnly.aliases(u,plate,guid,function(candidate)
            local name=nameText(candidate)
            if type(name)=="string" and name:find("%S") then return name end
        end) or n
    end
    local names=type(n)=="string" and n:find("%S")~=nil
    if not names and not wantedBars and not hideName then clear(u);return end
    local f=attach(plate,wantedBars)
    if not f then clear(u);return end
    -- Preserve the previous ordinary gauge only for the same exact stock
    -- owner and paint epoch; restricted or changed bindings stay fresh.
    local stock=publicPaintStock(plate)
    local same=f.owner==u and type(guid)=="string" and guid~="" and f.guid==guid
        and f.publicHealthEpoch==publicPaintEpoch and stock and f.publicHealthStock==stock
        and f.publicHealthBar==f.bar and not returnHealth and f.healthVisible
    local priorPublic=same and f.publicHealth or nil
    if not same then forgetPublicPaint(f) end
    local bars,public,paintRefused
    if wantedBars then bars,public,paintRefused=paintHealth(f.bar,u,returnHealth~=nil,priorPublic,f)
    else forgetPublicPaint(f) end
    if paintRefused then clear(u);return end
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
    local l=fresh and {} or f.layout
    local font=STANDARD_TEXT_FONT or "Fonts\\ARIALN.TTF"
    local size=fontSize(d.friendlyNameSize,style=="enemy")
    local colorChanged=l.r~=c.r or l.g~=c.g or l.b~=c.b
    if names then
        if not l.names or l.font~=font or l.size~=size then
            if not ownFont(f.name,font,size,"OUTLINE") then clear(u);return end
        end
        if not l.names or l.text~=n then
            if not ownText(f.name,n) then clear(u);return end
        end
        if not l.names or colorChanged or not colorMatches(f.name,"GetTextColor",c.r,c.g,c.b) then
            if not ownColor(f.name,"SetTextColor","GetTextColor",c.r,c.g,c.b) then clear(u);return end
        end
        if not l.names or l.bars~=(bars==true) then
            if not ownPoint(f.name,"BOTTOM",bars and f.bar or f,bars and "TOP" or "BOTTOM",0,bars and 2 or 0) then
                clear(u);return
            end
        end
    end
    local w,h=dimension(d.friendlyBarWidth,32,160,64),dimension(d.friendlyBarHeight,4,26,9)
    if bars then
        if not l.bars or l.w~=w or l.h~=h then
            if not ownSize(f.bar,w,h) then clear(u);return end
        end
        if not l.bars or colorChanged or not colorMatches(f.bar,"GetStatusBarColor",c.r,c.g,c.b) then
            if not ownColor(f.bar,"SetStatusBarColor","GetStatusBarColor",c.r,c.g,c.b) then clear(u);return end
        end
        if not fillMatches(f) then clear(u);return end
    end
    if style=="enemy" or fresh then syncEnemyBadge(f,style,source,u) end
    if fresh or l.names~=names then
        if not ownShown(f.name,names) then clear(u);return end
    end
    if fresh or l.bars~=(bars==true) then
        if not ownShown(f.bar,bars==true) then clear(u);return end
    end
    if fresh or safe(f.IsVisible,f)~=true then
        if not ownWrite(f,"Show") then clear(u);return end
    end
    if not ownVisible(f) or names and not ownVisible(f.name) or bars and not ownVisible(f.bar) then
        clear(u);return
    end
    -- All intended own art now has a positive drawable receipt. A native
    -- primary refusing its alpha mask still retires our own replacement
    -- in this same call, preserving the previous exact restoration path.
    if returnHealth then
        hideArt(returnHealth.stock,plate,u)
        if not maskAccepted(returnHealth.stock,plate,u) then clear(u);return end
        f.maskReady=true
    elseif style=="friend" and not auditFriendlyMask(f,plate,u,fresh) then
        clear(u);return
    end
    if not f.active then f.active={u=u};append(active,f.active);scheduleMaintenance() end
    f.healthVisible=bars==true
    l.names,l.bars,l.font,l.size,l.text=names,bars==true,font,size,n
    l.r,l.g,l.b,l.w,l.h=c.r,c.g,c.b,w,h;f.layout=l
    if bars then rememberPublicPaint(f,u,plate,guid,public) end
    if style=="enemy" then maskEnemyName(plate,u) end
    return style
end
local function protectedFriendlyLevelWanted(u,plate,guid)
    local d=AT.db
    return d and d.enabled~=false and d.friendlyNames==true and d.friendlyBars~=true
        and d.friendlyNameSize~=0 and outdoor() and friendly(u) and not otherFaction(u)
        and safe(UnitIsUnit,u,"player")==false and safe(UnitCanAttack,"player",u)==false
        and type(guid)=="string" and guid:match("^Player%-")~=nil
        and safe(UnitGUID,u)==guid and safe(nameplate.GetNamePlateForUnit,u,false)==plate
end
local function syncBarOnly(u,maintenance)
    local activeVisual=visual[u]
    local now=safe(GetTime)
    if maintenance and activeVisual and finite(now) and activeVisual.nextNativeOnlyAudit
        and now<activeVisual.nextNativeOnlyAudit then return end
    if activeVisual then activeVisual.nextNativeOnlyAudit=finite(now) and now+2.5 or nil end
    local plate=safe(nameplate.GetNamePlateForUnit,u)
    local guid=safe(UnitGUID,u)
    local stock,name=nativeOnly.stock(plate,u,guid)
    if stock then
        if type(AT.NQTRetireProtectedLevelBadge)=="function" then AT.NQTRetireProtectedLevelBadge(plate,"friendly") end
    elseif type(AT.NQTMaskProtectedLevelBadge)=="function" and protectedFriendlyLevelWanted(u,plate,guid) then
        AT.NQTMaskProtectedLevelBadge("friendly",plate,u,guid,protectedFriendlyLevelWanted)
    end
    local owned=maskedByUnit[u]
    if owned then
        for region in pairs(owned) do
            local lease=mask[region]
            if lease and lease.barOnly and (not stock or lease.guid~=guid
                or not barOnlyWanted(plate,u,guid,region)) then unmask(region) end
        end
    end
    if not stock then
        local ok,old
        if plate then ok,old=ordinaryField(plate,"UnitFrame") end
        if ok and old then nativeOnly.restore(old) end
        return
    end
    nativeOnly.each(plate,stock,function(part,levelLeaf)
        if levelLeaf and not mask[part] then
            local ok,ignore=ordinaryField(part,"IsIgnoringParentAlpha")
            local read,effective=ordinaryField(part,"GetEffectiveAlpha")
            local alpha=read and safe(effective,part)
            -- Only separately visible level artwork needs an additional
            -- exact lease; parent-following leaves cost no new observer.
            if not (ok and safe(ignore,part)==true) and not (finite(alpha) and alpha>0 and alpha<=1) then return end
        end
        hideArt(part,plate,u,guid)
        local lease,witness=mask[part],hooks[part]
        if lease and lease.barOnly and (not witness or not witness.accepted or not witness.observed
            or safe(part.GetAlpha,part)~=0) then unmask(part) end
    end)
    local f=visual[u]
    if current[u]=="friend" and f and f.plate==plate and f.guid==guid
        and f.layout and f.layout.names and currentDrawable(f) then
        nativeOnly.restore(stock)
        -- Parent alpha isn't sufficient for independently drawn native labels.
        -- Preserve existing name if no proved drawable replacement.
        hideArt(name,plate,u)
        return
    end
    -- Only a proved stock pool clear can authorize native font/color styling.
    -- If class is unavailable, preserve native color rather than guessing.
    local proof={guid=guid}
    if rememberNativeStock(plate,u,name,proof)~=true then return end
    local row=nativeOnly.leases[stock]
    if row and (row.u~=u or row.guid~=guid or row.name~=name) then
        -- An unresolved retired native owner cannot transfer its styling.
        nativeOnly.restore(stock)
        if nativeOnly.leases[stock] then return end
        row=nil
    end
    row=row or {u=u,guid=guid,plate=plate,name=name}
    local font=nativeOnly.font(name)
    if font then
        if not nativeOnly.same(font,row.appliedFont) then row.originalFont=font;row.appliedFont=nil end
        local desired={font[1],fontSize(AT.db.friendlyNameSize,false),font[3]}
        if not nativeOnly.same(font,desired) and nativeOnly.write(name,"SetFont",desired,nativeOnly.font) then
            row.appliedFont=desired
        end
    end
    local klass,empty=readClass(u)
    if empty then
        klass=nativeOnly.aliases(u,plate,guid,function(alias)
            local token=readClass(alias)
            if type(token)=="string" and token~="" then return token end
        end)
    end
    local color=type(klass)=="string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[klass]
    local original=nativeOnly.color(name)
    if original and type(color)=="table" and finite(color.r) and finite(color.g) and finite(color.b) then
        if not nativeOnly.same(original,row.appliedColor) then row.originalColor=original;row.appliedColor=nil end
        local desired={color.r,color.g,color.b,original[4]}
        if not nativeOnly.same(original,desired) and nativeOnly.write(name,"SetTextColor",desired,nativeOnly.color) then row.appliedColor=desired end
    end
    if row.appliedFont or row.appliedColor then nativeOnly.leases[stock]=row end
end
local function update(u,recovery,lostHealth,returnHealth)
    local style,lost=updateOverlay(u,recovery,lostHealth,returnHealth)
    -- A requested names-only health lease is independent of class/name
    -- overlay construction, and of parent-alpha inheritance.
    syncBarOnly(u)
    return style,lost
end
local function updateHealth(u)
    local f=visual[u]
    if current[u]~="friend" or not f then return end
    local p=safe(nameplate.GetNamePlateForUnit,u)
    if not available(p) or p~=f.plate or f.guid and safe(UnitGUID,u)~=f.guid
        or stockBindingState(p,u)~=true then
        clear(u)
        if available(p) then enqueue(u,true,true) end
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
    local ok,public,paintRefused
    if AT.db.friendlyBars==true then
        ok,public,paintRefused=paintHealth(bar,u,false,previous,f)
    elseif f.publicHealth~=nil then forgetPublicPaint(f) end
    if paintRefused then clear(u);enqueue(u,true,true);return end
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
    local _,stock,native=stockBindingState(p,nil)
    if stock then
        if token(native) then return exactToken(p,native,peek),true end
        return nil,true
    end
    local getter=safe(function()return p.GetUnit end)
    native=safe(getter,p)
    local u=exactToken(p,native,peek) or exactToken(p,safe(function()return p.unitToken end),peek)
        or exactToken(p,safe(function()return p.namePlateUnitToken end),peek)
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
    if ticketExpired(discoveryPending) then discoveryPending=nil end
    if not discoveryEnabled or discoveryPending or not (C_Timer and type(C_Timer.After)=="function") then return end
    local now=safe(GetTime)
    local ticket,arming={started=finite(now) and now or nil,deadline=finite(now) and now+3.5 or nil},true
    discoveryPending=ticket
    local ok,result=pcall(C_Timer.After,2.5,function()
        if discoveryPending~=ticket then return end
        discoveryPending=nil
        if arming or not discoveryEnabled or not friendOn() or not outdoor() then return end
        if not census then beginCensus(true);work() end
        -- Discovery and maintenance use separate native receipts: one
        -- surviving callback can rearm the other if delivery was lost.
        scheduleMaintenance()
        scheduleDiscovery()
    end)
    arming=false
    if discoveryPending==ticket and (not ok or not plain(result) or result==false) then discoveryPending=nil end
end

function AT.RefreshFriendlyDisplay()
    if type(AT.NQTRefreshProtectedLevelBadges)=="function" then AT.NQTRefreshProtectedLevelBadges("friendly") end
    if eventFrame and attachStockWitness then attachStockWitness() end
    if not eventFrame then return end
    retryReleased(true)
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
    for region,lease in pairs(mask) do
        if lease.barOnly and not barOnlyWanted(lease.plate,lease.u,lease.guid,region) then unmask(region) end
    end
    for stock,row in pairs(nativeOnly.leases) do
        if nativeOnly.stock(row.plate,row.u,row.guid)~=stock then nativeOnly.restore(stock) end
    end
    local pending=hasNativeLease()
    setEvent("PLAYER_ENTERING_WORLD",any)
    setEvent("PLAYER_REGEN_ENABLED",any or pending or restoreWork.first~=nil or next(nativeOnly.leases)~=nil)
    setEvent("CVAR_UPDATE",outside and any or pending or any and next(cvarCold)~=nil)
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
        if restoreWork.first or next(nativeOnly.leases) then setEvent("PLAYER_REGEN_ENABLED",true) end
        scheduleMaintenance()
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
    scheduleMaintenance()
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
            local u,stock=plateToken(p)
            if u then censusOwner(c,p,u)
            elseif not stock and modifiable(p) and not c.seen[p] then c.seen[p]=true;c.unknown=c.unknown+1 end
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
    retryReleased()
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
        if not combatKnown() then
            clear(u)
        elseif not f or not available(p) or p~=f.plate then
            clear(u)
            if p and modifiable(p) then enqueue(u,true,true) end
        else
            local style,source=mode(u,p)
            local guid=f.guid and safe(UnitGUID,u)
            if style=="friend" and not stockFriendlyWritable(p) then
                clear(u);enqueue(u,true,true)
            elseif style~=current[u] or f.guid and guid~=f.guid then
                local waitingGuid=not style and current[u]=="friend" and type(guid)=="string"
                    and guid~="" and guid==f.guid and guid
                clear(u)
                if style then enqueue(u,true)
                elseif waitingGuid then rememberWaiting(u,waitingGuid) end
            elseif not currentDrawable(f) then
                clear(u);enqueue(u,true,true)
            elseif style=="enemy" then syncEnemyBadge(f,style,source,u);maskEnemyName(p,u)
            elseif not auditFriendlyMask(f,p,u,false) then clear(u);enqueue(u,true,true) end
        end
        syncBarOnly(u,true)
        if node==stop then break end
    end
    scheduleDiscovery()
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
    scheduleMaintenance()
    scheduleDiscovery()
    work()
end
local function wakePlate(u,p)
    if not token(u) or not p or not modifiable(p) then return end
    if not (friendOn() and outdoor() or enemyOn() and enemyArea()) then return end
    if stockBindingState(p,u)~=true then clear(u);enqueue(u,true,true);return end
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
attachStockWitness=function(reset)
    local f,provider=NamePlateDriverFrame,hooksecurefunc
    if not plain(f) or type(f)~="table" or not plain(provider) or type(provider)~="function"
        or type(f.OnNamePlateAdded)~="function" then return end
    if not stockWitness or stockWitness.driver~=f or stockWitness.provider~=provider then
        stockWitness={driver=f,provider=provider,attempts=0};stockHooked=false
    elseif stockWitness.accepted then return
    elseif reset then stockWitness.attempts=0 end
    local witness=stockWitness
    if witness.attempts>=4 then return end
    witness.attempts=witness.attempts+1
    local arm={}
    local ok,result=pcall(provider,f,"OnNamePlateAdded",function(_,u)
        if stockWitness~=witness or witness.arm~=arm or not witness.accepted or NamePlateDriverFrame~=f or not token(u) then return end
        learnTokenBound(u);newHealthBinding(u)
        if not friendOn() and not enemyOn() and not active.first and not pumpOn and not timerPending then return end
        wakePlate(u,safe(nameplate.GetNamePlateForUnit,u))
    end)
    if acceptsHook(ok,result) then witness.arm=arm;witness.accepted=true;stockHooked=true end
end
function nativeOnly.diagnostic(p,u,f)
    -- Distinguish the exposed native artwork from known attached
    -- alternate fields. This is a read-only observation, not proof
    -- of the renderer that produced a screenshot. No unit names,
    -- GUIDs, aura data, addon mutations, or hidden frame traversal.
    local function yes(v) return v==true and "yes" or v==false and "no" or "?" end
    local function part(owner,key)
        if not plain(owner) or type(owner)~="table" then return end
        local ok,value=ordinaryField(owner,key)
        if ok and type(value)=="table" and modifiable(value) then return value end
    end
    local function alpha(obj)
        if not obj then return "-" end
        local a=safe(obj.GetAlpha,obj)
        local effective=safe(obj.GetEffectiveAlpha,obj)
        return (finite(a) and ("%.2f"):format(a) or "?").."/"..
            (finite(effective) and ("%.2f"):format(effective) or "?")
    end
    local d=AT.db or {}
    print(("NQT Display: Names %s, Bars %s, size %s; native friendly plates %s, player name-only %s."):format(
        yes(d.friendlyNames==true),yes(d.friendlyBars==true),
        finite(d.friendlyNameSize) and tostring(d.friendlyNameSize) or "?",
        setting(key) or "?",setting("nameplateShowOnlyNameForFriendlyPlayerUnits") or "?"))
    if modifiable(p) then
        local stock=part(p,"UnitFrame")
        local group=part(stock,"HealthBarsContainer")
        local alt=part(p,"unitFramePlater")
        local alt2=part(p,"unitFrame")
        local nativeName=part(stock,"name")
        local guid=u and safe(UnitGUID,u)
        local exact=u and stock and nativeOnly.stock(p,u,guid)==stock
        local count,masked,sizeReady,colorReady,nameVisible=0,0,false,false,false
        if exact and nativeName then
            nativeOnly.each(p,stock,function(child)
                count=count+1
                local lease,witness=mask[child],hooks[child]
                if lease and lease.barOnly and lease.u==u and lease.guid==guid and lease.plate==p
                    and witness and witness.accepted and witness.observed and safe(child.GetAlpha,child)==0 then
                    masked=masked+1
                end
            end)
            local font=nativeOnly.font(nativeName)
            sizeReady=font~=nil and font[2]==fontSize(d.friendlyNameSize,false)
            local klass,empty=readClass(u)
            if empty then
                klass=nativeOnly.aliases(u,p,guid,function(alias)
                    local token=readClass(alias)
                    if type(token)=="string" and token~="" then return token end
                end)
            end
            local c=type(klass)=="string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[klass]
            local actual=nativeOnly.color(nativeName)
            colorReady=type(c)=="table" and actual~=nil and finite(c.r) and finite(c.g) and finite(c.b)
                and nativeOnly.same(actual,{c.r,c.g,c.b,actual[4]}) or false
            local effective=safe(nativeName.GetEffectiveAlpha,nativeName)
            nameVisible=safe(nativeName.IsVisible,nativeName)==true and finite(effective) and effective>0
        end
        local fallbackStyled=exact and count==6 and masked==count and sizeReady and colorReady and nameVisible or false
        print(("NQT Native fallback styled %s; exact child receipts %d/6; name size %s, class color %s, name visible %s."):format(
            yes(fallbackStyled),masked,yes(sizeReady),yes(colorReady),yes(nameVisible)))
        print(("NQT Renderer alpha/local-effective: own %s, exact names-only stock eligibility %s; stock %s, name %s, health %s, aura %s, level %s; attached alternate fields Plater-shaped %s/%s, generic %s/%s, direct health %s."):format(
            alpha(f),yes(exact),alpha(stock),alpha(nativeName),alpha(part(group,"healthBar")),
            alpha(part(stock,"AurasFrame")),alpha(part(stock,"PlayerLevelDiffFrame")),
            alpha(alt),alpha(part(alt,"healthBar")),alpha(alt2),alpha(part(alt2,"healthBar")),
            alpha(part(p,"healthBar") or part(p,"HealthBar"))))
    else print("NQT Renderer: no accessible selected nameplate.") end
end
function AT.InitFriendlyDisplay()
    if eventFrame or not nameplate or not CreateFrame then return end
    eventFrame=CreateFrame("Frame")
    attachStockWitness()
    eventFrame:SetScript("OnEvent",function(_,e,u)
        if e=="CVAR_UPDATE" then
            if writing or not plain(u) or type(u)~="string" then return end
            local inside=safe(IsInInstance)
            if inside~=true and inside~=false then return end
            local any=friendOn() or enemyOn()
            local name=u:lower()
            local d=AT.db
            if name==friendlyPlayerKey:lower() and inside==false and any then
                -- Existing explicit player-allocation preference observer.
                syncOutdoorPlayerPlates(true,true)
            elseif safe(InCombatLockdown)==false then
                if name==key:lower() and (cvarCold[key] and any or d and d.friendlyDisplayLease and not (inside==false and friendOn())) then
                    syncVisibility(inside==false and friendOn())
                elseif name==rangeKey:lower() and (cvarCold[rangeKey] and any or d and d.friendlyRangeLease and not any) then
                    syncRange(inside==false and (friendOn() or enemyOn() and enemyArea()))
                elseif name==enemyNameKey:lower() and (cvarCold[enemyNameKey] and any or d and d.enemyNativeNameLease and not enemyOn()) then
                    syncEnemyNames()
                else
                    for _,cvar in ipairs(dungeonPlayerCVars) do
                        local outdoorNamesOnly=inside==false and friendOn() and d.friendlyNames==true
                            and d.friendlyNameSize~=0 and d.friendlyBars~=true and cvar~=friendlyPlayerKey
                        if name==cvar:lower() and (cvarCold[cvar] and any or outdoorNamesOnly
                            or d and d.friendlyDungeonLease and d.friendlyDungeonLease[cvar]) then
                            syncDungeonNative(cvar);break
                        end
                    end
                end
                if name==friendlyPlayerKey:lower() and d and d.enemyNeutralPlateLease and not any then
                    syncOutdoorPlayerPlates(false,false)
                end
            end
            local pending=hasNativeLease()
            setEvent("CVAR_UPDATE",inside==false and any or pending or any and next(cvarCold)~=nil)
            setEvent("PLAYER_REGEN_ENABLED",any or pending or restoreWork.first~=nil or next(nativeOnly.leases)~=nil)
            return
        end
        if e=="GROUP_ROSTER_UPDATE" then
            -- Recheck disposition and rediscover newly eligible tokens; don't
            -- invalidate health gauges or lay out every unchanged player.
            if friendOn() and outdoor() then rosterPending=true;work() end
            return
        end
        if e=="PLAYER_ENTERING_WORLD" or e=="PLAYER_REGEN_ENABLED" then
            hookGeneration=hookGeneration+1
            if e=="PLAYER_ENTERING_WORLD" then
                census,rosterPending=nil,nil;observedTokenLimit=60;discoveryProbe=1
                -- A real world-entry boundary may rebuild the native profile.
                -- Allow one new scoped lease, not continuous CVar enforcement.
                nativePlayerStyleScope=nil
                attachStockWitness(true)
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
            forgetRetry(u);forgetWaiting(u);discard(u);clear(u,true);work();return
        end
        if e=="NAME_PLATE_UNIT_ADDED" then
            newHealthBinding(u)
            forgetRetry(u);forgetWaiting(u);discard(u);clear(u,true)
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
            nativeOnly.diagnostic(p,u,f)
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

