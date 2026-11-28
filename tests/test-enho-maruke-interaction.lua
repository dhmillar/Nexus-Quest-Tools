local AT={}
function GetLocale()return "enUS"end
local active={}
C_QuestLog={GetQuestObjectives=function(q)return active[q]end}
for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
   assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,v in ipairs({
    {96622,473759,265862,"Poultice Delivered to Enho","Enho Runehoof",144660,265899},
    {96622,473760,265895,"Poultice Delivered to Maruke","Maruke",144667,265900},
}) do
    local q,oid,id,label,n,art,credit=unpack(v)
    active[q]={{type="monster",objectiveID=oid,npcID=credit or id,text=label..": 0/1",finished=false}}
    local rows,live=AT.GetLevelGuideObjectiveRows(q)
    assert(live and rows[1].npc==id and rows[1].mob==n and rows[1].kind=="other" and rows[1].display==art)
    active[q][1].npcID=id+1;rows=AT.GetLevelGuideObjectiveRows(q)
    assert(not rows[1].npc and not rows[1].display)
end
print("PASS investigation and escort targets resolve as exact non-hostile objective NPCs")




