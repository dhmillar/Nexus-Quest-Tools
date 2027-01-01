local root,candidate=...
local AT={}
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","LevelGuideData","NQTDB"})do
 assert(loadfile(root.."/NQT_Database/"..f..".lua"))("NQT",AT)
end
assert(loadfile(candidate.."/NQT/LevelGuideKillXP.lua"))("NQT",AT)
UnitLevel=function()return 36 end
IsInGroup=function()return true end
IsInRaid=function()return false end
GetNumGroupMembers=function()return 2 end
C_Item={GetItemCount=function()return 0 end}
local q,item,npc=97539,278225,2565
local data=AT.ForeverLevelGuideQuests[q]
assert(AT.NQTDB.ExactQuestCorpseRates[q][item][1][1][1]==npc)
local r=AT.NQTDB.ExactQuestCorpseRates[q][item][1][1]
local rate=r[2]*r[4]/(r[3]*r[5]);local kills=math.ceil(12/rate)
local node={id=q,data=data,record={id=q,name=data[9],level=data[2],held=false},place={map=1417},witness={confirmed=true,status="Pick up"}}
local ctx=AT.NewTop10CombatXPContext(36)
local report=AT.EstimateTop10ZoneCombatXP({node},1417,ctx)
print("exact group rate",rate,kills,report.kills,report.unknown,report.xp)
assert(report.kills==kills and report.unknown==0,"exact packaged group corpse rate discarded despite same q/item/npc/zone identity")
