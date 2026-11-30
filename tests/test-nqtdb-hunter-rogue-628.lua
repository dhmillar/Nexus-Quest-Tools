local A={db={rankQuestDropRates=true,rankQuestLegacyDropRates=false}}
Questie=nil
function GetLocale()return "enUS" end
function IsInGroup()return false end
for _,m in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","QuestHUD"}) do
 assert(loadfile("NQT/"..m..".lua"))("NQT",A)
end
for _,r in ipairs({
 {8952,384495},{9017,385020},{84180,451959},{84188,452007},
 {9010,384906,true},{84200,452068,true},{84207,452096,true},
}) do
 local q,slot,rogue=unpack(r)
 local item,label,name,npc,art
 if rogue then item,label,name,npc,art=16721,"Shadowcraft Tunic","General Drakkisath",10363,10115
 else item,label,name,npc,art=16678,"Beaststalker's Pants","Baron Rivendare",10440,10729 end
 assert(A.ResolveRankQuestObjectiveItem(q,{type="item",objectiveID=slot,itemID=item,numRequired=1},label..": 0/1")==item)
 local n=A.GetQuestDropMobNames(item,q)
 assert(n and #n==1 and n[1]==name,"missing dungeon gear source q"..q.."/"..item)
 local display,id=A.GetQuestMobDisplayID(name,true,q,item,npc)
 assert(display==art and id==npc)
 assert(A.GetRankQuestDropRateSuffix(q,item)=="")
end
assert(not A.GetQuestDropMobNames(16721,8952),"Do not put rogue gear on hunter objective")
assert(not A.GetQuestDropMobNames(16678,9010),"Do not put hunter gear on rogue objective")
print("PASS seven exact 71139 high-level Hunter and Rogue gear objectives use verified dungeon sources")
