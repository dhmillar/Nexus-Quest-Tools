local AT={}
local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(q)if q==4504 then return live end end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","LevelGuide"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local function goal()return AT.GetLevelGuideActionText({id=4504,held=true,status="In log"})end
for _,l in ipairs({"enUS","enGB"})do
 locale=l
 for _,s in ipairs({"12 samples of Super Sticky Tar","tar pits","northern Un'Goro Crater","Tran'rek","Gadgetzan"})do assert(goal():find(s,1,true),"missing Super Sticky instruction: "..s)end
 live={{text="Native tar progress: 3/12",finished=false,numFulfilled=3,numRequired=12}}
 assert(goal():find("Native tar progress: 3/12",1,true));live=nil
end
print("PASS native Super Sticky cold guide and live-progress precedence")
