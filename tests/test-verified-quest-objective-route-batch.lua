-- The shipped resolver must use independently recorded, exact active-item
-- locations. Coordinates alone never match the wrong item or quest stage.
local AT={db={enabled=true},char={}}
local quest,map,held,ready,live=0,0,true,false,{}
function GetLocale()return "enUS" end
function IsInInstance()return false,"none" end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3} end}
C_QuestLog={
    IsOnQuest=function(id)return held and quest==id end,
    ReadyForTurnIn=function(id)return ready and id==quest end,
    GetQuestObjectives=function(id)if id==quest then return live end end,
}
assert(loadfile("NQT/Quests.lua"))("NQT",AT)
assert(loadfile("NQT/NQTDB.lua"))("NQT",AT)

local function item(id,count,finished)
    return {type="item",itemID=id,numRequired=count,finished=finished==true}
end
local function check(wantX,wantY)
    local points=AT.GetObservedQuestObjectiveSpots(quest,map) or {}
    if wantX then
        assert(#points==1 and points[1][1]==map and points[1][2]==wantX and points[1][3]==wantY,quest)
    else assert(#points==0,quest) end
end
quest,map=3881,1449
live={item(11112,1,true),item(11113,1)}
check(.6840,.3657)
live={item(11112,1),item(11113,1,true)}
check(.3849,.6624)
live={item(11113,1,true),item(11112,1,true)};check()
live={item(11112,2),item(11114,1)};check()
live={item(nil,1),item(nil,1)};check()
for _,r in ipairs({{2178,1439,5469,5,.4533,.4177},{2882,1446,9275,1,.5568,.9216}}) do
    quest,map=r[1],r[2]
    live={item(r[3],r[4])};check(r[5],r[6])
    ready=true;check();ready=false
    held=false;check();held=true
    live={item(r[3],r[4],true)};check()
    live={item(r[3]+1,r[4])};check()
    live={item(r[3],r[4]+1)};check()
    live={{type="event",itemID=r[3],numRequired=r[4],finished=false}};check()
end
local function object(id,txt,rec,finished,count)
    return {type="object",objectID=id,text=txt,objectiveID=rec,finished=finished==true,numRequired=count or 1}
end
quest,map=953,1439
live={object(17188),object(17189,nil,nil,true)};check(.4335,.5862)
live={object(nil,"Read the Lay of Ameth'Aran",nil,true),object(nil,"Read the Fall of Ameth'Aran: 0/1")};check(.4259,.6318)
live={object(nil,"Read the Fall of Ameth'Aran",381140)};check()
quest,map=849,1413
live={object(3644)}
local p=assert(AT.GetObservedQuestObjectiveSpots(quest,map))
assert(#p==3 and p[1][2]==.4693)
live={object(3644,nil,nil,true)};check()
live={object(3644,nil,nil,false,2)};check()
print("PASS NQTDB verified item and named object route sites for quests 849, 953, 2178, 2882 and 3881")


quest,map=95984,2548
live={item(271778,1)}
assert(#assert(AT.GetObservedQuestObjectiveSpots(quest,map))==5)
live={item(271779,1)};check()
quest,map=99141,1420
live={item(286200,1),item(286201,1,true),item(286202,1)}
local dialog=assert(AT.GetObservedQuestObjectiveSpots(quest,map))
assert(#dialog==2 and dialog[1][2]==.5822,"only the unfinished exact Dillinger dialogue counts")
live={item(286200,1,true),item(286201,1)}
dialog=assert(AT.GetObservedQuestObjectiveSpots(quest,map))
assert(#dialog==2 and dialog[1][2]==.6532,"Kristof stays separate")
live={item(286202,1)};check() -- no invented static pin for Gordo
print("PASS Song of the Strider and the two exact stationary Patience dialogue sites")
