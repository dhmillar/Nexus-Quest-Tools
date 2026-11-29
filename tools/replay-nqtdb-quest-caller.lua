-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={}
local function tsv(line)local r={};for v in line:gmatch("[^\t\r\n]+")do r[#r+1]=v end return r end
for line in io.lines((assert(os.getenv("NQT_ROUTE_CHARTS"),"required: NQT_ROUTE_CHARTS"))) do
 local a=tsv(line);local m=tonumber(a[1]);if m then for i=1,#a do a[i]=tonumber(a[i])end; charts[m]=a end
end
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
local realLabels=true
if realLabels then module("LevelGuideObjectiveText") end
local function getLive(id)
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
local totals, caseNumber={},0;local out=assert(io.open(os.getenv('NQT_ENTRY_REPORT') or 'quest-replay-results.tsv','w'))
out:write("quest\tleg\tpoi\tworld\tstartMap\tendMap\tfaction\tgoalCount\tbackups\tstatus\tmatchedSourceYards\tpathYards\tapprox\tcallbacks\texactProbe\tapproachProbe\tcaseNumber\n")
for ln in io.lines(os.getenv("NQT_ENTRY_LEGS") or "quest-replay-input.tsv")do
 local a=tsv(ln)
 if tonumber(a[1]) and a[3]=="connected" then
  qid,turn,w,here,sx,sy,goalMap,tx,ty=tonumber(a[1]),a[2]=="return",tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7]),tonumber(a[8]),tonumber(a[9]),tonumber(a[10])
  local ok=charts[here]and charts[goalMap]and charts[here][2]==w and charts[goalMap][2]==w and inChart(here,sx,sy) and inChart(goalMap,tx,ty)
  sightID=tonumber(a[11]);sightOn=true
  live=getLive(qid)
  faction=a[11]; assert(faction=="Alliance" or faction=="Horde","explicit test faction required")

  caseNumber=caseNumber+1
  for mode=1,2 do
   native=mode==1
   local status,match,pathLen,gn,bn,approx,n="chart-unverified","","",0,0,"",0
   local exact,approach="",""
   if ok then
    AT.CancelQuestWalking();now=now+40
    local id,g,b=AT.GetFocusedQuestRouteTargets(here);gn,bn=#(g or {}),#(b or {})
    assert(AT.GetQuestNavigationID()==qid and AT.IsQuestTurnInNavigation(qid)==turn,"stage mismatch")
    local from=point(here,sx,sy);local width,h=C_Map.GetMapWorldSize(here)
    local function drive()return AT.GetFocusedQuestWalkingPath(qid,from,width,h)end
    drive()
    while #queue>0 do n=n+1;assert(n<20000,"callback safety");table.remove(queue,1)()end
    local path,pin,s=drive();status=s or "unknown"
    if path then
     assert(path.cumulativeYards and #path.waypoints>=1)
     local world,p=C_Map.GetWorldPosFromMapPos(pin.map,v(pin.x,pin.y));assert(world==w)
     local x,y=p:GetXY();match=("%.2f"):format(((x-tx)^2+(y-ty)^2)^.5)
     pathLen=("%.2f"):format(path.yards)
     approx=path.nearbyApproach and "approach"or "exact"
    end
    -- A route to a different valid objective does not certify this exact site.
    if not native and os.getenv("NQT_EXACT_SITE_PROBES")=="1" then
     local api=AT.GetBundledWalkingAPI(from)
     assert(api,"Only verified dry origins may enter exact site probes")
     local endpoint=point(goalMap,tx,ty)
     local function one(method,m)
      local result,why
      local cancel,msg=api[method](api,from,m,function(path,failed) result,why=path and "routed",failed end)
      local probes=0
      while #queue>0 do probes=probes+1;assert(probes<20000,"probe callback safety");table.remove(queue,1)()end
      return result or why or msg or "unknown"
     end
     exact=one("WalkPath",endpoint)
     if exact~="routed" then approach=one("WalkApproachPath",{endpoint}) end
    end
   end
   local label=a[2].."/"..(native and "native" or "standalone").."/"..status
   totals[label]=(totals[label] or 0)+1
   out:write(table.concat({qid,a[2],native and "native"or "standalone",w,here,goalMap,faction,gn,bn,status,match,pathLen,approx,n,exact,approach,caseNumber},"\t").."\n")
  end
 end
end
out:close()
local keys={};for k in pairs(totals)do keys[#keys+1]=k end;table.sort(keys);for _,k in ipairs(keys)do print(k,totals[k])end


