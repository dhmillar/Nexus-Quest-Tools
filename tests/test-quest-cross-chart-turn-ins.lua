-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1446]={1446,1,3,1414,-10475.0,-7118.7495117188,-5875.0,-218.74998474121},[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828}}
local qid,here,goalMap,w,sx,sy,tx,ty,turn,native,live,faction,now,side=0,0,0,0,0,0,0,0,false,false,{},"Alliance",0,0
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
 IsOnQuest=function(id)return qid==id end,ReadyForTurnIn=function(id)return qid==id and turn end,
 GetQuestObjectives=function(id)return id==qid and live or nil end,
 GetQuestsOnMap=function(m)
  if native and m==goalMap then local x,y=norm(m,tx,ty);return {{questID=qid,x=x,y=y,isQuestStart=false,inProgress=not turn}} end
  return {}
 end,
 GetNextWaypoint=function(id)if id==qid and native then return goalMap,norm(goalMap,tx,ty)end end,
 GetNextWaypointForMap=function(id,m)if id==qid and native and m==goalMap then return norm(m,tx,ty)end end,
}
C_SuperTrack={GetSuperTrackedQuestID=function()return qid end}
local simulateSight=os.getenv("NQT_SIGHTED_FIXTURES")=="1"
local sightID,sightOn
local height
function UnitPosition(u)
 if simulateSight and u=="target" and sightOn then return tx,ty,0,w end
 return sx,sy,height,w
end
if simulateSight then
 function UnitExists(u)return u=="target" and sightOn==true end
 function UnitIsVisible(u)return UnitExists(u)end
 function UnitIsFriend(_,u)return UnitExists(u)end
 function UnitIsDeadOrGhost()return false end
 function UnitPlayerControlled()return false end
 function UnitGUID(u)if UnitExists(u) and sightID then return "Creature-0-1-1-1-"..sightID.."-001"end end
end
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
-- Experimental isolated workers may load their not-yet-bundled modules; release replay does not.
if os.getenv("NQT_SPLIT_PROBES")=="1" then
 for _,s in ipairs({"NQTDBHistoricWalkSpots","NQTDBStationaryHandInApproaches","NQTDBExpandedCorpseWalkSpots","NQTDBObjectLootWalkSpots","NQTDBDrySampleRecovery","NQTDBLiveFinisherChecks"}) do module(s)end
