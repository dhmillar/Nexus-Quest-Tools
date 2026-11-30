local AT={char={},db={enabled=true}}
local race,faction,map,level=96,"Horde",1412,10
local hidden={}
local native=false
function issecretvalue(v)return v==hidden end
function UnitRace()return "Test Race","TestRace",race end
function UnitFactionGroup()return faction end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitLevel()return level end
function GetLocale()return "enUS" end
local zones={[1411]="Durotar",[1412]="Mulgore"}
C_Map={
 GetBestMapForUnit=function()return map end,
 GetMapInfo=function(i)if zones[i] then return {name=zones[i],mapType=3} end end,
 GetAreaInfo=function(i)if i==14 then return "Durotar" end end,
}
C_QuestLog={
 GetQuestsOnMap=function(i)if i==map and native then return {{questID=native,isQuestStart=true,x=.4,y=.5}} end return {} end,
 IsOnQuest=function()return false end,
 IsQuestFlaggedCompleted=function()return false end,
 GetAllCompletedQuestIDs=function()return {} end,
}
for _,f in ipairs({"ForeverQuestFacts","ForeverTownPins","LevelGuideData","LevelGuideGivers","NQTDB","LevelGuide"}) do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local function guide(q)
 for _,p in ipairs(AT.BuildLevelGuide(level,1).places) do
  for _,r in ipairs(p.quests) do if r.id==q then return r end end
 end
end
local function cold(q)
 local row=assert(guide(q))
 assert(row.status=="Recorded start" and not row.confirmed and not row.journeyOffers,
     "known NPC starter is a cold lead, not proof of a current pickup")
end
local function live(q)
 local row=assert(guide(q))
 assert(row.status=="Pick up" and row.confirmed and row.journeyOffers,
     "a race-compatible native offer confirms this pickup")
end
cold(94911) -- Windshaper-only
native=94911; live(94911)
race,faction=95,"Alliance"
assert(not guide(94911),"an anonymous map pin cannot bypass the Windshaper restriction")
native=false;assert(not guide(94911),"High Order skips the Windshaper-only fallback")
map,level,race,faction=1411,40,2,"Horde"
assert(not guide(96989),"Orc does not inherit a Troll-only quest from the shared city")
native=96989; assert(not guide(96989),"anonymous map-only offer cannot authorize a known wrong race")
native=false; race=8
cold(96989)
native=96989;live(96989)
faction,race="Alliance",95
assert(not guide(96989),"known Alliance race does not qualify even with a native map entry")
assert(not AT.GetStandaloneMapPins,"removed world-map pin layer must stay absent")
local allows=AT.QuestCatalogRaceAllows
assert(allows("55155555b1354c4d",95,1) and not allows("55155555b1354c4d",96,2),"Alliance-wide catalog bits")
assert(allows("aa2aaaaa4e0ab3b2",96,2) and not allows("aa2aaaaa4e0ab3b2",95,1),"Horde-wide catalog bits")
for _,v in ipairs({"ffffffffffffffff","0000000000000000",""}) do
 assert(allows(v,95,1) and allows(v,96,2),"unrestricted catalog rows")
end
print("PASS actual Windshaper and Troll restrictions agree in Level Guide, with explicit live confirmation and exact race exclusions")
