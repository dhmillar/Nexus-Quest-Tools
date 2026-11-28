local AT={}
function GetLocale()return "enUS"end
local active={}
C_QuestLog={GetQuestObjectives=function(q)return active[q]end}
for _,f in ipairs({"LevelGuideData","QuestMobData","NQTDB","QuestMobs","LevelGuide"})do
   assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
for _,v in ipairs({
    {81745,448737,221210,"Rescue Kroll Mountainshade","Kroll Mountainshade",nil},
    {81747,448739,221216,"Rescue Elenora Marshwalker","Elenora Marshwalker",nil},
    {81783,448818,221270,"Rescue Alyssian Windcaller","Alyssian Windcaller",nil},
    {81784,448819,221268,"Rescue Doran Dreambough","Doran Dreambough",nil},
    {81851,448890,221336,"Rescue Serlina Starbright","Serlina Starbright",nil},
    {81852,448891,221337,"Rescue Veanna Cloudsleeper","Veanna Cloudsleeper",nil},
    {81872,448933,221395,"Rescue Mellias Earthtender","Mellias Earthtender",nil},
    {81873,448934,221398,"Rescue Nerene Brooksinger","Nerene Brooksinger",nil},
    {81874,448935,221399,"Rescue Jamniss Treemender","Jamniss Treemender",nil},
}) do
    local q,oid,id,label,n,art,credit=unpack(v)
    active[q]={{type="monster",objectiveID=oid,npcID=credit or id,text=label..": 0/1",finished=false}}
    local rows,live=AT.GetLevelGuideObjectiveRows(q)
    assert(live and rows[1].npc==id and rows[1].mob==n and rows[1].kind=="other" and rows[1].display==art)
    active[q][1].npcID=id+1;rows=AT.GetLevelGuideObjectiveRows(q)
    assert(not rows[1].npc and not rows[1].display)
end
print("PASS investigation and escort targets resolve as exact non-hostile objective NPCs")






