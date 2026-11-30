local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,v in ipairs({{8958,384739,384740,384741},{9021,384822,384823,384824}}) do
 for _,r in ipairs({
  {v[2],16704,"Dreadmist Sandals","Baroness Anastari",10436,10698},
  {v[3],16699,"Dreadmist Leggings","Baron Rivendare",10440,10729},
  {v[4],16701,"Dreadmist Mantle","Jandice Barov",10503,11073},
 }) do
  local slot,item,label,name,npc,art=unpack(r)
  local n=A.GetQuestDropMobNames(item,v[1])
  assert(n and #n==1 and n[1]==name,"missing Dreadmist source q"..v[1].."/"..item)
  assert(A.ResolveRankQuestObjectiveItem(v[1],{type="item",objectiveID=slot,itemID=item,numRequired=1},label..": 0/1")==item)
  local display,id=A.GetQuestMobDisplayID(name,true,v[1],item,npc)
  assert(display==art and id==npc)
  assert(A.GetRankQuestDropRateSuffix(v[1],item)=="")
 end
end
assert(not A.GetQuestDropMobNames(16699,9019),"Do not use Warlock armor on the Priest objective")
print("PASS both native Dreadmist variants display all three exact source portraits")
