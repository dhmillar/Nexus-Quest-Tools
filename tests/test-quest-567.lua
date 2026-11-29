-- Real Quests -> Walking -> NQTDB with and without native quest POIs. Game APIs
-- are simulated, not a live-client certification. Chart projection uses exact
-- build CSV rectangles accepted by the independent observations checker.
local AT={db={enabled=true,showQuestRoute=true},char={}}
local charts={[1424]={1424,0,3,1415,-1733.3332519531,-2133.3332519531,400.0,1066.6666259766}}
local qid,here,goalMap,w,sx,sy,tx,ty,turn,native,live,faction,now=567,1424,1424,0,0,0,-21.2,-933,false,false,{},"Horde",0
local held=false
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
C_SuperTrack={GetSuperTrackedQuestID=function()return nil end}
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

module("LevelGuide")
local function find(f,seen)
 if seen[f] then return end;seen[f]=true
 for i=1,140 do
  local n,value=debug.getupvalue(f,i)
  if not n then break end
  if n=="chooseGiver" then return value end
  if type(value)=="function" then local z=find(value,seen);if z then return z end end
 end
end
local choose=assert(find(AT.BuildLevelGuide,{}))
local scope={map=here,artMap=here}
assert(not choose(qid,scope,1),"Alliance can't receive this Horde quest")
local selected=assert(choose(qid,scope,2),"Horde wanted board missing")
assert(not selected.npc and selected.entity==2008 and selected.name=="Dangerous!")
for _,orig in ipairs({{36.1,-1017.3},{-83.4,-1063.5},{-156.4,-868.5},{-37.4,-1090.9}}) do
 sx,sy=unpack(orig)
 assert(AT.TrackLevelGuideGiver({id=qid,giver=selected}))
 assert(AT.GetActiveLevelGuideObject()==2008)
 local id,m,x,y=AT.GetLevelGuideRoutePoint()
 assert(id==qid and m==here and x==selected.x and y==selected.y)
 local from=point(here,sx,sy)
 local width,height=C_Map.GetMapWorldSize(here)
 AT.CancelQuestWalking();now=now+40
 local function solve()return AT.GetFocusedQuestWalkingPath(qid,from,width,height)end
 solve()
 local n=0
 while #queue>0 do n=n+1;assert(n<20000,"callback safety");table.remove(queue,1)()end
 local path,pin,status=solve()
 assert(path and path.nearbyApproach and status=="routed")
 local _,g=C_Map.GetWorldPosFromMapPos(pin.map,v(pin.x,pin.y))
 local gx,gy=g:GetXY();assert(((gx-tx)^2+(gy-ty)^2)^.5<.25,"pin moved from verified object")
 local last=path.waypoints[#path.waypoints]
 local _,p=C_Map.GetWorldPosFromMapPos(last.map,v(last.x,last.y))
 local px,py=p:GetXY();local gap=((px-tx)^2+(py-ty)^2)^.5
 assert(gap>1 and gap<12,"incorrect approach terminus")
 assert(AT.GetLevelGuideRoutePoint()==qid,"approach must not clear exact tracking pin")
 print(path.yards,gap)
 assert(AT.TrackLevelGuideGiver({id=qid,giver=selected}))
 assert(AT.GetLevelGuideRoutePoint()==nil)
end
print("567: Horde-only board; four terrain approaches with exact tracking and manual clear")


