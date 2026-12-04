-- Retail data must not change Forever's exact quest/item sharing model.
local native={}
C_QuestLog={GetQuestObjectives=function(q) return native[q] end}
local AT={}
assert(loadfile("NQT/LevelGuide.lua"))("NQT", AT)
assert(loadfile("NQT/LevelGuideData.lua"))("NQT", AT)

local function near(a,b) assert(math.abs(a-b)<1e-8,tostring(a).." ~= "..tostring(b)) end
local cases={{90702,273642},{91698,272936},{92317,272973},{93422,273772},{93444,274162},{98203,279913}}
local speeds={1,1.55,1.9}
local personal={1,1.65,2.2}
local function score(q,data,n,held)
    return AT.ScoreLevelGuideQuest(q,data,data[2],n,{status=held and "In log" or "In range",held=held,queryReward=false})
end
for _,pair in ipairs(cases) do
    local q,item=unpack(pair)
    local data=assert(AT.ForeverLevelGuideQuests[q])
    local rows,kills,matched={},0,false
    for _,r in ipairs(data[10]) do
        if r[1]==1 then kills=kills+r[3] elseif r[1]==2 and r[2]==item then matched=true end
        rows[#rows+1]={type=r[1]==1 and "monster" or "item",objectID=r[2],numRequired=r[3],
            numFulfilled=r[1]==2 and r[3] or 0,finished=r[1]==2}
    end
    assert(matched)
    local unrelated={unpack(data)}; unrelated[10]={{2,item+1,1}}
    local solo=score(q,data,1)
    for n,speed in ipairs(speeds) do
        local s=score(q,data,n)
        assert(s.items==1 and s.kills==kills and s.unknown and s.lowRate==nil and s.potential==solo.potential)
        near(s.work,5+(kills+2.5)/speed)
        near(score(q,unrelated,n).work,5+2.5*personal[n]/speed)
        if n>1 then
            -- Synthetic sampler input. Neither this fixture rate nor a guessed
            -- rate is made part of the bundled quest data.
            AT.ForeverGroupedQuestDropSamples={[q]={[item]={{0,1,4}}}}
            s=score(q,data,n)
            near(s.lowRate,.25);assert(not s.unknown)
            near(s.work,5+(kills+4)/speed)
            AT.ForeverGroupedQuestDropSamples=nil
        end
        native[q]=rows
        s=score(q,data,n,true)
        assert(s.items==0 and s.kills==kills)
        near(s.work,5+kills/speed)
        native[q]=nil
    end
end
-- The Heart starts Power Wash; Power Wash actually collects a different item.
local control=assert(AT.ForeverLevelGuideQuests[96301])
assert(control[10][1][2]==274163)
for n,speed in ipairs(speeds) do near(score(96301,control,n).work,5+2.5*personal[n]/speed) end
print("PASS exact shared-loot effort, solo/duo/trio rates and held progress; Power Wash control")

