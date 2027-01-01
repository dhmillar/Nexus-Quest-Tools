local _, AT = ...
-- In-world renderer replaced with Lueur 2.3.0 Glow.lua attachment/layer/animation lifecycle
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
local ownVisualWritable
local syncUpdate
local anchorIs,anchor
local livePreview
local samplePreviews={}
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
-- Reuse the accessor, never a native value. Look up the current member
-- inside each protected call, including on pooled plate and marker frames.
local function member(object,key) return object[key] end
local function method(obj,k,...)
    if not ordinary(obj) or not obj then return nil end
    local ok,fn=pcall(member,obj,k)
    if ok and ordinary(fn) then return read(fn,obj,...) end
end
local function skillField(row,key)
    if not ordinary(row) or type(row)~="table" then return nil end
    local ok,v=pcall(member,row,key)
    if ok and ordinary(v) then return v end
end
-- Lueur Classify.lua Trained: the learned tracking spell, primary
-- profession book, or learned skill row can each prove the profession.
-- Unlike the prior NQT chain, a not-yet-populated skill row does not mask
-- an independently positive player spellbook check.
local function positiveSkillRank(rank,cap)
    return type(rank)=="number" and rank>0 and rank<math.huge and rank%1==0
        and type(cap)=="number" and cap>=rank and cap<math.huge and cap%1==0
end
local function Trained(category)
    local ids=gatheringLines[category]
    if not ids then return false,"not-gathering" end
    local spellProvider,enum,playerSpell=C_SpellBook,Enum,IsPlayerSpell
    local book=skillField(spellProvider,"IsSpellKnown")
    local bank=skillField(skillField(enum,"SpellBookSpellBank"),"Player")
    for i=3,4 do
        if read(book,ids[i],bank)==true and ordinary(C_SpellBook) and rawequal(C_SpellBook,spellProvider)
            and rawequal(skillField(spellProvider,"IsSpellKnown"),book)
            and ordinary(Enum) and rawequal(Enum,enum)
            and skillField(skillField(enum,"SpellBookSpellBank"),"Player")==bank
            or read(playerSpell,ids[i])==true and ordinary(IsPlayerSpell) and rawequal(IsPlayerSpell,playerSpell) then
            return true,"tracking-spell"
        end
    end
    local professions,professionInfo=GetProfessions,GetProfessionInfo
    if type(professions)=="function" and type(professionInfo)=="function" then
        local ok,first,second=pcall(professions)
        if ok and ordinary(first) and ordinary(second) then
            for _,index in pairs({first=first,second=second}) do
                if type(index)=="number" and index>0 and index<math.huge and index%1==0 then
                    local got,_,_,rank,cap,_,_,line=pcall(professionInfo,index)
                    if got and ordinary(line) and ordinary(rank) and ordinary(cap)
                        and line==ids[1] and positiveSkillRank(rank,cap)
                        and rawequal(GetProfessions,professions) and rawequal(GetProfessionInfo,professionInfo) then return true,"profession-book" end
                end
            end
        end
    end
    local skillProvider=C_SkillInfo
    local skill=skillField(skillProvider,"GetSkillLineInfoByID")
    for i=1,2 do
        local row=read(skill,ids[i])
        if type(row)=="table" then
            local got,line,header,rank,cap=pcall(function()return row.skillID,row.isHeader,row.rank,row.maxRank end)
            if got and ordinary(line) and ordinary(header) and ordinary(rank) and ordinary(cap)
                and line==ids[i] and header==false and positiveSkillRank(rank,cap)
                and ordinary(C_SkillInfo) and rawequal(C_SkillInfo,skillProvider)
                and rawequal(skillField(skillProvider,"GetSkillLineInfoByID"),skill) then return true,"skill" end
        end
    end
    return false,"untrained-or-unavailable"
end
local function refreshProfessions()
    for kind in pairs(gatheringLines) do
        local trained,evidence=Trained(kind)
        learnedGathering[kind],learnedGathering[kind.."Evidence"]=trained,evidence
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
local function cvarGetter(provider)
 if not ordinary(provider) then return nil end
 local getter
 if provider~=nil then
    if type(provider)~="table" then return nil end
    local ok,value=pcall(member,provider,"GetCVar")
    if not ok or not ordinary(value) or value~=nil and type(value)~="function" then return nil end
    getter=value
 end
 getter=getter or GetCVar
 if ordinary(getter) and type(getter)=="function" then return getter end
end
local function cvarGetterCurrent(provider,getter)
    return ordinary(C_CVar) and rawequal(provider,C_CVar) and type(getter)=="function" and rawequal(cvarGetter(provider),getter)
end
local function sameCvarReceipt(a,b)
    return a and b and rawequal(a.provider,b.provider) and rawequal(a.getter,b.getter)
end
local function cgetReceipt(k)
    local provider=C_CVar;local getter=cvarGetter(provider)
    if not cvarGetterCurrent(provider,getter) then return nil end
    local value=read(getter,k)
    if not cvarGetterCurrent(provider,getter) then return nil end
    local current=type(value)=="string" and value or type(value)=="number" and tostring(value) or nil
    if current then return current,{provider=provider,getter=getter} end
end
local function cset(k,v,gate,receipt)
    if not outOfCombat() or type(v)~="string" then return false end
    local native
    local provider=C_CVar
    local getter=cvarGetter(provider)
    if not cvarGetterCurrent(provider,getter) or receipt and (not rawequal(provider,receipt.provider) or not rawequal(getter,receipt.getter)) then return false,false end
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
    if not cvarGetterCurrent(provider,getter) then return false,false end
    if lueurConflict() or not ordinary(C_CVar) or not rawequal(C_CVar,provider) or not outOfCombat() then return false,false end
    if current then nowSetter=skillField(provider,"SetCVar") else nowSetter=SetCVar end
    if not ordinary(nowSetter) or not rawequal(nowSetter,f) or not cvarGetterCurrent(provider,getter) then return false,false end
    changing=true
    local ok,result=pcall(f,k,v)
    changing=false
    -- Current native C_CVar.SetCVar documents a non-nullable success
    -- boolean. A legacy global setter can legitimately be void. Readback
    -- alone is not authority to own an explicitly rejected change.
    local accepted=ok and ordinary(result) and (current and result==true or not current and result~=false)
    local actual
    if accepted and cvarGetterCurrent(provider,getter) then
        local value=read(getter,k)
        if cvarGetterCurrent(provider,getter) then actual=type(value)=="string" and value or type(value)=="number" and tostring(value) or nil end
    end
    return accepted and sameValue(actual,v),accepted,actual
end
-- CVar changes are opt-in and transactional. Restore only a value this
-- session owns and that has not since been changed by the game/player/addon.
-- A saved ledger permits repair after a crash without forcing stale values.
local cvars = {
    {"SoftTargetInteract","3"},
    {"SoftTargetInteractRange","15",true,optional=true,clamp=true},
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
cvars.managedKeys={}
for _,spec in ipairs(cvars) do cvars.managedKeys[spec[1]:lower()]=true end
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
    if cvars.objectOpted() then cvars.rearmFeedOptions() else cvars.restoreFeedOptions() end
    local spec=cvars.objectFeedSpec
    local k=spec[1]
    local ledger=AT.db and AT.db.gathererCVarRestore
    local row=type(ledger)=="table" and ledger[k]
    if not cvars.objectOpted() and not row and not cvars.hasFeedOptionLease() then return end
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
            local current,receipt=cgetReceipt(k)
            if not sameCvarReceipt(receipt,{provider=provider,getter=getter}) then return end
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
                    end,receipt) then ledger[k]=nil end
            end
            if not ledger[k] then
                cvars.objectAttempted=false;cvars.objectRestoreAttempted=false
                cvarNote(spec,"not-managed",cget(k),true)
            end
        end
        return
    end
    local profile=AT.db
    local current,receipt=cgetReceipt(k)
    if not sameCvarReceipt(receipt,{provider=provider,getter=getter}) then return end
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
    end,receipt)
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
function cvars.feedLimits()
 local limits,actionable={},{};local provider=C_CVar
 if not ordinary(provider) or type(provider)~="table" then return limits,actionable,true end
 local getter=skillField(provider,"GetCVar");if type(getter)~="function" or read(skillField(provider,"AreCVarsLoaded"))~=true then return limits,actionable,true end
 local unknown=false;local ledger=AT.db and AT.db.gathererCVarRestore
 for _,spec in ipairs(cvars) do local k=spec[1]
  if k=="SoftTargetInteractRange" or k=="SoftTargetInteractArc" or k=="SoftTargetInteractOnlyInRange" or k=="nameplateGameObjectMaxDistance" then
   local v=read(getter,k);local current=type(v)=="string" and v or type(v)=="number" and tostring(v) or nil;local n=tonumber(current)
   if not n or n~=n or n<0 or n>=math.huge then unknown=true else
    local limited=k=="SoftTargetInteractRange" and n<15 or k=="SoftTargetInteractArc" and n<2 or k=="SoftTargetInteractOnlyInRange" and n==1 or k=="nameplateGameObjectMaxDistance" and n<15
    if limited then local row=type(ledger)=="table" and ledger[k];local note=cvarNotes[k]
     local clamped=spec.clamp and ((type(row)=="table" and sameValue(row.applied,current) and cvarClamp(spec,current)) or note and note.state=="native-clamped" and sameValue(note.value,current))
     local r={spec=spec,value=current};limits[k]=r;if not clamped then actionable[k]=r end
    end
   end
  end
 end
 if not ordinary(C_CVar) or not rawequal(C_CVar,provider) or not rawequal(skillField(provider,"GetCVar"),getter) then return {},{},true end
 return limits,actionable,unknown
end
-- Migration only: older NQT versions acquired this native NPC setting.
-- Never acquire it again; exact recorded 0->1 receipt may be rolled back.
function cvars.ownedRetiredNpcLease(spec,row)
    return spec[1]=="SoftTargetNameplateInteract" and spec.retired==true and type(row)=="table" and row.original=="0" and row.applied=="1"
end
function cvars.hasFeedOptionLease()
 local ledger=AT.db and AT.db.gathererCVarRestore
 for _,spec in ipairs(cvars) do
  local row=type(ledger)=="table" and ledger[spec[1]]
  if type(row)=="table" and type(row.original)=="string" and type(row.applied)=="string" and (not spec.retired or spec==cvars.objectFeedSpec or cvars.ownedRetiredNpcLease(spec,row)) then return true end
 end
 return false
end
function cvars.rearmFeedOptions()
 local req=cvars.feedOptionRequest;if not req then return end
 if req.profile~=AT.db or not enabled() or not inWorld or not cvars.objectOpted() or lueurConflict() then cvars.feedOptionRequest=nil;return end
 if not started or not outOfCombat() or not hasInputStyle(0) or read(skillField(C_CVar,"AreCVarsLoaded"))~=true then return end
 cvars.feedOptionRequest=nil
 for k,r in pairs(req.rows) do
  if req.profile~=AT.db or lueurConflict() or not enabled() or not inWorld or not cvars.objectOpted() then return end
  local spec=r.spec;local current,receipt=cgetReceipt(k)
  local ledger=req.profile.gathererCVarRestore
  local acquired=type(ledger)=="table" and ledger[k]
  if current and type(acquired)=="table" and type(acquired.original)=="string" and type(acquired.applied)=="string"
      and sameValue(acquired.original,r.value) and sameValue(acquired.applied,current) and not nativePreference(spec) then
   -- Startup apply completed this exact requested key; preserve its reversible receipt.
  elseif current and sameValue(current,r.value) then
   local previousPreference=nativePreference(spec)
   local applied,accepted,actual=cset(k,spec[2],function()return req.profile==AT.db and enabled() and inWorld and cvars.objectOpted() and not lueurConflict() and sameValue(cget(k),current) end,receipt)
   if accepted and (applied or cvarClamp(spec,actual)) then
    local profile=req.profile;local choices=profile.gathererNativePreferences;if type(choices)=="table" then choices[k]=nil end
    if not sameValue(current,actual) then profile.gathererCVarRestore=type(profile.gathererCVarRestore)=="table" and profile.gathererCVarRestore or {};profile.gathererCVarRestore[k]={original=current,applied=actual,feedLease=true,feedLeaseOriginalPreference=previousPreference} end
    if profile==AT.db then cvarNote(spec,applied and "owned" or "native-clamped",actual,false) end
   elseif req.profile==AT.db then
    if actual and not sameValue(actual,current) and not cvarDesired(spec,actual) then preservePreference(spec,actual) else cvarNote(spec,"optional-refused",current,true) end
   end
  elseif current then preservePreference(spec,current) end
 end
