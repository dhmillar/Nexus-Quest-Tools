local _,candidate=...
local AT={}
assert(loadfile(candidate.."/NQT/LevelGuideTop10Chart.lua"))("NQT",AT)
for _,w in ipairs({420,692,831,1080,1671})do
 for _,g in ipairs({
  {count=2,xp=3377,questXP=2000,killXP=1377,known=2,killKnown=2,killUnknown=0,unknown=0},
  {count=2,xp=2000,questXP=2000,killXP=0,known=2,killKnown=0,killUnknown=3,unknown=0},
  {count=2,xp=0,questXP=0,killXP=0,known=1,killKnown=0,killUnknown=0,unknown=0},
  {count=2,xp=1000,questXP=1000,killXP=0,known=0,killKnown=0,killUnknown=3,unknown=1},
 })do
  local l=AT.Top10ZoneGraphLayout(w,128,g,3377)
  assert(l.graphW/w>.59 and l.graphW/w<.67)
  assert(l.dataX>l.graphX+l.graphW and l.dataX+l.dataW<=w)
  assert(l.questW+l.killW<=l.graphW)
  if g.killUnknown==3 and g.killKnown==0 then assert(l.partial and not l.combatKnown and l.killW==0)end
  if g.xp==3377 then assert(l.questW+l.killW==l.graphW and l.questW>l.killW and l.killW>0)end
  if g.xp==0 then assert(l.known and l.combatKnown and l.questW==0 and l.killW==0)end
  assert(AT.Top10ZoneGraphLayout(w,128,g,0).questW==0,"unavailable scale drew full bar")
 end
end
print("PASS 20 chart-model geometry cases (5 widths x 4 known/partial/zero/unknown states) and no-scale safe display")
