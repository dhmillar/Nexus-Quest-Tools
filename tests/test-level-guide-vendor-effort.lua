-- Real bundled two-item merchant and mixed-source quests; GUI/game APIs simulated.
local AT={char={}}
local level,side,map,held,live,ready=40,"Horde",1442,80001,{},false
local nativeOffers={}
local actions=0
local names={[1442]="Stonetalon Mountains",[1458]="Undercity",[1438]="Teldrassil"}
function GetLocale()return "enUS" end
function UnitLevel()return level end
function UnitFactionGroup()return side end
function UnitRace()return "Orc","Orc",side=="Horde" and 2 or 4 end
function UnitClass()return "Hunter","HUNTER",3 end
function GetQuestGreenRange()return 9 end
function AcceptQuest()actions=actions+1 end
function BuyMerchantItem()actions=actions+1 end
C_Map={GetBestMapForUnit=function()return map end,GetMapInfo=function(i)if names[i] then return {name=names[i],mapType=3} end end,
 SetUserWaypoint=function()actions=actions+1 end,ClearUserWaypoint=function()actions=actions+1 end}
C_QuestLog={
 GetQuestObjectives=function(q)if q==held then return live end end,IsOnQuest=function(q)return q==held end,
 IsQuestFlaggedCompleted=function(q)return q==97290 end,
 GetNumQuestLogEntries=function()return held and 1 or 0 end,
 GetInfo=function()if held then local d=AT.ForeverLevelGuideQuests[held];return {questID=held,level=d[2],title=d[9],isComplete=ready and 1 or nil} end end,
 GetQuestsOnMap=function(m)return nativeOffers[m] or {} end,
 GetQuestRewardXP=function(q)if q==80001 or q==97291 then return 800 end end, -- contract fixture, not a live reward observation
}
local function load(f)assert(loadfile("NQT/"..f..".lua"))("NQT",AT)end
for _,f in ipairs({"ForeverQuestFacts","EverlootDrops","DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","NQTDB","QuestMobs","QuestHUD","JourneyRecommendations","LevelGuide"})do load(f)end
local D=AT.ForeverLevelGuideQuests
local db=AT.NQTDB
local function findStock(item,npc,m,f)
 for _,r in ipairs(db.ObjectiveVendors[item] or {}) do
  if r[1]==npc and r[3]==f and r[4]==m then return r end
 end
end
local wood,flint=findStock(4470,4082,1442,2),findStock(4471,4082,1442,2)
assert(wood and flint and wood[5]==flint[5] and wood[6]==flint[6] and wood[2]=="Grawnal")
assert(D[80001][9]=="Rekindle" and D[80001][10][1][2]==4470 and D[80001][10][2][2]==4471)
assert(findStock(281246,4554,1458,2) and findStock(8923,4585,1458,2))
local function row(q)
 return {type="item",itemID=q,numRequired=1,numFulfilled=0,finished=false}
end
local function score(q,size,m,s)
 return AT.ScoreLevelGuideQuest(q,D[q],level,size,{held=q==held,status="In log",shopMap=m,shopSide=s})
end
local function built(q,size,placeID)
 local r=AT.BuildLevelGuide(nil,size)
 for _,p in ipairs(r.places) do
  if p.id==placeID then for _,s in ipairs(p.quests) do if s.id==q then return s,p end end end
 end
end
local function eq(a,b)return type(a)=="number" and math.abs(a-b)<1e-7 end
-- Work is heuristic. Exact purchases neither invent a drop rate nor change
-- Collect filtering, available evidence, or completion state.
live={row(4470),row(4471)}
local unknown=score(80001,1,1442,1)
assert(eq(unknown.work,10) and not unknown.lowRate and unknown.unknown)
local h=assert(built(80001,1,"zone:1442"))
assert(h.status=="In log" and h.confirmed and h.held and h.exactXP==800)
assert(h.kind=="collect" and h.items==2 and h.vendorItems==2 and h.vendorVisits==1 and eq(h.work,7) and not h.lowRate and not h.unknown,
 "Rekindle with two independently verified items from Grawnal must be one merchant visit, not five guessed kills")
for size=1,3 do
 local h=assert(built(80001,size,"zone:1442"))
 assert(eq(h.work,7),"party loot-sharing/damage multipliers must not inflate a shop visit")
