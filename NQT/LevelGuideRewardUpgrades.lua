-- Read-only advisory comparison for the leveling Guide. No item use,
-- equipping, quest selection, acceptance, turn-in or reward choice.
-- Current 71619 native API contracts verified against Gethe/wow-ui-source
-- export 2b3f09328bec9bc7ccc08aa3a15090d0307d86ac:
-- ItemDocumentation.lua, SpecializationInfoDocumentation.lua and
-- Interface/AddOns/Blizzard_UIPanels_Game/Vanilla/QuestInfo.lua.
local _,AT=...
local MAXID,MAXITEMREQUESTS=2147483647,8
local function plain(v) return not issecretvalue or not issecretvalue(v) end
local function field(t,k)
    if plain(t) and type(t)=="table" and plain(t[k]) then return t[k] end
end
local function integer(n,lo,hi)
    return plain(n) and type(n)=="number" and n>=lo and n<=hi and n%1==0
end
local function id(n) return integer(n,1,MAXID) end
local function positiveNumber(n)
    return plain(n) and type(n)=="number" and n>0 and n<math.huge
end
local function caption(s)
    return plain(s) and type(s)=="string" and #s>0 and #s<=256
        and not s:find("[%c|]") and s or nil
end
local function linkID(link)
    if not plain(link) or type(link)~="string" or #link>4096 then return end
    local n=tonumber(link:match("|Hitem:(%d+):") or link:match("|Hitem:(%d+)|h"))
    if id(n) then return n end
end
local function call(fn,...)
    if type(fn)~="function" then return false end
    local r={pcall(fn,...)}
    if r[1]~=true then return false end
    for i=2,20 do if not plain(r[i]) then return false end end
    return true,unpack(r,2,20)
end
local function read(fn,...)
    local ok,a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s=call(fn,...)
    if ok then return a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s end
end
local function showing(frame)
    return frame and read(frame.IsVisible,frame)==true
end
local function currentBuild()
    local version,build,_,interface=read(GetBuildInfo)
    if version=="1.60.1" and tonumber(build)==71619 and interface==16001 then return 71619 end
end

-- Conservative, explicitly heuristic profiles. We require a strict Pareto
-- improvement in the relevant native item stats, not an item-level-only or
-- theoretical best-in-slot claim. Weights order possible upgrades only.
local COMMON={str=1,agi=1,int=1,sta=.55,spi=.4,armor=.02}
local profiles={
    strength={str=1,agi=.45,sta=.55,ap=.5,crit=.8,hit=1.0,haste=.6,armor=.02,expertise=.8},
    agility={agi=1,str=.35,sta=.55,ap=.5,crit=.8,hit=1.0,haste=.6,armor=.02,expertise=.8},
    ranged={agi=1,sta=.55,int=.35,ap=.4,rap=.5,rangedCrit=.8,rangedHit=1.0,rangedHaste=.6,armor=.02},
    caster={int=1,sta=.55,spi=.35,spellDmg=1.1,spellCrit=.8,spellHit=1.0,spellHaste=.6,mp5=.65,armor=.02},
    healer={int=1,sta=.55,spi=.8,healing=1.1,spellCrit=.5,spellHaste=.6,mp5=1,armor=.02},
    tankStr={str=.65,agi=.7,sta=1,armor=.055,defense=1,block=.85,blockValue=.6,dodge=.9,parry=.9,ap=.25,hit=.65,expertise=.7},
    tankAgi={agi=1,str=.45,sta=1,armor=.055,defense=.9,dodge=1,ap=.25,hit=.6,expertise=.7},
    tankHybrid={str=.5,agi=.55,sta=1,int=.45,spellDmg=.6,armor=.055,defense=1,block=.85,blockValue=.6,dodge=.9,parry=.8,hit=.6,spellHit=.6},
    sharedStr={str=COMMON.str,sta=COMMON.sta,armor=COMMON.armor},
    sharedInt={int=COMMON.int,sta=COMMON.sta,spi=COMMON.spi,armor=COMMON.armor},
}
local classNames={[1]="WARRIOR",[2]="PALADIN",[3]="HUNTER",[4]="ROGUE",[5]="PRIEST",
    [7]="SHAMAN",[8]="MAGE",[9]="WARLOCK",[11]="DRUID"}
local classFallback={[1]="sharedStr",[3]="ranged",[4]="agility",[5]="sharedInt",[8]="caster",[9]="caster"}
-- Classic/Forever can legitimately have no specialization ID, even with
-- talent points spent. Compare each relevant class profile independently;
-- do not label one as the player's actual talent tree or role.
local alternateProfiles={
    [2]={{"strength","Melee"},{"tankHybrid","Tank"},{"healer","Healing"},{"caster","Spell damage"}},
    [7]={{"strength","Melee"},{"agility","Agility melee"},{"tankHybrid","Tank"},{"caster","Caster"},{"healer","Healing"}},
    [11]={{"agility","Feral damage"},{"tankAgi","Bear tank"},{"caster","Balance"},{"healer","Restoration"}},
}
local function profileFor(class,role,stat)
    if role=="HEALER" and stat==4 and (class==2 or class==5 or class==7 or class==11) then return "healer" end
    if role=="TANK" then
        if class==1 and stat==1 then return "tankStr" end
        if class==2 and (stat==1 or stat==4) or class==7 and (stat==1 or stat==2 or stat==4) then return "tankHybrid" end
        if class==11 and stat==2 then return "tankAgi" end
    end
    if role=="DAMAGER" then
        if class==1 and stat==1 or class==2 and stat==1 or class==7 and stat==1 then return "strength" end
        if class==3 and stat==2 then return "ranged" end
        if (class==4 or class==7 or class==11) and stat==2 then return "agility" end
        if (class==5 or class==7 or class==8 or class==9 or class==11 or class==2) and stat==4 then return "caster" end
    end
end

