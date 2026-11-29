-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828}}
local qid,here,goalMap,w,sx,sy,tx,ty,turn,native,live,faction,now=4383,1449,1449,1,0,0,-7432.3,-351.8,true,false,{},"Alliance",0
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
local origins={{-7450.7,-272.2},{-7416.6,-470.8},{-7543,-465}}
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
 assert(path and status=="routed" and path.nearbyApproach,tostring(status))
 local world,p=C_Map.GetWorldPosFromMapPos(pin.map,v(pin.x,pin.y));assert(world==w)
 local x,y=p:GetXY()
 assert(((x-tx)^2+(y-ty)^2)^.5<=.25,"incorrect object position")
 local last=path.waypoints[#path.waypoints]
 local landWorld,landPos=C_Map.GetWorldPosFromMapPos(last.map,v(last.x,last.y));assert(landWorld==w)
 local landX,landY=landPos:GetXY()
 assert(((landX-tx)^2+(landY-ty)^2)^.5<16,"approach too far from the exact pylon pin")
 return path.yards
end
for _,o in ipairs(origins) do
 sx,sy=o[1],o[2]
 faction,held,turn,native="Alliance",true,true,true
 local nativeYards=assertRoute()
 native=false
 assert(math.abs(assertRoute()-nativeYards)<9,"standalone approach too different from native")
 faction="Horde"
 assertRoute()
 faction,held="Alliance",false
 assert(not solve(),"unheld quest should not create turn-in route")
 held,turn=true,false
 assert(not solve(),"unfinished quest should not create turn-in route")
end
print("4383: pylon pin preserved and approach within 16yd; both factions, held and ready guards pass")


