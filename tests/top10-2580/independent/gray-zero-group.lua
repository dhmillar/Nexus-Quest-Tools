local root,candidate=...
local AT={}
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","LevelGuideData","NQTDB"})do
 assert(loadfile(root.."/NQT_Database/"..f..".lua"))("NQT",AT)
end
assert(loadfile(candidate.."/NQT/LevelGuideKillXP.lua"))("NQT",AT)
UnitLevel=function(unit) return unit=="party1" and 20 or 10 end
IsInGroup=function()return true end
IsInRaid=function()return false end
GetNumGroupMembers=function()return 2 end
C_Item={GetItemCount=function()return 0 end}
local q=7
local data=AT.ForeverLevelGuideQuests[q]
local node={id=q,data=data,record={id=q,name=data[9],level=data[2],held=false},place={map=1429},witness={confirmed=true,status="Pick up"}}
local ctx=AT.NewTop10CombatXPContext(10)
assert(AT.QuestMobData.creatures[6][2]==1 and AT.QuestMobData.creatures[6][3]==2)
local report=AT.EstimateTop10ZoneCombatXP({node},1429,ctx)
print("own gray in party",report.kills,report.known,report.unknown,report.xp)
assert(report.kills==10 and report.known==1 and report.unknown==0 and report.xp==0,"own gray XP is definitive zero before party scaling, not unknown")
