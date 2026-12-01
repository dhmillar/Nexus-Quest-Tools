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
local function find(rows,id) for _,q in ipairs(rows) do if q.id==id then return q end end end
local rows=AT.GetDungeonGuideQuestList(branch,false)
assert(find(rows,2768) and find(rows,96770) and not find(rows,2846))
assert(not find(AT.GetDungeonGuideQuestList(branch,true),2768))
local hand=AT.GetDungeonGuideWalkthrough(find(rows,2768),branch)
assert(#hand==1 and not hand[1].text:find("Pick up",1,true))
local q={id=12,status="Recorded start",availableHere=true,giver={name="Gaz",map=1446,x=.51,y=.28}}
local p={id="z",kind="dungeon",name="Trial",quests={q}}
assert(#AT.GetDungeonGuideQuestList(p,false)==0);q.dungeonHistoryKnown=true
assert(#AT.GetDungeonGuideQuestList(p,false)==1);q.dungeonNeedsPrior=true
assert(#AT.GetDungeonGuideQuestList(p,false)==0);q.dungeonNeedsPrior=nil
local t=AT.GetDungeonGuideWalkthrough(q,p)
assert(#t==2 and t[1].text:find("Gaz",1,true) and t[1].text:find("51.0, 28.0",1,true) and t[2].text:find("Trial",1,true))
q.held=true;q.status="In log";q.journeySplitDungeonProgress={z=false}
assert(#AT.GetDungeonGuideQuestList(p,false)==1,"Manual browse retains a held quest with a completed regional objective");q.journeySplitDungeonProgress.z=true
assert(#AT.GetDungeonGuideQuestList(p,false)==1);q.journeyActiveRepeat=true
assert(#AT.GetDungeonGuideQuestList(p,false)==0)
print("PASS dungeon planner: real Zul'Farrak faction/history, held toggle, evidence and split objectives, ordered pickup coordinates")