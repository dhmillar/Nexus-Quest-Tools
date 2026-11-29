local A={db={enabled=true,autoFocus=true,questHUDEnabled=true},char={}}
local map,selected,inside,autoSelectOnClear,ready,exact=1444,0,false,false,false,false
local zone,foreign,localQuest=1444,1449,321
local remote=123
local watched={}
local function point(x,y)return {GetXY=function()return x,y end}end
C_Map={GetBestMapForUnit=function()return map end,
    GetMapInfo=function(m) if m==14440 then return {mapType=5,parentMapID=zone} end return {mapType=3} end,
    GetMapWorldSize=function()return 1000,1000 end,
    GetPlayerMapPosition=function()return point(.5,.5) end,
    GetWorldPosFromMapPos=function(m,p)local x,y=p:GetXY();return 1,point((m==foreign and 800 or 0)+x*1000,y*1000)end}
CreateVector2D=point
C_QuestLog={
    IsOnQuest=function(id)return id==remote or id==localQuest end,
    GetNumQuestLogEntries=function()return 2 end,
    GetInfo=function(i)return {questID=i==1 and remote or localQuest} end,
    GetNumQuestWatches=function()return 1 end,
    GetQuestIDForQuestWatchIndex=function()return remote end,
    GetQuestWatchType=function(q)return watched[q] and 1 end,
    AddQuestWatch=function(q)watched[q]=true;return true end,
    RemoveQuestWatch=function(q)watched[q]=nil end,
    ReadyForTurnIn=function(q)return q==remote and ready end,
    GetQuestUiMapID=function(q)return q==remote and foreign or zone end,
    GetDistanceSqToQuest=function(q)return q==remote and 4 or 10000,true end,
    GetNextWaypoint=function(q)
        if q==remote then return foreign,.56,.61 end
        if q==localQuest and inside then return zone,.51,.5 end
    end,
    GetNextWaypointForMap=function(q,m)
        if q==remote and not exact and not ready then return .501,.5 end -- projected coordinate
    end,
    GetQuestsOnMap=function(m)
        if m==zone then return {{questID=remote,uiMapID=exact and zone or foreign,
            isMapTransition=not exact,inProgress=not ready,x=.51,y=.5}} end
        if m==foreign and ready then return {{questID=remote,uiMapID=foreign,inProgress=false,x=.56,y=.61}} end
    end}
function IsInInstance()return false,"none" end
C_SuperTrack={GetSuperTrackedQuestID=function()return selected end,
    SetSuperTrackedQuestID=function(q)selected=q==0 and autoSelectOnClear and remote or q end}
assert(loadfile("NQT/Quests.lua"))("NQT",A)
inside=true;A.RefreshQuests();assert(A.GetQuestNavigationID()==localQuest and selected==localQuest)
map=foreign;assert(not A.GetQuestNavigationID(),"cached auto focus expires immediately at crossing")
map=14440;assert(A.GetQuestNavigationID()==localQuest,"submap belongs to the same zone")
map=zone;inside=false;C_QuestLog.GetDistanceSqToQuest=function(q)return q==remote and 4 or 0,true end
autoSelectOnClear=true;A.RefreshQuests()
assert(selected==remote and not A.GetQuestNavigationID() and not A.GetFocusedQuestRoutePoint(),"Blizzard auto-selected a remote quest; NQT must navigate to nothing")
ready=true;A.RefreshQuests()
assert(not A.GetQuestNavigationID(),"projected foreign turn-in cannot become a local objective")
assert(A.FocusQuestFromWorldMap(remote) and A.GetQuestNavigationID()==remote)
local q,m=A.GetFocusedQuestRoutePoint()
assert(q==remote and m==foreign,"an explicit map click can still point across zones")
assert(A.ToggleQuestHUDManualFocus(remote))
ready=false;exact=true;A.RefreshQuests()
assert(A.GetQuestNavigationID()==remote and select(2,A.GetQuestNavigationID())=="nearby","a foreign log quest with an exact local objective qualifies")
local _,targets,backup=A.GetFocusedQuestRouteTargets(zone)
assert(#targets==1 and targets[1].map==zone and targets[1].x==.51 and #(backup or {})==0,
    "never offer the foreign leg when a local objective is available")
print("PASS local-only auto tracking, projected objective/turn-in, zone crossing, cave parent, native auto-selection and explicit cross-zone click")
