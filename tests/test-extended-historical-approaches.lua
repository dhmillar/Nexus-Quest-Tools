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
for _,v in ipairs({{6282,1442,1,"monster",4022,7,383618},{6282,1442,2,"monster",4025,7,383619},{821,1413,1,"item",4893,5,381056},{821,1413,2,"item",4894,5,381057},{93737,2521,4,"item",260880,1,467283},{93746,2521,1,"monster",256247,1,467315}})do
 q,map=v[1],v[2];local r=assert(AT.NQTDB.ExactDuplicateApproaches[q][v[3]])
 assert(r[1]==v[4] and r[2]==v[5] and r[3]==v[6] and r[6]==v[7])
 local o={type=v[4],numRequired=v[6],objectiveID=v[7],finished=false};rows={o}
 local z=targets(q,map);assert(z[1]==r[4][1] and #z==#r[4])
 o[v[4]=="item" and "itemID" or "npcID"]=99999999;assert(#targets(q,map)==0,"identity conflict")
 o.finished=true;assert(#targets(q,map)==0)
end
print("PASS extended dry approaches: distinct equal-count kill and collection rows, exact record guards, no quest source substitution")
