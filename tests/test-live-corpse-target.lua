-- Live-only fallback, not a production claim that these simulated positions are NPC spawns.
local AT={db={enabled=true},char={}}
local map,q,world=1441,5151,1
local now=1;local ready,held,inside,tapped,dead,controlled=false,true,false,false,false,false
local hidden={};function issecretvalue(v)return v==hidden end
local hostile=true;local number=10992
local units={nameplate7={id=number,x=35,y=7},nameplate8={id=number,x=20,y=7}}
local witness={type="item",itemID=12946,finished=false,numRequired=1}
local far,reverse,badProjection=nil,false,false
local function vec(x,y)return {GetXY=function()return x,y end}end
function GetTime()return now end
function GetLocale()return "enUS"end
function CreateVector2D(x,y)return vec(x,y)end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function IsInInstance()return inside,inside and "party" or "none"end
function UnitExists(u)return units[u]~=nil end
function UnitIsVisible(u)return units[u] and not units[u].invisible or false end
function UnitIsDeadOrGhost()return dead end
function UnitPlayerControlled()return controlled end
function UnitIsTapDenied()return tapped end
function UnitCanAttack()return hostile end
function UnitGUID(u)local t=units[u];return t and (t.id==hidden and hidden or "Creature-0-1-1-1-"..t.id.."-"..u)end
function UnitPosition(u)if u=="player"then return 100,100,10,world end local e=units[u];if e then return 100+e.x,100+e.y,e.z or 10,e.w or world end end
C_NamePlate={GetNamePlates=function()return {{namePlateUnitToken="nameplate7"},{namePlateUnitToken="nameplate8"}}end}
C_Map={GetMapInfo=function()return {mapType=3}end,GetBestMapForUnit=function()return map end,
 GetPlayerMapPosition=function()return vec(.1,.1)end,GetMapWorldSize=function()return 1000,1000 end,
 GetWorldPosFromMapPos=function(_,p)local x,y=p:GetXY();return world,vec(x*1000,y*1000)end,
 GetMapPosFromWorldPos=function(w,p,hint)local x,y=p:GetXY();return hint,vec(x/1000+(badProjection and .03 or 0),y/1000)end}
C_Timer={After=function()end}
C_QuestLog={IsOnQuest=function(id)return held and id==q end,ReadyForTurnIn=function()return ready end,
 GetQuestObjectives=function()return {witness,{type="monster",npcID=252863,numRequired=1,finished=true}}end,
 GetNextWaypoint=function()if far then return map,.4,.5 end end}
C_SuperTrack={GetSuperTrackedQuestID=function()return q end}
for _,s in ipairs({"Quests","NQTDB","LevelGuideData","QuestMobData"})do assert(loadfile(s=="Quests" and (TEST_FILE or "NQT/Quests.lua") or (TEST_ROOT or "NQT").."/"..s..".lua"))("NQT",AT)end
local function check(x)
 local _,p=AT.GetFocusedQuestRouteTargets(map);if not x then assert(not p or #p==0,"stale or unrelated position");return end
 assert(#p==1 and p[1].liveObjective==true and math.abs(p[1].x-x)<.00001,"wrong live enemy")
end
check(.12); units.nameplate8.invisible=true;check(.135);units.nameplate7.invisible=true;check(nil);units.nameplate7.invisible=false;units.nameplate8.invisible=false
tapped=true;check(nil);tapped=false;dead=true;check(nil);dead=false;hostile=false;check(nil);hostile=true
witness.finished=true;check(nil);witness.finished=false;witness.itemID=12942;check(nil);witness.itemID=12946
witness.numRequired=2;check(nil);witness.numRequired=1;witness.itemId=12942;check(nil);witness.itemId=nil
inside=true;check(nil);inside=false;held=false;check(nil);held=true;units.nameplate8.id=999999;units.nameplate7.id=999999;check(nil)
units.nameplate8.id=number;far=true;local _,g=AT.GetFocusedQuestRouteTargets(map);assert(#g==1 and not g[1].liveObjective)
print("PASS real quest 5151: visible alive eligible gizmo dropper, not the cage key, tapped/dead/hidden/instance/finished/conflicting/native guards")
