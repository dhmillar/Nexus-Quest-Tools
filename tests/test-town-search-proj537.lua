local root=os.getenv("NQT_SERVICE_ROOT") or "NQT"
local AT={db={enabled=true}}
local charts={
 [2521]={2991,1247.9169921875,-1331.25,4956.25,4231.25},
 [1424]={0,-1733.3332519531,-2133.3332519531,400,1066.6666259766},
 [1425]={0,-1100,-5425,1466.6666259766,-1575},
}
local map,x,y=2521,.58,.77
local genericSize=true
local now=0
local releaseOrigin,missionTarget,remote=true,true,true
local wrongTargetWorld=false
local function vec(a,b)return {GetXY=function()return a,b end}end
CreateVector2D=vec
function UnitFactionGroup()return "Alliance" end
function IsInInstance()return false end
function GetTime()return now end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)return charts[id] and {name="Fixture map "..id,mapType=3} end,
 GetPlayerMapPosition=function(id)if id==map then return vec(x,y)end end,
 GetMapWorldSize=function(id)
  local c=genericSize and charts[id]
  if c then return c[5]-c[3],c[4]-c[2] end
 end,
 GetWorldPosFromMapPos=function(id,p)
  local c=charts[id]
  if not c or (id~=map and not remote) then return end
  local u,v=p:GetXY()
  if id==map and u==x and v==y and not releaseOrigin then return end
  local bank=id==2521 and u==.577 and v==.771
  if bank and not missionTarget then return end
  local world=bank and wrongTargetWorld and 9999 or c[1]
  return world,vec(c[4]-(c[4]-c[2])*v,c[5]-(c[5]-c[3])*u)
 end,
}
for _,m in ipairs({"QuestMobData","ForeverTownPins","NQTDB","LevelGuideGivers","TownServices"}) do
 assert(loadfile(m=="TownServices" and os.getenv("NQT_SERVICE_RUNTIME") or root.."/"..m..".lua"))("NQT",AT)
end
local function closest(role,id,chart)
 now=now+20
 local d,e=AT.FindClosestTownService(role)
 assert(d and d.id==id and d.map==chart and d.distance>=0,(e or tostring(d and d.id)).." expected "..id)
 return d.distance,d.localOnly
end
releaseOrigin=false
local nearby
for _,row in ipairs(AT.FindTownServices("bank"))do if row.id==257036 then nearby=row end end
assert(nearby and nearby.distance>0,"actual .537 Nearby lookup must already work")
local distance,localOnly=closest("bank",257036,2521)
assert(localOnly==true,"Search All restricted to this chart must mark it as local")
assert(math.abs(distance-nearby.distance)<.001,"local size must use same audited yard dimensions")
releaseOrigin=true;missionTarget=false
assert(math.abs(closest("bank",257036,2521)-distance)<.001,"missing row projection fallback failed")
missionTarget=true;wrongTargetWorld=true
assert(not AT.FindClosestTownService("bank"),"contradictory realm cannot use chart fallback")
wrongTargetWorld=false;releaseOrigin=false;genericSize=false
assert(not AT.FindClosestTownService("bank"),"no yard ranking without projection and size")
genericSize=true;releaseOrigin=true
-- Real cross-chart control: player near Thulfram's Aerie Peak, projected from
-- the independently audited Hillsbrad chart. Anderson is the local alternative.
map,x,y=1424,.995,.06
assert(not select(2,closest("innkeeper",7744,1425)),"ordinary cross-map result must not be labeled local-only")
remote=false
closest("innkeeper",2352,1424)
remote=true;releaseOrigin=false
closest("innkeeper",2352,1424)
print("Search All projections: real Zephras bank retained, unavailable remote rows excluded, genuine cross-chart ranking preserved")
