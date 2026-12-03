local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={}
local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(id)if id==500 or id==540 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 local p=((mod=="QuestMobs" or mod=="LevelGuide") and patch or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local targets={
 {"Crushridge Ogre",2252,11567},{"Crushridge Brute",2253,610},{"Crushridge Mauler",2254,655},
 {"Crushridge Mage",2255,6705},{"Crushridge Enforcer",2256,416},{"Crushridge Warmonger",2287,536},
}
local function goal(id)return AT.GetLevelGuideActionText({id=id,held=true,status="In log"})end
for _,r in ipairs({{500,2843,"9 Dirty Knucklebones","Marshal Redpath"},{540,3658,"5 Recovered Tomes","Loremaster Dibbs"}})do
 local quest,item,quantity,receiver=unpack(r)
 local names=assert(AT.GetQuestDropMobNames(item,quest))
 assert(#names==6,"missing exact Crushridge choices for "..quest..": "..#names)
 local seen={}
 for _,name in ipairs(names)do seen[name]=true end
 for _,v in ipairs(targets)do
  local display,actor=AT.GetQuestMobDisplayID(v[1],true,quest,item)
  assert(seen[v[1]] and display==v[3] and actor==v[2])
 end
 for _,l in ipairs({"enUS","enGB"})do
  locale=l
  local text=goal(quest)
  assert(text:find(quantity,1,true) and text:find(receiver,1,true))
 end
 live={{text="Live count: 1/9",finished=false,numFulfilled=1,numRequired=9}}
 assert(goal(quest):find("Live count: 1/9",1,true));live=nil
end
assert(goal(540):find("Arm of Gri'lek",1,true))
assert(not goal(542):find("Recovered Tomes",1,true))
for _,n in ipairs(AT.GetQuestDropMobNames(3659,540) or {})do assert(not n:find("Crushridge",1,true),"book falsely shown as an ogre drop") end
print("PASS six verified ogre actors per quest, no book-drop attribution, cold and live steps")
