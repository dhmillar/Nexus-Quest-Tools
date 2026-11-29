-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1429]={1429,0,3,1415,-10254.166015625,-1935.4166259766,-7939.5830078125,1535.4166259766}}
local qid,here,goalMap,w,sx,sy,tx,ty,turn,native,live,faction,now=0,1429,1429,0,0,0,0,0,false,false,{},"Alliance",0
local function v(x,y)return {GetXY=function()return x,y end}end
local function norm(m,x,y)local c=charts[m];if c then return (c[8]-y)/(c[8]-c[6]),(c[7]-x)/(c[7]-c[5])end end
local function point(m,x,y)local u,v=norm(m,x,y);return {map=m,x=u,y=v}end
local function inChart(m,x,y)local u,v=norm(m,x,y);return u and u>=0 and u<=1 and v>=0 and v<=1 end
local marker
CreateVector2D=v
C_Map={
 GetUserWaypoint=function()if marker then return {uiMapID=here,position=v(marker.x,marker.y)} end end,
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
function UnitPosition()return sx,sy,0,w end
function UnitFactionGroup()return faction end
function GetLocale()return "enUS"end
function IsInInstance()return false,"none"end
function GetBuildInfo()return "1.60.1","71139"end
function GetTime()return now end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
local queue={}; C_Timer={After=function(_,f)queue[#queue+1]=f end}
local addon="NQT"
local function module(s)assert(loadfile(addon.."/"..s..".lua"))("NQT",AT)end
for _,s in ipairs({"Quests","Walking","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","NQTDB"})do module(s)end
for _,s in ipairs({"NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1","NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking"})do module(s)end
local realLabels=true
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
-- Exact archive-backed Elwynn cases. Distances are the graph/geometry, not a
-- direct bearing or result cached from the previous objective.
local cases={
 {37,true,-9397,-1434.8,-9336.2,-990.5,490.028,490.028,796.68},
 {18,false,-8936.6,-136.4,-9048.7,-238.7,190.792,163.612,284.97},
 {18,true,-9048.7,-238.7,-8936.6,-136.4,190.792,190.792,284.97}
}
local region=AT.NQTDB.LocalDryContours[0]
local function solve(row,hasPoi,useWaypoint)
 qid,turn,sx,sy,tx,ty=unpack(row,1,6)
 marker=useWaypoint and point(here,tx,ty) or nil
 native=hasPoi
 live=getLive(qid)
 AT.CancelQuestWalking();now=now+40
 local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
 local nav=AT.GetWalkingNavigationID()
 assert(nav and (useWaypoint or nav==qid),"navigation lost the live quest")
 AT.GetFocusedQuestWalkingPath(nav,from,width,h)
 local n=1
 while queue[n] do assert(n<32,"local route consumed too many timers");queue[n]();n=n+1 end
 queue={}
 local route,selected,why=AT.GetFocusedQuestWalkingPath(nav,from,width,h)
 assert(route and selected and why=="routed",tostring(why))
 local costs=route.cumulativeYards
 assert(#costs==#route.waypoints and costs[1]==0 and costs[#costs]==route.yards)
 for i=2,#route.waypoints do
  assert(costs[i]>costs[i-1])
  assert(AT.IsFactionWalkSegmentSafe(route.waypoints[i-1],route.waypoints[i]))
 end
 return route.yards,selected
end
for _,row in ipairs(cases) do
 for _,mode in ipairs({{true,false},{false,false},{false,true}}) do
  local yards,where=solve(row,mode[1],mode[2])
  local want=(mode[1] or mode[2]) and row[7] or row[8]
  assert(math.abs(want-yards)<.035,("Elwynn %s %s %.3f != %.3f"):format(row[1],tostring(row[2]),yards,want))
  if mode[1] or mode[2] then
   local goal=point(here,row[5],row[6]);assert(math.abs(where.x-goal.x)+math.abs(where.y-goal.y)<1e-9)
  end
 end
end
local old=region.build
region.build="71138"
for _,row in ipairs(cases) do
 local same=solve(row,true,false)
 assert(math.abs(same-row[9])<.035,"mismatched terrain certificate affected original route")
end
region.build=old
print("PASS 3 observed Elwynn legs routed with + without native POIs and via map pins; build gate, unchanged target, cost/guard continuity")

