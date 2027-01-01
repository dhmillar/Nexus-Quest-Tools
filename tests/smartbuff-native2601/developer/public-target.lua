local targetExists,targetFriendly,targetDead=false,false,false
local party=false
local ownAura,targetAura,partyAura=nil,nil,nil
function UnitExists(u)return u=="player" or u=="target" and targetExists or u=="party1" and party or false end
function UnitCanAssist(_,u)return u=="player" or u=="target" and targetFriendly or u=="party1" and party or false end
function UnitIsDeadOrGhost(u)return u=="target" and targetDead or false end
function GetNumSubgroupMembers()return party and 1 or 0 end
C_UnitAuras.GetAuraDataByIndex=function(u,i,filter)
    assert(not secret and not indexSecret and filter=="HARMFUL|RAID")
    reads=reads+1
    local school=u=="player" and ownAura or u=="target" and targetAura or u=="party1" and partyAura
    if i==1 and school then return {isHarmful=true,dispelName=school} end
end
assert(loadfile(path))("NQT",AT)
AT.InitSmartBuff()
local driver
for _,f in ipairs(all) do if f.events.UNIT_AURA and f.scripts.OnEvent then driver=f end end
assert(driver)
local function event(e,u)assert(driver.events[e]);driver.scripts.OnEvent(driver,e,u)end
local function haloCount()
 local n=0;for _,o in ipairs(all) do if o.color and o:IsVisible() then n=n+1 end end;return n
end
combat=true; event("PLAYER_REGEN_DISABLED")
local oldWrites=writes
local function check(expected,label)
  local actual=haloCount()
  if BASELINE and label=="out-of-group target first aura" then assert(actual==0);print("RED baseline "..label)
  else assert(actual==expected,label.." expected "..expected.." got "..actual);print("PASS "..label)end
end
targetExists=true;targetFriendly=true;targetAura="Poison";now=101
event("PLAYER_TARGET_CHANGED")
event("UNIT_AURA","target")
check(12,"out-of-group target first aura")
targetAura=nil;now=102;event("UNIT_AURA","target");check(0,"ordinary target removal")
targetFriendly=false;targetAura="Poison";now=103;event("PLAYER_TARGET_CHANGED");check(0,"hostile not glow")
targetFriendly=true;targetDead=true;now=104;event("PLAYER_TARGET_CHANGED");check(0,"dead target not glow")
targetDead=false;targetAura="Curse";now=105;event("UNIT_AURA","target");check(0,"wrong school target")
targetAura="opaque";now=106;event("UNIT_AURA","target");check(0,"opaque target")
targetExists=false;party=true;partyAura="Poison";now=107;event("GROUP_ROSTER_UPDATE");event("UNIT_AURA","party1");check(12,"ordinary group advisory preserved")
partyAura=nil;now=108;event("UNIT_AURA","party1");check(0,"group removal")
ownAura="Poison";now=109;event("UNIT_AURA","player");check(12,"ordinary self recovery")
assert(writes==oldWrites,"protected writes")
