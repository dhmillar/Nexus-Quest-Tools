-- Verified quest guide selectors must not guess an objective when the
-- current client provides a contradictory objective record.
local AT={db={enabled=true},char={}}
local quest,here,live,heldItem
function GetLocale()return "enUS"end
function IsInInstance()return false,"none" end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
C_Map={GetBestMapForUnit=function()return here end,GetMapInfo=function()return {mapType=3}end}
C_QuestLog={IsOnQuest=function(q)return q==quest end,ReadyForTurnIn=function()return false end,
    GetQuestObjectives=function(q)if q==quest then return live end end}
C_Item={GetItemCount=function(id)return heldItem==id and 1 or 0 end}
for _,f in ipairs({"Quests","NQTDB"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
local function test(q,map,objective,expected)
    quest,here,live=q,map,{objective}
    local points=AT.GetObservedQuestObjectiveSpots(q,map) or {}
    if expected then assert(#points==1 and points[1][2]==expected,q) else assert(#points==0,q) end
end
local function item(id,objective)
    return {type="item",numRequired=1,itemID=id,objectiveID=objective,finished=false}
end
test(929,1438,item(5639,380692))
heldItem=5619
test(929,1438,item(5639,380692),.6335)
test(929,1438,item(nil,380693)) -- must not fall through to single-objective matching
test(929,1438,item(5639,380693))
heldItem=nil
local samples={{1205,1445,5945,381287,.4633},{1373,1435,6190,381229,.6555},{1713,1416,6894,381796,.8066},
 {92317,2482,272973,472526,.2269},{99257,2652,286647,479766,.4482},
 {529,1424,3564,380628,.3205},{91733,1429,247817,463348,.7679},{91733,1429,247813,463349,.7447},
 {91733,1429,247818,463350,.7717}}
for _,s in ipairs(samples)do
    test(s[1],s[2],item(s[3],s[4]),s[5])
    test(s[1],s[2],item(s[3],s[4]+999))
end
print("PASS witnessed release objective routes and rejects the wrong credit ID, including required possession")
