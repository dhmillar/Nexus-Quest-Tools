local AT={}
function GetLocale()return "enUS"end
local active={}
C_QuestLog={GetQuestObjectives=function(q)return active[q]end}
for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
   assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,v in ipairs({
    {93016,465957,253471,"Speak with Mordent Evenshade","Mordent Evenshade",30120,253623},
    {79946,446962,5492,"Learn more about Aeonas from Katherine","Katherine the Pure",3289,218238},
}) do
    local q,oid,id,label,n,art,credit=unpack(v)
    active[q]={{type="monster",objectiveID=oid,npcID=credit or id,text=label..": 0/1",finished=false}}
    local rows,live=AT.GetLevelGuideObjectiveRows(q)
    assert(live and rows[1].npc==id and rows[1].mob==n and rows[1].kind=="other" and rows[1].display==art)
    active[q][1].npcID=id+1;rows=AT.GetLevelGuideObjectiveRows(q)
    assert(not rows[1].npc and not rows[1].display)
end
print("PASS investigation and escort targets resolve as exact non-hostile objective NPCs")


