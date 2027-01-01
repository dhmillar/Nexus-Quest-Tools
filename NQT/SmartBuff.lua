local _,AT=...
local catalog={
    mark={mode="unit",r={1126,5232,6756,5234,8907,9884,9885},alias={21849,21850}},
    thorns={mode="unit",r={467,782,1075,8914,9756,9910}},
    intellect={mode="unit",r={1459,1460,1461,10156,10157},alias={23028}},
    fortitude={mode="unit",r={1243,1244,1245,2791,10937,10938},alias={21562,21564}},
    spirit={mode="unit",r={14752,14818,14819,27841},alias={27681}},
    might={mode="unit",r={19740,19834,19835,19836,19837,19838,25291},alias={25782,25916}},
    wisdom={mode="unit",r={19742,19850,19852,19853,19854,25290},alias={25894,25918}},
    kings={mode="unit",r={20217},alias={25898}},
    light={mode="unit",r={19977,19978,19979},alias={25890}},
    sanctuary={mode="unit",r={20911,20912,20913,20914},alias={25899}},
    shout={mode="group",r={6673,5242,6192,11549,11550,11551,25289}},
    earth={mode="group",r={8075,8160,8161,10442,25361},totem=2},
    shield={mode="self",r={324,325,905,945,8134,10431,10432},alias={24398,33736,974}},
    hawk={mode="self",r={13165,14318,14319,14320,14321,14322,25296},alias={13163,5118,13159,13161,20043,20190,13164}},
    beast={mode="self",r={13161},alias={13165,14318,14319,14320,14321,14322,25296,13163,5118,13159,20043,20190,13164}},
    monkey={mode="self",r={13163}},
    cheetah={mode="self",r={5118}},
    pack={mode="self",r={13159}},
    trueshot={mode="group",r={19506,20905,20906}},
    demon={mode="self",r={687,696,706,1086,11733,11734,11735},alias={28176}},
    mageArmor={mode="self",r={6117,22782,22783},alias={168,7300,7301,7302,7320,10219,10220}},
    innerFire={mode="self",r={588,7128,602,1006,10951,10952}},
}
local plans={
    DRUID={"mark","thorns"}, MAGE={"intellect","mageArmor"}, PRIEST={"fortitude","spirit","innerFire"},
    WARRIOR={"shout"}, SHAMAN={"shield","earth"}, HUNTER={"hawk","trueshot"},
    WARLOCK={"demon"}, PALADIN={}, ROGUE={},
}
local classes={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
local defaults={WARRIOR="might",PALADIN="kings",HUNTER="might",ROGUE="might",PRIEST="wisdom",
    SHAMAN="kings",MAGE="wisdom",WARLOCK="wisdom",DRUID="kings"}
local choices={"kings","might","wisdom","light","sanctuary","skip"}
local choiceLabels={kings="Blessing of Kings",might="Blessing of Might",wisdom="Blessing of Wisdom",
    light="Blessing of Light",sanctuary="Blessing of Sanctuary",skip="Skip"}
local overlay,preview,watcher,queued,nextAction,syncedBody,clicker,clickerDraft
local createOverlay,overlayDraft,watcherHandler,watcherRestore
local poison={}
local publication={}
local helpfulPolicy={}
local refreshBuffOnly
local function ordinary(v)
    return not issecretvalue or not issecretvalue(v)
end
-- Keep false distinct from an unavailable or restricted result.
local function safe(v) if ordinary(v) then return v end end
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c,d,e,f=pcall(fn,...)
    if ok then return safe(a),safe(b),safe(c),safe(d),safe(e),safe(f) end
end
-- Blizzard 71619 secret predicates must be checked before reading an aura.
-- A pcall around a forbidden aura read does not prevent LUA_WARNING/taint.
local function auraAllowed(predicate,...)
    local secrets=C_Secrets
    if not secrets then
        local version,build=call(GetBuildInfo)
        local n=type(build)=="string" or type(build)=="number"
        n=n and tonumber(build)
        -- Missing/opaque/current build identity is not proof that ordinary
        -- aura reads are safe. Only an identified older Forever client
        -- can use the pre-secret fallback when C_Secrets is absent.
        return version=="1.60.1" and type(n)=="number" and n>0 and n%1==0 and n<71542
    end
    if call(secrets.HasSecretRestrictions)==false and call(InCombatLockdown)==false then return true end
    if call(secrets.ShouldAurasBeSecret)~=false then return false end
    return call(secrets[predicate],...)==false
end
local function shortClass() local _,class=call(UnitClass,"player");return class end
function AT.IsSmartBuffPaladin() return shortClass()=="PALADIN" end
function AT.IsSmartBuffWarlock() return shortClass()=="WARLOCK" end

-- WoW Forever stones are temporary weapon enhancements, not Classic off-hands.
-- IDs from the Forever spell and item effects, all ranks.
-- https://www.wowhead.com/forever/spell=17949/firestone
-- https://www.wowhead.com/forever/spell=1237159/spellstone
local stones={
    firestone={label="Firestone",icon=134085,create={6366,17951,17952,17953},
        items={1254,13699,13700,13701},enchants={[1803]=true,[1823]=true,[1824]=true,[1825]=true}},
    spellstone={label="Spellstone",icon=134131,create={2362,17727,17728},
        items={5522,13602,13603},enchants={[8059]=true,[8060]=true,[8061]=true}},
}
function AT.GetSmartBuffWarlockStone()
    local key=AT.db and AT.db.smartBuffWarlockStone
    return type(key)=="string" and stones[key] and key or "off"
end
function AT.SetSmartBuffWarlockStone(key)
    if not AT.db or type(key)~="string" or key~="off" and not stones[key] then return false end
    AT.db.smartBuffWarlockStone=key
    if AT.RefreshSmartBuff then AT.RefreshSmartBuff() end
    return true
end
local function spellName(id)
    return call(C_Spell and C_Spell.GetSpellName,id) or call(GetSpellInfo,id)
end
local function known(id)
    return call(IsPlayerSpell,id)==true or call(IsSpellKnown,id)==true
        or call(C_SpellBook and C_SpellBook.IsSpellKnown,id,Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player)==true
end
local function spellFor(key)
    local def=catalog[key]
    if not def then return end
    local ids,names={},{}
    for _,list in ipairs({def.r,def.alias or {}}) do
        for _,id in ipairs(list) do
            ids[id]=true
            local name=spellName(id)
            if type(name)=="string" then names[name]=true end
        end
    end
    for i=#def.r,1,-1 do
        local id=def.r[i]
        local name=spellName(id)
        if known(id) and call(C_Spell and C_Spell.IsSpellPassive or IsPassiveSpell,id)~=true
            and type(name)=="string" and #name<=160 and not name:find("[%c%[%];/]") then
            local icon=call(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,id)
            return {id=id,name=name,icon=icon,mode=def.mode,totem=def.totem,ids=ids,names=names}
        end
    end
end
function AT.GetSmartBuffHunterAspect()
    return AT.db and safe(AT.db.smartBuffHunterAspect)=="beast" and "beast" or "hawk"
end
function AT.SetSmartBuffHunterAspect(key)
    if not AT.db or not ordinary(key) or key~="hawk" and key~="beast" then return false end
    if AT.db.smartBuffHunterAspect~=key then
        AT.db.smartBuffHunterAspect=key
        if shortClass()=="HUNTER" and AT.RefreshSmartBuff then AT.RefreshSmartBuff() end
    end
    return true
end
local function primaryHunterAspect()
    local key=AT.GetSmartBuffHunterAspect()
    local spell=spellFor(key)
    if key=="beast" and not spell then return spellFor("hawk"),"hawk" end
    return spell,key
end
local function ownRealm()
    return call(GetNormalizedRealmName) or call(GetRealmName)
end
local function nameKey(name,realm)
    if type(name)~="string" then return end
    name=name:match("^%s*(.-)%s*$")
    if #name==0 or #name>96 or name:find("[%c%[%];/|]") then return end
    local lower=strlower or string.lower
    local function realmKey(s)
        return type(s)=="string" and lower(s:gsub("[%s%-]","")) or ""
    end
    local localRealm=ownRealm()
    -- Forever characters are identified by their complete two-part name.
    -- A hyphen can be the name separator, not necessarily a realm suffix.
    local bare,explicit=name:match("^([^@]+)@([^@]+)$")
    if bare then name=bare:match("^%s*(.-)%s*$");realm=explicit
    elseif name:find("@",1,true) then return end
    local before,suffix=name:match("^(.+)%-(.-)$")
    if suffix and suffix~="" and not explicit and (realmKey(suffix)==realmKey(localRealm)
        or realmKey(suffix)==realmKey(realm) or (not before:find("[%s%-]") and suffix:find("%s"))) then
        name,realm=before,suffix
    end
    local shown=name:gsub("[%s%-]+"," "):match("^%s*(.-)%s*$")
    if shown:match("^%S+ %S+$") then return lower(shown),shown end
    if not shown:match("^%S+$") then return end
    local rkey=realmKey(realm)
    if rkey=="" then rkey=realmKey(localRealm) end
    if rkey=="" then return lower(shown),shown end
    local label=type(realm)=="string" and realm~="" and realm or localRealm
    return lower(shown).."-"..rkey,shown.."-"..label:gsub("[%s%-]","")
end
local function config(create)
    if not AT.db then return end
    local cfg=AT.db.smartBuffAssignments
    if type(cfg)~="table" and create then cfg={}; AT.db.smartBuffAssignments=cfg end
    return type(cfg)=="table" and cfg or nil
end
-- Import each old character setting only when an account value has not
-- already been selected. A deliberate reset must never revive old geometry.
function AT.MigrateSharedSmartBuffSettings()
    local db, old=AT.db,AT.char
    if not db or not old then return end
    if db.smartBuffWarlockStone==nil and (stones[old.smartBuffWarlockStone] or old.smartBuffWarlockStone=="off") then
        db.smartBuffWarlockStone=old.smartBuffWarlockStone
    end
    if db.smartBuffAssignments==nil and type(old.smartBuffAssignments)=="table" then
        local prior=old.smartBuffAssignments
        local assignments={classes={},names={}}
        for class,key in pairs(type(prior.classes)=="table" and prior.classes or {}) do
            if defaults[class] and choiceLabels[key] then assignments.classes[class]=key end
        end
        for id,entry in pairs(type(prior.names)=="table" and prior.names or {}) do
            if type(id)=="string" and type(entry)=="table" and type(entry.name)=="string" and choiceLabels[entry.key] then
                assignments.names[id]={name=entry.name,key=entry.key}
            end
        end
        db.smartBuffAssignments=assignments
    end
    if not db.smartBuffSharedAppearance and (old.smartBuffScale~=nil or old.smartBuffPosition~=nil) then
        if db.smartBuffScale==nil then db.smartBuffScale=tonumber(old.smartBuffScale) end
        local pos=old.smartBuffPosition
        if db.smartBuffPosition==nil and type(pos)=="table" and type(pos.x)=="number" and type(pos.y)=="number" then
            db.smartBuffPosition={x=pos.x,y=pos.y}
        end
        db.smartBuffSharedAppearance=true
    end
end
local function storedName(cfg,key)
    local entries=cfg and cfg.names
    if type(entries)~="table" or not key then return end
    return entries[key] or (key:find(" ",1,true) and entries[(key:gsub(" ","-"))] or nil)
end
function AT.GetSmartBuffAssignment(class,name)
    local cfg=config()
    if name then
        local k=nameKey(name)
        local v=storedName(cfg,k)
        return type(v)=="table" and choiceLabels[v.key] and v.key or nil
    end
    return cfg and cfg.classes and choiceLabels[cfg.classes[class]] and cfg.classes[class] or defaults[class]
end
function AT.SetSmartBuffAssignment(class,name,key)
    if key and not choiceLabels[key] then return false end
    local cfg=config(true)
    if not cfg then return false end
    if name then
        local k,shown=nameKey(name)
        if not k then return false end
        if type(cfg.names)~="table" then cfg.names={} end
        if key and not cfg.names[k] then
            local n=0;for _ in pairs(cfg.names) do n=n+1 end
            if n>=100 then return false end
        end
        if k:find(" ",1,true) then cfg.names[(k:gsub(" ","-"))]=nil end
        cfg.names[k]=key and {name=shown,key=key} or nil
    elseif defaults[class] then
        if type(cfg.classes)~="table" then cfg.classes={} end
        cfg.classes[class]=key
    else return false end
    AT.RefreshSmartBuff()
    return true
end
local function choiceLabel(key)
    local def=catalog[key]
    return def and spellName(def.r[1]) or choiceLabels[key] or "Class default"
end
local function blessingText(key,label,size)
    local def=catalog[key]
    local id=def and def.r[1]
    if not id then return label end
    local icon=call(C_Spell and C_Spell.GetSpellTexture,id) or call(GetSpellTexture,id)
    if not icon then
        local info=call(C_Spell and C_Spell.GetSpellInfo,id)
        icon=type(info)=="table" and safe(info.iconID) or nil
    end
    if type(icon)~="number" and type(icon)~="string" then return label end
    return ("|T%s:%d:%d:0:0|t  %s"):format(icon,size,size,label)
end
local function selectBlessing(owner,title,set,resetLabel)
    if type(MenuUtil)~="table" or type(MenuUtil.CreateContextMenu)~="function" then return false end
    MenuUtil.CreateContextMenu(owner,function(_,root)
        root:CreateTitle(title)
        root:CreateButton(resetLabel or "Reset to class default",function() set(nil) end)
        for _,key in ipairs(choices) do
            local value=key
            root:CreateButton(blessingText(value,choiceLabel(value),16),function() set(value) end)
        end
    end)
    return true
end
local function eligible(unit)
    if unit=="player" then return call(UnitIsDeadOrGhost,unit)~=true end
    return call(UnitExists,unit)==true and call(UnitIsConnected,unit)~=false
        and call(UnitIsDeadOrGhost,unit)~=true and call(UnitCanAssist,"player",unit)==true
end
-- Queries protected by RequiresComparableUnitTokens must not run
-- when native comparison is unavailable. Old ordinary clients retain
-- their existing comparison support.
local function thornsUnitIsPlayer(unit)
    local secrets=C_Secrets
    if secrets then
        local comparable=secrets.CanCompareUnitTokens
        local restricted=call(secrets.HasSecretRestrictions)~=false
        if type(comparable)=="function" then
            if call(comparable,unit,"player")~=true then return end
        elseif restricted then return end
        if restricted and call(secrets.ShouldUnitComparisonBeSecret,unit,"player")~=false then return end
    end
    return call(UnitIsUnit,unit,"player")
end
local function recipients(strictThorns)
    local function isPlayer(unit)
        if strictThorns then return thornsUnitIsPlayer(unit) end
        return call(UnitIsUnit,unit,"player")
    end
    local list={{unit="player",subgroup=true}}
    if call(IsInRaid)==true then
        local groups={}
        local n=math.min(40,tonumber(call(GetNumGroupMembers)) or 0)
        local mine,mineUnit,mineCount=nil,nil,0
        for i=1,n do
            local _,_,group=call(GetRaidRosterInfo,i)
            local unit="raid"..i
            groups[i]=group
            if isPlayer(unit)==true then
                mine,mineUnit,mineCount=group,unit,mineCount+1
            end
        end
        for i=1,n do
            local unit="raid"..i
            if isPlayer(unit)~=true then
                list[#list+1]={unit=unit,subgroup=mine~=nil and mine==groups[i],
                    raidOwner=mineCount==1 and mineUnit or nil,raidGroup=mine,groupIndex=i}
            end
        end
    else
        local n=math.min(4,tonumber(call(GetNumSubgroupMembers)) or 0)
        for i=1,n do list[#list+1]={unit="party"..i,subgroup=true,groupIndex=i} end
    end
    return list
end
local function inRange(spell,unit,requireSpellRange)
    if unit=="player" then return true end
    if spell and spell.mode=="unit" then
        local r=call(C_Spell and C_Spell.IsSpellInRange,spell.id,unit)
        if r==nil then r=call(IsSpellInRange,spell.name,unit) end
        if r==true or r==1 then return true end
        if r==false or r==0 then return false end
    end
    -- Druid buffs have a narrower range than UnitInRange. Unknown is not in range.
    if requireSpellRange then return false end
    local r,checked=call(UnitInRange,unit)
    return checked~=true or r~=false
end
local function auraSnapshot(unit,capture,guard)
    local ids,names,unknownNames={},{},{}
    local records=capture and {} or nil
    local api=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not api and type(UnitBuff)~="function" then return end
    for i=1,80 do
        local name,id
        if guard and not guard(unit,i) or not auraAllowed("ShouldUnitAuraIndexBeSecret",unit,i,"HELPFUL")
            or guard and not guard(unit,i) then return end
        if api then
            local ok,a=pcall(api,unit,i,"HELPFUL")
            if guard and not guard(unit,i) or not ok or not ordinary(a) then return end
            if a==nil then return {ids=ids,names=names,unknownNames=unknownNames,records=records} end
            if type(a)~="table" then return end
            name,id=safe(a.name),safe(a.spellId)
            if records then
                -- Copy only ordinary render-relevant values; never retain
                -- a native aura table or a secret source flag.
                records[#records+1]={name=name,spellId=id,sourceUnit=safe(a.sourceUnit),isFromPlayerOrPlayerPet=safe(a.isFromPlayerOrPlayerPet)}
            end
        else
            local ok,n,_,_,_,_,_,_,_,_,spell=pcall(UnitBuff,unit,i)
            if not ok or not ordinary(n) then return end
            if not n then return {ids=ids,names=names,unknownNames=unknownNames,records=records} end
            name,id=n,safe(spell)
        end
        if type(id)~="number" and type(name)~="string" then return end
        if type(id)=="number" then ids[id]=true end
        if type(name)=="string" then
            names[name]=true
            if type(id)~="number" or id<=0 then unknownNames[name]=true end
        end
    end
end
local function hasAura(snapshot,spell,strictIDs)
    if not snapshot then return nil end
    for id in pairs(spell.ids) do if snapshot.ids[id] then return true end end
    -- Trust a readable nonmatching ID over a same-name unrelated effect.
    -- A name-only match is still sufficient to avoid an unnecessary recast.
    local names=strictIDs and snapshot.unknownNames or snapshot.names
    for name in pairs(spell.names) do if names[name] then return true end end
    return false
end
local function currentName(unit)
    local n,r=call(UnitFullName,unit)
    if not n then n,r=call(UnitName,unit) end
    local display=call(GetUnitName,unit,true)
    local key=display and nameKey(display,r)
    local nativeKey=n and nameKey(n,r)
    if key and key:find(" ",1,true) and (not nativeKey or not nativeKey:find(" ",1,true)) then return display,r end
    return n or display,r
end
-- Thorns has a deliberate self/party scope. An ordinary missing
-- connection, death or roster identity must not create a party reminder
-- ("You") or arm a native party-slot macro. Mark and other class plans
-- retain their existing selection behavior.
local function validThornsIndex(n,limit)
    return type(n)=="number" and n>=1 and n<=limit and n%1==0
end
local function thornsReceipt(r)
    local unit=r.unit
    if call(UnitIsDeadOrGhost,unit)~=false then return end
    if unit=="player" then return {} end
    if call(UnitExists,unit)~=true or call(UnitIsConnected,unit)~=true
        or call(UnitCanAssist,"player",unit)~=true or thornsUnitIsPlayer(unit)~=false then return end
    local raid=call(IsInRaid)
    if raid==false and unit=="party"..r.groupIndex then
        local count=call(GetNumSubgroupMembers)
        if not validThornsIndex(count,4) or r.groupIndex>count then return end
    elseif raid==true and r.raidOwner and unit=="raid"..r.groupIndex then
        local count=call(GetNumGroupMembers)
        local own=tonumber(r.raidOwner:match("^raid(%d+)$"))
        if not validThornsIndex(count,40) or not validThornsIndex(own,count) or r.groupIndex>count
            or not validThornsIndex(r.raidGroup,8) or thornsUnitIsPlayer(r.raidOwner)~=true then return end
        local _,_,mine=call(GetRaidRosterInfo,own)
        local _,_,peer=call(GetRaidRosterInfo,r.groupIndex)
        if mine~=r.raidGroup or peer~=mine then return end
    else return end
    local secrets=C_Secrets
    if secrets and call(secrets.HasSecretRestrictions)~=false
        and call(secrets.ShouldUnitIdentityBeSecret,unit)~=false then return end
    local name,realm=currentName(unit)
    if type(name)~="string" or not nameKey(name,realm) then return end
    local guid=call(UnitGUID,unit)
    return {name=name,realm=realm,guid=type(guid)=="string" and guid or nil}
end
-- Smart Debuff selects a single native cleanse only from ordinary, current
-- out-of-combat observations. No targeting or cast call is made by this code.
function poison.ownerPresent()
    return ordinary(AT.char) and type(AT.char)=="table"
        and ordinary(AT.db) and type(AT.db)=="table"
end
-- One visible control. Each school keeps its own learned-spell and
-- recipient proofs. Prefer the first actionable school, then the second.
local dispels={
    DRUID={{{8946,"Poison"},{2893,"Poison"}},{{2782,"Curse","Bane"}}},
    MAGE={{{475,"Curse","Bane"}}},
    PALADIN={{{4987,"Magic","Disease","Poison"},{1152,"Disease","Poison"}}},
    PRIEST={{{988,"Magic"},{527,"Magic"}},{{552,"Disease"},{528,"Disease"}}},
    SHAMAN={{{526,"Poison"}},{{2870,"Disease"}}},
}
local channels={}
local function affected(unit)
    for _,slot in ipairs(channels) do
        if slot.lastNotice and slot.lastNotice.unit==unit or slot.clicker and slot.clicker.bound
            and slot.clicker.bound.unit==unit then return true end
    end
end
function poison.enabled()
    return ordinary(AT.db) and type(AT.db)=="table" and AT.db.enabled~=false
        and AT.db.smartBuffDruidDebuff==true and dispels[shortClass()]~=nil
end
function poison.readField(t,k) return t[k] end
function poison.field(t,k)
    if ordinary(t) and type(t)=="table" then
        local ok,v=pcall(poison.readField,t,k)
        if ok then return safe(v) end
    end
end
poison.restrictionKinds={"Combat","Encounter","ChallengeMode","PvPMatch","Map"}
local function restrictionsClear(allowMap,readCombat)
    local restricted=C_RestrictedActions
    local get=poison.field(restricted,"GetAddOnRestrictionState")
    local inactive=poison.field(poison.field(Enum,"AddOnRestrictionState"),"Inactive")
    local states=poison.field(Enum,"AddOnRestrictionType")
    if type(get)~="function" or type(inactive)~="number" then return false end
    local map=false
    for _,key in ipairs(poison.restrictionKinds) do
        local kind=poison.field(states,key)
        if type(kind)~="number" then return false end
        local value=call(get,kind)
        if value~=inactive then
            local active=poison.field(poison.field(Enum,"AddOnRestrictionState"),"Active")
            if not ((allowMap and key=="Map") or (readCombat and key=="Combat")) or type(active)~="number" or value~=active then return false end
            if key=="Map" then map=true end
        end
    end
    return ordinary(C_RestrictedActions) and restricted==C_RestrictedActions
        and poison.field(restricted,"GetAddOnRestrictionState")==get,map
end
function poison.context(readCombat)
    if call(InCombatLockdown)~=(readCombat==true) then return false end
    local clear,map=restrictionsClear(true,readCombat)
    if not clear then return false end
    local p=C_Secrets
    local has=call(poison.field(p,"HasSecretRestrictions"))
    -- Map alone never authorizes a read. Require explicit aura and cooldown
    -- permissions, plus the per-index and per-spell checks at point of use.
    if not readCombat and map and (has~=true or type(poison.field(p,"ShouldUnitAuraIndexBeSecret"))~="function"
        or type(poison.field(p,"ShouldSpellCooldownBeSecret"))~="function"
        or call(poison.field(p,"ShouldCooldownsBeSecret"))~=false) then return false end
    if (has~=true and has~=false) or ((readCombat or has) and call(poison.field(p,"ShouldAurasBeSecret"))~=false) then return false end
    local valid,current=restrictionsClear(true,readCombat)
    return valid and current==map and ordinary(C_Secrets) and p==C_Secrets
        and call(InCombatLockdown)==(readCombat==true)
end
-- Preserve the exact helpful-aura map-only proof irrespective of either
-- reminder setting. This guard never reads harmful auras.
function helpfulPolicy.mapProof(prior)
    local proof=prior or {}
    local function same(k,v)
        if not ordinary(v) then return false end
        if prior then return rawequal(proof[k],v) end
        proof[k]=v;return true
    end
    if not poison.ownerPresent() or not same("owner",AT.char) or not same("profile",AT.db)
        or type(InCombatLockdown)~="function" or not same("combat",InCombatLockdown)
        or call(InCombatLockdown)~=false then return end
    local secrets,auras,restricted=C_Secrets,C_UnitAuras,C_RestrictedActions
    local state,types=poison.field(Enum,"AddOnRestrictionState"),poison.field(Enum,"AddOnRestrictionType")
    local inactive,active=poison.field(state,"Inactive"),poison.field(state,"Active")
    local has=poison.field(secrets,"HasSecretRestrictions")
    local global=poison.field(secrets,"ShouldAurasBeSecret")
    local index=poison.field(secrets,"ShouldUnitAuraIndexBeSecret")
    local reader=poison.field(auras,"GetAuraDataByIndex")
    local get=poison.field(restricted,"GetAddOnRestrictionState")
    if type(has)~="function" or type(global)~="function" or type(index)~="function"
        or type(reader)~="function" or type(get)~="function" or type(inactive)~="number"
        or type(active)~="number" or active==inactive
        or not same("secrets",secrets) or not same("auras",auras) or not same("restricted",restricted)
        or not same("enum",Enum) or not same("state",state) or not same("types",types)
        or not same("has",has) or not same("global",global) or not same("index",index)
        or not same("reader",reader) or not same("get",get)
        or not same("inactive",inactive) or not same("active",active) then return end
    -- Recipient/roster and helpful eligibility providers must remain the
    -- same across the guarded helpful snapshot and its publication.
    for _,key in ipairs({"CanCompareUnitTokens","ShouldUnitComparisonBeSecret","ShouldUnitIdentityBeSecret"}) do
        local fn=poison.field(secrets,key)
        if type(fn)~="function" or not same(key,fn) then return end
    end
    for _,key in ipairs({"UnitGUID","UnitFullName","UnitName","GetUnitName","UnitIsUnit","UnitInParty","UnitInRaid",
        "UnitExists","UnitIsPlayer","UnitIsConnected","UnitIsDeadOrGhost","UnitCanAssist",
        "IsInRaid","GetNumGroupMembers","GetNumSubgroupMembers","GetRaidRosterInfo"}) do
        local ok,fn=pcall(function()return _G[key]end)
        if not ok or not ordinary(fn) or not same(key,fn) then return end
    end
    local restrictedAuras=call(has)
    if restrictedAuras~=true and restrictedAuras~=false or not same("hasState",restrictedAuras)
        or call(global)~=false then return end
    for _,key in ipairs({"Combat","Encounter","ChallengeMode","PvPMatch","Map"}) do
        local kind=poison.field(types,key)
        if type(kind)~="number" or not same(key,kind) or call(get,kind)~=(key=="Map" and active or inactive) then return end
    end
    if AT.char~=proof.owner or AT.db~=proof.profile or call(InCombatLockdown)~=false
        or not ordinary(C_Secrets) or C_Secrets~=secrets or not ordinary(C_UnitAuras) or C_UnitAuras~=auras
        or not ordinary(C_RestrictedActions) or C_RestrictedActions~=restricted
        or not ordinary(Enum) or Enum~=proof.enum or poison.field(Enum,"AddOnRestrictionState")~=state
        or poison.field(Enum,"AddOnRestrictionType")~=types or poison.field(state,"Inactive")~=inactive
        or poison.field(state,"Active")~=active or poison.field(secrets,"HasSecretRestrictions")~=has
        or poison.field(secrets,"ShouldAurasBeSecret")~=global or poison.field(secrets,"ShouldUnitAuraIndexBeSecret")~=index
        or poison.field(auras,"GetAuraDataByIndex")~=reader or poison.field(restricted,"GetAddOnRestrictionState")~=get
        or call(has)~=restrictedAuras or call(global)~=false then return end
    for _,key in ipairs({"Combat","Encounter","ChallengeMode","PvPMatch","Map"}) do
        if poison.field(types,key)~=proof[key] or call(get,proof[key])~=(key=="Map" and active or inactive) then return end
    end
    if AT.char~=proof.owner or AT.db~=proof.profile or call(InCombatLockdown)~=false
        or not ordinary(C_Secrets) or C_Secrets~=secrets or not ordinary(C_UnitAuras) or C_UnitAuras~=auras
        or not ordinary(C_RestrictedActions) or C_RestrictedActions~=restricted then return end
    return proof
end
function helpfulPolicy.mapGuard(proof)
    local recipients={}
    return function(unit,index)
        if not helpfulPolicy.mapProof(proof) then return false end
        if not unit then return true end
        local who=poison.recipient(unit)
        if not who or recipients[unit] and not poison.same(who,recipients[unit]) then return false end
        recipients[unit]=who
        if index and call(proof.index,unit,index,"HELPFUL")~=false then return false end
        return poison.same(who,poison.recipient(unit))
            and (not index or call(proof.index,unit,index,"HELPFUL")==false)
            and helpfulPolicy.mapProof(proof)~=nil
    end
end
function poison.number(v)
    return type(v)=="number" and v==v and v>=0 and v<math.huge
end
function poison.recipient(unit,readCombat)
    if call(InCombatLockdown)~=(readCombat==true) or call(UnitExists,unit)~=true or call(UnitIsPlayer,unit)~=true
        or call(UnitIsConnected,unit)~=true or call(UnitIsDeadOrGhost,unit)~=false
        or call(UnitCanAssist,"player",unit)~=true then return end
    local raid=call(IsInRaid)
    if raid~=true and raid~=false then return end
    if unit~="player" then
        local secrets=C_Secrets
        local capability=call(poison.field(secrets,"HasSecretRestrictions"))
        if capability~=false and capability~=true then return end
        if call(poison.field(secrets,"CanCompareUnitTokens"),unit,"player")~=true
            or (readCombat or capability==true) and call(poison.field(secrets,"ShouldUnitComparisonBeSecret"),unit,"player")~=false
            or not ordinary(C_Secrets) or secrets~=C_Secrets or call(UnitIsUnit,unit,"player")~=false then return end
        local i=tonumber(unit:match("^raid(%d+)$"))
        if raid==true and i then
            local n=call(GetNumGroupMembers)
            if not validThornsIndex(n,40) or i>n or call(UnitInRaid,unit)~=i then return end
        elseif raid==false then
            i=tonumber(unit:match("^party(%d+)$"))
            local n=call(GetNumSubgroupMembers)
            if not i or not validThornsIndex(n,4) or i>n or call(UnitInParty,unit)~=true then return end
        else return end
    end
    local p=C_Secrets
    local has=call(poison.field(p,"HasSecretRestrictions"))
    if (has~=true and has~=false) or ((readCombat or has) and call(poison.field(p,"ShouldUnitIdentityBeSecret"),unit)~=false) then return end
    local guid=call(UnitGUID,unit)
    local name,realm=currentName(unit)
    if type(guid)~="string" or not guid:match("^Player%-") or type(name)~="string" or not nameKey(name,realm) then return end
    return {unit=unit,guid=guid,name=name,realm=realm,raid=raid}
end
function poison.same(a,b)
    return a and b and a.unit==b.unit and a.guid==b.guid and a.name==b.name and a.realm==b.realm and a.raid==b.raid
end
local function bindDispelPlan(poison)
function poison.rules()
    local list=dispels[shortClass()]
    return list and list[poison.column]
end
function poison.aura(unit,dispellable,readCombat,spell)
    if not spell then return end
    -- Pinned Blizzard AuraUtil's RAID filter is the current player's
    -- dispellable harmful subset, not merely the type of a debuff.
    local filter=dispellable and "HARMFUL|RAID" or "HARMFUL"
    local p=C_UnitAuras
    local get=poison.field(p,"GetAuraDataByIndex")
    if type(get)~="function" then return end
    for i=1,80 do
        local secret=C_Secrets
        local has=call(poison.field(secret,"HasSecretRestrictions"))
        if (has~=true and has~=false) or ((readCombat or has) and call(poison.field(secret,"ShouldAurasBeSecret"))~=false
            or call(poison.field(secret,"ShouldUnitAuraIndexBeSecret"),unit,i,filter)~=false) then return end
        if not ordinary(C_Secrets) or secret~=C_Secrets or not poison.context(readCombat) or not ordinary(C_UnitAuras) or C_UnitAuras~=p
            or poison.field(p,"GetAuraDataByIndex")~=get then return end
        local ok,a=pcall(get,unit,i,filter)
        if not ok or not ordinary(a) or a==nil or type(a)~="table"
            or not ordinary(C_UnitAuras) or C_UnitAuras~=p or poison.field(p,"GetAuraDataByIndex")~=get
            or not ordinary(C_Secrets) or C_Secrets~=secret or not poison.context(readCombat) then return end
        local dispel=poison.field(a,"dispelName")
        local spec=spell.spec
        if dispel and (dispel==spec[2] or dispel==spec[3] or dispel==spec[4])
            and poison.field(a,"isHarmful")==true then
            local instance,id=poison.field(a,"auraInstanceID"),poison.field(a,"spellId")
            local ending,duration=poison.field(a,"expirationTime"),poison.field(a,"duration")
            local now=call(GetTime)
            if poison.number(instance) and instance>0 and instance%1==0 and poison.number(id) and id>0 and id%1==0
                and poison.number(ending) and poison.number(duration) and poison.number(now)
                and (ending>now or ending==0 and duration==0) then
                return instance,id,ending
            end
        end
    end
end
function poison.spell(wanted)
    local list=poison.rules()
    if not list then return end
    local version,build=call(GetBuildInfo)
    local api=C_Spell
    for _,spec in ipairs(list) do
        local id=spec[1]
        local original=id==8946 or id==2893
        if (not wanted or wanted==id) and known(id) and call(poison.field(api,"IsSpellPassive"),id)==false
            and (original or version=="1.60.1" and (build=="71619" or build==71619)
                and call(poison.field(api,"IsSpellHelpful"),id)==true
                and poison.field(call(poison.field(api,"GetSpellInfo"),id),"spellID")==id) then
            local name=spellName(id)
            if type(name)=="string" and #name>0 and #name<=160 and not name:find("[%c%[%];/|!]") then
                local icon=call(poison.field(api,"GetSpellTexture"),id)
                if ordinary(C_Spell) and api==C_Spell and list==poison.rules() then
                    return {id=id,name=name,icon=icon,spec=spec}
                end
            end
        end
    end
end
function poison.ready(spell,unit)
    if not spell or not poison.context() or not known(spell.id) then return false end
    local p=C_Spell
    local usable,low=call(poison.field(p,"IsSpellUsable"),spell.id)
    if usable~=true or low~=false then return false end
    local secret=C_Secrets
    local has=call(poison.field(secret,"HasSecretRestrictions"))
    if has~=false and (has~=true or call(poison.field(secret,"ShouldCooldownsBeSecret"))~=false
        or call(poison.field(secret,"ShouldSpellCooldownBeSecret"),spell.id)~=false) then return false end
    if not ordinary(C_Secrets) or secret~=C_Secrets or not poison.context() or not ordinary(C_Spell) or C_Spell~=p then return false end
    local cd=call(poison.field(p,"GetSpellCooldown"),spell.id)
    if poison.field(cd,"isEnabled")~=true or poison.field(cd,"startTime")~=0 or poison.field(cd,"duration")~=0 then return false end
    if unit~="player" and call(poison.field(p,"IsSpellInRange"),spell.id,unit)~=true then return false end
    return ordinary(C_Spell) and p==C_Spell and poison.context()
end
function poison.confirm(entry)
    if not poison.enabled() or not poison.context() or not entry or not entry.poisonReceipt
        or entry.profile~=AT.db or entry.owner~=AT.char then return false end
    local who=poison.recipient(entry.unit)
    if not poison.same(who,entry.poisonReceipt) then return false end
    local spell=poison.spell(entry.id)
    if not spell or spell.id~=entry.id or spell.name~=entry.name or not poison.ready(spell,entry.unit) then return false end
    local aura,id,ending=poison.aura(entry.unit,true,false,spell)
    return aura~=nil and aura==entry.poisonAura and id==entry.poisonID and ending==entry.poisonEnd
        and poison.same(who,poison.recipient(entry.unit)) and poison.context()
        and entry.profile==AT.db and entry.owner==AT.char
end
function poison.plan()
    if not poison.enabled() or not poison.context() then return nil,nil end
    local rules=poison.rules()
    if not rules then return end
    local primary=poison.spell()
    if not primary then return end
    local alt=rules[2] and primary.id~=rules[2][1] and poison.spell(rules[2][1])
    local spells={primary,alt}
    local owner,profile=AT.char,AT.db
    local units={"player"}
    local raid=call(IsInRaid)
    local count=raid==true and call(GetNumGroupMembers) or raid==false and call(GetNumSubgroupMembers)
    if (raid==true or raid==false) and validThornsIndex(count,raid and 40 or 4) then
        for i=1,count do units[#units+1]=(raid and "raid" or "party")..i end
    end
    local notice
    for _,unit in ipairs(units) do
        if owner~=AT.char or profile~=AT.db then return nil,nil end
        local who=poison.recipient(unit)
        if who then
            local aura,id,ending=poison.aura(unit,false,false,primary)
            if aura and poison.same(who,poison.recipient(unit)) and poison.context() then
                if not notice then
                    notice=who;notice.aura,notice.spellID,notice.ending=aura,id,ending
                end
                for i=1,2 do
                    local spell=spells[i]
                    if spell and poison.ready(spell,unit) then
                    local castAura,castID,castEnd=poison.aura(unit,true,false,spell)
                    if castAura then
                    local entry={poison=true,channel=poison,owner=owner,profile=profile,poisonReceipt=who,poisonAura=castAura,poisonID=castID,poisonEnd=castEnd,
                        id=spell.id,name=spell.name,icon=spell.icon,unit=unit,identity=nameKey(who.name,who.realm),
                        recipientName=who.name,recipientRealm=who.realm,recipientGUID=who.guid,who=who.name}
                    if poison.confirm(entry) then return entry,who end
                    end
                    end
                end
            end
        end
    end
    if owner~=AT.char or profile~=AT.db or not poison.context() then return nil,nil end
    if notice then
        local aura,id,ending=poison.aura(notice.unit,false,false,primary)
        if aura~=notice.aura or id~=notice.spellID or ending~=notice.ending
            or not poison.same(notice,poison.recipient(notice.unit)) or not poison.context()
            or owner~=AT.char or profile~=AT.db then notice=nil end
    end
    return nil,notice
end

end -- bindDispelPlan

local function warlockStoneReminder()
    local stone=stones[AT.GetSmartBuffWarlockStone()]
    if not stone or type(GetWeaponEnchantInfo)~="function"
        or not call(GetInventoryItemID,"player",16) then return end
    local ok,main,_,_,mainID,off,_,_,offID=pcall(GetWeaponEnchantInfo)
    if not ok then return end
    main,mainID,off,offID=safe(main),safe(mainID),safe(off),safe(offID)
    -- Do not guess that a stone is missing if the game hides a hand's enchant.
    if type(main)~="boolean" or main and type(mainID)~="number"
        or call(GetInventoryItemID,"player",17) and (type(off)~="boolean" or off and type(offID)~="number") then return end
    if main and stone.enchants[mainID] or off and stone.enchants[offID] then return end
    local countItem=C_Item and C_Item.GetItemCount or GetItemCount
    for _,id in ipairs(stone.items) do
        local count=call(countItem,id,false,false,false)
        if type(count)=="number" and count>0 then
            return {name="Apply "..stone.label,who="Use the stone from your bags.",icon=stone.icon}
        end
    end
    for _,id in ipairs(stone.create) do
        if known(id) then return {name="Create "..stone.label,who="Conjure the stone, then apply it.",icon=stone.icon} end
    end
end
local function makePlan(class,sharedSnapshots,guard,mapGuard)
    if guard and not guard() or not plans[class] then return {} end
    if class=="ROGUE" then
        local main,_,_,_,off=call(GetWeaponEnchantInfo)
        if call(IsPlayerSpell,2842)==true or (tonumber(call(UnitLevel,"player")) or 0)>=20 then
            if main==false and call(GetInventoryItemID,"player",16) then return {{name="Apply main-hand poison",who="Use a poison from your bags."}} end
            if off==false and call(GetInventoryItemID,"player",17) then return {{name="Apply off-hand poison",who="Use a poison from your bags."}} end
        end
        return {}
    end
    local druid=class=="DRUID"
    local strictThorns=druid and AT.db and AT.db.smartBuffDruidThorns==true and AT.db.smartBuffDruidPartyThorns==true
    local list,spells,units,snapshots={}, {}, recipients(strictThorns or mapGuard~=nil),sharedSnapshots or {}
    local function get(key)
        if spells[key]==nil then spells[key]=spellFor(key) or false end
        return spells[key] or nil
    end
    local function check(key,r,receipt)
        local unit=r.unit
        if guard and not guard(unit) or key=="thorns" and not receipt then return end
        local spell=get(key)
        if not spell or spell.mode=="self" and unit~="player" or spell.mode=="group" and not r.subgroup
            or spell.totem and call(GetTotemInfo,spell.totem)==true or not inRange(spell,unit,druid) then return end
        if snapshots[unit]==nil then snapshots[unit]=auraSnapshot(unit,class=="HUNTER" and unit=="player",guard) or false end
        if (not guard or guard(unit)) and hasAura(snapshots[unit],spell,druid)==false then
            local name,realm,guid
            if key=="thorns" then
                local current=thornsReceipt(r)
                if not current or current.name~=receipt.name or current.realm~=receipt.realm or current.guid~=receipt.guid then return end
                if unit~="player" then name,realm,guid=current.name,current.realm,current.guid
                else name,realm=currentName(unit) end
            else name,realm=currentName(unit) end
            local identity=nameKey(name,realm)
            local castUnit=(spell.mode=="unit" and unit or "player")
            if key~="thorns" and castUnit~="player" then guid=call(UnitGUID,unit) end
            if mapGuard and not mapGuard(unit) then return end
            list[#list+1]={id=spell.id,name=spell.name,icon=spell.icon,unit=castUnit,
                identity=identity,recipientName=name,recipientRealm=realm,recipientGUID=guid,
                who=spell.mode=="group" and "Nearby party" or name or "You",mapBuffGuard=mapGuard}
            return true
        end
    end
    if class=="PALADIN" then
        local cfg=config()
        for _,r in ipairs(units) do
            if eligible(r.unit) then
                local _,classToken=call(UnitClass,r.unit)
                local n,realm=currentName(r.unit)
                local k=nameKey(n,realm)
                local entry=storedName(cfg,k)
                local explicit=type(entry)=="table" and choiceLabels[entry.key] and entry.key
                local assigned=cfg and cfg.classes and choiceLabels[cfg.classes[classToken]] and cfg.classes[classToken]
                local key=explicit or assigned or defaults[classToken]
                if key and key~="skip" then
                    if not explicit and not assigned and not get(key) then
                        for _,fallback in ipairs({"kings","might","wisdom"}) do
                            if get(fallback) then key=fallback;break end
                        end
                    end
                    check(key,r)
                end
            end
        end
    elseif druid then
        local db=AT.db
        local mark=not db or db.smartBuffDruidMark~=false
        local thorns=db and db.smartBuffDruidThorns==true
        local partyThorns=thorns and db.smartBuffDruidPartyThorns==true
        if mark or thorns then
            for _,r in ipairs(units) do
                local trackThorns=thorns and (r.unit=="player" or partyThorns and r.subgroup)
                if (mark or trackThorns) and (not mapGuard or mapGuard(r.unit)) and eligible(r.unit) then
                    -- Finish the player's own selected buffs before moving to group members.
                    -- Party Thorns never expands to other raid subgroups, and a
                    -- disabled option removes their reminders and manual cast targets.
                    -- Capture the party identity before the shared Mark/Thorns
                    -- aura read, then revalidate it before publishing Thorns.
                    local receipt=trackThorns and thornsReceipt(r)
                    if mark then check("mark",r) end
                    if receipt then check("thorns",r,receipt) end
                end
            end
        end
    else
        for _,planned in ipairs(plans[class]) do
            local key=planned
            if class=="HUNTER" and planned=="hawk" then
                local primary
                primary,key=primaryHunterAspect()
                spells[key]=primary or false
            end
            local spell=get(key)
            if spell then
                for _,r in ipairs(units) do
                    if eligible(r.unit) and check(key,r) and spell.mode=="group" then break end
                end
            end
        end
    end
    if class=="WARLOCK" and eligible("player") then
        local reminder=warlockStoneReminder()
        if reminder then list[#list+1]=reminder end
    end
    return list
end
AT.GetSmartBuffPlan=makePlan

local function boundedScale(size)
    size=tonumber(size)
    if not size or size~=size then return 1 end
    return math.max(.7,math.min(1.8,math.floor(size*10+.5)/10))
end
function AT.GetSmartBuffAppearance()
    return boundedScale(AT.db and AT.db.smartBuffScale),AT.db and AT.db.smartBuffIconOnly==true
end
local function positionOverlay(f)
    local pos=AT.db.smartBuffPosition
    local x,y=type(pos)=="table" and tonumber(pos.x),type(pos)=="table" and tonumber(pos.y)
    local scale=AT.GetSmartBuffAppearance()
    f:ClearAllPoints()
    f:SetPoint("CENTER",UIParent,"CENTER",(x or 0)/scale,(y or -190)/scale)
end
local function applyAppearance(f)
    local size,iconOnly=AT.GetSmartBuffAppearance()
    if not f.isMoving and f.nqtScale~=size then
        f.nqtScale=size
        f:SetScale(size)
        positionOverlay(f)
    end
    if f.nqtIconOnly~=iconOnly then
        f.nqtIconOnly=iconOnly
        f:SetSize(iconOnly and 52 or 257,52)
        -- The icon-only reminder is just the native spell artwork. Keep
        -- the same geometry for dragging and the hardware-click receiver.
        f:SetBackdropColor(.024,.049,.064,iconOnly and 0 or .97)
        f:SetBackdropBorderColor(.29,.74,.68,iconOnly and 0 or 1)
        f.icon:ClearAllPoints()
        if iconOnly then f.icon:SetPoint("CENTER") else f.icon:SetPoint("LEFT",10,0) end
        f.text:SetShown(not iconOnly)
        f.detail:SetShown(not iconOnly)
    end
end
function AT.SetSmartBuffAppearance(scale)
    if not AT.db then return end
    AT.db.smartBuffSharedAppearance=true
    AT.db.smartBuffScale=boundedScale(scale)
    AT.RefreshSmartBuff()
end
function AT.ResetSmartBuffAppearance()
    if not AT.db then return end
    if overlay and overlay.isMoving then overlay.finishDrag() end
    AT.db.smartBuffSharedAppearance=true
    AT.db.smartBuffPosition=nil
    AT.db.smartBuffScale=nil
    AT.db.smartBuffIconOnly=false
    if overlay then overlay.nqtScale=nil end
    AT.RefreshSmartBuff()
end

local function draw(plan)
    if not overlay then return end
    local entry=plan and plan[1]
    local shown=preview==true or entry~=nil
    if shown then
        applyAppearance(overlay)
        local title,detail,icon
        if preview then
            title,detail,icon="Buff reminder","Drag to place  |  Click Done Moving",135987
        else
            title,detail,icon=entry.name,entry.who..(#plan>1 and ("  |  "..#plan.." missing") or ""),entry.icon or 135987
        end
        if call(overlay.text.GetText,overlay.text)~=title then overlay.text:SetText(title) end
        if call(overlay.detail.GetText,overlay.detail)~=detail then overlay.detail:SetText(detail) end
        local actual=call(overlay.icon.GetTexture,overlay.icon)
        if overlay.nqtIconWanted~=icon or actual==nil or actual~=overlay.nqtIconReceipt then
            overlay.icon:SetTexture(icon)
            overlay.nqtIconWanted=icon
            overlay.nqtIconReceipt=call(overlay.icon.GetTexture,overlay.icon)
        end
    end
    if call(overlay.IsMouseEnabled,overlay)~=(preview==true) then overlay:EnableMouse(preview==true) end
    if call(overlay.IsShown,overlay)~=shown then overlay:SetShown(shown) end
end
-- Secure setup is legal only with a positive ordinary unlocked observation.
-- A refused native call cannot be treated as an armed clickable action.
local function frameGetterMatches(frame,key,expected,optional)
    local known,method=pcall(poison.readField,frame,key)
    if not known or not ordinary(method) then return false end
    if method==nil then return optional==true end
    if type(method)~="function" then return false end
    local ok,value=pcall(method,frame)
    return ok and ordinary(value) and rawequal(value,expected)
end
local function secureCall(fn,...)
    local frame=select(1,...)
    if call(InCombatLockdown)~=false or type(fn)~="function" or not ordinary(frame)
        or not frameGetterMatches(frame,"IsForbidden",false,false)
        or not frameGetterMatches(frame,"CanChangeProtectedState",true,false) then return false end
    local ok,result=pcall(fn,...)
    return ok and ordinary(result) and result~=false
end
local function mouseMatches(frame,expected)
    return frameGetterMatches(frame,"IsMouseEnabled",expected,false)
        and frameGetterMatches(frame,"IsMouseClickEnabled",expected,false)
end
local function secureMouse(frame,enabled)
    return secureCall(frame.EnableMouse,frame,enabled) and mouseMatches(frame,enabled)
end
local function entryCurrent(entry)
    if entry and entry.poison then return entry.channel and entry.channel.confirm(entry) end
    if entry and entry.mapBuffGuard and not entry.mapBuffGuard(entry.unit) then return false end
    if not entry or type(entry.unit)~="string" or type(entry.id)~="number" or type(entry.name)~="string" or entry.name=="" then return false end
    if entry.unit=="player" then return call(UnitIsDeadOrGhost,"player")==false end
    if type(entry.recipientName)~="string" or entry.recipientName=="" or call(UnitExists,entry.unit)~=true or call(UnitCanAssist,"player",entry.unit)~=true
        or call(UnitIsDeadOrGhost,entry.unit)~=false or call(UnitIsConnected,entry.unit)~=true then return false end
    local name,realm=currentName(entry.unit)
    if name~=entry.recipientName or realm~=entry.recipientRealm then return false end
    -- Name assignment normalization is intentionally separate from exact
    -- native click identity; use captured ordinary raw complete name/realm
    -- and GUID where exposed, never infer a hidden GUID.
    return type(entry.recipientGUID)~="string" or entry.recipientGUID=="" or call(UnitGUID,entry.unit)==entry.recipientGUID
end
local function attributeMatches(frame,key,value)
    local ok,method=pcall(function()return frame.GetAttribute end)
    if not ok or not ordinary(method) then return false end
    if method==nil then return false end -- current secure attribute must be readable
    if type(method)~="function" then return false end
    local got,current=pcall(method,frame,key)
    return got and ordinary(current) and current==value
end
local function secureAttribute(frame,key,value)
    return secureCall(frame.SetAttribute,frame,key,value) and attributeMatches(frame,key,value)
end
local function clearReminderClick(frame)
    if not frame.bound and mouseMatches(frame,false) and call(frame.IsShown,frame)==false
        and attributeMatches(frame,"type1",nil) and attributeMatches(frame,"spell1",nil)
        and attributeMatches(frame,"unit1",nil) then return true end
    frame.bound=nil
    local mouseOff=secureMouse(frame,false)
    local disarmed=secureAttribute(frame,"type1",nil)
    local hidden=secureCall(frame.Hide,frame) and call(frame.IsShown,frame)==false
    local spell=secureAttribute(frame,"spell1",nil)
    local unit=secureAttribute(frame,"unit1",nil)
    return mouseOff and disarmed and hidden and spell and unit
end
local function secureGeometryMatches(frame,x,y,w,h)
    local function near(a,b)return type(a)=="number" and a==a and math.abs(a-b)<=.01 end
    local known,method=pcall(function()return frame.GetPoint end)
    if not known or not ordinary(method) then return false end
    if method==nil then return false end
    if method~=nil then
        if type(method)~="function" then return false end
        local ok,a,b,c,d,e=pcall(method,frame,1)
        if not (ok and ordinary(a) and ordinary(b) and ordinary(c) and ordinary(d) and ordinary(e)
            and a=="CENTER" and rawequal(b,UIParent) and c=="BOTTOMLEFT" and near(d,x) and near(e,y)) then return false end
    end
    local width,height=call(frame.GetSize,frame)
    return near(width,w) and near(height,h)
end
local function updateReminderClick(clicker,entry,debuff,channel)
    local poison=channel or poison
    if not clicker or call(InCombatLockdown)~=false then return end
    if not frameGetterMatches(clicker,"GetParent",UIParent,false)
        or not attributeMatches(clicker,"state-nqtbuffcombat","free") then clearReminderClick(clicker);return end
    local visual=debuff and poison.frame or overlay
    if (debuff and poison.preview or not debuff and preview) or (entry and (entry.poison==true)~=debuff) or not entryCurrent(entry) or not visual or not visual:IsShown()
        or entry.poison and (not poison.iconReady(visual) or not poison.labelReady(visual,entry)) then
        clearReminderClick(clicker)
        return
    end
    local x,y=call(visual.GetCenter,visual)
    local w,h=call(visual.GetSize,visual)
    local function finite(n)return type(n)=="number" and n==n and math.abs(n)<math.huge end
    if not (finite(x) and finite(y) and finite(w) and finite(h) and w>0 and h>0) then clearReminderClick(clicker);return end
    local scale=entry.poison and 1 or AT.GetSmartBuffAppearance()
    if not finite(scale) or scale<=0 then clearReminderClick(clicker);return end
    local old=clicker.bound
    local changed=not old or old.unit~=entry.unit or old.id~=entry.id or not clicker:IsShown()
        or not attributeMatches(clicker,"type1","spell") or not attributeMatches(clicker,"spell1",entry.name)
        or not attributeMatches(clicker,"unit1",entry.unit) or not mouseMatches(clicker,true)
    local moving=clicker.x~=x*scale or clicker.y~=y*scale or clicker.w~=w*scale or clicker.h~=h*scale
        or not secureGeometryMatches(clicker,x*scale,y*scale,w*scale,h*scale)
    if changed or moving then
        if not clearReminderClick(clicker) then return end
        if moving then
            if not secureCall(clicker.ClearAllPoints,clicker)
                or not secureCall(clicker.SetPoint,clicker,"CENTER",UIParent,"BOTTOMLEFT",x*scale,y*scale)
                or not secureCall(clicker.SetSize,clicker,w*scale,h*scale)
                or not secureGeometryMatches(clicker,x*scale,y*scale,w*scale,h*scale) then return end
            clicker.x,clicker.y,clicker.w,clicker.h=x*scale,y*scale,w*scale,h*scale
        end
        -- Publish the action only after spell and target are both confirmed.
        if not secureAttribute(clicker,"spell1",entry.name) or not secureAttribute(clicker,"unit1",entry.unit)
            or not secureAttribute(clicker,"type1","spell") then clearReminderClick(clicker);return end
    end
    if (call(clicker.IsShown,clicker)~=true and not secureCall(clicker.Show,clicker))
        or call(clicker.IsShown,clicker)~=true or not entryCurrent(entry) or not attributeMatches(clicker,"state-nqtbuffcombat","free")
        or not attributeMatches(clicker,"spell1",entry.name) or not attributeMatches(clicker,"unit1",entry.unit)
        or not attributeMatches(clicker,"type1","spell") or not secureGeometryMatches(clicker,x*scale,y*scale,w*scale,h*scale)
        or ((changed or moving or not mouseMatches(clicker,true)) and not secureMouse(clicker,true)) then clearReminderClick(clicker);return end
    clicker.bound=entry
end
local function createReminderClicker(visual,debuff,channel)
    local poison=channel or poison
    if type(RegisterStateDriver)~="function" or call(InCombatLockdown)~=false then return end
    local draft
    if debuff then draft=poison.clickerDraft else draft=clickerDraft end
    local b=draft or call(CreateFrame,"Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    if not b then return end
    if debuff then poison.clickerDraft=b else clickerDraft=b end -- Reuse an unarmed hidden draft if setup was refused.
    if not frameGetterMatches(b,"GetParent",UIParent,false) or not clearReminderClick(b) or not secureCall(b.SetFrameStrata,b,"HIGH")
        or not secureCall(b.SetFrameLevel,b,visual:GetFrameLevel()+3)
        or not (debuff and secureCall(b.RegisterForClicks,b,"LeftButtonUp")
            or not debuff and secureCall(b.RegisterForClicks,b,"LeftButtonUp","RightButtonUp"))
        or not secureAttribute(b,"useOnKeyDown",false) then return end
    local driverBody=[[
        if newstate == "locked" then
            self:SetAttribute("type1",nil)
            self:SetAttribute("spell1",nil)
            self:SetAttribute("unit1",nil)
            self:Hide()
        end
    ]]
    if not secureAttribute(b,"_onstate-nqtbuffcombat",driverBody)
        or not secureCall(RegisterStateDriver,b,"nqtbuffcombat","[combat] locked; free")
        or not attributeMatches(b,"state-nqtbuffcombat","free") then return end
    if not secureCall(b.SetScript,b,"PreClick",function(self,button)
        if button~="LeftButton" or call(InCombatLockdown)~=false then return end
        local before=self.bound
        if debuff then
            -- This click is only for the exact visible, confirmed recipient.
            -- Never republish a different target during the same mouse press.
            if not before or not before.poison or not entryCurrent(before)
                or not poison.iconReady(poison.frame) or not poison.labelReady(poison.frame,before)
                or not attributeMatches(self,"state-nqtbuffcombat","free")
                or not attributeMatches(self,"type1","spell")
                or not attributeMatches(self,"spell1",before.name)
                or not attributeMatches(self,"unit1",before.unit)
                or call(self.IsShown,self)~=true or not mouseMatches(self,true) or self.bound~=before then
                clearReminderClick(self);poison.interruptAlert()
            end
            return
        end
        if not entryCurrent(before) or before.poison then clearReminderClick(self);return end
        refreshBuffOnly()
        local after=self.bound
        -- A current physical click is for the displayed action, not a
        -- newly occupied party slot or different queued spell.
        if not after or before.unit~=after.unit or before.id~=after.id or before.identity~=after.identity
            or before.recipientName~=after.recipientName or before.recipientRealm~=after.recipientRealm
            or before.recipientGUID~=after.recipientGUID then clearReminderClick(self) end
    end) then return end
    if not secureCall(b.SetScript,b,"PostClick",function(self,button)
        local entry=self.bound
        if not debuff and button=="RightButton" and entry and AT.IsSmartBuffPaladin() and call(InCombatLockdown)==false then
            local name,realm=currentName(entry.unit)
            local identity,shown=nameKey(name,realm)
            -- Do not assign to a different character if the raid slot changed.
            if not identity or identity~=entry.identity or not eligible(entry.unit) then
                AT.RefreshSmartBuff()
                return
            end
            selectBlessing(self,"Blessing for "..shown,function(key)
                if not AT.SetSmartBuffAssignment(nil,shown,key) and AT.Say then
                    AT.Say("Could not save the blessing for "..shown..".")
                end
            end)
        end
    end) then return end
    if not secureCall(b.SetScript,b,"OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        if self.bound and self.bound.poison then
            GameTooltip:SetText(self.bound.name.." - "..self.bound.who)
            GameTooltip:AddLine("Left-click to cast on the named ally.")
        else GameTooltip:SetText("Click to cast") end
        if not debuff and AT.IsSmartBuffPaladin() then GameTooltip:AddLine("Right-click to assign this character's blessing.") end
        GameTooltip:Show()
    end) then return end
    if not secureCall(b.SetScript,b,"OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end) then return end
    if debuff then poison.clickerDraft=nil else clickerDraft=nil end
    return b
end
local idleMacro="# No buff to cast"

local recentAspect
local function aspectNow() return call(GetTime) or 0 end
local function aspectFromID(id)
    if type(id)~="number" then return end
    for _,key in ipairs({"hawk","beast","monkey","cheetah","pack"}) do
        for _,rank in ipairs(catalog[key].r) do
            if id==rank then return key end
        end
    end
end
local function travelAspect(key) return key=="cheetah" or key=="pack" end

local function hunterTravelActive(primary,primaryKey,cheetah,pack,snapshots)
    local age=recentAspect and aspectNow()-recentAspect.at or math.huge
    -- Spell success can precede the corresponding aura update by a frame.
    if recentAspect and age>=0 and age<.8 then return travelAspect(recentAspect.key) end
    local function owns(a,key)
        local source=safe(a.sourceUnit)
        if type(source)=="string" then
            return source=="player" or call(UnitIsUnit,source,"player")==true
        end
        if key=="pack" then
            -- Another Hunter's Pack can appear on us while our Hawk is active.
            return safe(a.isFromPlayerOrPlayerPet)==true
        end
        return true -- Hawk, Monkey and Cheetah are self-only.
    end
    local found
    local function seen(a,key)
        if not ordinary(a) or type(a)~="table" or not key or not owns(a,key) then return end
        if not found or travelAspect(key) then found=key end
    end
    local auras=C_UnitAuras
    if auras and auras.GetPlayerAuraBySpellID then
        for _,id in ipairs({5118,13159,primary and primary.id or 13165,13163,13161}) do
            if auraAllowed("ShouldSpellAuraBeSecret",id) then
                seen(call(auras.GetPlayerAuraBySpellID,id),aspectFromID(id))
            end
        end
    end
    if not found and auras and auras.GetAuraDataByIndex then
        local function inspect(a)
            if not ordinary(a) or type(a)~="table" then return end
            local key=aspectFromID(safe(a.spellId))
            local name=safe(a.name)
            if not key and type(name)=="string" then
                if pack and name==pack.name then key="pack"
                elseif cheetah and name==cheetah.name then key="cheetah"
                elseif primary and name==primary.name then key=primaryKey end
            end
            seen(a,key)
        end
        local complete=snapshots and snapshots.player
        if complete and type(complete.records)=="table" then
            -- Same synchronous refresh only: reuse the complete ordinary
            -- player snapshot used by the plan/melee reminder.
            for _,a in ipairs(complete.records) do inspect(a) end
        else
            -- An incomplete snapshot is not proof of the current aspect.
            -- Preserve the existing guarded native fallback.
            for i=1,80 do
                if not auraAllowed("ShouldUnitAuraIndexBeSecret","player",i,"HELPFUL") then break end
                local ok,a=pcall(auras.GetAuraDataByIndex,"player",i,"HELPFUL")
                if not ok or ordinary(a) and a==nil then break end
                inspect(a)
            end
        end
    end
    if found then return travelAspect(found) end
    if recentAspect and age>=0 and age<20 then return travelAspect(recentAspect.key) end
end
local function hunterMacro(snapshots)
    local primary,key=primaryHunterAspect()
    local monkey,cheetah,pack=spellFor("monkey"),spellFor("cheetah"),spellFor("pack")
    local clauses={}
    local function add(condition,spell)
        if spell then clauses[#clauses+1]="["..condition..",@player] !"..spell.name end
    end
    add("combat,mod:shift",monkey)
    add("combat",primary)
    local travel=hunterTravelActive(primary,key,cheetah,pack,snapshots)
    if travel then
        add("nocombat",primary)
    elseif travel==false then
        add("nocombat,group",pack)
        add("nocombat",cheetah or primary)
    elseif primary and (cheetah or pack) then
        -- If aura data is unavailable, let WoW advance a fixed sequence on
        -- successful manual casts. Combat remains on the native clauses above.
        local choices={}
        if pack then choices[#choices+1]="[group] !"..pack.name..",!"..primary.name end
        if cheetah then choices[#choices+1]="!"..cheetah.name..",!"..primary.name
        else choices[#choices+1]="!"..primary.name end
        if #clauses>0 then
            local fallback="#showtooltip\n/cast "..table.concat(clauses,";")..
                "\n/stopmacro [combat]\n/castsequence "..table.concat(choices,";")
            if #fallback<=236 then return fallback end
        end
        add("nocombat,group",pack)
        add("nocombat",cheetah or primary)
    else
        add("nocombat",cheetah or primary)
    end
    local command="#showtooltip\n/cast "..table.concat(clauses,"; ")
    if #clauses==0 then return idleMacro end
    if #command>236 then
        -- Keep one action per press even with long localized spell names.
        -- The 19-byte owned macro header and newline count toward WoW's limit.
        return primary and ("#showtooltip\n/cast [@player] !"..primary.name) or idleMacro
    end
    return command
end
local function hunterMeleeReminder(snapshots)
    if call(UnitAffectingCombat,"player")~=true or call(UnitAffectingCombat,"target")~=true
        or call(UnitIsUnit,"targettarget","player")~=true or call(UnitCanAttack,"player","target")~=true
        or call(UnitIsDeadOrGhost,"target")~=false then return end
    local function range(id)
        local v=call(C_Spell and C_Spell.IsSpellInRange,id,"target")
        if v==nil then
            local name=spellName(id)
            if name then v=call(IsSpellInRange,name,"target") end
        end
        return v==true or v==1
    end
    if not range(2973) and not range(2974) then return end
    local monkey=spellFor("monkey")
    if monkey and snapshots.player==nil then snapshots.player=auraSnapshot("player",true) or false end
    if monkey and hasAura(snapshots.player,monkey)==false then
        monkey.who="Shift + Smart Buff"
        return monkey
    end
end
local function body(entry,class,enabled,snapshots)
    if enabled and class=="HUNTER" then return hunterMacro(snapshots) end
    if not entry or not entry.unit or entry.poison then return idleMacro end
    return "#showtooltip\n/cast [@"..entry.unit..",help,nodead,nocombat] "..entry.name
end
-- The movable poison alert has its own combat-gated secure clicker.
-- The Smart Buff macro and its reminder never carry a cleanse.
function AT.GetSmartDebuffSize()
    local n=AT.db and safe(AT.db.smartDebuffSize)
    return type(n)=="number" and n==n and math.max(32,math.min(112,n)) or 56
end
function AT.SetSmartDebuffSize(n)
    if not AT.db or call(InCombatLockdown)~=false or not poison.enabled() or not poison.number(n) then return false end
    AT.db.smartDebuffSize=math.max(32,math.min(112,n))
    AT.RefreshSmartBuff()
    return true
end
function AT.IsSmartDebuffPreview() return channels[1].preview==true end
function AT.SetSmartDebuffPreview(state)
    if call(InCombatLockdown)~=false or not poison.enabled() then return false end
    for _,slot in ipairs(channels) do
        if not state and slot.frame and slot.frame.moving then slot.frame.finishDrag() end
        slot.preview=state==true and slot.displaySpell()~=nil
    end
    AT.RefreshSmartBuff()
    return true
end
local function bindDispelArt(poison)
function poison.position(f)
    local p=AT.db and safe(AT.db.smartDebuffPosition)
    f:ClearAllPoints()
    if type(p)=="table" and type(safe(p.x))=="number" and type(safe(p.y))=="number"
        and p.x==p.x and p.y==p.y and math.abs(p.x)<10000 and math.abs(p.y)<10000 then
        f:SetPoint("CENTER",UIParent,"CENTER",p.x,p.y)
    else f:SetPoint("CENTER",UIParent,"CENTER",0,-160) end
end
-- Every surface below is NQT-owned. Ordinary positive readbacks repair
-- missing native art/opacity through the existing reminder refresh; an
-- opaque or denied getter never authorizes a visual or secure write.
function poison.visualMember(obj,key)
    if not ordinary(obj) or (type(obj)~="table" and type(obj)~="userdata") then return false end
    local ok,fn=pcall(poison.readField,obj,key)
    return ok and ordinary(fn),fn
end
function poison.visualRead(obj,key)
    local known,fn=poison.visualMember(obj,key)
    if not known then return nil,false,false end
    if fn==nil then return nil,false,true end
    if type(fn)~="function" then return nil,false,false end
    local ok,v=pcall(fn,obj)
    if ok and ordinary(v) then return v,true,false end
    return nil,false,false
end
function poison.ownsVisual(f,obj)
    return ordinary(f) and f~=nil and ordinary(obj) and obj~=nil
        and frameGetterMatches(f,"GetParent",UIParent,false)
        and frameGetterMatches(f,"IsForbidden",false,false)
        and frameGetterMatches(f,"IsProtected",false,true)
        and frameGetterMatches(f,"CanBeAccessedInContext",true,true)
        and (obj==f or frameGetterMatches(obj,"GetParent",f,false)
            and frameGetterMatches(obj,"IsForbidden",false,false)
            and frameGetterMatches(obj,"IsProtected",false,true)
            and frameGetterMatches(obj,"CanBeAccessedInContext",true,true))
end
function poison.visualWrite(f,obj,key,...)
    if not poison.ownsVisual(f,obj) then return false end
    local known,fn=poison.visualMember(obj,key)
    if not known or type(fn)~="function" then return false end
    local ok,v=pcall(fn,obj,...)
    return ok and ordinary(v) and v~=false
end
function poison.visualLease(f,key,obj,want)
    f.visualReceipts=f.visualReceipts or {}
    local row=f.visualReceipts[key]
    if not row or row.obj~=obj or row.want~=want then
        row={obj=obj,want=want};f.visualReceipts[key]=row
    end
    return row
end
function poison.visualDue(row)
    local now=call(GetTime)
    return not row.failed or poison.number(now) and (not row.at or now<row.at or now>=row.at+.5)
end
function poison.sameVisual(a,b)
    if type(a)=="number" and type(b)=="number" then return a==a and math.abs(a-b)<.001 end
    return a==b
end
function poison.visualProperty(f,key,obj,reader,writer,want)
    if not poison.ownsVisual(f,obj) then return false end
    local value,known,absent=poison.visualRead(obj,reader)
    local row=poison.visualLease(f,key,obj,want)
    if known and poison.sameVisual(value,want) then row.ready=true;row.failed=nil;return true end
    if not known and not absent then return false end
    if absent and row.ready then return true end
    if not poison.visualDue(row) then return false end
    local wrote=poison.visualWrite(f,obj,writer,want)
    local after,readback,legacy=poison.visualRead(obj,reader)
    row.ready=wrote and (readback and poison.sameVisual(after,want) or legacy)
    row.failed=not row.ready;row.at=call(GetTime)
    return row.ready
end
-- Show the original icon of the verified action.
poison.glowAtlas="ui-debuff-border-poison-noicon"
function poison.cureIconAsset(id)
    if not id then return end
    local api=C_Spell
    if not ordinary(api) or type(api)~="table" then return end
    local texture=poison.field(api,"GetSpellTexture")
    local _,original=call(texture,id)
    if not ordinary(C_Spell) or C_Spell~=api or poison.field(api,"GetSpellTexture")~=texture then return end
    if poison.number(original) and original>0 and original%1==0 then return original end
    local getInfo=poison.field(api,"GetSpellInfo")
    local info=call(getInfo,id)
    if not ordinary(C_Spell) or C_Spell~=api or poison.field(api,"GetSpellInfo")~=getInfo
        or not ordinary(info) or type(info)~="table" or poison.field(info,"spellID")~=id then return end
    original=poison.field(info,"originalIconID")
    if poison.number(original) and original>0 and original%1==0 then return original end
end
function poison.artReceipt(f,slot)
    local obj=f[slot]
    if not poison.ownsVisual(f,obj) then return nil end
    local atlas,known,absent=poison.visualRead(obj,"GetAtlas")
    if slot=="glow" and known and atlas==poison.glowAtlas then return true end
    if not known and not absent then return nil end
    local texture,readable=poison.visualRead(obj,"GetTexture")
    if not readable then return nil end
    return slot=="icon" and (absent or atlas==nil or atlas=="") and f.iconAsset~=nil and texture==f.iconAsset or false
end
function poison.ensureArt(f,slot)
    local obj=f[slot]
    local receipt=poison.artReceipt(f,slot)
    if receipt~=false then return receipt==true end
    local row=poison.visualLease(f,"asset-"..slot,obj,slot)
    if not poison.visualDue(row) then return false end
    if slot=="icon" then
        local asset=f.iconAsset or poison.cureIconAsset(f.iconSpell)
        if asset then
            local wrote=poison.visualWrite(f,obj,"SetTexture",asset)
            local actual,known=poison.visualRead(obj,"GetTexture")
            if wrote and known and actual==asset then f.iconAsset=asset end
            receipt=poison.artReceipt(f,slot)
        end
    else
        poison.visualWrite(f,obj,"SetAtlas",poison.glowAtlas,false)
        receipt=poison.artReceipt(f,slot)
    end
    row.ready=receipt==true;row.failed=not row.ready;row.at=call(GetTime)
    return row.ready
end
-- An exact texture/text receipt is not drawable with no ordinary anchor.
-- Current regions expose GetNumPoints/GetPoint; an older absent count
-- requires an accepted exact owned layout, never a refused/opaque read.
function poison.layoutReceipt(f,slot)
    local obj=f[slot]
    if not poison.ownsVisual(f,obj) then return nil end
    local count,known,absent=poison.visualRead(obj,"GetNumPoints")
    if absent then
        local row=f.visualReceipts and f.visualReceipts["layout-"..slot]
        return row~=nil and row.obj==obj and row.ready==true,true
    end
    if not known or not poison.number(count) or count%1~=0 then return nil end
    local two=slot=="icon" or slot=="glow"
    if count~=(two and 2 or 1) then return false end
    local readable,get=poison.visualMember(obj,"GetPoint")
    if not readable or type(get)~="function" then return nil end
    local top,bottom=false,false
    for i=1,count do
        local ok,point,relative,relativePoint,x,y=pcall(get,obj,i)
        if not ok or not ordinary(point) or not ordinary(relative) or not ordinary(relativePoint)
            or not ordinary(x) or not ordinary(y) or type(point)~="string" or type(relativePoint)~="string"
            or type(x)~="number" or type(y)~="number" then return nil end
        if two then
            local inset=slot=="icon" and 5 or 0
            if relative~=f or point~=relativePoint then return false end
            if point=="TOPLEFT" and not top and poison.sameVisual(x,inset) and poison.sameVisual(y,-inset) then top=true
            elseif point=="BOTTOMRIGHT" and not bottom and poison.sameVisual(x,-inset) and poison.sameVisual(y,inset) then bottom=true
            else return false end
        elseif slot=="label" then
            return point=="RIGHT" and relative==f and relativePoint=="LEFT"
                and poison.sameVisual(x,-8) and poison.sameVisual(y,3)
        else
            return point=="TOPLEFT" and relative==f.label and relativePoint=="BOTTOMLEFT" and poison.sameVisual(x,0) and poison.sameVisual(y,-3)
        end
    end
    return top and bottom
end
function poison.ensureLayout(f,slot)
    local obj=f[slot]
    local receipt=poison.layoutReceipt(f,slot)
    if receipt~=false then return receipt==true end
    if slot=="status" and not poison.ownsVisual(f,f.label) then return false end
    local row=poison.visualLease(f,"layout-"..slot,obj,slot)
    if not poison.visualDue(row) then return false end
    local wrote=poison.visualWrite(f,obj,"ClearAllPoints")
    if wrote then
        if slot=="icon" then
            wrote=poison.visualWrite(f,obj,"SetPoint","TOPLEFT",f,"TOPLEFT",5,-5)
                and poison.visualWrite(f,obj,"SetPoint","BOTTOMRIGHT",f,"BOTTOMRIGHT",-5,5)
        elseif slot=="glow" then wrote=poison.visualWrite(f,obj,"SetAllPoints",f)
        elseif slot=="label" then
            wrote=poison.visualWrite(f,obj,"SetPoint","RIGHT",f,"LEFT",-8,3)
        else wrote=poison.visualWrite(f,obj,"SetPoint","TOPLEFT",f.label,"BOTTOMLEFT",0,-3) end
    end
    local after,legacy=poison.layoutReceipt(f,slot)
    row.ready=wrote and (after==true or legacy)
    row.failed=not row.ready;row.at=call(GetTime)
    return row.ready
end
function poison.ensureShown(f,slot)
    local obj=f[slot]
    if not poison.ownsVisual(f,obj) then return end
    local shown,known=poison.visualRead(obj,"IsShown")
    local key=slot.."Shown"
    if known and shown==false then
        local row=poison.visualLease(f,key,obj,true)
        if poison.visualDue(row) then
            local wrote=poison.visualWrite(f,obj,"Show")
            local value,readback=poison.visualRead(obj,"IsShown")
            row.ready=wrote and readback and value==true
            row.failed=not row.ready;row.at=call(GetTime)
        end
    elseif known and shown==true and f.visualReceipts then f.visualReceipts[key]=nil end
end
-- Three concentric bands on the nonsecure alert. No proc template,
-- animation timer, button hooks or writes to a secure relative.
function poison.halo(f,on,prime)
    if not f.halo and (on or prime) then
        f.halo={}
        local function edge(a,b,x,y,u,v,r,g,blue,alpha)
            local t=call(f.CreateTexture,f,nil,"OVERLAY")
            if not poison.ownsVisual(f,t) then return end
            poison.visualWrite(f,t,"Hide")
            if poison.visualWrite(f,t,"SetColorTexture",r,g,blue,alpha)
                and poison.visualWrite(f,t,"SetPoint","TOPLEFT",f,a,x,y)
                and poison.visualWrite(f,t,"SetPoint","BOTTOMRIGHT",f,b,u,v) then
                f.halo[#f.halo+1]=t
            end
        end
        local function band(i,o,g,b,a)
            edge("TOPLEFT","TOPRIGHT",-o,o,o,i,1,g,b,a)
            edge("BOTTOMLEFT","BOTTOMRIGHT",-o,-i,o,-o,1,g,b,a)
            edge("TOPLEFT","BOTTOMLEFT",-o,i,-i,-i,1,g,b,a)
            edge("TOPRIGHT","BOTTOMRIGHT",i,i,o,-i,1,g,b,a)
        end
        band(0,3,1,.65,1)
        band(3,6,.75,.04,.86)
        band(6,10,.52,.02,.36)
    end
    if f.halo and f.haloOn~=on then
        f.haloOn=on
        for _,t in ipairs(f.halo) do
            if not poison.visualWrite(f,t,on and "Show" or "Hide") then f.haloOn=nil end
        end
    end
end
function poison.paintOpacity(f,glowing,showCore)
    poison.halo(f,glowing and not poison.preview)
    poison.visualProperty(f,"iconAlpha",f.icon,"GetAlpha","SetAlpha",glowing and 1 or .4)
    poison.visualProperty(f,"iconDesaturation",f.icon,"IsDesaturated","SetDesaturated",not glowing)
    poison.visualProperty(f,"glowAlpha",f.glow,"GetAlpha","SetAlpha",glowing and 1 or 0)
    if showCore then
        poison.ensureShown(f,"icon")
        if glowing then poison.ensureShown(f,"glow") end
    end
end
-- The secure click must name the actual current recipient visibly.
-- If an ordinary label update is refused, hide just the owned stale
-- text; if that cannot be proven, hide the owned alert instead. The
-- independently validated physical Smart Buff macro is unaffected.
function poison.ensureLabel(f,want)
    local label=f.label
    if not poison.ownsVisual(f,label) then return false end
    poison.visualProperty(f,"labelText",label,"GetText","SetText",want)
    local text,known=poison.visualRead(label,"GetText")
    if known and text==want then
        if want~="" then poison.ensureShown(f,"label") end
        return true
    end
    local shown,readable=poison.visualRead(label,"IsShown")
    if readable and shown==false then return true end
    if readable and shown==true then
        local row=poison.visualLease(f,"staleLabelHidden",label,want)
        if poison.visualDue(row) then
            local wrote=poison.visualWrite(f,label,"Hide")
            local value,readback=poison.visualRead(label,"IsShown")
            row.ready=wrote and readback and value==false
            row.failed=not row.ready;row.at=call(GetTime)
            return row.ready
        end
    end
    return false
end
function poison.labelReady(f,entry)
    if not ordinary(entry) or type(entry)~="table" or type(entry.who)~="string" or entry.who==""
        or not f or not poison.ownsVisual(f,f.label) then return false end
    local text,known=poison.visualRead(f.label,"GetText")
    return known and text==entry.who and poison.layoutReceipt(f,"label")==true and frameGetterMatches(f,"IsShown",true,false)
        and frameGetterMatches(f.label,"IsShown",true,false)
        and frameGetterMatches(f.label,"IsVisible",true,false)
end
function poison.iconReady(f)
    if not f or poison.artReceipt(f,"icon")~=true or poison.layoutReceipt(f,"icon")~=true then return false end
    local alpha,known,absent=poison.visualRead(f.icon,"GetAlpha")
    local row=f.visualReceipts and f.visualReceipts.iconAlpha
    return (known and poison.number(alpha) and alpha>0 or absent and row and row.obj==f.icon and row.ready and row.want>0)
        and frameGetterMatches(f.icon,"IsShown",true,false)
        and frameGetterMatches(f.icon,"IsVisible",true,false)
end
function poison.create()
    local f=poison.draft or CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    if not ordinary(f) or not f then return end
    poison.draft=f
    f:Hide();f:SetFrameStrata("HIGH");f:SetClampedToScreen(true);f:SetMovable(true)
    f:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Tooltips/UI-Tooltip-Border",
        edgeSize=12,insets={left=2,right=2,top=2,bottom=2}})
    f:SetBackdropColor(.06,.09,.06,.94)
    if not ordinary(f.icon) then f.icon=nil end
    if not f.icon then
        local icon=call(f.CreateTexture,f,nil,"ARTWORK")
        if not poison.ownsVisual(f,icon) then return end
        f.icon=icon
    end
    if not poison.ownsVisual(f,f.icon) then return end
    f.icon:SetTexCoord(.07,.93,.07,.93)
    -- The stock poison atlas/border are retried only with ordinary owned
    -- texture readbacks. Never retain an opaque constructor result.
    if not ordinary(f.glow) then f.glow=nil end
    if not f.glow then
        local glow=call(f.CreateTexture,f,nil,"OVERLAY")
        if not poison.ownsVisual(f,glow) then return end
        f.glow=glow
    end
    if not poison.ownsVisual(f,f.glow) then return end
    poison.visualWrite(f,f.glow,"SetAlpha",0)
    if not ordinary(f.label) then f.label=nil end
    if not f.label then
        local label=call(f.CreateFontString,f,nil,"OVERLAY","GameFontNormal")
        if not poison.ownsVisual(f,label) then return end
        f.label=label
    end
    if not poison.ownsVisual(f,f.label) then return end
    f.label:SetJustifyH("LEFT")
    if not ordinary(f.status) then f.status=nil end
    if not f.status then
        local status=call(f.CreateFontString,f,nil,"OVERLAY","GameFontHighlightSmall")
        if not poison.ownsVisual(f,status) then return end
        f.status=status
    end
    if not poison.ownsVisual(f,f.status) then return end
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function()
        if poison.preview and call(InCombatLockdown)==false then f.moving=true;f:StartMoving() end
    end)
    f.finishDrag=function()
        if not f.moving then return end
        f:StopMovingOrSizing();f.moving=nil
        if call(InCombatLockdown)~=false or not poison.enabled() then return end
        local x,y=call(f.GetCenter,f);local a,b=call(UIParent.GetCenter,UIParent)
        if type(x)=="number" and type(y)=="number" and type(a)=="number" and type(b)=="number" then
            AT.db.smartDebuffPosition={x=x-a,y=y-b}
        end
        poison.position(f)
    end
    f:SetScript("OnDragStop",f.finishDrag)
    f:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("Smart Debuff")
        GameTooltip:AddLine("Drag to move. Click Done Moving before using Smart Debuff.",1,1,1,true)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave",function(self)if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
    f.size=AT.GetSmartDebuffSize();f:SetSize(f.size,f.size)
    poison.position(f);poison.draft=nil
    return f
end
function poison.prepare(notice,entry,idle,prime)
    if not poison.enabled() or not poison.ownerPresent() or not notice and not poison.preview and not idle then
        if not poison.enabled() or not poison.ownerPresent() then poison.preview=nil end
        if poison.frame and poison.ownsVisual(poison.frame,poison.frame) then
            local f=poison.frame
            poison.ensureLabel(f,"")
            poison.visualProperty(f,"statusText",f.status,"GetText","SetText","")
            poison.paintOpacity(f,false,false);f.glowing=nil
            poison.visualWrite(f,f,"EnableMouse",false);poison.visualWrite(f,f,"SetShown",false)
        end
        return
    end
    if not poison.frame then
        local ok,f=pcall(poison.create)
        if ok and ordinary(f) and f then poison.frame=f end
    end
    local f=poison.frame
    if not f or not poison.ownsVisual(f,f) then return end
    local size=AT.GetSmartDebuffSize()
    if not f.moving and call(InCombatLockdown)==false and poison.ownsVisual(f,f) then
        local w,h=call(f.GetSize,f)
        if poison.number(w) and poison.number(h) then
            local row=poison.visualLease(f,"size",f,size)
            if not poison.sameVisual(w,size) or not poison.sameVisual(h,size) then
                if poison.visualDue(row) then
                    local wrote=poison.visualWrite(f,f,"SetSize",size,size)
                    w,h=call(f.GetSize,f)
                    row.ready=wrote and poison.sameVisual(w,size) and poison.sameVisual(h,size)
                    row.failed=not row.ready;row.at=call(GetTime)
                end
            else row.ready=true;row.failed=nil end
            if row.ready and f.size~=size then f.size=size;poison.position(f) end
        end
    end
    local chosen=entry or poison.displaySpell()
    if not chosen then return end
    local wanted=chosen.id
    if f.iconSpell~=wanted then
        f.iconSpell=wanted;f.iconAsset=nil
        if f.visualReceipts then f.visualReceipts["asset-icon"]=nil end
    end
    poison.ensureLayout(f,"icon");poison.ensureLayout(f,"glow")
    poison.ensureLayout(f,"label");poison.ensureLayout(f,"status")
    poison.ensureArt(f,"icon");poison.ensureArt(f,"glow")
    if prime then poison.halo(f,false,true) end
    poison.paintOpacity(f,notice~=nil,true)
    local name=not poison.preview and notice and notice.name or ""
    local safeSurface=poison.ensureLabel(f,name)
    poison.visualProperty(f,"frameShown",f,"IsShown","SetShown",safeSurface and not prime)
    return f
end
function poison.draw(notice,entry,armed,hint)
    notice=(hint or armed) and notice or nil
    poison.lastNotice=notice
    local glowing=notice~=nil
    local other=hint and notice and entry and poison.manualReady and entry.id~=poison.manualID
    local f=poison.prepare(notice,other and {id=poison.manualID} or entry)
    if not f then return end
    if f.glowing~=glowing then
        f.glowing=glowing
        if glowing then f:SetBackdropBorderColor(.32,1,.25,1) else f:SetBackdropBorderColor(.25,.30,.25,.9) end
    end
    local status=poison.preview and "Drag, then Done Moving" or ""
    if other then
        status="Needs "..entry.name.." / Left-click: "..poison.manualReady
    elseif hint and notice and poison.manualReady and call(InCombatLockdown)==false then
        status="Dispel available"
    elseif hint and notice and not poison.manualReady then
        status="Use "..entry.name.." from your spellbook"
    end
    poison.visualProperty(f,"statusText",f.status,"GetText","SetText",status)
    local mouse=poison.preview==true or not (armed or hint)
    if call(f.IsMouseEnabled,f)~=mouse then poison.visualWrite(f,f,"EnableMouse",mouse) end
end

-- Restriction-state notifications can be synchronous while the native enum
-- is activating. Do not refresh native watches/auras/secure state in that
-- callback; retire only our ordinary pixels and let the existing timer
-- reconcile after dispatch. A physical click independently revalidates.
function poison.interruptAlert()
    poison.lastNotice=nil
    local f=poison.frame
    if not f or not poison.ownsVisual(f,f) then return end
    f.glowing=nil
    poison.ensureLabel(f,"")
    poison.visualProperty(f,"statusText",f.status,"GetText","SetText","")
    poison.visualWrite(f,f,"EnableMouse",false);poison.visualWrite(f,f,"SetShown",false)
    poison.paintOpacity(f,false,false)
    f:SetBackdropBorderColor(.25,.30,.25,.9)
end

end -- bindDispelArt

local reminderTicker,callbackGen,watching= nil,0,{}
local function watchState(event)
    local fn=watcher.IsEventRegistered
    if not ordinary(fn) then return nil,true end
    if type(fn)~="function" then return nil,false end
    local ok,value=pcall(fn,watcher,event)
    if ok and ordinary(value) and type(value)=="boolean" then return value,true end
    return nil,true
end
local watchRetry={}
local function watchWrite(fn,event,want)
    if not ordinary(fn) or type(fn)~="function" then return false end
    local now=call(GetTime);local pending=watchRetry[event]
    if pending and pending.want==want and (type(now)~="number" or not pending.at or now<pending.at) then return false end
    local ok,value=pcall(fn,watcher,event)
    local observed,hasReadback=watchState(event)
    if hasReadback and observed==want or not hasReadback and ok and ordinary(value) and value~=false then
        watchRetry[event]=nil;return true
    end
    watchRetry[event]={want=want,at=type(now)=="number" and now+.5 or nil}
    return false
end
local watcherScript,watcherScriptRetry
local function syncBuffScript(wanted)
    local function state()
        local method=watcher.GetScript
        if not ordinary(method) then return nil,true,false end
        if type(method)~="function" then return nil,false end
        local ok,value=pcall(method,watcher,"OnEvent")
        if ok and ordinary(value) then return value,true,true end
        return nil,true,false
    end
    local observed,has,known=state()
    if has and known and observed==wanted or not has and watcherScript==wanted then
        watcherScript=wanted;watcherScriptRetry=nil;return
    end
    local now=call(GetTime);local pending=watcherScriptRetry
    if pending and pending.want==wanted and (type(now)~="number" or not pending.at or now<pending.at) then return end
    local ok,value=pcall(watcher.SetScript,watcher,"OnEvent",wanted)
    observed,has,known=state()
    if has and known and observed==wanted or not has and ok and ordinary(value) and value~=false then
        watcherScript=wanted;watcherScriptRetry=nil
    else watcherScriptRetry={want=wanted,at=type(now)=="number" and now+.5 or nil} end
end
local function refreshBuffWatch(reminders,hunter,restore,debuff)
    if not watcher then return end
    watcherRestore=restore==true
    syncBuffScript((reminders or hunter or restore) and watcherHandler or nil)
    local wanted={
        PLAYER_ENTERING_WORLD=reminders or hunter, PLAYER_DEAD=hunter or debuff, PLAYER_ALIVE=debuff, PLAYER_UNGHOST=debuff, SPELLS_CHANGED=reminders or hunter,
        GROUP_ROSTER_UPDATE=reminders or hunter, UNIT_AURA=reminders or hunter,
        UNIT_SPELLCAST_SUCCEEDED=hunter, PLAYER_REGEN_ENABLED=reminders or hunter or restore,
        PLAYER_TARGET_CHANGED=reminders and hunter or debuff and call(InCombatLockdown)==true,
        UNIT_FLAGS=debuff and call(InCombatLockdown)==true, UNIT_FACTION=debuff and call(InCombatLockdown)==true,
        UNIT_TARGET=reminders and hunter,
        PLAYER_REGEN_DISABLED=reminders, UNIT_CONNECTION=reminders, UPDATE_INVENTORY_ALERTS=reminders,
        UNIT_INVENTORY_CHANGED=reminders, BAG_UPDATE_DELAYED=reminders, PLAYER_EQUIPMENT_CHANGED=reminders,
        SPELL_UPDATE_COOLDOWN=debuff, SPELL_UPDATE_USABLE=debuff, UNIT_POWER_UPDATE=debuff,
        ADDON_RESTRICTION_STATE_CHANGED=debuff,
    }
    for event,want in pairs(wanted) do
        local observed,hasReadback=watchState(event)
        if want then
            if observed==true then watching[event]=true;watchRetry[event]=nil
            elseif hasReadback or watching[event]~=true then
                -- Keep uncertain native registrations retryable through the
                -- existing event/refresh path; do not add a repair ticker.
                watching[event]="pending"
                if watchWrite(watcher.RegisterEvent,event,true) then watching[event]=true end
            end
        elseif observed==false then watching[event]=nil;watchRetry[event]=nil
        elseif observed==true or watching[event] then
            watching[event]="pending"
            if watchWrite(watcher.UnregisterEvent,event,false) then watching[event]=nil end
        end
    end
    if reminders and not reminderTicker and C_Timer and type(C_Timer.NewTicker)=="function" then
        local ticket={}
        reminderTicker=ticket
        local ok,handle=pcall(C_Timer.NewTicker,2,function()
            if reminderTicker==ticket and ticket.handle then
                if (publication.owner or publication.profile or publication.orphaned or channels[1].owner) and not poison.ownerPresent() then AT.RefreshSmartBuff()
                elseif ordinary(AT.db) and type(AT.db)=="table" and AT.db.enabled~=false
                    and (AT.db.smartBuffEnabled==true or poison.enabled()) then AT.RefreshSmartBuff() end
            end
        end)
        local valid,canCancel=pcall(function()
            return ok and ordinary(handle) and handle and type(handle.Cancel)=="function"
        end)
        if reminderTicker==ticket and valid and canCancel then ticket.handle=handle
        else
            if reminderTicker==ticket then reminderTicker=nil end
            if valid and canCancel then pcall(handle.Cancel,handle) end
        end
    elseif not reminders and reminderTicker then
        local ticket=reminderTicker;reminderTicker=nil
        if ticket.handle then pcall(ticket.handle.Cancel,ticket.handle) end
    end
    if not reminders and not hunter and queued then callbackGen=callbackGen+1;queued=nil end
end
-- Native macro writes can synchronously dispatch a refresh. Coalesce
-- those requests until the edit/readback finishes; a nested attempt must
-- never rely on the pre-edit cache or enter another native edit recursively.
local function retireBuffAction()
    local owner,profile=AT.char,AT.db
    syncedBody=nil;nextAction=nil
    publication.busy=true;publication.pending=nil
    local ok,synced=pcall(function()
        if call(InCombatLockdown)~=false then return false end
        if clicker then clearReminderClick(clicker) end
        if call(InCombatLockdown)~=false or type(AT.SyncSmartBuffAction)~="function" then return false end
        return AT.SyncSmartBuffAction(idleMacro,false)
    end)
    publication.busy=nil;publication.pending=nil
    if ok and synced and owner==AT.char and profile==AT.db then syncedBody=idleMacro end
    if not poison.ownerPresent() then
        preview=nil;publication.orphaned=true
        publication.orphanLocked=call(InCombatLockdown)~=false
        local now=call(GetTime)
        publication.orphanRetryAt=poison.number(now) and now+2 or nil
        if overlay and overlay.isMoving then overlay:StopMovingOrSizing();overlay.isMoving=nil end
    end
    draw(nil)
end
local function refreshBuffAction()
    if not poison.ownerPresent() then
        if publication.owner or publication.profile or publication.orphaned then
            local unlocked=call(InCombatLockdown)==false
            local now=call(GetTime)
            local retry=unlocked and syncedBody~=idleMacro and (publication.orphanLocked
                or poison.number(now) and (not publication.orphanRetryAt or now>=publication.orphanRetryAt))
            if not publication.orphaned or retry then retireBuffAction() end
        end
        return
    end
    local owner,profile=AT.char,AT.db
    if publication.orphaned or publication.owner~=owner or publication.profile~=profile then
        publication.orphaned=nil;publication.orphanLocked=nil;publication.orphanRetryAt=nil;syncedBody=nil
        publication.owner,publication.profile=owner,profile
    end
    local enabled=AT.db.enabled~=false and AT.db.smartBuffEnabled==true
    local class=shortClass()
    local hunter=AT.db.enabled~=false and class=="HUNTER"
    local fighting=call(InCombatLockdown)~=false
    refreshBuffWatch(enabled or poison.enabled(),hunter,fighting and (syncedBody~=nil or clicker~=nil or channels[1].manual~=nil or channels[1].clicker~=nil),poison.enabled())
    local snapshots={}
    -- Helpful planning is identical whether the separate poison alert is on or off.
    local normalGuard,mapGuard
    local normalContext=enabled
    if enabled and class=="DRUID"
        and call(poison.field(C_Secrets,"HasSecretRestrictions"))~=false and not restrictionsClear() then
        local proof=helpfulPolicy.mapProof()
        if proof then
            mapGuard=helpfulPolicy.mapGuard(proof);normalGuard=mapGuard
        else normalContext=false end
    end
    local plan=normalContext and makePlan(class,snapshots,normalGuard,mapGuard) or nil
    if mapGuard and plan and plan[1] then
        local planned=plan[1]
        normalGuard=function()return mapGuard(planned.unit) end
    end
    if normalGuard and not normalGuard() then plan=nil end
    local melee=enabled and class=="HUNTER" and hunterMeleeReminder(snapshots)
    if melee then plan={melee} end
    nextAction=plan and plan[1]
    if not overlay and (preview or plan and plan[1]) and createOverlay then
        local ok,created=pcall(createOverlay)
        if ok and ordinary(created) and created then overlay=created end
    end
    draw(plan)
    if fighting then return end
    if owner~=AT.char or profile~=AT.db then return retireBuffAction() end
    if overlay and enabled and nextAction and nextAction.unit and nextAction.id and not preview and not clicker then
        clicker=createReminderClicker(overlay,false)
    end
    updateReminderClick(clicker,nextAction,false)
    if publication.pending then return end
    if normalGuard and not normalGuard() then
        if clicker then clearReminderClick(clicker) end
        nextAction=nil;draw(nil)
    end
    local command=body(nextAction,class,AT.db.enabled~=false,snapshots)
    if AT.SyncSmartBuffAction and syncedBody~=command then
        syncedBody=nil
        if AT.SyncSmartBuffAction(command,false) and owner==AT.char and profile==AT.db then syncedBody=command end
        if owner~=AT.char or profile~=AT.db or normalGuard and command~=idleMacro and not normalGuard() then retireBuffAction() end
    end
end
-- Optional party actions. Use the player spellbook only. No recipient,
-- pet bar slot, aura scan, macro, target swap or automatic totem selection.
function AT.HasShamanDispelControls()
    return shortClass()=="SHAMAN"
end
function AT.SetSmartDebuffWaterTotems(value)
    if not ordinary(value) or type(value)~="boolean" or not poison.ownerPresent()
        or not AT.HasShamanDispelControls() or call(InCombatLockdown)~=false then return false end
    AT.db.smartDebuffWaterTotems=value
    AT.RefreshSmartBuff()
    return true
end
function poison.waterSpell(id)
    if not poison.ownerPresent() or not poison.enabled() or shortClass()~="SHAMAN"
        or safe(AT.db.smartDebuffWaterTotems)~=true then return end
    local version,build=call(GetBuildInfo)
    local book,api=C_SpellBook,C_Spell
    local bank=poison.field(poison.field(Enum,"SpellBookSpellBank"),"Player")
    if version~="1.60.1" or (build~="71619" and build~=71619) or not poison.number(bank)
        or call(poison.field(book,"IsSpellKnown"),id,bank)~=true
        or call(poison.field(book,"IsSpellInSpellBook"),id,bank,false)~=true
        or call(poison.field(api,"IsSpellPassive"),id)~=false
        or poison.field(call(poison.field(api,"GetSpellInfo"),id),"spellID")~=id then return end
    local name=spellName(id)
    local icon=call(poison.field(api,"GetSpellTexture"),id)
    if type(name)=="string" and #name>0 and ordinary(C_SpellBook) and book==C_SpellBook
        and ordinary(C_Spell) and api==C_Spell then return {id=id,name=name,icon=icon} end
end
-- A character can select a fixed left-click spell before combat.
-- Named direct alerts retain their exact out-of-combat action.
function poison.choice(slot,advance)
    if not slot or not poison.ownerPresent() or not poison.enabled() then return end
    local saved=poison.field(AT.char,"smartDebuffLeft")
    local a,b=slot.spell(),slot.other.spell()
    local c,d=poison.waterSpell(8166),poison.waterSpell(8170)
    local first=a or b or c or d
    if not first then return end
    local chosen=a and a.id==saved and a or b and b.id==saved and b
        or c and c.id==saved and c or d and d.id==saved and d or first
    if advance then
        if chosen==a then return b or c or d or first end
        if chosen==b then return c or d or first end
        if chosen==c then return d or first end
        return first
    end
    return chosen
end
function AT.GetSmartDebuffLeft()
    local slot=channels[1]
    return slot and slot.manualReady
end
function AT.CycleSmartDebuffLeft()
    if call(InCombatLockdown)~=false then return end
    local owner=AT.char
    local chosen=poison.choice(channels[1],true)
    if not chosen or not poison.ownerPresent() or owner~=AT.char or call(InCombatLockdown)~=false then return end
    owner.smartDebuffLeft=chosen.id
    AT.RefreshSmartBuff()
end
local function bindDispelControls(poison)
function poison.displaySpell()
    local first,second=poison.spell(),poison.other.spell()
    if first then return first,second end
    return second or poison.waterSpell(8166) or poison.waterSpell(8170)
end
local function retireDebuff()
    poison.interruptAlert()
    if poison.clicker and call(InCombatLockdown)==false then clearReminderClick(poison.clicker) end
end
-- Never bind combat actions to the alert recipient. The player selects
-- a friendly target for direct spells and the client decides cast legality.
function poison.manualTarget()
    if call(InCombatLockdown)~=false then return end
    local b=poison.manual
    local spell=poison.choice(poison)
    local direct=spell and spell.spec~=nil
    local x,y=0,-160
    local p=spell and safe(AT.db.smartDebuffPosition)
    if type(p)=="table" and type(safe(p.x))=="number" and type(safe(p.y))=="number"
        and math.abs(p.x)<10000 and math.abs(p.y)<10000 then x,y=p.x,p.y end
    local size=AT.GetSmartDebuffSize()
    local art=spell and (poison.cureIconAsset(spell.id) or spell.icon)
    if not poison.number(art) or art<=0 or art%1~=0 then spell=nil end
    -- Keep the manual action below the HIGH reminder and its exact
    -- out-of-combat clicker. Moving the preview hides the old hitbox.
    local driver=poison.preview and "[combat] show; hide" or "show"
    if poison.driver==driver and b and poison.manualReady and spell and poison.manualReady==spell.name
        and poison.manualID==spell.id
        and poison.manualX==x and poison.manualY==y and poison.manualSize==size and poison.manualArt==art then return end
    if not spell and not poison.driver and not poison.manualReady then return end
    poison.manualReady,poison.manualID=nil,nil
    if not b and spell and type(RegisterStateDriver)=="function" then
        b=call(CreateFrame,"Button",nil,UIParent,"SecureActionButtonTemplate,BackdropTemplate")
        poison.manual=b
    end
    if not b or not frameGetterMatches(b,"IsForbidden",false,false)
        or not frameGetterMatches(b,"GetParent",UIParent,false) then return end
    if not secureCall(b.Hide,b) or not secureAttribute(b,"type1",nil)
        or not secureAttribute(b,"type-cleanse",nil)
        or not secureAttribute(b,"macrotext1",nil) then return end
    if poison.driver then
        if not secureCall(RegisterStateDriver,b,"visibility","hide") then return end
        poison.driver=nil
    end
    if not spell then return end
    if not secureCall(b.SetSize,b,size,size) or not secureCall(b.ClearAllPoints,b)
        or not secureCall(b.SetPoint,b,"CENTER",UIParent,"CENTER",x,y)
        or not secureCall(b.SetClampedToScreen,b,true) or not secureCall(b.SetFrameStrata,b,"MEDIUM")
        or not secureCall(b.SetBackdrop,b,{bgFile="Interface/Buttons/WHITE8X8"})
        or not secureCall(b.SetBackdropColor,b,.06,.13,.07,.96) then return end
    -- Secure icon stays at the preview position. The independent HIGH
    -- warning carries only the name and hint beside it. No aura-controlled
    -- action or combat-time change to the click frame.
    if not secureCall(b.SetNormalTexture,b,art) then return end
    local icon=call(b.GetNormalTexture,b)
    if not icon or not frameGetterMatches(icon,"IsForbidden",false,false)
        or not frameGetterMatches(icon,"GetParent",b,false)
        or call(icon.GetTexture,icon)~=art then return end
    if not secureCall(b.RegisterForClicks,b,"LeftButtonUp")
        or not secureCall(b.SetScript,b,"OnEnter",function(self)
            if not GameTooltip or not poison.manualReady then return end
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText("Smart Debuff")
            GameTooltip:AddLine("Left-click: "..spell.name)
            GameTooltip:AddLine(direct and "Left-click cleanses a friendly target, or yourself when your target is hostile."
                or "Places a totem at your feet and replaces your Water Totem.",1,1,1,true)
            GameTooltip:AddLine("Choose the combat spell in Smart Debuff settings before combat.",1,.8,.3,true)
            GameTooltip:Show()
        end)
        or not secureCall(b.SetScript,b,"OnLeave",function(self)
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        or not secureAttribute(b,"useOnKeyDown",false) or not secureAttribute(b,"unit","player")
        or not secureAttribute(b,"helpbutton1",nil)
        or not secureAttribute(b,"spell-cleanse",nil)
        or not secureAttribute(b,"macrotext1",direct and ("/cast [@target,help,nodead][@player] "..spell.name) or nil)
        or not secureAttribute(b,"spell1",not direct and spell.name or nil)
        or not secureMouse(b,true) or not poison.enabled() or not poison.ownerPresent() then return end
    local key="type1"
    if not secureAttribute(b,key,direct and "macro" or "spell") then return end
    poison.driver=driver
    local installed=secureCall(RegisterStateDriver,b,"visibility",driver)
    local check=poison.choice(poison)
    if not installed or not check or check.id~=spell.id or check.name~=spell.name then
        secureAttribute(b,key,nil)
        secureCall(RegisterStateDriver,b,"visibility","hide")
        secureCall(b.Hide,b)
        return
    end
    poison.manualID=spell.id
    if not poison.preview and call(InCombatLockdown)==false then secureCall(b.Show,b) end
    poison.manualSize,poison.manualArt=size,art
    poison.manualReady,poison.manualX,poison.manualY=spell.name,x,y
end

-- Native 71619 AuraContainer rendering: Blizzard owns aura assignment,
-- filtering and texture visibility, including secret combat auras. The
-- addon never reads any AuraButton/texture state, aura IDs or visibility
-- from this surface. The separate plain host never owns a secure action.
function poison.nativeRecipient()
    if call(UnitExists,"player")~=true or call(UnitIsDeadOrGhost,"player")~=false then return end
    local exists=call(UnitExists,"target")
    if exists==true then
        local friendly,dead=call(UnitCanAssist,"player","target"),call(UnitIsDeadOrGhost,"target")
        if friendly==true and dead==false then return "target" end
        if friendly~=false and dead~=true then return end
    elseif exists~=false then return end
    return "player"
end
function poison.nativeWrite(object,key,...)
    if not ordinary(object) or not object then return false end
    local ok,fn=pcall(poison.readField,object,key)
    if not ok or not ordinary(fn) or type(fn)~="function" then return false end
    ok,fn=pcall(fn,object,...)
    return ok and ordinary(fn) and fn~=false
end
function poison.nativeGlowHide()
    local n=poison.nativeGlow
    if not n then return end
    if n.visible~=false then
        if poison.nativeWrite(n.host,"Hide") then n.visible=false else n.visible=nil end
    end
    if n.active~=false and n.container then
        if poison.nativeWrite(n.container,"SetEnabled",false) then n.active=false else n.active=nil end
    end
end
function poison.nativeGlowCreate(types,key)
    local version,build=call(GetBuildInfo)
    local styles=poison.field(Enum,"CustomAuraButtonDispelTypeTextureStyle")
    local preserve=poison.field(styles,"PreserveAsset")
    if version~="1.60.1" or (build~="71619" and build~=71619)
        or type(preserve)~="number" or type(CreateColor)~="function"
        or call(InCombatLockdown)~=false then return end
    local host=call(CreateFrame,"Frame",nil,UIParent)
    if not host then return end
    local n={host=host,active=false}
    poison.nativeGlow=n
    if not poison.nativeWrite(host,"Hide") then return end
    n.visible=false
    if not poison.nativeWrite(host,"EnableMouse",false) or not poison.nativeWrite(host,"SetFrameStrata","HIGH") then return end
    local c=call(CreateFrame,"AuraContainer",nil,host,"CustomAuraContainerTemplate")
    if not c then return end
    n.container=c;n.active=nil
    if not poison.nativeWrite(c,"SetEnabled",false) then return end
    n.active=false
    if not poison.nativeWrite(c,"SetEditModePreviewEnabled",false)
        or not poison.nativeWrite(c,"EnableMouse",false) or not poison.nativeWrite(c,"SetAllPoints",host)
        or not poison.nativeWrite(c,"SetUnit","player") then return end
    local green=call(CreateColor,.30,1,.16,1)
    if not green then return end
    local colors={Magic=green,Curse=green,Bane=green,Disease=green,Poison=green}
    local initialized=false
    local function initialize(button)
        -- This callback is called on allocation, not aura assignment.
        -- Configure only these ordinary descendant textures before the
        -- native API adopts them. No script hooks, state reads or later writes.
        if not poison.nativeWrite(button,"EnableMouse",false)
            or not poison.nativeWrite(button,"SetAllPoints",c) then return end
        local sides={
            {"TOPLEFT",-5,5,"TOPRIGHT",5,5,true},
            {"BOTTOMLEFT",-5,-5,"BOTTOMRIGHT",5,-5,true},
            {"TOPLEFT",-5,5,"BOTTOMLEFT",-5,-5,false},
            {"TOPRIGHT",5,5,"BOTTOMRIGHT",5,-5,false},
        }
        for _,edge in ipairs(sides) do
            local tex=call(button.CreateTexture,button,nil,"OVERLAY")
            if not tex or not poison.nativeWrite(tex,"SetColorTexture",1,1,1,1)
                or not poison.nativeWrite(tex,"SetPoint",edge[1],button,edge[1],edge[2],edge[3])
                or not poison.nativeWrite(tex,"SetPoint",edge[4],button,edge[4],edge[5],edge[6])
                or not poison.nativeWrite(tex,edge[7] and "SetHeight" or "SetWidth",4)
                or not poison.nativeWrite(button,"AddDispelTypeTexture",tex,{
                    style=preserve,showWhenHarmful=true,showWhenHelpful=false,
                    customDispelColorMap=colors,
                }) then return end
        end
        initialized=true
    end
    if not poison.nativeWrite(c,"AddAuraSlot","NQTManualDispel","HARMFUL|RAID",{
        candidateFilters={includeDispelTypes=types},initializeFrame=initialize,
    }) or not initialized then return end
    n.ready=true;n.key=key;n.unit="player"
    return n
end
function poison.nativeGlowSync(force)
    local combat=call(InCombatLockdown)
    if not poison.ownerPresent() or not poison.enabled() or not poison.manualReady
        or not poison.manualID or (combat~=true and combat~=false) then poison.nativeGlowHide();return end
    local n=poison.nativeGlow
    if combat==false then
        poison.nativeGlowHide()
        local selected=poison.choice(poison)
        if not selected or selected.id~=poison.manualID or selected.name~=poison.manualReady or not selected.spec then return end
        local types,key={},tostring(selected.id)
        for i=2,#selected.spec do types[selected.spec[i]]=true;key=key..":"..selected.spec[i] end
        if not n then
            n=poison.nativeGlowCreate(types,key) or poison.nativeGlow
        elseif not n.ready and not n.retried and n.visible==false and n.active==false
            and poison.number(n.failedAt) and poison.number(call(GetTime)) and call(GetTime)-n.failedAt>=.5 then
            -- One bounded ordinary recovery of a cold/refused initialization.
            -- The first host is hidden and its native events disabled.
            n.retried=true
            local retry=poison.nativeGlowCreate(types,key)
            if poison.nativeGlow~=n then poison.nativeGlow.retried=true end
            n=retry or poison.nativeGlow
        end
        if n and not n.ready and not n.failedAt then n.failedAt=call(GetTime) end
        if not n or not n.ready then return end
        if n.key~=key then
            if not poison.nativeWrite(n.container,"SetAuraSlotCandidateFilters","NQTManualDispel",{includeDispelTypes=types}) then n.owner=nil;return end
            n.key=key
        end
        if n.x~=poison.manualX or n.y~=poison.manualY or n.size~=poison.manualSize then
            if not poison.nativeWrite(n.host,"ClearAllPoints")
                or not poison.nativeWrite(n.host,"SetPoint","CENTER",UIParent,"CENTER",poison.manualX,poison.manualY)
                or not poison.nativeWrite(n.host,"SetSize",poison.manualSize,poison.manualSize) then n.owner=nil;return end
            n.x,n.y,n.size=poison.manualX,poison.manualY,poison.manualSize
        end
        n.owner,n.profile,n.id=AT.char,AT.db,selected.id
        return
    end
    if not n or not n.ready or n.owner~=AT.char or n.profile~=AT.db or n.id~=poison.manualID or not known(n.id) then
        poison.nativeGlowHide();return
    end
    local unit=poison.nativeRecipient()
    if not unit then poison.nativeGlowHide();return end
    if n.unit~=unit then
        if not poison.nativeWrite(n.container,"SetUnit",unit) then poison.nativeGlowHide();n.unit=nil;return end
        n.unit=unit
    elseif force and not poison.nativeWrite(n.container,"UpdateAllAuras") then
        poison.nativeGlowHide();return
    end
    if n.active~=true then
        if not poison.nativeWrite(n.container,"SetEnabled",true) then poison.nativeGlowHide();return end
        n.active=true
    end
    if n.visible~=true then
        if not poison.nativeWrite(n.host,"Show") then poison.nativeGlowHide();return end
        n.visible=true
    end
end

-- Public information only. This cannot authorize a cast, determine range,
-- claim cooldown readiness or change any secure frame.
function poison.combatWarning(owner,profile,changedUnit)
    poison.preview=nil
    -- The client exposes specific public aura permissions. Do not gate an
    -- ordinary display on unrelated combat/encounter restrictions, but
    -- never ask for aura data when Blizzard marks it secret.
    local function publicAuraContext()
        if call(InCombatLockdown)~=true then return false end
        local secret=C_Secrets
        local has=call(poison.field(secret,"HasSecretRestrictions"))
        return (has==true or has==false) and call(poison.field(secret,"ShouldAurasBeSecret"))==false
            and ordinary(C_Secrets) and C_Secrets==secret
    end
    if not publicAuraContext() then retireDebuff();return end
    local primary,second=poison.displaySpell()
    if not primary or not primary.spec then retireDebuff();return end
    local raid=call(IsInRaid)
    local n=raid==true and call(GetNumGroupMembers) or raid==false and call(GetNumSubgroupMembers)
    if not validThornsIndex(n,raid and 40 or 4) then n=0 end
    local provider=C_UnitAuras
    local get=poison.field(provider,"GetAuraDataByIndex")
    local secrets=C_Secrets
    local filter="HARMFUL|RAID"
    local function permitted(unit,index)
        return publicAuraContext() and owner==AT.char and profile==AT.db and poison.enabled()
            and ordinary(C_Secrets) and C_Secrets==secrets and ordinary(C_UnitAuras) and C_UnitAuras==provider
            and type(get)=="function" and poison.field(provider,"GetAuraDataByIndex")==get
            and call(poison.field(secrets,"ShouldUnitAuraIndexBeSecret"),unit,index,filter)==false
    end
    local function found(unit,spell)
        if call(UnitExists,unit)~=true then return end
        if unit~="player" and (call(UnitCanAssist,"player",unit)~=true or call(UnitIsDeadOrGhost,unit)~=false) then return end
        for index=1,80 do
            if not permitted(unit,index) then return end
            local aura=call(get,unit,index,filter)
            if type(aura)~="table" or not permitted(unit,index) then return end
            local school=poison.field(aura,"dispelName")
            local spec=spell.spec
            -- HARMFUL|RAID is the native dispellable harmful subset.
            -- Require ordinary positive school and harmful bit. Never
            -- inspect or infer from secret IDs, GUIDs, names or durations.
            if poison.field(aura,"isHarmful")==true and school
                and (school==spec[2] or school==spec[3] or school==spec[4]) then
                local name=unit=="player" and "You" or (raid and "Raid " or "Party ")..(unit:match("%d+") or "?")
                if call(poison.field(secrets,"ShouldUnitIdentityBeSecret"),unit)==false then
                    local readable=currentName(unit)
                    if type(readable)=="string" and readable~="" then name=readable end
                end
                if permitted(unit,index) then
                    poison.draw({unit=unit,name=name},spell,false,true)
                    -- Do not bind, select a recipient, or change any protected action.
                    if not permitted(unit,index) then retireDebuff() end
                    return true
                end
            end
        end
    end
    if second and second.id==poison.manualID then primary,second=second,primary end
    local current=poison.nativeRecipient()
    for _,spell in ipairs({primary,second}) do
        if current=="target" and found(current,spell) then return end
        for i=0,n do
            local unit=i==0 and "player" or (raid and "raid" or "party")..i
            if found(unit,spell) then return end
        end
    end
    retireDebuff()
end

local function refreshDebuffAction(changedUnit)
    if call(InCombatLockdown)==false then pcall(poison.manualTarget) end
    poison.nativeGlowSync(false)
    if not poison.ownerPresent() or not poison.enabled() then
        poison.preview=nil;poison.owner=nil;poison.profile=nil
        if poison.frame and poison.frame.moving then poison.frame:StopMovingOrSizing();poison.frame.moving=nil end
        retireDebuff();return
    end
    local owner,profile=AT.char,AT.db
    if poison.owner~=owner or poison.profile~=profile then
        poison.owner,poison.profile=owner,profile;poison.preview=nil
        if poison.frame and poison.frame.moving then poison.frame:StopMovingOrSizing();poison.frame.moving=nil end
        if poison.frame and call(InCombatLockdown)==false then poison.position(poison.frame);poison.frame.size=nil end
        retireDebuff()
    end
    if call(InCombatLockdown)==true then return poison.combatWarning(owner,profile,changedUnit) end
    if call(InCombatLockdown)~=false then retireDebuff();return end
    if poison.preview and not poison.displaySpell() then poison.preview=nil end
    local action,notice=poison.plan()
    local source=poison
    if not action then
        local alternate,otherNotice=poison.other.plan()
        if alternate or not notice then action,notice,source=alternate,otherNotice,poison.other end
    end
    if owner~=AT.char or profile~=AT.db or not poison.enabled() then retireDebuff();return end
    if not action and notice and not poison.preview then
        if poison.clicker then clearReminderClick(poison.clicker) end
        local spell=source.spell()
        local aura,id,ending=poison.aura(notice.unit,true,false,spell)
        if spell and aura and aura==notice.aura and id==notice.spellID and ending==notice.ending
            and (notice.unit=="player" or call(poison.field(C_Spell,"IsSpellInRange"),spell.id,notice.unit)==true)
            and poison.same(notice,poison.recipient(notice.unit)) and poison.context()
            and owner==AT.char and profile==AT.db and poison.enabled() then
            poison.draw(notice,spell,false,true)
            return
        end
        retireDebuff()
        return
    end
    local visual=poison.prepare(action and notice,action)
    if action and visual and not poison.preview and poison.iconReady(visual) and poison.labelReady(visual,action) and not poison.clicker then
        poison.clicker=createReminderClicker(visual,true,poison)
    end
    -- A deliberately selected water totem remains a player action.
    -- The direct alert is informational while that slot is selected.
    if action and poison.manualReady and (poison.manualID==8166 or poison.manualID==8170) then
        if poison.clicker then clearReminderClick(poison.clicker) end
        poison.draw(notice,action,false,true)
        return
    end
    updateReminderClick(poison.clicker,action,true,poison)
    local armed=action~=nil and poison.clicker and poison.clicker.bound==action and not poison.preview
        and owner==AT.char and profile==AT.db and entryCurrent(action)
    poison.draw(notice,action,armed)
    if not poison.preview and (not armed or not poison.iconReady(visual) or not poison.labelReady(visual,action)) then retireDebuff() end
end
    poison.retire=retireDebuff
    poison.refresh=refreshDebuffAction
end -- bindDispelControls

refreshBuffOnly=function()
    -- Native secure or macro writes may synchronously dispatch refresh events.
    -- Coalesce at most one retry. Poison callbacks cannot change the buff body.
    if publication.busy then publication.pending=true;return end
    publication.busy=true;publication.pending=nil
    local ok=pcall(refreshBuffAction)
    if ok and publication.pending then publication.pending=nil;ok=pcall(refreshBuffAction) end
    local pending=publication.pending
    publication.busy=nil;publication.pending=nil
    if not ok or pending then retireBuffAction() end
end
do
    local slot=setmetatable({column=1},{__index=poison})
    channels[1]=slot
    slot.other=setmetatable({column=2},{__index=poison})
    bindDispelPlan(slot.other)
    bindDispelPlan(slot)
    bindDispelArt(slot)
    bindDispelControls(slot)
end
-- Match stock unit-frame range subscriptions only while a readable
-- group dispel needs one. The event is a wake-up, never spell-range proof.
local function syncDispelRange(slot)
    if not watcher then return end
    local units=slot.rangeUnits
    local key=#units>0 and table.concat(units,",") or nil
    if key==slot.rangeKey then return end
    if slot.rangeKey then
        if not watchWrite(watcher.UnregisterEvent,"UNIT_IN_RANGE_UPDATE",false) then return end
        slot.rangeKey=nil
    end
    if key and call(watcher.RegisterUnitEvent,watcher,"UNIT_IN_RANGE_UPDATE",unpack(units))==true then
        slot.rangeKey=key
    end
end
local function refreshColumn(poison,changedUnit)
    local refreshDebuffAction,retireDebuff=poison.refresh,poison.retire
    if poison.refreshing then poison.pending=true;return end
    poison.refreshing=true;poison.pending=nil
    local units=poison.rangeUnits or {}
    poison.rangeUnits=units
    for k in pairs(units) do units[k]=nil end
    local ready=pcall(refreshDebuffAction,changedUnit)
    if ready and poison.pending then
        for k in pairs(units) do units[k]=nil end
        poison.pending=nil;ready=pcall(refreshDebuffAction)
    end
    -- Preallocate the independent alert and its halo while the manual
    -- button is already valid and unlocked. The first public combat aura
    -- only has to paint existing ordinary pixels, never build its border.
    if ready and not poison.pending and not poison.preview and not poison.lastNotice
        and poison.manualReady and poison.enabled() and poison.ownerPresent()
        and call(InCombatLockdown)==false and (not poison.frame or not poison.frame.halo) then
        ready=pcall(function()
            local spell=poison.displaySpell()
            local f=spell and poison.prepare(nil,{id=poison.manualID},true,true)
            if f then poison.visualWrite(f,f,"EnableMouse",false) end
        end)
    end
    -- A reload in combat cannot arm a protected button. Display the
    -- learned icon without mouse input or a recipient until setup is legal.
    if ready and not poison.pending and not poison.preview and not poison.lastNotice
        and not poison.manualReady and poison.enabled() and poison.ownerPresent() then
        ready=pcall(function()
            local spell=poison.displaySpell()
            local f=spell and poison.prepare(nil,spell,true)
            if f then
                poison.visualProperty(f,"statusText",f.status,"GetText","SetText","")
                poison.visualWrite(f,f,"EnableMouse",false)
            end
        end)
    end
    local again=poison.pending
    poison.refreshing=nil;poison.pending=nil
    if not ready or again then
        for k in pairs(units) do units[k]=nil end
        retireDebuff()
    end
    syncDispelRange(poison)
end
local function refreshPoisonOnly(changedUnit)
    if publication.busy then return end
    for _,slot in ipairs(channels) do
        if not changedUnit or slot.lastNotice and slot.lastNotice.unit==changedUnit then
            refreshColumn(slot,changedUnit)
        end
    end
end
function AT.RefreshSmartBuff()
    refreshBuffOnly()
    refreshPoisonOnly()
end
local function missedPoisonAura(now)
    -- Repair first-alert events independently of the shared timer. Do not rescan the buff plan
    -- or rewrite its macro for a burst of rejected native callbacks.
    if not now then return end
    local last=poison.lastMissed
    if last and now>=last and now-last<.3 then return end
    poison.lastMissed=now
    refreshPoisonOnly()
end
function AT.PickupSmartBuffMacro()
    if call(InCombatLockdown)~=false then return false,"Leave combat before setting up Smart Buff." end
    if not AT.db or AT.db.enabled==false then return false,"Enable NQT first." end
    if shortClass()~="HUNTER" and AT.db.smartBuffEnabled~=true then return false,"Enable Smart Buff in Classes first." end
    if shortClass()=="ROGUE" then return false,"Rogue poison reminders do not apply or choose poisons for you." end
    if not plans[shortClass()] then return false,"No supported buff spells for this class." end
    refreshBuffOnly()
    if AT.SyncSmartBuffAction then return AT.SyncSmartBuffAction(body(nextAction,shortClass(),true),true) end
    return false,"WoW's macro editor is unavailable."
end
function AT.IsSmartBuffPreview() return preview==true end
function AT.SetSmartBuffPreview(state)
    if not state and overlay and overlay.isMoving then overlay.finishDrag() end
    preview=state==true
    AT.RefreshSmartBuff()
end
createOverlay=function()
    -- No UI allocation at addon load or for a completely satisfied class.
    -- Keep a hidden exact draft across constructor refusals.
    local f=overlayDraft or CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    if not f or not ordinary(f) then return end
    overlayDraft=f
    f:Hide()
    f:SetSize(257,52);f:SetFrameStrata("HIGH");f:SetClampedToScreen(true);f:SetMovable(true)
    f:SetBackdrop({bgFile="Interface/Buttons/WHITE8X8",edgeFile="Interface/Tooltips/UI-Tooltip-Border",
        edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
    f.icon=f.icon or f:CreateTexture(nil,"ARTWORK");f.icon:SetSize(33,33);f.icon:SetPoint("LEFT",10,0)
    f.text=f.text or f:CreateFontString(nil,"OVERLAY","GameFontNormal");f.text:SetPoint("TOPLEFT",52,-9);f.text:SetPoint("RIGHT",-8,0)
    f.text:SetJustifyH("LEFT");f.text:SetWordWrap(false)
    f.detail=f.detail or f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");f.detail:SetPoint("BOTTOMLEFT",52,9)
    f.detail:SetPoint("RIGHT",-8,0);f.detail:SetJustifyH("LEFT");f.detail:SetWordWrap(false)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() if preview then f.isMoving=true;f:StartMoving() end end)
    f.finishDrag=function()
        if not f.isMoving then return end
        f:StopMovingOrSizing();f.isMoving=nil
        local cx,cy=f:GetCenter()
        local rx,ry=UIParent:GetCenter()
        if cx and cy and rx and ry then
            local scale=AT.GetSmartBuffAppearance()
            AT.db.smartBuffSharedAppearance=true
            AT.db.smartBuffPosition={x=cx*scale-rx,y=cy*scale-ry}
            positionOverlay(f)
        end
    end
    f:SetScript("OnDragStop",f.finishDrag)
    f.nqtScale,f.nqtIconOnly=nil,nil
    applyAppearance(f)
    f:Hide()
    overlayDraft=nil
    return f
end

local setup
function AT.OpenSmartBuffSetup(prefill)
    if type(MenuUtil)~="table" or not MenuUtil.CreateContextMenu then return false,"WoW's dropdown API is unavailable." end
    if not AT.CreateSettingsShell then return false,"NQT Settings is unavailable." end
    if not setup then
        setup=AT.CreateSettingsShell("NQTBlessingSetup","Blessing Assignments","Nexus Quest Tools  /  Paladin","FULLSCREEN_DIALOG")
        local function card(x,width,title,caption)
            local f=CreateFrame("Frame",nil,setup,"BackdropTemplate")
            f:SetPoint("TOPLEFT",x,-86);f:SetPoint("BOTTOMLEFT",x,16);f:SetWidth(width)
            AT.SettingsSurface(f,.072,.064,.051)
            AT.SettingsText(f,title,18,-15,20)
            local intro=AT.SettingsText(f,caption,19,-44,13,{.78,.72,.61})
            intro:SetWidth(width-38);intro:SetWordWrap(true)
            return f
        end
        local byClass=card(16,424,"Class defaults","Choose the blessing Smart Buff uses for each class.")
        local named=card(452,332,"Named overrides","An override takes priority over the class default.")
        local function btn(parent,label,width,x,y,fn,title,help)
            local b=AT.CreateSettingsButton(parent,label,width,x,0,fn,false,help,title)
            b:ClearAllPoints();b:SetPoint("TOPLEFT",x,y)
            return b
        end
        for i,code in ipairs(classes) do
            local class=code
            local y=-77-(i-1)*44
            local label=LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class
            local className=AT.SettingsText(byClass,label,19,y-8,14,{.94,.87,.73})
            local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
            if color then className:SetTextColor(color.r,color.g,color.b) end
            local function refresh(b)
                local key=AT.GetSmartBuffAssignment(class)
                b:SetText(blessingText(key,choiceLabel(key),20))
            end
            local b=btn(byClass,"",215,190,y,function(self)
                selectBlessing(self,label,function(key) AT.SetSmartBuffAssignment(class,nil,key);refresh(self) end,"Reset to default")
            end,label.." blessing","Choose the default blessing for this class. A saved character override takes priority.")
            b:HookScript("OnShow",function(self) refresh(self) end)
            refresh(b)
        end

        AT.SettingsText(named,"Character name",19,-84,14)
        local input=CreateFrame("EditBox",nil,named,"InputBoxTemplate")
        AT.ScaleSettingsInput(input)
        input:SetSize(284,29);input:SetPoint("TOPLEFT",23,-106);input:SetAutoFocus(false);input:SetMaxLetters(96)
        AT.SettingsText(named,"Enter First Last or First-Last.",19,-147,13,{.78,.72,.61})
        AT.SettingsText(named,"Current override",19,-184,14)
        local current=AT.SettingsText(named,"",19,-210,15,{.94,.87,.73})
        current:SetWidth(294);current:SetWordWrap(true)
        local message=AT.SettingsText(named,"",19,-304,13,{.85,.77,.65})
        message:SetWidth(294);message:SetWordWrap(true)
        local function updateOverride()
            local name=input:GetText()
            local key=name and AT.GetSmartBuffAssignment(nil,name)
            current:SetText(key and blessingText(key,choiceLabel(key),22) or "Using class default")
        end
        setup.editName=function(name)input:SetText(name);message:SetText("");updateOverride()end
        local assign=btn(named,"Choose blessing",146,19,-254,function(self)
            local raw=input:GetText()
            local k,shown=nameKey(raw)
            if not k then message:SetText("Enter a valid character name.");return end
            input:ClearFocus()
            selectBlessing(self,"Blessing for "..shown,function(key)
                if AT.SetSmartBuffAssignment(nil,raw,key) then
                    updateOverride()
                    message:SetText(key and "Saved for "..shown.."." or "Restored the class default for "..shown..".")
                else message:SetText("Could not save the override.") end
            end)
        end,"Blessing","Choose or reset the blessing override for the named character.")
        AT.AttachSettingsTooltip(input,"Character name","Enter a character name as First Last or First-Last, then choose Blessing.")
        input:SetScript("OnEnterPressed",function()assign:Click()end)
        input:HookScript("OnTextChanged",function()message:SetText("");updateOverride()end)
        setup:HookScript("OnShow",updateOverride)
        setup:HookScript("OnHide",function()input:ClearFocus()end)
        btn(named,"Saved overrides",128,179,-254,function(self)
            MenuUtil.CreateContextMenu(self,function(_,root)
                root:CreateTitle("Saved overrides")
                local cfg=config()
                local entries={}
                for _,v in pairs(cfg and cfg.names or {}) do entries[#entries+1]=v end
                table.sort(entries,function(a,b) return a.name<b.name end)
                if #entries==0 then root:CreateTitle("No named overrides yet") end
                for _,v in ipairs(entries) do
                    local name=v.name
                    root:CreateButton(blessingText(v.key,name.."  |  "..choiceLabel(v.key),16),function()setup.editName(name)end)
                end
            end)
        end,"Saved overrides","Load an existing named override into the name field so you can view, change, or reset it.")
        updateOverride()
    end
    if prefill then setup:Show();setup.editName(prefill)
    else setup:SetShown(not setup:IsShown()) end
    return true
end
function AT.InitSmartBuff()
    if watcher or not CreateFrame then return end
    watcher=CreateFrame("Frame")
    watcherHandler=function(_,event,unit,_,spellID)
        if not poison.ownerPresent() then
            if publication.owner or publication.profile or publication.orphaned or channels[1].owner then AT.RefreshSmartBuff() end
            return
        end
        local playerAura=false
        if event=="UNIT_AURA" then
            if not ordinary(unit) or type(unit)~="string" then return end
            playerAura=unit=="player"
            if not playerAura and unit~="target" and not (unit:match("^party%d+$") or unit:match("^raid%d+$")) then return end
        end
        if (event=="UNIT_FLAGS" or event=="UNIT_FACTION") and (not ordinary(unit) or unit~="target") then return end
        -- These native notifications are subscribed only for the dispel
        -- action. Power is relevant only to the player's ordinary token;
        -- all three are already no-ops while combat is positively active.
        -- Retain the owner/orphan check above and the normal regen refresh.
        if event=="UNIT_POWER_UPDATE" and (not ordinary(unit) or type(unit)~="string" or unit~="player") then return end
        if (event=="UNIT_POWER_UPDATE" or event=="SPELL_UPDATE_COOLDOWN" or event=="SPELL_UPDATE_USABLE")
            and call(InCombatLockdown)==true then return end
        local debuff=poison.enabled()
        local enabled=AT.db.enabled~=false and (AT.db.smartBuffEnabled==true or debuff)
        -- With reminders active, other members' auras always use the shared
        -- queue. Only a player aura can require an immediate aspect refresh.
        local hunter=AT.db.enabled~=false and (not enabled or event~="UNIT_AURA" or playerAura)
            and shortClass()=="HUNTER"
        if not enabled and not hunter and not (event=="PLAYER_REGEN_ENABLED" and watcherRestore) then return end
        if event=="PLAYER_DEAD" then recentAspect=nil;if debuff then channels[1].nativeGlowSync(false) end;return end
        if event=="PLAYER_ALIVE" or event=="PLAYER_UNGHOST" then if debuff then channels[1].nativeGlowSync(false) end;return end
        if event=="UNIT_SPELLCAST_SUCCEEDED" then
            if unit~="player" then return end
            if shortClass()=="HUNTER" and AT.db.enabled~=false then
                local key=aspectFromID(safe(spellID))
                if key then
                    recentAspect={key=key,at=aspectNow()}
                    AT.RefreshSmartBuff()
                    return
                end
            end
        end
        if event=="PLAYER_REGEN_ENABLED" or event=="GROUP_ROSTER_UPDATE" then AT.RefreshSmartBuff();return end
        if debuff then
            if (event=="PLAYER_TARGET_CHANGED" or event=="UNIT_FLAGS" or event=="UNIT_FACTION") and call(InCombatLockdown)==true then
                channels[1].nativeGlowSync(event=="PLAYER_TARGET_CHANGED")
                refreshPoisonOnly();return
            end
            if event=="ADDON_RESTRICTION_STATE_CHANGED" then for _,slot in ipairs(channels) do slot.interruptAlert() end end
            if event=="UNIT_AURA" and call(InCombatLockdown)==true then
                if affected(unit) then
                    refreshPoisonOnly(unit)
                    -- The existing shared queue still updates helpful reminders
                    -- and priority. A burst must not run the whole planner per hit.
                else
                    -- The FIRST new aura is not yet in affected(). Paint
                    -- the independent warning now, even when the accepted
                    -- shared buff timer has not delivered its callback.
                    missedPoisonAura(call(GetTime))
                end
            elseif event=="PLAYER_REGEN_DISABLED" or event=="UNIT_CONNECTION" or event=="UNIT_AURA" and affected(unit) then
                AT.RefreshSmartBuff();return
            end
        end
        if hunter and (playerAura or AT.db.smartBuffEnabled and
            (event=="PLAYER_TARGET_CHANGED" or event=="UNIT_TARGET" and unit=="target")) then
            AT.RefreshSmartBuff();return
        end
        local rangeOnly=event=="UNIT_IN_RANGE_UPDATE" or event=="PLAYER_TARGET_CHANGED"
        if rangeOnly then
            -- Ignore both potentially secret range payloads. Even a manual
            -- target change must pass the normal aura and exact spell checks.
            local units=channels[1].rangeUnits
            if not debuff or not units or #units==0 or call(InCombatLockdown)~=true then return end
        elseif event=="UNIT_TARGET" then return end
        -- An accepted timer can lose its callback. An existing ordinary
        -- event may retire that exact stale receipt and arm a new one.
        local now=call(GetTime)
        if not ordinary(now) or type(now)~="number" or now~=now or now<0 or now==math.huge then now=nil end
        if queued and now then
            if not queued.started then queued.started=now
            elseif now<queued.started or now-queued.started>=.6 then queued=nil end
        end
        if queued and not rangeOnly then queued.rangeOnly=false end
        if (not enabled and not hunter) or queued then return end
    local missed=rangeOnly or debuff and event=="UNIT_AURA" and not affected(unit)
    if not (C_Timer and C_Timer.After) then
        if missed then missedPoisonAura(now) end
        return
    end
        local ticket,arming={started=now,rangeOnly=rangeOnly},true
        queued=ticket
        local gen=callbackGen
        local ok,result=pcall(C_Timer.After,.3,function()
            if gen~=callbackGen or queued~=ticket then return end
            queued=nil
            if arming then return end
            if not ticket.rangeOnly then AT.RefreshSmartBuff()
            elseif call(InCombatLockdown)==true then refreshPoisonOnly() end
        end)
        arming=false
        if queued==ticket and (not ok or not ordinary(result) or result==false) then
            queued=nil
            if missed then missedPoisonAura(now) end
        end
    end
    AT.RefreshSmartBuff()
end


-- Smart Shift: a native, character-specific macro. No spell is ever cast by
-- addon code. Stance numbers come from the current learned shapeshift bar.
local shiftIDs={[5487]="bear",[9634]="bear",[768]="cat",[1066]="aquatic",[783]="travel"}
local shiftFrame
local priority={}
local shiftIdle="#showtooltip\n/stopmacro"
local shiftTooLong="Smart Shift exceeds WoW's macro limit in this language."
function AT.GetSmartShiftPreference()
    local saved=AT.char and safe(AT.char.smartShiftPriority)
    if saved=="bear" or saved=="cat" then return saved end
    return AT.db and safe(AT.db.smartShiftCat)==true and safe(AT.db.smartShiftBear)~=true and "cat" or "bear"
end
local function normalizeShiftPreference(key)
    if not AT.db then return end
    -- Migrate legacy account settings once, then keep different Druids independent.
    if AT.char then AT.char.smartShiftPriority=key;return end
    AT.db.smartShiftBear=key=="bear"
    AT.db.smartShiftCat=key=="cat"
end
local function shiftForms()
    local n=call(GetNumShapeshiftForms)
    if type(n)~="number" or n<0 or n>32 or n%1~=0 then return nil,"Shapeshift forms are not ready." end
    local forms={}
    for i=1,n do
        local _,_,_,id=call(GetShapeshiftFormInfo,i)
        if type(id)~="number" or id<=0 or id%1~=0 then return nil,"Shapeshift forms are still loading." end
        local key=shiftIDs[id]
        -- Keep native stance indices intact even when Travel is opted out.
        if key and (key~="travel" or AT.db and safe(AT.db.smartShiftTravel)==true) then
            local name=spellName(id)
            if type(name)~="string" or name=="" or #name>160 or name:find("[%c%[%];/|!]") then
                return nil,"A learned form's spell name is not ready."
            end
            local form=forms[key]
            if not form then form={name=name,id=id,indices={}};forms[key]=form end
            if key=="bear" then
                if id==9634 then form.name,form.id=name,id end
                -- A client can report both Bear variants. To toggle off
                -- use the exact current form's localized spell, not the
                -- preferred higher-rank form from another stance slot.
                form.stances=form.stances or {}
                form.stances[#form.stances+1]={index=i,name=name}
            end
            form.indices[#form.indices+1]=i
        end
    end
    return forms
end
function AT.BuildSmartShiftMacro()
    if shortClass()~="DRUID" then return nil,"Smart Shift is available to Druids." end
    local forms,why=shiftForms()
    if not forms then return nil,why end
    priority.bear=forms.bear and forms.bear.id
    priority.cat=forms.cat and forms.cat.id
    local preferred=forms[AT.GetSmartShiftPreference()] or forms.bear or forms.cat
    local clauses={}
    local function indices(form)
        return table.concat(form.indices,"/")
    end
    local function add(test,form,toggle)
        clauses[#clauses+1]=(test~="" and test.." " or "")..(toggle and "" or "!")..form.name
    end
    -- In water, the next native press alternates Aquatic and the
    -- preferred learned combat form, even in combat. No automatic cast.
    if forms.aquatic then
        local water=preferred and "[swimming,noform:"..indices(forms.aquatic).."]" or "[swimming]"
        add(water,forms.aquatic)
    end
    if preferred then
        local alternate=preferred==forms.bear and forms.cat or preferred==forms.cat and forms.bear
        local bearOnly=preferred==forms.bear and not forms.cat
        local singleBear=bearOnly and #preferred.indices==1
        -- These travel and indoor alternatives also match the same
        -- preferred form in combat. Removing redundant combat tests
        -- preserves the native choice while saving macro-body bytes for
        -- localized names. Without travel, both combat branches reduce
        -- to one ordinary noform condition.
        local preferredIndices=indices(preferred)
        local condition
        if forms.travel then
            condition="[combat,noform:"..preferredIndices.."][form:"..indices(forms.travel).."][indoors,noform:"..preferredIndices.."]"
        else
            condition="[noform:"..preferredIndices.."]"
        end
        if forms.aquatic then condition="[swimming,form:"..indices(forms.aquatic).."]"..condition end
        if singleBear then
            -- A plain native /cast of the same active shapeshift spell
            -- toggles it off. The ! prefix deliberately prevents that
            -- toggle. One clause handles enter/exit, so there is no
            -- second /cast after cancelling and no state-order race.
            -- Aquatic keeps its earlier swimming priority, and Travel
            -- keeps its previous entrance/exit choices when available.
            condition=forms.travel and (condition.."[form:"..preferredIndices.."]") or ""
            add(condition,preferred,true)
        else
            -- With both combat forms learned, the guarded destination is
            -- different from the active form. Use the plain native spell
            -- cast, exactly like pressing the other learned form directly;
            -- the no-toggle (!) prefix is not needed for a different form.
            add(condition,preferred,alternate~=nil)
            if bearOnly then
                for _,stance in ipairs(preferred.stances) do
                    add("[form:"..stance.index.."]",stance,true)
                end
            elseif alternate then
                -- Earlier clauses already choose the preferred form if
                -- it is not active. In combat or indoors, alternate from
                -- it; without learned Travel, alternate on dry land even
                -- outside combat. Aquatic retains first priority.
                local test=forms.travel and "[combat][indoors]" or "[form:"..preferredIndices.."]"
                -- Prior options establish the current preferred form.
                -- Cast the other spell directly in this same single /cast;
                -- never cancel first, and keep the localized macro compact.
                add(test,alternate,true)
            end
        end
    end
    if forms.travel then
        -- The previous travel-form condition wins before this branch.
        add("[nocombat,outdoors,noform:"..indices(forms.travel).."]",forms.travel)
    end
    if #clauses==0 then return shiftIdle,"No usable shapeshift forms learned yet." end
    local command="#showtooltip\n/cast "..table.concat(clauses,";")
    if #command+#"# NQT:smart-shift:v1"+1>255 then return nil,shiftTooLong end
    return command
end
-- An ordinary preference button. Only the existing, separate action-bar
-- macro can shift. No action attributes or secure template on this frame.
function AT.SmartShiftIconEnabled()
    return AT.char and safe(AT.char.smartShiftIcon)==true or false
end
function priority.enabled()
    return AT.db and AT.db.enabled~=false and AT.SmartShiftIconEnabled() and shortClass()=="DRUID"
end
function priority.number(v)
    return ordinary(v) and type(v)=="number" and v>-100000 and v<100000
end
function priority.place(x,y)
    local f=priority.button
    f:ClearAllPoints()
    f:SetPoint("CENTER",UIParent,"CENTER",x,y)
end
function priority.restore()
    local owner=priority.owner
    if not owner then return end
    local x,y=owner.smartShiftX,owner.smartShiftY
    priority.place(priority.number(x) and x or -172,priority.number(y) and y or -136)
end
function priority.stop(save)
    local owner=priority.drag
    if not owner and not priority.cleanup then return end
    local f=priority.button
    priority.drag=nil
    f:SetScript("OnUpdate",nil)
    -- A combat interruption cancels the gesture. Finish native cleanup
    -- only after lockdown, without committing an interrupted position.
    if call(InCombatLockdown)~=false then
        priority.cleanup=true
        f:SetMovable(false)
        return
    end
    local ok,result=pcall(f.StopMovingOrSizing,f)
    if not ok or not ordinary(result) or result==false then
        priority.cleanup=true
        f:SetMovable(false)
        return
    end
    priority.cleanup=nil
    f:SetUserPlaced(false)
    if save and owner and owner==AT.char and priority.enabled() then
        local x,y=call(f.GetCenter,f)
        local a,b=call(UIParent.GetCenter,UIParent)
        local w,h=call(UIParent.GetWidth,UIParent),call(UIParent.GetHeight,UIParent)
        if priority.number(x) and priority.number(y) and priority.number(a) and priority.number(b)
            and priority.number(w) and priority.number(h) and w>=40 and h>=40 then
            owner.smartShiftX=math.max(20-w/2,math.min(w/2-20,x-a))
            owner.smartShiftY=math.max(20-h/2,math.min(h/2-20,y-b))
        end
    end
    priority.restore()
end
function priority.cancel()
    priority.click=nil
    priority.stop(false)
end
function priority.watch()
    if priority.drag~=AT.char or call(InCombatLockdown)~=false then priority.cancel();return end
    local held=call(IsMouseButtonDown,"LeftButton")
    if held~=true then priority.stop(held==false) end
end
function priority.begin(f,mouse)
    priority.click=nil
    if not ordinary(mouse) or mouse~="LeftButton" or priority.drag or priority.cleanup
        or not priority.enabled() or priority.owner~=AT.char then return end
    local ctrl=call(IsControlKeyDown)
    if ctrl==false and call(IsModifierKeyDown)==false then priority.click=AT.char;return end
    if ctrl~=true or call(InCombatLockdown)~=false then return end
    f:SetMovable(true)
    local ok,result=pcall(f.StartMoving,f)
    if not ok or not ordinary(result) or result==false then return end
    priority.drag=AT.char
    f:SetScript("OnUpdate",priority.watch)
end
function priority.make()
    local f=CreateFrame("Button",nil,UIParent)
    priority.button=f
    f:SetSize(40,40);f:SetClampedToScreen(true);f:SetFrameStrata("MEDIUM")
    local border=f:CreateTexture(nil,"BACKGROUND")
    border:SetAllPoints();border:SetColorTexture(.82,.61,.23,.95)
    local icon=f:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",2,-2);icon:SetPoint("BOTTOMRIGHT",-2,2);icon:SetTexCoord(.07,.93,.07,.93)
    priority.icon=icon
    local label=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    label:SetPoint("TOP",f,"BOTTOM",0,-2);priority.label=label
    f:EnableMouse(true)
    f:RegisterForClicks("LeftButtonUp")
    f:SetScript("OnMouseDown",priority.begin)
    f:SetScript("OnMouseUp",function(_,mouse)
        if not ordinary(mouse) then priority.cancel()
        elseif mouse=="LeftButton" then priority.stop(true) end
    end)
    f:SetScript("OnHide",priority.cancel)
    f:SetScript("OnClick",function(_,mouse)
        local owner=priority.click
        priority.click=nil
        if not owner or owner~=AT.char or not ordinary(mouse) or mouse~="LeftButton"
            or call(IsModifierKeyDown)~=false or not priority.enabled() or priority.owner~=owner then return end
        AT.SetSmartShiftPreference(AT.GetSmartShiftPreference()=="bear" and "cat" or "bear")
    end)
    if AT.AttachSettingsTooltip then
        AT.AttachSettingsTooltip(f,"Smart Shift priority","Left-click to switch Bear and Cat priority. Hold Ctrl and the left mouse button to move. Release the button to save. Use your Smart Shift macro to change form.")
    end
end
function priority.paint()
    if priority.cleanup and call(InCombatLockdown)==false then priority.stop(false) end
    if not priority.enabled() then
        if priority.button then priority.button:Hide();priority.owner=nil end
        return
    end
    if not priority.button then
        if call(InCombatLockdown)~=false or not UIParent or not CreateFrame then return end
        priority.make()
    end
    if priority.owner~=AT.char then
        priority.cancel()
        priority.owner=AT.char
        priority.restore()
    end
    local key=AT.GetSmartShiftPreference()
    local id=priority[key] or (key=="cat" and 768 or 5487)
    local texture=call(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,id)
    local caption=key=="cat" and "Cat" or "Bear"
    if type(texture)~="number" or texture<=0 then texture=134400 end
    local text=priority.pending and caption.." pending" or not priority[key] and caption.." unlearned"
        or priority.missing and "Place macro" or ""
    if priority.texture~=texture then priority.icon:SetTexture(texture);priority.texture=texture end
    if priority.text~=text then priority.label:SetText(text);priority.text=text end
    if not priority.button:IsShown() then priority.button:Show() end
end
function AT.SetSmartShiftIcon(value)
    if not AT.char or not ordinary(value) or type(value)~="boolean" or shortClass()~="DRUID" then return end
    AT.char.smartShiftIcon=value
    priority.paint()
end
local function syncShift()
    if not AT.db or shortClass()~="DRUID" or call(InCombatLockdown)~=false or not AT.SyncSmartShiftAction then return end
    if AT.db.enabled==false then return AT.SyncSmartShiftAction(shiftIdle,false) end
    local command,why=AT.BuildSmartShiftMacro()
    if not command then
        -- A completely known new form bar that exceeds the native limit
        -- must not leave older stance indices on the character's owned
        -- macro. Never create a new idle macro; normal refresh restores
        -- it when a valid body becomes available.
        if why==shiftTooLong then AT.SyncSmartShiftAction(shiftIdle,false) end
        return false,why
    end
    return AT.SyncSmartShiftAction(command,false)
end
function AT.RefreshSmartShift()
    local ok,why,id,name=syncShift()
    if ok~=nil then
        priority.pending=ok~=true
        priority.missing=ok==true and not id
    end
    priority.paint()
    return ok,why,id,name
end
local function shiftPreferenceChanged()
    if AT.RefreshShiftChecks then AT.RefreshShiftChecks() end
    priority.pending=true
    if call(InCombatLockdown)~=false then
        priority.paint()
        return true,"Smart Shift preference saved. The macro will update when combat ends."
    end
    local ok,why=AT.RefreshSmartShift()
    return true,ok==false and why or nil
end
function AT.SetSmartShiftPreference(key)
    if not AT.db or not ordinary(key) or key~="bear" and key~="cat" then return false,"Choose Bear or Cat." end
    normalizeShiftPreference(key)
    return shiftPreferenceChanged()
end
function AT.SetSmartShiftTravel(enabled)
    if not AT.db or not ordinary(enabled) or type(enabled)~="boolean" then return false end
    AT.db.smartShiftTravel=enabled
    return shiftPreferenceChanged()
end
function AT.PickupSmartShiftMacro()
    if not AT.db or AT.db.enabled==false then return false,"Enable NQT first." end
    if call(InCombatLockdown)~=false then return false,"Leave combat before setting up Smart Shift." end
    local command,why=AT.BuildSmartShiftMacro()
    if not command or command==shiftIdle then return false,why end
    if not AT.SyncSmartShiftAction then return false,"WoW's macro editor is unavailable." end
    local ok,reason,id,name=AT.SyncSmartShiftAction(command,true)
    if ok then priority.missing=false;priority.pending=false;priority.paint() end
    return ok,reason,id,name
end
function AT.InitSmartShift()
    if AT.db and shortClass()=="DRUID" then normalizeShiftPreference(AT.GetSmartShiftPreference()) end
    if shiftFrame or shortClass()~="DRUID" or not CreateFrame then return end
    shiftFrame=CreateFrame("Frame")
    shiftFrame:SetScript("OnEvent",function(_,event)
        if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" then priority.cancel();return end
        AT.RefreshSmartShift()
    end)
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELLS_CHANGED","UPDATE_SHAPESHIFT_FORMS","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_LEAVING_WORLD"}) do
        pcall(shiftFrame.RegisterEvent,shiftFrame,event)
    end
    AT.RefreshSmartShift()
end
