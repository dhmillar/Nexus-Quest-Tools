local A={db={enabled=true,questHUDEnabled=true},char={}}
local id,world,map=744,1,1456
local state,now,from="return",0,{.3806,.5646,-1242.9,119.4}
local camps={
 {.3806,.5646,-1242.9,119.4},
 {.3765,.6011,-1268.3,123.7},
}
local function v(x,y)return {GetXY=function()return x,y end}end
CreateVector2D=v
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
C_Map={GetBestMapForUnit=function()return map end,
 GetMapInfo=function(m)if m==map then return {mapType=3,name="Thunder Bluff"}end end,
 GetPlayerMapPosition=function()return v(from[1],from[2])end,
 GetMapWorldSize=function()return 80000,80000 end,
 GetWorldPosFromMapPos=function(m,p)
  if m~=map then return end
  local x,y=p:GetXY()
  for _,q in ipairs(camps) do if x==q[1] and y==q[2] then return world,v(q[3],q[4]) end end
  return world,v(from[3]+(x-.5)*80000,from[4]+(y-.5)*80000)
 end,
 GetMapPosFromWorldPos=function(w,p,hint)
  if w==world and (not hint or hint==map) then
   local x,y=p:GetXY();return map,v(.5+(x-from[3])/80000,.5+(y-from[4])/80000)
  end
 end,
}
C_QuestLog={IsOnQuest=function(q)return q==id end,
 ReadyForTurnIn=function(q)return q==id and state=="return" end,
 GetQuestObjectives=function(q)
  if q==id then return {{type="item",numRequired=1,numFulfilled=state=="return" and 1 or 0,itemID=268341,objectiveID=469852,finished=state=="return"}}end
 end}
function UnitPosition()return from[3],from[4],0,world end
function UnitFactionGroup()return "Horde" end
function GetBuildInfo()return "1.60.1","71139"end
function GetTime()return now end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return false,"none" end
local base="NQT/"
for _,s in ipairs({"Quests","Walking","ForeverTownPins","ForeverVerifiedEndpoints","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"}) do
 assert(loadfile(base..s..".lua"))("NQT",A)
end
local faction,inside,held,native="Horde",false,true,nil
function UnitFactionGroup()return faction end
function GetLocale()return "enUS"end
function IsInInstance()return inside,inside and "party" or "none"end
C_QuestLog.IsOnQuest=function(q)return held and q==id end
C_QuestLog.GetQuestsOnMap=function(m)return m==map and native or nil end
local function route()
 now=now+40
 assert(A.FocusQuestFromWorldMap(id))
 local q,a,b=A.GetFocusedQuestRouteTargets(map)
 assert(q==id and #a>0)
 local start={map=map,x=from[1],y=from[2]}
 local function drive()return A.GetFocusedQuestWalkingPath(id,start,80000,80000)end
 drive()
 local n=0
 while #queue>0 do n=n+1;assert(n<5000);table.remove(queue,1)() end
 local p,t,status=drive()
 assert(p and not p.nearbyApproach and status=="routed" and p.yards>0); print(id,state,#a,status,p.yards,"exact local hand-in")
 A.CancelQuestWalking()
end
assert(A.FocusQuestFromWorldMap(id))
local m,x,y=A.GetQuestTurnInPoint(id)
assert(m==1456 and x==.3765 and y==.6011)
local _,_,_,name,click=A.GetReadyQuestTurnInPoint(id)
assert(name=="Eyahn Eagletalon" and click)
faction="Alliance"; assert(not A.GetQuestTurnInPoint(id)); faction="Horde"
inside=true; assert(not A.GetQuestTurnInPoint(id)); inside=false
held=false; assert(not A.GetQuestTurnInPoint(id)); held=true
state="collect"; assert(not A.GetQuestTurnInPoint(id)); state="return"
native={{questID=id,isQuestStart=false,inProgress=false,x=.3763,y=.601}}
m,x,y=A.GetQuestTurnInPoint(id);assert(m==1456 and x==.3763 and y==.601,"native pin wins")
native=nil
route()
