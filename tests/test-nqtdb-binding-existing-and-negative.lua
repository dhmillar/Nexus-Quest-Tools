local A={}
Questie=nil
function GetLocale()return "enUS"end
for _,m in ipairs({"LevelGuideData","QuestMobData","EverlootDrops","ClassicQuestMobReferences","NQTDB","QuestMobs"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({{97176,14564,"Terrordale Spirit",25,10700},{98205,4323,"Searing Hatchling",8,715},{98205,4324,"Searing Whelp",8,397}})do
 local q,id,n,k,art=unpack(r); local label=n.." slain: 0/"..k
 local name,actor=A.GetQuestKillMobName(q,{type="monster",npcID=id},label)
 assert(name==n and actor==id and A.GetQuestMobDisplayID(name,true,q,nil,actor)==art)
 print("already supported",q,id,art)
end
assert(not A.GetQuestKillMobName(95602,{type="monster",npcID=272603},"Twilight Ritual Circle destroyed: 0/5"))
assert(not A.GetQuestKillMobName(98386,{type="monster",npcID=271912},"Tarantula Egg destroyed: 0/6"))
assert(not A.GetQuestKillMobName(97257,{type="monster",npcID=268764},"Complete the Ritual with Olariaan"))
print("PASS no fake targets for three explicit interaction credits")
