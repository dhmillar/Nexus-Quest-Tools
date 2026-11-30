local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {98042,476778,279279,1,"Peerless Eye",{["Twilight Disciple"]={2338,2873}},1,2339},
 {97447,475911,21928,15,"Winterspring Blood Sample",{["Elder Shardtooth"]={7445,8837},["Rabid Shardtooth"]={7446,3200}},2,7444},
}) do
 local q,obj,item,n,label,actors,count,wrong=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=n},label..": 0/"..n)==item)
 local names=A.GetQuestDropMobNames(item,q)
 assert(names and #names==count,"missing expected exact Forever source for "..label)
 for _,name in ipairs(names) do
  local rec=assert(actors[name])
  local display,actor=A.GetQuestMobDisplayID(name,true,q,item,rec[1])
  assert(actor==rec[1] and display==rec[2])
  assert(not A.GetQuestMobDisplayID(name,true,q,item,wrong))
  actors[name]=nil
 end
 assert(not next(actors))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
end
assert(not A.GetQuestDropMobNames(16671,97447),"Armor hand-in is not a bear drop")
assert(not A.GetQuestDropMobNames(279279,98043),"Do not leak quest source")
print("PASS Questie-off exact Twilight Disciple and Alliance shaman bear source portraits")