end
assert(eq(score(80001,1,1458,1).work,10),"outside the qualifying map and faction cannot discount")
assert(eq(score(80001,1,1442,nil).work,10),"cannot assume a faction when unreadable")
-- Inject a competing measured-rate row only as a safety control: matching
-- local stock must not overwrite any actual combat evidence in the scorer.
AT.ForeverQuestDropSamples=AT.ForeverQuestDropSamples or {}
local priorSample=AT.ForeverQuestDropSamples[80001]
AT.ForeverQuestDropSamples[80001]={[4470]={{12345,5000}}}
local measured=assert(built(80001,1,"zone:1442"))
assert(measured.vendorItems==1 and measured.vendorVisits==1 and eq(measured.lowRate,.5) and eq(measured.work,8.75))
AT.ForeverQuestDropSamples[80001]=priorSample
local function rank(h)
 return AT.BuildJourneyRecommendations({places={{id="zone:1442",map=1442,kind="zone",name=names[1442],quests={h}}}},
  {zoneID=1442,freeSlots=25}).zonePlans[1]
end
local ranked=rank(h)
unknown.id,unknown.held,unknown.exactXP,unknown.status=80001,true,800,"In log"
assert(ranked.verifiedXP==800 and ranked.score>rank(unknown).score and #ranked.actions==1)
-- Depleted loot shouldn't be rank evidence. Vendor work disappears when
-- owned/finished; next steps still use real native quest ready signals.
live[1].numFulfilled=1;live[1].finished=true
h=assert(built(80001,1,"zone:1442"));assert(h.vendorItems==1 and h.vendorVisits==1 and eq(h.work,6.75))
live[2].numFulfilled=1;live[2].finished=true
ready=true
h=assert(built(80001,1,"zone:1442"));assert(h.status=="Turn in" and h.vendorItems==0 and eq(h.work,2))
ready=false
-- Live objective matching may use quest-exact item IDs in links as well as
-- dedicated API fields. It cannot guess between same-quantity objectives.
live={{type="item",numRequired=1,numFulfilled=0,text="|Hitem:4471:0|h[Flint and Tinder]|h: 0/1"},
 {type="item",numRequired=1,numFulfilled=0,text="Unreadable or unrelated: 0/1"}}
h=assert(built(80001,1,"zone:1442"));assert(h.vendorItems==1 and h.vendorVisits==1 and eq(h.work,9.25) and h.unknown)
live={{type="item",itemID=4470,itemId=4471,numRequired=1,numFulfilled=0,text="Simple Wood: 0/1"}}
h=assert(built(80001,1,"zone:1442"));assert(h.vendorItems==0 and eq(h.work,7.5),"conflicting native identity cannot establish shop work")
-- Real Undercity chain: two distinct named vendors, neither substitutes for
-- Blisterweed, whose exact world object is the third objective.
level,map,held=21,1458,97291
live={row(281246),row(8923),row(281300)}
h=assert(built(97291,1,"zone:1458"))
assert(h.vendorItems==2 and h.vendorVisits==2 and h.items==3 and h.unknown and not h.lowRate and eq(h.work,11))
assert(not score(97291,1,1458,1).vendorItems or score(97291,1,1458,1).vendorItems==0)
-- Exact value with no prices/reputation/stock claims. A live offer continues
-- to come from the usual typed native source, not merchant data.
held=nil
nativeOffers[1458]={{questID=97291,isQuestStart=true,startMapID=1458,x=.4849,y=.6936}}
h=assert(built(97291,1,"zone:1458"));assert(h.status=="Pick up" and h.confirmed and not h.held and h.vendorItems==2)
nativeOffers={}
h=built(97291,1,"zone:1458")
assert(not h or h.status~="Pick up" and not h.confirmed and h.vendorItems==0)
-- True drop-rate work is not replaced with a vendor hint or made up.
level,held=10,83
live={{type="item",itemID=1019,numRequired=6,numFulfilled=5,finished=false}}
local loot=score(83,1,1429,1)
assert(loot.vendorItems==0 and eq(loot.lowRate,13/21) and eq(loot.work,5+21/13))
assert(actions==0)
print("PASS real vendor effort: #80001 two items one shop (10 to 7), #97291 two shops plus separate collection, party/no fabricated rate/availability, native identity and progress guards")
