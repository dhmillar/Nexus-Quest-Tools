local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local item=20404
for _,r in ipairs({{8323,381880},{8318,381817},{8324,nil}}) do
 local q,rec=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=rec,itemID=item,numRequired=10},"Encrypted Twilight Text: 0/10")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==3,"expected three verified sources on active quest "..q)
 assert(n[1]=="Twilight Geolord","The primary quest row must keep the verified Geolord portrait and target")
 local actors={["Twilight Geolord"]=11881,["Twilight Avenger"]=11880,["Twilight Flamereaver"]=15201}
 for _,a in ipairs(n)do
  local id=assert(actors[a])
  local art,npc=A.GetQuestMobDisplayID(a,true,q,item,id)
  assert(npc==id)
  if id==11881 then assert(art==11819) else assert(not art,"No static model assumed") end
  assert(not A.GetQuestMobDisplayID(a,true,q,item,11883))
  actors[a]=nil
 end
 assert(not next(actors))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
end
assert(not A.GetQuestDropMobNames(item,8319))
assert(not A.GetQuestDropMobNames(20405,8323))
print("PASS two additional Twilight target names, existing Geolord model, no guessed new art or percentages")
