local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
local known={
 [18335]={"Pristine Black Diamond",5,"Archivist Galford",10811,10544},
 [16691]={"Devout Sandals",1,"Maleki the Pallid",10438,10546},
 [16695]={"Devout Mantle",1,"Solakar Flamewreath",10264,9581},
 [16704]={"Dreadmist Sandals",1,"Baroness Anastari",10436,10698},
 [16666]={"Vest of Elements",1,"General Drakkisath",10363,10115},
}
for _,r in ipairs({
 {7483,382194,18335},{7484,383040,18335},{7485,383692,18335},{7646,383730,18335},{97168,475262,18335},{97184,475323,18335},
 {8955,384400,16691},{8955,384402,16695},{9021,384822,16704},{84183,451976,16691},{84183,451978,16695},
 {84208,452100,16666},{97450,475934,16666},
}) do
 local q,obj,item=unpack(r)
 local label,count,name,actor,art=unpack(known[item])
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=obj,itemID=item,numRequired=1},label..": 0/1")==item)
 local names=A.GetQuestDropMobNames(item,q)
 assert(names and #names==count and names[1]==name,"missing exact observed repeat-variant source q"..q.."/"..item)
 local display,id=A.GetQuestMobDisplayID(name,true,q,item,actor)
 assert(display==art and id==actor)
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
end
assert(A.GetQuestDropMobNames(12735,7485)[1]=="Ramstein the Gorger","Existing stitch source must survive the merge")
assert(not A.GetQuestDropMobNames(16694,9021),"Do not use the priest set for the alternate warlock upgrade")
assert(not A.GetQuestDropMobNames(18335,8258),"Next stage does not request this diamond")
print("PASS 13 additional exact 71139 source slots and unchanged neighboring source")
