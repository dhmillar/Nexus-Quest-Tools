local AT={}
local locale,live="enUS",nil
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(q)if q==3444 then return live end end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","LevelGuide"})do assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
local function goal()return AT.GetLevelGuideActionText({id=3444,held=true,status="In log"})end
for _,l in ipairs({"enUS","enGB"})do
 locale=l
 for _,s in ipairs({"Stone Circle","Marvon's Chest","Ratchet","Marvon Rivetseeker","Tanaris"})do assert(goal():find(s,1,true),"missing Stone Circle instruction: "..s)end
 live={{text="Native circle progress: 0/1",finished=false,numFulfilled=0,numRequired=1}}
 assert(goal():find("Native circle progress: 0/1",1,true));live=nil
end
print("PASS native Stone Circle pickup and recipient in Level Guide with live-progress precedence")
