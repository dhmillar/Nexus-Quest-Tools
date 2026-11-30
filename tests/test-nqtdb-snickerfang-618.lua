local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {2581,380474,8391,3,"Snickerfang Jowl",{["Starving Snickerfang"]={5984,8050},["Snickerfang Hyena"]={5985,2714}},2,5986},
 {2603,380556,8391,2,"Snickerfang Jowl",{["Starving Snickerfang"]={5984,8050},["Snickerfang Hyena"]={5985,2714}},2,5986},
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
assert(not A.GetQuestDropMobNames(8391,2604),"No new variant presumed")
assert(not A.GetQuestDropMobNames(8392,2603),"Do not leak quest source")
print("PASS Questie-off exact jowl source portraits for the two native active quest variants")

