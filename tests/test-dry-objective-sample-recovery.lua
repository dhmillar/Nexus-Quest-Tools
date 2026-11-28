-- Existing positions stay in place; independently verified samples extend only the exact matching row.
local AT={db={enabled=true},char={}}
local live,ready,q,map,kind,id,count={},false,77,1425,"item",8684,10
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return false,"none" end
C_Timer={After=function()end}
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end}
C_QuestLog={IsOnQuest=function(k)return k==q end,ReadyForTurnIn=function()return ready end,GetQuestObjectives=function()return live end}
C_SuperTrack={GetSuperTrackedQuestID=function()return q end}
for _,f in ipairs({"Quests","NQTDB"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local expected={{77,1,5},{586,3,4},{745,2,5},{746,1,2},{764,1,6},{827,1,6},{6521,1,2},{92517,1,10},{92544,2,3},{96825,1,8}}
for _,case in ipairs(expected)do
 local rs=assert(AT.NQTDB.ObjectiveSpots[case[1]])
 local r=rs[case[2]] or rs[1];assert(r)
 if case[3]then assert(#r[4]==case[3],"wrong preserved + recovered sample count for "..case[1])end
end
local r=AT.NQTDB.ObjectiveSpots[q][1]
assert(r[4][1][2]==.5733 and r[4][4][3]==.3861)
local e={type="item",itemID=8684,finished=false,numRequired=10};live={e}
local a=AT.GetObservedQuestObjectiveSpots(q,map)
assert(#a==5 and a[5][2]==.5792 and a[5][3]==.3852)
e.itemID=999;assert(#AT.GetObservedQuestObjectiveSpots(q,map)==0)
e.itemID=8684;e.finished=true;assert(#AT.GetObservedQuestObjectiveSpots(q,map)==0)
print("PASS real lost terrain samples preserved without replacing existing objectives or routing completed/unrelated items")

