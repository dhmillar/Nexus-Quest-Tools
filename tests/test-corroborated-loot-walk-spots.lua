-- Quest 451 has two different collection objectives with the same 6-count signature.
local AT={db={enabled=true},char={}}
local q,map,done=451,1421,false
local live,secret={},{}
function issecretvalue(v)return v==secret end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return false,"none"end
C_Timer={After=function()end}
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end}
C_QuestLog={IsOnQuest=function(id)return q==id end,GetQuestObjectives=function()return live end,ReadyForTurnIn=function()return done end}
for _,f in ipairs({"NQTDB","Quests"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
if not (AT.NQTDB.ExactDuplicateApproaches[q] and AT.NQTDB.ExactDuplicateApproaches[q][1] and AT.NQTDB.ExactDuplicateApproaches[q][1][6]) then assert(loadfile("NQT/NQTDBCorroboratedLootWalkSpots.lua"))("NQT",AT)end
local tab=AT.NQTDB.ExactDuplicateApproaches[q]
local o={type="item",numRequired=6,finished=false};live={o}
local function check(i)
 local a=AT.GetObservedQuestObjectiveSpots(q,map)or{}
 if i then assert(#a==#tab[i][4] and a[1]==tab[i][4][1],"incorrect verified collection objective") else assert(#a==0,"unproved collection spot leaked")end
end
check(false)
o.itemID=3256;check(1);o.itemID=3257;check(2)
o.objectiveID=tab[1][6];check(false)
o.itemID=nil;check(1);o.objectiveID=nil;o.text="exact other item"
function AT.ResolveRankQuestObjectiveItem(_,_,name)if name=="exact other item"then return 3257 end end
check(2);o.itemID=secret;check(false)
o.itemID=nil;done=true;check(false);done=false;o.finished=true;check(false)
o.finished=false;o.type="monster";check(false)
print("PASS actual corroborated corpse-item approaches: distinct six-count items, record and label identity, secret/conflict/complete/type guards")

q,map,done=1221,1413,false
local a=AT.NQTDB.ExactDuplicateApproaches[q]
assert(a and a[2] and a[3] and a[4])
for _,i in ipairs({2,3,4}) do
 local o={type="item",numRequired=1,finished=false,objectiveID=a[i][6]};live={o}
 local v=AT.GetObservedQuestObjectiveSpots(q,map)
 assert(#v==#a[i][4] and v[1]==a[i][4][1],"equal-count object sources crossed")
 o.objectiveID=nil
 assert(#AT.GetObservedQuestObjectiveSpots(q,map)==0,"amount alone cannot select object pickup")
end
print("PASS exact quest-object item witnesses remain distinct even when two items came from one container")
for _,f in ipairs({{88,1429,1006,380912},{425,1421,3621,380270},{1054,1440,5544,381009}}) do
 q,map,done=f[1],f[2],false
 local row=assert(AT.NQTDB.ExactDuplicateApproaches[q][1]);assert(row[2]==f[3] and row[6]==f[4])
 local o={type="item",numRequired=1,finished=false,objectiveID=f[4]};live={o}
 assert(AT.GetObservedQuestObjectiveSpots(q,map)[1]==row[4][1])
 o.itemID=f[3]+1;assert(#AT.GetObservedQuestObjectiveSpots(q,map)==0)
 o.itemID=f[3];o.finished=true;assert(#AT.GetObservedQuestObjectiveSpots(q,map)==0)
end
print("PASS corroborated rare quest drops, exact current objective identity and completion guards")