local function playerContext()
    if not (AT.db and AT.db.enabled==true and currentBuild()
        and read(InCombatLockdown)==false) then return nil,"Waiting for a safe current-build player context" end
    local className,token,class=read(UnitClass,"player")
    local _,_,race=read(UnitRace,"player")
    local guid,faction,level=read(UnitGUID,"player"),read(UnitFactionGroup,"player"),read(UnitLevel,"player")
    if not (classNames[class] and classNames[class]==token and caption(className) and id(race)
        and type(guid)=="string" and guid:match("^Player%-%d+%-%x+$")
        and (faction=="Alliance" or faction=="Horde") and id(level)
        and type(AT.char)=="table") then return nil,"Player class, race or identity unavailable" end
    local spec=C_SpecializationInfo
    local index=read(spec and spec.GetSpecialization)
    local specID,name,role,stat,spent
    if id(index) then
        local a,b,_,_,c,d,e=read(spec and spec.GetSpecializationInfo,index)
        if id(a) and caption(b) and read(spec.GetClassIDFromSpecID,a)==class then
            specID,name,role,stat,spent=a,b,c,d,e
        end
    end
    local key=specID and positiveNumber(spent) and profileFor(class,role,stat) or nil
    local label,alternatives
    if key then label=className.." / "..name
    else
        key=classFallback[class]
        alternatives=alternateProfiles[class]
        if alternatives then
            key="class-"..class
            label=className.." · Role options"
        elseif key then label=className.." · Class profile"
        else return nil,"Current class profile unavailable" end
        specID=nil
    end
    return {class=class,race=race,token=token,guid=guid,faction=faction,level=level,
        owner=AT.char,profile=key,weights=profiles[key],alternatives=alternatives,specID=specID,specLabel=label}
end
local function samePlayer(p)
    local now=playerContext()
    return now and now.owner==p.owner and now.guid==p.guid and now.faction==p.faction
        and now.level==p.level and now.class==p.class and now.race==p.race
        and now.specID==p.specID and now.profile==p.profile
end
local function snapshotMatches(s,p)
    local k=field(s,"levelingOfferIdentity")
    return field(s,"historyLoaded")==true and field(s,"level")==p.level
        and field(k,"owner")==p.owner and field(k,"guid")==p.guid
        and field(k,"faction")==p.faction and field(k,"level")==p.level
        and field(k,"class")==p.class and field(k,"race")==p.race
        and type(field(s,"completed"))=="table"
end

-- Native equip locations and real slot lookups. Two hands are never
-- compared to one hand; no offhand eligibility is inferred for generic
-- one-handed weapons. Exclude cosmetic, bags, tools and ammo.
local SLOT_NAMES={"HeadSlot","NeckSlot","ShoulderSlot","ChestSlot","WaistSlot","LegsSlot","FeetSlot",
    "WristSlot","HandsSlot","Finger0Slot","Finger1Slot","Trinket0Slot","Trinket1Slot","BackSlot",
    "MainHandSlot","SecondaryHandSlot","RangedSlot"}
local slotsFor={
    INVTYPE_HEAD={"HeadSlot"},INVTYPE_NECK={"NeckSlot"},INVTYPE_SHOULDER={"ShoulderSlot"},
    INVTYPE_CHEST={"ChestSlot"},INVTYPE_ROBE={"ChestSlot"},INVTYPE_WAIST={"WaistSlot"},
    INVTYPE_LEGS={"LegsSlot"},INVTYPE_FEET={"FeetSlot"},INVTYPE_WRIST={"WristSlot"},
    INVTYPE_HAND={"HandsSlot"},INVTYPE_FINGER={"Finger0Slot","Finger1Slot"},
    INVTYPE_TRINKET={"Trinket0Slot","Trinket1Slot"},INVTYPE_CLOAK={"BackSlot"},
    INVTYPE_WEAPON={"MainHandSlot"},INVTYPE_WEAPONMAINHAND={"MainHandSlot"},
    INVTYPE_2HWEAPON={"MainHandSlot"},INVTYPE_WEAPONOFFHAND={"SecondaryHandSlot"},
    INVTYPE_SHIELD={"SecondaryHandSlot"},INVTYPE_HOLDABLE={"SecondaryHandSlot"},
    INVTYPE_RANGED={"RangedSlot"},INVTYPE_RANGEDRIGHT={"RangedSlot"},INVTYPE_THROWN={"RangedSlot"},
    INVTYPE_RELIC={"RangedSlot"},
}
local SLOT_LABELS={HeadSlot="Head",NeckSlot="Neck",ShoulderSlot="Shoulder",ChestSlot="Chest",
    WaistSlot="Waist",LegsSlot="Legs",FeetSlot="Feet",WristSlot="Wrist",HandsSlot="Hands",
    Finger0Slot="Ring 1",Finger1Slot="Ring 2",Trinket0Slot="Trinket 1",Trinket1Slot="Trinket 2",
    BackSlot="Back",MainHandSlot="Main hand",SecondaryHandSlot="Off hand",RangedSlot="Ranged"}

