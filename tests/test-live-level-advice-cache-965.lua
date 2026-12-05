local AT={char={}}
C_Map={}
local env={}
local function object()
 local obj={shown=true,scripts={},events={},texture=nil}
 for _,k in ipairs({"SetSize","SetPoint","SetAllPoints","SetColorTexture","SetTexCoord","SetJustifyH",
 "SetTextColor","SetWordWrap","SetWidth","SetHeight","SetFrameStrata","SetMovable","EnableMouse",
 "SetClampedToScreen","SetScale","SetResizable","SetResizeBounds","SetBackdrop","SetBackdropColor","SetBackdropBorderColor","SetAutoFocus",
 "SetMaxLetters","SetNumeric","ClearFocus","RegisterForDrag","RegisterForClicks","SetFrameLevel",
 "ClearAllPoints","StartMoving","StopMovingOrSizing"}) do obj[k]=function() end end
 function obj:GetFrameLevel() return self.frameLevel or (self.parent and self.parent:GetFrameLevel()+1 or 9) end
 function obj:SetFrameLevel(level) self.frameLevel=level end
 function obj:EnableMouse(value) self.mouseEnabled=value end
 function obj:RegisterForClicks(...) self.clicks={...} end
 function obj:SetPoint(...) self.point={...} end
 function obj:SetVertexColor() end
 function obj:SetBlendMode() end
 function obj:SetAlpha(v) self.alpha=v end
 function obj:GetFont() return "Fonts/FRIZQT__.TTF",self.fontSize or 14 end
 function obj:SetFont(_,size) self.fontSize=size;return true end
 function obj:GetUnboundedStringWidth() return #(self.text or "")*(self.fontSize or 14)*.53 end
 function obj:GetScript(k) return self.scripts[k] end
 function obj:SetPropagateMouseWheel(v) self.wheelPropagates=v end
 function obj:SetFrameStrata(v) self.strata=v end
 function obj:HookScript(k,f) self:SetScript(k,f) end
 function obj:SetDrawLayer(layer,sub) self.sublevel=sub end
 function obj:SetTexCoord(...) self.texCoord={...} end
 function obj:SetOrientation(v) self.orientation=v end
 function obj:SetThumbTexture(v) self.thumb=object();self.thumb.texture=v end
 function obj:GetThumbTexture() return self.thumb end
 function obj:SetMinMaxValues(a,b) self.minimum,self.maximum=a,b end
 function obj:SetValueStep(v) self.step=v end
 function obj:SetValue(v) self.value=v;if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v) end end
 function obj:SetNormalTexture(asset) self.normal=object();self.normal.texture=asset end
 function obj:SetPushedTexture(asset) self.pushed=object();self.pushed.texture=asset end
 function obj:SetHighlightTexture() end
 function obj:SetChecked(v) self.checked=v end
 function obj:GetChecked() return self.checked end
 function obj:EnableMouseWheel(v) self.mouseWheel=v end
 function obj:SetScrollChild(child) self.scrollChild=child end
 function obj:SetVerticalScroll(v) self.verticalScroll=v end
 function obj:GetVerticalScroll() return self.verticalScroll or 0 end
 function obj:GetNormalTexture() return self.normal end
 function obj:GetPushedTexture() return self.pushed end
 function obj:SetSize(w,h) self.width,self.height=w,h end
 function obj:SetWidth(w) self.width=w end
 function obj:SetHeight(h) self.height=h end
 function obj:GetWidth() return self.width or 1920 end
 function obj:GetHeight() return self.height or 1080 end
 function obj:StartSizing(where) self.started=where end
 function obj:StopMovingOrSizing() self.stopped=true end
 function obj:Show() self.shown=true end
 function obj:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide() end end
 function obj:IsShown() return self.shown end
 function obj:SetShown(v) self.shown=v end
 function obj:SetTexture(t) self.texture=t end
 function obj:CreateTexture() return object() end
 function obj:CreateFontString() return object() end
 function obj:SetText(t) self.text=t;if self.scripts.OnTextChanged then self.scripts.OnTextChanged() end end
 function obj:GetText() return self.text or "" end
 function obj:SetScript(k,fn) self.scripts[k]=fn end
 function obj:RegisterEvent(e) self.events[e]=true end
 return obj
