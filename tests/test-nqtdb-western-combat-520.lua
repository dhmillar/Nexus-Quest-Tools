local A={}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local cases={{5581,383165,11937,"Portals Banished","Demon Portal Guardian",9017},{7029,383835,13696,"Vylestem Vines healed","Noxxious Scion",13749},{7041,383899,13696,"Vylestem Vines healed","Noxxious Scion",13749}}
local before=(...)=="before"
for _,r in ipairs(cases) do
 local q,record,id,caption,name,display=unpack(r)
 local label=caption..(q==5581 and ": 0/6" or ": 0/8")
 local o={type="monster",objectiveID=record}
 assert(not A.GetQuestKillMobName(q,o,label),"baseline standard combat cannot resolve a custom caption without actor")
 local names,ids=A.GetQuestCombatSources(q,o,label)
 if before then assert(not names)
 else
  assert(#names==1 and names[1]==name and ids[name]==id)
  assert(A.GetQuestMobDisplayID(name,true,q,nil,id)==display)
  o.npcID=id
  assert(A.GetQuestCombatSources(q,o,label))
  o.npcID=id+1;assert(not A.GetQuestCombatSources(q,o,label))
  o.npcID=id;o.objectiveID=record+1;assert(not A.GetQuestCombatSources(q,o,label))
  assert(not A.GetQuestCombatSources(q,{type="monster"},"Use the portal"))
  assert(not A.GetQuestCombatSources(5561,{type="monster"},label))
  assert(not A.GetQuestCombatSources(q,{type="item",objectiveID=record,npcID=id},label))
 end
end
assert(not A.GetQuestCombatSources(5561,{type="monster",npcID=11627},"Kodos Tamed: 0/5"))
assert(not A.GetQuestCombatSources(93404,{type="monster",npcID=255638},"Woodwyrd extinguished"))
locale="frFR";assert(not A.GetQuestCombatSources(7029,{type="monster"},"Vylestem Vines healed"))
print("PASS 3 exact summoned actors and existing art, with cross-quest and passive objective controls; before="..tostring(before))