-- Native ITEM_MOD labels are locale-independent. Aliases within a stat
-- intentionally use the larger value rather than counting the same stat twice.
local statNames={
    str={"ITEM_MOD_STRENGTH_SHORT","ITEM_MOD_STRENGTH"},
    agi={"ITEM_MOD_AGILITY_SHORT","ITEM_MOD_AGILITY"},
    int={"ITEM_MOD_INTELLECT_SHORT","ITEM_MOD_INTELLECT"},
    sta={"ITEM_MOD_STAMINA_SHORT","ITEM_MOD_STAMINA"},
    spi={"ITEM_MOD_SPIRIT_SHORT","ITEM_MOD_SPIRIT"},
    armor={"ITEM_MOD_ARMOR_SHORT","ITEM_MOD_ARMOR","RESISTANCE0_NAME"},
    ap={"ITEM_MOD_ATTACK_POWER_SHORT","ITEM_MOD_ATTACK_POWER"},
    rap={"ITEM_MOD_RANGED_ATTACK_POWER_SHORT","ITEM_MOD_RANGED_ATTACK_POWER"},
    sp={"ITEM_MOD_SPELL_POWER_SHORT","ITEM_MOD_SPELL_POWER"},
    spellDmg={"ITEM_MOD_SPELL_DAMAGE_DONE_SHORT","ITEM_MOD_SPELL_DAMAGE_DONE"},
    healing={"ITEM_MOD_HEALING_DONE_SHORT","ITEM_MOD_HEALING_DONE"},
    crit={"ITEM_MOD_CRIT_RATING_SHORT","ITEM_MOD_CRIT_MELEE_RATING_SHORT"},
    rangedCrit={"ITEM_MOD_CRIT_RATING_SHORT","ITEM_MOD_CRIT_RANGED_RATING_SHORT"},
    hit={"ITEM_MOD_HIT_RATING_SHORT","ITEM_MOD_HIT_MELEE_RATING_SHORT"},
    rangedHit={"ITEM_MOD_HIT_RATING_SHORT","ITEM_MOD_HIT_RANGED_RATING_SHORT"},
    spellCrit={"ITEM_MOD_CRIT_SPELL_RATING_SHORT","ITEM_MOD_SPELL_CRIT_RATING_SHORT","ITEM_MOD_CRIT_RATING_SHORT"},
    spellHit={"ITEM_MOD_HIT_SPELL_RATING_SHORT","ITEM_MOD_SPELL_HIT_RATING_SHORT","ITEM_MOD_HIT_RATING_SHORT"},
    haste={"ITEM_MOD_HASTE_RATING_SHORT","ITEM_MOD_HASTE_MELEE_RATING_SHORT"},
    rangedHaste={"ITEM_MOD_HASTE_RATING_SHORT","ITEM_MOD_HASTE_RANGED_RATING_SHORT"},
    spellHaste={"ITEM_MOD_HASTE_RATING_SHORT","ITEM_MOD_HASTE_SPELL_RATING_SHORT"},
    mp5={"ITEM_MOD_MANA_REGENERATION_SHORT","ITEM_MOD_MANA_REGENERATION"},
    defense={"ITEM_MOD_DEFENSE_SKILL_RATING_SHORT","ITEM_MOD_DEFENSE_SKILL_RATING"},
    dodge={"ITEM_MOD_DODGE_RATING_SHORT","ITEM_MOD_DODGE_RATING"},
    parry={"ITEM_MOD_PARRY_RATING_SHORT","ITEM_MOD_PARRY_RATING"},
    block={"ITEM_MOD_BLOCK_RATING_SHORT","ITEM_MOD_BLOCK_RATING"},
    blockValue={"ITEM_MOD_BLOCK_VALUE_SHORT","ITEM_MOD_BLOCK_VALUE"},
    expertise={"ITEM_MOD_EXPERTISE_RATING_SHORT","ITEM_MOD_EXPERTISE_RATING"},
}
-- Universal ratings apply to each role. School-specific ratings
-- are aliases only inside their own profile, never across roles.
local statLabels={rangedCrit="Crit",rangedHit="Hit",rangedHaste="Haste",spellHaste="Haste",
    str="Str",agi="Agi",int="Int",sta="Sta",spi="Spi",armor="Armor",ap="AP",rap="RAP",sp="Spell power",
    spellDmg="Spell damage",healing="Healing",crit="Crit",hit="Hit",spellCrit="Spell crit",spellHit="Spell hit",
    haste="Haste",mp5="Mana regen",defense="Defense",dodge="Dodge",parry="Parry",block="Block",
    blockValue="Block value",expertise="Expertise"}
local function readStats(link)
    local t=read(C_Item and C_Item.GetItemStats,link)
    if not plain(t) or type(t)~="table" then return end
    local out={}
    for k,v in pairs(t) do
        if not plain(k) or type(k)~="string" or not plain(v) or type(v)~="number"
            or v~=v or v<0 or v>=math.huge or v>MAXID then return end
    end
    for stat,keys in pairs(statNames) do
        local n=0
        for _,k in ipairs(keys) do local val=field(t,k);if val and val>n then n=val end end
        out[stat]=n
    end
    -- Combined spell power already includes its damage/heal components on
    -- some clients. Never double count the same native item budget.
    out.spellDmg=math.max(out.spellDmg,out.sp)
    out.healing=math.max(out.healing,out.sp)
    return out
end
local function exactItem(info,expected)
    if type(C_Item)~="table" or not id(expected) or read(C_Item.IsItemDataCachedByID,expected)~=true then return end
    local instant,_,_,equipLoc,_,class,sub=read(C_Item.GetItemInfoInstant,info)
    local name,link,quality,ilvl,minLevel,_,_,_,loc,icon,_,classID,subID=read(C_Item.GetItemInfo,info)
    if instant~=expected or linkID(link)~=expected or not caption(name) or not id(ilvl)
        or not integer(minLevel,0,100) or equipLoc~=loc or not slotsFor[loc]
        or class~=classID or sub~=subID or (class~=2 and class~=4) or not integer(sub,0,50)
        or not integer(quality,0,10) or not id(icon) then return end
    -- A fixed database ID can return a canonical base link. An equipped
    -- or native quest-reward link must keep its exact variation/suffix.
    local exact=type(info)=="string" and linkID(info)==expected and info or link
    local stats=readStats(exact)
    if not stats then return end
    return {id=expected,name=name,link=exact,quality=quality,ilvl=ilvl,minLevel=minLevel,
        loc=loc,icon=icon,class=class,sub=sub,stats=stats}