end
local frames={}
function CreateFrame(kind,name,parent,template)
 local o=object();o.kind,o.parent,o.template=kind,parent,template
 frames[#frames+1]=o
 if name then env[name]=o;_G[name]=o end
 return o
end
UIParent=object();UISpecialFrames={}
WorldMapFrame=object();WorldMapFrame:Hide();WorldMapFrame:SetFrameStrata("HIGH")
function WorldMapFrame:GetFrameStrata() return self.strata end
function WorldMapFrame:SetMapID(id) openToMap=id end
function WorldMapFrame:Show() self.shown=true;requests=true end
function WorldMapFrame:Raise() self.raised=true end




local map,level,build,now,ceiling=1446,50,"71139",143482,147500
local held,offers,rewards={},{},{}
local capacity,writes,rewardReads=25,0,0
local pin={uiMapID=1446,position={GetXY=function()return .63,.52 end}}
local secret={}
function issecretvalue(v)return v==secret end
function UnitLevel(u)assert(u=="player");return level end
function UnitXP(u)assert(u=="player");return now end
function UnitXPMax(u)assert(u=="player");return ceiling end
function GetBuildInfo()return "1.60.1",build end
function UnitRace()return "Dwarf","Dwarf",3 end
function UnitFactionGroup()return "Alliance" end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitGUID()return "Player-123-5180" end
function GetQuestGreenRange()return 10 end
C_Map.GetBestMapForUnit=function()return map end
C_Map.GetMapInfo=function(m)
 if m==1446 then return {name="Tanaris",mapType=3} end
 if m==1423 then return {name="Eastern Plaguelands",mapType=3} end
end
C_Map.HasUserWaypoint=function()return true end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return 8366 end,SetSuperTrackedQuestID=function()writes=writes+1 end}
AcceptQuest=function()writes=writes+1 end
C_QuestLog={
 IsQuestFlaggedCompleted=function()return false end,
 IsOnQuest=function(id)for _,q in ipairs(held)do if q.questID==id then return true end end;return false end,
 GetNumQuestLogEntries=function()return #held,#held end,
 GetInfo=function(i)return held[i] end,
 GetMaxNumQuestsCanAccept=function()return capacity end,
 GetQuestsOnMap=function(m)return offers[m] or {} end,
 GetQuestRewardXP=function(id)rewardReads=rewardReads+1;return rewards[id] end,
}
AT.db={enabled=true,questHUDEnabled=true}
AGuideTestWrites=function()writes=writes+1 end
AT.FocusQuestFromWorldMap=AGuideTestWrites
for _,s in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","LevelGuide"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local function row(id,ready)
 local q=AT.ForeverLevelGuideQuests[id]
 return {questID=id,level=q[2],title=q[9],isComplete=ready and 1 or nil}
end
held={row(8366),row(8365)}
rewards[8366]=AT.NQTDB.GuideMeasuredQuestXP[8366][50]
assert(rewards[8366]==4017 and AT.NQTDB.GuideMeasuredQuestXP[8365][50]==4017)
local function click(o)assert(o and o:IsShown() and o.scripts.OnClick);o.scripts.OnClick(o,"LeftButton")end
AT.ToggleLevelGuide()
local w=assert(env.NQTLevelGuide)
local f=assert(w.batchView)
local p=assert(f.areaPicker)
local function event(e,u)w.scripts.OnEvent(w,e,u)end
local function areas()
 for _,o in ipairs(frames) do
  if o.parent==p and o:IsShown() and o.caption and o.caption:GetText()=="All areas" then click(o);return end
 end
