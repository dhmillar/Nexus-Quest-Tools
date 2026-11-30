local A={}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q=81924
local cases={{449002,221935,"Guardian of Feralas","Treant Avatar"},{449003,221933,"Guardian of the Hinterlands","Moonkin Avatar"}}
local before=(...)=="before"
for slot,r in ipairs(cases)do
 local record,id,caption,name=unpack(r)
 local label=caption..": 0/1"
 local bare={type="monster"}
 local n0=A.GetQuestKillMobName(q,bare,label)
 local names,ids=A.GetQuestCombatSources(q,bare,label)
 if before then assert(not n0 and not names,"previous scope lacked cold target")
 else
  assert(#names==1 and names[1]==name and ids[name]==id)
  local found,actor=A.GetQuestCombatSources(q,{type="monster",objectiveID=record,npcID=id},label)
  assert(found and actor[name]==id)
  local ordinary,existing=A.GetQuestKillMobName(q,{type="monster",objectiveID=record,npcID=id},label)
  assert(ordinary==name and existing==id)
  assert(not A.GetQuestCombatSources(q,{type="monster",objectiveID=cases[3-slot][1],npcID=id},label))
  assert(not A.GetQuestCombatSources(q,{type="monster",objectiveID=record,npcID=cases[3-slot][2]},label))
  assert(not A.GetQuestCombatSources(81923,bare,label))
  assert(not A.GetQuestCombatSources(q,bare,"Speak with "..caption))
  assert(not A.GetQuestMobDisplayID(name,true,q,nil,id),"no guessed art")
 end
end
local n,id=A.GetQuestKillMobName(q,{type="monster"},"Guardian of Azshara: 0/1")
assert(n=="Hippogryph Avatar" and id==221928)
locale="frFR";assert(not A.GetQuestCombatSources(q,{type="monster"},"Guardian of Feralas: 0/1"))
print("PASS two exact guardian cold target actions; existing Azshara and negatives; before="..tostring(before))
