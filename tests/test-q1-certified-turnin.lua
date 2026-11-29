-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={}
local function tsv(line)local r={};for v in line:gmatch("[^\t\r\n]+")do r[#r+1]=v end return r end
charts[1449]={1449,1,3,1414,-8433.3330078125,-3166.6665039062,-5966.6665039062,533.33331298828,145,0.21211433876185687}
charts[1417]={1417,0,3,1415,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656,335,0.2119546116206056}
charts[1437]={1437,0,3,1415,-4904.1665039062,-4525.0,-2147.9165039062,-389.58331298828,76,0.22010244089722777}
charts[2521]={2521,2991,3,947,1247.9169921875,-1331.25,4956.25,4231.25,916,0.29733380247250335}
charts[1438]={1438,1,3,1414,8437.5,-1277.0832519531,11831.25,3814.5832519531,176,0.2733867665550593}
charts[1448]={1448,1,3,1414,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766,120,0.300194073196987}
charts[1413]={1413,1,3,1414,-5143.75,-7510.4165039062,1612.4998779297,2622.9165039062,1581,0.5353616146818656}
charts[1420]={1420,0,3,1415,824.99993896484,-1485.4166259766,3837.4997558594,3033.3332519531,1873,0.25105948813717593}
local factionFile=os.getenv("NQT_FIXTURE_FACTION_TSV")
local sampledSide,forcedSide={},os.getenv("NQT_ENTRY_FORCE_FACTION")
if factionFile then for line in io.lines(factionFile)do local r=tsv(line);sampledSide[r[1]]=r[2] end end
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
function UnitPosition(u)
 if simulateSight and u=="target" and sightOn then return tx,ty,0,w end
 return sx,sy,0,w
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
local build="71139";function GetBuildInfo()return "1.60.1",build end
function GetTime()return now end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
local queue={}; C_Timer={After=function(_,f)queue[#queue+1]=f end}
local addon="NQT"
local mode="baseline"
local function module(s)assert(loadfile(s=="NQTDBWalking" and mode=="candidate" and "WalkingWitnessCandidate.lua" or addon.."/"..s..".lua"))("NQT",AT)end
for _,s in ipairs({"Quests","Walking","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","NQTDB"})do module(s)end
-- Experimental isolated workers may load their not-yet-bundled modules; release replay does not.



if mode=="candidate" then assert(loadfile("Q1WitnessOrigins.lua"))("NQT",AT) elseif mode=="baseline" then local _=true elseif not AT.NQTDB.Q1WitnessOrigins then module("Q1WitnessOrigins") end
if os.getenv("NQT_SPLIT_PROBES")=="1" then
 for _,s in ipairs({"NQTDBHistoricWalkSpots","NQTDBStationaryHandInApproaches","NQTDBExpandedCorpseWalkSpots","NQTDBObjectLootWalkSpots","NQTDBDrySampleRecovery","NQTDBLiveFinisherChecks"}) do module(s)end
end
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

local function drive()
 local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
 AT.GetFocusedQuestWalkingPath(qid,from,width,h)
 local n=0
 while #queue>0 do n=n+1;assert(n<20000);table.remove(queue,1)() end
 return AT.GetFocusedQuestWalkingPath(qid,from,width,h)
end



local function targetWorld(p)
 local ww,pos=C_Map.GetWorldPosFromMapPos(p.map,v(p.x,p.y)); local x,y=pos:GetXY()
 assert(ww==w);return x,y
end
local function near(p,xx,yy)
 local x,y=targetWorld(p); return ((x-xx)^2+(y-yy)^2)^.5<.5
end
local function reset()now=now+40;AT.CancelQuestWalking()end
qid,w,here,goalMap,sx,sy,tx,ty=873,1,1413,1413,-1301.4925373134329,-4023.8805970149256,-1352.1425685058528,-4051.9099483398277
faction,turn,native,live="Alliance",true,false,getLive(qid)
reset()
local path,pin,status=drive()
assert(status=="routed" and path and path.nearbyApproach and math.abs(path.yards-46.395)<.1,"expected signed walking approach")
assert(near(pin,tx,ty),"original NPC pin moved")
assert(near(path.waypoints[#path.waypoints],-1341.2935323383085,-4039.800995024876),"did not stop at signed anchor")
build="71037";reset();assert(not drive(),"wrong build accepted")
build="71139";turn=false;reset();local bad=drive();assert(not bad or not near(bad.waypoints[#bad.waypoints],-1341.2935323383085,-4039.800995024876),"approach leaked to outbound phase")
turn=true
local original=AT.ObservedQuestTurnIns[qid][1][5]
AT.ObservedQuestTurnIns[qid][1][5]=999999; reset();assert(not drive(),"mismatched NPC identity accepted")
AT.ObservedQuestTurnIns[qid][1][5]=original
qid,w,here,goalMap,sx,sy,tx,ty=381,0,1420,1420,1906.4676616915424,1596.0199004975125,1847.4423768188537,1581.4589161742874
faction,turn,live="Horde",true,getLive(qid)
AT.NQTDB.Q1CertifiedTurnInAnchors[381]={1420,tx,ty,1570,2,1850.7462686567167,1588.0597014925374}
reset(); local unsafe,_,why=drive();assert(not unsafe and why=="offmesh","stacked cell accepted")
print("Exact turn-in approach retains NPC pin, rejects wrong build/phase/NPC and stacked floors")
