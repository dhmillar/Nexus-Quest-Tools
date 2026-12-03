local base=(arg and arg[1]) or "NQT"
local patch=arg and arg[2] or base
local AT={}
local locale,live="enUS",{}
function GetLocale()return locale end
C_QuestLog={GetQuestObjectives=function(q)return live[q] end}
C_Map={GetBestMapForUnit=function()return 1445 end,GetMapInfo=function(id)return {mapType=3,name="Theramore"}end}
for _,f in ipairs({"DungeonCatalog","LevelGuideData","ForeverQuestFacts","ForeverVerifiedEndpoints","LevelGuideGivers","QuestMobData","NQTDB","EverlootDrops","QuestMobs","LevelGuideObjectiveText","LevelGuide"})do
 local p=(f=="QuestMobs" or f=="LevelGuideObjectiveText" or f=="LevelGuide") and patch or base
 assert(loadfile(p.."/"..f..".lua"))("NQT",AT)
end
local function goal(id)return AT.GetLevelGuideActionText({id=id,held=true,status="In log"})end
for _,l in ipairs({"enUS","enGB"})do
 locale=l
 assert(AT.IsForeverOutdoorQuest(93604) and not AT.ForeverDungeonForQuest(93604))
 local cold=goal(93604)
 assert(cold and cold:find("outside Razorfen Downs",1,true),"outdoor hotfix missing from cold Guide")
 assert(cold:find("Bristleback Retreat",1,true) and cold:find("Shen'dralas",1,true) and cold:find("Kog'thug",1,true))
 assert(not cold:find("Desolace",1,true))
 local details=AT.GetLevelGuideObjectiveText(93604)
 assert(details and details:find("outside Razorfen Downs",1,true) and not details:find("Desolace",1,true))
 local action,liveUsed=AT.GetLevelGuideObjectiveRows(95198)
 assert(not liveUsed)
 local seen=false
 for _,row in ipairs(action)do
  if row.text:find("Relieve Jaina's guard and eavesdrop",1,true) then seen=true;assert(row.kind=="other" and not row.npc) end
  assert(row.kind~="kill" and row.item~=269000,"provided kit or interaction is mislabeled as loot or combat")
 end
 assert(seen,"exact native eavesdrop objective missing")
 assert(goal(95198):find("SI:7 Disguise Kit",1,true) and goal(95198):find("Theramore Mage Tower",1,true))
 assert(not AT.IsScriptedQuestObjective(95198,{type="monster",objectiveID=470485,creatureID=260147}))
 assert(not AT.IsScriptedQuestObjective(95198,{type="monster",objectiveID=470484,creatureID=260146}))
 live[93604]={{text="Native blood progress: 0/1",finished=false,numFulfilled=0,numRequired=1}}
 live[95198]={{type="monster",objectiveID=470485,creatureID=260146,text="Native eavesdrop progress: 0/1",finished=false,numFulfilled=0,numRequired=1}}
 assert(goal(93604):find("Native blood progress: 0/1",1,true))
 assert(goal(95198):find("Native eavesdrop progress: 0/1",1,true))
 local rows,isLive=AT.GetLevelGuideObjectiveRows(95198)
 assert(isLive and #rows==1 and rows[1].text==live[95198][1].text and rows[1].kind=="other")
 live={}
 local ready=AT.GetLevelGuideActionText({id=95198,held=true,status="Turn in",journeyDialogActor="Sully McCleary"})
 assert(ready=="Turn in to Sully McCleary.")
end
print("PASS outdoor Agamaggan and provided-kit Theramore Guide, exact action mode and authoritative live progress")
