local root,candidate=...
local AT={NQTDB={}}
local function load(file,folder)
    local f=folder=="candidate" and candidate.."/NQT/"..file or root.."/NQT_Database/"..file
    assert(loadfile(f..".lua"))("NQT",AT)
end
for _,f in ipairs({"ForeverQuestFacts","QuestMobData","LevelGuideData"}) do load(f) end
load("LevelGuideKillXP","candidate")
local p,party=7,false
function UnitLevel(unit)return p end
function IsInGroup()return party end
function IsInRaid()return false end
function GetNumGroupMembers()return 2 end
local pro={}
C_QuestLog={GetQuestObjectives=function(q)return pro[q]end}
local bags={}
C_Item={GetItemCount=function(item)return bags[item] or 0 end}
local function n(q,held,zone)
    local d=assert(AT.ForeverLevelGuideQuests[q])
    return {id=q,data=d,record={id=q,name=d[9],level=d[2],held=held},place={map=zone or 1429},
        witness={confirmed=held,status=held and "In log" or "Pick up"}}
end
local ctx=assert(AT.NewTop10CombatXPContext(p))
assert(math.abs(AT.EstimateTop10CreatureXP(ctx,475)-51)<.01)
local r=AT.EstimateTop10ZoneCombatXP({n(47),n(60)},1429,ctx)
assert(r.xp==1377 and r.kills==27 and r.known==2 and r.unknown==0,"collection overlap or real rates mismatch "..r.xp.."/"..r.kills.."/"..r.unknown)
assert(r.models[475].kills==27 and next(r.models,475)==nil)
pro[47]={{type="item",itemID=773,numRequired=10,numFulfilled=5,finished=false,text="Gold Dust: 5/10"}}
pro[60]={{type="item",itemID=772,numRequired=8,numFulfilled=0,finished=false,text="Large Candle: 0/8"}}
r=AT.EstimateTop10ZoneCombatXP({n(47,true),n(60,true)},1429,ctx)
assert(r.kills==16 and r.xp==816 and r.known==2)
-- Exact native contradiction and unknown read never inflate work.
pro[47][1].itemID=772
r=AT.EstimateTop10ZoneCombatXP({n(47,true)},1429,ctx)
assert(r.unknown==1 and r.known==0 and r.xp==0)
r=AT.EstimateTop10ZoneCombatXP({n(47)},1440,ctx)
assert(r.unknown==1 and r.xp==0)
p=2;ctx=AT.NewTop10CombatXPContext(p)
r=AT.EstimateTop10ZoneCombatXP({n(7),n(7)},1429,ctx)
assert(r.kills==10 and r.xp==475,"fixed kill average or duplicate handling")
pro[7]={{type="monster",numRequired=10,numFulfilled=6,finished=false,text="Kobold Vermin slain: 6/10"}}
r=AT.EstimateTop10ZoneCombatXP({n(7,true)},1429,ctx)
assert(r.kills==4 and r.xp==190)
p=10;ctx=AT.NewTop10CombatXPContext(p)
r=AT.EstimateTop10ZoneCombatXP({n(7)},1429,ctx)
assert(r.known==1 and r.xp==0 and r.unknown==0,"gray level must be known zero")
p=7;party=true;ctx=AT.NewTop10CombatXPContext(p)
assert(math.abs(AT.EstimateTop10CreatureXP(ctx,475)-25.5)<.01)
r=AT.EstimateTop10ZoneCombatXP({n(47),n(60)},1429,ctx)
assert(r.unknown==2 and r.xp==0,"solo drop rate used for party")
print("PASS actual Forever creature and objective rows; 2 collection quests sharing same mob 27 kills/1377 XP, held progress, wrong zone, gray XP, duplicate kill, party rate guard")