end
local function gearSnapshot()
    local slots,byID,used,ready={},{},{},0
    for _,name in ipairs(SLOT_NAMES) do
        local slot=read(GetInventorySlotInfo,name)
        if id(slot) and slot<=19 and not used[slot] then
            used[slot]=true
            local ok,i=call(GetInventoryItemID,"player",slot)
            local good,link=call(GetInventoryItemLink,"player",slot)
            local texOK,tex=call(GetInventoryItemTexture,"player",slot)
            local e={slotID=slot,state="unknown"}
            if ok and good and texOK then
                if i==nil and link==nil and tex==nil then e.state="empty"
                elseif id(i) and linkID(link)==i then
                    byID[i]=true
                    e.id=i;e.link=link
                    local item=exactItem(link,i)
                    if item then e.state="ready";e.item=item;e.id=i;e.link=link;ready=ready+1 end
                end
            end
            slots[name]=e
        end
    end
    -- A completely cold character can briefly look naked. Until at least
    -- one exact equipped item is resolved, treat empty-looking slots as
    -- unknown (a genuinely naked character is conservatively withheld).
    if ready==0 then for _,e in pairs(slots) do if e.state=="empty" then e.state="unknown" end end end
    return slots,byID
end
local function sameShape(new,old)
    if new.class~=old.class then return false end
    -- No weapon type or hand-combination change inferred from item level.
    if new.class==2 then return new.sub==old.sub and new.loc==old.loc end
    if new.loc~=old.loc and not (new.loc=="INVTYPE_CHEST" and old.loc=="INVTYPE_ROBE"
        or new.loc=="INVTYPE_ROBE" and old.loc=="INVTYPE_CHEST") then return false end
    -- Native usability already established for the current character.
    -- Allow increasing armor tiers (e.g. Druid cloth -> leather), never
    -- silently trade a higher armor tier for a lower one. Accessories
    -- and other subclasses still require exact same subtype.
    if new.sub==old.sub then return true end
    return new.class==4 and old.class==4 and new.sub>=1 and new.sub<=4
        and old.sub>=1 and old.sub<=4 and new.sub>old.sub
