local root=(arg and arg[1]) or "NQT"
local test=arg and arg[2]
local AT={}
local locale,spell,held="enUS",27433,1
local live
function GetLocale()return locale end
C_Item={GetItemCount=function(i)return i==21946 and held or 0 end,
 GetItemSpell=function(i)if i==21946 then return "Use Distiller",spell end end}
C_QuestLog={GetQuestObjectives=function(id)if id==8924 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 local p=((mod=="QuestMobs" or mod=="LevelGuide") and test or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local q=8924
local goal=AT.GetLevelGuideActionText({id=q,held=true,status="In log"})
local cases={
 {21935,383824,"Eastern Plaguelands",{{"Torn Screamer",8540,984},{"Death Singer",8542,8783}}},
 {21936,383823,"Winterspring",{{"Suffering Highborne",7523,10701}}},
 {21937,383822,"Silithus",{{"Tortured Druid",12178,12269},{"Tortured Sentinel",12179,12270}}},
}
for _,r in ipairs(cases)do
 local item,record,zone,pairs=unpack(r)
 assert(goal:find(zone,1,true),"cold guide did not show "..zone)
 local names=AT.GetQuestDropMobNames(item,q)
 assert(names and #names==#pairs,"wrong source list for "..zone)
 for _,v in ipairs(pairs) do
  local n,npc,model=unpack(v)
  local display,actor=AT.GetQuestMobDisplayID(n,true,q,item)
  assert(display==model and actor==npc)
 end
 local o={type="item",objectiveID=record,itemID=item,finished=false,numRequired=12,numFulfilled=0}
 local function hint()return AT.GetQuestLootPreparationHint(q,item,o)end
 assert(hint() and hint():find(zone,1,true))
 held=0;assert(not hint());held=1;spell=1;assert(not hint());spell=27433
 o.objectiveID=383825;assert(not hint());o.objectiveID=record
 o.itemID=21946;assert(not hint());o.itemID=item
 o.finished=true;assert(not hint())
end
assert(not AT.GetQuestDropMobNames(21946,q) and not AT.GetQuestLootPreparationHint(q,21946,{type="item",finished=false}))
locale="frFR";assert(not AT.GetQuestDropMobNames(21935,q))
print("PASS all three ectoplasm objectives with five exact portraits and correctly held distiller")
