local path = assert(SOURCE)
if CASE=="missing-template" then Enum.CustomAuraButtonDispelTypeTextureStyle=nil end
if CASE=="cold-slot" then providerFailure=true end
assert(loadfile(path))("NQT",AT)
AT.InitSmartBuff()
local driver,manual
for _,f in ipairs(all) do
 if f.events.UNIT_AURA then driver=f end
 if f.secure and f.attrs.type1=="macro" then manual=f end
end
assert(driver and manual)
local function event(e,u)assert(driver.events[e]);driver.scripts.OnEvent(driver,e,u)end
local function expected(n)assert(engineGlow()==n,CASE.." expected "..n.." got "..engineGlow());assert(visualReads==0)end
if CASE=="missing-template" then
 assert(#native==0)
 Enum.CustomAuraButtonDispelTypeTextureStyle={PreserveAsset=3}
 now=101;AT.RefreshSmartBuff();assert(#native==1)
elseif CASE=="cold-slot" then
 assert(#native==1 and declared==0 and not native[1].host.shown and not native[1].enabled)
 providerFailure=false;now=101;AT.RefreshSmartBuff()
 assert(#native==2 and declared==1 and not native[1].host.shown and not native[1].enabled)
end
local live=native[#native]
assert(live and #live.registered==4)
if CASE=="filter-refusal" then
 local f=live.container.SetAuraSlotCandidateFilters
 live.container.SetAuraSlotCandidateFilters=function()error("ordinary native filter refused")end
 AT.CycleSmartDebuffLeft()
 assert(AT.GetSmartDebuffLeft()=="Remove Curse")
 combat=true;secret=true;ownSchool="Poison";event("PLAYER_REGEN_DISABLED");expected(0)
 combat=false;secret=false;live.container.SetAuraSlotCandidateFilters=f;event("PLAYER_REGEN_ENABLED")
 combat=true;secret=true;ownSchool="Curse";event("PLAYER_REGEN_DISABLED");expected(4)
elseif CASE=="provider-owner" then
 combat=true;secret=true;ownSchool="Poison";event("PLAYER_REGEN_DISABLED");expected(4)
 AT.char={};AT.RefreshSmartBuff();expected(0);assert(not live.enabled)
 combat=false;secret=false;event("PLAYER_REGEN_ENABLED")
 combat=true;secret=true;event("PLAYER_REGEN_DISABLED");expected(4)
elseif CASE=="setunit-refusal" then
 combat=true;secret=true;ownSchool="Poison";event("PLAYER_REGEN_DISABLED");expected(4)
 local f=live.container.SetUnit
 live.container.SetUnit=function()error("ordinary native unit assignment refused")end
 targetExists=true;targetFriendly=true;targetDead=false;targetSchool="Poison"
 event("PLAYER_TARGET_CHANGED");expected(0);assert(not live.enabled)
 live.container.SetUnit=f;event("UNIT_FLAGS","target");expected(4)
elseif CASE=="target-replacement" then
 combat=true;secret=true;ownSchool="Poison";event("PLAYER_REGEN_DISABLED");expected(4)
 targetExists=true;targetFriendly=true;targetSchool="Poison";event("PLAYER_TARGET_CHANGED");expected(4)
 local at=stateChanges
 targetSchool=nil;event("PLAYER_TARGET_CHANGED");expected(0)
 assert(stateChanges>at,"same native target token must request native refresh after actual replacement")
elseif CASE=="native-enable-refusal" then
 local f=live.container.SetEnabled
 live.container.SetEnabled=function(_,v)if v then error("ordinary native enable refused")else return f(_,v) end end
 combat=true;secret=true;ownSchool="Poison";event("PLAYER_REGEN_DISABLED");expected(0)
 live.container.SetEnabled=f;event("PLAYER_TARGET_CHANGED");expected(4)
elseif CASE=="native-no-repeated" then
 combat=true;secret=true;ownSchool="Poison";event("PLAYER_REGEN_DISABLED");expected(4)
 local at=stateChanges
 for i=1,600 do now=101+i*.05;event("UNIT_AURA","player") end
 expected(4);assert(stateChanges==at and #native==1 and declared==1,"no repetitive native writes/allocations")
else
 combat=true;secret=true;ownSchool="Poison";event("PLAYER_REGEN_DISABLED");expected(4)
end
assert(reads==0,"secret Lua aura read")
print("PASS fresh "..CASE)
