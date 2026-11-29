-- Forever can return completed IDs as a legacy keyed table even when
-- the modern bulk list and per-ID flags have not caught up.
local A={char={},NQTDB={}}
local legacy,modern,flags,legacyFlags={},{},{},{}
local mutate=false
function UnitLevel()return 40 end
function UnitFactionGroup()return "Alliance" end
function UnitRace()return "Human","Human",1 end
function UnitClass()return "Hunter","HUNTER",3 end
function GetQuestGreenRange()return 8 end
function GetQuestsCompleted(out)
    if not mutate then return legacy end
    for k,v in pairs(legacy) do out[k]=v end
end
function IsQuestFlaggedCompleted(q)return legacyFlags[q]==true end
C_Map={GetBestMapForUnit=function()return 1434 end}
C_QuestLog={
    GetAllCompletedQuestIDs=function()return modern end,
    IsQuestFlaggedCompleted=function(q)return flags[q]==true end,
    IsQuestTrivial=function()return false end,
    GetQuestRewardXP=function()return 900 end,
    GetQuestsOnMap=function(m)
        if m==1434 then return {{questID=189,isQuestStart=true,startMapID=1434}} end
    end,
}
local ids={189,190,191,192,193,194,195,196}
local function record(level,title)
    return {30,level,33,0,"ffffffffffffffff",5,1,0,title,{}}
end
A.ForeverLevelGuideQuests={}
A.LevelGuideQuestGivers={}
for _,q in ipairs(ids) do
    A.ForeverLevelGuideQuests[q]=record(q==196 and 30 or 38,"Stranglethorn quest "..q)
    A.LevelGuideQuestGivers[q]={{1434,.4,.5,1,1000+q,"Stranglethorn Giver"}}
end
assert(loadfile("NQT/LevelGuide.lua"))("NQT",A)
local function result()
    local r=A.BuildLevelGuide()
    for _,p in ipairs(r.places) do
        if p.map==1434 then
            local matches={}
            for _,q in ipairs(p.quests) do matches[q.id]=q end
            return p,matches,A.FilterLevelGuide(r,"forYou")
        end
    end
    error("Missing Stranglethorn")
end
legacy={[189]=true,[190]=1,["191"]=true,[192]=192,[195]=false}
modern={[1]=193,[4]=194}
local p,rows=result()
for q=189,194 do assert(not rows[q],"turned-in quest counted: "..q) end
assert(rows[195] and rows[195].fits and p.leads==1 and p.total==0,"genuine recorded start should remain, gray should not rank")
assert(rows[196] and rows[196].lowXP,"recorded gray quest must not trust an uncached native false")
local done,total=A.GetZoneQuestProgress(1434)
assert(done==6 and total==8,"zone progress and Level Guide must use the same history")
mutate=true;legacy[195]=true
p,rows,ranked=result()
assert(p.total==0 and #ranked==0,"fully cleared Stranglethorn must not appear as a recommendation")
legacy[195]=nil;legacyFlags[195]=true
p,rows=result()
assert(not rows[195],"legacy per-quest completion must beat stale native false")
legacyFlags[195]=nil;flags[195]=true
done=A.GetZoneQuestProgress(1434)
assert(done==7,"point lookup still detects completion after a bulk cache exists")
flags[195]=nil
A.InvalidateZoneQuestProgress(195)
assert(A.char.levelGuideTurnIns[195],"turn-ins must persist even without opening the guide")
p,rows=result()
assert(not rows[195] and p.total==0)
print("PASS Stranglethorn refresh: historical keyed and sparse completions, stale live start, gray ranks, legacy flag, zone progress and saved turn-ins")

