local AT={char={}}
function GetLocale()return "enUS" end
local live
C_QuestLog={GetQuestObjectives=function()return live end}
for _,f in ipairs({"LevelGuideData","QuestMobData","QuestMobs","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,c in ipairs({{6124,12299,"Cure sickly deer"},{6129,12297,"Cure sickly gazelles"}})do
 local q,credit,label=unpack(c)
 local d=assert(AT.ForeverLevelGuideQuests[q])
 assert(d[10][1][1]==1 and d[10][1][2]==credit and d[10][1][3]==10)
 live=nil
 local rows,active=AT.GetLevelGuideObjectiveRows(q)
 assert(not active and rows[1].kind=="other" and rows[1].text==label..": 0/10" and not rows[1].npc and not rows[1].mob,
  "authored salve interaction still showed as a cold catalog kill: "..q)
 local solo=AT.ScoreLevelGuideQuest(q,d,14,1,{})
 local group=AT.ScoreLevelGuideQuest(q,d,14,3,{})
 assert(solo.kind=="other" and solo.kills==0 and group.work==solo.work)
 -- No native IDs in witnessed export: don't change classification/selection of held objectives.
 live={{type="monster",npcID=credit,text="Control mob slain: 3/10",finished=false,numRequired=10,numFulfilled=3}}
 assert(not AT.IsScriptedQuestObjective(q,live[1],live[1].text))
 rows,active=AT.GetLevelGuideObjectiveRows(q)
 assert(active and rows[1].text==live[1].text and rows[1].kind=="kill")
 local held=AT.ScoreLevelGuideQuest(q,d,14,1,{held=true,status="In log"})
 assert(held.kills==7)
end
print("PASS exact static-only Curing the Sick work on both factions; native held counters untouched")
