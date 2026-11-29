-- Regression: a cleared Stranglethorn with 14 catalog starts, 6 locked
-- follow-ups and no offer from the game must not advertise any pickups.
local A={char={},NQTDB={GuideChainPredecessors={}}}
local offers={}
function UnitLevel()return 40 end
function UnitFactionGroup()return "Alliance" end
function UnitRace()return "Human","Human",1 end
function UnitClass()return "Hunter","HUNTER",3 end
C_Map={GetBestMapForUnit=function()return 1434 end}
C_QuestLog={
 GetQuestsOnMap=function(map)return offers[map] end,
 IsQuestFlaggedCompleted=function()return false end,
 GetQuestRewardXP=function(id)return id==30001 and 100 or 1000 end,
}
A.ForeverLevelGuideQuests={}
A.LevelGuideQuestGivers={}
local function add(id,map,area)
 A.ForeverLevelGuideQuests[id]={30,40,area,0,"ffffffffffffffff",5,1,0,"Quest "..id,{}}
 A.LevelGuideQuestGivers[id]={{map,.4,.5,1,id+90000,"Quest giver"}}
end
for i=1,20 do
 local q=20000+i
 add(q,1434,33)
 if i>14 then A.NQTDB.GuideChainPredecessors[q]={20001} end
end
add(30001,1436,40)
assert(loadfile("NQT/LevelGuide.lua"))("NQT",A)
local function inspect()
 local result=A.BuildLevelGuide()
 for _,p in ipairs(result.places) do
  if p.map==1434 then return p,A.SummarizeLevelGuideArea(p,p.quests,"zones"),A.FilterLevelGuide(result,"forYou") end
 end
 error("Missing Stranglethorn")
end
local p,summary,ranked=inspect()
assert(summary.starts==0 and summary.chain==0 and p.score==0 and #ranked==0,
    ("unconfirmed counts leaked: %d starts, %d chains, %d ranked areas"):format(summary.starts,summary.chain,#ranked))
assert(summary.leads==14 and summary.locked==6 and summary.availableXP==0,"manual leads are separate from today's pickups and XP")
offers[1436]={{questID=30001,isQuestStart=true}}
p,summary,ranked=inspect()
assert(#ranked==1 and ranked[1].map==1436 and p.total==0)
offers[1434]={{questID=20001,isQuestStart=true},{questID=20015,isQuestStart=true}}
p,summary,ranked=inspect()
assert(#ranked==2 and p.available==2 and p.total==2 and summary.starts==1 and summary.chain==1
    and summary.availableXP==2000 and summary.leads==13 and summary.locked==5)
print("PASS exact Stranglethorn 14 speculative starts/6 locked chains do not appear in confirmed counts, ranking or XP; two live offers restore one start and one chain")

