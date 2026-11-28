local AT={}
local faction="Alliance"
function GetLocale() return "enUS" end
function UnitFactionGroup() return faction end
local active={type="item",itemID=18687,finished=false}
C_QuestLog={GetNumQuestLogEntries=function() return 1 end,
GetInfo=function() return {questID=7625,isHeader=false} end,
GetQuestObjectives=function() return {active} end,
ReadyForTurnIn=function() return false end}
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","ClassicQuestMobReferences","NQTDB","QuestMobs"}) do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,side in ipairs({"Alliance","Horde"}) do
    faction=side
    local name,id,display=AT.GetQuestObjectiveVendor(7625,18687)
    assert(name=="Ur'dan" and id==14522 and display==nil)
end
assert(not AT.GetQuestObjectiveVendor(7624,18687))
assert(not AT.GetQuestObjectiveVendor(7625,18686))
assert(AT.GetNeededQuestVendorItems({[18687]=true},14522,"Ur'dan")[18687])
active.finished=true
assert(not next((AT.GetNeededQuestVendorItems({[18687]=true},14522,"Ur'dan"))))
print("PASS Questie-free Forever Xorothian Stardust exact vendor and unfinished merchant highlight")
