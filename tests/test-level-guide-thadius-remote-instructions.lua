local a={char={},db={enabled=true}}
local faction,ready,held,locale="Alliance",true,true,"enUS"
local map,poiReads=1425,0
local quest=2990
local maps={[1425]="The Hinterlands",[1419]="Blasted Lands"}
function UnitFactionGroup()return faction end
function GetLocale()return locale end
function IsIndoors()return false end
function IsInInstance()return false end
C_Map={GetBestMapForUnit=function()return map end,
 GetMapInfo=function(m)return maps[m] and {mapType=3,name=maps[m]} end,
 SetUserWaypoint=function()error("must not place a pin")end}
C_QuestLog={IsOnQuest=function(q)return q==quest and held end,
 ReadyForTurnIn=function(q)return q==quest and ready end,
 GetNumQuestLogEntries=function()return held and 1 or 0 end,
 GetInfo=function(i)return i==1 and held and {questID=quest,isComplete=ready and 1 or nil} end,
 GetQuestsOnMap=function()poiReads=poiReads+1;return {}end}
C_SuperTrack={SetSuperTrackedQuestID=function()error("must not track")end}
for _,f in ipairs({"NQTDB","ForeverVerifiedEndpoints","Quests","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",a)
end
local q={id=quest,status="Turn in",held=true,confirmed=true,journeyMap=1425}
local dest,actor,x,y=a.GetLevelGuideReadyHandoff(q,map)
assert(dest==1419 and actor=="Thadius Grimshade" and not x and not y,
 "verify exact shipped recipient and chart without treating historical XY as a walking route")
assert(a.GetLevelGuideActionText(q)=="Turn in to Thadius Grimshade in Blasted Lands.",
 "a verified remote hand-in must name the NPC and destination instead of saying turn in this quest")
map=1419
assert(a.GetLevelGuideActionText(q)=="Turn in to Thadius Grimshade.")
faction="Horde"
assert(a.GetLevelGuideActionText(q)=="Turn in this quest.","wrong faction must not see a guessed location")
faction="Alliance";locale="deDE"
assert(a.GetLevelGuideActionText(q)=="Turn in this quest.","do not inject an untranslated NPC reference")
locale="enUS";ready=false
assert(a.GetLevelGuideActionText(q)=="Turn in this quest.","cannot retain expired readiness as a verified hand-in")
assert(poiReads==0,"describing a handoff cannot rescan native POIs")
print("PASS verified Thadius hand-in names NPC and area without navigation writes or extra POI scans")