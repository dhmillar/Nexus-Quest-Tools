-- Exercise shipped provider and real standalone objective resolver, not a mock target finder.
local AT={db={enabled=true},char={}}
local q,map,complete,rows=6282,1442,false,{}
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return false,"none"end
C_Timer={After=function()end}
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end}
C_QuestLog={IsOnQuest=function(id)return q==id end,GetQuestObjectives=function()return rows end,ReadyForTurnIn=function()return complete end}
for _,name in ipairs({"NQTDB","Quests"}) do assert(loadfile("NQT/"..name..".lua"))("NQT",AT)end
local targets=AT.GetObservedQuestObjectiveSpots
for _,v in ipairs({{93584,2482,1,"monster",249551,10,470403},{93584,2482,2,"monster",264570,10,472977},{94614,2548,1,"monster",258574,8,468989},{94614,2548,2,"monster",258573,8,468990}})do
 q,map=v[1],v[2];local r=assert(AT.NQTDB.ExactDuplicateApproaches[q][v[3]])
 assert(r[1]==v[4] and r[2]==v[5] and r[3]==v[6] and r[6]==v[7])
 local o={type=v[4],numRequired=v[6],objectiveID=v[7],finished=false};rows={o}
 local z=targets(q,map);assert(z[1]==r[4][1] and #z==#r[4])
 o[v[4]=="item" and "itemID" or "npcID"]=99999999;assert(#targets(q,map)==0,"identity conflict")
 o[v[4]=="item" and "itemID" or "npcID"]=v[5];o.finished=true;assert(#targets(q,map)==0)
end
print("PASS adjacent typed cache with repeated exact in-build encounter pairs; both Freshwater Fiends identities and completion gates")
