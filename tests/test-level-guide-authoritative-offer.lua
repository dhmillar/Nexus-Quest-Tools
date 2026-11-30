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
