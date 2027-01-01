local root,candidate=...
local AT={}
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","LevelGuideData","NQTDB"})do assert(loadfile(root.."/NQT_Database/"..f..".lua"))("NQT",AT) end
assert(loadfile(candidate.."/NQT/LevelGuideKillXP.lua"))("NQT",AT)
local p=7
UnitLevel=function()return p end
IsInGroup=function()return false end
IsInRaid=function()return false end
local levels=assert(AT.NewTop10CombatXPContext(p))
C_Item={GetItemCount=function()return 0 end}
local function node(id,held)
 local d=AT.ForeverLevelGuideQuests[id]
 return {id=id,data=d,record={id=id,name=d[9],level=d[2],held=held},place={map=1429},witness={status="In log",confirmed=true}}
end
local function check(nodes,map,ctx,kills,known,unknown,xp)
 local r=AT.EstimateTop10ZoneCombatXP(nodes,map,ctx)
 assert(r.kills==kills and r.known==known and r.unknown==unknown and (xp==nil or r.xp==xp),string.format("actual %d/%d/%d/%d",r.kills,r.known,r.unknown,r.xp))
end
local n=node(52,false)
check({n},1429,levels,13,2,0,1160)
check({n},1433,levels,0,0,2,0)
n.dungeon=true;check({n},1429,levels,0,0,0,0);n.dungeon=false
n.record.name="unmatched quest identity";check({n},1429,levels,0,0,1,0)
n=node(52,true)
local pRows={{type="monster",npcID=822,numRequired=8,numFulfilled=0,finished=false,text="Prowler: 0/8"},{type="monster",npcID=822,numRequired=5,numFulfilled=3,finished=false,text="Young Forest Bear: 3/5"}}
C_QuestLog={GetQuestObjectives=function()return pRows end}
local x=AT.EstimateTop10CreatureXP(levels,822)
check({n},1429,levels,2,1,1,math.floor(2*x+.5))
n.witness.status="Turn in";n.witness.journeyLiveIncomplete=true
check({n},1429,levels,2,1,1,math.floor(2*x+.5))
n.witness.journeyLiveIncomplete=false
check({n},1429,levels,0,0,0,0)
assert(AT.EstimateTop10CreatureXP(levels,43)==160,"actual level-seven elite Mine Spider nominal XP")
assert(AT.EstimateTop10CreatureXP(levels,10919)==0 or AT.EstimateTop10CreatureXP(levels,10919)==nil)
print("PASS wrong chart, dungeon, contradictory quest identity and explicit objective identity, ready vs incomplete, actual elite")
