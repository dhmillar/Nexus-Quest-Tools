local AT={char={}}
local side,locale="Alliance","enUS"
function UnitFactionGroup()return side end
function GetLocale()return locale end
function UnitLevel()return 55 end
function UnitRace()return "Human","Human",1 end
function UnitClass()return "Hunter","HUNTER",3 end
C_Map={GetBestMapForUnit=function()return 2548 end, GetAreaInfo=function(a)if a==16591 then return "Riverglades" end end,
 GetMapInfo=function(m)if m==2548 then return {name="Riverglades",mapType=3}
 elseif m==1447 then return {name="Azshara",mapType=3} end end}
C_QuestLog={IsQuestFlaggedCompleted=function()return false end,GetAllCompletedQuestIDs=function()return {}end}
C_Item={GetItemNameByID=function(i)return ({[266889]="Komuk's Warmaul",[249698]="Feathered Charm Necklace"})[i] end}
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","DungeonCatalog","LevelGuideGivers","NQTDB","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local start=AT.GetShareQuestStart
assert(start(94926,2548)=="Pickup: Komuk's Warmaul from Komuk  |  Riverglades")
assert(start(92070,1447,true)=="Pickup: Feathered Charm Necklace from enemies including Felfire Imp  |  Blackmaw Hold")
side="Horde"
assert(not start(94926,2548),"Alliance-only")
assert(start(92070,nil,true)=="Pickup: Feathered Charm Necklace from enemies including Felfire Imp  |  Blackmaw Hold")
side="Alliance"
local function found()
    local seen={}
    for _,p in ipairs(AT.BuildLevelGuide(55,1).places)do
        for _,q in ipairs(p.quests)do
            if q.id==94926 or q.id==92070 then seen[q.id]={p,q} end
        end
    end
    return seen
end
local seen=found()
assert(not seen[94926] and not seen[92070],"a known drop source is not a server offer")
local w=AT.NQTDB.ItemStarterWitnesses
assert(w[94926][3]==259056 and not w[92070][3],"only the uniquely verified loot actor can be named by ID")
assert(#AT.LevelGuideItemStarts[94926][2]==0 and #AT.LevelGuideItemStarts[92070][2]==0,"no inferred drop coordinates")
AT.GetLevelGuideQuestLog=function()
    return {[94926]={title="Drop the Hammer",level=45},[92070]={title="A Lost Memento",level=55}}
end
C_QuestLog.IsOnQuest=function(q)return q==94926 or q==92070 end
seen=found()
for q,area in pairs({[94926]="Riverglades",[92070]="Blackmaw Hold"})do
    local r=assert(seen[q],"native held entry should not disappear")
    assert(r[1].name==area and r[2].status=="In log" and r[2].held and not r[2].giver,
        "real held progress remains separate from any pickup or waypoint")
end
assert(AT.ForeverQuestFacts[94926][1]==38 and AT.ForeverQuestFacts[92070][1]==47)
locale="deDE"
assert(not start(92070,nil,true):find("Felfire Imp",1,true),"no unlocalized share label")
print("PASS both exact dropped starters, side/min-level facts and actual Level Guide + Share Verify, no pins")
