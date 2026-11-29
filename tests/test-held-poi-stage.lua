-- Real persisted hand-in witnesses for Pixel and Kuray'bin in Ashenvale.
local AT={db={enabled=true},char={}}
local q,map,ready,side,inInstance=7,1429,false,"Alliance",false
local navX,navY,shifted=nil,nil,false
function GetLocale()return "enUS"end
function UnitFactionGroup()return side end
function IsInInstance()return inInstance,inInstance and "party" or "none" end
function CreateVector2D(x,y)return {GetXY=function()return x,y end}end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_Timer={After=function()end}
C_QuestLog={IsOnQuest=function(id)return q==id end,ReadyForTurnIn=function()return ready end,GetQuestsOnMap=function()return {}end,GetQuestObjectives=function()return {}end}
C_SuperTrack={GetSuperTrackedQuestID=function()return q end}
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function()return {mapType=3}end,
 GetMapWorldSize=function()return 5766,3844 end,
 GetPlayerMapPosition=function()return CreateVector2D(.7,.62)end,
 GetWorldPosFromMapPos=function(m,p)local x,y=p:GetXY();if m==map then return 1,CreateVector2D(y*3844,x*5766)end end}

local pois={}
C_QuestLog.GetQuestsOnMap=function()return pois end
C_QuestLog.GetQuestObjectives=function()return {{type="monster",npcID=6,numRequired=10,finished=false}}end
assert(loadfile(QUEST_FILE or "NQT/Quests.lua"))("NQT",AT)
assert(loadfile("NQT/NQTDB.lua"))("NQT",AT)
local function route()local id,goals=AT.GetFocusedQuestRouteTargets(map);assert(id==7);return goals end
-- Held Kobold Camp Cleanup: start / ready pins must not preempt live kill locations.
pois={{questID=q,x=.01,y=.02,isQuestStart=true},{questID=q,x=.03,y=.04,inProgress=false}}
local a=route();assert(a and #a==6,"expected six observed kill approaches, not start or hand-in pins")
for _,pt in ipairs(a) do assert(pt.x>.4 and pt.y>.35)end
pois={{questID=q,x=.51,y=.38,isQuestStart=false,inProgress=true}}
a=route();assert(#a==1 and a[1].x==.51,"current live objective wins")
pois={{questID=q,x=.52,y=.39}}
a=route();assert(#a==1 and a[1].x==.52,"unflagged legacy map objective remains usable")
print("PASS quest 7: 2 wrongly staged markers rejected, 6 actual monster approaches surfaced, active and legacy live goals preserved")

