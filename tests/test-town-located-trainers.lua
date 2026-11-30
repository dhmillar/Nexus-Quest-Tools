local AT={db={enabled=true}}
local map,faction,x,y=1425,"Alliance",.145,.426
local function vec(a,b)return {GetXY=function() return a,b end} end
CreateVector2D=vec
function UnitFactionGroup()return faction end
function IsInInstance()return false end
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(id)
  if id==99001 then return {mapType=5,name="Wildhammer Keep",parentMapID=1425} end
  return {mapType=3,name=id==1425 and "The Hinterlands" or "Test chart "..id}
 end,
 GetPlayerMapPosition=function(id)if id~=99001 then return vec(x,y) end end,
 GetMapWorldSize=function()return 4000,4000 end,
 GetWorldPosFromMapPos=function(id,p)
  local a,b=p:GetXY()
  return id,vec(a*4000,b*4000)
 end,
}
for _,f in ipairs({"QuestMobData","ForeverTownPins","NQTDB","LevelGuideGivers","TownServices"}) do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local function group(expected)
 local seen={}
 for _,r in ipairs(AT.FindTownServices("class"))do assert(not seen[r.id],"duplicate result");seen[r.id]=r end
 for id,spec in pairs(expected) do
  local r=assert(seen[id],"missing trainer "..id)
  assert(r.group==spec and r.distance>=0 and not r.classicReference)
  local closest=assert(AT.FindClosestTownService("class",spec))
  assert(closest.id==id and closest.map==r.map and closest.distance>=0)
 end
 return seen
end
local aerie={[270278]="Warrior",[270263]="Shaman",[270280]="Hunter"}
group(aerie)
local near=assert(AT.FindClosestTownService("class"))
assert(near.id==270263 and near.distance<10,"Aerie Peak nearest class result")
local drakk=assert(AT.FindClosestTownService("profession","Leatherworking"))
assert(drakk.id==11097 and drakk.name=="Drakk Stonehand")
map=99001;group(aerie)
faction="Horde"
local enemy=group({})
for id in pairs(aerie)do assert(not enemy[id]) end
assert(not AT.FindClosestTownService("class","Shaman"),"do not send Horde to Alliance trainer")
map,faction,x,y=1445,"Alliance",.675,.48
group({[8140]="Paladin",[8141]="Warrior"})
map,faction,x,y=1435,"Horde",.468,.56
group({[985]="Warrior",[986]="Shaman",[987]="Hunter",[988]="Warlock"})
map,faction,x,y=1432,"Alliance",.822,.623
group({[10930]="Hunter"})
print("PASS live data in Nearby/Search All: Aerie Peak and parent chart, Drakk, faction exclusion, three additional zones")
