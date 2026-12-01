local AT={db={enabled=true,autoFocus=true,hideCompleted=true,questHUDEnabled=false},char={}}
local held,ready,watch={[11]=true,[12]=true,[13]=true},{[12]=true,[13]=true},{}
local current=0
C_QuestLog={
    GetQuestUiMapID=function() return 1 end,
    GetNumQuestLogEntries=function()return 3 end,
    GetInfo=function(i) return {questID=i+10} end,
    IsOnQuest=function(id)return held[id]==true end,
    ReadyForTurnIn=function(id)return ready[id] end,
    GetQuestWatchType=function(id) return watch[id] and 1 end,
    AddQuestWatch=function(id) watch[id]=true;return true end,
    RemoveQuestWatch=function(id) watch[id]=nil end,
    GetDistanceSqToQuest=function(id) if id==11 then return 49,true end end,
    GetQuestsOnMap=function() return {
        {questID=12,x=.1,y=.2,isQuestStart=false,inProgress=false},
        {questID=13,x=.3,y=.4,isQuestStart=false,inProgress=false},
    } end,
}
C_SuperTrack={
    GetSuperTrackedQuestID=function()return current end,
    SetSuperTrackedQuestID=function(id)current=id end,
}
C_Map={GetBestMapForUnit=function()return 1 end,GetMapInfo=function() return {mapType=3,name="Land"} end}
local frames={}
CreateFrame=function()
    local f={RegisterEvent=function()end,SetScript=function(self,_,cb)self.event=cb end}
    frames[#frames+1]=f;return f
end
local tasks={}
C_Timer={After=function(_,cb)tasks[#tasks+1]=cb end,NewTicker=function()end}
local function drain()
    while #tasks>0 do table.remove(tasks,1)() end
end
hooksecurefunc=function(o,k,after)
    if type(o)=="string" then o,k,after=_G,o,k end
    local original=o[k]
    o[k]=function(...) local out=original(...);after(...);return out end
end
local pins,enumerations={},0
local open=true
WorldMapFrame={
    GetMapID=function()return 1 end,
    IsShown=function()return open end,
    EnumeratePinsByTemplate=function(_,template)
        enumerations=enumerations+1
        local i=0
        return function()i=i+1;return (pins[template] or {})[i] end
    end,
    AcquirePin=function(_,template,id)
        if template=="QuestCompletePinTemplate" then
            -- MapCanvas frames dispatch the actual click through this mixin
            -- method, not a Button OnClick script.
            local pin={owningMap=WorldMapFrame,questID=id}
            function pin:OnMouseClickAction(key)
                if key=="LeftButton" then current=current==self.questID and 0 or self.questID end
            end
            pins[template]={pin};return pin
        end
        local pin={owningMap=WorldMapFrame,questID=id,OnClick=function(self,key)
            if key=="LeftButton" then current=self.questID end
        end}
        pins[template]={pin};return pin
    end,
}
QuestPOIButton_OnClick=function(pin,key) if key=="LeftButton" then current=pin.questID end end
local ctrl,shift=false,false
IsControlKeyDown=function()return ctrl end
IsShiftKeyDown=function()return shift end
local row={questID=12,Checkbox={},Text={}}
function row:GetScript()return self.click end
function row:SetScript(_,cb)self.click=cb end
row.click=function(self,key) if key=="LeftButton" then current=self.questID end end
QuestScrollFrame={titleFramePool={EnumerateActive=function()return coroutine.wrap(function()coroutine.yield(row)end)end}}
assert(loadfile("NQT/Quests.lua"))("NQT",AT)
assert(loadfile("NQT/QuestMenu.lua"))("NQT",AT)
AT.InitQuests();AT.InitQuestMenus();drain()
local function normal() assert(AT.GetQuestNavigationID()==11 and current==11) end
normal()
local prior=enumerations
local pin
for _=1,40 do pin=WorldMapFrame:AcquirePin("QuestPinTemplate",12) end
assert(enumerations==prior,"map acquisition must not loop through the full pool on each pin")
drain()
assert(enumerations==prior+1,"map burst schedules one pool scan")
pin:OnClick("LeftButton")
assert(AT.GetQuestHUDManualFocus()==12 and not AT.ShouldHideCompletedQuest(12))
open=false;current=0 -- native map clears selection
assert(AT.GetQuestNavigationID()==12 and AT.IsQuestTurnInNavigation(12))
AT.RefreshQuests()
assert(current==12 and watch[12])
-- A later clear or selection from a native tracking consumer is not
-- reasserted on every polling tick.
current=0
for _=1,10 do AT.RefreshQuests();assert(current==0 and AT.GetQuestNavigationID()==12) end
current=13
for _=1,10 do AT.RefreshQuests();assert(current==13 and AT.GetQuestNavigationID()==12) end
current=12

local id,map,x,y=AT.GetFocusedQuestRoutePoint()
assert(id==12 and map==1 and x==.1 and y==.2)
open=true
pin.questID=13 -- pooled pins change quest
pin:OnClick("RightButton")
assert(AT.GetQuestNavigationID()==12)
shift=true;pin:OnClick("LeftButton");shift=false
AT.RefreshQuests()
assert(AT.GetQuestHUDManualFocus()==12 and current==13,"native modifier selection is not fought by the route poll")
QuestPOIButton_OnClick(pin,"LeftButton")
assert(AT.GetQuestHUDManualFocus()==13)
held[13]=nil;frames[1].event(frames[1],"QUEST_TURNED_IN",13);drain()
normal()
row.click(row,"LeftButton")
assert(AT.GetQuestHUDManualFocus()==12)
row.questID=11
row.click(row,"LeftButton")
assert(AT.GetQuestHUDManualFocus()==11)
ready[11]=true
AT.RefreshQuests()
assert(not AT.GetQuestHUDManualFocus())
print("PASS native world-map pin and log row preserve explicit turn-in tracking on map close; recycled pins, modifier clicks, replacements and cleanup")

-- Placing and explicitly selecting a pin yields native auto-focus without
-- deleting the pin; a later actual quest selection restores quest routing.
assert(loadfile("NQT/Walking.lua"))("NQT",AT)
local selected=false
local waypoint={uiMapID=1,position={GetXY=function()return .7,.8 end}}
C_Map.GetUserWaypoint=function()return waypoint end
C_SuperTrack.IsSuperTrackingUserWaypoint=function()return selected end
C_SuperTrack.SetSuperTrackedUserWaypoint=function(value)selected=value end
current=0
AT.RefreshQuests()
local _,origin=AT.GetWalkingNavigationID()
assert(current==0 and origin=="waypoint","periodic auto-focus must not steal a tracked waypoint")
assert(AT.FocusQuestFromWorldMap(12))
assert(not selected and AT.GetWalkingNavigationID()==-1 and C_Map.GetUserWaypoint()==waypoint)
C_Map.ClearUserWaypoint=function()waypoint=nil end
assert(AT.ClearNavigationWaypoint() and AT.GetWalkingNavigationID()==12)
print("PASS placed waypoint wins during native auto-focus and quest clicks, then resumes the requested quest when cleared")

-- Reset from a map click while the map is open, before the close repair can
-- restore a manually selected turn-in. Reacquire the nearest eligible quest.
ready[11]=nil
open=true
assert(AT.FocusQuestFromWorldMap(12))
AT.db.autoFocus=false
local refreshes=0
AT.RefreshQuestRoute=function() refreshes=refreshes+1 end
assert(AT.ResumeNearestQuestTracking())
assert(AT.db.autoFocus and not AT.GetQuestHUDManualFocus() and refreshes==1)
normal()
open=false;current=0
AT.RefreshQuests()
assert(current==0 and AT.GetQuestNavigationID()==11,"map close must not resurrect retired manual tracking")

-- Click with a real selected user waypoint and a pending combat transition.
-- Native changes defer; the waypoint itself is never cleared or deselected.
assert(AT.FocusQuestFromWorldMap(12))
local nc=#tasks
waypoint={uiMapID=1,position={GetXY=function()return .7,.8 end}}
selected=true
local combat=true
InCombatLockdown=function()return combat end
local oldCurrent=current
assert(AT.ResumeNearestQuestTracking() and not AT.GetQuestHUDManualFocus())
assert(current==oldCurrent and selected and C_Map.GetUserWaypoint()==waypoint and #tasks==nc)
combat=false
AT.RefreshQuests()
assert(selected and select(2,AT.GetWalkingNavigationID())=="waypoint")
assert(AT.ClearNavigationWaypoint())
AT.RefreshQuests();normal()
print("PASS resume nearest clears map and HUD intent, leaves native waypoint alone, and defers combat writes")

-- Real native MapCanvas method, independent of the legacy global POI hook.
open=true
local modern=WorldMapFrame:AcquirePin("QuestCompletePinTemplate",12)
drain()
modern:OnMouseClickAction("LeftButton")
assert(AT.GetQuestHUDManualFocus()==12 and current==12,"MapCanvas click must focus the ready quest instead of Auto")
modern:OnMouseClickAction("LeftButton")
assert(AT.GetQuestHUDManualFocus()==12 and current==12,"explicit re-click must not leave native tracking cleared")
modern.questID=11 -- recycled MapCanvas frame
modern:OnMouseClickAction("RightButton")
assert(AT.GetQuestHUDManualFocus()==12,"right-click must not take tracking ownership")
ctrl=true;modern:OnMouseClickAction("LeftButton");ctrl=false
assert(AT.GetQuestHUDManualFocus()==12,"modified click must not take tracking ownership")
modern:OnMouseClickAction("LeftButton")
assert(AT.GetQuestHUDManualFocus()==11 and current==11,"pooled map frame must follow its current quest ID")
print("PASS real MapCanvas click switches tracking, restores repeat-click selection once, and does not capture modifier or right clicks")
