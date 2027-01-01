-- Current ordinary native data needed by production owner gates.
for _,p in ipairs(listed) do
    p.IsProtected=function()return false end
    p.GetUnit=function(self)return self.namePlateUnitToken end
    p.UnitFrame.GetParent=function()return p end
    p.UnitFrame.IsProtected=function()return false end
end
function UnitCanAttack(_,u)return u=="nameplate10" end
function UnitIsPlayer(u)return u=="player" end
function UnitIsOtherPlayersPet(u)return u=="nameplate9" end
function UnitExists(u)return (u=="pet" and sample.present) or u~="pet" end
function UnitName(u)return u=="pet" and sample.name or u=="nameplate9" and "Cat" or "Other" end
function UnitHealth(u)return u=="pet" and sample.health or 80 end
function UnitHealthMax(u)return 100 end
AT.char={}
local frameList={}
local origCreate=CreateFrame
function CreateFrame(...)
    local f=origCreate(...)
    frameList[#frameList+1]=f
    function f:GetScript(k)return k=="OnEvent" and self.onEvent or k=="OnUpdate" and self.onUpdate end
    function f:IsEventRegistered(k)return self.events[k]~=nil end
    function f:GetParent()return self.parent end
    function f:IsVisible()return self.shown end
    return f
end
local src=...
assert(loadfile(src))("NQT",AT)
AT.InitPetBar()
local auraDriver=watcher
assert(not auraDriver.events.UNIT_AURA,"default off")
AT.db.petBarEnabled=true
AT.RefreshPetBar()
print("bar",bar and bar.shown,bar and bar.value,AT.GetFriendlyPetBarCount(),mine.UnitFrame.a)
assert(bar and bar.shown)
local ownBar=bar
local currentName,catAuras="Cat",{}
local ownAuras={}
local auraReads,guidCalls={},0
local baseGUID=UnitGUID
function UnitGUID(u)
    guidCalls=guidCalls+1
    if u=="party1pet" then return baseGUID("nameplate9") end
    return baseGUID(u)
end
local baseName=UnitName
function UnitName(u) return u=="nameplate9" and currentName or baseName(u) end
IsPlayerSpell=function(id)return id==1152 end
C_UnitAuras={GetAuraDataByIndex=function(u,i)
    auraReads[u]=(auraReads[u] or 0)+1
    if u=="pet" then return ownAuras[i] elseif u=="nameplate9" then return catAuras[i] end
end}
local secret={}
function issecretvalue(v)return rawequal(v,secret)end
local function event(unit)
    assert(auraDriver.events.UNIT_AURA)
    auraDriver.onEvent(auraDriver,"UNIT_AURA",unit)
end
local function reset()guidCalls=0;auraReads={}end
local function report(label)
    print("PASS "..label.." GUID="..guidCalls.." ownAura="..(auraReads.pet or 0).." catAura="..(auraReads.nameplate9 or 0))
end
local function storm()
    for i=1,600 do
        local u=({"party1","party2","party3","party4","target","nameplate11"})[(i-1)%6+1]
        event(u)
    end
end
-- Real ordinary aura stream under own-only selection, with no named receipt.
reset();storm();assert(next(auraReads)==nil and bar.shown and bar.value==100);report("own-only outdoor foreign600")
combat=true;instance=true
auraDriver.onEvent(auraDriver,"PLAYER_REGEN_DISABLED")
reset();storm();assert(next(auraReads)==nil);report("own-only dungeon combat foreign600")
combat=false;instance=false;auraDriver.onEvent(auraDriver,"PLAYER_REGEN_ENABLED")
-- Exercise existing native unit-specific own dispel branches, no loss in combat.
ownAuras={{dispelName="Poison",icon=42}}
auraDriver.onEvent(auraDriver,"SPELLS_CHANGED")
reset();event("pet")
assert(bar.dispel and bar.dispel.shown and bar.dispel.texture==42 and auraReads.pet>0);report("own pet aura visible")
ownAuras={};reset();event("nameplate7");assert(not bar.dispel.shown and auraReads.pet>0);report("own native alias aura clears")
ownAuras={{dispelName="Poison",icon=43}}
combat=true;reset();event("pet");assert(bar.dispel.shown and bar.dispel.texture==43 and auraReads.pet>0);report("own pet combat glow")
combat=false
reset();event(secret);event(nil);event({});assert(next(auraReads)==nil and guidCalls==0);report("opaque unknown events inert")
-- Real named selection and discovery, with direct token and GUID alias path.
AT.SetFriendlyPetBarNames("Cat")
assert(AT.GetFriendlyPetBarCount()==1)
local namedBar
for _,f in ipairs(frameList) do if f.petName and f.petName.text=="Cat" then namedBar=f end end
assert(namedBar and namedBar.shown)
catAuras={{dispelName="Poison",icon=51}}
reset();event("nameplate9");assert(namedBar.dispel.shown and namedBar.dispel.texture==51 and auraReads.nameplate9>0);report("named direct aura")
catAuras={{dispelName="Poison",icon=52}}
reset();event("party1pet");assert(namedBar.dispel.shown and namedBar.dispel.texture==52 and auraReads.nameplate9>0);report("named GUID alias aura")
-- Native opaque GUID with denied comparison never reads another pet aura;
-- an independently permitted and exact ordinary token equality can recover.
local measuredGUID=UnitGUID
function UnitGUID(u) if u=="party1pet" then guidCalls=guidCalls+1;return secret end;return measuredGUID(u) end
local compare=false
local oldCompare=UnitIsUnit
function UnitIsUnit(a,b) if a=="party1pet" and b=="nameplate9" then assert(compare);return true end;return oldCompare(a,b) end
C_Secrets={CanCompareUnitTokens=function(a,b)return compare end,HasSecretRestrictions=function()return true end,ShouldUnitComparisonBeSecret=function()return not compare end,ShouldAurasBeSecret=function()return false end,ShouldUnitAuraIndexBeSecret=function()return false end}
catAuras={{dispelName="Poison",icon=53}}
reset();event("party1pet");assert(namedBar.dispel.texture==52 and next(auraReads)==nil);report("named opaque GUID denied comparison")
compare=true
reset();event("party1pet");assert(namedBar.dispel.texture==53 and auraReads.nameplate9>0);report("named opaque GUID permitted alias")
C_Secrets=nil;UnitGUID=measuredGUID;UnitIsUnit=oldCompare
-- Actual native remove, then actual add; zero named receipts until exact current discovery.
local namedDriver
for _,f in ipairs(frameList) do if f~=auraDriver and f.events.NAME_PLATE_UNIT_REMOVED then namedDriver=f end end
assert(namedDriver)
listed={mine,npc,enemy,protected}
namedDriver.onEvent(namedDriver,"NAME_PLATE_UNIT_REMOVED","nameplate9")
assert(AT.GetFriendlyPetBarCount()==1 and not namedBar.shown)
reset();storm();assert(next(auraReads)==nil);report("removed named aura foreign600")
listed={mine,other,npc,enemy,protected}
namedDriver.onEvent(namedDriver,"NAME_PLATE_UNIT_ADDED","nameplate9")
assert(AT.GetFriendlyPetBarCount()==1 and namedBar.shown)
catAuras={};reset();event("party1pet");assert(not namedBar.dispel.shown and auraReads.nameplate9>0);report("re-added named GUID alias clears")
AT.SetFriendlyPetBarNames("")
assert(AT.GetFriendlyPetBarCount()==0)
-- Pet dismissal and replacement are true native UNIT_PET boundaries.
sample.present=false
auraDriver.onEvent(auraDriver,"UNIT_PET","player")
assert(not ownBar.shown)
reset();storm();assert(next(auraReads)==nil);report("dismissed pet foreign600")
sample.present=true;sample.name="Ash"
auraDriver.onEvent(auraDriver,"UNIT_PET","player")
assert(ownBar.shown and ownBar.petName.text=="Ash")
ownAuras={{dispelName="Poison",icon=44}}
reset();event("pet");assert(ownBar.dispel.shown and ownBar.dispel.texture==44);report("replacement pet aura")
-- Native owner rebind invalidates the old named recipient, even after an
-- ordinary GUID-alias event. The marker cannot remain on a recycled plate.
AT.SetFriendlyPetBarNames("Cat")
assert(namedBar.shown)
currentName="Other"
reset();event("party1pet")
assert(not namedBar.shown and not namedBar.dispel.shown);report("named owner invalidated")
reset();storm();assert(next(auraReads)==nil);report("invalidated named receipt foreign600")
AT.SetFriendlyPetBarNames("")
AT.db.petBarEnabled=false;AT.RefreshPetBar()
assert(not auraDriver.events.UNIT_AURA);reset();report("disabled no subscription")
