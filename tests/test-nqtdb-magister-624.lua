local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{8939,384328,384329},{84165,451895,451896},{84173,451927,451928}}) do
 for _,s in ipairs({
  {r[2],16685,"Magister's Belt","Crimson Conjuror",10419,10488},
  {r[3],16684,"Magister's Gloves","Doctor Theolen Krastinov",11261,10901},
 }) do
  local slot,item,label,name,npc,art=unpack(s)
  local names=A.GetQuestDropMobNames(item,r[1])
  assert(names and #names==1 and names[1]==name,"missing Just Compensation verified portrait source: "..r[1].."/"..item)
  assert(A.ResolveRankQuestObjectiveItem(r[1],{type="item",objectiveID=slot,itemID=item,numRequired=1},label..": 0/1")==item)
  local got,id=A.GetQuestMobDisplayID(name,true,r[1],item,npc)
  assert(got==art and id==npc)
  assert(A.GetRankQuestDropRateSuffix(r[1],item)=="")
 end
end
assert(not A.GetQuestDropMobNames(16684,9011),"Do not add Magister's items to another class upgrade")
print("PASS Questie-off Just Compensation armor acquisition: 6 exact objective slots, 2 live actors")
