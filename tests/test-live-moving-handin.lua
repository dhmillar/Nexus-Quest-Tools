local AT={db={enabled=true},char={}}
local map,q,w,npc=1438,487,1,2151
local sx,sy,tx,ty,sheight,theight=.552,.583,.5541,.5849,20,20
local visible,dead,controlled,friend,instance,alternate,faction,ready,held,suppressed,axis=true,false,false,true,false,false,"Alliance",true,true,false,false
local targetWorld=w
local secret={}
function issecretvalue(v)return v==secret end
local function V(x,y)return {GetXY=function()return x,y end}end
function CreateVector2D(x,y)return V(x,y)end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
function GetLocale()return "enUS"end
function UnitFactionGroup()return faction end
function IsInInstance()return instance,instance and "party" or "none" end
function UnitExists(u)return u=="target"or (alternate and u=="mouseover")end
function UnitIsVisible()return visible end
function UnitIsDeadOrGhost()return dead end
function UnitPlayerControlled()return controlled end
function UnitIsFriend()return friend end
function UnitGUID(u)
 if suppressed then return secret end
 return "Creature-0-1-1-1-"..npc.."-"..(u=="target"and"AA"or"BB")
end
function UnitPosition(u)
 if u=="player"then return sx*5000+(axis and 20 or 0),sy*5000,sheight,w end
 return tx*5000,ty*5000,theight,targetWorld
end
C_Map={GetMapInfo=function()return {mapType=3}end,GetBestMapForUnit=function()return map end,
 GetPlayerMapPosition=function()return V(sx,sy)end,GetMapWorldSize=function()return 5000,5000 end,
 GetWorldPosFromMapPos=function(_,p)local x,y=p:GetXY();return w,V(x*5000,y*5000)end,
 GetMapPosFromWorldPos=function(world,p,hint)local x,y=p:GetXY();return hint,V(x/5000,y/5000)end}
C_QuestLog={IsOnQuest=function(id)return held and id==q end,ReadyForTurnIn=function()return ready end,GetQuestObjectives=function()return {}end}
C_SuperTrack={GetSuperTrackedQuestID=function()return q end}
for _,s in ipairs({"Quests","ForeverTownPins","NQTDB"})do assert(loadfile("NQT/"..s..".lua"))("NQT",AT)end
local function check(yes)
 local _,a,b=AT.GetFocusedQuestRouteTargets(map);a=a or {};b=b or {}
 if yes then assert(#a==1 and math.abs(a[1].x-tx)<1e-7 and math.abs(a[1].y-ty)<1e-7 and #b==0,"expected fresh, exact sighting")else assert(#a==0 and #b==0,"reused or guessed moving NPC")end
end
check(true);tx=tx+.0005;check(true)
visible=false;check(false);visible=true
alternate=true;check(false);alternate=false
npc=999;check(false);npc=2151
dead=true;check(false);dead=false
controlled=true;check(false);controlled=false
friend=false;check(false);friend=true
instance=true;check(false);instance=false
faction="Horde";check(false);faction="Alliance"
suppressed=true;check(false);suppressed=false
targetWorld=0;check(false);targetWorld=w
theight=60;check(false);theight=20
axis=true;check(false);axis=false
held=false;check(false);held=true
sx=.30;check(false);sx=.552
sx=.60;tx=.60;check(false)
print("PASS direct live roaming turn-in: sighted motion, no stale last pin, duplicate NPC, range, area, floor, faction, instance, combat/unit identity, player-controlled and secret rejection")

