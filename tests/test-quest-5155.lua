-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1448]={1448,1,3,1414,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766}}
local qid,here,goalMap,w,sx,sy,tx,ty,turn,native,live,faction,now=5155,1448,1448,1,0,0,4881.1,-584.7,false,false,{{type="monster",npcID=7125,objectiveID=382595,numRequired=4,finished=false}},"Alliance",0
local held=true
local function v(x,y)return {GetXY=function()return x,y end}end
local function norm(m,x,y)local c=charts[m];if c then return (c[8]-y)/(c[8]-c[6]),(c[7]-x)/(c[7]-c[5])end end
local function point(m,x,y)local u,v=norm(m,x,y);return {map=m,x=u,y=v}end
local function inChart(m,x,y)local u,v=norm(m,x,y);return u and u>=0 and u<=1 and v>=0 and v<=1 end
CreateVector2D=v
C_Map={
 GetBestMapForUnit=function()return here end,
 GetPlayerMapPosition=function(m)if inChart(m,sx,sy)then return v(norm(m,sx,sy))end end,
 GetWorldPosFromMapPos=function(m,p)local c=charts[m];if c then local u,f=p:GetXY();return c[2],v(c[7]-(c[7]-c[5])*f,c[8]-(c[8]-c[6])*u)end end,
 GetMapPosFromWorldPos=function(world,p,hint)
  local x,y=p:GetXY()
  if hint then local c=charts[hint];if c and c[2]==world and inChart(hint,x,y) then return hint,v(norm(hint,x,y))end;return end
  local best;for m,c in pairs(charts)do if c[3]==3 and c[2]==world and inChart(m,x,y) and (not best or m<best)then best=m end end
  if best then return best,v(norm(best,x,y))end
 end,
 GetMapInfo=function(m)local c=charts[m];if c then return {mapType=c[3],parentMapID=c[4]} end end,
 GetMapWorldSize=function(m)local c=charts[m];if c then return c[8]-c[6],c[7]-c[5]end end,
}
C_QuestLog={
 IsOnQuest=function(id)return held and qid==id end,ReadyForTurnIn=function(id)return qid==id and turn end,
 GetQuestObjectives=function(id)return id==qid and live or nil end,
 GetQuestsOnMap=function(m)
  if native and m==goalMap then local x,y=norm(m,tx,ty);return {{questID=qid,x=x,y=y,isQuestStart=false,inProgress=not turn}} end
  return {}
 end,
 GetNextWaypoint=function(id)if id==qid and native then return goalMap,norm(goalMap,tx,ty)end end,
 GetNextWaypointForMap=function(id,m)if id==qid and native and m==goalMap then return norm(m,tx,ty)end end,
}
C_SuperTrack={GetSuperTrackedQuestID=function()return qid end}
function UnitPosition()return sx,sy,0,w end
function UnitFactionGroup()return faction end
function GetLocale()return "enUS"end
function IsInInstance()return false,"none"end
function GetBuildInfo()return "1.60.1","71139"end
function GetTime()return now end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
local queue={}; C_Timer={After=function(_,f)queue[#queue+1]=f end}
local addon=os.getenv("NQT_ADDON_ROOT") or "NQT"
local function module(s)assert(loadfile(addon.."/"..s..".lua"))("NQT",AT)end
for _,s in ipairs({"Quests","Walking","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","NQTDB"})do module(s)end
for _,s in ipairs({"NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do module(s)end
local origins={{2244.4,945.8},{2071.1,1509},{2018.8,1523.7},{2047.6,1587.6},{2022.7,1596.8}}
local function solve()
 AT.CancelQuestWalking();now=now+40
 local from=point(here,sx,sy)
 local width,h=C_Map.GetMapWorldSize(here)
 local function drive()return AT.GetFocusedQuestWalkingPath(qid,from,width,h)end
 drive()
 local n=0
 while #queue>0 do n=n+1;assert(n<20000,"callback safety");table.remove(queue,1)()end
 return drive()
end
local function assertRoute()
 local path,pin,status=solve()
 assert(path and status=="routed" and not path.nearbyApproach,tostring(status))
 local world,p=C_Map.GetWorldPosFromMapPos(pin.map,v(pin.x,pin.y));assert(world==w)
 local x,y=p:GetXY()
 assert(((x-tx)^2+(y-ty)^2)^.5<=.25,"incorrect kill location")
 return path.yards
end

sx,sy=4831.3,-557.3
native=true
local nativeYards=assertRoute()
native=false
assert(math.abs(assertRoute()-nativeYards)<.1,"standalone distance disagrees with native")
held=false;assert(not solve(),"unheld quest unexpectedly routes")
held=true;live[1].finished=true;assert(not solve(),"finished kill unexpectedly routes")
live[1].finished=false;live[1].npcID=7113;live[1].objectiveID=382596
assert(not solve(),"wrong creature/criterion unexpectedly routes")
print("5155: exact standalone kill route; native parity and typed eligibility controls pass")

