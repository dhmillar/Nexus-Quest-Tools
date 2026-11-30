local A={db={},char={}}
Questie=nil
local locale="enUS"
function GetLocale()return locale end
function UnitFactionGroup()return "Alliance"end
local live={}
C_QuestLog={GetQuestObjectives=function(q)return live[q]end}
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","ForeverVerifiedEndpoints","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local q,actor,name=97277,269075,"Snow Leopard Prowler"
local t={type="monster",npcID=actor,numRequired=1,text=name.." slain: 0/1",finished=false}
local n,id=A.GetQuestKillMobName(q,t,t.text)
if (...)=="before" then assert(not n);print("PASS exact missing target baseline");return end
assert(n==name and id==actor)
assert(A.GetQuestMobDisplayID(n,true,q,nil,id)==749)
local n2,id2=A.GetQuestKillMobName(q,{type="monster"},name..": 0/1")
assert(n2==name and id2==actor)
assert(not A.GetQuestKillMobName(q,{type="monster",npcID=4323},t.text),"wrong explicit actor")
assert(not A.GetQuestKillMobName(q,t,"Speak with "..name))
assert(not A.GetQuestKillMobName(97265,{type="monster"},name..": 0/1"),"wrong quest bare caption")
assert(not A.GetQuestMobDisplayID("Snow Leopard",true,q,nil,actor),"no assignment to distinct NPC name")
assert(not A.GetQuestLootObjectName(q,277976),"quest log item not spuriously identified as a pickup object")
locale="frFR";assert(not A.GetQuestKillMobName(q,t,t.text))
print("PASS Questie-off exact Prowler target and portrait, protected negatives")
