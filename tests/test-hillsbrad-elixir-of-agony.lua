local root=(arg and arg[1]) or "NQT"
local patch=arg and arg[2]
local AT={}
local locale, live="enUS",nil
function GetLocale() return locale end
C_QuestLog={GetQuestObjectives=function(q) if q==515 then return live end end}
for _,mod in ipairs({"LevelGuideData","ForeverQuestFacts","QuestMobData","EverlootDrops","ClassicQuestDropReferences","ClassicQuestMobReferences","NQTDB","QuestMobs","LevelGuide"}) do
 local p=((mod=="QuestMobData" or mod=="LevelGuide") and patch or root).."/"..mod..".lua"
 assert(loadfile(p))("NQT",AT)
end
local function sources(item,q) return table.concat(AT.GetQuestDropMobNames(item,q) or {},";") end
local function goal() return AT.GetLevelGuideActionText({id=515,held=true,status="In log"}) end
for _,loc in ipairs({"enUS","enGB"}) do
 locale=loc
 local scales=sources(3509,515)
 for _,n in ipairs({"Daggerspine Shorehunter","Daggerspine Shorestalker","Daggerspine Siren","Daggerspine Screamer"}) do
  assert(scales:find(n,1,true),"missing exact scale target "..n)
 end
 assert(#AT.GetQuestDropMobNames(3509,515)==4 and not scales:find("Lady Zephris",1,true))
 local display,id=AT.GetQuestMobDisplayID("Daggerspine Screamer",true,515,3509)
 assert(display==4976 and id==2370,"wrong macro/display identity")
 assert(not sources(3510,515):find("Daggerspine Screamer",1,true),"must not apply to Torn Fin Eyes")
 assert(not sources(3509,517):find("Daggerspine Screamer",1,true),"must not leak into follow-up")
 local cold=goal()
 for _,s in ipairs({"Mudsnout Mixture","Strong Troll's Blood Elixir","5 Daggerspine Scales","5 Torn Fin Eyes","southern Hillsbrad coast","Apothecary Lydon","Tarren Mill"}) do
  assert(cold:find(s,1,true),"missing guide detail "..s)
 end
 live={{text="Daggerspine Scales: 3/5",finished=false,numFulfilled=3,numRequired=5}}
 assert(goal():find("Daggerspine Scales: 3/5",1,true));live=nil
end
print("PASS Elixir of Agony exact scale targets, portrait identity, and directional guide with live-progress precedence")
