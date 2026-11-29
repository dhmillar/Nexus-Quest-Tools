-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1412]={1412,1,3,1414,-3835.416015625,-3675.0,266.666015625,2479.1669921875},[1448]={1448,1,3,1414,3299.9997558594,-4108.3330078125,7133.3330078125,1641.6666259766}}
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
function UnitFactionGroup()return "Horde" end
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
local cases={{766,1,4804,1,381163,1412,1,-2639.2,150.9,0.3783,0.7084,{{16,5},{-16,5},{5,16},{5,-16}}},{766,2,4805,1,381164,1412,1,-1731.9,-146.5,0.4267,0.4872,{{16,5},{-16,5},{5,16},{5,-16}}},{766,3,4806,1,381165,1412,1,-2259.8,-80.2,0.4159,0.6159,{{16,5},{-16,5},{5,16},{5,-16}}},{6162,1,15879,1,383463,1448,1,3538.1,-1128.5,0.4818,0.9379,{{16,5},{5,16},{5,-16}}}}
for _,case in ipairs(cases) do
 local id,slot,item,count,record,map,world,x,y,u,z,offsets=unpack(case)
 qid,here,goalMap,w,tx,ty=id,map,map,world,x,y
 local row=assert(AT.NQTDB.ObjectiveSpots[id] and AT.NQTDB.ObjectiveSpots[id][slot],"missing quest "..id)
 assert(row[1]=="item" and row[2]==item and row[3]==count and row[6]==record)
 local function verify(it,rec,finished,accept)
  live={{type="item",itemID=it,objectiveID=rec,numRequired=count,finished=finished}}
  for _,o in ipairs(offsets) do
   sx,sy=tx+o[1],ty+o[2];AT.CancelQuestWalking();now=now+40
   local tracked,goals=AT.GetFocusedQuestRouteTargets(here)
   assert(tracked==qid and #goals==(accept and 1 or 0))
   local from=point(here,sx,sy);local width,height=C_Map.GetMapWorldSize(here)
   local function drive()return AT.GetFocusedQuestWalkingPath(qid,from,width,height)end
   drive();local n=0;while #queue>0 do n=n+1;assert(n<200);table.remove(queue,1)() end
   local path,pin,status=drive()
   if accept then
    assert(status=="routed" and path and not path.nearbyApproach and path.yards>15 and path.yards<28)
    assert(pin.map==map and pin.x==u and pin.y==z)
   else assert(not path) end
  end
 end
 verify(item,record,false,true);verify(item+1,record,false,false);verify(item,record+1,false,false);verify(item,record,true,false)
end
print("PASS 15 standalone walks and 45 strict identity/completion controls")

