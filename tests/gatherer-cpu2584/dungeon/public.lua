local source,target,catalog,scenario=...
local frames,timers={},{}
local combat,inside=true,true
local secret={}
issecretvalue=function(v)return rawequal(v,secret) end
local counters={instance=0,info=0,health=0,macro=0,timer=0,edit=0,lock=0}
local now=1
GetTime=function()return now end
IsInInstance=function()counters.instance=counters.instance+1;return inside,"party" end
GetInstanceInfo=function()counters.info=counters.info+1;return "The Stockade","party",1,"Normal",5,0,false,34 end
InCombatLockdown=function()counters.lock=counters.lock+1;return combat end
IsInRaid=function()return false end
GetLocale=function()return "enUS" end
local units={}
local function boss(u,id,label,hp)
 units[u]={id=id,label=label,hp=hp,mark=nil}
end
UnitExists=function(u)return units[u]~=nil end
UnitGUID=function(u)local a=units[u];return a and "Creature-0-1-2-34-"..a.id.."-0" end
UnitCreatureID=function(u)local a=units[u];return a and a.id end
UnitName=function(u)local a=units[u];return a and a.label end
UnitHealth=function(u)counters.health=counters.health+1;return units[u] and units[u].hp end
UnitHealthMax=function()return 100 end
UnitIsDeadOrGhost=function(u)return units[u] and units[u].hp==0 or false end
UnitCanAttack=function(_,u)return units[u]~=nil end
UnitIsPlayer=function()return false end
UnitClassification=function()return "elite" end
GetRaidTargetIndex=function(u)return units[u] and units[u].mark end
CanBeRaidTarget=function()return true end
CheckInteractDistance=function()return true end
UnitDistanceSquared=function()return 4,true end
C_NamePlate={GetNamePlates=function()return {}end}
GetNumMacros=function()return 0,0 end
GetMacroInfo=function()return nil end
EditMacro=function()counters.edit=counters.edit+1;error("unexpected native edit")end
CreateMacro=EditMacro
SlashCmdList={}
C_Timer={After=function(dt,fn)counters.timer=counters.timer+1;timers[#timers+1]={at=now+dt,fn=fn}end}
local function tick(dt)
 local finish=now+dt
 while true do
  table.sort(timers,function(a,b)return a.at<b.at end)
  if not timers[1] or timers[1].at>finish then break end
  local t=table.remove(timers,1);now=t.at;t.fn()
 end
 now=finish
end
CreateFrame=function()
 local f={events={},shown=true}
 function f:RegisterEvent(e)self.events[e]=true end
 function f:UnregisterEvent(e)self.events[e]=nil end
 function f:SetScript(k,v)self[k]=v end
 function f:Show()self.shown=true end
 function f:Hide()self.shown=false end
 frames[#frames+1]=f;return f
end
local AT={db={enabled=true,bossAutoMark=true,bossMarkPing=false},char={}}
assert(loadfile(catalog))("NQT",AT);assert(loadfile(source))("NQT",AT);assert(loadfile(target))("NQT",AT)
local original=AT.RefreshBossActionBar
AT.RefreshBossActionBar=function(...)counters.macro=counters.macro+1;return original(...)end
if scenario=="default-off" then AT.db.bossAutoMark=false end
AT.InitBossTargetMarking()
local f=frames[#frames]
local function fire(e,...)assert(f.events[e],e);f.OnEvent(f,e,...)end
local function zero()for k in pairs(counters)do counters[k]=0 end end
local function body()local active,text,why=AT.GetBossTargetMacro(false,false);assert(active,why);return text or ""end
if scenario=="friendly-combat-storm" then
 local friendly={"player","party1","party2","party3","party4","pet","partypet1","partypet2","partypet3","partypet4"}
 zero()
 for i=1,600 do fire("UNIT_HEALTH",friendly[(i-1)%#friendly+1]);fire("UNIT_FLAGS",friendly[(i-1)%#friendly+1]);tick(.025) end
 tick(1)
 assert(counters.health==0 and counters.edit==0)
elseif scenario=="boss-death-combat" then
 boss("boss1",1696,"Targorr the Dread",0);fire("UNIT_HEALTH","boss1")
 units.boss1=nil;tick(.2);combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2)
 local b=body();assert(not b:find("Targorr the Dread",1,true),"dead boss not retired");assert(b:find("Hamhock",1,true),"next boss absent")
elseif scenario=="target-death-combat" then
 boss("target",1696,"Targorr the Dread",0);fire("UNIT_FLAGS","target");units.target=nil
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(body():find("Hamhock",1,true))
elseif scenario=="nameplate-death-combat" then
 boss("nameplate1",1696,"Targorr the Dread",0);fire("NAME_PLATE_UNIT_ADDED","nameplate1");fire("UNIT_HEALTH","nameplate1")
 units.nameplate1=nil;fire("NAME_PLATE_UNIT_REMOVED","nameplate1");combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2)
 assert(body():find("Hamhock",1,true))
elseif scenario=="party-target-positive" then
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.3)
 boss("party1target",1717,"Hamhock",100)
 fire("UNIT_TARGET","party1");tick(.3);assert(body():find("Hamhock",1,true),"party target not preserved")
elseif scenario=="mark-positive" then
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.3)
 boss("target",1696,"Targorr the Dread",100);fire("PLAYER_TARGET_CHANGED");tick(.3)
 local b=body();assert(b:find("Targorr the Dread",1,true) or b:find("/tm",1,true))
 units.target.mark=8;fire("RAID_TARGET_UPDATE");assert(counters.macro>0)
 boss("nameplate3",1717,"Hamhock",100);fire("NAME_PLATE_UNIT_ADDED","nameplate3");tick(.3);assert(body()~="")
elseif scenario=="combat-entry-before-queued-timer" then
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.3);zero()
 fire("UNIT_FLAGS","party1");combat=true;fire("PLAYER_REGEN_DISABLED");tick(.2)
 local before=counters.macro
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2)
 assert(counters.macro==before+1,"regen failed to refresh")
