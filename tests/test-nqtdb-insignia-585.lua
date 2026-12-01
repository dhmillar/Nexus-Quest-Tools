local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,item=95195,268540
assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=473551,itemID=item,numRequired=10},"Bloodied Insignia: 0/10")==item)
local n=A.GetQuestDropMobNames(item,q)
assert(n and #n==9,"held Bloodied Insignia sources missing")
local have={}
for _,name in ipairs(n)do have[name]=true end
for _,r in ipairs({{250622,"Ragged Ghoul",414},{250656,"Fallen Berserker",9784},{255964,"Fallen Necromancer",9785},
 {250624,"Skeletal Mage",7550},{250627,"Ghoul",1065},{250630,"Plague Ghoul",559},
 {250689,"Living Monstrosity",10433},{255109,"Flesh Golem",1693},{250623,"Mangled Cadaver",4631}})do
 local id,name,art=unpack(r); assert(have[name])
 local d,actor=A.GetQuestMobDisplayID(name,true,q,item,id);assert(d==art and actor==id)
 assert(not A.GetQuestMobDisplayID(name,true,q,item,id==250627 and 250622 or 250627))
end
assert(A.GetRankQuestDropRateSuffix(q,item)=="")
assert(not A.GetQuestLootObjectName(q,item))
assert(not A.GetQuestDropMobNames(item,91569))
assert(not A.GetQuestDropMobNames(268535,q),"Different item with same name must not inherit the held-item binding")
print("PASS exact Bloodied Insignia held acquisition portraits without alternate same-name item or actors or pooled rates")


