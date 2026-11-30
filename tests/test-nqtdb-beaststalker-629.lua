local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,v in ipairs({{8952,384494,384495,384496},{9017,385019,385020,385021},{84180,451958,451959,451960},{84188,452006,452007,452008}}) do
 for _,r in ipairs({
  {v[2],16675,"Beaststalker's Boots","Nerub'enkan",10437,9793},
  {v[3],16678,"Beaststalker's Pants","Baron Rivendare",10440,10729},
  {v[4],16679,"Beaststalker's Mantle","Overlord Wyrmthalak",9568,8711},
 }) do
  local slot,item,label,name,npc,art=unpack(r)
  assert(A.ResolveRankQuestObjectiveItem(v[1],{type="item",objectiveID=slot,itemID=item,numRequired=1},label..": 0/1")==item)
  local n=A.GetQuestDropMobNames(item,v[1])
  assert(n and #n==1 and n[1]==name,"missing verified Beaststalker source: "..v[1].."/"..item)
  local display,id=A.GetQuestMobDisplayID(name,true,v[1],item,npc)
  assert(display==art and id==npc)
  assert(A.GetRankQuestDropRateSuffix(v[1],item)=="")
 end
end
assert(not A.GetQuestDropMobNames(16675,9010),"Do not put Hunter armor in Rogue objectives")
print("PASS all twelve native Beaststalker objective slots resolve their actual exact dungeon bosses")
