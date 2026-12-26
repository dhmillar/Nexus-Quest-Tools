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
    if call(secrets.HasSecretRestrictions)==false then return true end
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
local function recipients()
    local list={{unit="player",subgroup=true}}
    if call(IsInRaid)==true then
        local groups={}
        local n=math.min(40,tonumber(call(GetNumGroupMembers)) or 0)
        local mine
        for i=1,n do
            local _,_,group=call(GetRaidRosterInfo,i)
            local unit="raid"..i
            groups[i]=group
            if call(UnitIsUnit,unit,"player")==true then mine=group end
        end
        for i=1,n do
            local unit="raid"..i
            if call(UnitIsUnit,unit,"player")~=true then
                list[#list+1]={unit=unit,subgroup=mine~=nil and mine==groups[i]}
            end
        end
    else
        local n=math.min(4,tonumber(call(GetNumSubgroupMembers)) or 0)
        for i=1,n do list[#list+1]={unit="party"..i,subgroup=true} end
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
local function auraSnapshot(unit,capture)
    local ids,names,unknownNames={},{},{}
    local records=capture and {} or nil
    local api=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not api and type(UnitBuff)~="function" then return end
    for i=1,80 do
        local name,id
        if not auraAllowed("ShouldUnitAuraIndexBeSecret",unit,i,"HELPFUL") then return end
        if api then
            local ok,a=pcall(api,unit,i,"HELPFUL")
            if not ok or not ordinary(a) then return end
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
local function makePlan(class,sharedSnapshots)
    if not plans[class] then return {} end
    if class=="ROGUE" then
        local main,_,_,_,off=call(GetWeaponEnchantInfo)
        if call(IsPlayerSpell,2842)==true or (tonumber(call(UnitLevel,"player")) or 0)>=20 then
            if main==false and call(GetInventoryItemID,"player",16) then return {{name="Apply main-hand poison",who="Use a poison from your bags."}} end
            if off==false and call(GetInventoryItemID,"player",17) then return {{name="Apply off-hand poison",who="Use a poison from your bags."}} end
        end
        return {}
    end
    local list,spells,units,snapshots={}, {}, recipients(),sharedSnapshots or {}
    local druid=class=="DRUID"
    local function get(key)
        if spells[key]==nil then spells[key]=spellFor(key) or false end
        return spells[key] or nil
    end
    local function check(key,r)
        local unit=r.unit
        local spell=get(key)
        if not spell or spell.mode=="self" and unit~="player" or spell.mode=="group" and not r.subgroup
            or spell.totem and call(GetTotemInfo,spell.totem)==true or not inRange(spell,unit,druid) then return end
        if snapshots[unit]==nil then snapshots[unit]=auraSnapshot(unit,class=="HUNTER" and unit=="player") or false end
        if hasAura(snapshots[unit],spell,druid)==false then
            local name,realm=currentName(unit)
            local identity=nameKey(name,realm)
            local castUnit=(spell.mode=="unit" and unit or "player")
            list[#list+1]={id=spell.id,name=spell.name,icon=spell.icon,unit=castUnit,
                identity=identity,recipientName=name,recipientRealm=realm,recipientGUID=castUnit~="player" and call(UnitGUID,unit) or nil,
                who=spell.mode=="group" and "Nearby party" or name or "You"}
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
                if (mark or trackThorns) and eligible(r.unit) then
                    -- Finish the player's own selected buffs before moving to group members.
                    -- Party Thorns never expands to other raid subgroups, and a
                    -- disabled option removes their reminders and manual cast targets.
                    if mark then check("mark",r) end
                    if trackThorns then check("thorns",r) end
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
    local known,method=pcall(function()return frame[key]end)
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
local function updateReminderClick(entry)
    if not clicker or call(InCombatLockdown)~=false then return end
    if not frameGetterMatches(clicker,"GetParent",UIParent,false)
        or not attributeMatches(clicker,"state-nqtbuffcombat","free") then clearReminderClick(clicker);return end
    if preview or not entryCurrent(entry) or not overlay:IsShown() then
        clearReminderClick(clicker)
        return
    end
    local x,y=call(overlay.GetCenter,overlay)
    local w,h=call(overlay.GetSize,overlay)
    local function finite(n)return type(n)=="number" and n==n and math.abs(n)<math.huge end
    if not (finite(x) and finite(y) and finite(w) and finite(h) and w>0 and h>0) then clearReminderClick(clicker);return end
    local scale=AT.GetSmartBuffAppearance()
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
local function createReminderClicker()
    if type(RegisterStateDriver)~="function" or call(InCombatLockdown)~=false then return end
    local b=clickerDraft or call(CreateFrame,"Button",nil,UIParent,"SecureActionButtonTemplate,SecureHandlerStateTemplate")
    if not b then return end
    clickerDraft=b -- Reuse an unarmed hidden draft if native setup was refused.
    if not frameGetterMatches(b,"GetParent",UIParent,false) or not clearReminderClick(b) or not secureCall(b.SetFrameStrata,b,"HIGH")
        or not secureCall(b.SetFrameLevel,b,overlay:GetFrameLevel()+3)
        or not secureCall(b.RegisterForClicks,b,"LeftButtonUp","RightButtonUp")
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
        if not entryCurrent(before) then clearReminderClick(self);return end
        AT.RefreshSmartBuff()
        local after=self.bound
        -- A current physical click is for the displayed action, not a
        -- newly occupied party slot or different queued spell.
        if not after or before.unit~=after.unit or before.id~=after.id or before.identity~=after.identity
            or before.recipientName~=after.recipientName or before.recipientRealm~=after.recipientRealm
            or before.recipientGUID~=after.recipientGUID then clearReminderClick(self) end
    end) then return end
    if not secureCall(b.SetScript,b,"PostClick",function(self,button)
        local entry=self.bound
        if button=="RightButton" and entry and AT.IsSmartBuffPaladin() and call(InCombatLockdown)==false then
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
        GameTooltip:SetText("Click to cast")
        if AT.IsSmartBuffPaladin() then GameTooltip:AddLine("Right-click to assign this character's blessing.") end
        GameTooltip:Show()
    end) then return end
    if not secureCall(b.SetScript,b,"OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end) then return end
    clickerDraft=nil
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
    if not entry or not entry.unit then return idleMacro end
    return "#showtooltip\n/cast [@"..entry.unit..",help,nodead,nocombat] "..entry.name
end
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
local function refreshBuffWatch(reminders,hunter,restore)
    if not watcher then return end
    watcherRestore=restore==true
    syncBuffScript((reminders or hunter or restore) and watcherHandler or nil)
    local wanted={
        PLAYER_ENTERING_WORLD=reminders or hunter, PLAYER_DEAD=hunter, SPELLS_CHANGED=reminders or hunter,
        GROUP_ROSTER_UPDATE=reminders or hunter, UNIT_AURA=reminders or hunter,
        UNIT_SPELLCAST_SUCCEEDED=hunter, PLAYER_REGEN_ENABLED=reminders or hunter or restore,
        PLAYER_TARGET_CHANGED=reminders and hunter, UNIT_TARGET=reminders and hunter,
        PLAYER_REGEN_DISABLED=reminders, UNIT_CONNECTION=reminders, UPDATE_INVENTORY_ALERTS=reminders,
        UNIT_INVENTORY_CHANGED=reminders, BAG_UPDATE_DELAYED=reminders, PLAYER_EQUIPMENT_CHANGED=reminders,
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
            if reminderTicker==ticket and ticket.handle and AT.db and AT.db.enabled~=false
                and AT.db.smartBuffEnabled==true then AT.RefreshSmartBuff() end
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
function AT.RefreshSmartBuff()
    if not AT.db or not AT.char then return end
    local enabled=AT.db.enabled~=false and AT.db.smartBuffEnabled==true
    local class=shortClass()
    local hunter=AT.db.enabled~=false and class=="HUNTER"
    local fighting=call(InCombatLockdown)~=false
    refreshBuffWatch(enabled,hunter,fighting and (syncedBody~=nil or clicker~=nil))
    local snapshots={}
    local plan=enabled and makePlan(class,snapshots) or nil
    local melee=enabled and class=="HUNTER" and hunterMeleeReminder(snapshots)
    if melee then plan={melee} end
    nextAction=plan and plan[1]
    if not overlay and (preview or nextAction) and createOverlay then
        local ok,created=pcall(createOverlay)
        if ok and ordinary(created) and created then overlay=created end
    end
    draw(plan)
    if fighting then return end
    if overlay and enabled and nextAction and nextAction.unit and nextAction.id and not preview and not clicker then
        clicker=createReminderClicker()
    end
    updateReminderClick(nextAction)
    local command=body(nextAction,class,AT.db.enabled~=false,snapshots)
    if AT.SyncSmartBuffAction and syncedBody~=command then
        if AT.SyncSmartBuffAction(command,false) then syncedBody=command end
    end
end
function AT.PickupSmartBuffMacro()
    if call(InCombatLockdown)~=false then return false,"Leave combat before setting up Smart Buff." end
    if not AT.db or AT.db.enabled==false then return false,"Enable NQT first." end
    if shortClass()~="HUNTER" and AT.db.smartBuffEnabled~=true then return false,"Enable Smart Buff in Classes first." end
    if shortClass()=="ROGUE" then return false,"Rogue poison reminders do not apply or choose poisons for you." end
    if not plans[shortClass()] then return false,"No supported buff spells for this class." end
    AT.RefreshSmartBuff()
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
        if not AT.db then return end
        local enabled=AT.db.enabled~=false and AT.db.smartBuffEnabled==true
        local hunter=AT.db.enabled~=false and shortClass()=="HUNTER"
        if not enabled and not hunter and not (event=="PLAYER_REGEN_ENABLED" and watcherRestore) then return end
        if event=="PLAYER_DEAD" then recentAspect=nil;return end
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
        if event=="UNIT_AURA" and (type(unit)~="string" or not (unit=="player" or unit:match("^party%d+$") or unit:match("^raid%d+$"))) then return end
        if event=="PLAYER_REGEN_ENABLED" or event=="GROUP_ROSTER_UPDATE" then AT.RefreshSmartBuff();return end
        if hunter and (event=="UNIT_AURA" and unit=="player" or AT.db.smartBuffEnabled and
            (event=="PLAYER_TARGET_CHANGED" or event=="UNIT_TARGET" and unit=="target")) then
            AT.RefreshSmartBuff();return
        end
        if event=="PLAYER_TARGET_CHANGED" or event=="UNIT_TARGET" then return end
        -- An accepted timer can lose its callback. An existing ordinary
        -- event may retire that exact stale receipt and arm a new one.
        local now=call(GetTime)
        if not ordinary(now) or type(now)~="number" or now~=now or now<0 or now==math.huge then now=nil end
        if queued and now then
            if not queued.started then queued.started=now
            elseif now<queued.started or now-queued.started>=.6 then queued=nil end
        end
        if (not enabled and not hunter) or queued or not (C_Timer and C_Timer.After) then return end
        local ticket,arming={started=now},true
        queued=ticket
        local gen=callbackGen
        local ok,result=pcall(C_Timer.After,.3,function()
            if gen~=callbackGen or queued~=ticket then return end
            queued=nil
            if not arming then AT.RefreshSmartBuff() end
        end)
        arming=false
        if queued==ticket and (not ok or not ordinary(result) or result==false) then queued=nil end
    end
    AT.RefreshSmartBuff()
end


-- Smart Shift: a native, character-specific macro. No spell is ever cast by
-- addon code. Stance numbers come from the current learned shapeshift bar.
local shiftIDs={[5487]="bear",[9634]="bear",[768]="cat",[1066]="aquatic",[783]="travel"}
local shiftFrame
local shiftIdle="#showtooltip\n/stopmacro"
local shiftTooLong="Smart Shift exceeds WoW's macro limit in this language."
function AT.GetSmartShiftPreference()
    return AT.db and safe(AT.db.smartShiftCat)==true and safe(AT.db.smartShiftBear)~=true and "cat" or "bear"
end
local function normalizeShiftPreference(key)
    if not AT.db then return end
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
        if key then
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
function AT.RefreshSmartShift()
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
function AT.SetSmartShiftPreference(key)
    if not AT.db or not ordinary(key) or key~="bear" and key~="cat" then return false,"Choose Bear or Cat." end
    normalizeShiftPreference(key)
    if call(InCombatLockdown)~=false then return true,"Smart Shift preference saved. The macro will update when combat ends." end
    local ok,why=AT.RefreshSmartShift()
    return true,ok==false and why or nil
end
function AT.PickupSmartShiftMacro()
    if not AT.db or AT.db.enabled==false then return false,"Enable NQT first." end
    if call(InCombatLockdown)~=false then return false,"Leave combat before setting up Smart Shift." end
    local command,why=AT.BuildSmartShiftMacro()
    if not command or command==shiftIdle then return false,why end
    if not AT.SyncSmartShiftAction then return false,"WoW's macro editor is unavailable." end
    return AT.SyncSmartShiftAction(command,true)
end
function AT.InitSmartShift()
    if AT.db then normalizeShiftPreference(AT.GetSmartShiftPreference()) end
    if shiftFrame or shortClass()~="DRUID" or not CreateFrame then return end
    shiftFrame=CreateFrame("Frame")
    shiftFrame:SetScript("OnEvent",function() AT.RefreshSmartShift() end)
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","SPELLS_CHANGED","UPDATE_SHAPESHIFT_FORMS","PLAYER_REGEN_ENABLED"}) do
        pcall(shiftFrame.RegisterEvent,shiftFrame,event)
    end
    AT.RefreshSmartShift()
end
