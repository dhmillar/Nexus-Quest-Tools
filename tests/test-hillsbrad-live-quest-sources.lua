local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={};local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(id)if id==552 or id==556 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"})do
 local p=((mod=="QuestMobData" or mod=="LevelGuide") and patch or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local function goal(id)return AT.GetLevelGuideActionText({id=id,held=true,status="In log"})end
for _,lc in ipairs({"enUS","enGB"}) do locale=lc
 for _,c in ipairs({
  {552,3708,4,{{"Mountain Yeti",2250,1050},{"Giant Yeti",2251,6767}},{"Cave Yeti","Ferocious Yeti"},"Helcular's Rod","Novice Thaivand","Tarren Mill"},
  {556,3714,5,{{"Dalaran Worker",2628,3720}},{"Dalaran Shield Guard","Dalaran Theurgist","Warden Belamoore","Dalaran Summoner"},"10 Worn Stone Tokens","Keeper Bel'varil","internment camp"},
 }) do
  local q,item,count,added,prior,objective,npc,area=unpack(c)
  local names=assert(AT.GetQuestDropMobNames(item,q));local s=table.concat(names,";")
  assert(#names==count,"wrong source count for "..q..": "..s)
  for _,ex in ipairs(added)do
   local model,id=AT.GetQuestMobDisplayID(ex[1],true,q,item)
   assert(s:find(ex[1],1,true) and id==ex[2] and model==ex[3],"missing exact mob: "..ex[1])
  end
  for _,name in ipairs(prior)do assert(s:find(name,1,true),"missing prior target: "..name) end
  local cold=goal(q)
  assert(cold:find(objective,1,true) and cold:find(npc,1,true) and cold:find(area,1,true))
  live={{text="Authoritative objective count: 0/1",finished=false,numFulfilled=0,numRequired=1}}
  assert(goal(q):find("Authoritative objective count: 0/1",1,true));live=nil
 end
 local adjacent=table.concat(AT.GetQuestDropMobNames(3708,553) or {},";")
 assert(not adjacent:find("Mountain Yeti",1,true) and not adjacent:find("Giant Yeti",1,true),"do not apply to later ritual quest")
end
print("PASS exact native Hillsbrad item scopes, portrait ids, cold Guide and live progress")
