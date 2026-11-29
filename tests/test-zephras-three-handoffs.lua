-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[2521]={2521,2991,3,947,1247.9169921875,-1331.25,4956.25,4231.25}}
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
local seen,creature,enemy,targetZ,height
function UnitPosition(u)if u=="target" and seen then return tx,ty,targetZ,w end return sx,sy,height,w end
function UnitExists(u)return u=="target" and seen==true end
function UnitIsVisible(u)return UnitExists(u)end
function UnitIsFriend(_,u)return UnitExists(u) and not enemy end
function UnitIsDeadOrGhost()return false end
function UnitPlayerControlled()return false end
function UnitGUID(u)if UnitExists(u) then return "Creature-0-1-1-1-"..creature.."-001" end end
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

local function run(quest,playerX,playerY,npcX,npcY,who,hasSight,id,isEnemy,otherFloor)
 qid,here,goalMap,w,turn,native,faction=quest,2521,2521,2991,true,false,who
 sx,sy,tx,ty=playerX,playerY,npcX,npcY
 seen,creature,enemy,height,targetZ=hasSight,id,isEnemy,quest==92682 and 650.6657104492188 or 0,otherFloor and 700 or 647.4806518554688
 live=getLive(qid)
 AT.CancelQuestWalking();now=now+40
 local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
 local function drive()return AT.GetFocusedQuestWalkingPath(qid,from,width,h)end
 drive();local n=0;while #queue>0 do n=n+1;assert(n<500);table.remove(queue,1)()end
 return drive()
end
for _,r in ipairs({{92466,4172,1575,4079.7,1850.9,318.17},{93746,2838.7,898.5,1998.1,945.4,881.98}})do
 local id,x,y,xx,yy,length=unpack(r)
 local p=run(id,x,y,xx,yy,"Horde")
 assert(p and not p.nearbyApproach and math.abs(p.yards-length)<.02)
 local bad,pin,status=run(id,x,y,xx,yy,"Alliance")
 assert(not bad and status=="objective_missing","wrong-faction fallback")
end
for _,r in ipairs({{false,252800,false,false},{true,252801,false,false},{true,252800,true,false},{true,252800,false,true},{true,252800,false,false}})do
 local p,pin,status=run(92682,1973.8,1635.3,1966.4,1611.6,"Horde",unpack(r))
 if r[1] and r[2]==252800 and not r[3] and not r[4] then
  assert(p and pin and pin.liveFinisher and not p.nearbyApproach and math.abs(p.yards-23.88)<.02,"valid live sighting route "..tostring(status))
  seen=false
  local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
  assert(not AT.GetFocusedQuestWalkingPath(qid,from,width,h),"route not cleared after disappearance")
 else assert(not p and status=="objective_missing","unsafe moving fallback") end
end
print("PASS Horde-only Zephras finishes and Aamelia's exact live identity/floor controls")
