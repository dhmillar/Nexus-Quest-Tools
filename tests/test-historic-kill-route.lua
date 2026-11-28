local AT={db={enabled=true},char={}}
local q,map,ready=216,1440,false
local SECRET,live={},{}
function GetLocale()return "enUS" end
function issecretvalue(v)return v==SECRET end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return false,"none"end
C_Timer={After=function()end}
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end}
C_QuestLog={IsOnQuest=function(id)return id==q end,ReadyForTurnIn=function()return ready end,GetQuestObjectives=function()return live end}
for _,f in ipairs({"Quests","QuestMobData","QuestMobs","LevelGuideData","NQTDB"}) do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
if not (AT.NQTDB.ExactDuplicateApproaches[q] and AT.NQTDB.ExactDuplicateApproaches[q][1] and AT.NQTDB.ExactDuplicateApproaches[q][1][6]) then assert(loadfile('NQT/NQTDBHistoricWalkSpots.lua'))('NQT',AT) end
local ref=AT.NQTDB.ExactDuplicateApproaches[q]
local mob=AT.QuestMobData.creatures[3925][1]
local function check(want)
 local rs=AT.GetObservedQuestObjectiveSpots(q,map) or {}
 assert(#rs==(want and #ref[want][4] or 0),"point count "..#rs)
 if want then assert(rs[1]==ref[want][4][1],"wrong mob approach") end
end
local a={type="monster",numRequired=12,finished=false,objectiveID=ref[2][6]}
live={a};check(2)
a.objectiveID=ref[1][6];check(1)
a.npcID=3924;check(false)
a.npcID=nil;a.objectiveId=ref[2][6];check(false)
a.objectiveId=nil;a.objectiveID=SECRET;check(false)
a.objectiveID=nil;check(false)
a.text=mob.." slain: 0/12";check(1)
a.objectiveID=ref[2][6];check(false)
a.objectiveID=nil;a.finished=true;check(false)
a.finished=false;ready=true;check(false)
ready=false;a.text="slain";check(false)
a.text=nil;a.npcID=3924;check(2)
print("PASS historical kill approaches: exact public record ID, reordered equal counts, exact real mob label, conflicting/secret IDs, completed/unknown excluded")

