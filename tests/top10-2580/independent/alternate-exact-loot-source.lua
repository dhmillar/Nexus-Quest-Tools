local root,candidate=...
local AT={}
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","LevelGuideData","NQTDB"})do
 assert(loadfile(root.."/NQT_Database/"..f..".lua"))("NQT",AT)
end
assert(loadfile(candidate.."/NQT/LevelGuideKillXP.lua"))("NQT",AT)
UnitLevel=function()return 2 end
IsInGroup=function()return false end
IsInRaid=function()return false end
C_Item={GetItemCount=function()return 0 end}
local q,item=91743,247839
local data=AT.ForeverLevelGuideQuests[q]
local node={id=q,data=data,record={id=q,name=data[9],level=data[2],held=false},place={map=1429},witness={confirmed=true,status="Pick up"}}
local ctx=AT.NewTop10CombatXPContext(2)
local report=AT.EstimateTop10ZoneCombatXP({node},1429,ctx)
local rate=AT.ForeverQuestDropSamples[q][item][1][2]/10000
print("Rascally Rodents",rate,report.kills,report.known,report.unknown,report.xp)
assert(report.kills==math.ceil(8/rate) and report.unknown==0,"exact packaged NPC/rate/quest-item/objective map not consumed when VerifiedNativeWorldLoot lacks row")
local function check(list,map,kills,known,unknown)
 local r=AT.EstimateTop10ZoneCombatXP(list,map,ctx)
 assert(r.kills==kills and r.known==known and r.unknown==unknown,
  string.format("actual %d/%d/%d",r.kills,r.known,r.unknown))
end
check({node},1433,0,0,1)
local kd=AT.ForeverLevelGuideQuests[7]
local kill={id=7,data=kd,record={id=7,name=kd[9],level=kd[2],held=false},place={map=1429}}
check({kill,node},1429,24,2,0)
local sources=AT.ObservedQuestCorpseSources[q]
local orig=sources[item]
sources[item]={257}
check({node},1429,26,1,0)
sources[item]={80}
check({node},1429,0,0,1)
sources[item]=orig
local spots=AT.NQTDB.ObjectiveSpots[q]
local original=spots[1][4][2][1]
spots[1][4][2][1]=1433
check({node},1429,0,0,1)
spots[1][4][2][1]=original
spots[2]=spots[1]
check({node},1429,0,0,1)
spots[2]=nil
local h=AT.ForeverHistoryLootEvidence[q][item]
local old=h.count;h.count=9
check({node},1429,0,0,1)
h.count=old
check({node},1429,24,1,0)
print("PASS alternate exact source plus wrong chart, actor removal, conflicting points, duplicate matching objective and incorrect count; true kill+collection overlap")
