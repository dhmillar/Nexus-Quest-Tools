local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={}
local locale,live="enUS",nil
function GetLocale() return locale end
C_QuestLog={GetQuestObjectives=function(q) if q==1961 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"}) do
 local p=((mod=="QuestMobData" or mod=="LevelGuide") and patch or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local function goal() return AT.GetLevelGuideActionText({id=1961,held=true,status="In log"}) end
for _,loc in ipairs({"enUS","enGB"}) do
 locale=loc
 local list=AT.GetQuestDropMobNames(7293,1961)
 local names=table.concat(list,";")
 for _,a in ipairs({{3577,3538,"Dalaran Brewmaster"},{3578,3539,"Dalaran Miner"}}) do
  assert(names:find(a[3],1,true),"missing exact mana-gem actor "..a[3])
  local disp,id=AT.GetQuestMobDisplayID(a[3],true,1961,7293)
  assert(disp==a[2] and id==a[1])
 end
 assert(#list==4 and names:find("Dalaran Mage",1,true) and names:find("Dalaran Protector",1,true))
 local linen=table.concat(AT.GetQuestDropMobNames(2589,1961) or {},";")
 assert(not linen:find("Dalaran Brewmaster",1,true) and not linen:find("Dalaran Miner",1,true))
 for _,t in ipairs({"10 Linen Cloth","6 Dalaran Mana Gems","Silverpine","Josef Gregorian","Undercity","Magic Quarter"}) do
  assert(goal():find(t,1,true),"missing guide detail "..t)
 end
 live={{text="Native gem progress: 4/6",finished=false,numFulfilled=4,numRequired=6}}
 assert(goal():find("Native gem progress: 4/6",1,true));live=nil
end
print("PASS exact Gathering Materials gem targets and cold guide; no linen leakage and live progress unchanged")
