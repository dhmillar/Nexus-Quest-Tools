local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={}
local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(id)if id==4783 or id==1525 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 local p=((mod=="QuestMobs" or mod=="LevelGuide" or mod=="QuestMobData") and patch or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local function goal(id)return AT.GetLevelGuideActionText({id=id,held=true,status="In log"})end
local function assertSources(id,item,want)
 local seen=assert(AT.GetQuestDropMobNames(item,id))
 assert(#seen==#want,"wrong source count: "..id.."/"..item..": "..#seen)
 local names={}
 for _,n in ipairs(seen)do assert(not names[n]);names[n]=true end
 for _,v in ipairs(want)do
  local d,npc=AT.GetQuestMobDisplayID(v[1],true,id,item)
  assert(names[v[1]] and d and d>0 and npc==v[2],v[1].." has wrong or missing identity or portrait")
 end
end
for _,l in ipairs({"enUS","enGB"})do
 locale=l
 assertSources(4783,6989,{{"Hatefury Rogue",4670},{"Hatefury Trickster",4671},{"Hatefury Felsworn",4672},
   {"Hatefury Betrayer",4673},{"Hatefury Shadowstalker",4674},{"Hatefury Hellcaller",4675},{"Prince Kellen",14225}})
 assertSources(1525,5026,{{"Razormane Water Seeker",3267},{"Razormane Thornweaver",3268},{"Razormane Geomancer",3269},{"Razormane Mystic",3271}})
 assertSources(1525,6652,{{"Burning Blade Cultist",3199}})
 assertSources(94466,5026,{{"Tunnel Rat Geomancer",1174}})
 assertSources(94466,6652,{{"Stonesplinter Seer",1166}})
 assert(goal(4783):find("10 Vials of Hatefury Blood",1,true) and goal(4783):find("Mannoroc Coven",1,true) and goal(4783):find("Menara Voidrender",1,true))
 assert(goal(1525):find("eastern Barrens",1,true) and goal(1525):find("Razor Hill",1,true) and goal(1525):find("Telf Joolam",1,true))
 live={{text="Live objective: 1/10",finished=false,numFulfilled=1,numRequired=10}}
 assert(goal(4783):find("Live objective: 1/10",1,true) and goal(1525):find("Live objective: 1/10",1,true))
 live=nil
end
print("PASS exact quest targets, faction and item isolation, cold guide and live precedence")
