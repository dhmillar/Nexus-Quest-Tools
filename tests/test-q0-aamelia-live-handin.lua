-- This is a baseline replay, not an extra static route record.
local A={db={enabled=true,questHUDEnabled=true},char={}}
local id,zone,world=92684,2521,2991
local now,faction,visible,npcID,held,complete=0,"Horde",false,252800,true,true
local player={.4739,.7934}
local moving={.471,.8062}
local function vec(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=vec
-- Native build 71139 UiMapAssignment #69208, outdoor Zephras Isle chart.
local xx,yy,sx,sy=4956.25,4231.25,3708.3330078125,5562.5
local function worldPos(x,y)return xx-y*sx,yy-x*sy end
C_Map={
 GetBestMapForUnit=function()return zone end,
 GetMapInfo=function(z)if z==zone then return {mapType=3,name="Zephras Isle"}end end,
 GetMapWorldSize=function()return sy,sx end,
 GetPlayerMapPosition=function(m,u)if m==zone and u=="player" then return vec(unpack(player))end end,
 GetWorldPosFromMapPos=function(m,p)if m==zone then return world,vec(worldPos(p:GetXY()))end end,
 GetMapPosFromWorldPos=function(w,p,hint)if w==world and hint==zone then local X,Y=p:GetXY();return zone,vec((yy-Y)/sy,(xx-X)/sx)end end,
}
function UnitPosition(u)
 if u=="player" then local X,Y=worldPos(unpack(player));return X,Y,0,world end
 if u=="target" and visible then local X,Y=worldPos(unpack(moving));return X,Y,0,world end
end
function UnitExists(u)return u=="target" and visible end
function UnitIsVisible(u)return UnitExists(u)end
function UnitIsDeadOrGhost()return false end
function UnitPlayerControlled()return false end
function UnitIsFriend(_,u)return u=="target" and faction=="Horde" and visible end
function UnitGUID(u)if UnitExists(u)then return "Creature-0-0-0-0-"..npcID.."-001" end end
function UnitFactionGroup()return faction end
function GetLocale()return "enUS"end
function IsInInstance()return false,"none"end
function GetBuildInfo()return "1.60.1","71139"end
function GetTime()return now end
local queue={}
C_Timer={After=function(_,f)queue[#queue+1]=f end}
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
C_QuestLog={IsOnQuest=function(q)return held and q==id end,ReadyForTurnIn=function(q)return complete and q==id end}
for _,s in ipairs({"Quests","Walking","ForeverTownPins","ForeverVerifiedEndpoints","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"}) do
 assert(loadfile("NQT/"..s..".lua"))("NQT",A)
end
local function destinations()
 local q,tt=A.GetFocusedQuestRouteTargets(zone)
 return q and tt and #tt or 0,tt
end
assert(A.FocusQuestFromWorldMap(id))
local area,name,verified=A.GetReadyQuestTurnInArea(id)
assert(area=="Gustberry Lowlands" and name=="Aamelia Windfield" and verified,"expected exact roaming hand-in label")
assert(not A.GetQuestTurnInPoint(id),"the label must not create a stationary target")
assert(destinations()==0,"never use a stale patrol point")
visible=true;npcID=252799
assert(destinations()==0,"wrong actor")
npcID=252800
faction=nil;assert(destinations()==0,"unknown faction filter")
faction="Horde"
local n,t=destinations()
assert(n==1 and t[1].liveFinisher,"readable exact actor should make live, not cached goal")
local p={map=zone,x=player[1],y=player[2]}
local function walk()return A.GetFocusedQuestWalkingPath(id,p,sy,sx)end
walk()
local i=0
while #queue>0 do i=i+1;assert(i<1500);table.remove(queue,1)()end
local route,_,why=walk()
assert(route and why=="routed" and route.yards>0 and not route.nearbyApproach)
print(id,why,route.yards,"live exact hand-in")
visible=false
assert(destinations()==0,"live actor hidden; no stale world position")
held=false;assert(not A.GetReadyQuestTurnInArea(id),"unheld label")
held=true;complete=false;assert(not A.GetReadyQuestTurnInArea(id),"incomplete label")
print("PASS verified roaming label, live route, and no stale destination")
