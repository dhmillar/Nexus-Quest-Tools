local AT={}
assert(loadfile("tools/guide-catchup-prototype.lua"))("NQT",AT)
local fn=AT.PlanGuidePrerequisiteCatchup
assert(loadfile("NQT/NQTDB.lua"))("NQT",AT)
local real=AT.NQTDB.RecordedStartPrerequisites
assert(real[95615][1]==95613 and real[95613][1]==95603)
assert(real[95775][1]==95770 and real[95770][1]==95748)
local state,starts,denied,eligible={},{},{},{}
local fixed={map=2521,x=.4,y=.6,entity=999999,kind="npc",certainty="verified_fixed"}
local ctx={strict=real,
 state=function(q)return state[q] or "unknown" end,
 eligible=function(q) if eligible[q]~=nil then return eligible[q] end; return denied[q]~=true end,
 start=function(q)return starts[q] end}
local function fail(q,msg) local r,e=fn(q,ctx); assert(not r and e==msg,tostring(e).." expected "..msg) end
state[95615],state[95613],state[95603]="absent","absent","unknown"
fail(95615,"unknown_completion")
state[95603]="absent";fail(95615,"unverified_start")
starts[95603]={map=2521,x=.4,y=.6,entity=1,kind="npc",certainty="roaming"}
fail(95615,"unverified_start")
starts[95603]=fixed
local p=assert(fn(95615,ctx));assert(p.next.id==95603 and p.next.action=="pick_up")
assert(#p.steps==2 and p.steps[2].id==95613 and p.steps[2].action=="locked")
state[95603]="held";p=assert(fn(95615,ctx));assert(p.next.action=="continue_held" and p.next.start==nil)
state[95603]="complete";starts[95613]=fixed;p=assert(fn(95615,ctx));assert(p.next.id==95613)
state[95613]="complete";fail(95615,"already_unlocked")
state[95613]="absent";denied[95613]=true;fail(95615,"prerequisite_ineligible")
denied[95613]=nil;state[95615]="held";fail(95615,"goal_not_absent")
state[95615]="absent"
ctx.strict={[95615]={95613},[95613]={95615}};fail(95615,"cycle")
ctx.strict={};fail(95615,"no_strict_chain")
ctx.strict=real;state[95775],state[95770]="absent","held"
p=assert(fn(95775,ctx));assert(#p.steps==1 and p.next.id==95770 and p.next.action=="continue_held")
state[95748],state[95770]="absent","absent"
-- Repeat-build exact Horde offer/actor relationship, independently observed:
-- Efficient Games (CC BY 4.0) 70888, 70938, 70959; actor 2519 is Kin'weelay.
starts[95748]={map=1434,x=.3225,y=.2781,entity=2519,kind="npc",certainty="verified_fixed"}
p=assert(fn(95775,ctx));assert(p.next.id==95748 and p.next.start.entity==2519 and p.steps[2].id==95770)
ctx.nativeOffer=function(q)return q==95775 end;fail(95775,"native_offer")
ctx.nativeOffer=nil;eligible[95748]=false;fail(95775,"prerequisite_ineligible")
print("catch-up: shipped strict edges, tri-state, no roaming/unverified start, faction gate, cycles, preserves held and step order")