end
local function area(id)
 for _,r in ipairs(p.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
local function summary(s)
 local label=assert(p.areaProgress,"selected Best Areas has no recommended band or XP projection")
 assert(label:IsShown() and label:GetText():find(s,1,true),label:GetText().." [expected "..s.."]")
 return label:GetText()
end
local function exact(s)
 assert(summary("From 4017 verified quest XP"):find(s,1,true),p.areaProgress:GetText())
end
click(f.bestAreas)
local r=assert(area("zone:1446"));assert(r.item.verified==4017 and r.item.estimated==4017)
click(r.preview)
assert(summary("Levels 40-50"))
-- 4,017 verified leaves one XP to the next level. The equally-sized
-- estimated quest must not tip this into level 51, nor round into it.
assert(not summary("Est. +0.02 levels"):find("51",1,true))
now=143482;event("PLAYER_XP_UPDATE","player")
assert(f.areaPicker:IsShown())
local oldReads=rewardReads
now=143483;event("PLAYER_XP_UPDATE","party1")
assert(not summary("Est. +0.02 levels"):find("51",1,true))
event("PLAYER_XP_UPDATE","player")
exact("(level 51)");assert(rewardReads==oldReads,"player XP events should not rescan or rerank the quest list")
-- One verified threshold is enough to reach the next level, but not to
-- invent its XP progress when the next observed value is missing.
local xp=AT.NQTDB.GuideLevelXP
local prior=xp[51];xp[51]=nil;now=147400
event("PLAYER_XP_UPDATE","player")
exact("est. reaches level 51; later thresholds unknown")
xp[51]=prior
build="00000";event("PLAYER_XP_UPDATE","player")
exact("est. reaches level 51; later thresholds unknown")
build="71139";event("PLAYER_XP_UPDATE","player");exact("(level 51)")
-- A proven current threshold still works, but an unfamiliar XP curve cannot
-- use the bundled future amounts just because the build number is unchanged.
ceiling=147600;now=147500;event("PLAYER_XP_UPDATE","player")
exact("est. reaches level 51; later thresholds unknown")
ceiling=nil;event("PLAYER_XP_UPDATE","player");summary("Current XP unavailable")
ceiling=147500;now=secret;event("PLAYER_XP_UPDATE","player");summary("Current XP unavailable")
now=147500;event("PLAYER_XP_UPDATE","player");summary("Current XP unavailable")
now=147400
-- An estimated-only preview still shows its normal quest rows and its band.
rewards[8366]=nil;event("QUEST_LOG_UPDATE")
summary("No verified quest XP to project")
-- The other verified quest is visible but requires a quest-log slot; it
-- cannot drive this area's level estimate, even when its displayed XP is known.
offers[1446]={{questID=8366,isQuestStart=true,startMapID=1446}}
held={row(8365)};capacity=1;rewards[8366]=4017;event("QUEST_LOG_UPDATE")
summary("No verified quest XP to project")
local blocked=assert(area(8366));assert(blocked.item.blockedReason=="log_full" and blocked.item.xp==4017)
local function browseArea()
 for _,a in ipairs(w.result.places)do if a.id=="zone:1446" then return a end end
end
local tanaris=assert(browseArea())
local public=AT.SummarizeLevelGuideArea(tanaris,tanaris.quests,"forYou")
assert(tanaris.available==0 and public.starts==0 and public.waitingForSpace==1,
 "ordinary Guide counted the capacity-blocked offer as ready XP")
local closedXP=public.availableXP
local waiting
for _,q in ipairs(tanaris.quests)do if q.id==8366 then waiting=q end end
assert(waiting and AT.GetLevelGuideActionText(waiting):find("Free a quest-log slot",1,true))
-- Fresh native offer remains discoverable, but an unreadable quest-log
-- ceiling cannot turn it into XP the ordinary Guide says is ready now.
capacity=nil;event("QUEST_LOG_UPDATE")
tanaris=assert(browseArea());public=AT.SummarizeLevelGuideArea(tanaris,tanaris.quests,"forYou")
local uncertain
for _,q in ipairs(tanaris.quests)do if q.id==8366 then uncertain=q end end
assert(uncertain and uncertain.confirmed and tanaris.available==0 and public.starts==0
 and public.availableXP==closedXP and AT.GetLevelGuideActionText(uncertain):find("space is unknown",1,true),
 "unknown quest capacity still projected a known Tanaris offer as ready XP")
assert(assert(area(8366)).item.blockedReason=="capacity_unknown")

assert(writes==0 and C_Map.GetUserWaypoint()==pin and not AT.char.levelGuideBatchPilotRecords)

capacity=2;event("QUEST_LOG_UPDATE")
tanaris=assert(browseArea());public=AT.SummarizeLevelGuideArea(tanaris,tanaris.quests,"forYou")
assert(tanaris.available==1 and public.starts==1 and public.waitingForSpace==0 and public.availableXP==closedXP+4017)
capacity=1;event("QUEST_LOG_UPDATE")
-- Two exact native pickups with one slot are alternatives. An area should
-- never project both rewards as in today's first feasible batch.
local previousHeld,previousOffers=held,offers[1446]
held={};offers[1446]={
 {questID=8365,isQuestStart=true,startMapID=1446},
 {questID=8366,isQuestStart=true,startMapID=1446}}
rewards[8365],rewards[8366]=1700,9800
event("QUEST_LOG_UPDATE")
local one=assert(browseArea())
local firstBatch=AT.SummarizeLevelGuideArea(one,one.quests,"forYou")
assert(one.available==1 and firstBatch.starts==1 and firstBatch.availableXP==9800
 and firstBatch.waitingForSpace==1,"one available slot projected both pickups instead of the best feasible first batch")
assert(assert(area(8366)).item.actionable and assert(area(8365)).item.blockedReason=="log_full")

assert(writes==0 and C_Map.GetUserWaypoint()==pin and not AT.char.levelGuideBatchPilotRecords)
print("PASS reopening capacity and infeasible lower-reward alternative excluded from verified XP")

-- Actual Best Areas click after travel, before the game dispatches its
-- outdoor boundary event. Both quest log rows remain independently held.
do
 AT.ToggleLevelGuide();AT.char={}
 map,level,held,offers=1446,55,{row(8366),row(6024)},{}
 rewards={[8366]=1700,[6024]=2050}
 C_QuestLog.IsQuestTrivial=function()return false end
 C_QuestLog.ReadyForTurnIn=function()return false end
 AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;p=f.areaPicker
 assert(w.result.currentMap==1446)
 local baseline=rewardReads
 click(f.bestAreas)
 assert(w.result.currentMap==1446 and assert(area("zone:1446")).item.here and rewardReads==baseline,
  "opening Best Areas in the unchanged chart must not rescan quest rewards")
 f:ShowJourney()
 map=1423 -- changed behind the live window, before the event timer
 click(f.bestAreas)
 local epl=assert(area("zone:1423"))
 assert(w.result.currentMap==1423 and epl.item.here and epl.item.counts.objective==1,
  "Best Areas presented the departed Tanaris census as current after reaching Eastern Plaguelands")
 assert(not assert(area("zone:1446")).item.here and writes==0 and C_Map.GetUserWaypoint()==pin)
 local nativeInfo=C_Map.GetMapInfo
 local subZoneFixture=57001
 C_Map.GetMapInfo=function(m)
  if m==subZoneFixture then return {name="Fixture subzone",mapType=5,parentMapID=1423} end
  return nativeInfo(m)
 end
 baseline=rewardReads
 f:ShowJourney();map=subZoneFixture
 click(f.bestAreas)
 assert(rewardReads==baseline and assert(area("zone:1423")).item.here,
  "same normalized zone must not cause a new quest scan for a child chart")
 f:ShowJourney();map=nil
 click(f.bestAreas)
 assert(w.result.currentMap==nil and not assert(area("zone:1423")).item.here,
  "a cold chart must not leave a departed zone marked as current")
 assert(writes==0 and C_Map.GetUserWaypoint()==pin and not AT.char.levelGuideBatchPilotRecords)
 C_Map.GetMapInfo=nativeInfo
 print("PASS Best Areas checks a native chart transition before ranking and keeps same-zone opens read-only")
end
-- A stationary player can hit level cap before the queued level event. An
-- immediately opened Best Areas must not keep a leveling recommendation.
do
 AT.ToggleLevelGuide();AT.char={}
 map,level,held,offers=1423,58,{row(6024)},{}
 rewards={[6024]=2050}
 C_QuestLog.IsQuestTrivial=function()return false end
 C_QuestLog.ReadyForTurnIn=function()return false end
 AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;p=f.areaPicker;click(f.bestAreas)
 assert(w.result.level==58 and assert(area("zone:1423")).item.verified==2050)
 f:ShowJourney()
 level,rewards[6024]=59,2125 -- distinct simulated native payout at the next level
 click(f.bestAreas)
 assert(w.result.level==59 and assert(area("zone:1423")).item.verified==2125,
  "Best Areas retained the previous level's verified reward");
 local scans=rewardReads
 f:ShowJourney();click(f.bestAreas)
 assert(rewardReads==scans,"same-level Best Areas must not keep recensus scanning")
 f:ShowJourney();level=nil
 click(f.bestAreas)
 assert(w.result.level==59 and rewardReads==scans,"unreadable UnitLevel cannot replace known guide evidence")
 f:ShowJourney();level=60
 click(f.bestAreas)
 assert(w.result.level==60 and p.hint:GetText():find("Level cap",1,true)
   and not area("zone:1423") and not p.areaProgress:IsShown(),
  "Best Areas advertises a departed level's XP after live level cap in the same chart")
 f:ShowJourney()
 assert(f.nextQuest==6024 and f.nextStatus=="objectives","XP cap must preserve an already-held current objective in Journey")
 print("PASS Best Areas follows current live level and cap, does not rescan same/unreadable levels, held Journey unaffected")
 assert(writes==0 and C_Map.GetUserWaypoint()==pin and not AT.char.levelGuideBatchPilotRecords)
end
-- The advice text can redraw while the full census is still queued.
-- It must not display a departed level's ranking or a stale "here" label.
AT.ToggleLevelGuide();AT.char={}
map,level,held,offers=1446,50,{row(8366),row(6024)},{}
rewards={[8366]=9800,[6024]=2050}
C_QuestLog.IsQuestTrivial=function()return false end
C_QuestLog.ReadyForTurnIn=function()return false end
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView
f:ShowJourney()
local before=w.result;local scans=rewardReads
f:UpdateLiveLevelAdvice()
local initial=f.buildFeedback:GetText()
assert(initial:find("Best zone now:",1,true) and initial:find("Tanaris",1,true),"fixture did not start with cached Tanaris advice")
level=51
f:UpdateLiveLevelAdvice()
assert(f.buildFeedback:GetText()=="" and w.result==before and rewardReads==scans,"stale best-zone advice was painted after the level changed")
level=50;map=1423
f:UpdateLiveLevelAdvice()
assert(f.buildFeedback:GetText()=="" and w.result==before and rewardReads==scans,"stale best-zone advice was painted after leaving the chart")
map=1446;f:UpdateLiveLevelAdvice()
assert(f.buildFeedback:GetText()==initial)
level=60
f:UpdateLiveLevelAdvice()
assert(f.buildFeedback:GetText()=="" and w.result==before and writes==0 and C_Map.GetUserWaypoint()==pin,"reaching level cap left stale XP advice")
event("PLAYER_LEVEL_UP")
assert(w.result.level==60 and f.nextQuest==8366,"refresh at cap dropped held work")
print("PASS live advice does not show a stale zone or level, does not force a recensus, and keeps the held quest")