end
function cvars.restoreFeedOptions()
 local profile=AT.db;local ledger=profile and profile.gathererCVarRestore
 if type(ledger)~="table" or not outOfCombat() or not hasInputStyle(0) or lueurConflict() or read(skillField(C_CVar,"AreCVarsLoaded"))~=true then return end
 cvars.feedRestoreAttempted=cvars.feedRestoreAttempted or {}
 for _,spec in ipairs(cvars) do local k=spec[1];local row=ledger[k]
  if type(row)=="table" and (not spec.retired or cvars.ownedRetiredNpcLease(spec,row)) and type(row.original)=="string" and type(row.applied)=="string" then
   if nativePreference(spec) or not (sameValue(row.applied,spec[2]) or cvarClamp(spec,row.applied)) then ledger[k]=nil
   else
    local current,receipt=cgetReceipt(k)
    if profile~=AT.db or profile.gathererCVarRestore~=ledger or ledger[k]~=row then return end
    if current and not sameValue(current,row.applied) then preservePreference(spec,current)
    elseif current and not cvars.feedRestoreAttempted[k] then
     cvars.feedRestoreAttempted[k]=true
     if cset(k,row.original,function()return profile==AT.db and not cvars.objectOpted() and ledger==AT.db.gathererCVarRestore and ledger[k]==row and sameValue(cget(k),row.applied) and not nativePreference(spec) end,receipt) and profile==AT.db then preservePreference(spec,row.original) end
    end
   end
  end
 end
end
local function restore()
    if not AT.db or type(AT.db.gathererCVarRestore)~="table" then started=false;observingNative=false;return true end
    if not outOfCombat() or lueurConflict() or not hasInputStyle(0) then return false end
    if C_CVar and C_CVar.AreCVarsLoaded and read(C_CVar.AreCVarsLoaded)~=true then return false end
    local profile=AT.db;local ledger=profile.gathererCVarRestore
    for _,spec in ipairs(cvars) do
        if lueurConflict() or AT.db~=profile or profile.gathererCVarRestore~=ledger then return false end
        local k=spec[1]; local row=ledger[k]
        if type(row)=="table" and type(row.original)=="string" and type(row.applied)=="string" then
            local curr,receipt=cgetReceipt(k)
            if lueurConflict() or AT.db~=profile or profile.gathererCVarRestore~=ledger or ledger[k]~=row then return false end
            if nativePreference(spec) or spec[1]=="SoftTargetNameplateInteract" and not cvars.ownedRetiredNpcLease(spec,row) or not (sameValue(row.applied,spec[2]) or not spec.retired and cvarClamp(spec,row.applied)) then ledger[k]=nil
            elseif curr and not sameValue(curr,row.applied) then
                -- An original-value reversion is indistinguishable from a
                -- deliberate user toggle. Never reacquire that key.
                preservePreference(spec,curr)
            elseif curr and (sameValue(curr,row.original) or cset(k,row.original,function()
                return AT.db==profile and profile.gathererCVarRestore==ledger and ledger[k]==row and not nativePreference(spec) and sameValue(cget(k),curr)
            end,receipt)) then
                if row.feedLease==true and row.feedLeaseOriginalPreference==true then preservePreference(spec,row.original) else ledger[k]=nil end
            end
        else ledger[k]=nil end
    end
    if next(ledger)==nil then AT.db.gathererCVarRestore=nil;started=false;observingNative=false;return true end
    return false
end
local function nativeAvailable()
    return UIParent and type(UIParent.CreateTexture)=="function" and type(SetUnitCursorTexture)=="function"
        and type(UnitIsGameObject)=="function" and C_NamePlate and type(C_NamePlate.GetNamePlateForUnit)=="function"
