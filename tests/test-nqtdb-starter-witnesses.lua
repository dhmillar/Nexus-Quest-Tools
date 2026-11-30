local AT={char={}}
local locale="enUS"
function GetLocale()return locale end
function UnitLevel()return 60 end
function UnitRace()return "Human","Human",1 end
function UnitFactionGroup()return "Alliance" end
function UnitClass()return "Hunter","HUNTER",3 end
C_Map={GetBestMapForUnit=function()return 1422 end,
 GetMapInfo=function(m)if m==1422 then return {name="Western Plaguelands",mapType=3} end end}
C_QuestLog={IsQuestFlaggedCompleted=function()return false end, GetAllCompletedQuestIDs=function()return {} end}
C_Item={GetItemNameByID=function(i)if i==13920 then return "Healthy Dragon Scale" end end}
for _,f in ipairs({"DungeonCatalog","LevelGuideData","ForeverQuestFacts","LevelGuideGivers","NQTDB","LevelGuide"}) do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local expected="Pickup: Healthy Dragon Scale from Plagued Hatchling  |  Scholomance"
assert(AT.GetShareQuestStart(5582,nil,true)==expected)
assert(AT.GetShareQuestStart(5582,1422,true)==expected,"outdoor origin hint cannot override the source dungeon")
local function guideRows()
    local matched={}
    for _,p in ipairs(AT.BuildLevelGuide(60,1).places) do
        for _,q in ipairs(p.quests) do
            if q.id==5582 then matched[#matched+1]={p,q} end
        end
    end
    return matched
end
assert(#guideRows()==0,"the item witness alone is not a live offer")
assert(#AT.LevelGuideItemStarts[5582][2]==0,"no fabricated world spots for an instance drop")
AT.GetLevelGuideQuestLog=function()
    return {[5582]={title="Healthy Dragon Scale",level=58}}
end
C_QuestLog.IsOnQuest=function(q)return q==5582 end
local held=guideRows()
assert(#held>=1,"actual guide resolves the held quest")
for _,row in ipairs(held) do
    assert(row[1].kind=="dungeon" and row[1].name=="Scholomance")
    assert(row[2].held and row[2].status=="In log" and not row[2].giver,
        "held entry is real progress, never a fabricated pickup/waypoint")
end
locale="deDE"
local localized=AT.GetShareQuestStart(5582,nil,true)
assert(localized and not localized:find("Plagued Hatchling",1,true))
locale="enUS"
AT.LevelGuideQuestGivers[5582]={{1422,.5,.5,1,123,"Stronger Native Offer"}}
assert(AT.GetShareQuestStart(5582,1422,false):find("Stronger Native Offer",1,true),
    "do not replace an existing known giver")
assert(not AT.NQTDB.ItemStarterWitnesses[4451],"an unconfirmed drop does not name an item starter")
print("PASS Healthy Dragon Scale Share Verify witness, no ghost offer; held quest classified Scholomance without fake pickup")
