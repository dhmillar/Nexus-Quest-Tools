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
for _,v in ipairs({{92463,2521,1,"monster",251404,1,464771},{95424,2548,1,"monster",260968,7,470556},{95424,2548,2,"monster",261497,7,470557},{92550,2521,3,"item",252661,1,466245}})do
 q,map=v[1],v[2];local r=assert(AT.NQTDB.ExactDuplicateApproaches[q][v[3]])
 assert(r[1]==v[4] and r[2]==v[5] and r[3]==v[6] and r[6]==v[7])
 local o={type=v[4],numRequired=v[6],objectiveID=v[7],finished=false};rows={o}
 local z=targets(q,map);assert(z[1]==r[4][1] and #z==#r[4])
 o[v[4]=="item" and "itemID" or "npcID"]=99999999;assert(#targets(q,map)==0,"identity conflict")
 o[v[4]=="item" and "itemID" or "npcID"]=v[5];o.finished=true;assert(#targets(q,map)==0)
end
print("PASS nonidentity internal slot and display row mappings: exact public objective, alternate identical count, forbidden mismatch and completed rows")
