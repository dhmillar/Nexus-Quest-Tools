-- Run against the bundled catalog and real guide builder without a dungeon addon.
local AT={char={}}
local playerLevel=46
local side,class,done,held,offers,xp="Alliance",3,{},{},{},{}
local rewardReads={}; local zoneOffers={}
function UnitLevel()return playerLevel end
function UnitFactionGroup()return side end
function UnitClass()return "Test","TEST",class end
function UnitRace()return "Human","Human",side=="Alliance" and 1 or 2 end
C_Map={
 GetBestMapForUnit=function()return 1446 end,
 GetMapChildrenInfo=function(id,kind)
  return id==1414 and kind==4 and {{mapID=50001,name="Zul'Farrak"}} or {}
 end
}
C_QuestLog={
 IsQuestFlaggedCompleted=function(id)return done[id]==true end,
 GetQuestDifficultyLevel=function()return 46 end,
 GetQuestTagInfo=function(id)if id==200012 then return {tagID=81} end end,
 GetTitleForQuestID=function()return "Verified dungeon starter" end,
 GetQuestsOnMap=function(id)return id==50001 and offers or id==1446 and zoneOffers or {} end,
 GetQuestRewardXP=function(id)rewardReads[id]=(rewardReads[id] or 0)+1;return xp[id] end,
}
function AT.GetLevelGuideQuestLog()return held end
for _,file in ipairs({"NQTDB","DungeonCatalog","LevelGuideData","LevelGuide"}) do
 assert(loadfile("NQT/"..file..".lua"))("NQT",AT)
end
local function place(result,name)
 for _,p in ipairs(result.places)do if p.name==name then return p end end
 error(name)
end
local function quest(p,id)
 for _,q in ipairs(p.quests)do if q.id==id then return q end end
end
held[2768]={title="Divino-matic Rod",level=47}
held[3042]={title="Troll Temper",level=45}
done[2846]=true
for _,id in ipairs({96770,96775,80411,82084,2769,2991}) do offers[#offers+1]={questID=id,isQuestStart=true} end
local branch=place(AT.BuildLevelGuide(),"Zul'Farrak")
assert(branch.catalogCount==15 and branch.heldCount==2 and branch.total<branch.catalogCount)
assert(quest(branch,96770) and not quest(branch,96775))
assert(not quest(branch,2846) and not quest(branch,80411) and not quest(branch,82084))
class=4;assert(not quest(place(AT.BuildLevelGuide(),"Zul'Farrak"),80411))
done[80526]=true;assert(quest(place(AT.BuildLevelGuide(),"Zul'Farrak"),80411))
class=8;assert(quest(place(AT.BuildLevelGuide(),"Zul'Farrak"),82084))
side="Horde";branch=place(AT.BuildLevelGuide(),"Zul'Farrak")
assert(not quest(branch,96770) and quest(branch,96775))
assert(not quest(branch,2769) and not quest(branch,2991))
assert(#AT.ForeverDungeonsForQuest(96075)==2 and #AT.ForeverDungeonsForQuest(96088)==3)
side,class="Alliance",3
offers={{questID=200010,isQuestStart=true},{questID=200011,isQuestStart=true,inProgress=true}}
branch=place(AT.BuildLevelGuide(),"Zul'Farrak")
assert(branch.catalogCount==16 and quest(branch,200010) and not quest(branch,200011))
held[200012]={title="Native log dungeon quest",level=46,dungeon="Zul'Farrak"}
held[200013]={title="Stale log heading",level=46,dungeon="Zul'Farrak"}
held[200014]={title="Verified objective map",level=46,targetMap=50001}
branch=place(AT.BuildLevelGuide(),"Zul'Farrak")
assert(branch.catalogCount==18 and branch.heldCount==4)
assert(quest(branch,200012) and not quest(branch,200013) and quest(branch,200014))
-- Two otherwise identical objectives, discovered from catalog membership
-- and absent from the quest log. Change rewards only and expect the ordering
-- of both quests AND locations to respond to exact XP.
AT.ForeverLevelGuideQuests={
 [211001]={40,46,1176,81,"ffffffffffffffff",5,1,0,"First discovery",{{1,999,2}}},
 [211002]={40,46,440,0,"ffffffffffffffff",5,1,0,"Second discovery",{{1,999,2}}},
}
offers,held,done={{questID=211001,isQuestStart=true}}, {}, {}
zoneOffers={{questID=211002,isQuestStart=true}}
xp={[211001]=4700,[211002]=900}
local function checkOrdering(expected)
 rewardReads={}
 local result=AT.BuildLevelGuide()
 local dungeon,zone=place(result,"Zul'Farrak"),place(result,"Tanaris")
 local rows=AT.FilterLevelGuide(result,"forYou")
 assert(#rows==2 and rows[1].name==expected)
 assert(rewardReads[211001]==1 and rewardReads[211002]==1)
 assert(quest(dungeon,211001).exactXP==xp[211001] and quest(zone,211002).exactXP==xp[211002])
 assert(quest(dungeon,211001).status=="Pick up" and quest(zone,211002).status=="Pick up")
end
checkOrdering("Zul'Farrak");xp[211001],xp[211002]=900,4700;checkOrdering("Tanaris")
print("PASS Zul'Farrak census, held quest counts, faction and class gates, native dungeon POIs, cross-dungeon weeklies, and two-sample XP ranking")


