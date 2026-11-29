-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1431]={1431,0,3,1415,-11516.666015625,-1866.6666259766,-9716.666015625,833.33331298828}}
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
function UnitPosition() return sx,sy,0,w end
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
qid,here,goalMap,w,tx,ty=98,1431,1431,0,-10335,-1266.2
local row=assert(AT.NQTDB.ObjectiveSpots[98] and AT.NQTDB.ObjectiveSpots[98][1],"missing quest 98 release row")
assert(row[1]=="item" and row[2]==3629 and row[3]==1 and row[6]==380114)
local function verify(item,record,finished,accepted)
 live={{type="item",itemID=item,objectiveID=record,numRequired=1,finished=finished}}
 for _,offset in ipairs({{-16,5},{5,16}}) do
  sx,sy=tx+offset[1],ty+offset[2]
  AT.CancelQuestWalking();now=now+40
  local id,goals=AT.GetFocusedQuestRouteTargets(here)
  assert(id==qid and #goals==(accepted and 1 or 0))
  if accepted then assert(goals[1].x==.7776 and goals[1].y==.3435) end
  local from=point(here,sx,sy);local width,height=C_Map.GetMapWorldSize(here)
  local function drive()return AT.GetFocusedQuestWalkingPath(qid,from,width,height)end
  drive();local n=0
  while #queue>0 do n=n+1;assert(n<200);table.remove(queue,1)()end
  local path,pin,status=drive()
  if accepted then
   assert(status=="routed" and not path.nearbyApproach and path.yards>15 and path.yards<20)
   assert(pin.map==1431 and pin.x==.7776 and pin.y==.3435)
  else assert(not path) end
 end
end
verify(3629,380114,false,true)
verify(3630,380114,false,false)
verify(3629,380115,false,false)
verify(3629,380114,true,false)
print("PASS exact live objective identity and standalone walks for quest 98")


