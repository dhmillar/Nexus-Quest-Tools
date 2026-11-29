-- Validate the deployed exact set and both faction decisions, including real neutral town coordinates from the same evidence.
local AT={}
local side,world=1,0
local function v(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=v
C_Map={GetWorldPosFromMapPos=function(_,p)local x,y=p:GetXY();return world,v(x,y)end}
function UnitFactionGroup()return side==1 and "Alliance" or side==2 and "Horde" or nil end
for _,f in ipairs({"NQTDB","NQTDBWalking"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local function point(x,y)return {map=1,x=x,y=y}end
local count=0
for w,areas in pairs(AT.NQTDB.FactionSettlementHazards)do
 world=w
 for _,r in ipairs(areas)do
  local start=point(r[2]-5,r[3]);local finish=point(r[4]+5,r[3]);count=count+1
  side=r[1];assert(AT.IsFactionWalkSegmentSafe(start,finish),"friendly row blocked")
  side=3-r[1];assert(not AT.IsFactionWalkSegmentSafe(start,finish),"hostile boundary tangency must block")
  side=nil;assert(not AT.IsFactionWalkSegmentSafe(start,finish),"unread faction must not assume friendly land")
 end
end
assert(count==39)
for _,t in ipairs({{1,-983.3,-3796.5},{0,-14444.6,488}})do
 world=t[1];local p=point(t[2],t[3])
 for s=1,2 do side=s;assert(AT.IsFactionWalkSegmentSafe(p,p),"neutral Ratchet/Booty Bay blocked")end
end
print("PASS both factions and exact hostile-box boundaries for all 39 settlements; Ratchet and Booty Bay remain neutral")
