local AT={char={}}
local supplied=os.getenv("TEST_GUIDE_ROOT") or (arg and arg[1]) or "NQT"
local candidate=os.getenv("TEST_GUIDE_AUTH_OFFER")
local q=95770 -- actual direct edge 95770 requires 95748
local doneGoal=false
local visiting=true
local flags, offer, conflicting, faction, race, level, held = nil,true,false,"Horde",2,40,false
UnitLevel=function()return level end
UnitRace=function()return "Orc","Orc",race end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return faction end
C_Map={GetBestMapForUnit=function()return 1434 end,GetMapInfo=function(i)if i==1434 then return {name="Stranglethorn Vale",mapType=3} end end}
C_QuestLog={
 IsQuestFlaggedCompleted=function(id)if id==95748 then return flags end;return id==q and doneGoal end,
 IsQuestTrivial=function()return false end,
 IsOnQuest=function(id)return id==q and held end,
 GetNumQuestLogEntries=function()return held and 1 or 0 end,
 GetInfo=function()return {questID=q,title="Locating the Lost City"} end,
 GetQuestsOnMap=function(m)
    if m~=1434 or not offer then return {} end
    local list={{questID=q,isQuestStart=true,x=.3225,y=.2781}}
    if conflicting then list[#list+1]={questID=q,isQuestStart=true,isHidden=true} end
    return list
 end,
}
QuestFrameGreetingPanel={IsVisible=function()return visiting and offer end}
function UnitName(u)if u=="questnpc" then return "Kin'weelay" end end
function GetNumAvailableQuests()return 1 end
function GetAvailableQuestInfo()return false,0,false,false,q end
function GetAvailableTitle()return "Locating the Lost City" end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
for _,s in ipairs({"NQTDB","LevelGuideData","LevelGuideGivers","LevelGuide"})do assert(loadfile(s=="LevelGuide" and candidate or supplied.."/"..s..".lua"))("NQT",AT)end
local function pick()
 local b=AT.BuildLevelGuide()
 local lock, result
 for _,p in pairs(b.places) do
  for _,r in ipairs(p.quests or {}) do if r.id==q then result=r end end
  for _,r in ipairs(p.lockedChains or {}) do if r.id==q then lock=r end end
 end
 return result,lock
end
local row,lock=pick()
assert(row and row.status=="Pick up" and not lock,"authoritative native offer lost to stale prerequisite")
visiting=false;row,lock=pick();assert(not row and lock and lock.status=="Locked follow-up","map preview alone does not override chain")
visiting=true;offer=false;row,lock=pick();assert(not row and lock and lock.status=="Locked follow-up")
offer=true;conflicting=true; row,lock=pick();assert(not row and not lock)
conflicting=false;faction="Alliance";race=1;row,lock=pick();assert(not row)
faction="Horde";race=2;level=20;row,lock=pick();assert(not row)
level=40;doneGoal=true;row=pick();assert(not row)
doneGoal=false;held=true;row=pick();assert(row and row.status=="In log")
print("PASS native strict-chain offer, recorded-only lock, native floor conflict, faction/level and held precedence")

-- Prior server completion is the only evidence the character has already
-- done the real predecessor (not a turn-in performed while NQT was running).
local prior=95748
assert(AT.ForeverLevelGuideQuests[prior][9]=="The Gurubashi Legends of Old")
assert(AT.NQTDB.RecordedStartPrerequisites[q][1]==prior)
local guid="Player-123-5420"
function UnitGUID(unit)if unit=="player" then return guid end end
local nativeHistory={prior}
for id=1200,1499 do nativeHistory[#nativeHistory+1]=id end
local repeatable=false
local repeatReads=0
C_QuestLog.GetAllCompletedQuestIDs=function()return nativeHistory end
C_QuestLog.IsRepeatableQuest=function(id)
 repeatReads=repeatReads+1
 if id==prior then return repeatable end
end
C_QuestLog.GetQuestsOnMap=function(m)
 if m==1434 and offer then
  return {{questID=prior,isQuestStart=true,startMapID=1434,x=.3225,y=.2781},
          {questID=q,isQuestStart=true,startMapID=1434,x=.3225,y=.2781}}
 end
 return {}
end
C_QuestLog.GetQuestRewardXP=function(id)return id==prior and 2400 or id==q and 2800 end
local function branch()
 local snapshot=AT.BuildLevelGuide()
 for _,p in ipairs(snapshot.places)do if p.map==1434 then
  local rows={}
  for _,r in ipairs(p.quests)do rows[r.id]=r end
  local leaderboard=AT.FilterLevelGuide(snapshot,"forYou")
  return rows,AT.SummarizeLevelGuideArea(p,p.quests,"zones"),leaderboard
 end end
 error("Stranglethorn catalog is absent")
end
held,visiting,offer,flags,level=false,false,true,false,40
local entries,counts,ranked=branch()
assert(not entries[prior] and entries[q].status=="Pick up" and counts.availableXP==2800 and ranked[1].map==1434)
local warmRepeatReads=repeatReads
-- Simulate a later level event with an unloaded completion bulk response
-- and stale per-ID false while the map still exposes both old start POIs.
nativeHistory=nil;level=41
repeatReads=0;entries,counts=branch()
assert(not entries[prior] and entries[q] and entries[q].status=="Pick up" and counts.availableXP==2800,
 "at level-up, a cold history feed must not resurrect the completed predecessor or relock its live successor")
assert(warmRepeatReads==1 and repeatReads==1,
 "warm and cold scans are both bound to one relevant prior; no catalog-wide metadata requests")
nativeHistory={}
entries,counts=branch()
assert(not entries[prior] and entries[q] and counts.availableXP==2800)
nativeHistory={1200} -- partial non-empty native snapshot omits the exact predecessor
entries,counts=branch()
assert(not entries[prior] and entries[q] and counts.availableXP==2800)
offer=false;entries,counts,ranked=branch()
assert((not entries[prior] or entries[prior].status~="Pick up") and (not entries[q] or entries[q].status~="Pick up")
 and counts.availableXP==0 and #ranked==0,
 "retained prerequisite completion must not synthesize a pickup or XP without a fresh native offer")
offer=true
-- API safety controls, not claims that this fixture quest is actually
-- repeatable: a true, unknown or unreadable repeatability result may
-- represent a valid future reset; old history alone cannot exclude it.
for _,state in ipairs({true,"unavailable"})do
 repeatable=state==true and true or nil
 entries,counts=branch()
 assert(entries[prior] and entries[prior].status=="Pick up" and not entries[q] and counts.availableXP==2400)
end
local opaque={}
function issecretvalue(v)return rawequal(v,opaque) end
repeatable=opaque
entries,counts=branch()
assert(entries[prior] and entries[prior].status=="Pick up" and not entries[q],"unreadable repeatability is not proof")
repeatable=false
local oldDialog=GetAvailableQuestInfo
GetAvailableQuestInfo=function()return false,0,false,false,prior end
visiting=true;entries=branch()
assert(entries[prior] and entries[prior].status=="Pick up" and not entries[q],
 "a fresh exact NPC conversation outranks an old remembered flag, unlike a stale map preview alone")
GetAvailableQuestInfo=oldDialog;visiting=false
entries=branch()
assert(entries[prior] and entries[prior].status=="Pick up" and not entries[q],
 "direct conflicting current evidence invalidates the old session witness after the dialogue closes")
local priorNative=C_QuestLog.IsOnQuest
local priorInfo=C_QuestLog.GetInfo
local priorCount=C_QuestLog.GetNumQuestLogEntries
C_QuestLog.IsOnQuest=function(id)return id==prior end
C_QuestLog.GetInfo=function()return {questID=prior,title="The Gurubashi Legends of Old",isComplete=false}end
C_QuestLog.GetNumQuestLogEntries=function()return 1 end
entries=branch()
assert(entries[prior] and entries[prior].status=="In log" and not entries[q],
 "the currently held log entry wins over a remembered positive on a cold scan")
C_QuestLog.IsOnQuest,C_QuestLog.GetInfo,C_QuestLog.GetNumQuestLogEntries=priorNative,priorInfo,priorCount
guid=opaque;entries=branch()
assert(entries[prior] and entries[prior].status=="Pick up" and not entries[q],"unreadable player identity does not borrow history")
guid="Player-456-5421" -- different actual character and realm; no borrowed history
entries,counts=branch()
assert(entries[prior] and entries[prior].status=="Pick up" and not entries[q] and counts.availableXP==2400)
-- A cold session with no witnessed completion must not unlock an offered
-- prerequisite chain based on a title, declared faction or quest catalog.
nativeHistory={prior};repeatable=nil;entries=branch()
assert(not entries[prior] and entries[q] and entries[q].status=="Pick up","positive current server history still wins")
nativeHistory={};repeatable=false;entries=branch()
assert(entries[prior] and entries[prior].status=="Pick up" and not entries[q],
 "an earlier opaque/missing repeatability answer cannot manufacture a durable witness")
assert(next(AT.char)==nil,"the guide witness is session-only, not saved character data")
print("PASS real Stranglethorn 95748→95770, same-character nonrepeatable history, live-only XP, cold/partial feeds, held/dialog precedence, repeatability and alt guards")