end
local function delta(upgrade,old,weights)
    local points,parts=0,{}
    local ordered={}
    for stat,weight in pairs(weights) do ordered[#ordered+1]={stat,weight} end
    table.sort(ordered,function(a,b)return a[2]~=b[2] and a[2]>b[2] or a[2]==b[2] and a[1]<b[1] end)
    for _,r in ipairs(ordered) do
        local stat,w=r[1],r[2]
        local d=upgrade.stats[stat]-(old and old.stats[stat] or 0)
        -- All tracked relevant stats must be non-regressive.
        if d<0 then return end
        if d>0 then
            points=points+d*w
            parts[#parts+1]=("+"..(d%1==0 and ("%d"):format(d) or ("%.1f"):format(d)).." "..statLabels[stat])
        end
    end
    if points<=0 then return end
    return points,table.concat(parts,", ")
end
local requested={}
local function request(id,ctx)
    local now=read(GetTime)
    if not positiveNumber(now) then return "unknown" end
    local provider=C_Item
    local load=field(provider,"RequestLoadItemDataByID")
    if type(load)~="function" then return "unknown" end
    local last=requested[id]
    if last and (last.provider~=provider or last.load~=load or now<last.at) then
        -- A positively replaced API or clock epoch must not inherit an
        -- unrelated request's backoff.
        requested[id]=nil;last=nil
    end
    if last and now-last.at<last.delay then return last.accepted and "pending" or "unknown" end
    if ctx.remaining<=0 then return "pending" end
    ctx.remaining=ctx.remaining-1
    local ok,result=call(load,id)
    local accepted=ok and (result==nil or result==true)
    local count=last and last.accepted==accepted and math.min(4,last.count+1) or 1
    -- Accepted requests cool down, but do not permanently blacklist a
    -- reward after two attempts. Rejected/opaque requests are not
    -- advertised as loading; only a later ordinary refresh can retry.
    local delay=accepted and math.min(120,30*2^(count-1)) or math.min(60,5*2^(count-1))
    requested[id]={at=now,count=count,accepted=accepted,delay=delay,provider=provider,load=load}
    return accepted and "pending" or "unknown"
end
local function requestEquippedData(slots,ctx,cover)
    for _,slot in ipairs(SLOT_NAMES) do
        local e=slots[slot]
        if not e or e.state=="unknown" then
            cover.unknownGear=cover.unknownGear+1
            if e and id(e.id) then cover.itemEventIDs[e.id]=true end
            if e and e.id and read(C_Item and C_Item.IsItemDataCachedByID,e.id)~=true then
                if request(e.id,ctx)=="pending" then cover.pendingGear=cover.pendingGear+1 end
            end
        end
    end
end
local function candidateItem(itemKey,p,ctx,rewardLink)
    if type(C_Item)~="table" then return nil,"unknown" end
    local info=rewardLink and linkID(rewardLink)==itemKey and rewardLink or itemKey
    local itemID,_,_,loc,_,class,sub=read(C_Item.GetItemInfoInstant,info)
    if itemID~=itemKey or type(loc)~="string" or not integer(class,0,50)
        or not integer(sub,0,50) then
        if read(C_Item.IsItemDataCachedByID,itemKey)~=true then return nil,request(itemKey,ctx) end
        return nil,"unknown"
    end
    if (class~=2 and class~=4) or not slotsFor[loc] then return nil,"not-equipment" end
    if read(C_Item.IsItemDataCachedByID,itemKey)~=true then
        return nil,request(itemKey,ctx)
    end
    local item=exactItem(info,itemKey)
    if not item then return nil,"unknown" end
    local equipped,usable=read(C_Item.IsEquippableItem,info),read(C_Item.IsUsableItem,info)
    if equipped~=true or usable~=true or item.minLevel>p.level then
        if equipped==nil or usable==nil then return nil,"unknown" end
        return nil,"not-usable"
    end
    -- Optional native spec restriction: nonempty positive data may
    -- exclude an item. Empty/unavailable data is not a spec witness.
    local allowed=read(C_Item.GetItemSpecInfo,info)
    if type(allowed)=="table" then
        local seen,count=false,0
        for _,s in pairs(allowed) do
            if not id(s) then return nil,"unknown" end
            count=count+1
            if p.specID==s or not p.specID and read(C_SpecializationInfo and C_SpecializationInfo.GetClassIDFromSpecID,s)==p.class then
                seen=true
            end
        end
        if count>0 and not seen then return nil,"not-usable" end
    end
    return item,"known"
end
local function compareItem(item,p,slots,byID)
    if byID[item.id] then return nil,"equipped" end
    local best,unknown
    local off,main=slots.SecondaryHandSlot,slots.MainHandSlot
    for _,slotName in ipairs(slotsFor[item.loc] or {}) do
        local e=slots[slotName]
        if not e or e.state=="unknown" then unknown=true
        else
            local old=e.item
            local compatible
            if old then
                compatible=sameShape(item,old) and item.ilvl>=old.ilvl
            elseif e.state=="empty" then
                compatible=true
                -- Never suggest replacing a two-hand / one-hand combination
                -- on the basis of an apparently empty single slot.
                if slotName=="MainHandSlot" and item.loc=="INVTYPE_2HWEAPON"
                    and not (off and off.state=="empty") then compatible=false end
                if slotName=="SecondaryHandSlot" and not (main and main.state=="ready"
                    and main.item.loc~="INVTYPE_2HWEAPON") then compatible=false end
            end
            if compatible then
                local score,stats,roleLabel
                if p.alternatives then
                    -- Each independently improving profile has its own exact
                    -- positive deltas. The strongest heuristic orders the
                    -- item, and its role label is shown on the row itself.
                    for _,profile in ipairs(p.alternatives) do
                        local value,parts=delta(item,old,profiles[profile[1]])
                        if value and (not score or value>score) then
                            score,stats,roleLabel=value,parts,profile[2]
                        end
                    end
                else score,stats=delta(item,old,p.weights) end
                if score and (not best or score>best.score) then
                    best={score=score,statDelta=stats,roleLabel=roleLabel,slotID=e.slotID,slotName=SLOT_LABELS[slotName],
                        oldItemName=old and old.name or "Empty slot",oldItemID=old and old.id,oldItemLink=e.link,
                        itemLevel=item.ilvl,oldItemLevel=old and old.ilvl or 0}
                end
            end
        end
    end
    if best then return best,"known" end
    return nil,unknown and "unknown" or "not-upgrade"
end

local function coverage()
    return {questCount=0,currentQuests=0,priorQuests=0,nativeQuests=0,unknownQuests=0,partialQuests=0,
        itemCount=0,analyzedItems=0,unknownItems=0,pendingItems=0,partialItems=0,unknownGear=0,pendingGear=0,fullCount=0,complete=false,
        itemEventIDs={},itemEventUnknown=false,
        status="Read-only possible stat upgrades"}
end
-- A separately signed current reward row for an ordinary native-held-only
-- quest. Do not promote the supplemental catalog into zone eligibility.
-- Consumers receive only the exact currently held reward record.
function AT.GetCurrentHeldLevelGuideRewardRecord(qid)
    if not id(qid) or not currentBuild() or field(AT.ForeverLevelGuideQuests,qid) then return end
    local r=field(AT.ForeverCurrentHeldLevelGuideRewards71619,qid)
    local d=read(AT.GetCurrentHeldLevelGuideQuestDetail,qid)
    local signature=field(r,12)
    if not (r and d and d==field(AT.ForeverCurrentHeldQuestDetails71619,qid)
        and r[1]==71619 and d[9]==r[2] and d[1]==r[3] and d[2]==r[4]
        and d[3]==r[5] and d[4]==r[6] and d[5]==r[7] and d[8]==r[8]
        and signature and d[6]==signature[1] and d[7]==signature[2]
        and type(d[10])=="table" and type(signature[3])=="table"
        and #d[10]==#signature[3]) then return end
    for i,o in ipairs(signature[3]) do
        local a=field(d[10],i)
        if not (a and a[1]==o[1] and a[2]==o[2] and a[3]==o[3]) then return end
    end
    local owner,guid,log=AT.char,read(UnitGUID,"player"),C_QuestLog
    local _,_,race=read(UnitRace,"player")
    local _,_,class=read(UnitClass,"player")
    local faction,level=read(UnitFactionGroup,"player"),read(UnitLevel,"player")
    local side=faction=="Alliance" and 1 or faction=="Horde" and 2
    local index=read(log and log.GetLogIndexForQuestID,qid)
    local row=id(index) and read(log.GetInfo,index)
    if not (type(owner)=="table" and caption(guid) and guid:match("^Player%-%d+%-%x+$") and side and id(race) and classNames[class]
        and id(level) and level>=d[1]
        and read(AT.QuestCatalogRaceAllows,d[5],race,side)==true
        and (d[8]==0 or math.floor(d[8]/2^(class-1))%2==1)
        and (r[13]==0 or r[13]==class or type(r[13])=="table" and (r[13][1]==class or r[13][2]==class))
        and (r[14]==nil or r[14]==0 or r[14]==side)
        and field(row,"questID")==qid and field(row,"title")==d[9] and field(row,"level")==d[2]
        and read(log.IsFailed,qid)==false and read(log.IsQuestDisabledForSession,qid)==false
        and read(log.IsQuestFlaggedCompleted,qid)==false
        and read(AT.GetCurrentHeldLevelGuideQuestDetail,qid)==d
        and owner==AT.char and guid==read(UnitGUID,"player") and log==C_QuestLog
        and faction==read(UnitFactionGroup,"player") and level==read(UnitLevel,"player")
        and side and currentBuild()) then return end
    local _,_,nowRace=read(UnitRace,"player")
    local _,_,nowClass=read(UnitClass,"player")
    local finalIndex=read(log.GetLogIndexForQuestID,qid)
    local finalRow=id(finalIndex) and read(log.GetInfo,finalIndex)
    if not (index==finalIndex and field(finalRow,"questID")==qid
        and field(finalRow,"title")==d[9] and field(finalRow,"level")==d[2]
        and field(finalRow,"isHeader")==false and field(finalRow,"isHidden")==false
        and field(finalRow,"isTask")==false and nowRace==race and nowClass==class
        and read(log.IsOnQuest,qid)==true and read(log.IsFailed,qid)==false
        and read(log.IsQuestDisabledForSession,qid)==false
        and read(log.IsQuestFlaggedCompleted,qid)==false and owner==AT.char and log==C_QuestLog
        and guid==read(UnitGUID,"player") and faction==read(UnitFactionGroup,"player")
        and level==read(UnitLevel,"player") and currentBuild()) then return end
    return r,d
end
local function sourceFor(q)
    local r=AT.ForeverLevelGuideEquipmentRewards and AT.ForeverLevelGuideEquipmentRewards[q.id]
    local d=AT.ForeverLevelGuideQuests and AT.ForeverLevelGuideQuests[q.id]
    if not d and q.held==true then r,d=AT.GetCurrentHeldLevelGuideRewardRecord(q.id) end
    if not (r and d and r[2]==q.name and r[3]==q.min and r[4]==q.level and d[9]==r[2]
        and d[1]==r[3] and d[2]==r[4] and d[3]==r[5] and d[4]==r[6] and d[5]==r[7]
        and d[8]==r[8] and (r[1]==71619 or r[1]==71542 or r[1]==71139)) then return end
    return r[1],r[9],r[10],r[11]==true
end
local function dungeonZone(name,place)
    local map=read(AT.GetDungeonEntranceZone,name)
    if id(map) then return map end
    if place and id(place.map) then return place.map end
end
local function zoneQuestIDs(s,zoneMap,onlyID)
    local records,best,byName={}, {}, {}
    -- The zone card already computes exact character-scoped attribution:
    -- outdoor dungeon contacts, current hand-ins, signed cross-zone work,
    -- and duplicate/variant retirement. Reuse that same passive receipt
    -- instead of independently reducing every dungeon to its entrance.
    local useForecast=zoneMap and type(AT.GetLevelingZoneOpportunityStats)=="function"
    local forecast
    if useForecast then
        local zones=read(AT.GetLevelingZoneOpportunityStats,s)
        local zone=field(zones,"zone:"..zoneMap)
        forecast=field(zone,"forecastByID")
    end
    -- Only IDs present in this exact zone forecast can ever pass the
    -- identity test below. Keep every witness for those IDs in original
    -- order, including dungeon contacts and off-chart catalog records.
    local function wanted(qid)
        return (not onlyID or qid==onlyID) and (not useForecast or field(forecast,qid))
    end
    for _,p in ipairs(s.places or {}) do
        if p.kind=="dungeon" and caption(p.name) then byName[p.name]=p end
        for _,q in ipairs(p.quests or {}) do
            if id(q.id) and wanted(q.id) and (not best[q.id] or q.held and not best[q.id].held
                or q.confirmed and not best[q.id].confirmed) then best[q.id]=q end
        end
        for _,q in ipairs(p.lockedChains or {}) do if id(q.id) and wanted(q.id) and not best[q.id] then best[q.id]=q end end
        for k,q in pairs(p.top10Catalog or {}) do
            if id(k) and wanted(k) and q.id==k and q.top10Eligible==true and not records[k] then records[k]={place=p,row=q} end
        end
    end
    for _,p in ipairs(s.places or {}) do
        for _,q in ipairs(p.quests or {}) do
            if id(q.id) and wanted(q.id) and not records[q.id] and q.top10Eligible==true and q.eligible==true and q.confirmed
                and (q.held or q.status=="Pick up") then
                records[q.id]={place=p,row={id=q.id,name=q.name,min=q.min,level=q.level,
                    held=q.held,offered=q.status=="Pick up"}}
            end
        end
    end
    local out={}
    for qid,entry in pairs(records) do
        local p,r,q=entry.place,entry.row,best[qid]
        if (not onlyID or qid==onlyID) and id(r.min) and r.min<=s.level and id(r.level) and caption(r.name)
            and field(s.completed,qid)==false and not field(s.hiddenQuestIDs,qid)
            and not field(s.pendingAccepted,qid) and not field(s.retiredPending,qid)
            and not (q and (q.journeyFailed or q.journeyUnavailable or q.journeyActiveRepeat)) then
            local here,names
            if not zoneMap then here=true
            elseif useForecast then
                local f=field(forecast,qid)
                here=field(f,"id")==qid and field(f,"name")==r.name
                    and field(f,"min")==r.min and field(f,"level")==r.level
                    and field(f,"held")== (r.held==true)
                names=here and caption(field(f,"dungeon")) and true or false
            else
                local membership=read(AT.ForeverDungeonsForQuest,qid)
                if type(membership)=="table" then
                    for _,n in ipairs(membership) do
                        if caption(n) and dungeonZone(n,byName[n])==zoneMap then here=true;names=true end
                    end
                elseif p.kind=="dungeon" then here=dungeonZone(p.name,p)==zoneMap;names=here
                elseif p.kind=="zone" then here=p.map==zoneMap end
            end
            if here then
                local stage=r.held and "Quest in log" or r.offered and "Reported offer" or r.locked and "Locked follow-up" or "Possible quest"
                out[#out+1]={id=qid,name=r.name,min=r.min,level=r.level,held=r.held==true,offered=r.offered==true,
                    stage=stage,dungeon=useForecast and names==true or not useForecast and (names==true or p.kind=="dungeon")}
            end
        end
    end
    table.sort(out,function(a,b)
        if a.held~=b.held then return a.held==true end
        if a.offered~=b.offered then return a.offered==true end
        return a.id<b.id
    end)
    return out
end
local function sortRows(rows)
    table.sort(rows,function(a,b)
        if a.score~=b.score then return a.score>b.score end
        if a.questID~=b.questID then return a.questID<b.questID end
        if a.itemID~=b.itemID then return a.itemID<b.itemID end
        return (a.choice and 1 or 0)<(b.choice and 1 or 0)
    end)
end
local function evaluateRewards(rows,cover,ctx,p,slots,byID,q,build,guaranteed,choices,partial,native)
    local source=native and "native" or build==71619 and "current" or "prior"
    if native then cover.nativeQuests=cover.nativeQuests+1
    elseif source=="current" then cover.currentQuests=cover.currentQuests+1
    else cover.priorQuests=cover.priorQuests+1 end
    if partial then cover.partialQuests=cover.partialQuests+1 end
    local sourceLabel=native and "Quest reward" or source=="current" and "Quest reward"
        or ("Earlier reward list ("..build..") · may differ")
    local function group(items,choice)
        for _,r in ipairs(items or {}) do
            if id(r[1]) and integer(r[2],1,MAXID) then
                cover.itemCount=cover.itemCount+1
                local item,status
                if native and r[4]==false then status="not-usable"
                else item,status=candidateItem(r[1],p,ctx,native and r[3] or nil) end
                local compare
                if item then
                    compare,status=compareItem(item,p,slots,byID)
                    -- The native stat table cannot prove weapon DPS,
                    -- speed, special effects or set bonus equivalence.
                    if item.class==2 or item.loc=="INVTYPE_TRINKET" or read(C_Item.GetItemSpell,item.link)~=nil then
                        cover.partialItems=cover.partialItems+1
                    end
                end
                if status=="pending" then cover.pendingItems=cover.pendingItems+1;cover.itemEventIDs[r[1]]=true
                elseif status=="unknown" then cover.unknownItems=cover.unknownItems+1;cover.itemEventIDs[r[1]]=true
                else cover.analyzedItems=cover.analyzedItems+1 end
                if compare and item then
                    compare.questID=q.id;compare.questName=q.name;compare.questStatus=q.stage
                    compare.itemID=item.id;compare.itemName=item.name;compare.itemLink=item.link
                    compare.icon=item.icon;compare.choice=choice;compare.count=r[2]
                    compare.source=source;compare.sourceBuild=build;compare.sourceLabel=sourceLabel
                    compare.specLabel=p.specLabel;compare.dungeon=q.dungeon==true
                    compare.detail=(compare.roleLabel and compare.roleLabel..": " or "")..compare.statDelta.." vs "..compare.oldItemName
                    compare.description="Possible stat upgrade • "..compare.slotName..(choice and " • Choose one" or " • Fixed reward item")
                    compare.caution=(compare.roleLabel and "Role option, not your selected specialization. " or "")
                        .."Compare set bonuses, enchants, weapon damage/speed and effects before choosing."
                    rows[#rows+1]=compare
                end
            else cover.unknownItems=cover.unknownItems+1 end
        end
    end
    group(guaranteed,false);group(choices,true)
end
local function finalize(rows,cover,p,limit)
    if not samePlayer(p) then
        cover.status="Player/spec changed; refresh equipment advice";return {},cover
    end
    for _,row in ipairs(rows) do
        local a,i=call(GetInventoryItemID,"player",row.slotID)
        local b,link=call(GetInventoryItemLink,"player",row.slotID)
        -- A late inventory texture can be the first sign of an occupied
        -- slot before its ID/link arrive. Require the same three empty
        -- witnesses as gearSnapshot before advertising an empty slot.
        local empty=true
        if row.oldItemID==nil then
            local ok,texture=call(GetInventoryItemTexture,"player",row.slotID)
            empty=ok and texture==nil
        end
        if not (empty and a and b and i==row.oldItemID and link==row.oldItemLink) then
            cover.status="Equipment changed; refresh reward advice";return {},cover
        end
    end
    sortRows(rows);cover.fullCount=#rows
    cover.complete=cover.unknownQuests==0 and cover.partialQuests==0 and cover.unknownItems==0 and cover.pendingItems==0
        and cover.priorQuests==0 and cover.partialItems==0 and cover.unknownGear==0
    cover.status=cover.pendingItems>0 and "Item details loading; results are partial"
        or not cover.complete and "Some item details unavailable"
        or #rows==0 and (cover.itemCount==0 and "No equipment reward references for current eligible quests"
            or "No supported stat improvement over equipped items")
        or "Possible stat upgrades"
    if #rows==0 and cover.complete==false and cover.pendingItems==0 then
        cover.status=cover.itemCount==0 and "No item rewards available for these quests"
            or "No upgrade found · some item details unavailable"
    end
    if #rows==0 and cover.pendingGear>0 then cover.status="Equipped item data loading; results refresh when available" end
    cover.specLabel=p.specLabel
    if limit and integer(limit,1,200) then while #rows>limit do rows[#rows]=nil end end
    return rows,cover
end
local function evaluateCatalog(s,zoneMap,onlyID,limit)
    local c=coverage()
    local p,errorText=playerContext()
    if not p then c.status=errorText;return {},c end
    c.specLabel=p.specLabel
    if not snapshotMatches(s,p) then c.status="Waiting for current character's quest history";return {},c end
    if zoneMap and not id(zoneMap) then c.status="Zone identity unavailable";return {},c end
    local records=zoneQuestIDs(s,zoneMap,onlyID)
    if onlyID and not zoneMap and #records==0 and plain(s.completed[onlyID])
        and s.completed[onlyID]~=true
        and not field(s.hiddenQuestIDs,onlyID) and not field(s.pendingAccepted,onlyID)
        and not field(s.retiredPending,onlyID) then
        local r,d=AT.GetCurrentHeldLevelGuideRewardRecord(onlyID)
        if r and d then
            records[1]={id=onlyID,name=d[9],min=d[1],level=d[2],held=true,offered=false,
                stage="Quest in log",dungeon=false}
        end
    end
    local rows,ctx={}, {remaining=MAXITEMREQUESTS}
    local equipped,byID=gearSnapshot()
    requestEquippedData(equipped,ctx,c)
    for _,q in ipairs(records) do
        c.questCount=c.questCount+1
        local build,guaranteed,choices,partial=sourceFor(q)
        if build then evaluateRewards(rows,c,ctx,p,equipped,byID,q,build,guaranteed,choices,partial,false)
        else c.unknownQuests=c.unknownQuests+1 end
    end
    return finalize(rows,c,p,limit)
end
function AT.GetLevelGuideRewardUpgradeRows(snapshot,zoneMap,limit)
    if not (AT.IsLevelGuideOutdoorWorkAllowed and AT.IsLevelGuideOutdoorWorkAllowed()) then
        local c=coverage();c.status="Outdoor reward comparison paused";return {},c
    end
    if not id(zoneMap) then local c=coverage();c.status="Zone identity unavailable";return {},c end
    return evaluateCatalog(snapshot,zoneMap,nil,limit)
end

-- Open native quest panel only. Vanilla's stock GetQuestItemInfo/GetQuestItemLink
-- refers to the selected visible dialog, NOT a quest ID. Never change selection,
-- call a quest reward choice function, or borrow a stale merchant/quest frame.
local function openIdentity()
    local root,info,rewards=_G.QuestFrame,_G.QuestInfoFrame,_G.QuestInfoRewardsFrame
    local detail,accept=_G.QuestFrameDetailPanel,_G.QuestFrameAcceptButton
    local reward,complete=_G.QuestFrameRewardPanel,_G.QuestFrameCompleteQuestButton
    if not (showing(root) and showing(rewards) and field(info,"rewardsFrame")==rewards
        and plain(info.questLog) and info.questLog~=true and plain(info.mapView) and info.mapView~=true
        and read(UnitExists,"questnpc")==true and read(UnitIsPlayer,"questnpc")==false) then return end
    local stage
    if showing(detail) and showing(accept) and not showing(reward) and field(info,"acceptButton")==accept then stage="Offer"
    elseif showing(reward) and showing(complete) and not showing(detail) and field(info,"acceptButton")==complete then stage="Turn-in"
    else return end
    local q,name,actor=read(GetQuestID),read(GetTitleText),read(UnitGUID,"questnpc")
    if not id(q) or not caption(name) or type(actor)~="string" or not actor:match("^Creature%-%d+%-%d+%-%d+%-%d+%-%d+%-[%x]+$")
        or read(C_QuestLog and C_QuestLog.ShouldShowQuestRewards,q)~=true then return end
    return q,name,actor,stage
end
local function readOpenRewardItems(q,name,actor,stage)
    local result={{},{}};local partial=false
    local functions={GetNumQuestRewards,GetNumQuestChoices}
    local types={"reward","choice"}
    for group=1,2 do
        local count=read(functions[group])
        if not integer(count,0,32) then return end
        for i=1,count do
            local itemName,_,n,quality,usable=read(GetQuestItemInfo,types[group],i)
            local link=read(GetQuestItemLink,types[group],i)
            local itemID=linkID(link)
            if caption(itemName) and id(itemID) and integer(n,1,MAXID) and integer(quality,0,10)
                and type(usable)=="boolean" then
                -- Keep the exact native reward link, even for a variation;
                -- retain unusable entries in coverage but never recommend them.
                result[group][#result[group]+1]={itemID,n,link,usable}
            else partial=true end
        end
    end
    local after,title,npc,nowStage=openIdentity()
    if after~=q or title~=name or npc~=actor or nowStage~=stage then return end
    return result[1],result[2],partial
end
function AT.GetLevelGuideOpenRewardReminder()
    local c=coverage()
    local p,errorText=playerContext()
    if not p then c.status=errorText;return {},c end
    c.specLabel=p.specLabel
    local q,name,actor,stage=openIdentity()
    if not q then c.status="No quest reward window open";return {},c end
    local guaranteed,choices,partial=readOpenRewardItems(q,name,actor,stage)
    if not guaranteed then c.status="Quest rewards loading";c.itemEventUnknown=true;return {},c end
    -- Native reward buttons with missing links cannot yet identify an item.
    -- Keep the visible dialog's conservative fallback until its own rows resolve.
    c.itemEventUnknown=partial==true
    c.questCount=1;c.questID=q;c.questStage=stage
    local rows,ctx={}, {remaining=MAXITEMREQUESTS}
    local equipped,byID=gearSnapshot()
    requestEquippedData(equipped,ctx,c)
    evaluateRewards(rows,c,ctx,p,equipped,byID,{id=q,name=name,stage=stage},71619,guaranteed,choices,partial,true)
    local after,title,npc,nowStage=openIdentity()
    if after~=q or title~=name or npc~=actor or nowStage~=stage then c.status="Quest changed; refresh reward advice";return {},c end
    return finalize(rows,c,p)
end
function AT.GetLevelGuideRewardReminder(snapshot,questID)
    if not id(questID) then local c=coverage();c.status="Quest identity unavailable";return {},c end
    local open=currentBuild() and openIdentity()
    if open==questID then return AT.GetLevelGuideOpenRewardReminder() end
    -- No visible NPC pane: show the archive/current reference only on an
    -- exact held active quest, with the same fresh player and gear checks.
    if read(C_QuestLog and C_QuestLog.IsOnQuest,questID)~=true then
        local c=coverage();c.status="Quest is not in your log";return {},c
    end
    return evaluateCatalog(snapshot,nil,questID,nil)
end
