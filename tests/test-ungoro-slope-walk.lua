-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828}}
local qid,here,goalMap,w,sx,sy,tx,ty,turn,native,live,faction,now=0,1449,1449,1,0,0,0,0,false,false,{},"Alliance",0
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
local build="71139"
function GetBuildInfo()return "1.60.1",build end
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
-- Archived play points for The Bait for Lar'korwi. The player is not
-- moved to a contour anchor and the recorded quest target is not replaced.
local cases={
 {4292,false,-7838,-2117.1,-7200.6,-2392.9},
 {4292,true,-7200.6,-2392.9,-7838,-2117.1},
}
local region=AT.NQTDB.LocalDryContours[1]
local function solve(row,hasPoi,useWaypoint,side,wrong)
 qid,turn,sx,sy,tx,ty=unpack(row,1,6)
 marker=useWaypoint and point(here,tx,ty) or nil
 native=hasPoi
 faction=side or "Alliance"
 live=getLive(qid)
 if wrong then live[1].itemID=11511 end
 AT.CancelQuestWalking();now=now+40
 local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
 local nav=AT.GetWalkingNavigationID()
 assert(nav and (useWaypoint or nav==qid),"navigation lost the exact quest")
 AT.GetFocusedQuestWalkingPath(nav,from,width,h)
 local n=1
 while queue[n] do assert(n<900,"local proof must not exhaust the frame budget");queue[n]();n=n+1 end
 queue={}
 local route,selected,why=AT.GetFocusedQuestWalkingPath(nav,from,width,h)
 if not route then return nil,why end
 assert(selected and why=="routed",tostring(why))
 local costs=route.cumulativeYards
 assert(#costs==#route.waypoints and costs[1]==0 and costs[#costs]==route.yards)
 for i=2,#route.waypoints do
  assert(costs[i]>costs[i-1])
  assert(AT.IsFactionWalkSegmentSafe(route.waypoints[i-1],route.waypoints[i]))
 end
 return route,selected
end
for _,row in ipairs(cases) do
 for _,mode in ipairs({{true,false},{false,true}}) do
  local path,where=solve(row,mode[1],mode[2])
  assert(path and math.abs(path.yards-1447.95)<.03,"no verified outbound/return geometry")
  local goal=point(here,row[5],row[6]);assert(math.abs(where.x-goal.x)+math.abs(where.y-goal.y)<1e-9)
 end
end
local standalone=assert(solve(cases[2],false,false))
assert(math.abs(standalone.yards-1439.99)<.03)
local sources=AT.NQTDB.ExactDuplicateApproaches
local witness=assert(sources[4292][1])
assert(witness[2]==11510 and witness[3]==1 and witness[6]==383244)
local observed,selected=solve(cases[1],false,false)
assert(observed and math.abs(observed.yards-1447.95)<.03,"fresh verified item-credit route missing")
assert(selected.map==1449 and selected.x==witness[4][1][2] and selected.y==witness[4][1][3])
local missing,why=solve(cases[1],false,false,"Alliance",true)
assert(not missing and why=="objective_missing","wrong item ID became the verified source")
sources[4292][1]=nil
missing,why=solve(cases[1],false,false)
sources[4292][1]=witness
assert(not missing and why=="objective_missing","unseen item source was guessed without its proof")

build="71037"
missing,why=solve(cases[1],true,false)
assert(not missing and why=="unreachable","slope evidence crossed its build")
build="71139"

local identity
for _,row in ipairs(region.rows)do if row[1]==-917 and row[2]==-289 and row[3]==-904 and row[4]==-306 then identity=row;break end end
assert(identity,"slope source identity omitted")
local component=identity[7][1];identity[7][1]=999999
missing,why=solve(cases[1],true,false)
assert(not missing and why=="unreachable","route accepted altered source component")
identity[7][1]=component

local x,y=unpack(identity[5][7])
AT.NQTDB.FactionSettlementHazards={[1]={{1,x-.35,y-.35,x+.35,y+.35,"test-only guard"}}}
assert(solve(cases[1],true,false,"Alliance"))
local rejected,hwhy=solve(cases[1],true,false,"Horde")
assert(not rejected and (hwhy=="unreachable"or hwhy=="hostile_settlement"),"Horde used guarded slope path")
rejected,hwhy=solve(cases[1],true,false,"Unknown")
assert(not rejected and (hwhy=="unreachable"or hwhy=="hostile_settlement"),"unknown faction used guarded slope path")
print("PASS exact Un'Goro slope walk outbound/return with game POI and via pin, standalone turn-in, hidden source, build/component and guarded geometry")

