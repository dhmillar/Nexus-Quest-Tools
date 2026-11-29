-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1425]={1425,0,3,1415,-1100.0,-5425.0,1466.6666259766,-1575.0}}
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
local cases={{7830,-346.2,-4612.1,-573.3200083496013,-4619.58,9.620877265930176,true},{7830,-132.3,-4580.6,-573.3200083496013,-4619.58,13.351895332336426,true},{7830,-47.6,-4638.3,-573.3200083496013,-4619.58,11.046865463256836,true},{7830,130.9,-4716.8,-573.3200083496013,-4619.58,12.983413696289062,true},{7830,-614,-4132.8,-573.3200083496013,-4619.58,238.4165496826172,false},{7830,-544.3,-3859.1,-573.3200083496013,-4619.58,230.564697265625,false},{7830,-465,-3967,-573.3200083496013,-4619.58,203.2122802734375,false},{7842,-346.2,-4612.1,-564.8500084838786,-4627.665,9.620877265930176,false},{7842,-132.3,-4580.6,-564.8500084838786,-4627.665,13.351895332336426,false},{7842,-47.6,-4638.3,-564.8500084838786,-4627.665,11.046865463256836,false},{7842,130.9,-4716.8,-564.8500084838786,-4627.665,12.983413696289062,false},{7842,-614,-4132.8,-564.8500084838786,-4627.665,238.4165496826172,false},{7842,-544.3,-3859.1,-564.8500084838786,-4627.665,230.564697265625,false},{7842,-465,-3967,-564.8500084838786,-4627.665,203.2122802734375,false},{7850,-346.2,-4612.1,-621.5733409179613,-4583.775,9.620877265930176,false},{7850,-132.3,-4580.6,-621.5733409179613,-4583.775,13.351895332336426,false},{7850,-47.6,-4638.3,-621.5733409179613,-4583.775,11.046865463256836,false},{7850,130.9,-4716.8,-621.5733409179613,-4583.775,12.983413696289062,false},{7850,-614,-4132.8,-621.5733409179613,-4583.775,238.4165496826172,false},{7850,-544.3,-3859.1,-621.5733409179613,-4583.775,230.564697265625,false},{7850,-465,-3967,-621.5733409179613,-4583.775,203.2122802734375,false},{7862,-346.2,-4612.1,-621.5733409179613,-4583.775,9.620877265930176,false},{7862,-132.3,-4580.6,-621.5733409179613,-4583.775,13.351895332336426,false},{7862,-47.6,-4638.3,-621.5733409179613,-4583.775,11.046865463256836,false},{7862,130.9,-4716.8,-621.5733409179613,-4583.775,12.983413696289062,false},{7862,-614,-4132.8,-621.5733409179613,-4583.775,238.4165496826172,false},{7862,-544.3,-3859.1,-621.5733409179613,-4583.775,230.564697265625,false},{7862,-465,-3967,-621.5733409179613,-4583.775,203.2122802734375,false},{7846,-346.2,-4612.1,-535.5900089477454,-3871.1400000000003,9.620877265930176,false},{7846,-132.3,-4580.6,-535.5900089477454,-3871.1400000000003,13.351895332336426,false},{7846,-47.6,-4638.3,-535.5900089477454,-3871.1400000000003,11.046865463256836,false},{7846,130.9,-4716.8,-535.5900089477454,-3871.1400000000003,12.983413696289062,false},{7846,-614,-4132.8,-535.5900089477454,-3871.1400000000003,238.4165496826172,true},{7846,-544.3,-3859.1,-535.5900089477454,-3871.1400000000003,230.564697265625,true},{7846,-465,-3967,-535.5900089477454,-3871.1400000000003,203.2122802734375,false}}

local nOK,nBlocked=0,0
for _,r in ipairs(cases) do
 qid,sx,sy,tx,ty,height=unpack(r); here,goalMap,w,faction,turn=1425,1425,0,"Horde",true
 live=getLive(qid)
 for mode=1,2 do
  native=(mode==1);AT.CancelQuestWalking();now=now+40
  local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
  local function drive()return AT.GetFocusedQuestWalkingPath(qid,from,width,h)end
  drive();local n=0
  while #queue>0 do n=n+1;assert(n<500);table.remove(queue,1)()end
  local path,pin,status=drive()
  if r[7] then
   assert(path and status=="routed","previously certified same-NPC approach stopped");nOK=nOK+1
  elseif path then
   -- Divergence is visible, not silently counted as a failure forever.
   assert(pin and status=="routed")
   print("coverage changed:",qid,native and "native" or "standalone",path.nearbyApproach and "approach" or "exact",path.yards)
   nOK=nOK+1
  else
   assert(status=="offmesh" or status=="unreachable");nBlocked=nBlocked+1
  end
 end
end
print("PASS five fixed Revantusk finishes: "..nOK.." routed, "..nBlocked.." blocked, in both native and standalone modes")
