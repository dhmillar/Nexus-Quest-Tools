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
function GetBuildInfo()return "1.60.1","71139"end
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


local held=0
function GetItemCount(i)return i==held and 1 or 0 end
local scenarios={
 {921,1,1438,1438,10766.169154228855,760.1990049751244,10708.5,761.7,70.28,5185,"Alliance"},
 {4505,1,1448,1448,4620.895522388059,-179.1044776119403,4580.4,-222.2,68.91,12566,"Horde"},
}
native=false
for _,t in ipairs(scenarios) do
 qid,w,here,goalMap,sx,sy,tx,ty=unpack(t)
 faction,turn,live,held=t[11],false,getLive(qid),t[10]
 assert(#live==1)
 now=now+40;AT.CancelQuestWalking()
 local path,pin,status=drive()
 assert(path and status=="routed" and path.nearbyApproach and math.abs(path.yards-t[9])<.1,"expected independently tested safe approach "..qid.." "..tostring(status))
 local ww,p=C_Map.GetWorldPosFromMapPos(pin.map,v(pin.x,pin.y));local xx,yy=p:GetXY()
 assert(ww==w and pin.map==goalMap and ((xx-tx)^2+(yy-ty)^2)^.5<1)
 held=0;now=now+40;AT.CancelQuestWalking()
 local _,g=AT.GetFocusedQuestRouteTargets(here)
 assert(#g==0,"no item gate failed "..qid)
 held=t[10];live[1].finished=true;now=now+40;AT.CancelQuestWalking()
 _,g=AT.GetFocusedQuestRouteTargets(here)
 assert(#g==0,"finished objective leaked "..qid)
end
print("Crown of the Earth and Well of Corruption: standalone approaches with held items; missing-item and finished guards passed")
