-- Actual Riverglades catalog and recorded starts. No Questie or native POIs
-- until explicitly added; check the shipping Level Guide and exact prerequisites.
local AT={}
local map,a,b,c=2548,95603,95613,95615
local complete,offers,held={},{},{}
local atGiver=false
GossipFrame={IsShown=function()return atGiver end}
function UnitName(unit)if unit=="npc" and atGiver then return "Sister Rowland" end end
C_GossipInfo={GetAvailableQuests=function()
    return {{questID=b,title="Keeping the Light On",questLevel=38}}
end}
local secret={}
function issecretvalue(v)return rawequal(v,secret) end
function UnitLevel()return 38 end
local faction="Alliance"
function UnitFactionGroup()return faction end
function UnitRace()if faction=="Horde" then return "Orc","Orc",2 end;return "Human","Human",1 end
function GetLocale()return "enUS" end
C_Map={GetBestMapForUnit=function()return map end,
    GetMapInfo=function(m)if m==map then return {name="Riverglades",mapType=3,mapID=map} end end}
C_QuestLog={
    IsQuestFlaggedCompleted=function(q)
        if complete[q]~=nil then return complete[q] end
        return false
    end,
    IsOnQuest=function(q)return held[q]~=nil end,
    GetAllCompletedQuestIDs=function()return {} end,
    GetQuestsOnMap=function(m)return m==map and offers or {} end,
    GetTitleForQuestID=function(q)return ({[a]="Bats in the Belfry",[b]="Keeping the Light On",[c]="In Memoriam"})[q] end,
}
AT.GetLevelGuideQuestLog=function()return held end
for _,f in ipairs({"LevelGuideData","ForeverQuestFacts","ForeverTownPins","LevelGuideGivers","NQTDB","LevelGuideZoneRanges","LevelGuide"})do
    assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
local function inspect()
    local guide={}
    for _,p in ipairs(AT.BuildLevelGuide(38,1).places)do
        if p.map==map then
            for _,v in ipairs(p.quests)do guide[v.id]=v end
            for _,v in ipairs(p.lockedChains or {})do
                assert(v.locked and not v.confirmed and not v.journeyOffers,
                    "a pending prerequisite is never a current pickup")
            end
        end
    end
    return guide
end
local function assertOnly(q)
    local g=inspect()
    for _,id in ipairs({a,b,c}) do
        assert((g[id]~=nil)==(id==q),
            "unexpected recorded eligibility for "..id.." when expecting "..tostring(q).." guide "..tostring(g[id]).." complete "..tostring(complete[id]))
    end
end
assertOnly(a)
complete[a]=true; assertOnly(b)
complete[b]=true; assertOnly(c)
complete[c]=true; assertOnly(nil)
complete[a]=secret; complete[b]=false;complete[c]=false
local g=inspect()
assert(not g[b] and not g[c],"protected prerequisite is unknown, not complete")
AT.char={levelGuideTurnIns={[a]=true}}
g=inspect()
assert(g[b] and not g[c],"character's witnessed turn-in unlocks the next fallback")
AT.char=nil
offers={{questID=b,isQuestStart=true,x=.6,y=.8}}
g=inspect()
assert(not g[b] and not g[c],"map preview alone must not bypass an unreadable prerequisite")
atGiver=true
g=inspect()
assert(g[b] and g[b].status=="Pick up" and g[b].confirmed and not g[c],
    "a current in-person offer wins despite an unreadable prerequisite, without unlocking its follow-up")
atGiver=false;offers={}
assert(not inspect()[b],"closing the dialog removes the temporary authoritative exception")
held[b]={title="Keeping the Light On",level=38,destination=map}
g=inspect()
assert(g[b] and g[b].status=="In log" and not g[c],
    "the player's active quest wins in the guide, not as a completed prerequisite")
local apple,princess,stepped=95561,95913,95961
local rg=inspect()
assert(not rg[princess] and not rg[stepped])
complete[apple]=true;rg=inspect()
assert(rg[princess] and not rg[stepped])
complete[princess]=true;rg=inspect()
assert(rg[stepped] and not rg[princess])
local legends,lost,drowned=95748,95770,95775
faction="Horde"
local function eligible(q)return AT.RecordedQuestPrerequisitesMet(q,C_QuestLog.IsQuestFlaggedCompleted)end
assert(not eligible(lost) and not eligible(drowned))
complete[legends]=true;assert(eligible(lost) and not eligible(drowned))
complete[lost]=true;assert(eligible(lost) and eligible(drowned))
assert(not AT.GetStandaloneMapPins,"obsolete overlay must not be restored")
print("PASS Tessa Dawnbright's guide entries and Stranglethorn's Drowned City lead-in follow verified prerequisites")
print("PASS the Riverglades chain unlocks recorded starts one step at a time in the guide; native offers and held quests win")
