local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={};local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(id)if id==1712 or id==1713 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 local p=((mod=="QuestMobData" or mod=="LevelGuide") and patch or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local function goal(id)return AT.GetLevelGuideActionText({id=id,held=true,status="In log"})end
local expected={{587,"Bloodscalp Warrior",4570},{588,"Bloodscalp Scout",4575},{595,"Bloodscalp Hunter",4574},
 {597,"Bloodscalp Berserker",4579},{660,"Bloodscalp Witch Doctor",4581},{671,"Bloodscalp Headhunter",4580},
 {694,"Bloodscalp Axe Thrower",4572},{697,"Bloodscalp Shaman",4573},{699,"Bloodscalp Beastmaster",4576},
 {701,"Bloodscalp Mystic",4577},{702,"Bloodscalp Scavenger",4571}}
for _,l in ipairs({"enUS","enGB"})do
 locale=l
 local names=assert(AT.GetQuestDropMobNames(3901,1712))
 assert(#names==11,"expected eleven exact Bloodscalp choices, got "..#names)
 local actors={}
 for _,name in ipairs(names)do actors[name]=true end
 for _,v in ipairs(expected)do
  local display,actor=AT.GetQuestMobDisplayID(v[2],true,1712,3901)
  assert(actors[v[2]] and actor==v[1] and display==v[3],v[2])
 end
 for _,line in ipairs({"8 Liferoot","30 Bloodscalp Tusks","1 Essence of the Exile","Bath'rah the Windwatcher","Alterac"})do assert(goal(1712):find(line,1,true),line) end
 assert(goal(1713):find("Whirlwind Heart",1,true) and not goal(1713):find("Bloodscalp",1,true))
 live={{text="Live tusks: 17/30",finished=false,numFulfilled=17,numRequired=30}}
 assert(goal(1712):find("17/30",1,true) and not goal(1712):find("Parchment",1,true))
 live=nil
end
print("PASS eleven exact Cyclonian Tusks targets; complete cold materials, separate Summoning and live authority")
