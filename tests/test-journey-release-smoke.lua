local AT={char={}}
local root=os.getenv("TEST_GUIDE_ROOT") or "NQT"
UnitLevel=function()return 4 end
UnitRace=function()return "Undead","Scourge",5 end
UnitClass=function()return "Warrior","WARRIOR",1 end
UnitFactionGroup=function()return "Horde" end
C_Map={GetBestMapForUnit=function()return 1420 end,GetMapInfo=function(i)if i==1420 then return {name="Tirisfal Glades",mapType=3}end end}
C_QuestLog={
 IsQuestFlaggedCompleted=function()return false end,
 IsQuestTrivial=function()return false end,
 IsOnQuest=function(id)return id==380 end,
 GetNumQuestLogEntries=function()return 1 end,
 GetInfo=function()return {questID=380,title="Night Web's Hollow"} end,
 GetQuestRewardXP=function(id)if id==380 then return 320 elseif id==381 then return 350 end end,
 GetQuestsOnMap=function(m)return m==1420 and {{questID=381,isQuestStart=true,x=.3213,y=.6606}} or {} end,
}
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
for _,s in ipairs({"NQTDB","LevelGuideData","LevelGuideGivers","LevelGuide"})do assert(loadfile(root.."/"..s..".lua"))("NQT",AT)end
assert(loadfile(os.getenv("TEST_GUIDE_SEQUENCE") or "NQT/GuidedSequence.lua"))("NQT",AT)
assert(loadfile(os.getenv("TEST_GUIDE_RECOMMEND") or "NQT/JourneyRecommendations.lua"))("NQT",AT)
local s=AT.BuildLevelGuide()
local p={faction="Horde",zoneID=1420,freeSlots=4}
local r=AT.BuildJourneyRecommendations(s,p)
assert(r.next and r.next.id==380 and r.next.action=="objective")
assert(r.sequence and r.sequence.id=="horde-tirisfal-deathknell-scarlet")
local preview,live
for _,s in ipairs(r.sequence.steps) do
 if s.id==381 then live=s end
 if s.id==382 then preview=s end
end
assert(live and live.action=="pick_up" and not live.previewOnly)
assert(preview and preview.previewOnly and not preview.action)
assert(r.zonePlans[1].verifiedXP>=670)
p.freeSlots=0;r=AT.BuildJourneyRecommendations(s,p)
for _,step in ipairs(r.sequence.steps)do if step.id==381 then assert(step.previewOnly and not step.action) end end
for _,a in ipairs(r.actions)do assert(a.id~=382 and a.id~=381) end
p.faction="Alliance";r=AT.BuildJourneyRecommendations(s,p);assert(r.sequence==nil)
print("Actual BuildLevelGuide and GuidedSequence integration passes: Tirisfal held, native offered, historical preview only, capacity and faction gates")
