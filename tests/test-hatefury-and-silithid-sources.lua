local AT={}
local root=arg and arg[1] or "NQT"
local patch=arg and arg[2]
local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(id)if id==1458 or id==1148 then return live end end}
local changed={QuestMobs=true,QuestMobData=true,LevelGuide=true}
for _,n in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"}) do
 assert(loadfile(((changed[n] and patch) or root).."/"..n..".lua"))("NQT",AT)
end
local sources={
 {"Hatefury Rogue",4670,6741},{"Hatefury Trickster",4671,2021},{"Hatefury Felsworn",4672,2014},
 {"Hatefury Betrayer",4673,11331},{"Hatefury Shadowstalker",4674,11332},{"Hatefury Hellcaller",4675,2014},
 {"Prince Kellen",14225,6743},
}
for _,item in ipairs({6246,6247}) do
 local names=assert(AT.GetQuestDropMobNames(item,1458))
 assert(#names==7,"the exact Hatefury source list must show seven NPCs for "..item.."; got "..#names)
 local seen={}
 for _,n in ipairs(names)do assert(not seen[n]);seen[n]=true end
 for _,r in ipairs(sources)do
  local name,npc,model=unpack(r)
  local art,target=AT.GetQuestMobDisplayID(name,true,1458,item)
  assert(seen[name] and art==model and target==npc,name)
 end
 local other=table.concat(AT.GetQuestDropMobNames(item,1459) or {},"|")
 assert(not other:find("Prince Kellen",1,true),"source override leaked into a different chain stage")
end
local function goal(id)return AT.GetLevelGuideActionText({id=id or 1458,held=true,status="In log"})end
for _,l in ipairs({"enUS","enGB"})do
 locale=l
 assert(goal():find("10 Hatefury Claws and 10 Hatefury Horns",1,true))
 assert(goal():find("Desolace",1,true))
end
assert(not goal(1459):find("Hatefury Claws",1,true))
live={{text="8/10 Hatefury Claws",finished=false,numFulfilled=8,numRequired=10}}
assert(goal():find("8/10 Hatefury Claws",1,true))
locale="frFR";assert(not AT.GetQuestDropMobNames(6246,1458))
locale="enUS";live=nil
local swarm={{4130,"Silithid Searcher",11144},{4131,"Silithid Invader",11143},
 {4132,"Silithid Ravager",11099},{4133,"Silithid Hive Drone",11097}}
for _,item in ipairs({5853,5854,5855})do
 local names=assert(AT.GetQuestDropMobNames(item,1148))
 assert(#names==4,"missing verified Silithid source")
 for _,r in ipairs(swarm)do
  local art,actor=AT.GetQuestMobDisplayID(r[2],true,1148,item)
  assert(art==r[3] and actor==r[1],r[2])
 end
end
assert(goal(1148):find("1 Silithid Heart, 5 Silithid Talons, and 3 Intact Silithid Carapaces",1,true))
print("PASS five quest-scoped items, exact actor IDs/models and cold-guide goals")
