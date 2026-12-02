-- Master enable owns stock quest log hooks and badges; Rank Quest HUD
-- visibility is independent and must not turn off stock-map interactions.
local A={db={enabled=false,questHUDEnabled=false}}
local ticker,created,scans,mods=nil,0,0,0
local visible=true
local function shown()return visible end
function hooksecurefunc() end
WorldMapFrame={IsShown=shown,EnumeratePinsByTemplate=function()scans=scans+1;return function()end end}
ObjectiveTrackerFrame={IsShown=shown}
QuestObjectiveTracker={EnumerateActiveBlocks=function()scans=scans+1 end}
CampaignQuestObjectiveTracker={EnumerateActiveBlocks=function()scans=scans+1 end}
Menu={ModifyMenu=function()mods=mods+1 end}
C_Timer={NewTicker=function(period,fn)
 assert(period==.4 and (not ticker or ticker.canceled))
 created=created+1;ticker={run=fn,Cancel=function(self)self.canceled=true end};return ticker
end}
local root="NQT"
assert(loadfile(root.."/QuestMenu.lua"))("NQT",A)
A.InitQuestMenus()
assert(created==0 and scans==0 and mods==2,"disabled bootstrap must not scan or schedule")
A.db.enabled=true
A.RefreshQuestMenuLifecycle()
assert(created==1 and scans>=4 and mods==2,"enable must scan installed stock surfaces once and schedule")
local old=ticker
local n=scans
ticker.run();assert(scans>n,"native map continues to scan with Rank Quest HUD off")
visible=false
n=scans;ticker.run();assert(scans==n,"hidden map and tracker must not enumerate surfaces")
visible=true
A.db.enabled=false
n=scans;A.RefreshQuestMenuLifecycle()
assert(scans==n and old.canceled,"explicit master disable must cancel synchronously and perform no stock scans")
for i=1,25 do old.run();A.RefreshQuestOrderBadges() end
assert(scans==n and created==1,"even forced stale ticks must do no work while disabled")
A.db.enabled=true
A.RefreshQuestMenuLifecycle()
assert(created==2 and ticker~=old and not ticker.canceled and scans>n,"re-enable resumes independently")
A.RefreshQuestMenuLifecycle()
assert(created==2 and mods==2,"refresh does not duplicate ticker or hooks")
n=scans;ticker.run();assert(scans>n)
A.db.enabled=false
local live=ticker
n=scans;live.run()
assert(scans==n and live.canceled,"callback itself retires after an uncaught config mutation")
print("PASS stock quest menus: initial off; enable; HUD off independent; hidden panels; master off; stale tick; re-enable; no duplicate ticker/hooks")
