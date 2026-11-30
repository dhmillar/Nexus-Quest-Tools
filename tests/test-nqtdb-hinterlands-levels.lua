local AT={char={}}
local faction,race="Alliance",1
local held,offers={},{}
local level=41
UnitLevel=function()return level end
UnitRace=function()return "Human","Human",race end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return faction end
GetLocale=function()return "enUS" end
C_Map={
    GetBestMapForUnit=function()return 1425 end,
    GetMapInfo=function(id)if id==1425 then return {name="The Hinterlands",mapType=3} end end,
    GetAreaInfo=function(id)if id==348 then return "The Hinterlands" end end,
}
C_QuestLog={
    GetQuestsOnMap=function(map)return map==1425 and offers or {} end,
    IsQuestFlaggedCompleted=function()return false end,
    GetAllCompletedQuestIDs=function()return {} end,
}
AT.GetLevelGuideQuestLog=function()return held end
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","LevelGuideGivers","NQTDB","LevelGuide"})do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local function get(q)
    for _,p in ipairs(AT.BuildLevelGuide(nil,1).places)do
        for _,r in ipairs(p.quests)do if r.id==q then return r end end
    end
end
for _,r in ipairs({{86615,"Treaty Obligations",279171,1,"5s"},{86620,"Fledgling Rescue",279229,6,"82s"}})do
    local q=r[1]
    local catalog=assert(AT.ForeverLevelGuideQuests[q])
    assert(catalog[1]==40 and catalog[2]==41 and catalog[9]==r[2])
    assert(catalog[10][1][2]==r[3] and catalog[10][1][3]==r[4])
    assert(AT.NQTDB.QuestFacts[q][2]==41 and AT.NQTDB.QuestFacts[q][3][1]==r[3])
    local cold=assert(get(q),"historical exact starter is missing from cold Browse")
    assert(cold.level==41 and cold.min==40 and cold.giver.displayOnly and cold.status=="Recorded start")
    assert(not cold.confirmed and not cold.journeyOffers,"a cold lead is not an eligible pickup")
    assert(not AT.TrackLevelGuideGiver(cold),"rounded historical coordinate may only be previewed")
    assert(AT.GetLevelGuideRewardRows(q)[1].text==r[5],"direct quest-catalog reward")
    assert(AT.GetLevelGuideObjectiveRows(q)[1].item==r[3],"same objective ID retains current counts")
end
faction,race="Horde",2
assert(not get(86615) and not get(86620),"Alliance historical observations cannot widen to Horde cold leads")
offers={{questID=86615,isQuestStart=true,startMapID=1425,x=.119,y=.468}}
assert(not get(86615),"Treaty Obligations keeps its exact Alliance restriction even with a map row")
faction,race="Alliance",1
offers[2]={questID=86620,isQuestStart=true,startMapID=1425,x=.098,y=.445}
level=39;assert(not get(86615) and not get(86620),"minimum level applies even with map evidence")
level=40
for _,q in ipairs({86615,86620})do
    local live=assert(get(q))
    assert(live.level==41 and live.fits and live.confirmed and live.status=="Pick up" and live.journeyOffers)
end
offers={}
held[86615]={title="Treaty Obligations",level=40,destination=1425}
assert(get(86615).level==40 and get(86615).status=="In log","native held quest level takes precedence over static data")
print("PASS Forever Hinterlands levels/objectives/rewards, historical-only starter preview, exact live pickup, minimum and faction, and native held priority")
