-- Real Quests consumer. Do not promote unverified references or give either faction another side's return.
local q,side,ready,inside,held=94679,"Alliance",true,false,true
local AT={db={enabled=true},char={}}
function UnitFactionGroup()return side end
function IsInInstance()return inside,inside and "party" or "none" end
function GetLocale()return "enUS"end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function CreateVector2D(x,y)return {GetXY=function()return x,y end}end
C_Timer={After=function()end}
C_QuestLog={IsOnQuest=function(id)return id==q and held end,ReadyForTurnIn=function()return ready end,GetQuestsOnMap=function()return {}end,GetQuestObjectives=function()return {}end}
C_SuperTrack={GetSuperTrackedQuestID=function()return q end}
C_Map={GetBestMapForUnit=function()return 2548 end,GetMapInfo=function()return {mapType=3}end,GetMapWorldSize=function()return 5000,4000 end,GetPlayerMapPosition=function()return CreateVector2D(.39,.74)end}
for _,n in ipairs({"Quests","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","NQTDB"})do assert(loadfile("NQT/"..n..".lua"))("NQT",AT)end
local r=AT.NQTDB.VerifiedCompletionTurnIns[q][1]
assert(r[1]==2548 and r[2]==.3956 and r[3]==.7471 and r[5]==259353 and r[6]==1 and r[7]=="Cedric Dalton")
local function matched()local _,goals=AT.GetFocusedQuestRouteTargets(2548);for _,g in ipairs(goals or {})do if g.x==r[2] and g.y==r[3] then return true end end end
assert(matched(),"outside/eligible");side="Horde";assert(not matched(),"wrong faction");side="Alliance";inside=true;assert(not matched(),"instance");inside=false;held=false;assert(not matched(),"not held");held=true;ready=false;assert(not matched(),"not ready");print("witnessed recipient: exact hand-in, faction, eligibility and instance checks passed")
