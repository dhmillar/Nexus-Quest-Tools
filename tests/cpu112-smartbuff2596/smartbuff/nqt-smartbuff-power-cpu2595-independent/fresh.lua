local function resetCounts()
 classReads,lockReads,clockReads=0,0,0
 return {writes=writes,reads=reads,queue=#queued,frames=#all}
end
local function dispatch(e,u)
 assert(all[2].events[e],"actual native event not registered: "..e)
 local handler=assert(all[2].scripts.OnEvent);handler(all[2],e,u)
end
local function drain()
 local previous=queued;queued={}
 for _,fn in ipairs(previous)do fn()end
end
local function arm()
 assert(manual.attrs.type1=="macro" and manual.attrs.macrotext1==originalMacro and manual.mouse and manual.shown)
end
if SCENARIO=="native-lost-timer-literal-player-repair" then
 local savedAfter=C_Timer.After
 dispatch("UNIT_POWER_UPDATE","player");assert(#queued==1)
 local lost=queued[1];queued={};now=now+.7
 local b=resetCounts();dispatch("UNIT_POWER_UPDATE","party1");assert(#queued==0 and writes==b.writes and reads==b.reads)
 dispatch("UNIT_POWER_UPDATE","player");assert(#queued==1)
 lost();assert(#queued==1);now=now+.4;drain();assert(#queued==0);arm()
elseif SCENARIO=="native-accepted-before-combat-first-alert" then
 dispatch("SPELL_UPDATE_COOLDOWN");assert(#queued==1)
 combat=true;dispatch("PLAYER_REGEN_DISABLED")
 local b=resetCounts();now=now+.1;active="Poison";dispatch("UNIT_AURA","player")
 assert(countHalo()==12 and writes==b.writes)
 for i=1,90 do dispatch("UNIT_POWER_UPDATE","player");dispatch("SPELL_UPDATE_USABLE") end
 assert(countHalo()==12 and writes==b.writes)
 now=now+.4;drain();assert(countHalo()==12 and writes==b.writes)
 combat=false;active=nil;dispatch("PLAYER_REGEN_ENABLED");arm();assert(countHalo()==0)
elseif SCENARIO=="native-combat-opaque-then-regen" then
 combat="opaque";local b=resetCounts()
 dispatch("SPELL_UPDATE_COOLDOWN");dispatch("UNIT_POWER_UPDATE","player");assert(#queued==1)
 now=now+.4;drain();assert(writes==b.writes and #queued==0)
 combat=false;dispatch("PLAYER_REGEN_ENABLED");arm()
elseif SCENARIO=="native-lockdown-refusal-then-regen" then
 local original=InCombatLockdown;InCombatLockdown=function()error("temporary native getter refusal")end
 local b=resetCounts();dispatch("SPELL_UPDATE_USABLE");assert(#queued==1)
 now=now+.4;drain();assert(writes==b.writes and #queued==0)
 InCombatLockdown=original;combat=false;dispatch("PLAYER_REGEN_ENABLED");arm()
elseif SCENARIO=="native-profile-unavailable-combat-retirement" then
 combat=true;dispatch("PLAYER_REGEN_DISABLED");drain()
 active="Poison";now=now+.4;dispatch("UNIT_AURA","player");assert(countHalo()==12)
 local b=resetCounts();local saved=AT.db;AT.db=nil
 dispatch("UNIT_POWER_UPDATE","party1");assert(writes==b.writes and countHalo()==0)
 combat=false;dispatch("PLAYER_REGEN_ENABLED")
 assert(manual.attrs.type1==nil or not manual.shown or not manual.mouse)
 AT.db=saved;AT.RefreshSmartBuff();arm()
elseif SCENARIO=="native-timer-refusal-only-relevant-rearms" then
 local original=C_Timer.After
 local attempts=0;C_Timer.After=function(_,fn)attempts=attempts+1;return false end
 dispatch("SPELL_UPDATE_USABLE");assert(attempts==1 and #queued==0)
 for i=1,30 do dispatch("UNIT_POWER_UPDATE","raid"..i) end
 assert(attempts==1 and #queued==0)
 C_Timer.After=original;now=now+.4;dispatch("UNIT_POWER_UPDATE","player");assert(#queued==1)
 now=now+.4;drain();arm()
elseif SCENARIO=="native-debuff-setting-removal-unsubscribes" then
 AT.db.smartBuffEnabled=true;AT.db.smartBuffDruidDebuff=false
 AT.RefreshSmartBuff()
 assert(not all[2].events.UNIT_POWER_UPDATE and not all[2].events.SPELL_UPDATE_COOLDOWN and not all[2].events.SPELL_UPDATE_USABLE)
 assert(all[2].events.UNIT_AURA)
 AT.db.smartBuffDruidDebuff=true;AT.RefreshSmartBuff()
 assert(all[2].events.UNIT_POWER_UPDATE and all[2].events.SPELL_UPDATE_COOLDOWN and all[2].events.SPELL_UPDATE_USABLE);arm()
elseif SCENARIO=="native-foreign-power-guard-no-secret-token-comparison" then
 local b=resetCounts();local n=0;local saved=UnitClass
 UnitClass=function()n=n+1;return saved()end
 for i=1,120 do dispatch("UNIT_POWER_UPDATE","opaque");dispatch("UNIT_POWER_UPDATE",nil);dispatch("UNIT_POWER_UPDATE",{}) end
 assert(writes==b.writes and reads==b.reads and #queued==0)
 if EXPECT_OPT then assert(n==0 and lockReads==0 and clockReads==0) end
 arm()
else error("unknown independent scenario") end
print("PASS SMARTBUFF INDEPENDENT",SCENARIO)
