local AT={db={enabled=true},char={}}
local q,map,live
function GetLocale()return "enUS" end
function IsInInstance()return false,"none" end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3} end}
C_QuestLog={IsOnQuest=function(id)return id==q end,ReadyForTurnIn=function()return false end,
    GetQuestObjectives=function(id)if id==q then return live end end}
assert(loadfile("NQT/Quests.lua"))("NQT",AT)
assert(loadfile("NQT/NQTDB.lua"))("NQT",AT)
local checked=0
for _,id in ipairs({89,893,4289,92533,98025}) do
 for _,o in pairs(assert(AT.NQTDB.ExactDuplicateApproaches[id])) do
    local function test(row,wanted)
        q,map,live=id,o[4][1][1],{row}
        local p=AT.GetObservedQuestObjectiveSpots(id,map) or {}
        assert((#p>0)==wanted,id)
        checked=checked+1
    end
    test({type="item",numRequired=o[3],itemID=o[2],finished=false},true)
    test({type="item",numRequired=o[3],objectiveID=o[6],finished=false},true)
    test({type="item",numRequired=o[3],itemID=o[2],finished=true},false)
    test({type="item",numRequired=o[3],itemID=o[2],objectiveID=9999999,finished=false},false)
    test({type="item",numRequired=o[3],finished=false},false)
    test({type="item",numRequired=o[3]+1,itemID=o[2],finished=false},false)
 end
end
assert(checked==54 and not AT.NQTDB.ExactDuplicateApproaches[4289][2]
    and not AT.NQTDB.ExactDuplicateApproaches[4289][3],"do not promote unwalkable sites to released routes")
q,map=94842,2548
assert(not AT.NQTDB.ObjectiveSpots[q][1] and AT.NQTDB.ObjectiveSpots[q][3][2]==267266)
live={{type="item",itemID=266156,numRequired=4,finished=false},{type="item",itemID=267266,numRequired=8,finished=true}}
local spots=assert(AT.GetObservedQuestObjectiveSpots(q,map))
assert(#spots==4 and spots[1][2]==.4674 and spots[1][3]==.8183)
live[1].itemID=266157;assert(#(AT.GetObservedQuestObjectiveSpots(q,map) or {})==0,"do not cross-wire the first objective")
live[1].itemID=266156;live[1].finished=true;assert(#(AT.GetObservedQuestObjectiveSpots(q,map) or {})==0)
live[2].finished=false;local bait=assert(AT.GetObservedQuestObjectiveSpots(q,map));assert(#bait==2 and bait[1][2]==.4366)
print("PASS five verified corpse/object route sets, four new Fresh Manure sites, and unchanged existing quest stages")