end
local startupLeaseAt
local startupRestores, startupRetried = {}, {}
local function apply()
    if started then return true end
    if not enabled() or not inWorld or lueurConflict() then return false end
    if not cvars.objectOpted() then
        started=true;initialRetry=false;pendingRestore=false;observingNative=true
        retryDormant,retryHadUnready,retryBaseline=false,false,nil;return true
    end
    if not outOfCombat() or hasInputStyle(1) then return false end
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
    local profile=AT.db
    retryBaseline=retryBaseline or {}
    for _,spec in ipairs(cvars) do
        if lueurConflict() then return false end
        local k=spec[1]
        if spec.retired then
            if not cvarNotes[k] then cvarNote(spec,"not-managed",cget(k),true) end
        elseif nativePreference(spec) then
            cvarNote(spec,"native-choice",cget(k),true)
        elseif not cvars.skipped(spec) then
            local current,receipt=cgetReceipt(k)
            if lueurConflict() or AT.db~=profile then return false end
            -- Lueur enables the game's own Interact input on an explicit
            -- object-feed opt-in. Do not confuse a cold/default zero with
            -- a later user change; an existing nativePreference still wins.
            if k=="SoftTargetInteract" and sameValue(current,"0") and AT.db.gathererObjectFeed~=true then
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
                    if not cvarDesired(spec,current) then plan[#plan+1]={spec,current,receipt}
                    else cvarNote(spec,"native-ready",current) end
                end
            end
        end
    end
    if AT.db~=profile then return false end
    profile.gathererCVarRestore=type(ledger)=="table" and ledger or {}
    local ownedLedger=profile.gathererCVarRestore
    for _,row in ipairs(plan) do
        if lueurConflict() or AT.db~=profile or profile.gathererCVarRestore~=ownedLedger then return false end
        local spec,original,plannedReceipt=row[1],row[2],row[3]
        local k,desired=spec[1],spec[2]
        -- A setter can synchronously deliver another addon's CVar change.
        -- Re-read the actual ordinary baseline before acquiring this key.
        local current,receipt=cgetReceipt(k)
        if lueurConflict() or AT.db~=profile or profile.gathererCVarRestore~=ownedLedger then return false end
        local applied,accepted,actual
        if nativePreference(spec) then
            cvarNote(spec,"native-choice",current,true)
            applied=true
        elseif sameValue(current,original) and sameCvarReceipt(receipt,plannedReceipt) then
            applied,accepted,actual=cset(k,desired,function()
                return AT.db==profile and profile.gathererCVarRestore==ownedLedger and not nativePreference(spec) and sameValue(cget(k),current)
            end,receipt)
        elseif cvarDesired(spec,current) then
            cvarNote(spec,"native-ready",current)
            applied=true -- another owner already supplied the value; no lease
        else
            if current then preservePreference(spec,current);applied=true
            else cvarNote(spec,spec.optional and "optional-changed" or "essential-changed",current,spec.optional) end
        end
        local externalConflict=lueurConflict()
        if AT.db~=profile or profile.gathererCVarRestore~=ownedLedger then return false end
        if accepted and (applied or cvarClamp(spec,actual)) and not nativePreference(spec) then
            -- Exact accepted ordinary readback is the lease, including
            -- a lower engine-bounded numeric range. A native no-op never
            -- earns ownership of the user's pre-existing value.
            if not sameValue(original,actual) then
                ownedLedger[k]={original=original,applied=actual}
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
    if startupLeaseAt==nil then startupLeaseAt=read(GetTime) end
    for _,spec in ipairs(cvars)do if nativePreference(spec) then observingNative=true;break end end
    retryDormant,retryHadUnready,retryBaseline=false,false,nil
    return true
end
-- The user's changed native value can equal our original value.
-- Detect it both on the ordinary native event and on the existing
-- bounded readback, including the observation-only state.
-- Lueur CVars.lua documents Plater's startup RestoreProfileCVars write.
-- A positively identified startup profile echo is not a player toggle.
-- Never retry unknown/manual writes, repeated conflicts or secret values.
local function platerStartupEcho()
    local t=read(GetTime)
    if type(t)~="number" or type(startupLeaseAt)~="number" or t-startupLeaseAt>5 or t<startupLeaseAt then return false end
    local stack=read(debugstack,2)
    if type(stack)~="string" then return false end
    -- Require both the exact addon's path and the documented restore function
    -- in the synchronous event stack, not just a general Plater call.
    return stack:match("[Aa]dd[Oo]ns[/\\]Plater[/\\]")~=nil and stack:find("RestoreProfileCVars",1,true)~=nil
end
local function settleStartupRestores()
    local todo=startupRestores; startupRestores={}
    for k,pending in pairs(todo) do
        local spec,row,baseline=pending.spec,pending.row,pending.value
        local ledger=AT.db and AT.db.gathererCVarRestore
        local current,receipt=cgetReceipt(k)
        if type(ledger)=="table" and ledger[k]==row and current==baseline then
            if enabled() and inWorld and AT.db.gathererObjectFeed==true and not lueurConflict()
                and not nativePreference(spec) and outOfCombat() and hasInputStyle(0) and not startupRetried[k] and sameCvarReceipt(receipt,pending.receipt) then
                startupRetried[k]=true
                local ok=cset(k,row.applied,function()
                    return ledger==AT.db.gathererCVarRestore and ledger[k]==row
                        and not nativePreference(spec) and cget(k)==baseline
                end,receipt)
                if not ok then
                    local v=cget(k)
                    if v and not sameValue(v,row.applied) then preservePreference(spec,v) end
                end
            elseif not sameValue(current,row.applied) then preservePreference(spec,current) end
        end
    end
end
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
            local current,receipt=cgetReceipt(k)
            if current then
                local eligible = AT.db.gathererObjectFeed==true and type(row)=="table"
                    and (spec==cvars[1] or spec==cvars.objectFeedSpec)
                    and not nativePreference(spec) and not startupRetried[k]
                    and not sameValue(current,row.applied)
                if event and eligible and not startupRestores[k] and platerStartupEcho() then
                    startupRestores[k]={spec=spec,row=row,value=current,receipt=receipt}
                elseif not event and startupRestores[k] and eligible and startupRestores[k].value==current then
                    -- Wait for next normal update, outside the setter/event.
                else
                if event then startupRestores[k]=nil end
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
    if not cvars.objectOpted() then initialRetry=false;return end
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
-- Lueur 2.3.0 Classify.lua: actual MIT cursor classifier (see license above).
local SafeCall,IsSecret=read,function(v)return not ordinary(v)end
local CURSOR_CATEGORY = {
	Mine = "ore",
	GatherHerbs = "herb",
	Quest = "quest", QuestRepeatable = "quest", QuestTurnIn = "quest", QuestInteract = "quest",
	CampaignQuest = "quest", CampaignQuestTurnIn = "quest", LegendaryQuest = "quest", LegendaryQuestTurnIn = "quest",
	Important = "quest", ImportantTurnIn = "quest", Recurring = "quest", Recurringturnin = "quest",
	Wrapper = "quest", Wrapperturnin = "quest",
	PickLock = "chest", LootAll = "chest", Pickup = "chest",
	Fishing = "bobber", FishingCursor = "bobber",
	Interact = "other", GamepadInteract = "other", Inspect = "other",
	Mail = "service", Speak = "service", Buy = "service", Trainer = "service", Taxi = "service", Innkeeper = "service",
	Repair = "service", RepairNPC = "service", Stablemaster = "service",
}

local cursorLookup = {}      -- fileID -> { catégorie, grisé }

local cursorLookupAttempts,cursorLookupAt=0,0
local cursorLookupProvider
local function BuildCursorLookup()
    cursorLookupAttempts=cursorLookupAttempts+1;cursorLookupAt=read(GetTime) or 0
    local provider=GetFileIDFromPath
    cursorLookupProvider=ordinary(provider) and type(provider)=="function" and provider or nil
    cursorLookup={}
    if not cursorLookupProvider then return end
    local fresh={}
	for name, category in pairs(CURSOR_CATEGORY) do
		for _, prefix in ipairs({ "", "Unable" }) do
			local path = "Interface\\Cursor\\" .. prefix .. name
            local id=SafeCall(provider,path)
            if type(id)~="number" or id<=0 or id>=math.huge or id%1~=0 then
                id=SafeCall(provider,path..".blp")
            end
            if type(id)=="number" and id>0 and id<math.huge and id%1==0 then
                local old=fresh[id]
                if old and (old.ambiguous or old[1]~=category) then fresh[id]={ambiguous=true}
                elseif old then old[2]=old[2] or prefix~=""
                else fresh[id]={category,prefix~="",name:lower()} end
            end
		end
	end
    if ordinary(GetFileIDFromPath) and rawequal(GetFileIDFromPath,provider) then cursorLookup=fresh end
end

-- Au chargement des réglages : la texture de lecture et la table des curseurs
local function PrepareCursors()
	if probe then return true end
    probe = method(UIParent,"CreateTexture",nil,"BACKGROUND")
    if not probe then return false end
    local ok=pcall(probe.Hide,probe)
    if not ok then probe=nil;return false end
	BuildCursorLookup()
    return true
end

local CURSOR_KEYWORDS = {
	{ "gather",    "herb" },
	{ "mine",      "ore" },
	{ "quest",     "quest" },
	{ "important", "quest" },  -- les quêtes que le jeu distingue ont leur curseur, sans le mot « quest »
	{ "recurring", "quest" },
	{ "wrapper",   "quest" },
	{ "lootall",   "chest" },
	{ "pickup",    "chest" },
	{ "picklock",  "chest" },
	{ "fishing",   "bobber" },
	{ "mail",      "service" },
	{ "speak",     "service" },
	{ "buy",       "service" },
	{ "trainer",   "service" },
	{ "taxi",      "service" },
	{ "innkeeper", "service" },
	{ "repair",    "service" },
	{ "stable",    "service" },
	{ "interact",  "other" },
	{ "inspect",   "other" },  -- la loupe : un écriteau, un livre
}

-- Renvoie la catégorie et l'indicateur "grisé" (variante Unable : interaction impossible
-- pour l'instant) lus dans un nom de curseur, et le mot qui l'a reconnu
local function ReadCursorName(name)
	if type(name) ~= "string" then return nil end
	name = name:lower()
	local blocked = name:find("unable", 1, true) ~= nil
	for _, entry in ipairs(CURSOR_KEYWORDS) do
		if name:find(entry[1], 1, true) then return entry[2], blocked, entry[1] end
	end
	return nil, blocked
end

-- Renvoie : l'objet a-t-il une icône de curseur, sa catégorie, grisée ou non, le nom brut du
-- curseur (pour le debug) et le mot qui l'a reconnu ("inspect" : la loupe d'un livre, d'un écriteau).
-- Le cinquième argument, preferGamepadIcon (UnitDocumentation, build 1.60.1.71139), est donné faux :
-- en interface manette, c'est le curseur qu'il faut lire, pas l'image d'un bouton.
local function ReadCursor(unit)
	if not PrepareCursors() then return false end
    -- Lueur uses the successful native cursor assignment itself as the
    -- receipt. On a refusal do not inspect the old texture at all.
    local currentProbe,setter=probe,SetUnitCursorTexture
    if not ordinary(setter) or type(setter)~="function" or not ordinary(currentProbe)
        or SafeCall(setter,currentProbe,unit,nil,true,false)~=true
        or not rawequal(probe,currentProbe) or not rawequal(SetUnitCursorTexture,setter) then return false end
    -- The 71619 native texture contract exposes the assigned cursor via
    -- independent getters. Read only this ordinary addon-owned probe
    -- after the positive native assignment above; opaque/refused reads
    -- cannot qualify an object using a stale or ambient cursor.
    local function sameGetter(key,fn)
        local got,actual=pcall(member,currentProbe,key)
        return got and ordinary(actual) and rawequal(actual,fn)
    end
    local function cursorField(key,optional,allowOrdinaryRefusal)
        local got,fn=pcall(member,currentProbe,key)
        if not got or not ordinary(fn) then return nil,false end
        if fn==nil and optional then return nil,true end
        if type(fn)~="function" then return nil,false end
        local ok,value=pcall(fn,currentProbe)
        if not sameGetter(key,fn) or not rawequal(probe,currentProbe)
            or not rawequal(SetUnitCursorTexture,setter) then return nil,false end
        if not ok then
            if allowOrdinaryRefusal and ordinary(currentProbe) and method(currentProbe,"IsForbidden")==false
                and method(currentProbe,"CanBeAccessedInContext")==true then
                local gotProtect,protect=pcall(member,currentProbe,"IsProtected")
                if gotProtect and ordinary(protect) and (protect==nil or type(protect)=="function" and read(protect,currentProbe)==false) then
                    return nil,true,true,fn
                end
            end
            return nil,false
        end
        if not ordinary(value) then return nil,false end
        return value,true,nil,fn
    end
    local texture,textureKnown,_,textureGetter=cursorField("GetTexture")
    local atlas,atlasKnown,_,atlasGetter=cursorField("GetAtlas",true)
    if not textureKnown or not atlasKnown then return false end

    local path,pathKnown,pathRefused,pathGetter=cursorField("GetTextureFilePath",true,true)
    local fileID,idKnown,idRefused,idGetter=cursorField("GetTextureFileID",true,true)
    if not pathKnown or not idKnown then return false end
    local category,blocked,kind
    local function accept(c,b,k)
        if not c then return true end
        if category and category~=c then return false end
        category,blocked,kind=c,blocked or b,kind or k
        return true
    end
    local function acceptID(id)
        if type(id)~="number" or id<=0 or id>=math.huge or id%1~=0 then return true end
        local provider=GetFileIDFromPath
        local currentProvider=ordinary(provider) and type(provider)=="function" and provider or nil
        if not rawequal(cursorLookupProvider,currentProvider) then
            cursorLookup={};cursorLookupProvider=currentProvider;cursorLookupAttempts=0
        end
        if not currentProvider then return true end
        local file=cursorLookup[id]
        if not file then
            local now=read(GetTime)
            local delay=cursorLookupAttempts<3 and 1 or 30
            if type(now)=="number" and now-cursorLookupAt>=delay then BuildCursorLookup();file=cursorLookup[id] end
        end
        if not file or file.ambiguous then return true end
        return accept(file[1],file[2],select(3,ReadCursorName(file[3])))
    end
    if not accept(ReadCursorName(texture)) or not acceptID(texture) or not accept(ReadCursorName(atlas)) then return false end
    if (pathRefused or idRefused) and not category then return false end
    if not accept(ReadCursorName(path)) or not acceptID(fileID) then return false end
    -- A positive cursor receipt must still belong to this exact own
    -- probe, native assignment function, and all native result getters.
    if not sameGetter("GetTexture",textureGetter) or not sameGetter("GetAtlas",atlasGetter)
        or not sameGetter("GetTextureFilePath",pathGetter) or not sameGetter("GetTextureFileID",idGetter)
        or not rawequal(probe,currentProbe) or not rawequal(SetUnitCursorTexture,setter) then return false end
	return true, category, blocked or false, atlas or texture, kind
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
local function ownedContext(obj)
    if not ordinary(obj) or not obj then return false end
    local function flag(key,wanted)
        local ok,fn=pcall(member,obj,key)
        if not ok or not ordinary(fn) then return false end
        if fn==nil then return true end
        if type(fn)~="function" then return false end
        local got,v=pcall(fn,obj)
        return got and ordinary(v) and v==wanted
    end
    if not flag("CanBeAccessedInContext",true) or not flag("IsForbidden",false) then return false end
    if not outOfCombat() and not flag("IsProtected",false) then return false end
    return true
end
local function ownedWrite(obj,k,...)
    if not ownedContext(obj) then return false end
    local ok,fn=pcall(member,obj,k)
    if not ok or not ordinary(fn) or type(fn)~="function" then return false end
    local called,result=pcall(fn,obj,...)
    return called and ordinary(result) and result~=false
end
local function ownedObject(v)
    return ordinary(v) and (type(v)=="table" or type(v)=="userdata")
end
local function ownCreate(parent,methodName,...)
    if not ownedObject(parent) or not ownedContext(parent) then return nil end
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
    local ok,fn=pcall(member,obj,"GetPoint")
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
-- Lueur 2.3.0: direct-first target resolution (Classify.lua ResolveTarget),
-- NAME_PLATE_UNIT_ADDED / REMOVED and PLAYER_SOFT_INTERACT_CHANGED
-- lifecycle (Lueur.lua), and Attach / Present (Glow.lua).
-- NQT uses its own three styles. No native art is hidden, no interaction,
-- and no protected or forbidden plate access. A direct public lookup is
-- authoritative; no GUID, prior ADD event or interaction range gate.
local world={stage="idle",activeUnits={},count=0}
local function GetNamePlate(unit)
    local api=C_NamePlate
    local fn=skillField(api,"GetNamePlateForUnit")
    local p=read(fn,unit)
    if not ordinary(p) or p==nil or not rawequal(api,C_NamePlate)
        or not rawequal(fn,skillField(api,"GetNamePlateForUnit")) then return nil end
    return p
end
local function SoftTargetExists()
    local isUnit,isObject=SafeCall(UnitExists,SOFT),SafeCall(UnitIsGameObject,SOFT)
    if isUnit==true or isObject==true then return true,isUnit,isObject end
    if isUnit==false and isObject==false then return false,isUnit,isObject end
    return nil,isUnit,isObject
end
-- Direct-first. An independently exposed ordinary game-object
-- nameplate is a valid drawing host in its own right, not evidence of
-- alias identity. The public token comparator is optional and may
-- legitimately be unavailable in Forever.
-- The generic unit equality API is not authoritative for ordinary
-- game-object aliases. Only use an independently permitted exact GUID
-- receipt, never query an identity flagged secret or unavailable.
local function sameOrdinaryObject(a,b)
    if SafeCall(UnitIsGameObject,a)~=true or SafeCall(UnitIsGameObject,b)~=true then return nil end
    local provider=C_Secrets
    local secret=skillField(provider,"ShouldUnitIdentityBeSecret")
    local guid=UnitGUID
    local function ordinaryObjectGUID(alias)
        if not ordinary(provider) or not rawequal(C_Secrets,provider)
            or not rawequal(skillField(provider,"ShouldUnitIdentityBeSecret"),secret)
            or not ordinary(guid) or not rawequal(UnitGUID,guid) or read(secret,alias)~=false
            or not rawequal(C_Secrets,provider) or not rawequal(skillField(provider,"ShouldUnitIdentityBeSecret"),secret)
            or not rawequal(UnitGUID,guid) then return nil end
        local value=read(guid,alias)
        if type(value)=="string" and value:match("^GameObject%-") and rawequal(C_Secrets,provider)
            and rawequal(skillField(provider,"ShouldUnitIdentityBeSecret"),secret)
            and rawequal(UnitGUID,guid) and read(secret,alias)==false then return value end
    end
    local first,second=ordinaryObjectGUID(a),ordinaryObjectGUID(b)
    if first==nil or second==nil or not rawequal(C_Secrets,provider)
        or not rawequal(skillField(provider,"ShouldUnitIdentityBeSecret"),secret)
        or not rawequal(UnitGUID,guid) or read(secret,a)~=false or read(secret,b)~=false then return nil end
    return first==second
end
-- The native comparator is permission-scoped. An ordinary positive
-- result only authorizes the exact current provider and comparator.
local function compareOrdinaryUnits(a,b)
    local provider=C_Secrets
    local permission=skillField(provider,"CanCompareUnitTokens")
    local comparator=UnitIsUnit
    if not ordinary(provider) or not ordinary(comparator) or type(comparator)~="function"
        or type(permission)~="function" or not rawequal(C_Secrets,provider)
        or not rawequal(skillField(provider,"CanCompareUnitTokens"),permission) or not rawequal(UnitIsUnit,comparator)
        or read(permission,a,b)~=true or not rawequal(C_Secrets,provider)
        or not rawequal(skillField(provider,"CanCompareUnitTokens"),permission) or not rawequal(UnitIsUnit,comparator) then return nil end
    local result=read(comparator,a,b)
    if type(result)=="boolean" and rawequal(C_Secrets,provider)
        and rawequal(skillField(provider,"CanCompareUnitTokens"),permission) and rawequal(UnitIsUnit,comparator) then return result end
end
local function sameSoftUnit(unit)
    local result=compareOrdinaryUnits(unit,SOFT)
    if result==false then return sameOrdinaryObject(unit,SOFT),true end
    if result==true then return true end
end
-- Keep the bounded observational roster for positive game objects and
-- not-yet-ready tokens, never confirmed ordinary NPCs. A positively
-- current object may displace an unproven observation when capacity is
-- reached; no hidden identity or intended marker is inferred.
function world.remember(unit,positive)
    if world.pendingDirect and world.pendingDirect[unit]=="retired" then return false end
    if positive and world.pendingDirectOverflow and not world.pendingDirectAdmitted[unit] then return false end
    if world.transitionRemoved and world.transitionRemoved[unit] then return false end
    if positive and world.transitionOverflow and not (world.transitionAdmitted and world.transitionAdmitted[unit]) then return false end
    local gameObject=positive and true or SafeCall(UnitIsGameObject,unit)
    if gameObject==false and SafeCall(UnitExists,unit)==true then
        if world.activeUnits[unit] then world.activeUnits[unit]=nil;world.count=world.count-1 end
        return false
    end
    if world.activeUnits[unit] then return true end
    if world.count>=128 and gameObject==true then
        for other in pairs(world.activeUnits) do
            if SafeCall(UnitIsGameObject,other)~=true then
                world.activeUnits[other]=nil;world.count=world.count-1;break
            end
        end
    end
    if world.count>=128 then return false end
    world.activeUnits[unit]=true;world.count=world.count+1
    return true
end
function world.recordNonObjectRecovery(u)
    local pending=world.pendingDirect
    if pending and pending[u] then return pending[u]=="observed" end
    if (world.pendingDirectCount or 0)<128 then
        world.pendingDirect=pending or {}
        world.pendingDirect[u]="observed"
        world.pendingDirectCount=(world.pendingDirectCount or 0)+1
        return true
    end
    if not world.pendingDirectOverflow then
        world.pendingDirectOverflow=true;world.pendingDirectAdmitted={};world.pendingDirectAdmittedCount=0
        for established in pairs(world.activeUnits) do
            if world.pendingDirect[established]~="retired" then
                world.pendingDirectAdmitted[established]=true
                world.pendingDirectAdmittedCount=world.pendingDirectAdmittedCount+1
            end
        end
    end
    return world.pendingDirectAdmitted and world.pendingDirectAdmitted[u]==true
end
function world.clearNativeNonObject(p,u)
    local rows=world.directNonObjects
    local prior=rows and rows[p]
    if not prior then return true end
    local epoch=world.epoch
    local api=C_NamePlate;local getter=skillField(api,"GetNamePlateForUnit")
    if type(u)~="string" or not u:match("^nameplate%d+$") or not world.validHost(p,u)
        or method(p,"IsVisible")~=true or method(p,"GetUnit")~=u
        or SafeCall(UnitIsGameObject,u)~=true or GetNamePlate(u)~=p or world.removalBlocks(p,u)
        or method(p,"GetUnit")~=u or GetNamePlate(u)~=p
        or world.epoch~=epoch or world.directNonObjects~=rows or rows[p]~=prior
        or not rawequal(C_NamePlate,api) or not rawequal(skillField(api,"GetNamePlateForUnit"),getter) then return false end
    -- Preserve the ordinary native observation until an actual owned
    -- marker takes over its removal receipt. A REMOVE while another
    -- object is selected can then retire it instead of resurrecting.
    if not world.remember(u,true) or world.epoch~=epoch or world.directNonObjects~=rows
        or rows[p]~=prior or not world.recordNonObjectRecovery(u) then return false end
    rows[p]={token=u,recovered=true}
    return true
end
function world.seedVisibleObjects()
    -- Completion is scoped to the ordinary provider/function that
    -- produced its receipt. A fresh soft event can rearm an exhausted
    -- nonpositive burst; no steady-state full census or burst without
    -- the existing cooldown.
    local api=C_NamePlate
    -- An opaque whole provider invalidates its former ordinary table
    -- proof even if that exact provider and getter later return.
    if not ordinary(api) then
        if world.censusProvider~=nil or world.censusGetter~=nil then
            world.censusGenerationPending=true
            world.censusProvider,world.censusGetter=nil,nil
            world.censusDone,world.censusPositive,world.censusAttempts,world.censusRearm=nil,nil,nil,nil
        end
        return
    end
    local getter=skillField(api,"GetNamePlates")
    local epoch=world.epoch
    if ordinary(api) and ordinary(getter) and
        (not rawequal(world.censusProvider,api) or not rawequal(world.censusGetter,getter)) then
        -- The former table proof cannot authorize a new getter while
        -- its bounded current census waits for the normal cooldown.
        if world.censusProvider~=nil or world.censusGetter~=nil then world.censusGenerationPending=true end
        world.censusProvider,world.censusGetter=api,getter
        world.censusDone,world.censusPositive,world.censusAttempts,world.censusRearm=nil,nil,nil,nil
    end
    local now=clock()
    if world.censusAt and (not now or now-world.censusAt<.5) then return end
    if world.censusDone then
        if not world.censusRearm then return end
        world.censusDone,world.censusAttempts,world.censusPositive,world.censusRearm=nil,nil,nil,nil
    end
    world.censusAt=now or 0
    world.censusAttempts=(world.censusAttempts or 0)+1
    if world.censusAttempts>=4 then world.censusDone=true end
    local plates=read(getter)
    if not rawequal(api,C_NamePlate) or not rawequal(getter,skillField(api,"GetNamePlates")) then
        world.censusGenerationPending=true;world.censusPositive=false;world.censusRearm=true;return
    end
    if not ordinary(plates) or type(plates)~="table" then return end
    -- Native GetNamePlates returns a table, not a promised dense array.
    -- The stock driver iterates its values. Keep our bounded observation.
    local examined,truncated=0,false
    for _,p in pairs(plates) do
        examined=examined+1
        if examined>128 then truncated=true;break end
        if world.validHost(p) and method(p,"IsVisible")==true then
            local u=method(p,"GetUnit")
            if type(u)=="string" and u:match("^nameplate%d+$") and SafeCall(UnitIsGameObject,u)==true
                and GetNamePlate(u)==p and world.validHost(p,u)
                and not (world.removed and world.removed.unit==u) then
                -- This is a new positive native token-to-frame receipt,
                -- not a guess based on the frame's former object.
                if world.remember(u,true) and not world.removalBlocks(p,u) then
                    if world.directNonObjects and world.directNonObjects[p] then world.clearNativeNonObject(p,u) end
                    world.censusDone,world.censusPositive=true,true
                    local pending=world.pendingRebind
                    if pending and pending.plate==p and pending.token==u then pending.added=true end
                end
            end
        end
    end
    -- A partial native table cannot prove a unique independent object.
    -- Keep the conservative receipt until a complete current census.
    if truncated then
        world.censusTruncated=true;world.censusPositive=false
    elseif epoch==world.epoch and rawequal(api,C_NamePlate)
        and rawequal(getter,skillField(api,"GetNamePlates")) then
        world.censusTruncated=nil;world.censusGenerationPending=nil
    else
        world.censusGenerationPending=true;world.censusPositive=false;world.censusRearm=true
    end
end
local function resolveTarget()
    world.borrowed=nil
    local exists,softUnit,softObject=SoftTargetExists()
    if exists==false then world.pendingSoft=nil;world.confirmedFallback=nil;world.hostReason="no-soft-target";return nil end
    if softObject~=true and softUnit==true then world.pendingSoft=nil;world.confirmedFallback=nil;world.hostReason="direct-non-object";return nil end
    local plate=GetNamePlate(SOFT)
    if plate and softObject==true then
        local pending=world.pendingRebind
        if pending and pending.plate==plate and not pending.added then world.seedVisibleObjects() end
        world.hostReason="direct";return SOFT,plate
    end
    if plate and softObject==nil and softUnit~=true and world.validHost(plate,SOFT) and method(plate,"IsVisible")==true then
        local provider=C_NamePlate;local getter=skillField(provider,"GetNamePlateForUnit")
        local u=method(plate,"GetUnit")
        local old=world.pendingSoft;local identity=world.directMismatch;local typed=world.directCursorMismatch
        if type(u)=="string" and u:match("^nameplate%d+$") and SafeCall(UnitIsGameObject,u)==true and GetNamePlate(u)==plate
            and world.validHost(plate,u) and method(plate,"GetUnit")==u and GetNamePlate(SOFT)==plate
            and rawequal(C_NamePlate,provider) and rawequal(skillField(provider,"GetNamePlateForUnit"),getter)
            and not (old and old.plate==plate and (old.unit==u or old.token==u) and old.negative)
            and not (identity and identity.plate==plate and identity.token==u)
            and not (typed and typed.plate==plate and typed.token==u)
            and world.remember(u,true) and not world.removalBlocks(plate,u) then
            world.borrowed={plate=plate,token=u,provider=provider,getter=getter}
            world.hostReason="direct-native-object";return u,plate
        end
    end
    world.hostReason="fallback-no-eligible-object"
    local selectionEpoch=world.epoch
    local validCount,rejectedCount=0,0
    world.seedVisibleObjects()
    local unit,chosenPlate,count,category,blocked
    local alias,aliasPlate,aliasCount,aliasCategory,aliasBlocked,confirmedToken
    count,aliasCount=0,0
    -- Lueur's event-owned fallback accepts an ordinary exposed object
    -- independently of a successful UnitIsUnit comparison. Narrow to
    -- positively classified eligible objects and prefer a positive alias.
    -- No hidden identity is inferred; ambiguity does not select a plate.
    for u in pairs(world.activeUnits) do
        if SafeCall(UnitIsGameObject,u)==true then
            -- A confirmed ordinary selection remains authoritative even
            -- when its native drawing host or eligible cursor is pending.
            -- Never substitute a different unknown-comparator object.
            local same,negative=sameSoftUnit(u)
            if same==true then aliasCount=aliasCount+1;confirmedToken=u end
            local p=GetNamePlate(u)
            if p and world.validHost(p,u) and method(p,"IsVisible")==true
                and not world.removalBlocks(p,u) then
                validCount=validCount+1
                local pending=world.pendingSoft
                local old=pending and pending.plate==p and (pending.unit==u or pending.token==u)
                if old and negative and same~=true then pending.negative=true end
                local blockedOld=old and pending.negative==true and same~=true
                if same==false then rejectedCount=rejectedCount+1 else
                    local k,b=world.classify(u)
                    if k then
                        count=count+1
                        if not blockedOld then unit,chosenPlate,category,blocked=u,p,k,b else rejectedCount=rejectedCount+1 end
                        if same==true then
                            alias,aliasPlate,aliasCategory,aliasBlocked=u,p,k,b
                        end
                    end
                end
            end
        elseif SafeCall(UnitIsGameObject,u)==false and SafeCall(UnitExists,u)==true then
            world.activeUnits[u]=nil;world.count=world.count-1
        end
    end
    if world.epoch~=selectionEpoch then return nil end
    if aliasCount==1 then
        world.confirmedFallback=confirmedToken
        if alias then world.hostReason="fallback-confirmed";return alias,aliasPlate,aliasCategory,aliasBlocked end
        world.hostReason="fallback-confirmed-ineligible";return nil
    elseif aliasCount>1 then world.confirmedFallback=false;world.hostReason="fallback-ambiguous";return nil end
    -- This bounded observation only suppresses substitution. It never
    -- makes a candidate eligible or proves an identity if comparison
    -- becomes unavailable before another actual soft-target change.
    if aliasCount==0 and count==1 and unit then
        if world.censusTruncated or world.censusGenerationPending then world.hostReason="fallback-census-incomplete";return nil end
        if world.confirmedFallback~=nil and world.confirmedFallback~=unit then
            world.hostReason="fallback-selection-pending";return nil
        end
        world.hostReason="fallback-independent";return unit,chosenPlate,category,blocked
    end
    if count>1 then world.hostReason="fallback-ambiguous"
    elseif validCount>0 and validCount==rejectedCount then world.hostReason="fallback-selection-mismatch"
    elseif validCount>0 then world.hostReason="fallback-cursor-or-profession"
    elseif world.count>0 then world.hostReason="fallback-no-accessible-visible-host" end
    if world.retarget and world.censusDone and count==0 and world.censusEpoch~=world.epoch then
        world.censusEpoch=world.epoch;world.censusRearm=true
    end
end
local function optionalFrameFlag(p,key)
    local ok,f=pcall(member,p,key)
    if not ok or not ordinary(f) then return false,false end
    if f==nil then return false,true end
    if type(f)~="function" then return false,false end
    local v=read(f,p)
    return v,type(v)=="boolean"
end
-- The Lueur renderer parents only its own frame to the native exposed
-- object plate. Never try a second coordinate path if the client refuses.
function world.validHost(p,u)
    if not ownedObject(p) or method(p,"IsForbidden")~=false then return false end
    local ok,f=pcall(member,p,"CanBeAccessedInContext")
    if not ok or not ordinary(f) or f~=nil and read(f,p)~=true then return false end
    local secret,known=optionalFrameFlag(p,"IsAnchoringSecret")
    if not known or secret then return false end
    local restricted,allowed=optionalFrameFlag(p,"IsAnchoringRestricted")
    if not allowed or restricted then return false end
    local protected,knownProtection=optionalFrameFlag(p,"IsProtected")
    if not knownProtection or protected and not outOfCombat() then return false end
    if u~=nil and read(skillField(C_NamePlateManager,"IsNamePlateUnitBehindCamera"),u)==true then return false end
    return true
end
local function plateToken(p)
    if not world.validHost(p) then return nil end
    local u=method(p,"GetUnit")
    return type(u)=="string" and u:match("^nameplate%d+$") and u or nil
end
-- NAME_PLATE_UNIT_REMOVED retires the old *unit*, not this physical
-- frame for the rest of the session. Blizzard_NamePlateBase 71619
-- SetUnit/GetUnit/ClearUnit rebind the publicly exposed base frame; a
-- distinct game-object token from the direct soft lookup, an ADD event,
-- or an ordinary census must independently prove current ownership.
function world.removalBlocks(p,u)
    if world.pendingDirect then
        local token=u==SOFT and plateToken(p) or u
        if world.pendingDirect[u]=="retired" or token and world.pendingDirect[token]=="retired" then return true end
        if world.pendingDirectOverflow and (not token or not world.pendingDirectAdmitted[token]) then return true end
    end
    local transition=world.transitionRemoved
    if transition or world.transitionOverflow then
        local token=u
        if u==SOFT then token=plateToken(p) end
        if transition and (transition[u] or token and transition[token]) then return true end
        if world.transitionOverflow and (not token or not world.transitionAdmitted or not world.transitionAdmitted[token]) then return true end
    end
    local removed=world.removed
    if not removed then return false end
    local token=plateToken(p)
    if removed.plate==p then
        if token and token~=removed.unit and (u==SOFT or world.activeUnits[token])
            and SafeCall(UnitIsGameObject,token)==true and GetNamePlate(token)==p
            and world.validHost(p,token) and plateToken(p)==token
            and world.removed==removed then
            world.removed=nil
            return false
        end
        return true
    end
    return removed.unit==u or token~=nil and removed.unit==token
end
local function current(u,p)
    if not enabled() or not inWorld then return false end
    local accessible=world.validHost(p,u)
    if not accessible then return false end
    if SafeCall(UnitIsGameObject,u)~=true or GetNamePlate(u)~=p or not world.validHost(p,u) then return false end
    if u~=SOFT and (not world.activeUnits[u] or method(p,"IsVisible")~=true) then return false end
    local borrowed=world.borrowed
    if borrowed and borrowed.plate==p and borrowed.token==u then
        if SafeCall(UnitExists,SOFT)==true or SafeCall(UnitIsGameObject,SOFT)==false or GetNamePlate(SOFT)~=p
            or not rawequal(C_NamePlate,borrowed.provider) or not rawequal(skillField(borrowed.provider,"GetNamePlateForUnit"),borrowed.getter)
            or plateToken(p)~=u then return false end
    end
    local token=plateToken(p)
    local pending=world.pendingRebind
    if world.rebindCheck and world.rebindCheck.plate~=p then world.rebindCheck=nil end
    if pending and pending.plate~=p then world.pendingRebind=nil;pending=nil
    elseif pending and token and pending.token~=token then
        pending.token=token;pending.added=nil;world.rebindCheck={plate=p,token=token};world.censusRearm=true
    end
    -- Lueur's positive direct lookup does not depend on token GUID-readiness.
    -- Only a concrete, readable contradiction is a reason to reject it.
    local nonObjects=world.directNonObjects
    if world.directNonObjectOverflow and u==SOFT then
        -- The bounded ledger could not retain every contradicted host.
        -- Only a fresh exact ordinary positive native token can qualify
        -- the direct lane until a genuine world reset.
        if not token or GetNamePlate(token)~=p or SafeCall(UnitIsGameObject,token)~=true
            or plateToken(p)~=token or GetNamePlate(token)~=p then return false end
    end
    local priorNonObject=nonObjects and nonObjects[p]
    if priorNonObject then
        -- Keep the physical recovery receipt until an owned marker takes
        -- over its retirement. An absent secondary may use only the same
        -- positively observed token, with no intervening native REMOVE.
        local recovered=type(priorNonObject)=="table" and priorNonObject.recovered
            and token==priorNonObject.token and world.pendingDirect and world.pendingDirect[token]=="observed"
        if recovered and u==SOFT and GetNamePlate(token)==p then
            local object=SafeCall(UnitIsGameObject,token)
            if object==false then
                local exists=SafeCall(UnitExists,token)
                if exists==true then nonObjects[p]=token;return false end
                if exists~=false then return false end
            elseif object~=true or not world.clearNativeNonObject(p,token) then return false end
        elseif not world.clearNativeNonObject(p,token) then return false end
    end
    if token and token~=u and GetNamePlate(token)==p and SafeCall(UnitIsGameObject,token)==false then
        -- The positively identified exact soft object can precede the
        -- secondary unit token. An ordinary absent secondary is not an
        -- NPC; an existing nonobject or unreadable state remains denied.
        local exists=SafeCall(UnitExists,token)
        if exists==true then
            if not nonObjects then nonObjects={};world.directNonObjects=nonObjects;world.directNonObjectCount=0 end
            if not nonObjects[p] then
                if world.directNonObjectCount<128 then
                    nonObjects[p]=token;world.directNonObjectCount=world.directNonObjectCount+1
                else world.directNonObjectOverflow=true end
            end
            return false
        end
        if u~=SOFT or exists~=false or world.directNonObjectOverflow or not world.validHost(p,u)
            or plateToken(p)~=token or GetNamePlate(token)~=p or GetNamePlate(u)~=p
            or SafeCall(UnitIsGameObject,u)~=true then return false end
    end
    local comparison,identity
    if token and token~=u then comparison=compareOrdinaryUnits(u,token) end
    if comparison==false then
        if u~=SOFT or GetNamePlate(token)~=p or SafeCall(UnitIsGameObject,token)~=true
            or plateToken(p)~=token or GetNamePlate(u)~=p or GetNamePlate(token)~=p then return false end
        identity=sameOrdinaryObject(u,token)
        if identity==false then world.directMismatch={plate=p,token=token};return false end
        local prior=world.receipt
        if identity==nil and prior and prior.plate==p and prior.token and prior.token~=token then
            world.pendingRebind={plate=p,token=token};world.rebindCheck={plate=p,token=token}
            world.censusRearm=true;return false
        end
        if identity==true then world.pendingRebind=nil;pending=nil;world.rebindCheck=nil end
    elseif comparison==true then world.pendingRebind=nil;pending=nil;world.rebindCheck=nil
    elseif u==SOFT and token and token~=u then
        local previous=world.receipt
        if previous and previous.plate==p and previous.token and previous.token~=token then
            if not world.validHost(p,token) or SafeCall(UnitIsGameObject,token)~=true or GetNamePlate(token)~=p or plateToken(p)~=token then return false end
            world.pendingRebind={plate=p,token=token};world.rebindCheck={plate=p,token=token}
            world.censusRearm=true;return false
        end
    end
    local mismatch=world.directMismatch
    if not (mismatch and mismatch.plate==p) then mismatch=world.directCursorMismatch end
    if mismatch and mismatch.plate==p then
        if token==mismatch.token then
            if mismatch==world.directMismatch then
                if comparison~=true and identity~=true then return false end
                world.directMismatch=nil
            elseif u~=SOFT then return false end
        elseif not token then return false
        elseif u==SOFT and token~=u and comparison~=true and identity~=true then
            local check=world.rebindCheck
            if not check or check.plate~=p or check.token~=token then
                if not world.validHost(p,token) or SafeCall(UnitIsGameObject,token)~=true or GetNamePlate(token)~=p or plateToken(p)~=token then return false end
                world.pendingRebind={plate=p,token=token};world.rebindCheck={plate=p,token=token}
                world.censusRearm=true;return false
            end
        end
    end
    pending=world.pendingRebind
    if pending and pending.plate==p then
        if not pending.added or token~=pending.token or SafeCall(UnitIsGameObject,token)~=true
            or GetNamePlate(token)~=p or plateToken(p)~=token or not world.validHost(p,token) then return false end
        world.pendingRebind=nil
    end
    if not world.validHost(p,u) or world.removalBlocks(p,u) then return false end
    return world.validHost(p,u)
end
-- Lueur Glow.lua Release, without ghost or native art operations.
local glow={layers={}}
local function Release()
    world.activeRoot,world.receipt,activePlate,activeUnit,activeStyle=nil,nil,nil,nil,nil
    glow.anchor,glow.category,glow.retarget=nil,nil,nil
    if not marker then glow.retirementPending=nil;return true end
    local hidden=method(marker,"IsShown")==false
    if not hidden then
        hidden=ownedWrite(marker,"Hide") and method(marker,"IsShown")==false
    end
    if not hidden then
        -- The owned marker's Hide can be explicitly refused. Retire
        -- only our own art, never the native parent or stock textures.
        -- Do not attach another effect until the root has a hidden receipt.
        local pending=false
        for _,effect in pairs(glow.layers) do
            for i=1,3 do
                local draft=effect.drafts[i]
                local texture=effect[i] or draft and draft.texture
                if texture and method(texture,"IsShown")~=false then
                    if not ownedWrite(texture,"Hide") or method(texture,"IsShown")~=false then pending=true end
                end
            end
        end
        glow.effect=nil;glow.retirementPending=pending or nil
        return false
    end
    glow.retirementPending=nil
    if outOfCombat() then
        ownedWrite(marker,"ClearAllPoints")
        if method(marker,"GetParent")~=UIParent then ownedWrite(marker,"SetParent",UIParent) end
    end
    return true
end
local hide=Release
function world.reset(keepConfirmedFallback)
    world.epoch=(world.epoch or 0)+1
    Release()
    world.activeUnits,world.count={},0
    if not keepConfirmedFallback then
        world.pendingDirect=nil;world.pendingDirectCount=0;world.pendingDirectOverflow=nil;world.pendingDirectAdmitted=nil;world.pendingDirectAdmittedCount=0
    end
    world.loading=nil;world.transitionRemoved=nil;world.transitionRemovedCount=0
    world.transitionOverflow=nil;world.transitionAdmitted=nil;world.transitionAdmittedCount=0
    world.removed,world.retarget,world.censusDone=nil,nil,nil
    if not keepConfirmedFallback then world.confirmedFallback=nil;world.directNonObjects=nil;world.directNonObjectCount=0;world.directNonObjectOverflow=nil end
    world.pendingRebind=nil;world.pendingSoft=nil;world.rebindCheck=nil;world.directMismatch=nil;world.directCursorMismatch=nil;world.borrowed=nil
    world.censusAttempts,world.censusAt=nil,nil
    world.censusProvider,world.censusGetter,world.censusPositive,world.censusRearm,world.censusEpoch=nil,nil,nil,nil,nil
    if not keepConfirmedFallback then world.censusTruncated=nil;world.censusGenerationPending=nil end
end
function world.admitTransition(unit)
    local admitted=world.transitionAdmitted
    if not admitted or admitted[unit] or not world.activeUnits[unit] then return end
    if world.transitionAdmittedCount>=128 then
        for other in pairs(admitted) do
            if not world.activeUnits[other] and SafeCall(UnitIsGameObject,other)~=true then
                admitted[other]=nil;world.transitionAdmittedCount=world.transitionAdmittedCount-1;break
            end
        end
    end
    if world.transitionAdmittedCount<128 then admitted[unit]=true;world.transitionAdmittedCount=world.transitionAdmittedCount+1 end
end
function world.change(unit,add)
    world.epoch=(world.epoch or 0)+1
    if world.censusTruncated or world.censusGenerationPending then world.censusRearm=true end
    if world.confirmedFallback==unit then world.confirmedFallback=false end
    if add then
        if world.pendingDirect and world.pendingDirect[unit] then
            world.pendingDirect[unit]=nil;world.pendingDirectCount=world.pendingDirectCount-1
        end
        local transition=world.transitionRemoved
        if transition and transition[unit] then
            transition[unit]=nil;world.transitionRemovedCount=world.transitionRemovedCount-1
            if not world.loading and world.transitionRemovedCount==0 then world.transitionRemoved=nil end
        end
        local observed=world.remember(unit,false)
        if observed and world.transitionOverflow and not world.loading then world.admitTransition(unit) end
        if observed and world.pendingDirectOverflow and not world.pendingDirectAdmitted[unit] then
            if world.pendingDirectAdmittedCount>=128 then
                for other in pairs(world.pendingDirectAdmitted) do
                    if not world.activeUnits[other] and SafeCall(UnitIsGameObject,other)~=true then
                        world.pendingDirectAdmitted[other]=nil;world.pendingDirectAdmittedCount=world.pendingDirectAdmittedCount-1;break
                    end
                end
            end
            if world.pendingDirectAdmittedCount<128 then
                world.pendingDirectAdmitted[unit]=true;world.pendingDirectAdmittedCount=world.pendingDirectAdmittedCount+1
            end
        end
        local pending=world.pendingRebind
        if pending and pending.token==unit then pending.added=true end
        if world.removed and world.removed.unit==unit then world.removed=nil end
        -- An ordinary positive ADD can finish the prior NPC receipt even
        -- while another object is selected. Verify the current base only.
        if observed and (world.directNonObjectCount or 0)>0 and SafeCall(UnitIsGameObject,unit)==true then
            local p=GetNamePlate(unit)
            if p and world.directNonObjects[p] then world.clearNativeNonObject(p,unit) end
        end
    else
        if world.pendingDirect and world.pendingDirect[unit] then world.pendingDirect[unit]="retired" end
        if world.pendingDirectAdmitted and world.pendingDirectAdmitted[unit] then
            world.pendingDirectAdmitted[unit]=nil;world.pendingDirectAdmittedCount=world.pendingDirectAdmittedCount-1
        end
        local admitted=world.transitionAdmitted
        if admitted and admitted[unit] then admitted[unit]=nil;world.transitionAdmittedCount=world.transitionAdmittedCount-1 end
        if world.loading and world.transitionRemoved then
            local object=SafeCall(UnitIsGameObject,unit)
            local known=world.activeUnits[unit] or object==true
            if known or object~=false or SafeCall(UnitExists,unit)~=true then
                local retired=world.transitionRemoved
                if retired[unit] then
                    if known then retired[unit]="known" end
                else
                    if known and world.transitionRemovedCount>=128 then
                        for other,value in pairs(retired) do
                            if value=="pending" then retired[other]=nil;world.transitionRemovedCount=world.transitionRemovedCount-1;break end
                        end
                        if world.transitionRemovedCount>=128 then world.transitionOverflow=true end
                    end
                    if world.transitionRemovedCount<128 then retired[unit]=known and "known" or "pending";world.transitionRemovedCount=world.transitionRemovedCount+1 end
                end
            end
        end
        if world.activeUnits[unit] then
            world.activeUnits[unit]=nil;world.count=world.count-1
        end
        local r=world.receipt
        if r and (r.unit==unit or r.token==unit or r.plate==GetNamePlate(unit)) then
            world.removed={unit=unit,plate=r.plate}
            Release()
        end
    end
end
-- Optional quest objects need a positive current native relation;
-- never retain a stale receipt from a replaced provider or getter.
local function hasActiveQuestRelation(u)
    local provider=C_QuestLog
    local getter=skillField(provider,"UnitIsRelatedToActiveQuest")
    return type(getter)=="function" and rawequal(C_QuestLog,provider)
        and rawequal(skillField(provider,"UnitIsRelatedToActiveQuest"),getter)
        and read(getter,u)==true and rawequal(C_QuestLog,provider)
        and rawequal(skillField(provider,"UnitIsRelatedToActiveQuest"),getter)
end
function world.classify(u)
    local has,kind,blocked=ReadCursor(u)
    if has and (kind=="herb" or kind=="ore") then
        return eligibleKind(kind) and kind or nil,blocked
    end
    if AT.db.gathererQuestObjects==true and hasActiveQuestRelation(u) then
        return "quest",blocked
    end
    if has and kind=="chest" and AT.db.gathererLootables==true then return "loot",blocked end
end
local function independentDirectCategory(u,p,category)
    if u~=SOFT then return true end
    local token=plateToken(p)
    local check=world.rebindCheck
    local typed=world.directCursorMismatch
    local typedPending=typed and typed.plate==p and typed.token==token
    local witnessed=(check and check.plate==p) or typedPending
    if check and check.plate==p and (not token or token~=check.token) then return false end
    if typed and typed.plate==p and not token then return false end
    if not token or token==u then return not witnessed end
    local comparison
    comparison=compareOrdinaryUnits(u,token)
    if not witnessed and comparison~=false then return true end
    if not world.validHost(p,token) or GetNamePlate(token)~=p or SafeCall(UnitIsGameObject,token)~=true then return false end
    local identity
    if comparison==false then identity=sameOrdinaryObject(u,token) end
    if identity==true or comparison==true then if not typedPending then return true end end
    if identity==false then world.directMismatch={plate=p,token=token};return false end
    local has,kind=ReadCursor(token)
    if not world.validHost(p,token) or plateToken(p)~=token or GetNamePlate(token)~=p or GetNamePlate(u)~=p
        or SafeCall(UnitIsGameObject,token)~=true or SafeCall(UnitIsGameObject,u)~=true then return false end
    local expected=category=="loot" and "chest" or category
    if has and (kind=="herb" or kind=="ore" or kind=="quest" or kind=="chest") and kind~=expected then
        world.directCursorMismatch={plate=p,token=token};return false
    end
    if witnessed then
        if category=="quest" then return AT.db.gathererQuestObjects==true and hasActiveQuestRelation(token) end
        return has==true and kind==expected
    end
    return true
end
-- Lueur 2.3.0 Glow.lua / Effects.lua in-world rendering.
-- NewLayer, Attach, Present, ProposeState and the original arrival,
-- color blending and movement animation are used here. NQT supplies its
-- three existing appearance choices as effects. Native nameplates, icons,
-- outlines and textures are left alone. The old atlas receipt, line fallback,
-- screen-position and two-level world-art path are not used.
local sin,min,max=math.sin,math.min,math.max
local TWO_PI=2*math.pi
local APPEAR_TIME,BLEND_TIME,FLASH_TIME,STATE_DELAY,LOCK_DELAY=.45,.30,.65,.15,.60
local function Lerp(a,b,t) return a+(b-a)*t end
local function Approach(value,target,step)
    if value<target then return min(value+step,target) end
    return max(value-step,target)
end
local function Ease(t) return t*t*(3-2*t) end
-- Lueur NewLayer / LoadImage: direct native texture assignment on the
-- owned glow itself. NQT's three textures use atlas quadrants; no
-- GetTexture/GetTextureFilePath readback is required to display an
-- ordinary successful setter. Never accept an explicit refusal.
local function NewLayer(parent,file,drawLayer,subLevel,blendMode,uv,row)
    local texture=row.texture
    if not texture then
        texture=ownCreate(parent,"CreateTexture",nil,drawLayer,nil,subLevel)
        row.texture=texture
    end
    if not texture or method(texture,"GetParent")~=parent then return end
    -- 71619 SetTexture documents ordinary boolean success, like Lueur.
    if not ownedContext(texture) or method(texture,"SetTexture",file)~=true
        or not ownedWrite(texture,"SetTexCoord",unpack(uv))
        or not ownedWrite(texture,"SetBlendMode",blendMode or "ADD")
        or not ownedWrite(texture,"SetPoint","CENTER")
        or not ownedWrite(texture,"SetVertexColor",1,1,1,0) then
        ownedWrite(texture,"Hide");return
    end
    if type(texture.SetSnapToPixelGrid)=="function" then ownedWrite(texture,"SetSnapToPixelGrid",false) end
    if type(texture.SetTexelSnappingBias)=="function" then ownedWrite(texture,"SetTexelSnappingBias",0) end
    return texture
end
local layerSpecs={
    {"BACKGROUND",0,"ADD",{0,.5,0,.5}},
    {"ARTWORK",0,"BLEND",{.5,1,0,.5}},
    {"OVERLAY",0,"BLEND",{0,.5,.5,1}},
}
local function UseEffect(style)
    local effect=glow.layers[style]
    if not effect then effect={drafts={}};glow.layers[style]=effect end
    for i,row in ipairs(layerSpecs) do
        if not effect[i] then
            local draft=effect.drafts[i] or {};effect.drafts[i]=draft
            local now=clock()
            if draft.failed and not retryDue(draft,now) then return end
            effect[i]=NewLayer(marker,assets[style],row[1],row[2],row[3],row[4],draft)
            draft.failed=not effect[i];draft.at=now
        end
        if not effect[i] then return end
    end
    if glow.effect~=effect then
        -- An interrupted style switch may leave a visible owned draft
        -- from another effect. Retire every alternate layer before the
        -- hidden marker can commit a new visible receipt.
        for key,other in pairs(glow.layers) do
            if key~=style then
                for i=1,#layerSpecs do
                    local draft=other.drafts[i]
                    local texture=other[i] or draft and draft.texture
                    if texture and (not ownedWrite(texture,"Hide") or method(texture,"IsShown")~=false) then return end
                end
            end
        end
    end
    for _,texture in ipairs(effect) do
        if method(texture,"IsShown")~=true and (not ownedWrite(texture,"Show") or method(texture,"IsShown")~=true) then return end
    end
    glow.effect=effect
    return effect
end
-- Lueur ReadState: native range / disabled cursor is visual state only.
local function ReadState(unit,blocked)
    local inRange
    if UnitIsInInteractRange then inRange=SafeCall(UnitIsInInteractRange,unit) end
    if inRange==false then return "far" end
    if blocked then return inRange==true and "locked" or "far" end
    return "ready"
end
local function SetState(state)
    if state==glow.state then return end
    if state=="ready" then glow.flash=1 end
    glow.state=state
end
local function ProposeState(state)
    if state==glow.state then glow.pending=nil;return end
    local now=read(GetTime)
    if type(now)~="number" then return end
    if glow.pending~=state then
        glow.pending,glow.pendingSince=state,now
    elseif now-glow.pendingSince>=(state=="locked" and LOCK_DELAY or STATE_DELAY) then
        glow.pending=nil;SetState(state)
    end
end
-- Lueur Glow.lua Animate: arrival, ready/locked blend, phase and color.
-- Its effect-specific Update here positions NQT's arrow/ring/triangle
-- texture layers only, never the native anchor or a stock region.
local function Animate(self,elapsed)
    if not glow.anchor or glow.frame~=self or not glow.effect then return end
    if elapsed>.1 then elapsed=.1 end
    glow.appear=Approach(glow.appear,1,elapsed/APPEAR_TIME)
    glow.ready=Approach(glow.ready,glow.state=="ready" and 1 or 0,elapsed/BLEND_TIME)
    glow.locked=Approach(glow.locked,glow.state=="locked" and 1 or 0,elapsed/BLEND_TIME)
    glow.flash=max(glow.flash-elapsed/FLASH_TIME,0)
    local blend=1-math.exp(-8*elapsed)
    glow.r=Lerp(glow.r,glow.targetR,blend)
    glow.g=Lerp(glow.g,glow.targetG,blend)
    glow.b=Lerp(glow.b,glow.targetB,blend)
    local ready,locked=Ease(glow.ready),Ease(glow.locked)
    glow.phase=glow.phase+elapsed*TWO_PI/Lerp(3.4,1.7,ready)
    local arrive=1-(1-glow.appear)^3
    local alpha=arrive*(1-.5*locked)
    local r,g,b=Lerp(glow.r,.62,.75*locked),Lerp(glow.g,.62,.75*locked),Lerp(glow.b,.62,.75*locked)
    local size=AT.GetGathererMarkerSize()*1.32
    local y=glow.style=="arrow" and size*(.42+.075*sin(glow.phase*2)) or 0
    for i,texture in ipairs(glow.effect) do
        if not ownedWrite(texture,"SetSize",size,size)
            or not ownedWrite(texture,"SetPoint","CENTER",self,"CENTER",0,y) then return false end
        local strength=i==1 and alpha*(.72+.18*sin(glow.phase)) or alpha
        if not ownedWrite(texture,"SetVertexColor",r,g,b,strength) then return false end
    end
    return true
end
-- Lueur CreateGlow: one reused frame, animated only when visible.
local function CreateGlow()
    local frame=ownFrame(UIParent)
    if not frame or not ownedWrite(frame,"SetSize",1,1) or not ownedWrite(frame,"Hide")
        or not ownedWrite(frame,"EnableMouse",false) then return end
    -- The existing bounded event ticker calls the same animation, so
    -- there is only one OnUpdate scheduler and no per-object frame.
    glow.frame=frame
    return frame
end
-- Lueur Glow.lua Attach: parent to actual native anchor, below content,
-- anchor once, ignore parent alpha, initialize animation, show.
local function Attach(anchor,category,state,style)
    local frame=glow.frame or CreateGlow()
    if not frame then return end
    marker=frame
    if not world.validHost(anchor) or not ownedWrite(frame,"SetParent",anchor)
        or method(frame,"GetParent")~=anchor or not world.validHost(anchor) then return end
    -- Native parent transitions can withdraw an earlier access receipt.
    local level=method(anchor,"GetFrameLevel")
    if type(level)~="number" or not ownedWrite(frame,"SetFrameLevel",max(level-1,0))
        or method(frame,"GetFrameLevel")~=max(level-1,0) then return end
    if not world.validHost(anchor) or not ownedWrite(frame,"ClearAllPoints")
        or not world.validHost(anchor)
        or not ownedWrite(frame,"SetPoint","CENTER",anchor,"CENTER",0,AT.GetGathererMarkerOffset())
        or anchorIs(frame,"CENTER",anchor,"CENTER",0,AT.GetGathererMarkerOffset())==false
        or not ownedWrite(frame,"SetIgnoreParentAlpha",true) then return end
    glow.anchor,glow.category,glow.style=anchor,category,style
    glow.state,glow.pending=state,nil
    glow.ready=state=="ready" and 1 or 0
    glow.locked=state=="locked" and 1 or 0
    glow.r,glow.g,glow.b=AT.GetGathererColor(style)
    glow.targetR,glow.targetG,glow.targetB=glow.r,glow.g,glow.b
    glow.appear,glow.flash,glow.phase=0,0,0
    if not UseEffect(style) then return end
    -- Single ordinary first frame, then Lueur interpolation. Do not
    -- declare a marker if the draw or visibility call was refused.
    if not Animate(frame,.1) or not ownedWrite(frame,"Show") then return end
    -- A native plate may still be waiting for its own visible state.
    -- The owned child remains attached; no independent screen marker.
    return method(frame,"IsShown")==true
end
-- Lueur Present: reattach only when target/category/style changes.
local function Present(plate,unit,category,state)
    local epoch=world.epoch
    local style=AT.GetGathererStyle()
    if not current(unit,plate) then return end
    local level=method(plate,"GetFrameLevel")
    if type(level)~="number" then return end
    local artReady=glow.effect~=nil
    if artReady then for _,texture in ipairs(glow.effect) do if method(texture,"IsShown")~=true then artReady=false;break end end end
    if not artReady or glow.anchor~=plate or world.retarget and unit==SOFT or glow.category~=category or glow.style~=style
        or glow.offset~=AT.GetGathererMarkerOffset() or not marker or method(marker,"IsShown")~=true
        or method(marker,"GetParent")~=plate or method(marker,"GetFrameLevel")~=max(level-1,0)
        or anchorIs(marker,"CENTER",plate,"CENTER",0,AT.GetGathererMarkerOffset())==false then
        if not Release() then return end
        if not Attach(plate,category,state,style) then return end
        glow.offset=AT.GetGathererMarkerOffset()
        world.retarget=nil
    else
        glow.targetR,glow.targetG,glow.targetB=AT.GetGathererColor(style)
        ProposeState(state)
    end
    if not current(unit,plate) or method(marker,"IsShown")~=true then return end
    world.retarget=nil
    world.pendingSoft=nil;world.rebindCheck=nil;world.directMismatch=nil;world.directCursorMismatch=nil
    world.receipt={unit=unit,plate=plate,token=plateToken(plate),category=category}
    local token=world.receipt.token
    local recovered=world.directNonObjects and world.directNonObjects[plate]
    if type(recovered)=="table" and recovered.recovered and token==recovered.token then
        world.directNonObjects[plate]=nil;world.directNonObjectCount=world.directNonObjectCount-1
    end
    if token and world.pendingDirect and world.pendingDirect[token]=="observed" then
        world.pendingDirect[token]=nil;world.pendingDirectCount=world.pendingDirectCount-1
    end
    if unit==SOFT and token and not world.activeUnits[token] and SafeCall(UnitIsGameObject,token)==true and GetNamePlate(token)==plate
        and world.validHost(plate,token) and plateToken(plate)==token and not world.removalBlocks(plate,token) then
        world.remember(token,true)
    end
    local previous=world.confirmedFallback
    local borrowed=world.borrowed
    if previous~=nil and token and previous~=token and world.epoch==epoch
        and (unit==SOFT or borrowed and borrowed.plate==plate and borrowed.token==unit) then
        -- A newer independently verified direct drawing supersedes only
        -- the old suppression. It does not prove alias equality.
        local receipt,provider=world.receipt,C_NamePlate
        local getter=skillField(provider,"GetNamePlateForUnit")
        if GetNamePlate(SOFT)==plate and SafeCall(UnitIsGameObject,token)==true and GetNamePlate(token)==plate
            and world.validHost(plate,token) and method(plate,"IsVisible")==true and plateToken(plate)==token
            and not world.removalBlocks(plate,token) and current(unit,plate)
            and world.epoch==epoch and world.receipt==receipt and world.confirmedFallback==previous
            and rawequal(C_NamePlate,provider) and rawequal(skillField(provider,"GetNamePlateForUnit"),getter) then
            world.confirmedFallback=token
        end
    end
    world.activeRoot,activePlate,activeUnit,activeStyle=marker,plate,unit,style
    return true
end
local function Decide()
    local epoch=world.epoch
    world.stage="paused";world.hostReason="not-evaluated"
    if not enabled() or not inWorld or hasInputStyle(1) then return end
    world.stage="no-enabled-category"
    if not hasGatheringInterest() then return end
    world.stage="native-host-pending"
    local u,p,category,blocked=resolveTarget()
    if not u or not p then return end
    if not current(u,p) then world.hostReason=world.hostReason.."-host-rejected";return end
    -- Retain only a currently visible independently verified ordinary
    -- native token, even if the cursor/profession/art is not ready yet.
    -- Fallback must still freshly classify and validate the object.
    if u==SOFT and epoch==world.epoch then
        local token=plateToken(p)
        if token and not (world.receipt and world.receipt.plate==p and world.receipt.token==token)
            and not (world.pendingDirect and world.pendingDirect[token]) and SafeCall(UnitIsGameObject,token)==true and GetNamePlate(token)==p
            and world.validHost(p,token) and method(p,"IsVisible")==true and plateToken(p)==token
            and not world.removalBlocks(p,token) and epoch==world.epoch then
            if (world.pendingDirectCount or 0)<128 and world.remember(token,true) then
                world.pendingDirect=world.pendingDirect or {}
                if not world.pendingDirect[token] then world.pendingDirectCount=(world.pendingDirectCount or 0)+1 end
                world.pendingDirect[token]="observed"
            elseif (world.pendingDirectCount or 0)>=128 and not world.pendingDirectOverflow then
                world.pendingDirectOverflow=true;world.pendingDirectAdmitted={};world.pendingDirectAdmittedCount=0
                for established in pairs(world.activeUnits) do
                    if world.pendingDirect[established]~="retired" then
                        world.pendingDirectAdmitted[established]=true;world.pendingDirectAdmittedCount=world.pendingDirectAdmittedCount+1
                    end
                end
            end
        end
        if epoch~=world.epoch then return end
    end
    world.stage="not-eligible-category"
    if not category then category,blocked=world.classify(u) end
    if not category or epoch~=world.epoch then return end
    if not independentDirectCategory(u,p,category) or epoch~=world.epoch then
        world.hostReason=world.hostReason.."-cursor-contradiction";return
    end
    world.stage="owned-art-pending"
    local state=ReadState(u,blocked)
    if epoch~=world.epoch then return end
    if Present(p,u,category,state) and epoch==world.epoch then
        world.stage=method(marker,"IsVisible")==true and "marker-visible" or "native-plate-pending"
        return true
    end
end
local function evaluate()
    if world.busy then return end
    world.busy=true
    local ok,visible=pcall(Decide)
    world.busy=false
    if not ok or not visible then Release() end
end
-- A fresh explicitly unchecked feed with no observed/owned or pending
-- state has no native ownership work. Keep the .12s object poll, and
-- wake managed settings, input and profession events exactly as before.
function cvars.idleFeedOff()
    if not AT.db or not ordinary(AT.db.gathererObjectFeed) or AT.db.gathererObjectFeed~=false or not started or sessionPaused
        or initialRetry or retryDormant or retryHadUnready or retryBaseline or pendingRestore
        or restorePendingNotice or cvars.objectAttempted or cvars.feedOptionRequest
        or (cvars.feedDeferrals or 0)>0 or next(cvarNotes) or next(startupRestores) then return false end
    local ledger=AT.db.gathererCVarRestore
    return ordinary(ledger) and (ledger==nil or type(ledger)=="table" and next(ledger)==nil)
end
local function tick(_,dt)
    if not enabled() or not inWorld then
        if glow.retirementPending then
            glow.retireElapsed=(glow.retireElapsed or 0)+dt
            if glow.retireElapsed>=.5 then glow.retireElapsed=0;Release() end
        else Release() end
        if not glow.retirementPending or not inWorld then syncUpdate(false,false) end
        return
    end
    glow.retireElapsed=0
    elapsed=elapsed+dt;cvarElapsed=cvarElapsed+dt;professionElapsed=professionElapsed+dt
    if professionElapsed>=2 and not (learnedGathering.herb or learnedGathering.ore) or professionElapsed>=10 then professionDirty=true end
    if cvarElapsed>=.5 then
        cvarElapsed=0
        if cvars.idleFeedOff() then
            -- No ownership receipts or requests can settle in this state.
        elseif not lueurConflict() then
            settleStartupRestores()
            retryReadiness()
            if sessionPaused and nativeAvailable() then sessionPaused=false end
            if not started then if outOfCombat() then apply() end else recoverNative() end
            if cvars.objectOpted() or cvars.objectAttempted or cvars.hasFeedOptionLease() or cvars.feedOptionRequest then cvars.objectFeed() end
        else cvars.feedOptionRequest=nil
        end
    end
    -- The original Lueur poll interval. No full nameplate census or
    -- geometry scans; animation touches only the one currently owned frame.
    if elapsed>=.12 then elapsed=0;evaluate() end
    local r=world.receipt
    if r and marker then
        -- Native parent owns visibility, including temporary hide/show.
        -- Evaluate on source events and the .12s poll, like Lueur;
        -- do not repeat unit/nameplate classification each frame.
        -- The native host may lose ordinary anchoring between polls.
        -- Validate public flags first; the owned child's visibility
        -- already incorporates parental visibility.
        if not world.validHost(r.plate) then Release();return end
        if method(marker,"IsVisible")~=true then return end
        local ok,drawn=pcall(Animate,marker,dt)
        if not ok or not drawn then Release();return end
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
    if glow.style==key then glow.targetR,glow.targetG,glow.targetB=r,g,b end
    if livePreview and livePreview.art and livePreview.art[key] then paint(livePreview.art[key],key) end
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
local function interactNotAlways()
    local v=cget("SoftTargetInteract")
    return v=="0" or v=="1" or v=="2"
end
function AT.GetGathererFeedChoice()
    -- A checked box must not prevent an explicit Enable click when a
    -- known ordinary native mode does not provide the Interact feed.
    if enabled() and inWorld then
        if interactNotAlways() or cget("SoftTargetIconGameObject")=="0" then return false end
        local _,actionable=cvars.feedLimits();if next(actionable) and not lueurConflict() then return false end
    end
    return cvars.objectOpted()==true and not cvars.feedBlocked()
end
-- Called only for a new explicit Enable Gatherer checkbox click, not on
-- login/reload. The main setting already explains reversible Interact
-- ownership. Never reinterpret a previous explicit feed-off choice or
-- native setting change as fresh permission.
function AT.PrepareGathererEnable()
    if not enabled() or not inWorld or lueurConflict() or AT.db.gathererObjectFeed==false then return end
    -- A fresh explicit Enable click can rearm an opted-in native feed.
    -- A previous explicit feed-off choice still wins, and login never calls this.
    local _,actionable=cvars.feedLimits()
    if interactNotAlways() or cget(cvars.objectFeedSpec[1])=="0" or next(actionable) then
        AT.SetGathererObjectFeed(true)
    elseif AT.db.gathererObjectFeed==nil and not nativePreference(cvars[1]) and not nativePreference(cvars.objectFeedSpec) then
        AT.db.gathererObjectFeed=true
    end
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
    if interact=="0" or interact==0 then
        return external==true and "Interact off - check Lueur" or external==nil and "Interact off - owner unknown" or "Native Interact off",false
    end
    if interact~=3 and interact~="3" then return "Check WoW Interact mode",false end
    if icon==0 or icon=="0" then
        if external==nil then return "Feed off - owner unknown",false end
        return external and "Feed off - check Lueur" or "Native object feed off",false
    end
    if icon~=1 and icon~="1" then return "Native feed unverified",false end
    local limited,actionable,unknown=cvars.feedLimits()
    if not ordinary(C_CVar) or provider~=C_CVar or getter~=skillField(provider,"GetCVar") then return "Native feed unverified",false end
    if next(limited) then return (external~=false or not cvars.objectOpted()) and "Existing native feed limited" or next(actionable) and "Native feed limited" or "Native feed game-limited",false end
    if not cvars.objectOpted() then return "Existing native plates only",true end
    if unknown then return "Native feed on; range unverified",true end
    return external~=false and "Feed on - existing plates only" or "Native object feed on",true
end
function AT.GetGathererObjectFeed()
    local _,ready=AT.GetGathererFeedStatus()
    return cvars.objectOpted()==true and ready
end
function AT.SetGathererObjectFeed(value)
    if not AT.db or type(value)~="boolean" then return end
    local interactOff=value and interactNotAlways()
    local actionable={}
    if value and not lueurConflict() then local _,r=cvars.feedLimits();actionable=r end
    local rearm=value and (cvars.feedBlocked() or interactOff or cget(cvars.objectFeedSpec[1])=="0" or next(actionable)~=nil)
    if (cvars.objectOpted()==true)==value and not rearm then return end
    if rearm then
        -- The native value is already back to zero. A stale lease must not
        -- consume the explicit click as a second observation of manual off.
        local ledger=AT.db.gathererCVarRestore
        if type(ledger)=="table" then
            if cget(cvars.objectFeedSpec[1])=="0" then ledger[cvars.objectFeedSpec[1]]=nil end
            if interactOff then ledger.SoftTargetInteract=nil end
        end
    end
    cvars.feedDeferrals=0
    startupLeaseAt=nil;startupRestores={};startupRetried={}
    AT.db.gathererObjectFeed=value
    cvars.feedOptionRequest=value and next(actionable) and {profile=AT.db,rows=actionable} or nil;cvars.feedRestoreAttempted={}
    AT.db.gathererObjectFeedSawNative=nil
    cvars.objectAttempted=false;cvars.objectRestoreAttempted=false
    if value then
        local choices=AT.db.gathererNativePreferences
        if type(choices)=="table" then
            choices[cvars.objectFeedSpec[1]]=nil
            if interactOff then choices.SoftTargetInteract=nil end
        end
        cvarNotes[cvars.objectFeedSpec[1]]=nil
        if interactOff then cvarNotes.SoftTargetInteract=nil;started=false;retryBaseline=nil end
    else
        initialRetry=false;retryDormant=false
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
    if not enabled() then cvars.objectAttempted=false;cvars.feedDeferrals=0;cvars.feedOptionRequest=nil end
    if reset then
        sessionPaused=false;pausedNotice=false;initialRetry=false;restorePendingNotice=false;pendingRestore=false
        recoveryCount,recoveryAt,recoveryWindow=0,0,0
        retryDormant,retryHadUnready,retryBaseline=false,false,nil
        
    end
    hide()
    if not enabled() then
        -- Same-world UI pause keeps only suppression, not native
        -- marker/roster ownership. A real target event still clears it.
        world.reset(inWorld)
        glow.retireElapsed=0
        syncUpdate(glow.retirementPending==true and inWorld,reset==true);restore();return
    end
    syncUpdate(true,reset==true)
    if lueurConflict() then
        cvars.feedOptionRequest=nil
        -- Use only the native host already exposed. No foreign effect
        -- inspection, icon masking, setting ownership or native CVar write.
        evaluate();return
    end
    if sessionPaused and nativeAvailable() then sessionPaused=false end
    retryReadiness()
    if not sessionPaused then
        apply()
        if cvars.objectOpted() or cvars.objectAttempted or cvars.hasFeedOptionLease() or cvars.feedOptionRequest then cvars.objectFeed() end
        evaluate()
    end
end
local function gathererDiagnostic()
    local key=AT.GetGathererStyle()
    local mode=not enabled() and "disabled" or not inWorld and "outside-world" or world.stage
    local preview=livePreview and livePreview.art and livePreview.art[key]
    local m=world.activeRoot or marker
    local art=m and glow.style==key and m or nil
    local function showState(f)
        return f and (method(f,"IsVisible")==true and "visible" or "not-visible") or "not-created"
    end
    local msg=("NQT Gatherer %s %dpx offset %d; preview=%s; HUD=%s (%s); herb=%s ore=%s; Interact=%s ObjectIcon=%s; object feed=%s"):format(
        key,AT.GetGathererMarkerSize(),AT.GetGathererMarkerOffset(),showState(preview),mode,showState(art),
        learnedGathering.herbEvidence or "unchecked",learnedGathering.oreEvidence or "unchecked",
        cget("SoftTargetInteract") or "unreadable",cget("SoftTargetIconGameObject") or "unreadable",(AT.GetGathererFeedStatus()))
    msg=msg..("; host=%s; observed=%d; range=%s arc=%s onlyInRange=%s hardRange=%s nameplateDistance=%s"):format(world.hostReason or "not-evaluated",world.count,cget("SoftTargetInteractRange") or "unreadable",cget("SoftTargetInteractArc") or "unreadable",cget("SoftTargetInteractOnlyInRange") or "unreadable",cget("SoftTargetInteractRangeIsHard") or "unreadable",cget("nameplateGameObjectMaxDistance") or "unreadable")
    if lueurConflict() then msg=msg.." (Lueur loaded/unknown; existing native feed only)" end
    if AT.Say then AT.Say(msg) elseif print then print(msg) end
end
function AT.InitGatherer()
    if watch then return end
    if type(SlashCmdList)=="table" then SLASH_NQTGATHERDIAG1="/nqtgatherdiag";SlashCmdList.NQTGATHERDIAG=gathererDiagnostic end
    watch=CreateFrame("Frame")
    watch:SetScript("OnEvent",function(_,event,unit,newTarget)
        if event=="CVAR_UPDATE" then
            -- Ordinary unrelated native settings are not a feed change.
            -- Keep unknown notices and any disabled pending rollback.
            local ledger=AT.db and AT.db.gathererCVarRestore
            if ordinary(unit) and type(unit)=="string" and not cvars.managedKeys[unit:lower()]
                and (enabled() or ordinary(ledger) and ledger==nil) then return end
            if not changing and inWorld then observeNativeChoices(unit) end
            if not changing and not enabled() and AT.db and AT.db.gathererCVarRestore then restore() end
            if not changing and AT.RefreshGathererFeedStatus and ordinary(unit) and type(unit)=="string" then
                local key=unit:lower()
                if key=="softtargetinteract" or key=="softtargeticongameobject" or key=="softtargetinteractrange" or key=="softtargetinteractarc" or key=="softtargetinteractonlyinrange" or key=="nameplategameobjectmaxdistance" then AT.RefreshGathererFeedStatus() end
            end
            return
        elseif event=="PLAYER_LOGOUT" then
            inWorld=false;world.reset();clearUpdateRetry();syncUpdate(false,true);restore();return
        elseif event=="PLAYER_LEAVING_WORLD" then
            inWorld=false;world.reset();world.loading=true;world.transitionRemoved={};clearUpdateRetry();hide();return
        elseif event=="PLAYER_ENTERING_WORLD" then
            local arrivals=world.loading and world.activeUnits or nil
            local retired,count=world.loading and world.transitionRemoved or nil,world.transitionRemovedCount
            local overflow=world.loading and world.transitionOverflow
            inWorld=true;world.reset()
            if retired and count>0 then world.transitionRemoved,world.transitionRemovedCount=retired,count end
            if overflow then world.transitionOverflow=true;world.transitionAdmitted={} end
            if arrivals then for u in pairs(arrivals) do if world.remember(u,false) and overflow then world.admitTransition(u) end end end
            AT.RefreshGatherer();return
        elseif event=="PLAYER_REGEN_ENABLED" or event=="INPUT_DEVICE_INTERFACE_TRANSITION" then
            AT.RefreshGatherer();return
        elseif event=="PLAYER_REGEN_DISABLED" then hide()
        elseif event=="SKILL_LINES_CHANGED" or event=="SPELLS_CHANGED" then professionDirty=true
        elseif event=="NAME_PLATE_UNIT_ADDED" or event=="NAME_PLATE_UNIT_REMOVED" then
            if not ordinary(unit) or type(unit)~="string" or not unit:match("^nameplate%d+$") then return end
            world.change(unit,event=="NAME_PLATE_UNIT_ADDED")
            if event=="NAME_PLATE_UNIT_REMOVED" then return end
        elseif event=="PLAYER_SOFT_INTERACT_CHANGED" then
            -- The native event itself is sufficient. Do not inspect or
            -- compare the potentially secret target-change payloads.
            local previous=world.receipt
            if previous then world.pendingSoft={plate=previous.plate,unit=previous.unit,token=previous.token} end
            world.epoch=(world.epoch or 0)+1
            world.confirmedFallback=nil
            world.retarget=true
            if world.censusDone and not world.censusPositive then world.censusRearm=true end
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
