local root,candidate=...
local AT={}
assert(loadfile(candidate.."/NQT/LevelGuideXPProjection.lua"))("NQT",AT)
local c={level=7,xp=0,maximum=AT.GetForeverLevelXPThreshold(7),version="1.60.1"}
local function p(g)return AT.ProjectLevelingBudgetGroup(g,c)end
local a=p({count=2,known=2,unknown=0,xp=3377,killKnown=2,killUnknown=0})
assert(a.zoneXP==3377 and a.unknownRewards==0 and a.scope:find("combat XP",1,true))
local b=p({count=2,known=1,unknown=1,xp=1000,killKnown=1,killUnknown=2})
assert(b.zoneXP==1000 and b.unknownRewards==3)
local d=p({count=2,known=0,unknown=2,xp=1377,killKnown=2,killUnknown=0})
assert(d.zoneXP==1377 and d.unknownRewards==2)
assert(p({count=2,known=0,unknown=2,xp=0,killKnown=0,killUnknown=2}).status=="unavailable")
local e=p({count=2,known=2,unknown=0,xp=2000})
assert(e.zoneXP==2000 and e.scope=="Quest XP budget at current reward values")
print("PASS 5 projection cases: combined, partial, combat-only known, unknown-only, unchanged quest-only")
