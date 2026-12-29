local _, AT = ...
-- Native target-event/attachment lifecycle adapted from Lueur 2.3.0
-- (Armytille / Lueur contributors, MIT; CurseForge project 1732324,
-- https://www.curseforge.com/wow/addons/lueur/files/10632347).
-- Lueur source copyright (c) 2026 its authors/contributors.
-- MIT License:
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
-- The above copyright notice and this permission notice shall be included in
-- all copies or substantial portions of the Software.
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
-- THE SOFTWARE.
-- NQT uses its own artwork, profession checks, exact native object receipts and
-- user-selected object-feed lease. No native stock artwork is hidden or changed.
-- Visual-only gathering assistance. Uses only the ordinary values of the
-- native soft-interaction target and its accessible nameplate. Never scans
-- protected minimap tooltips, derives world coordinates, or interacts.
local SOFT = "softinteract"
local watch, marker, probe, activePlate, activeUnit, activeStyle
local probeReady,probeRetryAt,probeResetMode,probeColorFailedAt
local ownVisualWritable
local syncUpdate
local anchorIs,anchor
local livePreview
local samplePreviews={}
local markerStage="idle"
local learnedGathering={}
local professionDirty=true
local professionElapsed=0
-- SkillLine IDs from Forever 71619: native Herbalism/Mining headers and
-- their actual expansion skill rows. Positive player rank proves learning;
-- the existence of a row or native tracking icon alone does not.
local gatheringLines={herb={182,2944,2383,8387},ore={186,2946,2580,8388}}
local observingNative=false
local initialRetry, pausedNotice, restorePendingNotice, pendingRestore=false,false,false,false
local recoveryAt, recoveryCount, recoveryWindow = 0,0,0
local DEFAULT_SIZE,DEFAULT_OFFSET=112,-48
local sessionPaused, changing, started, elapsed, cvarElapsed = false, false, false, 0, 0
local inWorld=true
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
    -- independently be recovered from tracking spells or the primary book.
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
    if not ordinary(book) or book~=nil and type(book)~="table" then return false,"blocked" end
    if book==nil then return false,"unknown" end
    local got,fn,bank=pcall(function()return book.IsSpellKnown,Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player end)
    if not got or not ordinary(fn) or not ordinary(bank) then return false,"blocked" end
    if fn==nil or bank==nil then return false,"unknown" end
    if type(fn)~="function" or type(bank)~="number" or bank<0 or bank%1~=0 then return false,"blocked" end
    for i=3,4 do
        local ok,known=pcall(fn,ids[i],bank)
        if not ok or not ordinary(known) or type(known)~="boolean" then return false,"blocked" end
        if known then return true,"tracking-spell" end
    end
    return false,"unknown"
end
-- Forever's profession book exposes two primary indices. An index or
-- localized title alone says nothing about the learned skill. Read both
-- slots once per fallback refresh and confirm the mapping is still current.
local function primaryLine(info,index)
    if index==nil then return end
    local ok,_,_,rank,cap,_,_,line=pcall(info,index)
    if not ok or not ordinary(line) or not ordinary(rank) or not ordinary(cap) then return end
    if type(line)=="number" and type(rank)=="number" and rank>=1 and rank<=1000 and rank%1==0
        and type(cap)=="number" and cap>=rank and cap<=1000 and cap%1==0 then return line end
end
local function primaryLines()
    local list,info=GetProfessions,GetProfessionInfo
    if not ordinary(list) or type(list)~="function" or not ordinary(info) or type(info)~="function" then return end
    local ok,a,b=pcall(list)
    if not ok or not ordinary(a) or not ordinary(b) or rawequal(a,b)
        or a~=nil and (type(a)~="number" or a<=0 or a%1~=0)
        or b~=nil and (type(b)~="number" or b<=0 or b%1~=0) then return end
    local first,second=primaryLine(info,a),primaryLine(info,b)
    if not first and not second then return end
    local current,x,y=pcall(list)
    if current and ordinary(x) and ordinary(y) and a==x and b==y
        and ordinary(GetProfessions) and rawequal(list,GetProfessions)
        and ordinary(GetProfessionInfo) and rawequal(info,GetProfessionInfo) then return first,second end
end
local function refreshProfessions()
    local checked,first,second
    for kind,ids in pairs(gatheringLines) do
        -- Either exact positive native skill row remains authoritative.
        -- The independent fallbacks apply only when BOTH native
        -- rows are ordinarily absent, not a declined or negative row.
        local yes,evidence=learnedLine(ids[1])
        if not yes then
            local child,childEvidence=learnedLine(ids[2])
            if child then yes,evidence=true,childEvidence
            elseif evidence=="absent" and childEvidence=="absent" then
                yes,evidence=knownGatheringSpell(ids)
                if not yes and evidence=="unknown" then
                    if not checked then first,second=primaryLines();checked=true end
                    if first==ids[1] or second==ids[1] then yes,evidence=true,"profession-book" end
                end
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
-- Current C_AddOns.IsAddOnLoaded returns ordinary loaded-or-loading
-- first. Unknown or refused is not authority to acquire/restore CVars.
local function lueurState()
    local api=C_AddOns
    if not ordinary(api) then return nil end
    local f
    if api~=nil then f=skillField(api,"IsAddOnLoaded") else f=IsAddOnLoaded end
    if not ordinary(f) or type(f)~="function" then return nil end
    local v=read(f,"Lueur")
    if not ordinary(C_AddOns) or not rawequal(C_AddOns,api) then return nil end
    local now;if api~=nil then now=skillField(api,"IsAddOnLoaded") else now=IsAddOnLoaded end
    if not ordinary(now) or not rawequal(now,f) then return nil end
    if type(v)=="boolean" then return v end
end
local function lueurConflict()return lueurState()~=false end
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
    if lueurConflict() or not ordinary(C_CVar) or not rawequal(C_CVar,provider) or not outOfCombat() then return false,false end
    if current then nowSetter=skillField(provider,"SetCVar") else nowSetter=SetCVar end
    if not ordinary(nowSetter) or not rawequal(nowSetter,f) then return false,false end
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
    if wanted then
        local interact=cget("SoftTargetInteract")
        -- A cold/refused read isn't an instruction to drop a verified lease.
        if interact~="0" and interact~="1" and interact~="2" and interact~="3" then return end
        wanted=interact=="3"
    end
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
    -- Initialize the feed option once without discarding an existing
    -- native-off preference. Only an explicit Enable may release it.
    if profile.gathererObjectFeed==nil and (current=="0" or current=="1")
        and AT.db==profile and enabled() and inWorld and started
        and ordinary(C_CVar) and rawequal(C_CVar,provider)
        and ordinary(C_AddOns) and rawequal(C_AddOns,addons) then
        profile.gathererObjectFeed=true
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
    -- An essential startup retry re-enters apply(), which rolls back old
    -- leases. Don't let it undo a newly acquired feed on the next tick.
    if initialRetry or cvars.objectAttempted then return end
    cvars.objectAttempted=true
    local function sample(ok,...)
        if ok and select("#",...)==1 then return true,... end
        return false,nil
    end
    local function confirms(key,expected)
        if not ordinary(C_CVar) or not rawequal(C_CVar,provider)
            or not rawequal(skillField(provider,"GetCVar"),getter) then return false end
        local ok,value=sample(pcall(getter,key))
        if not ok or not ordinary(value)
            or type(canaccessvalue)=="function" and read(canaccessvalue,value)~=true then return false end
        -- GetCVar is nilable. No setter ran if a preflight sample was
        -- missing. Allow two fresh validations on existing wakes only.
        if type(value)=="nil" and (cvars.feedDeferrals or 0)<2
            and AT.db==profile and ordinary(C_CVar) and rawequal(C_CVar,provider)
            and rawequal(skillField(provider,"GetCVar"),getter) then
            cvars.feedDeferrals=(cvars.feedDeferrals or 0)+1
            cvars.objectAttempted=false
        end
        return type(value)=="string" and rawequal(value,expected)
    end
    -- Exactly one explicit-attempt ordinary current baseline; no steady
    -- setter retries, and never override a later user/native preference.
    if not confirms(k,"0") or not confirms("SoftTargetInteract","3")
        or AT.db~=profile or not cvars.objectOpted() or not enabled()
        or not ordinary(C_CVar) or not rawequal(C_CVar,provider)
        or not rawequal(skillField(provider,"GetCVar"),getter)
        or not ordinary(C_AddOns) or not rawequal(C_AddOns,addons)
        or not rawequal(skillField(addons,"IsAddOnLoaded"),loaded)
        or read(loaded,"Lueur")~=false then return end
    local applied,accepted,actual=cset(k,"1",function()
        return confirms(k,"0") and confirms("SoftTargetInteract","3")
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
    if not outOfCombat() or lueurConflict() or not hasInputStyle(0) then return false end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return false end
    local ledger=AT.db.gathererCVarRestore
    for _,spec in ipairs(cvars) do
        if lueurConflict() then return false end
        local k=spec[1]; local row=ledger[k]
        if type(row)=="table" and type(row.original)=="string" and type(row.applied)=="string" then
            local curr=cget(k)
            if lueurConflict() then return false end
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
    if not enabled() or not inWorld or not outOfCombat() or lueurConflict() or hasInputStyle(1) then return false end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return false end
    if not nativeAvailable() then
        sessionPaused=true
        if not pausedNotice then pausedNotice=true;notify("Gatherer is waiting for native object highlighting to become available.") end
        return false
    end
    sessionPaused=false;pausedNotice=false
    cvarNotes={}
    local restored=restore()
    if lueurConflict() then return false end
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
        if lueurConflict() then return false end
        local k=spec[1]
        if spec.retired then
            if not cvarNotes[k] then cvarNote(spec,"not-managed",cget(k),true) end
        elseif nativePreference(spec) then
            cvarNote(spec,"native-choice",cget(k),true)
        elseif not cvars.skipped(spec) then
            local current=cget(k)
            if lueurConflict() then return false end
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
        if lueurConflict() then return false end
        local spec,original=row[1],row[2]
        local k,desired=spec[1],spec[2]
        -- A setter can synchronously deliver another addon's CVar change.
        -- Re-read the actual ordinary baseline before acquiring this key.
        local current=cget(k)
        if lueurConflict() then return false end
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
        local externalConflict=lueurConflict()
        if accepted and (applied or cvarClamp(spec,actual)) and not nativePreference(spec) then
            -- Exact accepted ordinary readback is the lease, including
            -- a lower engine-bounded numeric range. A native no-op never
            -- earns ownership of the user's pre-existing value.
            if not sameValue(original,actual) then
                AT.db.gathererCVarRestore[k]={original=original,applied=actual}
            end
            cvarNote(spec,applied and "owned" or "native-clamped",actual,not applied and sameValue(original,actual))
        elseif externalConflict then return false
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
        if externalConflict then return false end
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
    if not AT.db or changing or lueurConflict() then return end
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
                -- A native off event during the short preflight gap wins
                -- even though we don't yet have an ownership receipt.
                if event and spec==cvars.objectFeedSpec and not row and current=="0"
                    and enabled() and cvars.objectOpted() and not cvars.objectAttempted
                    and (initialRetry or (cvars.feedDeferrals or 0)>0) then
                    preservePreference(spec,current);changed=true
                elseif type(row)=="table" and type(row.applied)=="string" and not sameValue(current,row.applied)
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
    if not outOfCombat() or changing or lueurConflict() or not hasInputStyle(0) then return end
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
    -- A cursor is an artwork receipt, not a quest relationship. With
    -- ordinary false, require a positively identified interactable object
    -- and native active-quest evidence. Never infer loot from this path.
    if AT.db.gathererQuestObjects==true then
        if not hasCursor then
            local guid,ok=identityValue(UnitGUID,unit)
            if not ok or not objectID(guid) then return nil end
            local interactable,readable=identityValue(UnitIsInteractable,unit)
            if not readable then return nil end
            if interactable~=true then return nil,nil,nil,true,interactable==false end
        end
        local related,ok=identityValue(skillField(C_QuestLog,"UnitIsRelatedToActiveQuest"),unit)
        if related==true then return "quest",blocked,hasCursor and (kind=="quest" or kind=="loot") end
        if not hasCursor and not ok then return nil end
    end
    if kind=="loot" and AT.db.gathererLootables==true then return kind,blocked,true end
    return nil,nil,nil,not hasCursor
end
local function plateAccess(p,explicit)
    if not ordinary(p) or type(p)~="table" and type(p)~="userdata" then return false end
    local ok,access=pcall(function()return p.CanBeAccessedInContext end)
    return ok and ordinary(access) and (access==nil and not explicit or read(access,p)==true)
end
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
-- SetTexture confirms assignment, not completion of the native load.
-- Keep one file-independent outline under the same owner/scale while
-- the core is pending. The existing marker and preview updates retire it.
local function loadingArt(f,key)
    if f.renderer=="native-lines" then return true end
    local t=f.core
    if not ownedObject(t) or not ownVisualWritable(t) or method(t,"GetParent")~=f then return false end
    local ok,get=pcall(function()return t.IsObjectLoaded end)
    if not ok or not ordinary(get) then return false end
    if get==nil then return f.loadingGroup==nil end -- older adapter, still requires atlas identity
    if type(get)~="function" then return false end
    local ready=read(get,t)
    local group=f.loadingGroup
    if ready==true then
        if not group then return true end
        if not ownVisualWritable(group) or method(group,"GetParent")~=f then return false end
        if method(group,"IsShown")==false then return true end
        return ownedWrite(group,"Hide") and method(group,"IsShown")==false
    end
    if ready~=false or not lineCapable(f) then return false end
    local r,g,b=AT.GetGathererColor(key)
    if not f.loadingReady then
        group=lineGroup(f,"loadingGroup")
        if not group then return false end
        local points=lineVertices[key]
        local lines=f.loadingLines or {}
        f.loadingLines=lines
        for i=1,#points-1 do
            if not lineStroke(group,lines,i,"OVERLAY",points[i],points[i+1],3) then return false end
        end
        f.loadingReady=true
    end
    if not ownVisualWritable(group) or method(group,"GetParent")~=f then return false end
    if f.loadingR~=r or f.loadingG~=g or f.loadingB~=b then
        if not lineColor(f.loadingLines,r,g,b,1) then return false end
        f.loadingR,f.loadingG,f.loadingB=r,g,b
    end
    if method(group,"IsShown")==false and not ownedWrite(group,"Show") then return false end
    return method(group,"IsShown")==true
end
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
    if not loadingArt(f,key) then failed(f);return end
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
-- Direct target lifecycle: one reusable owned child, only on the ordinary
-- game-object nameplate that the native client currently exposes. This is
-- Lueur's direct target/Attach/Release model, with explicit safe receipts.
local world={units={},waiting=0,count=0,serial=0,focusEpoch=0,unitEpoch=0,stage="idle",direct=false}
local function host(p)
    if not ownedObject(p) or method(p,"IsForbidden")~=false or not plateAccess(p,true) then return false end
    local ok,protected,explicit=pcall(function()return p:IsProtected() end)
    if not ok or not ordinary(protected) or type(protected)~="boolean" or not ordinary(explicit)
        or protected and (type(explicit)~="boolean" or not outOfCombat())
        or not protected and explicit~=nil and explicit~=false
        or method(p,"IsAnchoringSecret")~=false or method(p,"IsAnchoringRestricted")~=false
        or method(p,"IsShown")~=true or method(p,"IsVisible")~=true then return false end
    -- Protection is never permission to attach. Only use an exposed ordinary
    -- centre out of combat, on a completely independent UIParent marker.
    local a=method(p,"GetEffectiveAlpha")
    return type(a)=="number" and a>=0 and a<=1 and (not protected or a>0),a,protected
end
local function inquiry(api,get,u)
    local ok,p=pcall(get,u,false)
    if not ok or not ordinary(p) or p~=nil and not ownedObject(p) then return nil,false end
    if not ordinary(C_NamePlate) or not rawequal(C_NamePlate,api)
        or not rawequal(skillField(api,"GetNamePlateForUnit"),get) then return nil,false end
    return p,true
end
local function fingerprint(u)
    if type(UnitGUID)~="function" or type(UnitIsGameObject)~="function" then return nil,false end
    local g,ok=identityValue(UnitGUID,u)
    local is,ordinaryBit=identityValue(UnitIsGameObject,u)
    if not ok or not ordinaryBit or is~=true or g~=nil and not objectID(g) then return nil,false end
    local name,nameOK=identityValue(UnitName,u)
    if not nameOK or name~=nil and type(name)~="string" then return nil,false end
    return g,true,name
end
-- Native SoftTargetExists can report an ordinary unit receipt before
-- the soft alias's object bit becomes true. Only a different, positively
-- native nameplate object token with the same ordinary GameObject GUID
-- and positive native alias match may render that current object.
local function coldAliasFingerprint(u)
    local bit,bitOK=identityValue(UnitIsGameObject,u)
    if not bitOK or bit~=true and bit~=false and bit~=nil then return nil,false end
    if bit~=true and read(UnitExists,u)~=true then return nil,false end
    local g,gOK=identityValue(UnitGUID,u)
    local name,nameOK=identityValue(UnitName,u)
    if not gOK or not objectID(g) or not nameOK or name~=nil and type(name)~="string" then return nil,false end
    return g,true,name
end
local function nativeTokenOf(p)
    local ok,get=pcall(function()return p.GetUnit end)
    if not ok or not ordinary(get) or get~=nil and type(get)~="function" then return nil,false end
    if get==nil then return nil,true end -- direct public lookup is sufficient
    local got,u=pcall(get,p)
    if not got or not ordinary(u) or u~=nil and (type(u)~="string" or not u:match("^nameplate%d+$")) then return nil,false end
    return u,true
end
-- Native relative anchoring does not require screen coordinates (Lueur
-- Attach). Inspect an optional ordinary center only to reject a concrete
-- offscreen host or explicitly withheld geometry; never invent a location.
local function nativeCenter(p,screen)
    local got,fn=pcall(function()return p.GetCenter end)
    if not got or not ordinary(fn) or fn~=nil and type(fn)~="function" then return false end
    if fn==nil then return not screen end
    local ok,x,y=pcall(fn,p)
    if not ok or not ordinary(x) or not ordinary(y) then return false end
    if x==nil and y==nil then return not screen end
    if type(x)~="number" or type(y)~="number" or x~=x or y~=y then return false end
    local function metric(o,k)
        local got,fn=pcall(function()return o[k]end)
        if not got or not ordinary(fn) or fn~=nil and type(fn)~="function" then return nil,false end
        if not fn then return nil,true end
        local ok,v=pcall(fn,o)
        if not ok or not ordinary(v) then return nil,false end
        return v,true
    end
    local ps,a=metric(p,"GetEffectiveScale");local us,b=metric(UIParent,"GetEffectiveScale")
    local w,c=metric(UIParent,"GetWidth");local h,d=metric(UIParent,"GetHeight")
    if not a or not b or not c or not d then return false end
    if type(ps)~="number" or type(us)~="number" or ps<=0 or us<=0
        or type(w)~="number" or type(h)~="number" then return not screen end
    x,y=x*ps/us,y*ps/us
    if not (w>0 and w<math.huge and h>0 and h<math.huge and ps<math.huge and us<math.huge
        and x>=0 and y>=0 and x<=w and y<=h) then return false end
    return true,x,y
end
local function matchingGUID(x,y) return x and y and x==y end
local function sameObjectAlias(a,b,g,tg,cold)
    if type(UnitIsUnit)~="function" then return false end
    local ok,v=pcall(UnitIsUnit,a,b)
    if cold then return ok and ordinary(v) and v==true and matchingGUID(g,tg) end
    return ok and ordinary(v) and type(v)=="boolean" and (v==true or matchingGUID(g,tg))
end
local function exactToken(api,get,p,alias,g,token)
    if not token then return true end
    local mapped,ok=inquiry(api,get,token)
    if not ok or mapped~=nil and mapped~=p then return false end
    local tg,tok=identityValue(UnitGUID,token)
    local object,objectOK=identityValue(UnitIsGameObject,token)
    if not tok or not objectOK or tg~=nil and not objectID(tg)
        or g and tg and g~=tg or object==false then return false end
    -- Exact direct native alias may settle before its token bit/lookup.
    -- Contradictory concrete identity is never accepted.
    if object~=nil and type(object)~="boolean" then return false end
    return true
end
-- A nameplate ADD can precede the native object bit. Keep only an
-- ordinary unresolved token or an exact GameObject identity. Never keep
-- a creature/player, or treat this event as evidence that a node exists.
-- ADD and REMOVED delimit the native plate binding. ENTERING_WORLD
-- does not promise to replay an ADD received during loading. Carry only
-- its bounded token, never an old plate, classification or permission.
local arrivalHint={}
local function forgetUnit(unit)
    if not world.units[unit] then return end
    if world.units[unit]=="" then world.waiting=world.waiting-1 end
    world.units[unit]=nil;world.count=world.count-1;world.unitEpoch=world.unitEpoch+1
end
local function pendingObject(u)
    if not enabled() or not inWorld or type(UnitGUID)~="function" then return end
    local secrets=C_Secrets
    if not ordinary(secrets) or type(secrets)~="table" then return end
    local has=read(skillField(secrets,"HasSecretRestrictions"))
    if has~=false and (has~=true or read(skillField(secrets,"ShouldUnitIdentityBeSecret"),u)~=false) then return end
    local g,ok=identityValue(UnitGUID,u)
    if ok and (g==nil or objectID(g)) then return g or "" end
end
local function pendingReadable(u)
    -- 71619 CompactUnitFrame_UpdateVisible handles game objects separately
    -- from UnitExists. A false unit result still needs a positive object,
    -- fresh matching GUIDs, UnitIsUnit and an accessible current host.
    local exists=read(UnitExists,u)
    if exists~=true and (exists~=false or read(UnitIsGameObject,u)~=true) then return false end
    local secrets=C_Secrets
    if not ordinary(secrets) then return false end
    if type(secrets)~="table" then return false end
    if read(skillField(secrets,"CanCompareUnitTokens"),SOFT,u)~=true then return false end
    local has=read(skillField(secrets,"HasSecretRestrictions"))
    return has==false or has==true and read(skillField(secrets,"ShouldUnitIdentityBeSecret"),u)==false
        and read(skillField(secrets,"ShouldUnitComparisonBeSecret"),SOFT,u)==false
end
local function current(r,full,requireDirect)
    if read(InCombatLockdown)~=r.combat or not enabled() or not inWorld or hasInputStyle(1)
        or r.serial~=world.serial then return false end
    -- Mouseover is a fallback, not an independent focus lease. Its plate
    -- may remain valid after softinteract settles on another object or
    -- the hovered object leaves range. Recheck the admission conditions.
    if r.alias=="mouseover" then
        local object,ok=identityValue(UnitIsGameObject,SOFT)
        if not ok or (object~=nil and object~=false) or read(UnitExists,SOFT)~=false
            or read(UnitIsInInteractRange,r.alias)~=true then return false end
    end
    local yes,a,screenOnly=host(r.plate)
    if not yes or screenOnly~=r.screenOnly then return false end
    local faded=a==0 and not r.direct
    if a==0 and (r.combat or r.alias~=SOFT or read(UnitIsInInteractRange,SOFT)~=true) then return false end
    -- A shown host can fade independently of its in-range object. Only
    -- our attached child ignores alpha. Require the exact live ADD,
    -- both range receipts, GUID and native token on every faded sample.
    if faded then
        if r.screen or r.nativeToken~=r.unit or not r.guid or not world.units[r.unit]
            or not pendingReadable(r.unit) or read(UnitIsInInteractRange,r.unit)~=true then return false end
        full=true
    end
    if screenOnly then
        local unit=r.nativeToken or r.eventToken or not r.direct and r.unit
        if r.eventToken and (world.unitsOverflow or r.unitEpoch~=world.unitEpoch or not world.units[r.eventToken]) then return false end
        if r.alias~=SOFT or not unit or not r.guid or not r.screen or (r.coldAlias and r.direct)
            or not r.direct and r.unit~=unit or not pendingReadable(unit)
            or read(UnitIsGameObject,unit)~=true or read(UnitGUID,unit)~=r.guid
            or read(UnitIsUnit,SOFT,unit)~=true or inquiry(r.api,r.get,unit)~=r.plate then return false end
    end
    local g,ok,name=(r.coldAlias and coldAliasFingerprint or fingerprint)(r.alias)
    if not ok or g~=r.guid or name~=r.name then return false end
    local p,ordinaryLookup=inquiry(r.api,r.get,r.direct and r.alias or r.unit)
    if not ordinaryLookup or p~=r.plate then return false end
    if not r.direct then
        if world.unitsOverflow or r.unitEpoch~=world.unitEpoch then return false end
        local aliasPlate,aliasOK=inquiry(r.api,r.get,r.alias)
        if not aliasOK or (requireDirect or aliasPlate~=nil) and aliasPlate~=r.plate then return false end
        if (r.addHint or r.coldAlias) and not pendingReadable(r.unit) then return false end
        if (r.coldAlias or r.addHint) and r.nativeToken and r.nativeToken~=r.unit then return false end
        local tg,tok=fingerprint(r.unit)
        if not tok or tg~=r.tokenGUID then return false end
        if not sameObjectAlias(r.alias,r.unit,g,tg,faded or r.coldAlias or r.addHint) then return false end
    end
    if full then
        local tok,tokenOK=nativeTokenOf(r.plate)
        if not tokenOK or tok~=r.nativeToken or not exactToken(r.api,r.get,r.plate,r.alias,g,tok)
            or not nativeCenter(r.plate,faded or r.combat or r.screen) then return false end
        local visible,_,screenOnly=host(r.plate)
        if not visible or screenOnly~=r.screenOnly then return false end
        local post,postOK,postName=(r.coldAlias and coldAliasFingerprint or fingerprint)(r.alias)
        local mapped,mappedOK=inquiry(r.api,r.get,r.direct and r.alias or r.unit)
        if not postOK or post~=r.guid or postName~=r.name or not mappedOK or mapped~=r.plate then return false end
    end
    return r.serial==world.serial and ordinary(C_NamePlate) and rawequal(C_NamePlate,r.api)
        and rawequal(skillField(r.api,"GetNamePlateForUnit"),r.get)
end
local function newReceipt(api,get,alias,u,p,g,name,direct,tg,coldAlias,addHint)
    local retired=world.retired
    local combat=read(InCombatLockdown);if type(combat)~="boolean" then return end
    local yes,a,screenOnly=host(p)
    if not yes or a==0 and (combat or alias~=SOFT or read(UnitIsInInteractRange,alias)~=true) then return end
    local token,tokenOK=nativeTokenOf(p)
    if not tokenOK or not exactToken(api,get,p,alias,g,token) or not nativeCenter(p,combat or screenOnly) then return end
    local r={api=api,get=get,alias=alias,unit=u,plate=p,addHint=addHint,guid=g,name=name,direct=direct,tokenGUID=tg,nativeToken=token,serial=world.serial,combat=combat,unitEpoch=world.unitEpoch,coldAlias=coldAlias,screenOnly=screenOnly,screen=screenOnly}
    -- A public direct soft mapping can precede the plate mixin's GetUnit.
    -- Only join a single current ADD for that exact host. No plate mutation.
    if screenOnly and direct and not token and alias==SOFT and g and not world.unitsOverflow then
        local epoch=world.unitEpoch
        for candidate,hint in pairs(world.units) do
            if (hint==true or hint==arrivalHint or hint=="" or hint==g) and inquiry(api,get,candidate)==p then
                if r.eventToken then return end
                r.eventToken=candidate
            end
        end
        if epoch~=world.unitEpoch then return end
    end
    if not current(r,true) then return end
    -- A recycled host cannot release a known removal on an empty alias.
    if retired and retired.plate==p and retired.guid and not g then return end
    if retired and retired.plate==p and (retired.guid==nil or retired.guid==g) then
        -- REMOVED stays authoritative until a fresh ADD matures.
        -- The same object may return on the same physical host under
        -- a new token. Only a post-removal ADD for that exact host and
        -- GUID may replace the old token, with full live proof below.
        local rebound=token and token==retired.rebound and retired.guid==g
            and (world.units[token]==true or world.units[token]==g)
            and rawequal(retired.reader,get) and rawequal(retired.api,api)
        if rebound and retired.awaitGUID and (pendingObject(SOFT)~=g or pendingObject(token)~=g
            or read(UnitIsInInteractRange,SOFT)~=true or read(UnitIsInInteractRange,token)~=true) then return end
        local t=rebound and token or retired.token
        local hint=world.units[t]
        if not g or alias~=SOFT or not (rebound or hint=="" or hint==g) or world.unitsOverflow
            or (token or r.eventToken or not direct and u)~=t or not pendingReadable(t)
            or read(UnitIsGameObject,t)~=true or read(UnitGUID,t)~=g
            or read(UnitIsUnit,SOFT,t)~=true or inquiry(api,get,t)~=p
            or world.retired~=retired or r.unitEpoch~=world.unitEpoch or r.serial~=world.serial then return end
        world.retired=nil
    end
    return r
end
local function resolve()
    local api=C_NamePlate;local get=skillField(api,"GetNamePlateForUnit")
    if type(get)~="function" then return nil,"native-provider-unavailable" end
    local alias=SOFT;local coldAlias=false
    local object,ok=identityValue(UnitIsGameObject,alias)
    if not ok then return nil,"native-focus-unreadable" end
    if object~=true then
        local exists=(object==nil or object==false) and read(UnitExists,alias)
        if exists==true then coldAlias=true
        elseif exists==false and (object==nil or object==false)
            and read(UnitIsGameObject,"mouseover")==true and read(UnitIsInInteractRange,"mouseover")==true then alias="mouseover"
        else return nil,"no-native-object" end
    end
    local g,gOK,name=(coldAlias and coldAliasFingerprint or fingerprint)(alias)
    if not gOK then return nil,"native-object-identity-unreadable" end
    -- A synchronous focus change can precede the alias readback. Do not
    -- spend its epoch by binding the outgoing object again. The event
    -- cannot identify a host or authorize any marker on its own.
    local lease=world.direct
    if alias==SOFT and lease and lease.awaiting and lease.awaiting~=g then
        lease.lagged=true
        return nil,"native-host-pending"
    end
    local p,pOK=inquiry(api,get,alias)
    if not pOK then return nil,"native-host-unreadable" end
    if p and not coldAlias then
        local r=newReceipt(api,get,alias,alias,p,g,name,true)
        if r then
            if alias==SOFT then
                -- The marker can disappear before REMOVED. Keep only the
                -- binding needed to recognize that removal, never draw from it.
                world.direct={guid=g,focusEpoch=world.focusEpoch,direct=true,
                    token=r.nativeToken,plate=p,api=api,reader=get}
            end
            return r
        end
        return nil,"native-host-unavailable"
    end
    -- Lueur's event-token fallback, but only for the positively same soft
    -- object, never the first unrelated visible gathering object. No full
    -- GetNamePlates census or hidden object coordinates.
    -- A positive direct host is a receipt for that native focus, not
    -- for the entire login. A later actual focus event with a different
    -- ordinary positive GameObject GUID may use the same exact fresh
    -- event-token proof as startup. Same/unknown focus stays conservative.
    local prior=world.direct
    if alias~=SOFT or world.unitsOverflow then return nil,"native-host-pending" end
    if prior and not (p and coldAlias and prior.guid==g) then
        if prior.direct then
            -- A former direct lookup is no longer authoritative after
            -- REMOVED and a fresh ADD on the same host with a new token.
            -- Only reprove that specific binding, never sweep other plates.
            local retired=world.retired
            local unit=retired and retired.rebound
            local epoch=world.unitEpoch
            if not p and not coldAlias and g and g==prior.guid and unit and retired.directLease==prior
                and retired.guid==g and rawequal(retired.reader,get) and rawequal(retired.api,api)
                and (world.units[unit]==true or world.units[unit]==g) and pendingReadable(unit)
                and read(UnitIsInInteractRange,alias)==true and read(UnitIsInInteractRange,unit)==true
                and inquiry(api,get,unit)==retired.plate and world.retired==retired
                and world.unitEpoch==epoch and world.direct==prior then
                local r=newReceipt(api,get,alias,unit,retired.plate,g,name,false,g,false,g)
                if r and r.nativeToken==unit and world.unitEpoch==epoch and world.direct==prior and not world.retired then
                    -- Keep the exact GUID and strict alias checks on later evaluations.
                    world.units[unit]=g
                    world.direct={guid=g,focusEpoch=world.focusEpoch,direct=false}
                    return r
                end
            end
            if world.focusEpoch<=prior.focusEpoch or not g or g==prior.guid then return nil,"native-host-pending" end
        elseif prior.guid and prior.guid~=g and (world.focusEpoch<=prior.focusEpoch or not g) then
            return nil,"native-host-pending"
        end
    end
    local found
    for u,hint in pairs(world.units)do
        local pending=hint==arrivalHint and "" or type(hint)=="string" and hint or nil
        -- After a stale alias, even an ordinary ADD must prove identity
        -- again with a current native token comparison and matching GUIDs.
        if hint==true and prior and prior.lagged and prior.awaiting then pending=prior.awaiting end
        local tg,tok
        if not pending or g and (pending=="" or pending==g) and read(UnitIsGameObject,u)==true and pendingReadable(u) then
            tg,tok=fingerprint(u)
        end
        if tok and (not pending or tg==g)
            and (not coldAlias or pendingReadable(u))
            and sameObjectAlias(alias,u,g,tg,coldAlias or pending) and (not g or not tg or g==tg) then
            local mapped,positive=inquiry(api,get,u)
            -- A direct host can precede the alias object bit. Classify
            -- only a current ADD token with independent object evidence.
            -- The direct plate, if exposed, must agree with that token.
            if positive and mapped and (not p or mapped==p) then
                local r=newReceipt(api,get,alias,u,mapped,g,name,false,tg,coldAlias,pending)
                if r then
                    if found and found.plate~=r.plate then return nil,"native-host-ambiguous" end
                    found=r
                end
            end
        end
    end
    if found and not p then world.direct={guid=g,focusEpoch=world.focusEpoch,direct=false} end
    return found,found and nil or "native-host-pending"
end
local combatMarker
local function hide()
    world.receipt=nil;world.activeRoot=nil
    activePlate,activeUnit,activeStyle=nil,nil,nil
    for _,m in pairs({world=marker,screen=combatMarker})do
        if ownVisualWritable(m) then
            if method(m,"IsShown")~=false then ownedWrite(m,"Hide") end
            if m==marker and method(m,"IsShown")==false and outOfCombat() and method(m,"GetParent")~=UIParent then
                ownedWrite(m,"ClearAllPoints");ownedWrite(m,"SetParent",UIParent)
            end
        end
    end
end
-- Distinguish ordinary explicit own refusal from withheld, secret, or
-- errored operations. Only the first can authorize an independent
-- screen renderer on an independently re-proved native object.
local function ownAttempt(m,k,...)
    if not ownVisualWritable(m) then return false,false end
    local ok,fn=pcall(function()return m[k]end)
    if not ok or not ordinary(fn) or type(fn)~="function" then return false,false end
    local got,v=pcall(fn,m,...)
    if not got or not ordinary(v) then return false,false end
    return v~=false,v==false
end
local function prepareWorld(screen)
    local m;if screen then m=combatMarker else m=marker end
    if not m then
        m=ownFrame(UIParent)
        if not m then return end
        m.art={}
        if screen then combatMarker=m else marker=m end
    end
    if not ownVisualWritable(m) then return end
    if m.ready then return m end
    local ok,refused=ownAttempt(m,"Hide")
    if not ok then return nil,refused end
    if method(m,"IsShown")~=false then return end
    ok,refused=ownAttempt(m,"SetSize",100,100)
    if not ok then return nil,refused end
    ok,refused=ownAttempt(m,"EnableMouse",false)
    if not ok then return nil,refused end
    if screen then ownedWrite(m,"SetFrameStrata","MEDIUM") end
    m.ready=true
    return m
end
local function position(r,m,key,size,offset)
    local y=offset+(key=="arrow" and arrowY(size,clock()) or 0)
    local point,parent,relative,x="CENTER",r.plate,"CENTER",0
    if r.combat or r.screen then
        local ok,sx,sy=nativeCenter(r.plate,true)
        if not ok then return false end
        parent,relative,x,y=UIParent,"BOTTOMLEFT",sx,sy+y
    end
    if anchorIs(m,point,parent,relative,x,y)==true then return true end
    if not current(r,false) then return false end
    local ok,refused=ownAttempt(m,"ClearAllPoints")
    if not ok then return false,refused end
    ok,refused=ownAttempt(m,"SetPoint",point,parent,relative,x,y)
    if not ok then return false,refused end
    return anchorIs(m,point,parent,relative,x,y)==true
end
local function coreVisible(m,key,repair)
    local art=m and m.art and m.art[key]
    local core=art and (art.renderer=="native-lines" and art.lineCore or art.core)
    if not ownVisualWritable(art) or not ownVisualWritable(core) then return false end
    for _,region in ipairs({art,core})do
        local shown,alpha=method(region,"IsShown"),method(region,"GetAlpha")
        if shown==false and repair then ownedWrite(region,"Show") end
        if alpha==0 and repair then ownedWrite(region,"SetAlpha",1) end
        local ownAlpha=method(region,"GetAlpha")
        if method(region,"IsVisible")~=true or type(ownAlpha)~="number" or ownAlpha<=0 then return false end
    end
    -- Native Texture (SimpleRegionAPI) documents local GetAlpha rather
    -- than Frame:GetEffectiveAlpha. Its exact owned parent is our art
    -- Frame; that Frame supplies the actual positive inherited opacity.
    local effective=method(art,"GetEffectiveAlpha")
    if method(core,"GetParent")~=art or type(effective)~="number" or effective<=0 then return false end
    if not loadingArt(art,key) then return false end
    if art.loadingGroup and method(art.loadingGroup,"IsShown")==true then
        local opacity=method(art.loadingGroup,"GetEffectiveAlpha")
        if type(opacity)~="number" or opacity<=0 or method(art.loadingGroup,"IsVisible")~=true then return false end
    end
    if art.renderer=="native-lines" then
        local lineAlpha=method(core,"GetEffectiveAlpha")
        if type(lineAlpha)~="number" or lineAlpha<=0 then return false end
    end
    return true
end
local function present(r,k)
    local key,size,offset=AT.GetGathererStyle(),AT.GetGathererMarkerSize(),AT.GetGathererMarkerOffset()
    local screen=r.combat or r.screen
    local function failed(reason,ordinaryRefused)
        hide();world.stage=reason
        -- An own-child refusal is NOT a native host permission. Fall back
        -- once to the existing own-screen path only if the same native
        -- host remains ordinary, unprotected, visible and screen-readable.
        if ordinaryRefused and not screen and current(r,true) and nativeCenter(r.plate,true)
            and (not marker or ownVisualWritable(marker) and method(marker,"IsShown")==false) then
            r.screen=true;present(r,k)
        end
    end
    local m,refused=prepareWorld(screen)
    if not m then failed("owned-marker-unavailable",refused);return end
    local parent=screen and UIParent or r.plate
    local same=world.activeRoot==m and activePlate==r.plate and activeUnit==r.unit and activeStyle==key
        and world.receipt and world.receipt.guid==r.guid and m.size==size and m.offset==offset
    if not same then
        hide()
        if method(m,"IsShown")~=false or method(m,"GetParent")~=UIParent then failed("owned-marker-retire-pending");return end
        local art=displayArt(m,key,size/100)
        if not art or not anchor(art,"CENTER",m,"CENTER",0,0) or not current(r,true) then failed("owned-art-pending");return end
        if not screen then
            local ok,refused=ownAttempt(m,"SetParent",r.plate)
            if not ok then failed("owned-marker-attach-refused",refused);return end
            if method(m,"GetParent")~=r.plate then failed("owned-marker-attachment-unproved");return end
            ok,refused=ownAttempt(m,"SetIgnoreParentAlpha",true)
            if not ok then failed("owned-marker-alpha-refused",refused);return end
            if method(m,"IsIgnoringParentAlpha")~=true then failed("owned-marker-alpha-unproved");return end
            local level=method(r.plate,"GetFrameLevel")
            if type(level)=="number" and level>=0 then ownedWrite(m,"SetFrameLevel",math.max(0,level-1)) end
        end
        local positioned,refused=position(r,m,key,size,offset)
        if not positioned then failed("owned-marker-position-refused",refused);return end
        if not ownedWrite(m,"SetAlpha",1) or method(m,"GetAlpha")~=1 then failed("owned-marker-opacity-unproved");return end
    elseif not artReady(m.art[key],key) or method(m.art[key],"IsShown")~=true then
        failed("owned-art-pending");return
    end
    if not current(r,not same) or method(m,"GetParent")~=parent or method(m,"IsShown")~=true and not ownedWrite(m,"Show")
        or method(m,"IsVisible")~=true or not coreVisible(m,key,true) or not current(r,false) then
        failed("owned-marker-not-visible");return
    end
    world.receipt=r;world.activeRoot=m;activePlate,activeUnit,activeStyle=r.plate,r.unit,key
    m.size,m.offset=size,offset
    world.stage="marker-visible"
end
-- A direct plate may remain current while only its ADD token has
-- gathering cursor art. Require independent ordinary identity on both
-- sides of the probe. A missing or refused cursor is never a category.
function world.cursorBinding(r,u,epoch)
    -- ADD can precede object classification or world entry. Keep its
    -- original hint immutable. Only fresh matching identity, range and
    -- host proofs on both sides of the cursor read authorize its use.
    local hint=world.units[u]
    return r.guid and (hint==true or hint==arrivalHint or hint=="" or hint==r.guid)
        and not world.unitsOverflow
        and pendingReadable(u) and read(UnitIsGameObject,u)==true
        and read(UnitIsInInteractRange,SOFT)==true and read(UnitIsInInteractRange,u)==true
        and pendingObject(SOFT)==r.guid and pendingObject(u)==r.guid and read(UnitIsUnit,SOFT,u)==true
        and inquiry(r.api,r.get,u)==r.plate and current(r,true)
        and world.unitEpoch==epoch and world.units[u]==hint
end
local function evaluate()
    local external=lueurConflict()
    if not enabled() or not inWorld or sessionPaused and not external or hasInputStyle(1)
        then hide();world.stage="paused";return end
    local combat=read(InCombatLockdown)
    if type(combat)~="boolean" or not combat and not started and not external then hide();world.stage="paused";return end
    if not hasGatheringInterest() then hide();world.stage="no-enabled-category";return end
    local r,why=world.receipt
    if not r or not current(r,true) then r,why=resolve() end
    if not r then hide();world.stage=why;return end
    local k,_blocked,_cursor,noCursor,questProbe=classify(r.unit)
    -- A swept ADD can outlive its cursor when the direct mapping warms.
    -- Keep the existing anchor and require both mappings around the probe.
    -- Only ordinary cursor absence qualifies, never a refused/opaque read.
    if noCursor and not r.direct and not r.coldAlias and r.alias==SOFT
        and r.guid and r.guid==r.tokenGUID and r.nativeToken==r.unit
        and current(r,true,true) then
        k=classify(SOFT)
        if k and not current(r,true,true) then k=nil end
    elseif noCursor and r.direct and r.alias==SOFT and (r.nativeToken or r.eventToken)
        and (learnedGathering.herb or learnedGathering.ore or AT.db.gathererLootables==true or questProbe) then
        -- A detached receipt may already have a unique, verified ADD while
        -- the stock mixin has no token yet. Reprove both mappings as usual.
        local token,epoch=r.nativeToken or r.eventToken,world.unitEpoch
        if world.cursorBinding(r,token,epoch) then
            local category,_,cursor=classify(token)
            -- The direct alias can lack both cursor and interaction while
            -- the current ADD token still carries the quest pickup. Require
            -- the same positive relationship on both sides of that binding.
            local quest=false
            if cursor==true and category=="quest" and questProbe and AT.db.gathererQuestObjects==true then
                local log=C_QuestLog
                local related=skillField(log,"UnitIsRelatedToActiveQuest")
                quest=read(UnitIsInteractable,token)==true and read(related,SOFT)==true and read(related,token)==true
                    and ordinary(C_QuestLog) and rawequal(log,C_QuestLog)
                    and rawequal(related,skillField(log,"UnitIsRelatedToActiveQuest"))
            end
            if cursor==true and (category=="herb" or category=="ore" or quest
                or category=="loot" and AT.db.gathererLootables==true)
                and world.cursorBinding(r,token,epoch) and (not quest or AT.db.gathererQuestObjects==true) then k=category end
        end
    end
    if not k or not eligibleKind(k) then hide();world.stage="not-eligible-category";return end
    if not current(r,false) then hide();world.stage="native-owner-changed";return end
    local m=world.activeRoot
    if world.receipt==r and m and activeStyle==AT.GetGathererStyle()
        and m.size==AT.GetGathererMarkerSize() and m.offset==AT.GetGathererMarkerOffset()
        and method(m,"GetParent")== ((r.combat or r.screen) and UIParent or r.plate)
        and method(m,"IsVisible")==true and artReady(m.art[activeStyle],activeStyle) and coreVisible(m,activeStyle,true) then
        world.stage="marker-visible";return
    end
    present(r,k)
end
local function tick(_,dt)
    if not enabled() or not inWorld or hasInputStyle(1) then
        hide();if not enabled() then syncUpdate(false,false) end;return
    end
    elapsed=elapsed+dt;cvarElapsed=cvarElapsed+dt;professionElapsed=professionElapsed+dt
    if professionElapsed>=.5 then professionDirty=true end
    if cvarElapsed>=.5 then
        cvarElapsed=0
        if not lueurConflict() then
            retryReadiness()
            if sessionPaused and nativeAvailable() then sessionPaused=false end
            if not started then if outOfCombat() then apply() end else recoverNative() end
            if cvars.objectOpted() or cvars.objectAttempted then cvars.objectFeed() end
        end
    end
    if elapsed>=.12 then elapsed=0;evaluate() end
    if world.receipt and world.activeRoot then
        local r,m=world.receipt,world.activeRoot
        local parent=(r.combat or r.screen) and UIParent or r.plate
        local valid
        if r.combat or r.screen or r.coldAlias then valid=current(r,false)
        else
            local yes,a,screenOnly=host(r.plate)
            valid=yes and not screenOnly and (a>0 or not r.direct and current(r,true)
                or r.direct and r.alias==SOFT and read(UnitIsInInteractRange,r.alias)==true)
                and r.serial==world.serial and ordinary(C_NamePlate) and rawequal(C_NamePlate,r.api)
                and rawequal(skillField(r.api,"GetNamePlateForUnit"),r.get)
                and read(UnitIsGameObject,r.alias)==true
        end
        if not valid or method(m,"GetParent")~=parent then hide();world.stage="native-owner-changed";return end
        if r.combat or r.screen or activeStyle=="arrow" then
            if not position(r,m,activeStyle,m.size,m.offset) then hide();return end
        end
        pcall(pulseGlow,m.art[activeStyle],clock())
    end
end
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
            if enabled() and inWorld then syncUpdate(true,false) end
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
    for _,m in pairs({world=marker,screen=combatMarker,preview=livePreview})do
        if m.art and m.art[key] then paint(m.art[key],key) end
    end
    updateLivePreview()
    return true
end
function AT.RefreshGathererAppearance()
    updateLivePreview();if watch then evaluate() end
end
-- A stored opt-in is not proof that the native feed is still on. Surface
-- a preserved manual off or a refused attempt so the next click is Enable.
function cvars.feedBlocked()
    if not enabled() or not inWorld or lueurConflict() then return false end
    local spec=cvars.objectFeedSpec
    return (nativePreference(spec) or cvars.objectAttempted or AT.db.gathererObjectFeedSawNative==true
        or type(AT.db.gathererCVarRestore)=="table" and AT.db.gathererCVarRestore[spec[1]])
        and cget(spec[1])=="0"
end
-- The preference controls only our lease. Neither an opt-in nor an
-- external provider proves that the native object feed is actually on.
function AT.GetGathererFeedChoice()
    return cvars.objectOpted()==true and not cvars.feedBlocked()
end
function AT.GetGathererFeedStatus()
    if not enabled() or not inWorld then return "Gatherer inactive",false end
    local provider=C_CVar
    if not ordinary(provider) or type(provider)~="table" then return "Native feed unverified",false end
    local loaded=skillField(provider,"AreCVarsLoaded")
    local getter=skillField(provider,"GetCVar")
    if type(getter)~="function" or read(loaded)~=true then return "Native feed unverified",false end
    local interact=read(getter,"SoftTargetInteract")
    local icon=read(getter,"SoftTargetIconGameObject")
    if not ordinary(C_CVar) or provider~=C_CVar or getter~=skillField(provider,"GetCVar") then return "Native feed unverified",false end
    local external=lueurState()
    if interact==nil or icon==nil then return "Native feed unverified",false end
    if interact=="0" or interact==0 then return "Enable Interact in WoW",false end
    if interact~=3 and interact~="3" then return "Check WoW Interact mode",false end
    if icon==0 or icon=="0" then
        if external==nil then return "Feed off - owner unknown",false end
        return external and "Feed off - check Lueur" or "Native object feed off",false
    end
    if icon~=1 and icon~="1" then return "Native feed unverified",false end
    return external~=false and "Feed on - existing plates only" or "Native object feed on",true
end
function AT.GetGathererObjectFeed()
    local _,ready=AT.GetGathererFeedStatus()
    return cvars.objectOpted()==true and ready
end
function AT.SetGathererObjectFeed(value)
    if not AT.db or type(value)~="boolean" then return end
    local rearm=value and cvars.feedBlocked()
    if (cvars.objectOpted()==true)==value and not rearm then return end
    if rearm then
        -- The native value is already back to zero. A stale lease must not
        -- consume the explicit click as a second observation of manual off.
        local ledger=AT.db.gathererCVarRestore
        if type(ledger)=="table" then ledger[cvars.objectFeedSpec[1]]=nil end
    end
    cvars.feedDeferrals=0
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
    if value and enabled() and inWorld and not lueurConflict() then
        if cget("SoftTargetInteract")=="0" then
            notify("Gatherer needs native Interact enabled. Your Interact setting was left unchanged.")
        elseif cvars.feedBlocked() and outOfCombat() then
            notify("The native object feed is still off. You can retry Enable in Gatherer.")
        end
    end
end
function AT.RefreshGatherer(reset)
    if not watch or not AT.db then return end
    professionDirty=true;cvars.objectRestoreAttempted=false
    if not enabled() then cvars.objectAttempted=false;cvars.feedDeferrals=0 end
    if reset then
        sessionPaused=false;pausedNotice=false;initialRetry=false;restorePendingNotice=false;pendingRestore=false
        recoveryCount,recoveryAt,recoveryWindow=0,0,0
        retryDormant,retryHadUnready,retryBaseline=false,false,nil
        cursorIDAttempts,cursorIDRetryAt=0,0;probeRetryAt=nil
    end
    hide()
    if not enabled() then
        -- Toggling the option does not replay native ADD. Keep only bounded
        -- tokens from positive object events, never a host, GUID or permission.
        -- Reuse the world-entry proof on enable. REMOVED and LEAVING_WORLD
        -- still retire these hints while the update script is stopped.
        for token,hint in pairs(world.units) do
            if not world.unitsOverflow and (hint==true or hint==arrivalHint) then
                world.units[token]=arrivalHint
            else
                forgetUnit(token)
            end
        end
        world.unitEpoch=world.unitEpoch+1;world.unitsOverflow=nil;world.direct=false;world.retired=nil
        syncUpdate(false,reset==true);restore();return
    end
    syncUpdate(true,reset==true)
    if lueurConflict() then
        -- Use only the native host already exposed. No foreign effect
        -- inspection, icon masking, setting ownership or native CVar write.
        evaluate();return
    end
    if sessionPaused and nativeAvailable() then sessionPaused=false end
    retryReadiness()
    if not sessionPaused then
        apply()
        if cvars.objectOpted() or cvars.objectAttempted then cvars.objectFeed() end
        evaluate()
    end
end
local function gathererDiagnostic()
    local key=AT.GetGathererStyle()
    local mode=not enabled() and "disabled" or not inWorld and "outside-world" or world.stage
    local preview=livePreview and livePreview.art and livePreview.art[key]
    local m=world.activeRoot or marker
    local art=m and m.art and m.art[key]
    local function showState(f)
        return f and (method(f,"IsVisible")==true and "visible" or "not-visible") or "not-created"
    end
    local msg=("NQT Gatherer %s %dpx offset %d; preview=%s; HUD=%s (%s); herb=%s ore=%s; Interact=%s ObjectIcon=%s; object feed=%s"):format(
        key,AT.GetGathererMarkerSize(),AT.GetGathererMarkerOffset(),showState(preview),mode,showState(art),
        learnedGathering.herbEvidence or "unchecked",learnedGathering.oreEvidence or "unchecked",
        cget("SoftTargetInteract") or "unreadable",cget("SoftTargetIconGameObject") or "unreadable",(AT.GetGathererFeedStatus()))
    if lueurConflict() then msg=msg.." (Lueur loaded/unknown; existing native feed only)" end
    if AT.Say then AT.Say(msg) elseif print then print(msg) end
end
function AT.InitGatherer()
    if watch then return end
    if type(SlashCmdList)=="table" then SLASH_NQTGATHERDIAG1="/nqtgatherdiag";SlashCmdList.NQTGATHERDIAG=gathererDiagnostic end
    watch=CreateFrame("Frame")
    watch:SetScript("OnEvent",function(_,event,unit,newTarget)
        if event=="CVAR_UPDATE" then
            if not changing and inWorld then observeNativeChoices(unit) end
            if not changing and not enabled() and AT.db and AT.db.gathererCVarRestore then restore() end
            if not changing and AT.RefreshGathererFeedStatus and ordinary(unit) and type(unit)=="string" then
                local key=unit:lower()
                if key=="softtargetinteract" or key=="softtargeticongameobject" then AT.RefreshGathererFeedStatus() end
            end
            return
        elseif event=="PLAYER_LOGOUT" then clearUpdateRetry();hide();restore();return
        elseif event=="PLAYER_LEAVING_WORLD" then
            world.serial=world.serial+1;world.units={};world.count=0;world.waiting=0;world.unitEpoch=world.unitEpoch+1;world.unitsOverflow=nil;world.direct=false;world.retired=nil
            inWorld=false;clearUpdateRetry();hide();return
        elseif event=="PLAYER_ENTERING_WORLD" then
            inWorld=true;world.serial=world.serial+1;world.unitEpoch=world.unitEpoch+1;world.direct=false
            -- LEAVING_WORLD already dropped the previous world. Revalidate
            -- current ADDs as cold hints (exact GUID + positive UnitIsUnit,
            -- restricted-token checks and fresh public mapping in resolve).
            for token,hint in pairs(world.units) do
                if hint==true then world.units[token]=arrivalHint end
            end
            AT.RefreshGatherer();return
        elseif event=="PLAYER_REGEN_ENABLED" or event=="INPUT_DEVICE_INTERFACE_TRANSITION" then AT.RefreshGatherer();return
        elseif event=="PLAYER_REGEN_DISABLED" then world.serial=world.serial+1;hide();evaluate();return
        elseif event=="SKILL_LINES_CHANGED" or event=="SPELLS_CHANGED" then professionDirty=true
        elseif event=="PLAYER_SOFT_INTERACT_CHANGED" then
            -- Only ordinary GameObject-to-GameObject transitions with the
            -- same outgoing owner may veto stale alias data. Never inspect
            -- restricted GUIDs. A subsequent event supersedes this veto.
            local lease=world.direct
            if lease then
                local outgoing=lease.awaiting or lease.guid
                lease.awaiting,lease.lagged=nil,nil
                if type(canaccessvalue)=="function" and ordinary(unit) and ordinary(newTarget) then
                    local ok,matched=pcall(function()
                        if canaccessvalue(unit) and canaccessvalue(newTarget)
                            and objectID(unit) and objectID(newTarget) then
                            return unit==outgoing and unit~=newTarget
                        end
                        return false
                    end)
                    if ok and matched and world.direct==lease then lease.awaiting=newTarget end
                end
            end
            world.focusEpoch=world.focusEpoch+1;world.serial=world.serial+1;hide()
        elseif event=="NAME_PLATE_UNIT_ADDED" and ordinary(unit) and type(unit)=="string" and unit:match("^nameplate%d+$") then
            local object,objectOK=identityValue(UnitIsGameObject,unit)
            local retired=world.retired
            if retired and retired.rebound==unit then retired.rebound=nil;retired.awaitGUID=nil end
            if objectOK and object==true then
                if retired and retired.token==unit then
                    local api=C_NamePlate;local get=skillField(api,"GetNamePlateForUnit")
                    if type(get)=="function" and read(get,unit,false)==retired.plate then world.retired=nil end
                elseif retired and retired.guid and enabled() and inWorld then
                    local epoch=world.unitEpoch
                    local api=C_NamePlate;local get=skillField(api,"GetNamePlateForUnit")
                    if type(get)=="function" and inquiry(api,get,unit)==retired.plate then
                        local hint=pendingObject(unit)
                        -- The returning token's GUID may still be ordinary nil.
                        -- A positive, comparable alias on this same plate can
                        -- identify the ADD. newReceipt still requires both live
                        -- GUIDs to match before it releases the removal guard.
                        local matched=hint==retired.guid
                        local awaitGUID=false
                        if hint=="" and type(canaccessvalue)=="function" and read(canaccessvalue,unit)==true
                            and host(retired.plate) and pendingReadable(unit)
                            and read(UnitIsGameObject,SOFT)==true then
                            local mapped,available=inquiry(api,get,SOFT)
                            if mapped==retired.plate
                                and read(UnitIsUnit,SOFT,unit)==true and world.retired==retired and world.unitEpoch==epoch then
                                local focus=pendingObject(SOFT)
                                -- A fresh ADD can identify the same current pair before
                                -- either GUID is available. Remember only its token.
                                -- Require the retired GUID on BOTH readers at repaint.
                                awaitGUID=focus=="" and rawequal(nativeTokenOf(retired.plate),unit)
                                    and read(UnitIsInInteractRange,SOFT)==true and read(UnitIsInInteractRange,unit)==true
                                matched=focus==retired.guid or awaitGUID
                            elseif available and not mapped and world.direct and world.direct.direct==false
                                and world.direct.guid==retired.guid and world.direct.focusEpoch==world.focusEpoch
                                and pendingObject(SOFT)==retired.guid and rawequal(nativeTokenOf(retired.plate),unit)
                                and read(UnitIsInInteractRange,SOFT)==true and read(UnitIsInInteractRange,unit)==true
                                and read(UnitIsUnit,SOFT,unit)==true then
                                -- A token-only plate can return before its new token has a GUID.
                                -- Keep only the ADD hint. Reprove both GUIDs and ranges at paint.
                                matched,awaitGUID=true,true
                            end
                        end
                        if matched and world.retired==retired and world.unitEpoch==epoch then
                            retired.awaitGUID=awaitGUID
                            retired.rebound,retired.api,retired.reader=unit,api,get
                        end
                    end
                end
                world.unitEpoch=world.unitEpoch+1
                if not world.units[unit] then
                    if world.count-world.waiting<128 then world.units[unit]=true;world.count=world.count+1
                    else world.unitsOverflow=true end
                elseif world.units[unit]~="" then world.units[unit]=true
                else
                    if world.count-world.waiting>=128 then world.unitsOverflow=true
                    else world.waiting=world.waiting-1;world.units[unit]=true end
                end
            else
                -- A tracked native fallback token can be pooled into a
                -- non-object before the soft alias catches up. Retire
                -- only our exact old own-art receipt on that event; no
                -- native mutation and no guessed new identity.
                forgetUnit(unit)
                local epoch=world.unitEpoch
                local r=world.receipt
                if r and (r.unit==unit or r.nativeToken==unit or r.eventToken==unit) then
                    if objectOK and object==false then world.retired={plate=r.plate,token=unit,guid=r.guid} end
                    world.serial=world.serial+1;hide()
                end
                -- ADD can rebind an active token before its new object bit.
                -- Retire the prior graphic first. Keep this ADD as a pending
                -- hint only, subject to the same full fresh proof as cold ADD.
                if objectOK and object==false and epoch==world.unitEpoch and not world.units[unit] then
                    local hint=pendingObject(unit)
                    -- Reserve the 16 anonymous slots for unresolved GUIDs.
                    -- An exact GameObject GUID uses the 128 object slots even
                    -- while its bit is cold. Keep the hint (not true) so that
                    -- matching the full GUID and live alias is still mandatory.
                    if hint and epoch==world.unitEpoch and not world.units[unit] then
                        if hint=="" then
                            if world.waiting>=16 then return end
                            world.waiting=world.waiting+1
                        elseif world.count-world.waiting>=128 then return end
                        world.units[unit]=hint;world.count=world.count+1
                        world.unitEpoch=world.unitEpoch+1
                        -- A returning plate can have its new token and exact
                        -- GameObject GUID before its object bit becomes true.
                        -- Bind only the ADD hint. newReceipt still requires
                        -- a fresh object, alias, GUID, token and host match.
                        if retired and retired==world.retired and retired.token~=unit and hint==retired.guid then
                            local api=C_NamePlate;local get=skillField(api,"GetNamePlateForUnit")
                            local stamp=world.unitEpoch
                            if type(get)=="function" and inquiry(api,get,unit)==retired.plate
                                and world.retired==retired and world.unitEpoch==stamp then
                                retired.rebound,retired.api,retired.reader=unit,api,get
                            end
                        end
                    end
                end
                return
            end
        elseif event=="NAME_PLATE_UNIT_REMOVED" and ordinary(unit) and type(unit)=="string" and unit:match("^nameplate%d+$") then
            if world.retired and world.retired.rebound==unit then world.retired.rebound=nil end
            local prior=world.direct
            if not world.receipt and not world.retired and prior and prior.direct
                and prior.guid and prior.token and world.units[prior.token]
                and prior.focusEpoch==world.focusEpoch and rawequal(prior.api,C_NamePlate)
                and rawequal(prior.reader,skillField(prior.api,"GetNamePlateForUnit"))
                and type(canaccessvalue)=="function" then
                local ok,removed=pcall(function()
                    return canaccessvalue(unit) and unit==prior.token
                end)
                if ok and removed and world.direct==prior and not world.receipt and not world.retired then
                    world.retired={plate=prior.plate,token=prior.token,guid=prior.guid,directLease=prior}
                end
            end
            forgetUnit(unit)
            local r=world.receipt
            if r then
                local exact=r.unit==unit or r.nativeToken==unit or r.eventToken==unit
                if not exact and r.nativeToken==nil then
                    local removed,ok=inquiry(r.api,r.get,unit)
                    exact=ok and removed==r.plate
                end
                if exact then
                    world.retired={plate=r.plate,token=unit,guid=r.guid,
                        directLease=r.direct and r.alias==SOFT and r.nativeToken==unit and world.direct or nil}
                    world.serial=world.serial+1;hide();return
                elseif not current(r,false) then world.serial=world.serial+1;hide();return end
            end
            return
        elseif event=="UPDATE_MOUSEOVER_UNIT" then
            if updateReceipt(true) or not enabled() or not inWorld or sessionPaused and not lueurConflict() or hasInputStyle(1)
                or not hasGatheringInterest() or read(UnitIsGameObject,"mouseover")~=true
                or read(UnitIsInInteractRange,"mouseover")~=true then return end
            local api=C_NamePlate;local get=skillField(api,"GetNamePlateForUnit")
            if type(get)~="function" then return end
            local p,ok=inquiry(api,get,"mouseover");local g,gOK,name=fingerprint("mouseover")
            if not ok or not p or not gOK or not newReceipt(api,get,"mouseover","mouseover",p,g,name,true) then return end
        end
        if enabled() and inWorld then
            local armed=syncUpdate(true,false)
            if event~="UPDATE_MOUSEOVER_UNIT" or armed then evaluate() end
        else hide() end
    end)
    for _,event in ipairs({"PLAYER_SOFT_INTERACT_CHANGED","UPDATE_MOUSEOVER_UNIT","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT","INPUT_DEVICE_INTERFACE_TRANSITION","CVAR_UPDATE","SKILL_LINES_CHANGED","SPELLS_CHANGED"})do
        pcall(watch.RegisterEvent,watch,event)
    end
    AT.RefreshGatherer()
end
