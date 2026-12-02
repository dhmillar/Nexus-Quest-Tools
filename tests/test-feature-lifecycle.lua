local function requireOK(ok,why) if not ok then error(why,2) end end
local frames, timers, counts = {}, {}, {}
local function nothing() end
local function bump(k) counts[k]=(counts[k] or 0)+1 end
local frameMethods={}
function frameMethods:SetScript(k,fn) self.scripts[k]=fn end
function frameMethods:RegisterEvent(e) self.events[e]=true end
function frameMethods:UnregisterEvent(e) self.events[e]=nil end
function frameMethods:HookScript(k,fn) self.scripts[k]=fn end
function frameMethods:Show() self.shown=true end
function frameMethods:Hide() self.shown=false end
function frameMethods:IsShown() return self.shown end
function frameMethods:CreateLine() return {} end
function frameMethods:CreateFontString() return {} end
for _,k in ipairs({"SetAllPoints","EnableMouse","SetFrameLevel","SetSize","SetPoint","SetFrameStrata"}) do frameMethods[k]=nothing end
function CreateFrame(_,_,parent)
 local f=setmetatable({scripts={},events={},parent=parent},{__index=frameMethods})
 frames[#frames+1]=f
 return f
end
local function timer(kind,dt,fn)
 local t={kind=kind,fn=fn,dt=dt,cancelled=false}
 function t:Cancel() self.cancelled=true end
 timers[#timers+1]=t
 return t
end
C_Timer={NewTicker=function(d,f)return timer('loop',d,f)end,NewTimer=function(d,f)return timer('single',d,f)end,
 After=function(d,f)return timer('after',d,f)end}
local function active()
 local n=0
 for _,t in ipairs(timers)do if not t.cancelled then n=n+1 end end
 return n
end
local function fire(activeTimer)
 activeTimer.cancelled=true
 activeTimer.fn()
end
C_QuestLog={GetNumQuestLogEntries=function()bump('scans');return 0 end,GetNumQuestWatches=function()return 0 end,GetQuestsOnMap=function()return {} end}
C_Map={GetBestMapForUnit=function()return 42 end,GetMapInfo=function()return {mapType=3} end}
InCombatLockdown=function()return false end
local AT={db={enabled=true,autoFocus=false,hideCompleted=false,showQuestRoute=false,questHUDEnabled=false},char={}}
assert(loadfile('NQT/Quests.lua'))('NQT',AT)
AT.InitQuests()
requireOK(active()==0 and next(frames[1].events)==nil,'Neither auto-focus nor completed cleanup off may allocate active watchers/timers')
AT.RefreshQuests()
requireOK(not counts.scans,'Disabled focus must not scan the quest log')
AT.db.autoFocus=true; AT.RefreshQuests()
requireOK(active()==1 and frames[1].events.QUEST_LOG_UPDATE and counts.scans==1,'Enabling auto-focus must start one loop and refresh')
local auto=timers[#timers]
AT.db.autoFocus=false
AT.db.hideCompleted=true
AT.RefreshQuests()
requireOK(auto.cancelled and active()==0 and frames[1].events.QUEST_LOG_UPDATE,'Hide-completed preserves own events but auto-focus loop stops')
frames[1].scripts.OnEvent(frames[1],'QUEST_LOG_UPDATE'); requireOK(active()==1,'Enabled cleanup must debounce one event')
local deferred=timers[#timers]
AT.db.hideCompleted=false; AT.RefreshQuests()
local prior=counts.scans
deferred.fn()
requireOK(deferred.cancelled and active()==0 and counts.scans==prior and next(frames[1].events)==nil,'Off cancels queued refresh without running a stale scan')
Minimap={GetFrameLevel=function()return 1 end}
WorldMapFrame=CreateFrame('Frame')
AT.GetWalkingNavigationID=function()bump('nav') end
AT.UpdateWorldWaypointControl=function()bump('mapcontrol') end
AT.ReleaseWorldQuestRouteState=function()bump('worldfree') end
AT.ReleaseBundledWalkingCaches=function()bump('tilefree') end
AT.CancelQuestWalking=function()bump('cancel') end
assert(loadfile('NQT/Route.lua'))('NQT',AT)
local before=#frames
AT.InitQuestRoute()
local observer=frames[#frames]
requireOK(#frames==before+1 and active()==0 and not observer.scripts.OnUpdate and not counts.nav,'Off does not allocate minimap art, poll, or read a navigation target')
local control=counts.mapcontrol
WorldMapFrame.scripts.OnShow()
requireOK(counts.mapcontrol==control+1 and not counts.nav,'Manual clear control remains event-driven with routing off')
AT.db.showQuestRoute=true;AT.RefreshQuestRoute()
requireOK(active()==1 and not observer.scripts.OnUpdate and counts.nav==1 and observer.events.SUPER_TRACKING_CHANGED,'Enabled route should use one cancellable timer, not a per-frame callback')
local idle=timers[#timers]
requireOK(idle.dt==.9,'No destination should not poll at active movement rate')
fire(idle)
requireOK(counts.nav==2 and active()==1,'Idle navigation refresh re-arms itself only once')
local poll=timers[#timers]
AT.db.showQuestRoute=false;AT.RefreshQuestRoute()
prior=counts.nav
poll.fn()
requireOK(poll.cancelled and active()==0 and not observer.events.SUPER_TRACKING_CHANGED and counts.nav==prior,
 'Route off cancels timers and high-rate subscriptions, even a previously queued poll')
requireOK(counts.worldfree==2 and counts.tilefree==2 and counts.cancel>=2,'Route off clears walking and world caches (startup + transition)')
AT.db.enabled=false;AT.RefreshQuestRoute()
requireOK(next(observer.events)==nil,'Master disabled drops independent waypoint observer too')
local creationCount=#frames
UIParent={}
assert(loadfile('NQT/QuestHUD.lua'))('NQT',AT)
AT.InitQuestHUD()
requireOK(#frames==creationCount and active()==0,'Disabled Rank Quest builds no HUD or callbacks on login')
print('PASS Quest and route startup/active/disabled lifecycle; no off polling; deferred-work and cache cleanup verified')
