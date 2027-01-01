local function resetCounts()
 classReads,lockReads,clockReads=0,0,0
 return {writes=writes,reads=reads,queue=#queued,frames=#all}
end
local function unchanged(before)
 assert(writes==before.writes and reads==before.reads and #queued==before.queue and #all==before.frames,"no-op changed native state, timers, or frame allocations")
end
local function metrics()
 print("COUNTS",SCENARIO,classReads,lockReads,clockReads,reads,writes,#queued,#all)
end
local function pulse(dt)now=now+dt end
local function dispatch(e,u)
 assert(all[2].events[e],"native event not registered: "..e)
 local handler=assert(all[2].scripts.OnEvent);handler(all[2],e,u)
end
local function drain()
 local previous=queued;queued={}
 for _,fn in ipairs(previous)do fn()end
end
if SCENARIO=="foreign-power-out-of-combat" then
 local b=resetCounts()
 for i=1,600 do pulse(.025);dispatch("UNIT_POWER_UPDATE",i%2==0 and "party1" or "nameplate1") end
 unchanged(b);metrics()
elseif SCENARIO=="foreign-power-in-combat" then
 combat=true;dispatch("PLAYER_REGEN_DISABLED");drain()
 local b=resetCounts()
 for i=1,600 do pulse(.025);dispatch("UNIT_POWER_UPDATE",i%2==0 and "party2" or "target") end
 unchanged(b);metrics()
elseif SCENARIO=="combat-player-power-and-spell-notifications" then
 combat=true;dispatch("PLAYER_REGEN_DISABLED");drain()
 local b=resetCounts()
 for i=1,600 do
  pulse(.025);dispatch("UNIT_POWER_UPDATE","player")
  dispatch("SPELL_UPDATE_COOLDOWN");dispatch("SPELL_UPDATE_USABLE")
 end
 unchanged(b);metrics()
elseif SCENARIO=="native-player-power-out-of-combat" then
 local b=resetCounts()
 dispatch("UNIT_POWER_UPDATE","player");assert(#queued==b.queue+1)
 dispatch("UNIT_POWER_UPDATE","player");assert(#queued==b.queue+1)
 pulse(.4);drain();assert(#queued==0)
 assert(manual.attrs.macrotext1==originalMacro);metrics()
elseif SCENARIO=="native-spell-out-of-combat" then
 local b=resetCounts();dispatch("SPELL_UPDATE_COOLDOWN");dispatch("SPELL_UPDATE_USABLE")
 assert(#queued==b.queue+1);pulse(.4);drain();assert(#queued==0)
 assert(manual.attrs.macrotext1==originalMacro);metrics()
elseif SCENARIO=="opaque-nil-native-unit-negative" then
 local b=resetCounts()
 dispatch("UNIT_POWER_UPDATE","opaque");dispatch("UNIT_POWER_UPDATE",nil);dispatch("UNIT_POWER_UPDATE",{})
 unchanged(b);metrics()
elseif SCENARIO=="combat-unknown-has-no-protected-write" then
 combat=nil;local b=resetCounts();dispatch("UNIT_POWER_UPDATE","player")
 assert(#queued==b.queue+1);pulse(.4);drain();metrics()
 assert(manual.attrs.macrotext1==originalMacro or manual.attrs.macrotext1==nil)
 combat=false;dispatch("PLAYER_REGEN_ENABLED");assert(manual.attrs.macrotext1==originalMacro)
elseif SCENARIO=="combat-positive-aura-and-regen" then
 combat=true;dispatch("PLAYER_REGEN_DISABLED");drain();local b=resetCounts()
 active="Poison";pulse(1);dispatch("UNIT_AURA","player")
 assert(countHalo()==12 and writes==b.writes and reads>b.reads)
 local glowWrites=writes
 for i=1,90 do dispatch("UNIT_POWER_UPDATE","party1");dispatch("SPELL_UPDATE_COOLDOWN") end
 assert(countHalo()==12 and writes==glowWrites)
 active=nil;pulse(1);dispatch("UNIT_AURA","player");assert(countHalo()==0 and writes==glowWrites)
 combat=false;dispatch("PLAYER_REGEN_ENABLED");assert(manual.attrs.macrotext1==originalMacro)
 metrics()
elseif SCENARIO=="owner-retirement-precedes-foreign-power" then
 local b=resetCounts()
 AT.char=nil
 dispatch("UNIT_POWER_UPDATE","party1")
 assert(writes>b.writes,"old owned action not retired")
 assert(manual.attrs.type1==nil or not manual.shown or not manual.mouse,"old secure action remains armed")
 metrics()
else error("unknown scenario") end
print("PASS SMARTBUFF CPU",SCENARIO)
