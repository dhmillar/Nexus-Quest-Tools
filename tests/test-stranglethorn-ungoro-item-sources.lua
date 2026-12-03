local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={};local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(id)if id==605 or id==613 or id==4496 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 local p=((mod=="QuestMobData" or mod=="LevelGuide") and patch or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local function goal(id)return AT.GetLevelGuideActionText({id=id,held=true,status="In log"})end
for _,lc in ipairs({"enUS","enGB"})do locale=lc
 for _,v in ipairs({
  {605,3918,1551,2174,"Ironjaw Basilisk",5,"10 Singing Crystal Shards","Crank Fizzlebub","shore south of Zul'Kunda",{"Cold Eye Basilisk","Crystal Spine Basilisk","Stone Maw Basilisk","Thrashtail Basilisk"}},
  {613,3930,723,11568,"Mosh'Ogg Butcher",5,"Maury's Key","Sea Wolf Mackinley","Mosh'Ogg Mound",{"Mosh'Ogg Mauler","Mosh'Ogg Shaman","Mosh'Ogg Spellcrafter","Mosh'Ogg Warmonger"}},
 })do
  local q,item,actor,model,name,count,countText,receiver,area,prior=unpack(v)
  local names=AT.GetQuestDropMobNames(item,q)
  assert(#names==count,"expected "..count.." typed sources for "..q..": "..#names)
  local text=table.concat(names,";")
  for _,n in ipairs(prior)do assert(text:find(n,1,true),n)end
  local display,id=AT.GetQuestMobDisplayID(name,true,q,item)
  assert(id==actor and display==model and text:find(name,1,true))
  assert(not text:find("Gorishi Hive Queen",1,true) and not text:find("Mosh'Ogg Lord",1,true))
  local cold=goal(q);assert(cold:find(countText,1,true) and cold:find(receiver,1,true) and cold:find(area,1,true))
  live={{text="Current progress: 0/1",finished=false,numFulfilled=0,numRequired=1}}
  assert(goal(q):find("Current progress: 0/1",1,true));live=nil
 end
 local gland=table.concat(assert(AT.GetQuestDropMobNames(11837,4496)),";")
 assert(not gland:find("Gorishi Hive Queen",1,true) and not gland:find("Gorishi Hive Guard",1,true),"no prerequisite gated summon as initial collection")
 assert(goal(4496):find("5 Un'Goro Soil",1,true) and goal(4496):find("Pestlezugg",1,true))
 live={{text="Native gland: 0/1",finished=false,numFulfilled=0,numRequired=1}}
 assert(goal(4496):find("Native gland",1,true));live=nil
end
print("PASS two bounded exact loot targets, preserved actor sets, native counts and localized Guide gating")