end
for _,s in ipairs({"NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do module(s)end
local realLabels=os.getenv("NQT_RECORDED_LOG_LABELS")=="1"
if realLabels then module("LevelGuideObjectiveText") end
function getLive(id)
 local a=AT.ForeverLevelGuideQuests[id];local l={}
 local objs=a and a[10] or {};local labels=realLabels and AT.LevelGuideInteractionDetails and AT.LevelGuideInteractionDetails[id]
 local count,nextDetail=0,0;for _,t in ipairs(objs) do if t[1]==3 and t[2]==0 then count=count+1 end end
 for i,o in ipairs(objs)do
  local n=o[1];local kind=n==1 and "monster" or n==2 and "item" or n==3 and "object" or "event"
  local row={type=kind,numRequired=o[3],finished=false}
  if n==1 then row.npcID=o[2]elseif n==2 then row.itemID=o[2] elseif n==3 then row.objectID=o[2] end
  if realLabels and n==3 and o[2]==0 then
   nextDetail=nextDetail+1;local d=labels and #labels==count and labels[nextDetail]
   if d and d[2]==o[3] then row.objectID=nil;row.text=d[1]..": 0/"..o[3] end
  end
  l[#l+1]=row
 end
 return l
end
local cases={{2882,1449,-6275.98648349605,-1557.9065835204801,1446,-10119.880000000001,-4056.529721646146,-230.812,"Horde",{"unreachable","objective_missing"}},{2882,1449,-6275.98648349605,-1557.9065835204801,1446,-10119.880000000001,-4056.529721646146,-230.812,"Alliance",{"unreachable","objective_missing"}},{97530,1449,-6275.98648349605,-1557.9065835204801,1446,-6976.24,-4845.199667579684,-230.812,"Horde",{"offmesh","offmesh"}},{97530,1449,-6275.98648349605,-1557.9065835204801,1446,-6976.24,-4845.199667579684,-230.812,"Alliance",{"offmesh","offmesh"}},{4146,1446,-8755.98,-2266.6698443481587,1449,-6179.046489892532,-1152.386603588845,9.442,"Horde",{"routed","routed"}},{4290,1446,-8755.98,-2266.6698443481587,1449,-7843.553046728503,-2114.38655598141,9.442,"Horde",{"routed","routed"}},{4290,1446,-8755.98,-2266.6698443481587,1449,-7843.553046728503,-2114.38655598141,9.442,"Alliance",{"routed","routed"}},{87494,1446,-8755.98,-2266.6698443481587,1449,-7843.553046728503,-2114.38655598141,9.442,"Horde",{"routed","routed"}},{87494,1446,-8755.98,-2266.6698443481587,1449,-7843.553046728503,-2114.38655598141,9.442,"Alliance",{"routed","routed"}},{10,1449,-6275.98648349605,-1557.9065835204801,1446,-7138.62,-3681.8597473312625,-230.812,"Horde",{"routed","routed"}},{10,1449,-6275.98648349605,-1557.9065835204801,1446,-7138.62,-3681.8597473312625,-230.812,"Alliance",{"routed","routed"}},{974,1446,-8755.98,-2266.6698443481587,1449,-7214.799754882788,-609.2266304687354,9.442,"Horde",{"routed","routed"}},{974,1446,-8755.98,-2266.6698443481587,1449,-7214.799754882788,-609.2266304687354,9.442,"Alliance",{"routed","routed"}},{8366,1449,-6275.98648349605,-1557.9065835204801,1446,-6975.32,-4843.819667674288,-230.812,"Horde",{"offmesh","offmesh"}},{8366,1449,-6275.98648349605,-1557.9065835204801,1446,-6975.32,-4843.819667674288,-230.812,"Alliance",{"offmesh","offmesh"}},{3882,1446,-8755.98,-2266.6698443481587,1449,-6151.419825048782,-1079.1266072143344,9.442,"Horde",{"routed","routed"}},{3882,1446,-8755.98,-2266.6698443481587,1449,-6151.419825048782,-1079.1266072143344,9.442,"Alliance",{"routed","routed"}},{3914,1446,-8755.98,-2266.6698443481587,1449,-6171.1531570800325,-1119.4566052184841,9.442,"Horde",{"routed","routed"}},{3914,1446,-8755.98,-2266.6698443481587,1449,-6171.1531570800325,-1119.4566052184841,9.442,"Alliance",{"routed","routed"}},{4382,1446,-8755.98,-2266.6698443481587,1449,-7199.506422558568,-2321.5865457275004,9.442,"Horde",{"offmesh","objective_missing"}},{4382,1446,-8755.98,-2266.6698443481587,1449,-7199.506422558568,-2321.5865457275004,9.442,"Alliance",{"offmesh","objective_missing"}},{5150,1446,-8755.98,-2266.6698443481587,1449,-6143.526492236282,-1080.9766071227818,9.442,"Horde",{"routed","routed"}},{5150,1446,-8755.98,-2266.6698443481587,1449,-6143.526492236282,-1080.9766071227818,9.442,"Alliance",{"routed","routed"}},{3962,1446,-8755.98,-2266.6698443481587,1449,-6166.466490722611,-1119.0866052367946,9.442,"Horde",{"routed","routed"}},{3962,1446,-8755.98,-2266.6698443481587,1449,-6166.466490722611,-1119.0866052367946,9.442,"Alliance",{"routed","routed"}},{4386,1446,-8755.98,-2266.6698443481587,1449,-7199.506422558568,-2321.5865457275004,9.442,"Horde",{"offmesh","objective_missing"}},{4386,1446,-8755.98,-2266.6698443481587,1449,-7199.506422558568,-2321.5865457275004,9.442,"Alliance",{"offmesh","objective_missing"}}}

local routed,blocked=0,0
for _,r in ipairs(cases) do
 qid,here,sx,sy,goalMap,tx,ty,height,faction=unpack(r);w,turn=1,true
 live=getLive(qid)
 for mode=1,2 do
  native=mode==1;AT.CancelQuestWalking();now=now+40
  local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
  local function drive()return AT.GetFocusedQuestWalkingPath(qid,from,width,h)end
  drive();local n=0;while #queue>0 do n=n+1;assert(n<800);table.remove(queue,1)()end
  local path,pin,why=drive()
  if path then
   assert(why=="routed" and path.yards>0 and pin and pin.map==goalMap,"invalid endpoint or path")
   if r[10][mode]~="routed" then print("COVERAGE GAIN",qid,mode,path.nearbyApproach and "approach" or "exact",path.yards) end
   routed=routed+1
  else
   assert(r[10][mode]~="routed","lost known valid cross-chart turn-in "..qid)
   if r[10][mode]~=why then print("DIAGNOSTIC CHANGE",qid,mode,r[10][mode],why) end
   blocked=blocked+1
  end
 end
end
for _,r in ipairs(cases) do
 if r[1]==4146 then
  qid,here,sx,sy,goalMap,tx,ty,height=unpack(r); w,turn,faction,native=1,true,"Alliance",false
  AT.CancelQuestWalking();now=now+40;live=getLive(qid)
  local id,goals=AT.GetFocusedQuestRouteTargets(here)
  assert(id==qid and #goals==0,"enemy turn-in leaked to Alliance fallback")
 end
end
print("PASS held cross-chart Tanaris/Un'Goro finishes: "..routed.." routed, "..blocked.." withheld, faction control")
