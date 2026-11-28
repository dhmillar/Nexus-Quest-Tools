local AT={}
function GetLocale()return "enUS"end
local active={}
C_QuestLog={GetQuestObjectives=function(q)return active[q]end}
for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
   assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,v in ipairs({
    {5727,480284,3216,"Gauge Neeru Fireblade's reaction","Neeru Fireblade",3754},
    {99435,480182,12580,"Reginald's March","Reginald Windsor",9052},
}) do
    local q,oid,id,label,n,art=unpack(v)
    active[q]={{type="monster",objectiveID=oid,npcID=id,text=label..": 0/1",finished=false}}
    local rows,live=AT.GetLevelGuideObjectiveRows(q)
    assert(live and rows[1].npc==id and rows[1].mob==n and rows[1].kind=="other" and rows[1].display==art)
    active[q][1].npcID=id+1;rows=AT.GetLevelGuideObjectiveRows(q)
    assert(not rows[1].npc and not rows[1].display)
end
print("PASS investigation and escort targets resolve as exact non-hostile objective NPCs")
