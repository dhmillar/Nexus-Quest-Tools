-- Run the real builder/area summary with eligibility uncorrelated to quest level.
local A={char={},NQTDB={GuideChainPredecessors={[109]={108}}}}
local level=49
local greenRange=9
local done={[106]=true}
local getRewardCalls={}
function UnitLevel()return level end
function GetQuestGreenRange()return greenRange end
function UnitFactionGroup()return "Alliance" end
function UnitRace()return "Human","Human",1 end
function UnitClass()return "Hunter","HUNTER",3 end
C_Map={GetBestMapForUnit=function()return 1446 end}
C_QuestLog={
 GetQuestsOnMap=function(map)
    if map==1446 then
        local out={}
        for q=101,111 do
            if q~=109 or done[108] then out[#out+1]={questID=q,isQuestStart=true} end
        end
        return out
    end
 end,
 IsQuestFlaggedCompleted=function(q)return done[q]==true end,
 IsQuestTrivial=function(q)if q==104 then return true end end,
 GetQuestRewardXP=function(q)
     getRewardCalls[q]=(getRewardCalls[q] or 0)+1
     return q==102 and 4200 or q==101 and 1700 or 2000
 end,
}
local function quest(minimum,advertisedLevel,mask,multiplier)
 return {minimum,advertisedLevel,440,0,mask or "ffffffffffffffff",5,multiplier or 1,0,"Test quest",{{1,100,1}}}
end
A.ForeverLevelGuideQuests={
 [101]=quest(35,40), -- Nine levels lower, still green.
 [102]=quest(44,56), -- Seven above, already eligible even solo.
 [103]=quest(35,39), -- First gray quest outside the client range.
 [104]=quest(40,48), -- Explicitly marked trivial by the client.
 [105]=quest(50,54), -- Too early even though comparable quest level.
 [106]=quest(40,48), -- Already completed.
 [107]=quest(40,55,"0000000000000002"), -- Not a valid faction even with a native pin.
 [108]=quest(42,54), -- Unfinished first step.
 [109]=quest(45,57), -- Follow-up, not currently counted toward XP.
 [110]=quest(35,46,nil,0), -- Known non-XP reminder.
 [111]=quest(50,55), -- Native pin isn't permission to ignore a known minimum level.
}
A.LevelGuideQuestGivers={}
for q,d in pairs(A.ForeverLevelGuideQuests) do d[9]="Quest "..q; A.LevelGuideQuestGivers[q]={{1446,.5,.5,0,q+200,"Giver"}} end
assert(loadfile("NQT/LevelGuide.lua"))("NQT",A)
local function state(size)
 local result=A.BuildLevelGuide(nil,size)
 local p=assert(A.FilterLevelGuide(result,"forYou")[1])
 assert(p.name=="Tanaris")
 local rows,ids={},{}
 for _,q in ipairs(p.quests) do
    if q.fits then rows[#rows+1]=q;ids[q.id]=true end
 end
 return ids,A.SummarizeLevelGuideArea(p,rows,"forYou")
end
for size=1,3 do
 local ids,t=state(size)
 assert(ids[101] and ids[102] and ids[108] and not ids[103] and not ids[104] and not ids[105]
     and not ids[106] and not ids[107] and not ids[109] and not ids[110] and not ids[111])
 assert(t.starts==3 and t.chain==0 and t.locked==1 and t.availableXP==7900 and t.laterXP==2000)
end
assert(not getRewardCalls[103] and not getRewardCalls[104] and not getRewardCalls[110],"no reward lookup for known gray or no-XP quests")
local ids,t
done[108]=true;level=50
ids,t=state(1)
assert(not ids[101] and ids[102] and ids[105] and ids[109] and ids[111] and not ids[108] and t.locked==0)
greenRange=11
ids=state(1)
assert(ids[101] and ids[103],"uses widening live gray threshold")
print("PASS actual level eligibility and counted XP, wide green range, higher-level offers, group invariance, level-up, chain unlock, and rejection gates")
local priorPins=C_QuestLog.GetQuestsOnMap
C_QuestLog.GetQuestsOnMap=function(map)
 local pins=priorPins(map) or {}
 if map==1446 then pins[#pins+1]={questID=112,isQuestStart=true};pins[#pins+1]={questID=113,isQuestStart=true} end
 return pins
end
C_QuestLog.GetQuestDifficultyLevel=function(q)
 if q==113 then return 52 end
end
C_QuestLog.IsQuestTrivial=function(q)if q==112 or q==113 then return false elseif q==104 then return true end end
A.ForeverLevelGuideQuests[112]=quest(20,29)
A.ForeverLevelGuideQuests[112][9]="Actual native offer, stale catalog gray"
A.ForeverLevelGuideQuests[113]=quest(20,25)
A.ForeverLevelGuideQuests[113][9]="Native level overrides catalog"
A.ForeverLevelGuideQuests[114]=quest(20,29)
A.ForeverLevelGuideQuests[114][9]="Cold catalog gray"
A.LevelGuideQuestGivers[114]={{1446,.5,.5,0,314,"Giver"}}
ids,t=state(1)
assert(ids[112] and ids[113] and not ids[114],"live not-trivial and native level outrank stale catalog but not on unloaded rows")
print("PASS a live not-trivial offer survives stale bundled levels, with the offline gray guard retained")
