local path=assert(SOURCE);assert(loadfile(path))("NQT",AT);AT.InitSmartBuff()
local driver,manual
for _,f in ipairs(all)do if f.events.UNIT_AURA and f.scripts.OnEvent then driver=f end;if f.secure and f.attrs.type1=="macro" then manual=f end end
assert(driver and manual and #native==1 and declared==1)
local n=native[1];local original=manual.attrs.macrotext1
local function dispatch(e,u)assert(driver.events[e],e);driver.scripts.OnEvent(driver,e,u)end
local function expect(glow,label)
 assert(engineGlow()==glow,CASE.." "..label.." expected "..glow.." got "..engineGlow());assert(visualReads==0)
end
local function enter()
 combat=true;secret=true;dispatch("PLAYER_REGEN_DISABLED")
end
local function drain()
 local callbacks=queued;queued={}
 for _,fn in ipairs(callbacks)do fn()end
end
local noWrites,noReads=writes,reads
if CASE=="first-entry-already-current-target" then
 targetExists=true;targetFriendly=true;targetDead=false;targetSchool="Poison";ownSchool="Curse"
 enter();expect(4,"first combat without aura tick")
 assert(n.unit=="target" and n.active~=false and n.enabled)
 targetSchool=nil;dispatch("UNIT_AURA","target");expect(0,"native removes")
elseif CASE=="opaque-target-existence-then-faction" then
 ownSchool="Poison";enter();expect(4,"self")
 targetExists="opaque";dispatch("PLAYER_TARGET_CHANGED");expect(0,"unknown target existence")
 assert(not n.enabled and not n.host.shown)
 targetExists=true;targetFriendly=false;targetDead=false;dispatch("UNIT_FACTION","target");expect(4,"known hostile self")
 assert(n.unit=="player")
elseif CASE=="opaque-target-death-then-flags" then
 ownSchool=nil;targetExists=true;targetFriendly=true;targetDead=false;targetSchool="Poison";enter();expect(4,"target")
 targetDead="opaque";dispatch("UNIT_FLAGS","target");expect(0,"unknown death")
 targetDead=false;dispatch("UNIT_FLAGS","target");expect(4,"known alive")
elseif CASE=="ordinary-owner-absent-and-restored" then
 ownSchool="Poison";enter();expect(4,"own")
 local char=AT.char;AT.char=nil
 dispatch("UNIT_AURA","player")
 expect(0,"owner absent");assert(not n.enabled and not n.host.shown)
 AT.char=char
 combat=false;secret=false;AT.RefreshSmartBuff();assert(not n.enabled)
 noWrites,noReads=writes,reads
 enter();expect(4,"rearmed same owner")
elseif CASE=="spell-learned-notification-recovery" then
 ownSchool="Poison";enter();expect(4,"own")
 learned[8946]=false
 local f=IsPlayerSpell
 IsPlayerSpell=function(id)if id==8946 then return "opaque"end return f(id)end
 dispatch("SPELLS_CHANGED");now=101;drain();expect(0,"learned unknown")
 assert(not n.enabled and not n.host.shown,"native overlay must retire rather than rely on mock learned filtering")
 IsPlayerSpell=f;learned[8946]=true;now=102
 dispatch("SPELLS_CHANGED");drain();expect(4,"learned positive again")
elseif CASE=="host-hide-refused-container-disable" then
 ownSchool="Poison";enter();expect(4,"own")
 local hide=n.host.Hide
 n.host.Hide=function()return false end
 targetExists="opaque";dispatch("PLAYER_TARGET_CHANGED");expect(0,"host hide refused but container disabled")
 assert(not n.enabled)
 n.host.Hide=hide;targetExists=false;dispatch("PLAYER_TARGET_CHANGED");expect(4,"recover")
elseif CASE=="container-disable-refused-host-hide" then
 ownSchool="Poison";enter();expect(4,"own")
 local enable=n.container.SetEnabled
 n.container.SetEnabled=function(self,v)if v==false then return false end return enable(self,v)end
 targetExists="opaque";dispatch("PLAYER_TARGET_CHANGED");expect(0,"disable refused but host hidden")
 assert(not n.host.shown)
 n.container.SetEnabled=enable;targetExists=false;dispatch("PLAYER_TARGET_CHANGED");expect(4,"recover")
elseif CASE=="master-toggle-in-combat" then
 ownSchool="Poison";enter();expect(4,"own")
 AT.db.enabled=false;AT.RefreshSmartBuff();expect(0,"master off")
 assert(not n.enabled and not n.host.shown)
 AT.db.enabled=true;AT.RefreshSmartBuff();expect(4,"master on ordinary same owner")
else error(CASE)end
assert(writes==noWrites,"secure write during combat")
assert(reads==noReads,"restricted aura read")
assert(manual.attrs.macrotext1==original,"secure macro changed")
print("PASS INDEPENDENT NATIVE",CASE,#native,declared,visualReads)
