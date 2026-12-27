local _, AT = ...
-- Visual-only gathering assistance. Uses only the ordinary values of the
-- native soft-interaction target and its accessible nameplate. Never scans
-- protected minimap tooltips, derives world coordinates, or interacts.
local SOFT = "softinteract"
local watch, marker, probe, activePlate, activeUnit, activeStyle
local probeReady,probeRetryAt,probeResetMode,probeColorFailedAt
local ownVisualWritable
local syncUpdate
local anchorIs,anchor
local livePreview, combatMarker, activeMode, activeResolution
local samplePreviews={}
local markerStage="idle"
local markerRender={lane="none",stage="not-attempted",world="not-attempted",relative="not-attempted",screen="not-attempted",retry={},anchorKeys={"IsAnchoringSecret","IsProtected","IsAnchoringRestricted"}}
function markerRender.renderStage(lane,stage)
    markerRender.lane,markerRender.stage=lane,stage
    markerRender[lane=="combat" and "screen" or lane]=stage
end
local learnedGathering={}
local professionDirty=true
local professionElapsed=0
-- SkillLine IDs from Forever 71619: native Herbalism/Mining headers and
-- their actual expansion skill rows. Positive player rank proves learning;
-- the existence of a row or native tracking icon alone does not.
local gatheringLines={herb={182,2944,2383,8387},ore={186,2946,2580,8388}}
local observingNative=false
local initialRetry, pausedNotice, restorePendingNotice, pendingRestore=false,false,false,false
local recoveryAt, recoveryCount, recoveryWindow, reseedElapsed = 0,0,0,0
local DEFAULT_SIZE,DEFAULT_OFFSET=112,-48
local sessionPaused, changing, started, elapsed, cvarElapsed = false, false, false, 0, 0
local inWorld=true
local visibleUnits,visibleCount,pruneCursor = {},0,nil
local MAX_VISIBLE_WITNESSES=2048 -- same bounded native census limit
local capSweepAt,capSweepAttempted
local uniqueCoverageUnknown=false
local censusWork,completeCensus
local censusGeneration=0
local duplicateGUIDs,duplicateCount,duplicateOverflow={},0,false
local objectConflicts,conflictCount,conflictOverflow={},0,false
local interestActive=false
local pendingUnits,pendingCount,pendingElapsed,pendingSerial={},0,0,0
local retryDormant,retryHadUnready,retryBaseline=false,false,nil
local styles = {arrow=true,circle=true,triangle=true}
-- Gathering-object classification facts only. No terrain, node positions, artwork
-- or source-addon implementation are included.
-- Efficient Games (https://efficient.games), CC BY 4.0:
-- https://github.com/JIVESCORP/eg-link-output-wowf/tree/ae3e0bd6a490924fc550dc2e6e4ec3224945d630/data/wowf
-- 15 exact observed live Forever builds 70532–71619, latest record per ID.
-- Type 3 chest/50 gathering node, current Lock table skill 2 Herbalism / 3 Mining.
-- Spell-lock 4522 variants require same exact name, display ID and loot record as
-- a lock-proven gathering object. These are category evidence, not spawn evidence.
-- Distinct factual names crosschecked with ForeverNodes, MIT, Lvcid/Wuild:
-- https://github.com/LvcidLabs/ForeverNodes/tree/b06ef1d7fc22ce76e8b3cb2831abc7f27923d4f9
-- No GPL implementation or language tables copied.
local catalogIDs={
 [324]={"ore","small thorium vein",71619},
 [1610]={"ore","incendicite mineral vein",71542},
 [1617]={"herb","silverleaf",71619},
 [1618]={"herb","peacebloom",71619},
 [1619]={"herb","earthroot",71619},
 [1620]={"herb","mageroyal",71619},
 [1621]={"herb","briarthorn",71619},
 [1622]={"herb","bruiseweed",71619},
 [1623]={"herb","wild steelbloom",71619},
 [1624]={"herb","kingsblood",71619},
 [1628]={"herb","grave moss",71542},
 [1667]={"ore","incendicite mineral vein",71542},
 [1731]={"ore","copper vein",71619},
 [1732]={"ore","tin vein",71619},
 [1733]={"ore","silver vein",71619},
 [1734]={"ore","gold vein",71619},
 [1735]={"ore","iron deposit",71619},
 [2040]={"ore","mithril deposit",71619},
 [2041]={"herb","liferoot",71619},
 [2042]={"herb","fadeleaf",71619},
 [2043]={"herb","khadgar's whisker",71619},
 [2044]={"herb","wintersbite",71542},
 [2045]={"herb","stranglekelp",71619},
 [2046]={"herb","goldthorn",71619},
 [2047]={"ore","truesilver deposit",71619},
 [2054]={"ore","tin vein",71309},
 [2055]={"ore","copper vein",71309},
 [2653]={"ore","lesser bloodstone deposit",71542},
 [2866]={"herb","firebloom",71619},
 [3724]={"herb","peacebloom",71542},
 [3725]={"herb","silverleaf",71542},
 [3726]={"herb","earthroot",71619},
 [3727]={"herb","mageroyal",71542},
 [3729]={"herb","briarthorn",71619},
 [3730]={"herb","bruiseweed",71542},
 [3763]={"ore","copper vein",71542},
 [3764]={"ore","tin vein",71542},
 [13891]={"herb","serpentbloom",71542},
 [19903]={"ore","indurium mineral vein",71542},
 [73940]={"ore","ooze covered silver vein",71139},
 [73941]={"ore","ooze covered gold vein",71427},
 [103711]={"ore","tin vein",71542},
 [103713]={"ore","copper vein",71542},
 [105569]={"ore","silver vein",71542},
 [123309]={"ore","ooze covered truesilver deposit",71542},
 [123310]={"ore","ooze covered mithril deposit",71542},
 [123848]={"ore","ooze covered thorium vein",71427},
 [141853]={"herb","violet tragan",71427},
 [142140]={"herb","purple lotus",71619},
 [142141]={"herb","arthas' tears",71542},
 [142142]={"herb","sungrass",71619},
 [142143]={"herb","blindweed",71542},
 [142144]={"herb","ghost mushroom",71542},
 [142145]={"herb","gromsblood",71542},
 [150079]={"ore","mithril deposit",71542},
 [150080]={"ore","gold vein",71346},
 [150081]={"ore","truesilver deposit",71542},
 [150082]={"ore","small thorium vein",71542},
 [165658]={"ore","dark iron deposit",71619},
 [175207]={"herb","beached sea creature",71542},
 [175404]={"ore","rich thorium vein",71619},
 [175566]={"herb","gloom weed",71542},
 [175928]={"herb","incendia agave",71542},
 [176189]={"herb","skeletal sea turtle",71542},
 [176583]={"herb","golden sansam",71619},
 [176584]={"herb","dreamfoil",71619},
 [176586]={"herb","mountain silversage",71619},
 [176587]={"herb","plaguebloom",71542},
 [176588]={"herb","icecap",71619},
 [176589]={"herb","black lotus",71542},
 [176636]={"herb","sungrass",71542},
 [176637]={"herb","gromsblood",71542},
 [176638]={"herb","golden sansam",71542},
 [176639]={"herb","dreamfoil",71542},
 [176640]={"herb","mountain silversage",71346},
 [176641]={"herb","plaguebloom",71542},
 [176642]={"herb","arthas' tears",71542},
 [176643]={"ore","small thorium vein",71542},
 [176645]={"ore","mithril deposit",71542},
 [176753]={"herb","doom weed",71542},
 [177388]={"ore","ooze covered rich thorium vein",71542},
 [181108]={"ore","truesilver deposit",71309},
 [181109]={"ore","gold vein",71139},
 [562111]={"ore","poor copper vein",71619},
 [566779]={"ore","heavy thorium vein",71619},
 [566786]={"herb","demonsage",71542},
 [566788]={"herb","marefoil",71542},
 [618987]={"herb","stranglekelp",71542},
 [619105]={"herb","icecap",71427},
 [654624]={"herb","hyjal silphium",71427},
 [656160]={"herb","wilted peacebloom",71619},
 [656161]={"herb","stunted silverleaf",71619},
 [656333]={"ore","large chunk of amber",71139},
 [657380]={"herb","silverleaf",71139},
 [657382]={"herb","peacebloom",71542},
 [657383]={"herb","earthroot",71542},
 [657384]={"herb","mageroyal",71427},
 [657385]={"herb","briarthorn",71139},
 [657386]={"herb","bruiseweed",70862},
 [657387]={"herb","wild steelbloom",70862},
 [657388]={"herb","kingsblood",71542},
 [657390]={"herb","liferoot",71542},
 [657391]={"herb","fadeleaf",71346},
 [657392]={"herb","khadgar's whisker",71427},
 [657394]={"herb","stranglekelp",71037},
 [657395]={"herb","firebloom",71542},
 [657396]={"herb","purple lotus",71346},
 [657397]={"herb","goldthorn",71542},
 [657399]={"herb","sungrass",71139},
 [657400]={"herb","blindweed",71309},
 [657401]={"herb","ghost mushroom",71542},
 [657402]={"herb","gromsblood",71139},
 [657403]={"herb","golden sansam",71346},
 [657404]={"herb","dreamfoil",71542},
 [657405]={"herb","mountain silversage",71542},
 [657408]={"herb","plaguebloom",71346},
 [657409]={"herb","black lotus",71542},
 [657454]={"herb","wilted peacebloom",71139},
 [657455]={"herb","stunted silverleaf",71139},
 [657456]={"herb","peacebloom",71542},
 [657457]={"herb","silverleaf",71542},
 [657458]={"herb","earthroot",71346},
 [657459]={"herb","mageroyal",71346},
 [657460]={"herb","briarthorn",71346},
 [677486]={"herb","wilting dreamfoil",71619},
 [677487]={"herb","wilting mountain silversage",71619},
 [694732]={"herb","tomb weed",71542},
}
local catalogNames={
 ["arthas' tears"]="herb",
 ["black lotus"]="herb",
 ["blindweed"]="herb",
 ["briarthorn"]="herb",
 ["bruiseweed"]="herb",
 ["chunk of amber"]="ore",
 ["cold iron deposit"]="ore",
 ["copper vein"]="ore",
 ["dark iron deposit"]="ore",
 ["demonsage"]="herb",
 ["doom weed"]="herb",
 ["dreamfoil"]="herb",
 ["dreamroot"]="herb",
 ["earthroot"]="herb",
 ["fadeleaf"]="herb",
 ["firebloom"]="herb",
 ["fool's gold vein"]="ore",
 ["ghost mushroom"]="herb",
 ["gloom weed"]="herb",
 ["gold vein"]="ore",
 ["golden sansam"]="herb",
 ["goldthorn"]="herb",
 ["grave moss"]="herb",
 ["greater moonstone formation"]="ore",
 ["gromsblood"]="herb",
 ["heavy thorium vein"]="ore",
 ["hyjal silphium"]="herb",
 ["icecap"]="herb",
 ["incendia agave"]="herb",
 ["incendicite mineral vein"]="ore",
 ["indurium mineral vein"]="ore",
 ["iron deposit"]="ore",
 ["khadgar's whisker"]="herb",
 ["kingsblood"]="herb",
 ["large chunk of amber"]="ore",
 ["large obsidian chunk"]="ore",
 ["lesser bloodstone deposit"]="ore",
 ["lesser copper vein"]="ore",
 ["liferoot"]="herb",
 ["mageroyal"]="herb",
 ["marefoil"]="herb",
 ["minor copper vein"]="ore",
 ["mithril deposit"]="ore",
 ["moonroot"]="herb",
 ["mountain silversage"]="herb",
 ["nightmare moss"]="herb",
 ["ooze covered gold vein"]="ore",
 ["ooze covered iron deposit"]="ore",
 ["ooze covered mithril deposit"]="ore",
 ["ooze covered rich thorium vein"]="ore",
 ["ooze covered silver vein"]="ore",
 ["ooze covered thorium vein"]="ore",
 ["ooze covered truesilver deposit"]="ore",
 ["peacebloom"]="herb",
 ["plaguebloom"]="herb",
 ["poor copper vein"]="ore",
 ["purple lotus"]="herb",
 ["rich thorium vein"]="ore",
 ["silver vein"]="ore",
 ["silverleaf"]="herb",
 ["skeletal sea turtle"]="herb",
 ["small copper vein"]="ore",
 ["small obsidian chunk"]="ore",
 ["small thorium vein"]="ore",
 ["star lotus"]="herb",
 ["starsilver vein"]="ore",
 ["stranglekelp"]="herb",
 ["stunted silverleaf"]="herb",
 ["sungrass"]="herb",
 ["tin vein"]="ore",
 ["tomb weed"]="herb",
 ["truesilver deposit"]="ore",
 ["violet tragan"]="herb",
 ["weak copper vein"]="ore",
 ["wild steelbloom"]="herb",
 ["wilted peacebloom"]="herb",
 ["wilting dreamfoil"]="herb",
 ["wilting mountain silversage"]="herb",
 ["wintersbite"]="herb",
}

local nativeIDs={}
local cursorIDAttempts,cursorIDRetryAt=0,0
local nativeCursors = {
    GatherHerbs="herb", GatherHerb="herb", Gather="herb", Mine="ore", Mining="ore",
    Quest="quest", QuestInteract="quest", QuestTurnIn="quest",
    PickLock="loot", LootAll="loot", Pickup="loot",
}
local function ordinary(v)
    if type(issecretvalue)~="function" then return true end
    local ok,s=pcall(issecretvalue,v)
    return ok and s==false
end
local function read(f,...)
    if type(f)~="function" then return nil end
    local ok,v=pcall(f,...)
    if ok and ordinary(v) then return v end
end
local function method(obj,k,...)
    if not ordinary(obj) or not obj then return nil end
    local ok,fn=pcall(function() return obj[k] end)
    if ok and ordinary(fn) then return read(fn,obj,...) end
end
local function skillField(row,key)
    if not ordinary(row) or type(row)~="table" then return nil end
    local ok,v=pcall(function() return row[key] end)
    if ok and ordinary(v) then return v end
end
local function learnedLine(id)
    -- Distinguish an ordinary missing skill row from an explicit,
    -- incomplete/contradictory or withheld result. Only the first can
    -- independently be recovered from positively known tracking spells.
    if not ordinary(C_SkillInfo) then return false,"blocked" end
    if C_SkillInfo==nil then return false,"absent" end
    if type(C_SkillInfo)~="table" then return false,"blocked" end
    local ok,fn=pcall(function()return C_SkillInfo.GetSkillLineInfoByID end)
    if not ok or not ordinary(fn) then return false,"blocked" end
    if fn==nil then return false,"absent" end
    if type(fn)~="function" then return false,"blocked" end
    local got,row=pcall(fn,id)
    if not got or not ordinary(row) then return false,"blocked" end
    if row==nil then return false,"absent" end
    local rank,cap=skillField(row,"rank"),skillField(row,"maxRank")
    local learned=skillField(row,"skillID")==id and skillField(row,"isHeader")==false
        and type(rank)=="number" and rank>=1 and rank<=1000 and rank%1==0
        and type(cap)=="number" and cap>=rank and cap<=1000 and cap%1==0
    return learned,learned and "skill" or "blocked"
end
local function knownGatheringSpell(ids)
    -- These four current tracking spells belong to the relevant
    -- profession (Find Herbs/Find Minerals, ranks 1 and 2).
    -- Use only the explicit player spellbook, never auras, pet spells,
    -- castability, names, or ambiguous legacy knowledge.
    local book=C_SpellBook
    if not ordinary(book) or type(book)~="table" then return false,"unknown" end
    local got,fn,bank=pcall(function()return book.IsSpellKnown,Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player end)
    if not got or not ordinary(fn) or type(fn)~="function" or not ordinary(bank) or type(bank)~="number" or bank<0 or bank%1~=0 then return false,"unknown" end
    for i=3,4 do
        local ok,known=pcall(fn,ids[i],bank)
        if not ok or not ordinary(known) or type(known)~="boolean" then return false,"blocked" end
        if known then return true,"tracking-spell" end
    end
    return false,"unknown"
end
local function refreshProfessions()
    for kind,ids in pairs(gatheringLines) do
        -- Either exact positive native skill row remains authoritative.
        -- The tracking-spell fallback applies only when BOTH native
        -- rows are ordinarily absent, not a declined or negative row.
        local yes,evidence=learnedLine(ids[1])
        if not yes then
            local child,childEvidence=learnedLine(ids[2])
            if child then yes,evidence=true,childEvidence
            elseif evidence=="absent" and childEvidence=="absent" then yes,evidence=knownGatheringSpell(ids)
            else evidence="blocked" end
        end
        learnedGathering[kind]=yes
        learnedGathering[kind.."Evidence"]=evidence
    end
    professionDirty=false;professionElapsed=0
end
local function eligibleKind(kind)
    return kind~="herb" and kind~="ore" or learnedGathering[kind]==true
end
local function hasGatheringInterest()
    if professionDirty then refreshProfessions() end
    return learnedGathering.herb==true or learnedGathering.ore==true
        or AT.db and (AT.db.gathererQuestObjects==true or AT.db.gathererLootables==true)
end
local function notify(s) if AT.Say then AT.Say(s) end end
local function outOfCombat() return read(InCombatLockdown)==false end
local function enabled()
    return AT.db and AT.db.enabled~=false and AT.db.gathererEnabled==true
end
local function lueurLoaded()
    local f=C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return read(f,"Lueur")==true
end
-- Forever 71619 exposes two ordinary input styles, Mkb=0 and
-- Gamepad=1. An absent/denied/opaque style grants no native CVar write
-- authority. It is not itself evidence that an existing marker is invalid.
local function hasInputStyle(want)
    local enum,provider=Enum,C_InputInterfaceStyle
    local styles=skillField(enum,"InputDeviceInterfaceType")
    local gamepad=skillField(styles,"Gamepad")
    local get=skillField(provider,"GetCurrentStyle")
    if gamepad~=1 or type(get)~="function" then return false end
    local style=read(get)
    if want==gamepad then return style==gamepad end
    local mkb=skillField(styles,"Mkb")
    if mkb~=0 then return false end
    if not ordinary(Enum) or not ordinary(C_InputInterfaceStyle)
        or not rawequal(Enum,enum) or not rawequal(C_InputInterfaceStyle,provider)
        or not rawequal(skillField(enum,"InputDeviceInterfaceType"),styles)
        or skillField(styles,"Mkb")~=mkb or skillField(styles,"Gamepad")~=gamepad
        or not rawequal(skillField(provider,"GetCurrentStyle"),get) then return end
    return want==mkb and style==mkb
end
local function cget(k)
    local v=read(C_CVar and C_CVar.GetCVar or GetCVar,k)
    return type(v)=="string" and v or type(v)=="number" and tostring(v) or nil
end
local function sameValue(a,b)
    return a==b or a~=nil and b~=nil and tonumber(a)~=nil and tonumber(a)==tonumber(b)
end
local function cset(k,v,gate)
    if not outOfCombat() or type(v)~="string" then return false end
    local native
    local provider=C_CVar
    if not ordinary(provider) then return false,false end
    if provider~=nil then
        if type(provider)~="table" then return false,false end
        local ok,value=pcall(function()return provider.SetCVar end)
        if not ok or not ordinary(value) or value~=nil and type(value)~="function" then return false,false end
        native=value
    end
    local current=type(native)=="function"
    local f=current and native or SetCVar
    if not ordinary(f) or type(f)~="function" or not hasInputStyle(0) or not outOfCombat()
        or not ordinary(C_CVar) or not rawequal(C_CVar,provider) then return false,false end
    local nowSetter
    if current then nowSetter=skillField(provider,"SetCVar") else nowSetter=SetCVar end
    if not ordinary(nowSetter) or not rawequal(nowSetter,f) then return false,false end
    if gate and not gate() then return false,false end
    changing=true
    local ok,result=pcall(f,k,v)
    changing=false
    -- Current native C_CVar.SetCVar documents a non-nullable success
    -- boolean. A legacy global setter can legitimately be void. Readback
    -- alone is not authority to own an explicitly rejected change.
    local accepted=ok and ordinary(result) and (current and result==true or not current and result~=false)
    local actual=accepted and cget(k) or nil
    return accepted and sameValue(actual,v),accepted,actual
end
-- CVar changes are opt-in and transactional. Restore only a value this
-- session owns and that has not since been changed by the game/player/addon.
-- A saved ledger permits repair after a crash without forcing stale values.
local cvars = {
    {"SoftTargetInteract","3"},
    {"SoftTargetInteractRange","15",optional=true,clamp=true},
    {"SoftTargetInteractArc","2",optional=true,clamp=true},
    {"SoftTargetInteractOnlyInRange","0",optional=true},
    {"SoftTargetInteractRangeIsHard","0",optional=true},
    -- Native icon visibility is the player's choice. Restore an exact old
    -- owned receipt, but never acquire this setting again.
    {"SoftTargetIconGameObject","1",retired=true,optional=true},
    -- This setting controls NPC interaction nameplates, not game objects.
    -- Retain its old exact restoration receipt only; never acquire it.
    {"SoftTargetNameplateInteract","1",retired=true,optional=true},
    {"nameplateGameObjectMaxDistance","60",true,optional=true,clamp=true},
}
local cvarNotes={}
local function cvarNote(spec,state,value,skip)
    cvarNotes[spec[1]]={state=state,value=value,skip=skip==true}
end
local function cvarDesired(spec,value,row)
    return row and sameValue(value,row.applied)
        or spec[3] and (tonumber(value) or -1)>=tonumber(spec[2])
        or sameValue(value,spec[2])
end
local function nativePreference(spec)
    local choices=AT.db and AT.db.gathererNativePreferences
    return type(choices)=="table" and ordinary(choices) and choices[spec[1]]==true
end
local function preservePreference(spec,current)
    if not AT.db or type(current)~="string" or not ordinary(current) then return end
    if type(AT.db.gathererNativePreferences)~="table" or not ordinary(AT.db.gathererNativePreferences) then
        AT.db.gathererNativePreferences={}
    end
    AT.db.gathererNativePreferences[spec[1]]=true
    local ledger=AT.db.gathererCVarRestore
    if type(ledger)=="table" then ledger[spec[1]]=nil end
    cvarNote(spec,"native-choice",current,true)
end
function cvars.skipped(spec)
    local note=cvarNotes[spec[1]]
    return spec.retired or nativePreference(spec) or note and note.skip
end
-- Optional native object-host feed. The client creates exposed game-object
-- plates when its own GameObject icon setting is enabled. Leave the native
-- artwork alone; this is an explicit, reversible user option, not a hidden
-- native visual override. NPC interaction icon/nameplate keys stay retired.
cvars.objectFeedSpec=cvars[6]
function cvars.objectOpted()
    return AT.db and (AT.db.gathererObjectFeed==nil or AT.db.gathererObjectFeed==true)
end
function cvars.objectFeed()
    local spec=cvars.objectFeedSpec
    local k=spec[1]
    local ledger=AT.db and AT.db.gathererCVarRestore
    local row=type(ledger)=="table" and ledger[k]
    if not cvars.objectOpted() and not row then return end
    if changing or not outOfCombat() or not hasInputStyle(0) then return end
    local addons=C_AddOns
    if not ordinary(addons) or type(addons)~="table" then return end
    local loaded=skillField(addons,"IsAddOnLoaded")
    if type(loaded)~="function" or read(loaded,"Lueur")~=false then return end
    local provider=C_CVar
    if not ordinary(provider) or type(provider)~="table" then return end
    local getter=skillField(provider,"GetCVar")
    if type(getter)~="function" then return end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return end
    local wanted=cvars.objectOpted() and enabled() and inWorld and started
        and cget("SoftTargetInteract")=="3"
    if not wanted then
        if type(row)=="table" and row.original=="0" and row.applied=="1" then
            local current=cget(k)
            if current=="0" then ledger[k]=nil
            elseif current=="1" and not cvars.objectRestoreAttempted then
                cvars.objectRestoreAttempted=true
                if ordinary(C_CVar) and rawequal(C_CVar,provider)
                    and rawequal(skillField(provider,"GetCVar"),getter)
                    and ordinary(C_AddOns) and rawequal(C_AddOns,addons)
                    and rawequal(skillField(addons,"IsAddOnLoaded"),loaded)
                    and read(loaded,"Lueur")==false and AT.db.gathererCVarRestore==ledger
                    and ledger[k]==row and cset(k,"0",function()
                        return read(getter,k)=="1" and read(loaded,"Lueur")==false
                            and hasInputStyle(0) and outOfCombat() and ordinary(C_CVar)
                            and rawequal(C_CVar,provider) and ordinary(C_AddOns) and rawequal(C_AddOns,addons)
                            and AT.db.gathererCVarRestore==ledger and ledger[k]==row
                            and not nativePreference(spec)
                    end) then ledger[k]=nil end
            end
            if not ledger[k] then
                cvars.objectAttempted=false;cvars.objectRestoreAttempted=false
                cvarNote(spec,"not-managed",cget(k),true)
            end
        end
        return
    end
    local profile=AT.db
    local current=cget(k)
    -- First migration is the new explicit object-feed preference. Retire
    -- only this key's pre-feature legacy opt-out, once a real supported
    -- ordinary feed is available. Every subsequent manual off remains
    -- persistent; a disabled Gatherer or active/unknown Lueur never
    -- consumes this migration or writes native CVars.
    if profile.gathererObjectFeed==nil and (current=="0" or current=="1")
        and AT.db==profile and enabled() and inWorld and started
        and ordinary(C_CVar) and rawequal(C_CVar,provider)
        and ordinary(C_AddOns) and rawequal(C_AddOns,addons) then
        profile.gathererObjectFeed=true
        local choices=profile.gathererNativePreferences
        if type(choices)=="table" then choices[k]=nil end
        cvarNotes[k]=nil
    end
    if nativePreference(spec) then return end
    if current=="1" then
        if not row then AT.db.gathererObjectFeedSawNative=true end
        cvarNote(spec,row and "owned" or "native-ready",current)
        return
    end
    if current~="0" then return end
    local note=cvarNotes[k]
    if row or AT.db.gathererObjectFeedSawNative==true or note and (note.state=="native-ready" or note.state=="owned") then
        preservePreference(spec,current);return
    end
    if cvars.objectAttempted then return end
    cvars.objectAttempted=true
    -- Exactly one explicit-attempt ordinary current baseline; no steady
    -- setter retries, and never override a later user/native preference.
    if cget(k)~="0" or cget("SoftTargetInteract")~="3"
        or AT.db~=profile or not cvars.objectOpted() or not enabled()
        or not ordinary(C_CVar) or not rawequal(C_CVar,provider)
        or not rawequal(skillField(provider,"GetCVar"),getter)
        or not ordinary(C_AddOns) or not rawequal(C_AddOns,addons)
        or not rawequal(skillField(addons,"IsAddOnLoaded"),loaded)
        or read(loaded,"Lueur")~=false then return end
    local applied,accepted,actual=cset(k,"1",function()
        return read(getter,k)=="0" and read(getter,"SoftTargetInteract")=="3"
            and read(loaded,"Lueur")==false and hasInputStyle(0) and outOfCombat()
            and AT.db==profile and cvars.objectOpted() and enabled() and inWorld
            and ordinary(C_CVar) and rawequal(C_CVar,provider)
            and ordinary(C_AddOns) and rawequal(C_AddOns,addons)
            and not nativePreference(spec)
    end)
    if applied and accepted and actual=="1" then
        profile.gathererCVarRestore=type(profile.gathererCVarRestore)=="table" and profile.gathererCVarRestore or {}
        profile.gathererCVarRestore[k]={original="0",applied="1"}
        cvarNote(spec,"owned",actual)
    end
end
local function cvarClamp(spec,actual)
    local n=tonumber(actual)
    return spec.clamp and n and n>0 and n<math.huge and n<=tonumber(spec[2])
end
local function restore()
    if not AT.db or type(AT.db.gathererCVarRestore)~="table" then started=false;observingNative=false;return true end
    if not outOfCombat() or lueurLoaded() or not hasInputStyle(0) then return false end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return false end
    local ledger=AT.db.gathererCVarRestore
    for _,spec in ipairs(cvars) do
        local k=spec[1]; local row=ledger[k]
        if type(row)=="table" and type(row.original)=="string" and type(row.applied)=="string" then
            local curr=cget(k)
            if nativePreference(spec) or not (sameValue(row.applied,spec[2]) or not spec.retired and cvarClamp(spec,row.applied)) then ledger[k]=nil
            elseif curr and not sameValue(curr,row.applied) then
                -- An original-value reversion is indistinguishable from a
                -- deliberate user toggle. Never reacquire that key.
                preservePreference(spec,curr)
            elseif curr and (sameValue(curr,row.original) or cset(k,row.original)) then ledger[k]=nil end
        else ledger[k]=nil end
    end
    if next(ledger)==nil then AT.db.gathererCVarRestore=nil;started=false;observingNative=false;return true end
    return false
end
local function nativeAvailable()
    return UIParent and type(UIParent.CreateTexture)=="function" and type(SetUnitCursorTexture)=="function"
        and type(UnitIsGameObject)=="function" and C_NamePlate and type(C_NamePlate.GetNamePlateForUnit)=="function"
end
local function apply()
    if started then return true end
    if not enabled() or not inWorld or not outOfCombat() or lueurLoaded() or hasInputStyle(1) then return false end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return false end
    if not nativeAvailable() then
        sessionPaused=true
        if not pausedNotice then pausedNotice=true;notify("Gatherer is waiting for native object highlighting to become available.") end
        return false
    end
    sessionPaused=false;pausedNotice=false
    cvarNotes={}
    local restored=restore()
    local ledger=AT.db.gathererCVarRestore
    if not restored then
        local essentialPending=false
        for _,spec in ipairs(cvars)do
            if type(ledger)=="table" and ledger[spec[1]] then
                cvarNote(spec,spec.retired and "old-lease-pending" or "restore-pending",nil,true)
                if not spec.optional then essentialPending=true end
            end
        end
        if essentialPending then
            -- Do not overwrite an unresolved owned essential rollback.
            started=true;observingNative=true;initialRetry=true;pendingRestore=true
            if not restorePendingNotice then
                restorePendingNotice=true
                notify("Gatherer is using native object markers while a previous Interact setting settles.")
            end
            return true
        end
        -- Independent nonessential restore receipts stay intact; they
        -- cannot prevent acquiring ordinary object settings.
    end
    restorePendingNotice=false;pendingRestore=false
    local plan={}
    retryBaseline=retryBaseline or {}
    for _,spec in ipairs(cvars) do
        local k=spec[1]
        if spec.retired then
            if not cvarNotes[k] then cvarNote(spec,"not-managed",cget(k),true) end
        elseif nativePreference(spec) then
            cvarNote(spec,"native-choice",cget(k),true)
        elseif not cvars.skipped(spec) then
            local current=cget(k)
            if k=="SoftTargetInteract" and sameValue(current,"0") then
                preservePreference(spec,current)
            elseif not current then
                cvarNote(spec,spec.optional and "optional-unavailable" or "essential-unavailable",nil,spec.optional)
                if not spec.optional then
                    started=true;observingNative=true;initialRetry=true
                    notify("Gatherer is using available native object markers while Interact settings load.");return true
                end
            else
                if retryBaseline[k]~=nil and not sameValue(current,retryBaseline[k])
                    and not cvarDesired(spec,current) then preservePreference(spec,current)
                else
                    if retryBaseline[k]==nil then retryBaseline[k]=current end
                    if not cvarDesired(spec,current) then plan[#plan+1]={spec,current}
                    else cvarNote(spec,"native-ready",current) end
                end
            end
        end
    end
    AT.db.gathererCVarRestore=type(ledger)=="table" and ledger or {}
    for _,row in ipairs(plan) do
        local spec,original=row[1],row[2]
        local k,desired=spec[1],spec[2]
        -- A setter can synchronously deliver another addon's CVar change.
        -- Re-read the actual ordinary baseline before acquiring this key.
        local current=cget(k)
        local applied,accepted,actual
        if nativePreference(spec) then
            cvarNote(spec,"native-choice",current,true)
            applied=true
        elseif sameValue(current,original) then
            applied,accepted,actual=cset(k,desired)
        elseif cvarDesired(spec,current) then
            cvarNote(spec,"native-ready",current)
            applied=true -- another owner already supplied the value; no lease
        else
            if current then preservePreference(spec,current);applied=true
            else cvarNote(spec,spec.optional and "optional-changed" or "essential-changed",current,spec.optional) end
        end
        if accepted and (applied or cvarClamp(spec,actual)) and not nativePreference(spec) then
            -- Exact accepted ordinary readback is the lease, including
            -- a lower engine-bounded numeric range. A native no-op never
            -- earns ownership of the user's pre-existing value.
            if not sameValue(original,actual) then
                AT.db.gathererCVarRestore[k]={original=original,applied=actual}
            end
            cvarNote(spec,applied and "owned" or "native-clamped",actual,not applied and sameValue(original,actual))
        elseif not applied then
            if actual and not sameValue(actual,original) and not cvarDesired(spec,actual) then
                preservePreference(spec,actual)
            end
            if not cvarNotes[k] then
                cvarNote(spec,spec.optional and "optional-refused" or "essential-refused",actual,spec.optional)
            end
            if not spec.optional then
                -- Preserve the prior transactional rollback for essential
                -- failures; never claim an explicitly refused write.
                restore();started=true;observingNative=true;initialRetry=true
                notify("Gatherer is using available native object markers; WoW did not accept an essential setting.");return true
            end
            -- The optional key was not acquired. Keep successfully owned
            -- essentials, rather than sweeping away the object provider.
        end
    end
    started=true;observingNative=false;initialRetry=false
    for _,spec in ipairs(cvars)do if nativePreference(spec) then observingNative=true;break end end
    retryDormant,retryHadUnready,retryBaseline=false,false,nil
    return true
end
-- The user's changed native value can equal our original value.
-- Detect it both on the ordinary native event and on the existing
-- bounded readback, including the observation-only state.
local function observeNativeChoices(eventName)
    if not AT.db or changing then return end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return end
    local key=ordinary(eventName) and type(eventName)=="string" and string.lower(eventName) or nil
    if eventName~=nil and not key then return end
    local changed=false
    local ledger=AT.db.gathererCVarRestore
    for _,spec in ipairs(cvars) do
        local k=spec[1];local event=key==string.lower(k)
        local row=type(ledger)=="table" and ledger[k]
        local note=cvarNotes[k]
        local retired=spec.retired and not (spec==cvars.objectFeedSpec and cvars.objectOpted() and note and (note.state=="owned" or note.state=="native-ready"))
        if event or not key and (row or note and not retired and not nativePreference(spec)) then
            local current=cget(k)
            if current then
                if type(row)=="table" and type(row.applied)=="string" and not sameValue(current,row.applied)
                    or not row and not retired and not nativePreference(spec)
                        and (event and not cvarDesired(spec,current)
                            or note and note.value~=nil and not sameValue(current,note.value) and not cvarDesired(spec,current)) then
                    preservePreference(spec,current);changed=true
                elseif retired then
                    if not row then cvarNote(spec,"not-managed",current,true) end
                elseif nativePreference(spec) then cvarNote(spec,"native-choice",current,true) end
            end
        end
    end
    if changed then
        observingNative=true
        notify("Gatherer is following the game's native Interact settings without overriding your choice.")
    end
end
local function recoveryPermit()
    local t=read(GetTime)
    if type(t)~="number" then return false end
    if t-recoveryWindow>=60 then recoveryWindow=t;recoveryCount=0 end
    if recoveryCount>=2 then return false end
    if recoveryCount>0 and t-recoveryAt<3 then return nil end
    recoveryAt=t;recoveryCount=recoveryCount+1;return true
end
local function retryReadiness()
    -- A depleted retry budget stays dormant under steady conditions; only
    -- an actually observed loss and return of the native provider/loaded
    -- CVars earns another bounded initialization attempt, not mere time or
    -- normal combat/zone events. This check performs no native writes.
    if not retryDormant then return end
    if not nativeAvailable() then retryHadUnready=true;return end
    if C_CVar and C_CVar.AreCVarsLoaded then
        local loaded=read(C_CVar.AreCVarsLoaded)
        if loaded==false then retryHadUnready=true;return end
        if loaded~=true then return end -- an unreadable flag proves nothing
    end
    if not retryHadUnready then return end
    retryDormant,retryHadUnready,initialRetry=false,false,true
    recoveryCount,recoveryAt=0,0
    recoveryWindow=read(GetTime) or 0
    return true
end
local function recoverNative()
    if not outOfCombat() or changing or lueurLoaded() or not hasInputStyle(0) then return end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return end
    observeNativeChoices()
    if not initialRetry or activePlate then return end
    -- Only bounded initialization of still-unowned, unoverridden settings.
    -- The provider can settle, but a changed known preference never retries.
    for _,spec in ipairs(cvars)do
        if not cvars.skipped(spec) then
            local k=spec[1];local current=cget(k)
            if current==nil then
                if not spec.optional then return end
            else
                local original=retryBaseline and retryBaseline[k]
                if original and not sameValue(current,original) and not cvarDesired(spec,current) then
                    preservePreference(spec,current)
                end
            end
        end
    end
    local allowed=recoveryPermit()
    if allowed==false then initialRetry=false;retryDormant=true;return end
    if not allowed then return end
    started=false;initialRetry=false
    apply()
end
local function refreshCursorIDs(unclassifiedNumeric)
    -- Native file-ID metadata can settle after the initial three passes.
    -- Only a positively returned, ordinary unclassified numeric cursor
    -- can earn either of two later bounded retries in the same world
    -- session. Never retry a protected/errored cursor, inspect hidden
    -- objects, or poll the art registry once the cue is classified.
    if type(GetFileIDFromPath)~="function" or cursorIDAttempts>=5
        or cursorIDAttempts>=3 and unclassifiedNumeric~=true then return end
    local t=read(GetTime)
    if type(t)~="number" or t~=t or t>=math.huge or t<cursorIDRetryAt then return end
    cursorIDAttempts=cursorIDAttempts+1
    local delays={1,3,15,30,math.huge}
    cursorIDRetryAt=t+delays[cursorIDAttempts]
    for k,category in pairs(nativeCursors) do
        for _,prefix in ipairs({"","Unable"}) do
            local path="Interface\\Cursor\\"..prefix..k
            local id=read(GetFileIDFromPath,path)
            if type(id)~="number" or id<=0 then id=read(GetFileIDFromPath,path..".blp") end
            if type(id)=="number" and id>0 then nativeIDs[id]={category,prefix~=""} end
        end
    end
end
local function prepareCursor()
    local available=ordinary(probe) and (type(probe)=="table" or type(probe)=="userdata")
    if available and probeReady then return true end
    if not UIParent or type(SetUnitCursorTexture)~="function" then return false end
    local t=read(GetTime)
    if type(t)=="number" and t==t and t>=0 and t<math.huge then
        if probeRetryAt and t>=probeRetryAt and t-probeRetryAt<.25 then return available end
        probeRetryAt=t
    end
    -- Scratch art is addon-owned. Keep an ordinary draft across a
    -- transient layout refusal, but never cache an opaque constructor
    -- result as the permanent cursor probe.
    if not ordinary(probe) or type(probe)~="table" and type(probe)~="userdata" then
        probe,probeReady,probeResetMode,probeColorFailedAt=nil,nil,nil,nil
        local ok,texture=pcall(UIParent.CreateTexture,UIParent,nil,"BACKGROUND")
        if not ok or not ordinary(texture) or type(texture)~="table" and type(texture)~="userdata" then return false end
        probe=texture
    end
    local ok,hidden=pcall(function()
        local fn=probe.Hide
        if not ordinary(fn) or type(fn)~="function" then return false end
        local result=fn(probe)
        if not ordinary(result) or result==false then return false end
        local getter=probe.IsShown
        if not ordinary(getter) or getter~=nil and type(getter)~="function" then return false end
        return getter==nil or read(getter,probe)==false
    end)
    if ok and hidden==true then probeReady=true;probeRetryAt=nil end
    -- Scratch geometry is never anchored or sized. Its optional Hide
    -- receipt must not suppress a usable, exact native cursor sample.
    -- resetProbe/classify still require fresh ordinary asset evidence.
    refreshCursorIDs()
    return true
end
-- Cursor classification by documented SetUnitCursorTexture; only readable
-- native cursor art, never tooltips from protected minimap pixels.
local function classifyArt(val)
    if type(val)=="number" then local x=nativeIDs[val];if x then return x[1],x[2] end end
    if type(val)~="string" then return nil end
    local name=val:lower()
    local blocked=name:find("unable",1,true)~=nil
    -- GetTexture may return the ordinary asset path, not its numeric ID.
    -- Recognize the exact stock Cursor/Gather asset (including its Unable
    -- variant) the same way as the existing native numeric mapping.
    -- Do not treat arbitrary filenames containing "gather" as this cue.
    local normalized=name:gsub("\\","/")
    local basename=normalized:match("^interface/cursor/([^/]+)$")
    if basename then basename=basename:gsub("%.blp$",""):gsub("%.dds$","") end
    if basename=="gather" or basename=="unablegather" then return "herb",basename=="unablegather" end
    if name:find("gatherherb",1,true) or name:match("^gather$") or name:match("^unablegather$") or name:find("_gather_",1,true) or name:find("_unablegather_",1,true) then return "herb",blocked end
    if name:find("mine",1,true) or name:find("mining",1,true) then return "ore",blocked end
    if name:find("quest",1,true) then return "quest",blocked end
    if name:find("picklock",1,true) or name:find("lootall",1,true) or name:find("pickup",1,true) then return "loot",blocked end
end
-- A native gathering icon is strongest evidence and supports all locales.
-- Seeded and alternate gathering-node variants sometimes expose a generic
-- cursor instead. Use independently exposed exact GameObject identity, not
-- hidden world/minimap data, when the native cursor legitimately returns false.
local function identityValue(f,unit)
    if type(f)~="function" then return nil,true end
    local ok,v=pcall(f,unit)
    if not ok or not ordinary(v) then return nil,false end
    return v,true
end
local function objectID(guid)
    if type(guid)~="string" then return nil end
    local id=guid:match("^GameObject%-%d+%-%d+%-%d+%-%d+%-(%d+)%-[%x]+$")
    return id and tonumber(id) or nil
end
local function nativeNonObjectGUID(guid)
    if type(guid)~="string" then return false end
    local kind=guid:match("^([%a]+)%-")
    return kind=="Player" or kind=="Creature" or kind=="Pet" or kind=="Vehicle"
end
local function clearObjectConflict(unit)
    if objectConflicts[unit] then objectConflicts[unit]=nil;conflictCount=conflictCount-1 end
end
local function noteObjectConflict(unit,guid)
    if not objectID(guid) then return end
    if not objectConflicts[unit] then
        if conflictCount>=2048 then conflictOverflow=true;return end
        conflictCount=conflictCount+1
    end
    objectConflicts[unit]=guid
end
local function normalizedName(n)
    if not ordinary(n) or type(n)~="string" then return nil end
    n=n:lower():match("^%s*(.-)%s*$")
    return n~="" and n or nil
end
local function catalogKind(unit,preferID)
    local guid,ok=identityValue(UnitGUID,unit)
    if not ok then return nil,true end
    local name,nameOK=identityValue(UnitName,unit)
    if not nameOK then return nil,true end
    local id=objectID(guid)
    -- A provided non-gameobject GUID is a contradiction, not a fallback.
    if guid and guid~="" and not id then return nil,true end
    local n=normalizedName(name)
    local row=id and catalogIDs[id]
    if row then
        local locale=read(GetLocale)
        -- IDs are global; compare the English name only where it is meaningful.
        if (locale=="enUS" or locale=="enGB") and n and row[2]~="" and n~=row[2] then return nil,true end
        return row[1]
    end
    if preferID then return nil end
    if n then return catalogNames[n] end
end
local function probeBlank()
    for _,key in ipairs({"GetTexture","GetAtlas"})do
        local got,getter=pcall(function()return probe[key]end)
        if not got or not ordinary(getter) then return false end
        if getter==nil and key~="GetTexture" then
            -- A historical ordinary absent atlas accessor is not read below.
        else
            if type(getter)~="function" then return false end
            local readOK,value=pcall(getter,probe)
            if not readOK or not ordinary(value) or value~=nil and value~="" and value~=0 then return false end
        end
    end
    return true
end
local function colorResetProbe()
    -- Only our exact hidden UIParent scratch region, positively ordinary
    -- writable. A transparent native color may clear an unavailable nil
    -- asset setter; independent getters must then prove no old cursor or
    -- atlas remains. Refused/opaque/stale reads do not classify anything.
    local now=read(GetTime)
    if type(now)~="number" or now~=now or now<0 or now>=math.huge then now=nil end
    if probeColorFailedAt and (not now or probeColorFailedAt==math.huge
        or now>=probeColorFailedAt and now-probeColorFailedAt<.25) then return false end
    local function failed() probeColorFailedAt=now or math.huge;return false end
    if not ownVisualWritable or not ownVisualWritable(probe) or method(probe,"GetParent")~=UIParent
        or method(probe,"IsShown")~=false then return failed() end
    local ok,setter=pcall(function()return probe.SetColorTexture end)
    if not ok or not ordinary(setter) or type(setter)~="function" then return failed() end
    local done,result=pcall(setter,probe,0,0,0,0)
    if not done or not ordinary(result) or result~=nil and result~=true then return failed() end
    if not ownVisualWritable(probe) or method(probe,"GetParent")~=UIParent
        or method(probe,"IsShown")~=false or not probeBlank() then return failed() end
    probeColorFailedAt=nil
    probeResetMode="transparent"
    return true
end
local function resetProbe()
    if probeResetMode=="transparent" then return colorResetProbe() end
    -- Preserve the ordinary native clear path. Only an explicit false on
    -- our own scratch can select an independent positive transparent blank
    -- proof; secret/throws, accepted-but-stale values or unreadable getters
    -- never enter the alternative path.
    local ok,setter=pcall(function()return probe.SetTexture end)
    if not ok or not ordinary(setter) or type(setter)~="function" then return false end
    local cleared,result=pcall(setter,probe,nil)
    if not cleared or not ordinary(result) then return false end
    if result==false then return colorResetProbe() end
    if result~=nil and result~=true and result~=1 then return false end
    return probeBlank()
end

local function classify(unit)
    if read(UnitIsGameObject,unit)~=true then return nil end
    if not prepareCursor() or type(SetUnitCursorTexture)~="function" then return nil end
    -- Reused native cursor probes can retain the previous target's art
    -- during a handoff. Clear only our own scratch texture before asking
    -- the native API to paint the current unit.
    if not resetProbe() then return nil end
    local called,hasCursor=pcall(SetUnitCursorTexture,probe,unit,nil,true,false)
    if not called or not ordinary(hasCursor) or type(hasCursor)~="boolean" then return nil end
    local kind,blocked
    if hasCursor then
        local ok,raw=pcall(probe.GetTexture,probe)
        if not ok or not ordinary(raw) then return nil end
        local atlas
        if type(probe.GetAtlas)=="function" then
            local a,b=pcall(probe.GetAtlas,probe);if not a or not ordinary(b) then return nil end;atlas=b
        end
        kind,blocked=classifyArt(raw)
        local atlasKind,atlasBlocked=classifyArt(atlas)
        if kind and atlasKind and kind~=atlasKind then return nil end
        if not kind then kind,blocked=atlasKind,atlasBlocked
        elseif atlasKind==kind then blocked=blocked or atlasBlocked end
        if not kind and type(raw)=="number" and raw>0 and raw<math.huge and raw%1==0 then
            refreshCursorIDs(true)
            kind,blocked=classifyArt(raw)
        end
        if kind=="herb" or kind=="ore" then
            local exact,contradiction=catalogKind(unit,true)
            -- Two contradictory ordinary category receipts are not
            -- permission to draw for the wrong learned profession.
            if contradiction or exact and exact~=kind then return nil end
            return kind,blocked,true
        end
    end
    -- No stale probe texture read after false; no fallback on a secret
    -- cursor/identity. A conflicting explicit category requires exact ID.
    local known,contradiction=catalogKind(unit,kind=="quest" or kind=="loot")
    if contradiction then return nil end
    if known then return known,blocked==true end
    if not hasCursor then return nil end
    if AT.db.gathererQuestObjects==true and read(C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest,unit)==true then return "quest",blocked end
    if kind=="loot" and AT.db.gathererLootables==true then return kind,blocked end
end
local function plateAccess(p,explicit)
    if not ordinary(p) or type(p)~="table" and type(p)~="userdata" then return false end
    local ok,access=pcall(function()return p.CanBeAccessedInContext end)
    return ok and ordinary(access) and (access==nil and not explicit or read(access,p)==true)
end
local function plateFor(unit)
    local p=read(C_NamePlate and C_NamePlate.GetNamePlateForUnit,unit,false)
    if not p or method(p,"IsForbidden")~=false then return nil end
    -- The world attachment needs the same access receipt as the screen
    -- overlay. An explicit denial cannot authorize either rendering path.
    if not plateAccess(p) then return nil end
    if method(p,"IsShown")~=true then return nil end
    if method(p,"IsVisible")~=true then return nil end
    local alpha=method(p,"GetEffectiveAlpha")
    if type(alpha)~="number" or not (alpha>0 and alpha<=1) then return nil end
    return p
end
-- Native NamePlateBaseMixin:GetUnit is literally its unitToken.
-- Only an ordinary absent public method (not its refused/opaque result)
-- may use the exact current stock GameObject binding as a read-only
-- fallback. Unknown or inconsistent native fields never prove a node.
local function nativeToken(p,contextKnown)
    if not contextKnown and (method(p,"IsForbidden")~=false or not plateAccess(p)) then return end
    local ok,getter=pcall(function()return p.GetUnit end)
    if not ok or not ordinary(getter) then return end
    if type(getter)=="function" then return read(getter,p) end
    if getter~=nil or not plateAccess(p,true) or read(InCombatLockdown)~=false then return end
    local protected=method(p,"IsProtected")
    if protected~=false and protected~=true then return end
    local function field(obj,key)
        if not ordinary(obj) or type(obj)~="table" then return nil,false end
        local got,v=pcall(function()return obj[key]end)
        if got and ordinary(v) then return v,true end
        return nil,false
    end
    local driver,base=NamePlateDriverFrame,NamePlateBaseMixin
    if not ordinary(driver) or type(driver)~="table" or not ordinary(base) or type(base)~="table" then return end
    local native,nativeOK=field(base,"GetUnit")
    local owner,ownerOK=field(p,"driverFrame")
    local template,templateOK=field(p,"unitFrameTemplate")
    local stock,stockOK=field(p,"UnitFrame")
    local raw,rawOK=field(p,"unitToken")
    if not nativeOK or type(native)~="function" or not ownerOK or owner~=driver
        or not templateOK or template~="NamePlateUnitFrameTemplate" or not stockOK
        or not rawOK or type(raw)~="string" or not raw:match("^nameplate%d+$")
        or method(stock,"IsForbidden")~=false or not plateAccess(stock,true)
        or method(stock,"IsProtected")~=false or method(stock,"GetParent")~=p then return end
    local child,childOK=field(stock,"unit")
    if not childOK or child~=raw or method(p,"IsVisible")~=true
        or read(C_NamePlate and C_NamePlate.GetNamePlateForUnit,raw,false)~=p
        or read(UnitIsGameObject,raw)~=true or not objectID(read(UnitGUID,raw)) then return end
    if type(issecurevariable)=="function" and (read(issecurevariable,p,"UnitFrame")~=true
        or read(issecurevariable,p,"unitToken")~=true or read(issecurevariable,stock,"unit")~=true) then return end
    return raw,true
end
local function sameNativeObject(a,b)
    -- A positive native alias comparison must not override ordinary
    -- different object GUIDs or a restricted identity receipt.
    local x,xOK=identityValue(UnitGUID,a);local y,yOK=identityValue(UnitGUID,b)
    if not xOK or not yOK then return false end
    local xi,yi=objectID(x),objectID(y)
    if x~=nil and x~="" and not xi or y~=nil and y~="" and not yi
        or xi and yi and x~=y then return false end
    if type(UnitIsUnit)=="function" then
        local ok,match=pcall(UnitIsUnit,a,b)
        if not ok or not ordinary(match) then return false end
        if match==true then return true end
    end
    return xi~=nil and yi~=nil and x==y and not duplicateOverflow and not duplicateGUIDs[x]
end
local function directBinding(alias,p)
    if not p then return false end
    local token,fallback=nativeToken(p,true)
    if type(token)~="string" or not token:match("^nameplate%d+$") then return false end
    -- The direct public soft/mouseover lookup itself exposes this exact
    -- visible native frame, including before its ordinary ADD token
    -- mapping/identity fields settle. A current native token lookup may
    -- legitimately return nil in that window. Never accept a different
    -- concrete frame, restricted/error result, or contradictory GUID.
    local provider=C_NamePlate and C_NamePlate.GetNamePlateForUnit
    if type(provider)~="function" or not ordinary(provider) then return false end
    local ok,mapped=pcall(provider,token,false)
    if not ok or not ordinary(mapped) or mapped~=nil and mapped~=p or fallback and mapped~=p then return false end
    local x,xOK=identityValue(UnitGUID,token);local y,yOK=identityValue(UnitGUID,alias)
    if not xOK or not yOK then return false end
    local xi,yi=objectID(x),objectID(y)
    if x~=nil and x~="" and not xi or y~=nil and y~="" and not yi
        or xi and yi and x~=y then return false end
    -- A genuine current direct alias can predate the token's object bit,
    -- but cannot override an opaque/rejected flag. No uniqueness inferred.
    local flag,known=identityValue(UnitIsGameObject,token)
    if fallback then return known and flag==true and xi~=nil and yi~=nil and x==y
        and read(UnitIsUnit,token,alias)==true end
    return known and (flag==true or flag==false or flag==nil)
end
-- A public soft-interact nameplate may be visible before its public
-- GetUnit() returns the nameplate token. Only that exact successful
-- ordinary nil is accepted, never a withheld/error/missing getter or a
-- different token. The positive direct object/identity and actual freshly
-- classified native gather cursor are both independently re-proved.
local function coldDirectReceipt(alias,p)
    if alias~=SOFT or not p or method(p,"IsForbidden")~=false or not plateAccess(p) then return end
    local provider=C_NamePlate
    if not ordinary(provider) or type(provider)~="table" then return end
    local ok,lookup=pcall(function()return provider.GetNamePlateForUnit end)
    local known,getter=pcall(function()return p.GetUnit end)
    if not ok or not ordinary(lookup) or type(lookup)~="function"
        or not known or not ordinary(getter) or type(getter)~="function" then return end
    local returned,token=pcall(getter,p)
    if not returned or not ordinary(token) or token~=nil then return end
    local guid,readable=identityValue(UnitGUID,alias)
    local flag,flagOK=identityValue(UnitIsGameObject,alias)
    if not readable or not objectID(guid) or not flagOK or flag~=true
        or duplicateOverflow or duplicateGUIDs[guid] then return end
    if plateFor(alias)~=p then return end
    local current=C_NamePlate
    if not ordinary(current) or not rawequal(current,provider) then return end
    local stable,lookupNow=pcall(function()return current.GetNamePlateForUnit end)
    if not stable or not ordinary(lookupNow) or not rawequal(lookupNow,lookup) then return end
    local final,tokenNow=pcall(getter,p)
    if not final or not ordinary(tokenNow) or tokenNow~=nil then return end
    return {plate=p,provider=provider,lookup=lookup,getter=getter,guid=guid}
end
local function sameColdDirect(a,b)
    return a and b and a.plate==b.plate and a.provider==b.provider and a.lookup==b.lookup
        and a.getter==b.getter and a.guid==b.guid
end
local function invalidateCensus()
    censusWork,completeCensus=nil,nil
    uniqueCoverageUnknown=true
end
local function withdrawPrior(work)
    if work then work.keep=false end
    completeCensus=nil
    local changed=not uniqueCoverageUnknown
    uniqueCoverageUnknown=true
    return changed
end
local function dropVisible(unit)
    local old=visibleUnits[unit]
    if old~=nil then
        visibleUnits[unit]=nil
        visibleCount=visibleCount-1
        if pruneCursor==unit then pruneCursor=nil end
    end
    return old
end
local function trimStale(limit)
    -- No forced scan or hidden units: these are only existing exact
    -- event/census token receipts. A missing REMOVE is not permission
    -- to forget a live/unknown unit. Require ordinary native absence.
    local activeToken=activePlate and nativeToken(activePlate)
    if activePlate and type(activeToken)~="string" then return 0 end
    local removed=0
    for _=1,limit do
        local ok,unit=pcall(next,visibleUnits,pruneCursor)
        if not ok or unit==nil then pruneCursor=nil;break end
        pruneCursor=unit
        local exists=UnitExists
        if unit~=activeUnit and unit~=activeToken and ordinary(exists)
            and read(exists,unit)==false then
            -- An ordinary false existence bit may precede native plate
            -- retirement. Corroborate actual nil native frame mapping;
            -- refused/secret/late positive bindings are not stale.
            local api=C_NamePlate
            local provider=ordinary(api) and type(api)=="table" and api.GetNamePlateForUnit
            if ordinary(provider) and type(provider)=="function" then
                local known,plate=pcall(provider,unit,false)
                if known and ordinary(plate) and plate==nil and UnitExists==exists
                    and C_NamePlate==api and api.GetNamePlateForUnit==provider then
                    dropVisible(unit);removed=removed+1
                end
            end
        end
    end
    if removed>0 then withdrawPrior(censusWork) end
    return removed
end
local function rememberVisible(unit,plate,allowPrune)
    if visibleUnits[unit]==nil then
        if visibleCount>=MAX_VISIBLE_WITNESSES and allowPrune then
            local now=read(GetTime)
            local clock=type(now)=="number" and now==now and now>=0 and now<math.huge
            -- A burst at the cap cannot repeat a 32-token probe per ADD,
            -- including when every existing identity is still live/opaque.
            if not capSweepAttempted or clock and (not capSweepAt or now<capSweepAt or now-capSweepAt>=.25) then
                capSweepAttempted=true;capSweepAt=clock and now or nil
                trimStale(32)
            end
        end
        if visibleCount>=MAX_VISIBLE_WITNESSES then
            -- Incomplete or unavailable native census must not retain
            -- unbounded strong plate references. Don't infer uniqueness
            -- when an extra event witness cannot be retained. A complete
            -- bounded census may still replace this side cache outright.
            withdrawPrior(censusWork)
            return false
        end
        visibleCount=visibleCount+1
    end
    visibleUnits[unit]=plate
    return true
end
local function replaceVisible(fresh)
    visibleUnits,visibleCount,pruneCursor=fresh,0,nil
    capSweepAttempted,capSweepAt=false,nil
    for _ in pairs(fresh) do visibleCount=visibleCount+1 end
end
local function censusAgeOK(snapshot,now)
    return snapshot and type(snapshot.at)=="number" and snapshot.at==snapshot.at
        and type(now)=="number" and now==now and now>=snapshot.at and now-snapshot.at<=1.6
end
local function keepPrior(work)
    if not work or not work.keep then return false end
    local now=read(GetTime)
    local guid,known=identityValue(UnitGUID,work.unit)
    return type(now)=="number" and now==now and now<=work.retainUntil and censusAgeOK(work.prior,now)
        and activeResolution=="unique" and activeUnit==work.unit and activePlate==work.plate
        and known and objectID(guid)~=nil and guid==work.guid
        and plateFor(work.unit)==work.plate and nativeToken(work.plate,true)==work.unit
end
local function advanceCensus(limit)
    local work=censusWork
    if not work then return end
    if C_NamePlate~=work.provider or not C_NamePlate
        or C_NamePlate.GetNamePlates~=work.getList or C_NamePlate.GetNamePlateForUnit~=work.getPlate then
        invalidateCensus();return true
    end
    local lengthOK,length=pcall(function()return #work.plates end)
    if not lengthOK or length~=work.arrayCount then invalidateCensus();return true end
    local changed=false
    if work.keep and not keepPrior(work) then changed=withdrawPrior(work) end
    local function uncertain()
        work.uncertain=true
        if withdrawPrior(work) then changed=true end
    end
    local function different()
        if work.keep and withdrawPrior(work) then changed=true end
    end
    local function finish()
        if censusWork~=work then return changed end
        censusWork=nil
        if not work.uncertain then
            -- The native API returns an ordinary Lua list snapshot; check
            -- only raw references (not native unit APIs) before accepting
            -- it, so an unexpected in-place replacement cannot commit a
            -- generation whose earlier slice no longer matches.
            local count=0
            for key,plate in pairs(work.plates)do
                count=count+1
                if count>2048 or not ordinary(key) or not ordinary(plate)
                    or work.raw[key]~=plate then work.uncertain=true;break end
            end
            if count~=work.count then work.uncertain=true end
            if not work.uncertain and work.staged then
                -- An ordinary multi-frame census may straddle a silent
                -- change of the native list. Re-read the native snapshot
                -- once at commit and compare raw frame membership/count,
                -- not a second native token or unit scan.
                local current=read(work.getList,false)
                if type(current)~="table" then work.uncertain=true
                else
                    local count,seen=0,{}
                    for _,p in pairs(current)do
                        count=count+1
                        if count>2048 or not ordinary(p) or not work.members[p] then work.uncertain=true;break end
                        seen[p]=(seen[p] or 0)+1
                        if seen[p]>work.members[p] then work.uncertain=true;break end
                    end
                    if count~=work.count then work.uncertain=true end
                end
            end
        end
        if work.uncertain then
            -- Retain actual ADD/soft aliases even when the complete
            -- uniqueness proof was refused by the native client.
            trimStale(64)
            for u,p in pairs(work.fresh)do rememberVisible(u,p,false) end
            withdrawPrior(work)
        else
            replaceVisible(work.fresh);duplicateGUIDs,duplicateCount,duplicateOverflow={},0,false
            objectConflicts,conflictCount,conflictOverflow={},0,false
            completeCensus={seen=work.seen,guids=work.guids,arrayCount=work.arrayCount,at=read(GetTime)}
            uniqueCoverageUnknown=false
        end
        return true
    end
    for _=1,limit do
        local ok,key,p=pcall(next,work.plates,work.key)
        if not ok or not ordinary(key) then uncertain();return finish() end
        if key==nil then return finish() end
        work.key=key
        work.count=work.count+1
        -- Native list only, spread over bounded frames. This defensive
        -- total cap refuses an anomalous list rather than growing forever.
        if work.count>2048 then uncertain();return finish() end
        if ordinary(p) and (type(p)=="table" or type(p)=="userdata") then
            work.raw[key]=p;work.members[p]=(work.members[p] or 0)+1
            local forbidden=method(p,"IsForbidden")
            local accessible=forbidden==false and plateAccess(p)
            local shown
            if accessible then shown=method(p,"IsShown") end
            local witness=false
            if forbidden==nil or forbidden==false and (not accessible or shown==nil) then uncertain()
            elseif accessible and shown==true then
                local visible=method(p,"IsVisible")
                if visible~=false then
                    local u=nativeToken(p,true)
                    if type(u)=="string" and u:match("^nameplate%d+$") then
                        witness=u
                        local isObject,known=identityValue(UnitIsGameObject,u)
                        if isObject==true then
                            clearObjectConflict(u)
                            local exact=read(work.getPlate,u,false)
                            local guid,readable=identityValue(UnitGUID,u)
                            local alpha=method(p,"GetEffectiveAlpha")
                            if exact==p and alpha==0 then
                                -- An ordinary native zero-alpha frame is
                                -- positively not currently visible, not an
                                -- uncertain additional gathering marker.
                                if work.keep and work.prior.guids[u]~=nil then different() end
                            elseif visible==true and exact==p and readable and type(alpha)=="number" and alpha>0 and alpha<=1 then
                                local object=objectID(guid)
                                if guid~=nil and guid~="" and not object then uncertain()
                                else
                                    if object then
                                        local prior=work.guidOwners[guid]
                                        if prior and prior~=u then
                                            if not duplicateGUIDs[guid] then
                                                if duplicateCount<2048 then duplicateGUIDs[guid]=true;duplicateCount=duplicateCount+1
                                                else duplicateOverflow=true end
                                            end
                                            uncertain()
                                        else work.guidOwners[guid]=u end
                                    end
                                    work.fresh[u],work.guids[u]=p,object and guid or false
                                    -- New/changed token classification invalidates
                                    -- the previous completed proof immediately.
                                    if work.keep and (not object or work.prior.guids[u]~=guid) then different() end
                                    if not rememberVisible(u,p,false) then changed=true end -- exact focus alias evidence
                                end
                            else uncertain() end
                        elseif not known or isObject==nil or objectConflicts[u] or conflictOverflow or pendingUnits[u] then
                            -- A cold contradictory ordinary false bit on
                            -- an actual ADD with a GameObject GUID remains
                            -- uncertain across later complete censuses.
                            local guid,readable=identityValue(UnitGUID,u)
                            if readable and nativeNonObjectGUID(guid) then clearObjectConflict(u)
                            else
                                if readable then noteObjectConflict(u,guid) end
                                uncertain()
                            end
                        end
                        if work.keep and isObject~=true and work.prior.guids[u]~=nil then different() end
                    else uncertain() end
                end
            end
            if work.keep and work.prior.seen[p]~=witness then different() end
            if work.seen[p]~=nil and work.seen[p]~=witness then uncertain() end
            work.seen[p]=witness
        else uncertain() end
    end
    local ok,key=pcall(next,work.plates,work.key)
    if not ok or not ordinary(key) then uncertain();return finish() end
    if key==nil then return finish() end
    work.staged=true
    return changed
end
local function seedVisibleObjects()
    if not hasGatheringInterest() then invalidateCensus();return end
    interestActive=true
    if censusWork then return end -- never replace an unfinished generation
    censusGeneration=censusGeneration+1
    local prior=not uniqueCoverageUnknown and completeCensus
    if not C_NamePlate or type(C_NamePlate.GetNamePlates)~="function" then invalidateCensus();trimStale(64);return end
    local plates=read(C_NamePlate.GetNamePlates,false)
    if type(plates)~="table" then invalidateCensus();trimStale(64);return end
    local ok,arrayCount=pcall(function()return #plates end)
    if not ok or type(arrayCount)~="number" then invalidateCensus();trimStale(64);return end
    local now=read(GetTime)
    local guid=prior and activeUnit and prior.guids[activeUnit]
    -- Never infer a new unique marker from an incomplete slice. Only the
    -- exact already-complete visible marker may persist during a bounded
    -- stable refresh (at most .5s beyond the ordinary one-second cadence);
    -- any new/unknown/recycled evidence or focus change withdraws it.
    local keep=prior and prior.arrayCount==arrayCount and activeResolution=="unique"
        and activePlate and activeUnit and objectID(guid)~=nil and type(now)=="number" and now==now
    local work={plates=plates,arrayCount=arrayCount,count=0,seen={},fresh={},guids={},guidOwners={},raw={},members={},prior=prior,
        provider=C_NamePlate,getList=C_NamePlate.GetNamePlates,getPlate=C_NamePlate.GetNamePlateForUnit,
        keep=keep,unit=activeUnit,plate=activePlate,guid=guid,retainUntil=keep and now+.5 or nil}
    censusWork=work
    if not keep or not keepPrior(work) then withdrawPrior(work) end
    -- Preserve the existing immediate small native census (up to 200
    -- ordinary array entries). Larger crowds use strictly 64 per frame.
    advanceCensus(arrayCount>0 and arrayCount<=200 and 200 or 64)
end
local function removePending(unit)
    if pendingUnits[unit] then pendingUnits[unit]=nil;pendingCount=pendingCount-1 end
end
local function ordinaryNonObject(unit)
    local guid,ok=identityValue(UnitGUID,unit)
    return ok and nativeNonObjectGUID(guid)
end
local function queuePending(unit)
    -- Only actual native ADD event tokens. An initially absent object bit
    -- can settle on the next frames; never scan arbitrary unit IDs.
    if pendingUnits[unit] then return end
    if pendingCount>=48 then
        local oldest,index
        for token,row in pairs(pendingUnits)do
            if not index or row.serial<index then oldest,index=token,row.serial end
        end
        if oldest then removePending(oldest) end
    end
    pendingSerial=pendingSerial+1
    pendingUnits[unit]={left=8,serial=pendingSerial};pendingCount=pendingCount+1
end
local function reconcilePending(force)
    -- At most 48 event tokens, every quarter second for two seconds; no
    -- indefinite polling and no broader native enumeration.
    if pendingCount==0 or not force and pendingElapsed<.25 then return end
    pendingElapsed=0
    for token,row in pairs(pendingUnits)do
        if read(UnitIsGameObject,token)==true then
            clearObjectConflict(token);invalidateCensus()
            rememberVisible(token,plateFor(token) or true,true)
            removePending(token)
        elseif ordinaryNonObject(token) then clearObjectConflict(token);removePending(token)
        else
            row.left=row.left-1
            if row.left<=0 then removePending(token) end
        end
    end
end
local function candidate(u,p,requireReach,confirmedObject)
    if not p or not confirmedObject and read(UnitIsGameObject,u)~=true then return nil end
    if requireReach and read(UnitIsInInteractRange,u)~=true then return nil end
    local k,b,positiveGatherCursor=classify(u)
    if k and eligibleKind(k) then return u,p,k,b,positiveGatherCursor end
end
local function resolve()
    if type(UnitIsGameObject)~="function" then return nil end
    local soft,readable=identityValue(UnitIsGameObject,SOFT)
    -- A native no-unit result can be ordinary nil rather than false. Only
    -- normalize it when UnitExists affirmatively confirms absence; secret
    -- or failed queries are never permission to use a different object.
    if not readable then return nil end
    if soft==nil and read(UnitExists,SOFT)==false then soft=false end
    if type(soft)~="boolean" then return nil end
    if soft then
        local direct=plateFor(SOFT)
        local u,p,k,b
        if directBinding(SOFT,direct) then u,p,k,b=candidate(SOFT,direct,false) end
        if u then return u,p,k,b end
        -- The active direct gathering object can have an ordinary zero
        -- nameplate alpha without losing its native identity/geometry.
        -- Never use that narrower proof for hover or uniqueness search.
        local zero,guid,api,get,token=markerRender.zeroFocus(SOFT)
        if zero then
            local kind,blocked=classify(SOFT)
            local current,sameGUID,sameAPI,sameGet,sameToken=markerRender.zeroFocus(SOFT,zero)
            if current==zero and sameGUID==guid and sameAPI==api and sameGet==get and sameToken==token
                and (kind=="herb" or kind=="ore") and eligibleKind(kind) then
                local receipt=combatMarker and combatMarker.zeroReceipt
                if not (receipt and receipt.plate==zero and receipt.guid==guid and receipt.api==api
                    and receipt.get==get and receipt.token==token) then
                    receipt={plate=zero,guid=guid,api=api,get=get,token=token}
                end
                return SOFT,zero,kind,blocked,"zero-focus",receipt
            end
        end
        local before=coldDirectReceipt(SOFT,direct)
        if before then
            local positive
            u,p,k,b,positive=candidate(SOFT,direct,false)
            if u and positive==true and (k=="herb" or k=="ore")
                and sameColdDirect(before,coldDirectReceipt(SOFT,direct)) then return u,p,k,b,"cold-direct" end
        end
        -- Resolve the same live object via another accessible nameplate token
        -- if the direct softinteract cursor/plate is not ready.
        for token in pairs(visibleUnits)do
            if read(UnitIsGameObject,token)==true and sameNativeObject(token,SOFT) then
                local exposed=plateFor(token)
                local bound,fallback
                if exposed then bound,fallback=nativeToken(exposed,true) end
                if bound==token and (not fallback or read(UnitIsUnit,token,SOFT)==true) then
                    u,p,k,b=candidate(token,exposed,false)
                    if u then return u,p,k,b end
                end
            end
        end
    end
    -- Hover fallback is still an actual, visible world-object nameplate.
    if read(UnitIsGameObject,"mouseover")==true and read(UnitIsInInteractRange,"mouseover")==true then
        local direct=plateFor("mouseover")
        local u,p,k,b
        if directBinding("mouseover",direct) then u,p,k,b=candidate("mouseover",direct,true) end
        if u then return u,p,k,b end
        for token in pairs(visibleUnits)do
            if read(UnitIsGameObject,token)==true and sameNativeObject(token,"mouseover") then
                local exposed=plateFor(token)
                local bound,fallback
                if exposed then bound,fallback=nativeToken(exposed,true) end
                if bound==token and (not fallback or read(UnitIsUnit,token,"mouseover")==true) then
                    u,p,k,b=candidate(token,exposed,true)
                    if u then return u,p,k,b end
                end
            end
        end
    end
    -- Underwater and other contexts can omit a soft target. Only select an
    -- already exposed visible native game object's plate if exactly one
    -- known gathering object is in native interaction range. No guessed
    -- distance, no hidden objects, and no choosing between multiple nodes.
    if censusWork and censusWork.keep and not keepPrior(censusWork) then withdrawPrior(censusWork) end
    if not soft and not uniqueCoverageUnknown and read(UnitExists,SOFT)==false
        and not censusAgeOK(completeCensus,read(GetTime)) then
        -- A long-held direct native focus can suspend background scans.
        -- Releasing that focus never revives an aged inferred marker.
        if censusWork then withdrawPrior(censusWork)
        else invalidateCensus();seedVisibleObjects() end
    end
    if not soft and not uniqueCoverageUnknown and read(UnitExists,SOFT)==false then
        local u,p,k,b,count
        count=0
        for token,witness in pairs(visibleUnits)do
            local plate=plateFor(token)
            local proof=completeCensus and completeCensus.guids[token]
            local confirmedObject=false
            if proof~=nil then
                if not plate then invalidateCensus();return nil end
                local guid,known=identityValue(UnitGUID,token)
                if not known or type(proof)=="string" and guid~=proof then invalidateCensus();return nil end
                local bit,readable=identityValue(UnitIsGameObject,token)
                if not readable or bit~=true then
                    -- An already-proved visible object cannot disappear
                    -- from uniqueness merely because its current object
                    -- bit is cold while the same actual GUID persists.
                    if known then noteObjectConflict(token,guid) end
                    invalidateCensus();return nil
                end
                confirmedObject=true
            end
            if plate then
                -- The token can be recycled between a complete census and
                -- the next visual evaluation. A late ADD with an initially
                -- absent plate may settle, but a different concrete frame
                -- or a mismatched/unreadable native GetUnit is not proof.
                if nativeToken(plate,true)~=token or witness~=true and witness~=plate then
                    invalidateCensus();return nil
                end
                if witness==true then visibleUnits[token]=plate end
            end
            local a,q,c,d=candidate(token,plate,true,confirmedObject)
            if a and (c=="herb" or c=="ore") then
                count=count+1
                if count>1 then return nil end
                u,p,k,b=a,q,c,d
            end
        end
        if count==1 then return u,p,k,b,"unique" end
    end
end
-- Original art: vector-like line textures replaced with original 512px
-- RGBA shape tiles in three power-of-two TGA atlases. Three texture regions
-- per marker, rather than up to 128 line primitives, retain smooth edges at
-- every supported size. Geometry uses the same nominal marker coordinate
-- system; the extra 16px per edge is transparent space for the optical bloom.
local assets={
    arrow="Interface\\AddOns\\NQT\\GathererArrowHD.tga",
    circle="Interface\\AddOns\\NQT\\GathererCircleHD.tga",
    triangle="Interface\\AddOns\\NQT\\GathererTriangleHD.tga",
}
-- Independent editable palette per shape. Tint all layers immediately; core
-- geometry is reused, and the soft glow genuinely adds light to the scene.
local defaultColors={arrow={1,.83,.12},circle={1,.12,.10},triangle={.21,1,.22}}
local function colorChannel(v,d)
    if not ordinary(v) or type(v)~="number" or v~=v or v==math.huge or v==-math.huge then return d end
    return math.max(0,math.min(1,v))
end
function AT.GetGathererColor(key)
    local d=defaultColors[key] or defaultColors.arrow
    local row=AT.db and AT.db.gathererColors
    row=type(row)=="table" and row[key] or nil
    if type(row)~="table" then return d[1],d[2],d[3] end
    return colorChannel(row[1],d[1]),colorChannel(row[2],d[2]),colorChannel(row[3],d[3])
end
-- The current frame mutators are void on success. A thrown or
-- explicitly refused/opaque receipt is never a completed layout.
local function ownedWrite(obj,k,...)
    if not ordinary(obj) or not obj then return false end
    local ok,fn=pcall(function()return obj[k]end)
    if not ok or not ordinary(fn) or type(fn)~="function" then return false end
    local called,result=pcall(fn,obj,...)
    return called and ordinary(result) and result~=false
end
local function ownedObject(v)
    return ordinary(v) and (type(v)=="table" or type(v)=="userdata")
end
local function ownCreate(parent,methodName,...)
    if not ownedObject(parent) then return nil end
    local ok,fn=pcall(function()return parent[methodName]end)
    if not ok or not ordinary(fn) or type(fn)~="function" then return nil end
    local child=read(fn,parent,...)
    if ownedObject(child) then return child end
end
local function ownFrame(parent)
    local f=read(CreateFrame,"Frame",nil,parent)
    if ownedObject(f) then return f end
end
local function clock()
    local t=read(GetTime)
    if type(t)=="number" and t==t and t>=0 and t<math.huge then return t end
end
local function retryDue(row,t)
    return not row.failed or t and (not row.at or t<row.at or t-row.at>=.25)
end
local function close(a,b)
    return ordinary(a) and type(a)=="number" and math.abs(a-b)<.005
end
local function tintReceipt(region,r,g,b)
    if not ownedObject(region) then return false end
    local ok,fn=pcall(function()return region.GetVertexColor end)
    if not ok or not ordinary(fn) then return false end
    if fn==nil then return nil end -- older ordinary texture adapter
    if type(fn)~="function" then return false end
    local got,a,c,d,e=pcall(fn,region)
    return got and close(a,r) and close(c,g) and close(d,b) and close(e,1)
end
local function tint(frame,slot,r,g,b,t)
    frame.tintState=frame.tintState or {}
    local region=frame[slot]
    local row=frame.tintState[slot]
    if not row or row.region~=region or row.r~=r or row.g~=g or row.b~=b then
        row={region=region,r=r,g=g,b=b};frame.tintState[slot]=row
    end
    local receipt=tintReceipt(region,r,g,b)
    if not row.failed and (receipt==true or row.ready and receipt==nil) then row.ready=true;return true end
    if not retryDue(row,t) then return false end
    local wrote=ownedWrite(region,"SetVertexColor",r,g,b,1)
    local after=tintReceipt(region,r,g,b)
    row.ready=wrote and after~=false
    row.failed=not row.ready;row.at=t
    return row.ready
end
local paintLines,lineArtReady,prepareLines
local function paint(frame,key)
    if not ownedObject(frame) then return false end
    if frame.renderer=="native-lines" then return paintLines(frame,key) end
    local r,g,b=AT.GetGathererColor(key)
    local t=clock()
    -- A cosmetic tint refusal must not invalidate the drawable atlas.
    -- Try each layer independently, keep its last drawable color and
    -- reattempt failures on the existing animation only, at bounded rate.
    local core=tint(frame,"core",r,g,b,t)
    local glow=tint(frame,"glow",r,g,b,t)
    local highlight=tint(frame,"highlight",r+(1-r)*.66,g+(1-g)*.66,b+(1-b)*.66,t)
    frame.tintPending=not (core and glow and highlight)
    frame.tintKey=key
    return not frame.tintPending
end
local function alphaReceipt(region,v)
    if not ownedObject(region) then return false end
    local ok,fn=pcall(function()return region.GetAlpha end)
    if not ok or not ordinary(fn) then return false end
    if fn==nil then return nil end
    if type(fn)~="function" then return false end
    return close(read(fn,region),v)
end
local function setGlow(frame,v,t)
    local region=frame.glow
    if not ownedObject(region) then return end
    local row=frame.glowState
    if not row or row.region~=region then row={region=region};frame.glowState=row end
    if not retryDue(row,t) then return end
    local wrote=ownedWrite(region,"SetAlpha",v)
    row.failed=not (wrote and alphaReceipt(region,v)~=false)
    row.at=t
end
-- A native bool success on our own exact asset can be authoritative
-- even when both documented nullable getters return ordinary blank.
-- Keep only a fresh successful exact assignment receipt on the same texture
-- and exact native setter/getters. Foreign/opaque readbacks always win.
local atlasReceipts=setmetatable({},{__mode="k"})
local function atlasTexture(t,key)
    if not ordinary(t) or not t then return false end
    local expected=assets[key]:lower():gsub("\\","/")
    -- The native texture path can omit its extension. All three exact
    -- bundled stems uniquely identify their own TGA, not arbitrary art.
    local stem=expected:gsub("%.tga$","")
    local matched=false
    local blankCount=0
    local primary,pathGetter
    -- Current SimpleTextureBase paths are nullable. An exact path is
    -- preferred; only the explicit same-owned native receipt below can
    -- supplement two ordinary blank paths. Foreign art never qualifies.
    for _,k in ipairs({"GetTexture","GetTextureFilePath"})do
        local ok,getter=pcall(function()return t[k]end)
        if not ok or not ordinary(getter) then return false end
        if getter~=nil then
            if type(getter)~="function" then return false end
            if k=="GetTexture" then primary=getter else pathGetter=getter end
            local got,value=pcall(getter,t)
            if not got or not ordinary(value) then return false end
            if value==nil or value=="" or value==0 then blankCount=blankCount+1 end
            if type(value)=="number" and value~=0 then
                if value~=value or value<=0 or value>=math.huge or value%1~=0 then return false end
                local id=value
                if not ordinary(C_Texture) or C_Texture~=nil and type(C_Texture)~="table" then return false end
                local found,resolver=pcall(function()return C_Texture and C_Texture.GetFilenameFromFileDataID end)
                if not found or not ordinary(resolver) or resolver~=nil and type(resolver)~="function" then return false end
                if resolver then
                    local ok,filename=pcall(resolver,id)
                    if not ok or not ordinary(filename) then return false end
                    value=filename
                    -- Native ID formatting is not a path. It contributes
                    -- no evidence, but a separate exact path can identify
                    -- our same texture. A conflicting real path never can.
                    if type(value)=="string" then
                        local unresolved=value:lower():match("^filedata%s*id%s+(%d+)$")
                        if unresolved and tonumber(unresolved)==id then value=nil end
                    end
                else value=nil end
            end
            if type(value)=="string" and value~="" then
                local canonical=value:lower():gsub("\\","/")
                if canonical~=expected and canonical~=stem then return false end
                matched=true
            elseif value~=nil and value~="" and value~=0 then return false end
        end
    end
    if matched then return true end
    if blankCount~=2 then return false end
    -- A native positive file ID is not an ordinary blank receipt, even
    -- when its two path accessors return nil. Never ignore contradiction.
    local idOK,idGetter=pcall(function()return t.GetTextureFileID end)
    if not idOK or not ordinary(idGetter) or idGetter~=nil and type(idGetter)~="function" then return false end
    if idGetter then
        local got,id=pcall(idGetter,t)
        if not got or not ordinary(id) or id~=nil and id~=0 then return false end
    end
    local setterOK,setter=pcall(function()return t.SetTexture end)
    if not setterOK or not ordinary(setter) or type(setter)~="function" then return false end
    local receipt=atlasReceipts[t]
    if receipt and ownVisualWritable(t) and method(t,"GetParent")==receipt.parent
        and receipt.key==key and receipt.setter==setter and receipt.primary==primary
        and receipt.path==pathGetter and receipt.id==idGetter then return true,true end
    return false,true,primary,pathGetter,idGetter
end
local function tile(frame,key,slot,layer,u1,u2,v1,v2,blend)
    -- Cache the native draft even if a subsequent texture write refuses.
    -- An unready atlas uses at most three pooled layers per style, not
    -- a new native frame/texture on each ordinary visual retry.
    local t=frame[slot]
    if not ownedObject(t) then
        frame[slot]=nil
        t=ownCreate(frame,"CreateTexture",nil,layer)
        if not t then error("Atlas layer unavailable") end
        frame[slot]=t
    end
    local ok,setter=pcall(function()return t.SetTexture end)
    if not ok or not ordinary(setter) or type(setter)~="function" then error("Atlas setter unavailable") end
    if not ownVisualWritable(t) or method(t,"GetParent")~=frame then error("Atlas owner unavailable") end
    atlasReceipts[t]=nil
    local wrote,result=pcall(setter,t,assets[key])
    -- Current SetTexture returns a native bool. An older void setter is
    -- compatible only with exact ordinary texture readback; explicit
    -- false, opaque or contradictory assignment never becomes ready.
    if not wrote or not ordinary(result) or result~=nil and result~=true then error("Atlas layer rejected") end
    local exact,blank,primary,pathGetter,idGetter=atlasTexture(t,key)
    if not exact and blank and result==true and ownVisualWritable(t)
        and frame[slot]==t and method(t,"GetParent")==frame then
        -- The fresh explicit native true already assigned our exact file
        -- to this ordinary owned region. Both nullable path getters and
        -- any file-ID getter independently proved ordinary blank, not a
        -- conflicting file. Do not make visibility depend on an unrelated
        -- SetTexture(nil) operation that need not be supported by the client.
        local fresh,methodNow=pcall(function()return t.SetTexture end)
        if not fresh or not ordinary(methodNow) or methodNow~=setter then error("Atlas setter changed") end
        atlasReceipts[t]={key=key,parent=frame,setter=setter,primary=primary,path=pathGetter,id=idGetter}
        exact=atlasTexture(t,key)
    end
    if not exact or not ownedWrite(t,"SetTexCoord",u1,u2,v1,v2)
        or not ownedWrite(t,"SetSize",132,132) or not ownedWrite(t,"ClearAllPoints")
        or not ownedWrite(t,"SetPoint","CENTER",frame,"CENTER",0,0)
        or not ownedWrite(t,"SetBlendMode",blend) then error("Atlas layer rejected") end
    return t
end
local function artReady(frame,key)
    if ownedObject(frame) and frame.renderer=="native-lines" then return lineArtReady(frame,key) end
    return ownedObject(frame) and frame.atlasReady==true and atlasTexture(frame.glow,key)
        and atlasTexture(frame.core,key) and atlasTexture(frame.highlight,key)
end
local function prepareArt(frame,key)
    if artReady(frame,key) then return true end
    if not ownedObject(frame) then return false end
    frame.atlasReady=nil
    frame.atlasFailure="layout"
    if not ownedWrite(frame,"Hide") or not ownedWrite(frame,"SetSize",100,100)
        or not ownedWrite(frame,"EnableMouse",false) then return false end
    local ok=pcall(function()
        -- Each exact layer is retained in the same draft on a failed
        -- attempt; its last accepted texture does not imply fresh success.
        frame.atlasFailure="glow"
        frame.glow=tile(frame,key,"glow","BACKGROUND",0,.5,0,.5,"ADD")
        frame.atlasFailure="core"
        frame.core=tile(frame,key,"core","ARTWORK",.5,1,0,.5,"BLEND")
        frame.atlasFailure="highlight"
        frame.highlight=tile(frame,key,"highlight","OVERLAY",0,.5,.5,1,"BLEND")
        setGlow(frame,.88,clock())
        paint(frame,key)
    end)
    if not ok then return false end
    frame.atlasReady=true
    if not artReady(frame,key) then frame.atlasReady=nil;frame.atlasFailure="identity";return false end
    frame.atlasFailure=nil;frame.renderer="atlas"
    return true
end
local function pulseGlow(frame,t)
    if not ownedObject(frame) then return end
    if frame.glowUnavailable then return end
    if frame.tintPending then paint(frame,frame.tintKey) end
    if type(t)=="number" and t==t and t>=0 and t<math.huge then
        -- Animate optional bloom only. A failed alpha receipt never
        -- hides solid art or causes a full marker/layout retry.
        setGlow(frame,.86+.14*math.sin(t*4),t)
    end
end
local function bounded(v,lo,hi,default)
    if not ordinary(v) or type(v)~="number" or v~=v or v==math.huge or v==-math.huge then return default end
    return math.floor(math.min(hi,math.max(lo,v))+.5)
end
function AT.GetGathererMarkerSize() return bounded(AT.db and AT.db.gathererMarkerSize,64,160,DEFAULT_SIZE) end
function AT.GetGathererMarkerOffset() return bounded(AT.db and AT.db.gathererMarkerOffset,-110,40,DEFAULT_OFFSET) end
function AT.GetGathererStyle()
    local key=AT.db and AT.db.gathererStyle
    return ordinary(key) and styles[key] and key or "arrow"
end
-- Both in-world art and preview are created at exactly the same nominal
-- geometry; scaling changes size without reallocating textures.
-- Native, file-independent fallback. The game exposes CreateLine and
-- SetColorTexture for addon-owned UI (also used by NQT's route renderer).
-- Draw one smooth closed outline and two translucent, wider strokes. All
-- geometry is pooled by its owner and style; only the single glow group's
-- opacity animates. No native object lookup or interaction happens here.
local lineVertices={
    arrow={{-8,38},{8,38},{8,2},{25,2},{0,-30},{-25,2},{-8,2},{-8,38}},
    triangle={{0,43},{-43,-33},{43,-33},{0,43}},
    circle={},
}
for i=0,48 do
    local a=i*math.pi/24
    lineVertices.circle[#lineVertices.circle+1]={43*math.cos(a),43*math.sin(a)}
end
local function lineCapable(owner)
    if not ownedObject(owner) or not ownVisualWritable(owner) then return false end
    local ok,fn=pcall(function()return owner.CreateLine end)
    return ok and ordinary(fn) and type(fn)=="function"
end
local function lineGroup(frame,slot)
    local f=frame[slot]
    if not ownedObject(f) then f=ownFrame(frame);frame[slot]=f end
    if not ownedObject(f) or not ownVisualWritable(f) or method(f,"GetParent")~=frame then return end
    if not ownedWrite(f,"SetSize",100,100) or not ownedWrite(f,"EnableMouse",false)
        or not anchor(f,"CENTER",frame,"CENTER",0,0) or not ownedWrite(f,"Show")
        or method(f,"IsShown")~=true then return end
    return f
end
local function lineEndpoint(line,key,group,v)
    local ok,getter=pcall(function()return line[key]end)
    if not ok or not ordinary(getter) then return false end
    if getter==nil then return true end -- older ordinary adapter
    if type(getter)~="function" then return false end
    local received,point,parent,x,y=pcall(getter,line)
    return received and ordinary(point) and ordinary(parent) and point=="CENTER"
        and rawequal(parent,group) and close(x,v[1]) and close(y,v[2])
end
local function lineStroke(group,pool,index,layer,a,b,width)
    local line=pool[index]
    if not ownedObject(line) then line=ownCreate(group,"CreateLine",nil,layer);pool[index]=line end
    if not ownedObject(line) or not ownVisualWritable(line) or method(line,"GetParent")~=group then return end
    if not ownedWrite(line,"SetStartPoint","CENTER",group,a[1],a[2])
        or not ownedWrite(line,"SetEndPoint","CENTER",group,b[1],b[2])
        or not ownedWrite(line,"SetThickness",width)
        or not lineEndpoint(line,"GetStartPoint",group,a) or not lineEndpoint(line,"GetEndPoint",group,b)
        or not ownedWrite(line,"Show") or method(line,"IsShown")~=true then return end
    local ok,getter=pcall(function()return line.GetThickness end)
    if not ok or not ordinary(getter) or getter~=nil and (type(getter)~="function" or not close(read(getter,line),width)) then return end
    return line
end
local function lineColor(lines,r,g,b,a)
    local success=true
    for _,line in ipairs(lines) do
        if not ownVisualWritable(line) or not ownedWrite(line,"SetColorTexture",r,g,b,a) then success=false end
    end
    return success
end
paintLines=function(frame,key)
    if not ownedObject(frame) or frame.renderer~="native-lines" then return false end
    local r,g,b=AT.GetGathererColor(key)
    local prior=frame.lineColor
    if prior and prior[1]==r and prior[2]==g and prior[3]==b and not frame.tintPending then return true end
    local t=clock()
    if frame.lineTintRetry and not retryDue(frame.lineTintRetry,t) then return false end
    local core=lineColor(frame.lineStrokes or {},r,g,b,1)
    local wide=lineColor(frame.lineWide or {},r,g,b,.16)
    local soft=lineColor(frame.lineSoft or {},r,g,b,.30)
    frame.lineColor={r,g,b};frame.tintKey=key
    frame.tintPending=not (core and (frame.lineGlowUnavailable or wide and soft))
    frame.lineTintRetry=frame.tintPending and {failed=true,at=t} or nil
    return core
end
lineArtReady=function(frame,key)
    return ownedObject(frame) and frame.lineReady==true and frame.lineKey==key
        and ownedObject(frame.lineCore) and method(frame.lineCore,"GetParent")==frame
        and method(frame.lineCore,"IsShown")==true
end
prepareLines=function(frame,key)
    if lineArtReady(frame,key) then return true end
    if not lineCapable(frame) then return false end
    local t=clock()
    if frame.lineRetry and not retryDue(frame.lineRetry,t) then return false end
    frame.lineRetry={failed=true,at=t}
    frame.lineReady=nil;frame.renderer="native-lines";frame.lineKey=key;frame.lineFailure="layout"
    if not ownedWrite(frame,"Hide") or not ownedWrite(frame,"SetSize",100,100)
        or not ownedWrite(frame,"EnableMouse",false) then return false end
    local glow=lineGroup(frame,"lineGlow")
    local core=lineGroup(frame,"lineCore")
    if not core then return false end
    frame.glow=glow
    if glow then
        local level=method(glow,"GetFrameLevel")
        if type(level)=="number" then ownedWrite(core,"SetFrameLevel",level+1) end
    end
    frame.lineStrokes=frame.lineStrokes or {}
    frame.lineWide=frame.lineWide or {}
    frame.lineSoft=frame.lineSoft or {}
    local points=lineVertices[key]
    local completeGlow=glow~=nil
    frame.lineFailure="core"
    for i=1,#points-1 do
        if not lineStroke(core,frame.lineStrokes,i,"OVERLAY",points[i],points[i+1],3) then return false end
        if glow then
            if not lineStroke(glow,frame.lineWide,i,"BACKGROUND",points[i],points[i+1],15)
                or not lineStroke(glow,frame.lineSoft,i,"ARTWORK",points[i],points[i+1],8) then completeGlow=false end
        end
    end
    frame.lineGlowUnavailable=not completeGlow
    if glow and not completeGlow then ownedWrite(glow,"Hide") end
    frame.lineColor=nil;frame.lineTintRetry=nil
    if not paintLines(frame,key) then return false end
    if completeGlow then setGlow(frame,.88,clock()) end
    frame.lineReady=true;frame.lineFailure=nil;frame.lineRetry=nil
    return lineArtReady(frame,key)
end
-- The failed custom layer stays hidden in its own draft. Never coerce a
-- denied texture, reparent a native object, or create replacement art on
-- every refresh. A legal native-line renderer is a separate pooled surface.
local function selectArt(owner,pool,key)
    local f=pool[key]
    if not ownedObject(f) then f=ownFrame(owner);pool[key]=f end
    if not f then return end
    if f.renderer=="native-lines" then if prepareLines(f,key) then return f end;return end
    if prepareArt(f,key) then return f end
    if not lineCapable(owner) or not ownVisualWritable(f) or method(f,"GetParent")~=owner
        or not ownedWrite(f,"Hide") or method(f,"IsShown")~=false then return end
    owner.failedAtlas=owner.failedAtlas or {}
    owner.failedAtlas[key]=f
    local fallback=ownFrame(owner)
    if not fallback then return end
    fallback.renderer="native-lines";pool[key]=fallback
    if prepareLines(fallback,key) then return fallback end
    if ownVisualWritable(fallback) then ownedWrite(fallback,"Hide") end
end
local sampleDrafts=setmetatable({},{__mode="k"})
local function makeArt(owner,key)
    if not ownedObject(owner) then return nil end
    local drafts=sampleDrafts[owner]
    if not drafts then drafts={};sampleDrafts[owner]=drafts end
    local f=selectArt(owner,drafts,key)
    if not f or not ownedWrite(f,"Show") then ownedWrite(f,"Hide");return nil end
    return f
end
local function displayArt(owner,key,scale)
    owner.art=owner.art or {}
    local f=selectArt(owner,owner.art,key)
    if not f then return nil end
    for k,v in pairs(owner.art) do
        local wanted=k==key
        if not ownedWrite(v,"SetShown",wanted) or method(v,"IsShown")~=wanted then return nil end
    end
    if not ownedWrite(f,"SetScale",scale) then return nil end
    return f
end
local function arrowY(size,t)
    return size*.55+(t and size*.095*math.sin(t*6) or 0)
end
function AT.CreateGathererPreview(owner,key)
    if not styles[key] or not owner then return nil end
    local f=makeArt(owner,key)
    if f and ownedWrite(f,"SetScale",.49) then samplePreviews[key]=f;return f end
    ownedWrite(f,"Hide")
    return nil
end
ownVisualWritable=function(region)
    if method(region,"IsForbidden")~=false then return false end
    local got,protected=pcall(function()return region.IsProtected end)
    if not got or not ordinary(protected) or protected~=nil and read(protected,region)~=false then return false end
    local known,access=pcall(function()return region.CanBeAccessedInContext end)
    return known and ordinary(access) and (access==nil or read(access,region)==true)
end
local function previewScaleReady(f,scale)
    if not ownedObject(f) or method(f,"IsShown")~=true then return false end
    local ok,getter=pcall(function()return f.GetScale end)
    if not ok or not ordinary(getter) then return false end
    if getter==nil then return f.previewScaleReceipt==scale end
    if type(getter)~="function" then return false end
    return close(read(getter,f),scale)
end
local function updateLivePreview()
    if not livePreview then return end
    local key=AT.GetGathererStyle()
    local size,offset=AT.GetGathererMarkerSize(),AT.GetGathererMarkerOffset()
    local scale=size/100*.62
    local t=clock()
    local retry=livePreview.layoutRetry
    if retry and retry.key==key and retry.size==size and retry.offset==offset and not retryDue(retry,t) then return end
    local function failed(f)
        -- Keep the same owned draft; do not leave a hidden, unscaled or
        -- misplaced frame as a permanently accepted preview style.
        if ownedObject(f) and ownVisualWritable(f) then ownedWrite(f,"Hide") end
        livePreview.layoutRetry={key=key,size=size,offset=offset,failed=true,at=t}
        livePreview.key,livePreview.markerSize=nil,nil
    end
    local styleChanged=livePreview.key~=key or livePreview.markerSize~=size
    local f=livePreview.art and livePreview.art[key]
    if ownedObject(f) and not ownVisualWritable(f) then failed(f);return end
    if styleChanged or not artReady(f,key) or not previewScaleReady(f,scale) then
        f=displayArt(livePreview,key,scale)
        if not f then failed(livePreview.art and livePreview.art[key]);return end
        f.previewScaleReceipt=scale
        if not previewScaleReady(f,scale) then failed(f);return end
    end
    if not f then return end
    local y=(offset-DEFAULT_OFFSET+(key=="arrow" and arrowY(size,t or 0) or 0))*.62
    -- Representative node, centered below the nameplate by the default offset.
    if anchorIs(f,"CENTER",livePreview,"CENTER",0,-24+y)~=true
        and not anchor(f,"CENTER",livePreview,"CENTER",0,-24+y) then failed(f);return end
    livePreview.layoutRetry=nil
    livePreview.key,livePreview.markerSize=key,size
    pulseGlow(f,t or 0)
end
function AT.CreateGathererLivePreview(owner)
    if not owner then return nil end
    local preview=CreateFrame("Frame",nil,owner)
    preview:SetSize(242,194);preview:EnableMouse(false)
    preview.art={};preview.elapsed=0
    if preview.SetClipsChildren then preview:SetClipsChildren(true) end
    local tex=preview:CreateTexture(nil,"ARTWORK")
    tex:SetTexture("Interface/Icons/INV_Misc_Herb_07")
    tex:SetSize(25,25);tex:SetPoint("CENTER",preview,"CENTER",0,-24)
    livePreview=preview
    updateLivePreview()
    preview:SetScript("OnUpdate",function(_,dt)
        preview.elapsed=(preview.elapsed or 0)+dt
        if preview.elapsed>=.025 then preview.elapsed=0;updateLivePreview() end
    end)
    return preview
end
anchorIs=function(obj,point,relative,relativePoint,x,y)
    local ok,fn=pcall(function()return obj.GetPoint end)
    if not ok or not ordinary(fn) then return false end
    if fn==nil then return nil end -- old ordinary absent native getter
    if type(fn)~="function" then return false end
    local got,a,b,c,dx,dy=pcall(fn,obj,1)
    return got and ordinary(a) and ordinary(b) and ordinary(c) and ordinary(dx) and ordinary(dy)
        and a==point and b==relative and c==relativePoint and type(dx)=="number" and type(dy)=="number"
        and math.abs(dx-x)<.001 and math.abs(dy-y)<.001
end
anchor=function(obj,point,relative,relativePoint,x,y)
    return ownedWrite(obj,"ClearAllPoints")
        and ownedWrite(obj,"SetPoint",point,relative,relativePoint,x,y)
        and anchorIs(obj,point,relative,relativePoint,x,y)~=false
end
local function hide()
    if combatMarker and ownVisualWritable(combatMarker) then
        -- A previously used screen root may outlive combat and many idle
        -- evaluations. Retire the actual owned shown/anchored surface,
        -- not the already-hidden same pooled frame on every rendered tick.
        if method(combatMarker,"IsShown")~=false then pcall(combatMarker.Hide,combatMarker) end
        local count=method(combatMarker,"GetNumPoints")
        local hasPoint=type(count)=="number" and count>0
            or count==nil and type(method(combatMarker,"GetPoint"))=="string"
        if combatMarker.screenX~=nil or combatMarker.screenY~=nil or combatMarker.needsClear or hasPoint then
            local ok=ownedWrite(combatMarker,"ClearAllPoints")
            local remaining=method(combatMarker,"GetNumPoints")
            local point=method(combatMarker,"GetPoint")
            combatMarker.needsClear=not ok or type(remaining)=="number" and remaining>0
                or remaining==nil and type(point)=="string" or nil
        end
        combatMarker.screenX,combatMarker.screenY,combatMarker.zeroReceipt=nil,nil,nil
    end
    if marker and ownVisualWritable(marker)
        and (activeMode=="world" or activeMode=="relative" or method(marker,"IsShown")==true) then
        pcall(marker.Hide,marker)
        if outOfCombat() then pcall(marker.ClearAllPoints,marker) end
    end
    activePlate,activeUnit,activeStyle,activeMode,activeResolution=nil,nil,nil,nil,nil
end
-- Preserve native visibility and never force a hidden/zero-alpha plate.
-- A visible native object may be dim; the addon owns its marker opacity.
local function visibleAlpha(p,contextKnown)
    if not contextKnown and (method(p,"IsForbidden")~=false or not plateAccess(p)) then return false end
    local alpha=method(p,"GetEffectiveAlpha")
    return method(p,"IsVisible")==true and type(alpha)=="number" and alpha>0 and alpha<=1
end
-- A zero-alpha host is not proof of visible native pixels. Admit only
-- the current exposed, in-range ordinary native soft-interact object, not
-- hidden frames, other units, guessed locations or a census candidate.
-- The independent screen graphic never alters native opacity/visibility.
function markerRender.zeroRoot(p)
    return p and method(p,"IsForbidden")==false and plateAccess(p,true)
        and method(p,"IsProtected")==false and method(p,"IsAnchoringSecret")==false
        and method(p,"IsAnchoringRestricted")==false and method(p,"IsShown")==true
        and method(p,"IsVisible")==true and method(p,"GetEffectiveAlpha")==0
end
function markerRender.zeroFocus(unit,expected)
    if unit~=SOFT or read(InCombatLockdown)~=false
        or read(UnitIsGameObject,unit)~=true or read(UnitIsInInteractRange,unit)~=true then return end
    local api=C_NamePlate
    local get=skillField(api,"GetNamePlateForUnit")
    if type(get)~="function" then return end
    local p=read(get,unit,false)
    if not p or expected and p~=expected or not markerRender.zeroRoot(p) then return end
    local token,fallback=nativeToken(p,true)
    local guid=read(UnitGUID,unit)
    if fallback or type(token)~="string" or not token:match("^nameplate%d+$")
        or not objectID(guid) or read(get,token,false)~=p or read(UnitIsGameObject,token)~=true
        or read(UnitGUID,token)~=guid or read(UnitIsUnit,token,unit)~=true then return end
    if not ordinary(C_NamePlate) or not rawequal(C_NamePlate,api)
        or not rawequal(skillField(api,"GetNamePlateForUnit"),get)
        or read(get,unit,false)~=p or read(UnitGUID,unit)~=guid
        or read(UnitIsInInteractRange,unit)~=true or not markerRender.zeroRoot(p) then return end
    return p,guid,api,get,token
end
-- Geometry follows the existing screen-frame cadence, but the expensive
-- full token/GUID roundtrip is only at the existing .12s evaluation. A
-- retained receipt still needs an exact current direct native owner.
function markerRender.zeroCurrent(receipt)
    local p=receipt.plate
    if read(InCombatLockdown)~=false or not markerRender.zeroRoot(p)
        or not ordinary(C_NamePlate) or not rawequal(C_NamePlate,receipt.api)
        or not rawequal(skillField(receipt.api,"GetNamePlateForUnit"),receipt.get)
        or read(receipt.get,SOFT,false)~=p or read(UnitGUID,SOFT)~=receipt.guid
        or read(UnitIsGameObject,SOFT)~=true or read(UnitIsInInteractRange,SOFT)~=true then return false end
    if not markerRender.zeroRoot(p) then return false end
    local token,fallback=nativeToken(p,true)
    return not fallback and token==receipt.token and markerRender.zeroRoot(p)
        and ordinary(C_NamePlate) and rawequal(C_NamePlate,receipt.api)
        and rawequal(skillField(receipt.api,"GetNamePlateForUnit"),receipt.get)
end
function markerRender.currentPlate(unit,p,zero)
    if zero then return unit==SOFT and zero.plate==p and markerRender.zeroCurrent(zero) end
    return plateFor(unit)==p
end
local function screenPoint(p,zero)
    -- Render an addon-owned, noninteractive overlay in combat. Read only
    -- ordinary screen coordinates of the positively visible native plate;
    -- do not anchor to/reparent or move any protected native frame.
    if zero then
        if zero.plate~=p or not markerRender.zeroRoot(p) then return nil end
    elseif not visibleAlpha(p) then return nil end
    local known,secretGetter=pcall(function()return p.IsAnchoringSecret end)
    if not known or not ordinary(secretGetter)
        or secretGetter~=nil and (type(secretGetter)~="function" or read(secretGetter,p)~=false) then return nil end
    local lookup,getter=pcall(function()return p.GetCenter end)
    if not lookup or not ordinary(getter) or type(getter)~="function" then return nil end
    local ok,x,y=pcall(getter,p)
    if not ok or not ordinary(x) or not ordinary(y) or type(x)~="number" or type(y)~="number" then return nil end
    local ps,us=method(p,"GetEffectiveScale"),method(UIParent,"GetEffectiveScale")
    local w,h=method(UIParent,"GetWidth"),method(UIParent,"GetHeight")
    if type(ps)~="number" or type(us)~="number" or ps<=0 or us<=0 or type(w)~="number" or type(h)~="number" then return nil end
    x,y=x*ps/us,y*ps/us
    if x~=x or y~=y or x<0 or y<0 or x>w or y>h then return nil end
    if zero and not markerRender.zeroCurrent(zero) then return nil end
    return x,y
end
-- A current native object can expose a legal relative anchor before
-- GetCenter has a layout result. Only explicit ordinary nonprotected,
-- nonsecret and unrestricted anchor APIs admit that independent path.
-- No native frame is reparented or mutated by our relative renderer.
function markerRender.nativeAnchorMode(p)
    if not visibleAlpha(p) then return "none","native-not-visible" end
    local missing,screenOnly=false,false
    for _,k in ipairs(markerRender.anchorKeys) do
        local ok,fn=pcall(function()return p[k]end)
        if not ok or not ordinary(fn) or fn~=nil and type(fn)~="function" then
            if k=="IsAnchoringSecret" then return "none","native-anchor-unavailable" end
            screenOnly=true
        elseif fn==nil then missing=true
        else
            local got,value=pcall(fn,p)
            if not got or not ordinary(value) or value~=false then
                if k=="IsAnchoringSecret" then return "none","native-anchor-secret" end
                screenOnly=true
            end
        end
    end
    if screenOnly then return "screen","native-anchor-restricted" end
    if missing then return "world","legacy-anchor-api" end
    local ok,fn=pcall(function()return p.GetCenter end)
    if not ok or not ordinary(fn) or type(fn)~="function" then return "screen","native-center-unavailable" end
    local got,x,y=pcall(fn,p)
    if not got or not ordinary(x) or not ordinary(y) then return "screen","native-center-restricted" end
    if x==nil and y==nil then return "relative","native-layout-pending" end
    if type(x)=="number" and type(y)=="number" and x==x and y==y and math.abs(x)<math.huge and math.abs(y)<math.huge then
        return "relative","native-center-ordinary"
    end
    return "screen","native-center-unavailable"
end
function markerRender.nativeRelativePermit(p)
    if not visibleAlpha(p) then return false end
    return method(p,"IsProtected")==false and method(p,"IsAnchoringRestricted")==false
        and method(p,"IsAnchoringSecret")==false
end
function markerRender.relativeRootWritable(m)
    return ownVisualWritable(m) and method(m,"GetParent")==UIParent
        and method(m,"IsProtected")==false and method(m,"IsAnchoringRestricted")==false
        and method(m,"IsAnchoringSecret")==false
end
function markerRender.relativePosition(m,p,key,size,offset,t)
    if not markerRender.relativeRootWritable(m) then return false,"relative-root-unavailable" end
    if not markerRender.nativeRelativePermit(p) then return false,"native-anchor-restricted" end
    local y=offset+(key=="arrow" and arrowY(size,t) or 0)
    if anchorIs(m,"CENTER",p,"CENTER",0,y)~=true then
        if not anchor(m,"CENTER",p,"CENTER",0,y) then return false,"relative-anchor-refused" end
    end
    if not markerRender.relativeRootWritable(m) or anchorIs(m,"CENTER",p,"CENTER",0,y)~=true then return false,"relative-anchor-unproved" end
    -- Native own layout must actually resolve; never claim a rendered
    -- marker from a merely accepted but unresolved attachment receipt.
    local ok,fn=pcall(function()return m.GetCenter end)
    if not ok or not ordinary(fn) or type(fn)~="function" then return false,"relative-layout-unavailable" end
    local got,x,y=pcall(fn,m)
    if not got or not ordinary(x) or not ordinary(y) then return false,"relative-layout-restricted" end
    if type(x)~="number" or type(y)~="number" or x~=x or y~=y or math.abs(x)>=math.huge or math.abs(y)>=math.huge then
        return false,"relative-layout-pending"
    end
    local ms,us=method(m,"GetEffectiveScale"),method(UIParent,"GetEffectiveScale")
    local w,h=method(UIParent,"GetWidth"),method(UIParent,"GetHeight")
    if type(ms)~="number" or type(us)~="number" or ms<=0 or us<=0 or ms>=math.huge or us>=math.huge
        or type(w)~="number" or type(h)~="number" or w<=0 or h<=0 then return false,"relative-layout-unavailable" end
    x,y=x*ms/us,y*ms/us
    -- A user-selected offset may partially clip the marker, but do not
    -- report a completely offscreen layout as a visible marker.
    if x~=x or y~=y or x< -size or y< -size or x>w+size or y>h+size then return false,"relative-layout-offscreen" end
    return true
end
local function newMarker()
    -- Allocate only; retain a valid hidden draft before the first layout
    -- write so an ordinary refusal cannot leak a new root every retry.
    local m=ownFrame(UIParent)
    if not m or not ownVisualWritable(m) or method(m,"GetParent")~=UIParent then return end
    m.art={}
    return m
end
local function prepareMarker(m,screen)
    if not ownedObject(m) or not ownVisualWritable(m) then return false end
    if m.rootReady then return true end
    if not ownedWrite(m,"Hide") or not ownedWrite(m,"SetSize",100,100)
        or not ownedWrite(m,"EnableMouse",false) then ownedWrite(m,"Hide");return false end
    if screen and m.SetFrameStrata and not ownedWrite(m,"SetFrameStrata","MEDIUM") then return false end
    m.rootReady=true
    return true
end
local function combatPosition(m,p,key,size,offset,t,zero)
    if method(m,"GetParent")~=UIParent then return false end
    local x,y=screenPoint(p,zero)
    if not x then return false end
    y=y+offset+(key=="arrow" and arrowY(size,t) or 0)
    -- The screen-root marker does not need reanchoring while an ordinary
    -- native node is stationary. Keep the accepted anchor only for the
    -- exact same coordinates, with native GetPoint verification when exposed.
    if m.screenX==x and m.screenY==y
        and anchorIs(m,"CENTER",UIParent,"BOTTOMLEFT",x,y)~=false then return true end
    if not anchor(m,"CENTER",UIParent,"BOTTOMLEFT",x,y) then
        m.screenX,m.screenY=nil,nil;return false
    end
    if zero and not markerRender.zeroCurrent(zero) then m.screenX,m.screenY=nil,nil;return false end
    m.screenX,m.screenY=x,y
    return true
end
-- A correct atlas and visible frame can still draw nothing when an owned
-- layer keeps an ordinary stale nonzero anchor, zero opacity or wrong
-- scale. Distinguish a positive mismatch from an unreadable receipt.
-- Only our known marker/art regions are repaired. Deep checks reuse the
-- existing evaluation at a slower cadence and never scan native plates.
local function knownVisualAnchor(region,count,relative,x,y)
    if type(count)~="number" or count<0 or count%1~=0 then return nil end
    if count~=1 then return false end
    local ok,fn=pcall(function()return region.GetPoint end)
    if not ok or not ordinary(fn) or type(fn)~="function" then return nil end
    local got,p,r,rp,dx,dy=pcall(fn,region,1)
    if not got or not ordinary(p) or not ordinary(r) or not ordinary(rp)
        or not ordinary(dx) or not ordinary(dy) or type(p)~="string" or type(rp)~="string"
        or type(dx)~="number" or type(dy)~="number" or dx~=dx or dy~=dy then return nil end
    return p=="CENTER" and r==relative and rp=="CENTER" and math.abs(dx-x)<.001 and math.abs(dy-y)<.001
end

local function ordinaryVisualValue(region,key)
    local v=method(region,key)
    if type(v)=="number" and v==v and v>=0 and v<math.huge then return v end
end
local function repairVisual(parent,slot,region,relative,x,y,deep,opacity,scale,visibility,t)
    if not ownedObject(region) then return false end
    local row=parent.layerRetry and parent.layerRetry[slot]
    if row and (row.region~=region or row.relative~=relative or row.x~=x or row.y~=y
        or row.opacity~=opacity or row.scaleWanted~=scale) then parent.layerRetry[slot]=nil;row=nil end
    if row and row.denied then
        if not ownVisualWritable(region) then return false end
        row.denied=nil;deep=row.deep or deep
    end
    if row and row.deep and not deep then
        if not retryDue(row,t) then return false end
        deep=true -- still-pending positive fault earns a bounded recheck
    end
    local hidden=visibility and method(region,"IsShown")==false
    local count=method(region,"GetNumPoints")
    local anchorState=deep and knownVisualAnchor(region,count,relative,x,y)
    local detached=count==0 or deep and anchorState==false
    local alpha=deep and opacity and ordinaryVisualValue(region,"GetAlpha")
    local oldScale=deep and scale and ordinaryVisualValue(region,"GetScale")
    local faded=deep and opacity and type(alpha)=="number" and alpha<=1 and not close(alpha,opacity)
    local scaled=deep and scale and type(oldScale)=="number" and not close(oldScale,scale)
    -- A formerly proved fault is not positively repaired when the next
    -- getter becomes opaque. Do not write that unreadable property again.
    if row and row.deep and (row.anchor and anchorState==nil or row.alpha and type(alpha)~="number"
        or row.scale and type(oldScale)~="number") then return false end
    if not hidden and not detached and not faded and not scaled then
        if row then parent.layerRetry[slot]=nil end
        return true
    end
    if row and not retryDue(row,t) then return false end
    parent.layerRetry=parent.layerRetry or {}
    row=row or {region=region,relative=relative,x=x,y=y,opacity=opacity,scaleWanted=scale}
    if not ownVisualWritable(region) then
        -- Denied access did not attempt a write. Preserve only a known
        -- deep fault and recover on the next legal existing evaluation,
        -- not after a fictitious failed-setter cooldown.
        if deep and (detached or faded or scaled) then
            row.failed,row.at,row.deep,row.denied=true,nil,true,true
            row.anchor,row.alpha,row.scale=detached or nil,faded or nil,scaled or nil
            parent.layerRetry[slot]=row
        end
        return false
    end
    local ok=(not detached or anchor(region,"CENTER",relative,"CENTER",x,y)
            and (not deep or count==0 or knownVisualAnchor(region,method(region,"GetNumPoints"),relative,x,y)==true))
        and (not hidden or ownedWrite(region,"Show") and method(region,"IsShown")==true)
        and (not faded or ownedWrite(region,"SetAlpha",opacity) and alphaReceipt(region,opacity)==true)
        and (not scaled or ownedWrite(region,"SetScale",scale) and close(method(region,"GetScale"),scale))
    if ok then parent.layerRetry[slot]=nil
    else
        row.failed,row.at,row.deep=true,t,deep==true or nil
        row.anchor,row.alpha,row.scale=detached or nil,faded or nil,scaled or nil
        parent.layerRetry[slot]=row
    end
    return ok
end
local function repairLayer(parent,slot,deep,t)
    return repairVisual(parent,slot,parent[slot],parent,0,0,deep,slot~="glow" and 1 or nil,nil,true,t)
end
local function show(unit,p,blocked,forceScreen,modernFallback,zeroReceipt)
    local zeroFocus=zeroReceipt and true or nil
    local key=AT.GetGathererStyle()
    local size,offset=AT.GetGathererMarkerSize(),AT.GetGathererMarkerOffset()
    local combat=read(InCombatLockdown)
    if type(combat)~="boolean" then markerRender.renderStage("none","combat-state-unavailable");hide();return end
    local mode= combat and "combat" or (forceScreen==true or activeMode=="screen" and activePlate==p) and "screen"
    local modern=modernFallback==true or mode=="screen" and combatMarker and combatMarker.modernRender==true
    if not mode then
        local permitted,reason=markerRender.nativeAnchorMode(p)
        mode=permitted
        modern=mode~="world"
        if mode=="none" then markerRender.renderStage("none",reason);hide();return end
        -- A restricted native frame is never reparented or relatively
        -- anchored. Only the original positive ordinary screen point is usable.
        if mode=="screen" then markerRender.relative=reason end
    end
    if mode=="combat" then
        local ok,member=pcall(function()return p.IsAnchoringSecret end)
        modern=ok and ordinary(member) and type(member)=="function" or false
    end
    local guid
    if modern then
        local identity,readable=identityValue(UnitGUID,unit)
        if not readable or identity~=nil and identity~="" and not objectID(identity)
            or read(UnitIsGameObject,unit)~=true or not markerRender.currentPlate(unit,p,zeroReceipt) then
            markerRender.renderStage("none","native-identity-unproved");hide();return
        end
        guid=identity
        if mode=="relative" and not objectID(guid) then
            -- The existing native direct object and its ordinary screen
            -- coordinates may still be usable; no new relative association
            -- without the exact ordinary object identity.
            markerRender.relative="relative-identity-unproved";mode="screen"
        end
    end
    local screen=mode=="combat" or mode=="screen"
    local relative=mode=="relative"
    local retry=markerRender.retry[mode]
    local t=clock()
    if modern and retry and retry.plate==p and retry.unit==unit and retry.key==key
        and retry.size==size and retry.offset==offset and retry.guid==guid and retry.zeroFocus==zeroFocus
        and t and t>=retry.at and t-retry.at<retry.delay then
        markerRender.renderStage(mode,retry.reason)
        if not screen then
            if not marker or method(marker,"IsVisible")==false then
                if screenPoint(p) then show(unit,p,blocked,true,true)
                else markerRender.screen="screen-coordinate-unavailable" end
            else markerRender.screen="previous-marker-visibility-unproved" end
        end
        return
    end
    markerRender.renderStage(mode,"root-pending")
    if screen and (not zeroReceipt or not combatMarker or activePlate~=p or combatMarker.zeroReceipt~=zeroReceipt)
        and not screenPoint(p,zeroReceipt) then markerRender.renderStage(mode,"screen-coordinate-unavailable");hide();return end
    local function failed(reason,m)
        markerRender.renderStage(mode,reason)
        if modern and t then
            local n=retry and retry.plate==p and retry.unit==unit and retry.key==key
                and retry.size==size and retry.offset==offset and retry.guid==guid and retry.zeroFocus==zeroFocus and retry.reason==reason and retry.tries or 0
            n=math.min(n+1,4)
            markerRender.retry[mode]={plate=p,unit=unit,key=key,size=size,offset=offset,guid=guid,zeroFocus=zeroFocus,reason=reason,tries=n,at=t,delay=math.min(.4*2^(n-1),2)}
        end
        if m and ownVisualWritable(m) then ownedWrite(m,"Hide") end
        hide()
        if not screen then
            if reason=="native-identity-changed" then markerRender.screen="identity-unproved";return end
            if not m or method(m,"IsVisible")==false then
                if screenPoint(p) then show(unit,p,blocked,true,modern)
                else markerRender.screen="screen-coordinate-unavailable" end
            else markerRender.screen="previous-marker-visibility-unproved" end
        end
    end
    local function visualFailed(reason,m)
        if mode=="world" and not modern then markerRender.renderStage(mode,reason);hide()
        else failed(reason,m) end
    end
    if screen then
        if not combatMarker then
            local ok,f=pcall(newMarker)
            if not ok or not f then failed("root-create-unavailable");return end
            combatMarker=f
        end
    elseif not marker then
        local ok,f=pcall(newMarker)
        if not ok or not f then failed("root-create-unavailable");return end
        marker=f
    end
    if activeMode~=mode then hide() end
    local m=screen and combatMarker or marker
    if not prepareMarker(m,screen or relative) then failed("root-prepare-unavailable",m);return end
    if relative and method(m,"GetParent")~=UIParent then
        -- Only a still ordinary writable old own draft can be moved back.
        local parent=method(m,"GetParent")
        if not parent or parent~=m.nativeWorldParent or not ownVisualWritable(m) or not ownedWrite(m,"SetParent",UIParent)
            or method(m,"GetParent")~=UIParent then failed("root-parent-unavailable",m);return end
    end
    if relative and not markerRender.relativeRootWritable(m) then failed("relative-root-unavailable",m);return end
    local changed=activePlate~=p or activeUnit~=unit or activeStyle~=key or activeMode~=mode
        or m.markerSize~=size or m.markerOffset~=offset or m.zeroFocus~=zeroFocus or zeroReceipt and m.zeroReceipt~=zeroReceipt or modern and m.renderGUID~=guid
    if changed then
        local reason="root-layout-refused"
        local ok=pcall(function()
            if not ownedWrite(m,"Hide") or not ownedWrite(m,"ClearAllPoints")
                or not ownedWrite(m,"SetSize",size,size) then error("Marker layout refused") end
            m.screenX,m.screenY=nil,nil
            if not screen and not relative then
                reason="world-attachment-refused"
                if not ownedWrite(m,"SetParent",p) or method(m,"GetParent")~=p
                    or not anchor(m,"CENTER",p,"CENTER",0,offset+(key=="arrow" and arrowY(size) or 0)) then
                    error("Marker attachment refused")
                end
                m.nativeWorldParent=p
                local level=method(p,"GetFrameLevel")
                if type(level)=="number" and not ownedWrite(m,"SetFrameLevel",level+1) then error("Marker level refused") end
            end
            -- Current explicit relative/screen modes build the complete
            -- drawable art while still independently owned under UIParent.
            reason="art-create-unavailable"
            local f=displayArt(m,key,size/100);if not f then error("Marker art unavailable") end
            reason="art-anchor-refused"
            if not anchor(f,"CENTER",m,"CENTER",0,0) then error("Marker art attachment refused") end
            if modern then
                -- The native frame may have recycled during art creation.
                -- Recheck the same ordinary actual object before attachment.
                local current,readable=identityValue(UnitGUID,unit)
                if not readable or current~=guid or read(UnitIsGameObject,unit)~=true or not markerRender.currentPlate(unit,p,zeroReceipt) then
                    reason="native-identity-changed";error("Marker identity changed")
                end
                m.renderGUID=guid
            end
            if relative then
                if method(m,"IsIgnoringParentAlpha")==true and not ownedWrite(m,"SetIgnoreParentAlpha",false) then
                    reason="relative-alpha-refused";error("Relative marker alpha refused")
                end
                m.ownOpaque=false
                local yes,why=markerRender.relativePosition(m,p,key,size,offset)
                if not yes then reason=why;error("Relative marker attachment refused") end
            end
            m.markerSize,m.markerOffset,m.zeroFocus,m.zeroReceipt=size,offset,zeroFocus,zeroReceipt
        end)
        if not ok then failed(reason,m);return end
        activePlate,activeUnit,activeStyle,activeMode=p,unit,key,mode
    elseif not artReady(m.art[key],key) or method(m.art[key],"IsShown")~=true then
        local ok,f=pcall(displayArt,m,key,size/100)
        if not ok or not f or not anchor(f,"CENTER",m,"CENTER",0,0) then failed("art-repair-unavailable",m);return end
    end
    local art=m.art[key]
    local t=clock()
    local deep=changed or not m.visualAuditDone or t and (not m.visualAuditAt or t<m.visualAuditAt or t-m.visualAuditAt>=.5) or false
    if deep then m.visualAuditDone=true;m.visualAuditAt=t end
    if not repairVisual(m,"artFrame",art,m,0,0,deep,1,size/100,false,t) then visualFailed("art-layout-unavailable",m);return end
    if not screen and not relative and key~="arrow" and not repairVisual(m,"root",m,p,0,offset,deep,nil,nil,false,t) then visualFailed("world-layout-unavailable",m);return end
    if art.renderer=="native-lines" then
        if not repairVisual(art,"lineCore",art.lineCore,art,0,0,deep,1,nil,true,t) then visualFailed("native-line-core-unavailable",m);return end
        art.glowUnavailable=art.lineGlowUnavailable or not repairVisual(art,"lineGlow",art.lineGlow,art,0,0,deep,nil,nil,true,t)
    else
        if not repairLayer(art,"core",deep,t) then visualFailed("atlas-core-unavailable",m);return end
        art.glowUnavailable=not repairLayer(art,"glow",deep,t)
        repairLayer(art,"highlight",deep,t)
    end
    if screen then
        local t=read(GetTime)
        if not combatPosition(m,p,key,size,offset,type(t)=="number" and t or nil,zeroReceipt) then visualFailed("screen-anchor-unavailable",m);return end
    elseif relative then
        local yes,why=markerRender.relativePosition(m,p,key,size,offset,t)
        if not yes then failed(why,m);return end
    else
        local opaque=visibleAlpha(p)
        if m.SetIgnoreParentAlpha then
            if method(m,"IsIgnoringParentAlpha")~=opaque
                and not ownedWrite(m,"SetIgnoreParentAlpha",opaque) then failed("marker-alpha-refused",m);return end
        else opaque=false end
        m.ownOpaque=opaque
    end
    if zeroReceipt and not markerRender.zeroCurrent(zeroReceipt) then failed("native-identity-changed",m);return end
    local inRange=read(UnitIsInInteractRange,unit)
    local opacity=blocked and .70 or inRange==false and .95 or 1
    if alphaReceipt(m,opacity)~=true and not ownedWrite(m,"SetAlpha",opacity)
        or method(m,"IsShown")~=true and not ownedWrite(m,"Show") or method(m,"IsShown")~=true
        or method(m,"IsVisible")~=true or method(m.art[key],"IsVisible")~=true then failed("marker-visibility-unavailable",m);return end
    if zeroReceipt and not markerRender.zeroCurrent(zeroReceipt) then failed("native-identity-changed",m);return end
    markerRender.retry[mode]=nil
    if screen then m.modernRender=modern==true end
    markerRender.renderStage(mode,"visible")
end
local function evaluate()
    markerStage="inactive"
    markerRender.lane,markerRender.stage="none","not-attempted"
    markerRender.world,markerRender.relative,markerRender.screen="not-attempted","not-attempted","not-attempted"
    if not enabled() or not inWorld or sessionPaused or lueurLoaded() or hasInputStyle(1) then hide();return end
    local combat=read(InCombatLockdown)
    if type(combat)~="boolean" or not started and not combat then hide();return end
    if not hasGatheringInterest() then
        markerStage="no-enabled-category"
        -- No possible marker category. Keep the opt-in native settings
        -- lease unchanged, but do not probe cursors or walk visible NPCs
        -- until the player learns a profession or enables another category.
        if interestActive then
            invalidateCensus()
            -- Keep exact event-token receipts for a later soft alias when
            -- the nameplate enumeration API is temporarily unavailable.
            -- Skipped ADD events invalidate only the uniqueness fallback.
            interestActive=false
            pendingUnits,pendingCount,pendingElapsed={},0,0
        end
        if activePlate then hide() end
        return
    end
    if not interestActive then interestActive=true;seedVisibleObjects() end
    reconcilePending(false)
    local u,p,k,blocked,resolution,zeroReceipt=resolve()
    if not u or not k then markerStage="no-eligible-native-object";if next(markerRender.retry) then markerRender.retry={} end;hide();return end
    markerStage="eligible-object-render-pending"
    local zero=resolution=="zero-focus"
    show(u,p,blocked,zero,zero,zeroReceipt)
    if activePlate then activeResolution=resolution;markerStage="marker-visible" end
end
local function tick(_,dt)
    local beforeCensus,advanced=censusGeneration,false
    elapsed=elapsed+dt;cvarElapsed=cvarElapsed+dt;professionElapsed=professionElapsed+dt;reseedElapsed=reseedElapsed+dt
    pendingElapsed=pendingElapsed+dt
    if professionElapsed>=.5 then professionDirty=true end
    if not enabled() or not inWorld or lueurLoaded() or hasInputStyle(1) then
        if censusWork then invalidateCensus() end
        hide(); if not enabled() then syncUpdate(false,false) end
        return
    end
    if cvarElapsed>=.50 then
        cvarElapsed=0
        retryReadiness()
        if sessionPaused then
            if not nativeAvailable() then hide();return end
            sessionPaused=false
        end
        if not started then
            if outOfCombat() and apply() then seedVisibleObjects() end
        else recoverNative() end
        if cvars.objectOpted() or cvars.objectAttempted then cvars.objectFeed() end
    end
    if sessionPaused then if censusWork then invalidateCensus() end;hide();return end
    if censusWork and censusGeneration==beforeCensus then
        advanced=true
        if not hasGatheringInterest() then invalidateCensus();hide()
        elseif advanceCensus(64) then evaluate() end
    end
    if elapsed>=.12 then elapsed=0;evaluate() end
    -- No radar, no protected minimap or hidden node coordinates. Recover a
    -- missing marker from the currently exposed native nameplate list only,
    -- at most once per second while no valid marker is active, or when
    -- the marker depends on there being exactly one visible native object.
    -- A late second plate may invalidate uniqueness without an add event.
    if reseedElapsed>=1 and not censusWork and not advanced and censusGeneration==beforeCensus then
        reseedElapsed=0
        if hasGatheringInterest() and (not activePlate or activeResolution=="unique") then
            local soft,readable=identityValue(UnitIsGameObject,SOFT)
            if readable and (type(soft)=="boolean" or soft==nil and read(UnitExists,SOFT)==false) then seedVisibleObjects();evaluate() end
        elseif visibleCount>200 then
            -- Direct focus can legitimately suspend full visible scans.
            -- Only an unusually large retained object receipt map needs
            -- a bounded stale sweep on this existing one-second wake.
            trimStale(64)
        end
    end
    local screen=activeMode=="combat" or activeMode=="screen"
    local m=screen and combatMarker or marker
    if activePlate and m then
        local currentCombat=read(InCombatLockdown)
        if type(currentCombat)~="boolean" or currentCombat~=(activeMode=="combat") then hide();return end
        if screen then
            local t=read(GetTime)
            if not combatPosition(m,activePlate,activeStyle,AT.GetGathererMarkerSize(),AT.GetGathererMarkerOffset(),type(t)=="number" and t or nil,m.zeroReceipt) then hide();return end
        elseif activeMode=="relative" then
            if not markerRender.relativeRootWritable(m) or not markerRender.nativeRelativePermit(activePlate) then
                markerRender.renderStage("relative","native-visibility-retired");hide();return
            end
            if activeStyle=="arrow" then
                local now=clock()
                local yes,why=markerRender.relativePosition(m,activePlate,activeStyle,AT.GetGathererMarkerSize(),AT.GetGathererMarkerOffset(),now)
                if not yes then markerRender.renderStage("relative",why);hide();return end
            end
        elseif method(m,"GetParent")~=activePlate then hide();return
        elseif method(activePlate,"IsForbidden")~=false or not plateAccess(activePlate) then hide();return
        elseif m.ownOpaque and not visibleAlpha(activePlate,true) then hide();return
        elseif activeStyle=="arrow" then
            local t=read(GetTime)
            if type(t)=="number" then
                local y=AT.GetGathererMarkerOffset()+arrowY(AT.GetGathererMarkerSize(),t)
                if method(m,"GetParent")~=activePlate or anchorIs(m,"CENTER",activePlate,"CENTER",0,y)~=true
                    and not anchor(m,"CENTER",activePlate,"CENTER",0,y) then hide();return end
            end
        end
        -- Every shape gets a soft glow pulse using one texture-alpha write.
        -- Core opacity remains constant and ring/triangle positions remain fixed.
        -- Optional cosmetic failures must never hide verified core geometry.
        pcall(pulseGlow,m.art[activeStyle],read(GetTime))
    end
end
-- Native script receipts on our own watcher. A silently refused
-- registration must not strand the only periodic marker/recovery path.
-- Retry only on existing lifecycle/focus events or a bounded one-shot
-- settlement sequence; steady-state operation performs no new polling.
local updateState={tries=0}
local function updateReceipt(wanted)
    local ok,fn=pcall(function()return watch.GetScript end)
    if not ok or not ordinary(fn) or fn~=nil and type(fn)~="function" then return false end
    if fn==nil then return updateState.legacy==wanted end
    local called,actual=pcall(fn,watch,"OnUpdate")
    return called and ordinary(actual) and (wanted and actual==tick or not wanted and actual==nil)
end
local function clearUpdateRetry()
    updateState.token=nil;updateState.tries=0;updateState.at=nil
end
syncUpdate=function(wanted,force)
    if not watch then return false end
    if updateState.wanted~=wanted then
        clearUpdateRetry();updateState.wanted=wanted;updateState.legacy=nil
    elseif force then clearUpdateRetry() end
    if updateReceipt(wanted) then clearUpdateRetry();return true end
    local t=read(GetTime)
    if not force and type(t)=="number" and updateState.at and t>=updateState.at and t-updateState.at<.5 then return false end
    updateState.at=type(t)=="number" and t or nil
    local known,fn=pcall(function()return watch.SetScript end)
    local ok,accepted
    if known and ordinary(fn) and type(fn)=="function" then ok,accepted=pcall(fn,watch,"OnUpdate",wanted and tick or nil) end
    if ok and ordinary(accepted) and accepted~=false then
        updateState.legacy=wanted
        if updateReceipt(wanted) then clearUpdateRetry();return true end
    end
    if wanted and not updateState.token and updateState.tries<4 and C_Timer and type(C_Timer.After)=="function" then
        updateState.tries=updateState.tries+1
        local token={};updateState.token=token
        local armed,premature
        local scheduled,result=pcall(C_Timer.After,.6*updateState.tries,function()
            if not armed then premature=true;return end
            if updateState.token~=token then return end
            updateState.token=nil
            if enabled() and inWorld and not lueurLoaded() then syncUpdate(true,false) end
        end)
        armed=scheduled and ordinary(result) and result~=false and not premature
        if not armed then updateState.token=nil end
    end
    return false
end
function AT.SetGathererStyle(key)
    if not AT.db or not ordinary(key) or not styles[key] then return false end
    AT.db.gathererStyle=key;hide();evaluate();updateLivePreview();return true
end
function AT.SetGathererColor(key,r,g,b)
    if not AT.db or not ordinary(key) or not styles[key] then return false end
    for _,v in ipairs({r,g,b})do if not ordinary(v) or type(v)~="number" or v~=v or v<0 or v>1 then return false end end
    if type(r)~="number" or type(g)~="number" or type(b)~="number" then return false end
    AT.db.gathererColors=type(AT.db.gathererColors)=="table" and AT.db.gathererColors or {}
    AT.db.gathererColors[key]={r,g,b}
    if samplePreviews[key] then paint(samplePreviews[key],key) end
    for _,m in pairs({world=marker,combat=combatMarker,preview=livePreview})do
        if m.art and m.art[key] then paint(m.art[key],key) end
    end
    updateLivePreview()
    return true
end
function AT.RefreshGathererAppearance()
    updateLivePreview();if watch then evaluate() end
end
function AT.GetGathererObjectFeed()return cvars.objectOpted()==true end
function AT.SetGathererObjectFeed(value)
    if not AT.db or type(value)~="boolean" then return end
    if (cvars.objectOpted()==true)==value then return end
    AT.db.gathererObjectFeed=value
    AT.db.gathererObjectFeedSawNative=nil
    cvars.objectAttempted=false;cvars.objectRestoreAttempted=false
    if value then
        local choices=AT.db.gathererNativePreferences
        if type(choices)=="table" then choices[cvars.objectFeedSpec[1]]=nil end
        cvarNotes[cvars.objectFeedSpec[1]]=nil
    else
        cvars.objectAttempted=true -- permit pending ordinary restore on existing wake
    end
    AT.RefreshGatherer()
end
function AT.RefreshGatherer(reset)
    if not watch or not AT.db then return end
    -- Existing explicit refresh/native lifecycle can retry rollback once.
    cvars.objectRestoreAttempted=false
    if not enabled() then cvars.objectAttempted=false end
    professionDirty=true
    if reset then
        markerRender.retry={}
        invalidateCensus()
        sessionPaused=false;pausedNotice=false;initialRetry=false;restorePendingNotice=false;pendingRestore=false
        recoveryCount,recoveryAt,recoveryWindow,reseedElapsed=0,0,0,0
        retryDormant,retryHadUnready,retryBaseline=false,false,nil
        cursorIDAttempts,cursorIDRetryAt=0,0
        probeRetryAt=nil
    end
    hide()
    if not enabled() then
        initialRetry=false;retryDormant,retryHadUnready,retryBaseline=false,false,nil
        pendingUnits,pendingCount,pendingElapsed={},0,0
        interestActive=false;invalidateCensus()
        syncUpdate(false,reset==true);restore();return
    end
    if lueurLoaded() then
        syncUpdate(false,reset==true)
        if reset then notify("Gatherer is paused while Lueur is loaded. Disable Lueur in AddOns and restart WoW to prevent duplicate markers.") end
        return
    end
    syncUpdate(true,reset==true)
    if sessionPaused and nativeAvailable() then sessionPaused=false end
    local rearmed=retryReadiness()
    if not sessionPaused then
        local wasStarted=started;apply();if started and (not wasStarted or reset) then seedVisibleObjects() end
        if cvars.objectOpted() or cvars.objectAttempted then cvars.objectFeed() end
        evaluate()
        if rearmed and initialRetry and not activePlate then recoverNative();evaluate() end
    end
end
local function ownArtDiagnostic(owner,key)
    if not ownedObject(owner) then return "not-created" end
    local f=owner.art and owner.art[key]
    if not ownedObject(f) then return "not-created" end
    local function state(v) if not ordinary(v)then return "unreadable" elseif v==true then return "yes" elseif v==false then return "no" else return "unknown" end end
    local old=owner.failedAtlas and owner.failedAtlas[key]
    local stage=ownedObject(old) and old.atlasFailure or f.atlasFailure or f.lineFailure or "ready"
    return (f.renderer or "unready").."/"..stage.." shown="..state(method(f,"IsShown")).." visible="..state(method(f,"IsVisible"))
end
local function gathererDiagnostic()
    local key=AT.GetGathererStyle()
    -- Public addon-loaded state only; never inspect another addon's
    -- private configuration or try to override the existing interop gate.
    local stage=markerStage
    if not enabled() then stage="disabled"
    elseif lueurLoaded() then stage="paused-Lueur-loaded"
    elseif not inWorld then stage="outside-world"
    elseif hasInputStyle(1) then stage="paused-gamepad"
    elseif sessionPaused then stage="waiting-native-provider"
    elseif not started then stage="waiting-Interact-settings"
    elseif not activePlate and stage=="marker-visible" then stage="marker-retired" end
    local lane=activeMode or markerRender.lane
    local attempted
    if lane=="combat" or lane=="screen" then attempted=combatMarker
    elseif lane=="relative" or lane=="world" then attempted=marker end
    local states={}
    local aliases={SoftTargetInteract="Interact",SoftTargetIconGameObject="ObjectIcon",SoftTargetInteractRange="Range",
        SoftTargetInteractArc="Arc",SoftTargetInteractOnlyInRange="OnlyInRange",SoftTargetInteractRangeIsHard="HardRange",
        SoftTargetNameplateInteract="NPC",nameplateGameObjectMaxDistance="ObjectDistance"}
    for _,spec in ipairs(cvars)do
        local note=cvarNotes[spec[1]]
        -- Report the actual current ordinary value, not the last sample
        -- from a silently changed native setting. Read-only; no lease
        -- admission or restore performed by the diagnostic command.
        local value=cget(spec[1])
        states[#states+1]=aliases[spec[1]].."="..(value or "unreadable").."/"..(note and note.state or (spec.retired and "not-managed" or "unchecked"))
    end
    local msg=("NQT Gatherer %s %dpx offset %d; preview=%s; HUD=%s (%s); professions: herb=%s, ore=%s; render=%s/%s; world=%s relative=%s screen=%s; CVars: %s%s"):format(key,AT.GetGathererMarkerSize(),AT.GetGathererMarkerOffset(),
        ownArtDiagnostic(livePreview,key),stage,ownArtDiagnostic(attempted,key),
        learnedGathering.herbEvidence or "unchecked",learnedGathering.oreEvidence or "unchecked",
        markerRender.lane,markerRender.stage,markerRender.world,markerRender.relative,markerRender.screen,
        table.concat(states," "),observingNative and " (following native settings)" or "")
    if cvars.objectOpted() then msg=msg.." (native object feed: opted in; stock icon retained)" end
    if AT.Say then AT.Say(msg) elseif print then print(msg) end
end
function AT.InitGatherer()
    if watch then return end
    if type(SlashCmdList)=="table" then SLASH_NQTGATHERDIAG1="/nqtgatherdiag";SlashCmdList.NQTGATHERDIAG=gathererDiagnostic end
    watch=CreateFrame("Frame")
    watch:SetScript("OnEvent",function(_,event,unit)
        -- The soft-interact event carries restricted GUIDs: ignore them.
        if event=="PLAYER_SOFT_INTERACT_CHANGED" and enabled() and inWorld and not lueurLoaded() then
            syncUpdate(true,false)
        end
        if event=="UPDATE_MOUSEOVER_UNIT" then
            -- Native mouseover changes can be the only focus event after
            -- the owned update script was lost. Healthy watchers already
            -- sample hover; do not add per-hover native object scans.
            if enabled() and inWorld and not updateReceipt(true)
                and not sessionPaused and not lueurLoaded() and not hasInputStyle(1)
                and read(UnitIsGameObject,"mouseover")==true and read(UnitIsInInteractRange,"mouseover")==true
                and hasGatheringInterest() then
                local p=plateFor("mouseover")
                if p and method(p,"IsProtected")==false and plateAccess(p,true)
                    and directBinding("mouseover",p) and syncUpdate(true,false) then evaluate() end
            end
            return
        elseif event=="CVAR_UPDATE" then
            if not changing and inWorld then observeNativeChoices(unit) end
            if not changing and not enabled() and AT.db and AT.db.gathererCVarRestore then restore() end
            return
        elseif event=="NAME_PLATE_UNIT_ADDED" and ordinary(unit) and type(unit)=="string" and unit:match("^nameplate%d+$") then
            if not enabled() or not hasGatheringInterest() then
                invalidateCensus();return
            end
            local isObject,objectReadable=identityValue(UnitIsGameObject,unit)
            if isObject==true then
                -- A real native object add can be the first observable
                -- wake after a temporarily missing watcher or map source.
                -- Reuse the owned script receipt/retry, not a new poll.
                if inWorld and not lueurLoaded() then syncUpdate(true,false) end
                clearObjectConflict(unit);invalidateCensus()
                removePending(unit);rememberVisible(unit,plateFor(unit) or true,true)
            else
                local guid,readable=identityValue(UnitGUID,unit)
                local nonObject=readable and nativeNonObjectGUID(guid)
                -- The exact ordinary GUID, not a cold false object flag,
                -- distinguishes harmless crowded player/creature ADD
                -- traffic from potentially newly exposed gathering art.
                local hadObject=visibleUnits[unit]~=nil or objectConflicts[unit]~=nil or pendingUnits[unit]~=nil
                local activeToken=activePlate and (activeUnit==unit or nativeToken(activePlate)==unit)
                if visibleUnits[unit] or not nonObject or activeToken or hadObject then invalidateCensus() end
                if nonObject then
                    clearObjectConflict(unit);removePending(unit);dropVisible(unit)
                    -- Ordinary creature/player adds which have no prior
                    -- object or active marker receipt cannot change this
                    -- gathering identity. Let the existing 0.12s tick or
                    -- actual soft target event handle normal evaluation.
                    if objectReadable and isObject==false and not hadObject and not activeToken then return end
                else
                    if readable then noteObjectConflict(unit,guid) end
                    queuePending(unit)
                end
            end
        elseif event=="NAME_PLATE_UNIT_REMOVED" and ordinary(unit) and type(unit)=="string" then
            local old=dropVisible(unit);removePending(unit)
            local conflict=objectConflicts[unit];clearObjectConflict(unit)
            if old or conflict or unit==activeUnit then invalidateCensus() end
            -- The direct soft-interact marker may predate its ADD token.
            -- A matching native removal (or loss of the exact positive
            -- active plate) clears it immediately even without a cache row.
            if activePlate and (unit==activeUnit or old==activePlate
                or nativeToken(activePlate)==unit or plateFor(activeUnit)~=activePlate) then hide() end
            return
        elseif event=="SKILL_LINES_CHANGED" or event=="SPELLS_CHANGED" then
            professionDirty=true
            if enabled() then
                if inWorld and not lueurLoaded() and hasGatheringInterest() then syncUpdate(true,false) end
                evaluate()
            else hide() end
            return
        elseif event=="PLAYER_LOGOUT" then clearUpdateRetry();invalidateCensus();hide();restore();return
        elseif event=="PLAYER_LEAVING_WORLD" then markerRender.retry={};clearUpdateRetry();retryReadiness();inWorld=false;replaceVisible({});duplicateGUIDs,duplicateCount,duplicateOverflow={},0,false;objectConflicts,conflictCount,conflictOverflow={},0,false;invalidateCensus();interestActive=false;pendingUnits,pendingCount,pendingElapsed={},0,0;learnedGathering={};professionDirty=true;hide();return
        elseif event=="PLAYER_REGEN_DISABLED" then hide();evaluate();return
        elseif event=="PLAYER_ENTERING_WORLD" then
            inWorld=true;cursorIDAttempts,cursorIDRetryAt=0,0
            -- RefreshGatherer already starts the native census for newly
            -- active interest. Retire any prior world receipt first, so
            -- a repeat entrance also gets fresh evidence exactly once.
            invalidateCensus();interestActive=false
            AT.RefreshGatherer()
            -- Retain the old immediate recovery attempt if the first
            -- native census could not complete or start. A completed
            -- small census or pending bounded large census needs no
            -- duplicate enumeration/marker repaint on this event.
            if enabled() and started and not sessionPaused and interestActive and not censusWork and not completeCensus then
                seedVisibleObjects();evaluate()
            end
            return
        elseif event=="PLAYER_REGEN_ENABLED" or event=="INPUT_DEVICE_INTERFACE_TRANSITION" then AT.RefreshGatherer();return
        end
        if enabled() and not sessionPaused then evaluate() else hide() end
    end)
    for _,event in ipairs({"PLAYER_SOFT_INTERACT_CHANGED","UPDATE_MOUSEOVER_UNIT","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT","INPUT_DEVICE_INTERFACE_TRANSITION","CVAR_UPDATE","SKILL_LINES_CHANGED","SPELLS_CHANGED"}) do pcall(watch.RegisterEvent,watch,event) end
    AT.RefreshGatherer()
end
