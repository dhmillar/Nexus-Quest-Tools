-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={}
local function tsv(line)local r={};for v in line:gmatch("[^\t\r\n]+")do r[#r+1]=v end return r end
for line in io.lines("tests/q1-origin-chart-fixtures.tsv") do
 local a=tsv(line);local m=tonumber(a[1]);if m then for i=1,#a do a[i]=tonumber(a[i])end; charts[m]=a end
end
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
local addon=os.getenv("NQT_ADDON_ROOT") or "NQT"
local mode="installed"
local function module(s)assert(loadfile(s=="NQTDBWalking" and mode=="candidate" and "WalkingWitnessCandidate.lua" or addon.."/"..s..".lua"))("NQT",AT)end
for _,s in ipairs({"Quests","Walking","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","LevelGuideData","LevelGuideGivers","NQTDB"})do module(s)end
-- Experimental isolated workers may load their not-yet-bundled modules; release replay does not.



if mode=="candidate" then assert(loadfile("Q1WitnessOrigins.lua"))("NQT",AT) elseif mode=="baseline" then AT.NQTDB.Q1WitnessOrigins=nil elseif not AT.NQTDB.Q1WitnessOrigins then module("Q1WitnessOrigins") end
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
qid,turn,w,here,sx,sy,goalMap,tx,ty=3161,false,1,1446,-7985.9400000000005,-3857.8097352691907,1446,-7666.2,-3992.4
faction="Alliance";live=getLive(qid);native=false
local row=assert(AT.NQTDB.Q1WitnessOrigins[6322][1]);local start=point(here,sx,sy)
local function ok(label,expected,pt)
 local allowed=AT.GetBundledWalkingAPI(pt or start)~=nil
 assert(allowed==expected,label.." expected "..tostring(expected).." got "..tostring(allowed));print(label,"ok")
end
ok("witness activates",true)
local ogb=GetBuildInfo;GetBuildInfo=function()return "1.60.1","71037"end;ok("wrong build",false);GetBuildInfo=ogb
local orig=UnitPosition;UnitPosition=function()return sx,sy,row[4]+6,w end;ok("contradictory height",false);UnitPosition=orig
UnitPosition=function()return sx,sy,0,0 end;ok("contradictory world",false);UnitPosition=orig
local oi=IsInInstance;IsInInstance=function()return true,"party"end;ok("dungeon excluded",false);IsInInstance=oi
local swim=IsSwimming;IsSwimming=function()return true end;ok("swimming excluded",false);IsSwimming=swim
local taxi=UnitOnTaxi;UnitOnTaxi=function()return true end;ok("taxi excluded",false);UnitOnTaxi=taxi
local gid=AT.GetWalkingNavigationID;AT.GetWalkingNavigationID=function()return -1 end;ok("pin excluded",false);AT.GetWalkingNavigationID=function()return 3161,"guide" end;ok("level guide pin excluded",false);AT.GetWalkingNavigationID=function()return 3165 end;ok("other quest excluded",false);AT.GetWalkingNavigationID=gid
turn=true;ok("other quest phase",false);turn=false
local sources=AT.NQTDB.Q1WitnessOrigins; AT.NQTDB.Q1WitnessOrigins=nil;ok("absent dataset",false);AT.NQTDB.Q1WitnessOrigins=sources
-- Faction comparison uses the existing terrain hazards. Insert only in this test, not the product.
local hazards=AT.NQTDB.FactionSettlementHazards
local p=row[7][#row[7]]; AT.NQTDB.FactionSettlementHazards={[1]={{2,p[1]-.2,p[2]-.2,p[1]+.2,p[2]+.2}}}
ok("hazard on fine connector",false);AT.NQTDB.FactionSettlementHazards=hazards
-- Keep exact world/fine cell match: 0.81 yd in the original narrow cell cannot use the origin proof.
local x0=sx;sx=sx+.81;ok("0.81yd outside witness",false,point(here,sx,sy));sx=x0
local width,height=C_Map.GetMapWorldSize(here); local function drive()return AT.GetFocusedQuestWalkingPath(qid,start,width,height)end
drive();while #queue>0 do table.remove(queue,1)()end
local route=assert(drive());assert(#route.waypoints==#route.cumulativeYards)
local function wc(p)local _,v=C_Map.GetWorldPosFromMapPos(p.map,CreateVector2D(p.x,p.y));return v:GetXY()end
local a,b=wc(route.waypoints[1]);assert((a-sx)^2+(b-sy)^2<.0001,"route does not start at player")
local ix,px,py=1,sx,sy
local function expect(x,y)
 if (px-x)^2+(py-y)^2<.00001 then return end
 ix=ix+1;local wx,wy=wc(assert(route.waypoints[ix]));assert((wx-x)^2+(wy-y)^2<.0001,"missing proven fine-step "..ix);px,py=x,y
end
for _,step in ipairs(row[7])do expect(step[1],step[2])end;expect(row[5],row[6])
for j=2,#route.cumulativeYards do assert(route.cumulativeYards[j]>=route.cumulativeYards[j-1],"distance regressed") end
assert(math.abs(route.cumulativeYards[#route.waypoints]-route.yards)<.05,"distance mismatch")
print("prefix and cumulative route verified",ix,#route.waypoints,route.yards)
local api=assert(AT.GetBundledWalkingAPI(start));local estimate
local cancel,error=api:EstimateWalks(start,{point(goalMap,tx,ty)},function(result)estimate=result and result[1] end)
assert(cancel,error);while #queue>0 do table.remove(queue,1)()end
local path2
assert(api:WalkPath(start,point(goalMap,tx,ty),function(p)path2=p end))
while #queue>0 do table.remove(queue,1)()end
assert(path2 and estimate and math.abs(path2.yards-estimate)<.01,"estimate excludes full connector")
print("estimate matches WalkPath",estimate)

