-- Load the actual 71139 chain and level data and exercise real quest ranking.
local A={char={}}
local level=50
local currentXP=100000
local completed,held,offers={}, {}, {}
function UnitLevel()return level end
function UnitXP()return currentXP end
function UnitXPMax()return 147500 end
function UnitFactionGroup()return "Alliance" end
function UnitRace()return "Human","Human",1 end
function UnitClass()return "Hunter","HUNTER",3 end
C_Map={GetBestMapForUnit=function()return 1446 end}
C_QuestLog={
 GetQuestsOnMap=function(m)return offers[m] or {} end,
 IsQuestFlaggedCompleted=function(q)return completed[q]==true end,
 GetQuestRewardXP=function(q)if q==10 then return 5000 elseif q==110 then return 500 end end,
}
function A.GetLevelGuideQuestLog()return held end
for _,name in ipairs({"NQTDB","LevelGuideData","LevelGuideGivers","DungeonCatalog","LevelGuide"}) do
 assert(loadfile("NQT/"..name..".lua"))("NQT",A)
end
assert(A.NQTDB.GuideChainPredecessors[110][1]==10)
assert(A.NQTDB.GuideMeasuredQuestXP[10][51]==4532)
local thresholds=A.NQTDB.GuideLevelXP
local grand=0;for _,threshold in ipairs(thresholds) do grand=grand+threshold end
assert(#thresholds==59 and grand==4084700 and thresholds[50]==147500 and thresholds[51]==153900)
local gain,final,full=A.ProjectLevelGuideLevels(50,47500+153900+80200,100000,147500)
assert(math.abs(gain-(47500/147500+1+.5))<.001 and final==52 and full)
gain,final,full=A.ProjectLevelGuideLevels(59,250000,0,209800)
assert(gain==1 and final==60 and full)
assert(A.ProjectLevelGuideLevels(50,10000,nil,147500)==nil)
local function area()
 local result=A.BuildLevelGuide()
 for _,p in ipairs(A.FilterLevelGuide(result,"forYou")) do assert(p.kind=="zone") end
 for _,p in ipairs(result.places) do if p.name=="Tanaris" then return p end end
end
local function find(rows,id)
 for _,q in ipairs(rows or {}) do if q.id==id then return q end end
end
-- Force a small catalog for stable chain assertions with the real nextQuest
-- evidence, and verify the native path still wins for an eligible live offer.
local quests=A.ForeverLevelGuideQuests
A.ForeverLevelGuideQuests={}
for _,q in ipairs({10,110}) do A.ForeverLevelGuideQuests[q]=quests[q] end
A.LevelGuideQuestGivers[110]={{1446,.52,.46,0,7724,"Senior Surveyor Fizzledowser"}}
offers[1446]={{questID=10,isQuestStart=true}}
local p=area()
assert(find(p.quests,10) and find(p.lockedChains,110) and not find(p.quests,110))
local r=A.SummarizeLevelGuideArea(p,p.quests,"forYou")
assert(r.availableXP==5000 and r.laterXP==500 and r.chain==0 and r.locked==1)
completed[10]=true;p=area();r=A.SummarizeLevelGuideArea(p,p.quests,"forYou")
assert(not find(p.quests,10) and find(p.quests,110).chain and r.availableXP==0 and r.laterXP==0 and r.chain==0 and r.leads==1)
completed[10]=nil;offers[1446][2]={questID=110,isQuestStart=true};p=area()
assert(find(p.quests,110).status=="Pick up" and not find(p.lockedChains,110))
assert(A.SummarizeLevelGuideArea(p,p.quests,"forYou").availableXP==5500)
completed[110]=true;p=area()
assert(not find(p.quests,110) and not find(p.lockedChains,110))
local f={id=32,chain=true,kind="other",fits=true,estimatedXP=100,variantKey="variant"}
local g={id=33,chain=true,kind="other",fits=true,estimatedXP=200,variantKey="variant"}
r=A.SummarizeLevelGuideArea({lockedChains={f,g}},{},"forYou")
assert(r.chain==0 and r.locked==1 and r.laterEstimated)
print("PASS zone-only For You; 59 exact level thresholds; measured/estimated XP, chain progression, dedup and live offers")