elseif scenario=="unknown-combat-preserves-retry" then
 combat=secret;fire("UNIT_HEALTH","party1");tick(.2);assert(counters.edit==0)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(counters.macro>=1)
elseif scenario=="opaque-unit-payload" then
 zero();fire("UNIT_FLAGS",secret);tick(.2);assert(counters.health==0 and counters.edit==0)
elseif scenario=="outside-dungeon-events-removed" then
 inside=false;fire("PLAYER_ENTERING_WORLD");assert(not f.events.UNIT_HEALTH and not f.events.UNIT_FLAGS and not f.shown)
elseif scenario=="default-off" then
 assert(not f.events.UNIT_HEALTH and not f.events.UNIT_FLAGS and not f.events.NAME_PLATE_UNIT_ADDED and not f.shown)
 zero();tick(15);assert(counters.macro==0 and counters.timer==0 and counters.info==0)
elseif scenario=="living-health-then-zero" then
 boss("nameplate1",1696,"Targorr the Dread",20)
 fire("NAME_PLATE_UNIT_ADDED","nameplate1");fire("UNIT_HEALTH","nameplate1")
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(body():find("Targorr the Dread",1,true) or body():find("/tm",1,true))
 combat=true;fire("PLAYER_REGEN_DISABLED");units.nameplate1.hp=0;fire("UNIT_HEALTH","nameplate1");units.nameplate1=nil
 fire("NAME_PLATE_UNIT_REMOVED","nameplate1");combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(body():find("Hamhock",1,true))
elseif scenario=="kill-receipt-party" then
 fire("PARTY_KILL","Player-1-111","Creature-0-1-2-34-1696-0")
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(body():find("Hamhock",1,true))
elseif scenario=="kill-receipt-unit" then
 fire("UNIT_DIED","Creature-0-1-2-34-1696-0")
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(body():find("Hamhock",1,true))
elseif scenario=="unsuccessful-encounter" then
 fire("ENCOUNTER_END",2757,"Targorr the Dread",1,5,0)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(body():find("Targorr the Dread",1,true),"failed encounter retired a living boss")
elseif scenario=="native-roster-party-target-after-combat" then
 boss("party1target",1696,"Targorr the Dread",100)
 fire("UNIT_TARGET","party1");fire("GROUP_ROSTER_UPDATE");tick(.2)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(body():find("Targorr the Dread",1,true) or body():find("/tm",1,true))
elseif scenario=="unknown-lockdown-then-combat-then-open" then
 combat=nil;fire("UNIT_HEALTH","party1");tick(.2)
 combat=true;fire("PLAYER_REGEN_DISABLED");fire("UNIT_HEALTH","party1");tick(.2)
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(counters.macro>=1 and counters.edit==0)
elseif scenario=="positive-enemy-nameplate-storm" then
 boss("nameplate1",1696,"Targorr the Dread",100)
 fire("NAME_PLATE_UNIT_ADDED","nameplate1");zero()
 for i=1,120 do units.nameplate1.hp=100-i%50;fire("UNIT_HEALTH","nameplate1");tick(.025) end
 assert(counters.health==120 and counters.edit==0)
 units.nameplate1.hp=0;fire("UNIT_HEALTH","nameplate1");units.nameplate1=nil;fire("NAME_PLATE_UNIT_REMOVED","nameplate1")
 combat=false;fire("PLAYER_REGEN_ENABLED");tick(.2);assert(body():find("Hamhock",1,true))
else error("unknown case")end
print("PASS",scenario,counters.instance,counters.info,counters.health,counters.macro,counters.timer,counters.edit,counters.lock)
