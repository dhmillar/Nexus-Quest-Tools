-- Public terrain fixture: an already verified walk, with the destination
-- assigned to a second UI map to exercise the exact quest-objective join.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local q,here,dest,foreign,floor=777,1420,1421,1431,1999
local inside,held,ready,finished,native,source=false,true,false,false,false,"selected"
local x,y,tx,ty=547.3,1593.1,518,1599.7
local id,repeatID,readablePosition=73,false,true
local world,targetWorld=0,0
local function vec(a,b)return {GetXY=function()return a,b end}end
function CreateVector2D(a,b)return vec(a,b)end
function IsInInstance()return inside,inside and "party" or "none" end
function UnitPosition()return x,y,0,world end
function GetBuildInfo()return "1.60.1","71139" end
function GetTime()return 10 end
local queued={}
C_Timer={After=function(_,f)queued[#queued+1]=f end}
local function drain()
 local n=0
 while #queued>0 do n=n+1;assert(n<350);table.remove(queued,1)() end
end
local function mp(ax,ay)return (ax-x)/42000+.5,(ay-y)/42000+.5 end
local a,b=mp(tx,ty)
local dx,dy=mp(tx+1900,ty)
local points={{dest,a,b},{dest,a,b},{dest,dx,dy},{foreign,a,b},{floor,a,b}}
C_Map={
 GetBestMapForUnit=function()return here end,
 GetPlayerMapPosition=function()if readablePosition then return vec(.5,.5)end end,
 GetMapWorldSize=function()return 42000,42000 end,
 GetMapInfo=function(m)return {mapType=m==floor and 4 or 3}end,
 GetWorldPosFromMapPos=function(m,p)
    local ax,ay=p:GetXY()
    return m==foreign and 1 or m==dest and targetWorld or world,vec(x+(ax-.5)*42000,y+(ay-.5)*42000)
 end,
 GetMapPosFromWorldPos=function(_,p,m)local ax,ay=p:GetXY();local u,v=mp(ax,ay);return m,vec(u,v)end,
}
C_QuestLog={
 IsOnQuest=function(n)return n==q and held end,
 ReadyForTurnIn=function()return ready end,
 GetNextWaypointForMap=function()if native then return .51,.51 end end,
 GetQuestObjectives=function()
    local o={type="monster",numRequired=3,npcID=id,finished=finished}
    return repeatID and {o,o} or {o}
 end,
}
C_SuperTrack={GetSuperTrackedQuestID=function()return q end}
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
for _,f in ipairs({"NQTDBRouteWorld0","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","Quests","Walking"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
AT.NQTDB.ObjectiveSpots={[q]={[1]={"monster",73,3,points}}}
local function assertGoals(n,backup)
 local _,goals,backups=AT.GetFocusedQuestRouteTargets(here)
 assert(#goals==n and #backups==(backup or 0),("expected %d primary, got %d; expected %d backup, got %d"):format(n,#goals,backup or 0,#backups))
 return goals,backups
end
local function verify(pin)assert(pin.map==dest and pin.x==a and pin.y==b)end
verify(assertGoals(1)[1])
assert(#AT.GetObservedQuestObjectiveSpots(q,here)==0,"the regular quest display still only receives local spots")
local origin={map=here,x=.5,y=.5}
assert(not AT.GetFocusedQuestWalkingPath(q,origin,42000,42000));drain()
local path,pin=AT.GetFocusedQuestWalkingPath(q,origin,42000,42000)
assert(path and path.yards>0 and #path.waypoints>2,"build a genuine terrain route")
verify(pin)

native=true
local prim,alt=assertGoals(1,1);assert(prim[1].map==here and prim[1].x==.51);verify(alt[1])
points[#points+1]={here,.53,.54}
prim,alt=assertGoals(1,1);assert(prim[1].x==.51 and alt[1].map==here and alt[1].x==.53)
native=false;assert(assertGoals(1)[1].map==here)
points[#points]=nil

local original=AT.GetQuestNavigationID
function AT.GetQuestNavigationID()return q,source end
for _,which in ipairs({"selected","order","hud"})do source=which;verify(assertGoals(1)[1])end
for _,which in ipairs({"watched","nearby","turn-in","nearby-turn-in"})do source=which;assertGoals(0)end
source="selected"
id=nil;assertGoals(0);id=74;assertGoals(0);id=73
repeatID=true;assertGoals(0);repeatID=false
finished=true;assertGoals(0);finished=false
inside=true;assertGoals(0);inside=false
held=false;assertGoals(0);held=true
targetWorld=1;assertGoals(0);targetWorld=0
readablePosition=false;assertGoals(0);readablePosition=true
ready=true;assertGoals(0);ready=false
AT.GetQuestNavigationID=original
print("PASS explicit held quest uses an actual cross-zone terrain route; native, local, exact-identity, distance, instance, stage and world guards")
