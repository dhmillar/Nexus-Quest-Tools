local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {92844,465668,254663,"Gently Cursed Bone",11561,"Undead Ravager",11369},


}) do
 local q,obj,item,label,npc,name,art=unpack(r)
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=426},label..": 0/426")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"missing exact Mountain of Bones source for item "..item)
 local display,actor=A.GetQuestMobDisplayID(n[1],true,q,item,npc)
 assert(actor==npc and display==art)
 local wrong=253360
 assert(not A.GetQuestMobDisplayID(n[1],true,q,item,wrong))
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
 local label,id=A.GetQuestLootObjectName(q,item);assert(label=="Valley Bones" and id==nil,"keep the true alternate without inventing an object ID")
end
assert(not A.GetQuestDropMobNames(254663,92873))
print("PASS exact Mountain of Bones quest item sources with verified models and no invented rates")


