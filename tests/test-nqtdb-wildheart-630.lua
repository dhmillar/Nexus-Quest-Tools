local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,v in ipairs({{8951,384330,384331},{9016,385054,385055},{84179,451952,451953},{84187,452000,452001}}) do
 for _,r in ipairs({
  {v[2],16715,"Wildheart Boots","Mother Smolderweb",10596,9929},
  {v[3],16719,"Wildheart Kilt","Baron Rivendare",10440,10729},
 }) do
  local slot,item,label,name,npc,art=unpack(r)
  assert(A.ResolveRankQuestObjectiveItem(v[1],{type="item",objectiveID=slot,itemID=item,numRequired=1},label..": 0/1")==item)
  local n=A.GetQuestDropMobNames(item,v[1])
  assert(n and #n==1 and n[1]==name,"missing verified Wildheart source: "..v[1].."/"..item)
  local display,id=A.GetQuestMobDisplayID(name,true,v[1],item,npc)
  assert(display==art and id==npc)
  assert(A.GetRankQuestDropRateSuffix(v[1],item)=="")
 end
 assert(not A.GetQuestDropMobNames(16718,v[1]),"Unverified current Spaulders must remain blank")
end
assert(not A.GetQuestDropMobNames(16715,9017),"Do not put Druid armor in Hunter objectives")
print("PASS eight native Wildheart objective slots resolve exact dungeon boss portraits")
