local AT={db={enabled=true},char={}}
local id,map,ready=905,1413,false
local row,hidden,locale={},{},"enUS"
function issecretvalue(v)return v==hidden end
function GetLocale()return locale end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return false,"none"end
C_Timer={After=function()end};C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end}
C_QuestLog={IsOnQuest=function(q)return q==id end,GetQuestObjectives=function()return row end,ReadyForTurnIn=function()return ready end}
for _,f in ipairs({"NQTDB","Quests"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local a=AT.NQTDB.ExactDuplicateApproaches[id]
local function check(i)local z=AT.GetObservedQuestObjectiveSpots(id,map)or{};if i then assert(z[1]==a[i][4][1] and #z==#a[i][4])else assert(#z==0)end end
local o={type="gameObject",numRequired=1,text="Visit Red Raptor Nest: 0/1",finished=false};row={o}
check(3);o.text="0/1 Visit Yellow Raptor Nest";check(2);o.text="Visit Blue Raptor Nest";check(1)
o.text="Raptor Nest";check(false);o.text=hidden;check(false)
o.text="Visit Blue Raptor Nest";o.objectiveID=123;check(false)
o.objectiveID=hidden;check(false);o.objectiveID=nil;o.objectID=0;check(false)
o.objectID=nil;row={o,o};check(false);row={o};locale="deDE";check(false);o.objectID=6907;check(1)
o.objectID=nil;o.objectiveID=380718;check(3);ready=true;check(false);ready=false
locale="enUS";o.objectiveID=nil;o.finished=true;check(false);o.finished=false
id=6381;map=1442;a=AT.NQTDB.ExactDuplicateApproaches[id];o.numRequired=10;o.text="Gaea seed planted: 2/10";check(1)
print("PASS exact labeled object credit, reversed equal-count rows, numbers/locale/secret/conflicts/duplicates/complete; no name or count guessing")
