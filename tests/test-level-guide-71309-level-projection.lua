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




local map,level,build,now,ceiling=1446,50,"71309",143482,147500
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
local function control(parent,label)
 for _,o in ipairs(frames) do
  if o.parent==parent and o:IsShown() and o.caption and o.caption:GetText()==label then return o end
 end
end
local function browseAreaControl()
 click(assert(control(p,"Browse area"),"selected rank preview lost its Browse area control"))
end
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
browseAreaControl()
if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
assert(w.renderedPlaceID=="zone:1446" and w.rewardSummary.availableXP==8034)
assert(not w.heroXP:GetText():find("level 51",1,true) and not w.heroXP:GetText():find("1.0 levels",1,true),
 "ordinary Tanaris Browse used estimated XP to cross a level the verified payout cannot reach")
now=147400;ceiling=147600
event("PLAYER_XP_UPDATE","player")
assert(w.heroXP:GetText():find("reaches level 51; later thresholds unknown",1,true)
 and not w.heroXP:GetText():find("Est. 1.0 levels",1,true),
 "ordinary Browse projected progress on an unverified future XP curve")
ceiling=147500;now=143483;event("PLAYER_XP_UPDATE","player")
assert(w.heroXP:GetText():find("(level 51)",1,true))
now=143482;event("PLAYER_XP_UPDATE","player")
click(w.batchTab)
click(f.bestAreas);click(assert(area("zone:1446")).preview)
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
build="71310";event("PLAYER_XP_UPDATE","player")
exact("est. reaches level 51; later thresholds unknown")
build="71309";event("PLAYER_XP_UPDATE","player");exact("(level 51)")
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
local later
for _,q in ipairs(one.quests)do if q.id==8365 then later=q end end
assert(later and later.confirmed and later.waitingForSpace=="batch"
 and AT.GetLevelGuideActionText(later):find("Later pickup",1,true),
 "a capacity-limited offer is planned later, not hidden or presented as unavailable in-game")
-- Reproduce the actual badge flow: the lower Collect quest survives the
-- filter without magically gaining the unfiltered batch's XP budget.
browseAreaControl()
local function badge(kind)
 for _,b in ipairs(w.badges)do if b.key==kind then return b end end
end
click(badge("kill"))
assert(w.heroAction:GetText():find("ready to pick up",1,true))
click(badge("collect"))
assert(w.heroAction:GetText():find("use the open slot",1,true),
 "filtering to a verified alternate pickup falsely says to free a slot")
local altRow
for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==8365 then altRow=r end end
assert(altRow)
click(altRow)
assert(w.heroAction:GetText():find("use the open slot",1,true)
 and not w.heroAction:GetText():find("Finish a quest",1,true))
assert(AT.SummarizeLevelGuideArea(one,one.quests,"forYou").availableXP==9800)
held={row(8366)};capacity=1;event("QUEST_LOG_UPDATE")
w.search:SetText("Tanaris")
altRow=nil
for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==8365 then altRow=r end end
click(assert(altRow))
assert(w.heroAction:GetText():find("Free a quest-log slot",1,true),"a truly full log must still say to free a slot")
capacity=nil;event("QUEST_LOG_UPDATE")
assert(w.heroAction:GetText():find("space is unknown",1,true),"unreadable capacity must remain distinct from full or open")
held={};capacity=1;event("QUEST_LOG_UPDATE")
w.search:SetText("");click(badge("collect"));click(w.batchTab)
capacity=2;event("QUEST_LOG_UPDATE")
one=assert(browseArea());firstBatch=AT.SummarizeLevelGuideArea(one,one.quests,"forYou")
assert(one.available==2 and firstBatch.starts==2 and firstBatch.availableXP==11500)
held,offers[1446],capacity=previousHeld,previousOffers,1
rewards[8365],rewards[8366]=nil,4017
event("QUEST_LOG_UPDATE")
local tanarisBand=AT.LevelGuideZoneRanges[1446]
AT.LevelGuideZoneRanges[1446]=nil;event("QUEST_LOG_UPDATE")
if not f.areaPicker:IsShown() then click(f.bestAreas) end;areas();click(assert(area("zone:1446")).preview)
summary("Level band unavailable")
AT.LevelGuideZoneRanges[1446]=tanarisBand
-- The known Zul'Farrak band is distinct from its outdoor starter's band.
p:Hide();f:Update();click(f.dungeon)
capacity=25
offers[1446]={{questID=2768,isQuestStart=true,startMapID=1446}}
rewards[2768]=6400;event("QUEST_LOG_UPDATE")
click(f.bestAreas);areas()
r=assert(area("dungeon:zul'farrak"));local projectedPickup=r.item;click(r.preview)
summary("Levels 44-54")
summary("From 6400 verified quest XP")
assert(projectedPickup.counts.pick_up==1 and projectedPickup.counts.turn_in==0 and projectedPickup.verified==6400)
assert(not p.areaProgress:GetText():find("ready XP",1,true),
 "a confirmed but unaccepted pickup must not advertise its reward as ready")
-- Actual zone/quest records near cap. XP quantities are explicit simulated
-- native API inputs, not claimed historical player observations.
map,level,ceiling,now=1423,59,209800,209700
held={row(5206,true),row(6024,false)};offers={};capacity=25
rewards={[5206]=4125,[6024]=2050}
event("PLAYER_LEVEL_UP");areas()
r=assert(area("zone:1423"));assert(r.item.verified==6175)
click(r.preview)
assert(summary("Levels 53-60"))
summary("From 6175 verified quest XP: est. reaches level 60 (cap)")
assert(not p.areaProgress:GetText():find("level 61",1,true))
-- The visible Top Zones screen starts from verified active work, not raw
-- counts. Preview is passive. No dungeon or recorded-only zone leaks in.
if w.rankTab then assert(not w.tabs.forYou);click(w.rankTab) else f:ShowTopZones() end;assert(f:IsTopZonesShown())
local top=assert(area("zone:1423"))
assert(top.name:GetText():find("#1",1,true) and top.detail:GetText():find("2 steps",1,true)
 and top.detail:GetText():find("6175 XP",1,true))
click(top.preview);summary("6175 verified quest XP")
for _,entry in ipairs(p.rows) do if entry:IsShown() then assert(entry.item.id==5206 or entry.item.id==6024) end end
f:ShowJourney();assert(not f:IsTopZonesShown() and f:IsShown())
f:ShowTopZones()
do
 local sample={}
 local function z(i,x,n,lo,hi,kind)
  local r={id=i,name="Region "..i,kind=kind or "zone",verified=x,estimated=0,score=n,lo=lo,hi=hi,rows={}}
  for j=1,n do r.rows[j]=j end
  sample[#sample+1]=r;return r
 end
 z(1,1000,3,35,45);z(2,1000,3,50,55);z(3,800,2,35,45);z(4,700,2,35,45)
 z(5,600,1,35,45);z(6,500,1,35,45);z(7,999999,8,35,45,"dungeon");z(8,999999,0,35,45)
 local order=AT.RankJourneyLevelingZones(sample,40)
 assert(#order==5 and order[1].id==1 and order[2].id==2 and order[5].id==5)
 assert(AT.RankJourneyLevelingZones(sample,53)[1].id==2)
 sample[6].verified=12000
 assert(AT.RankJourneyLevelingZones(sample,40)[1].id==6)
 sample[6].rows={};assert(AT.RankJourneyLevelingZones(sample,40)[1].id==1)
 assert(#AT.RankJourneyLevelingZones({},40)==0 and #AT.RankJourneyLevelingZones(sample,60)==0)
end
print("PASS Top Zones ranked comparison 1-5, verified Tanaris/EPL source gating, level change, XP and count reaction, map pin preserved")
level,now,ceiling=60,0,0;event("PLAYER_LEVEL_UP")
assert(p.hint:GetText():find("Level cap",1,true) and not p.areaProgress:IsShown() and not p.rows[1]:IsShown())
-- At the live cap, the real ready #5206 stays in Browse, but a stale
-- positive reward and fallback for #6024 must not look earnable.
rewards[6024]=0
click(w.batchTab);click(f.browseCurrent)
if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
w.search:SetText("Eastern Plaguelands")
event("QUEST_LOG_UPDATE")
local function browseReward(q)
 for _,row in ipairs(w.quests) do if row:IsShown() and row.record and row.record.id==q then return row end end
end
local ready,heldRow=assert(browseReward(5206)),assert(browseReward(6024))
assert(ready.record.held and ready.record.status=="Turn in" and heldRow.record.status=="In log")
assert(not ready.record.exactXP and not ready.detail:GetText():find("4125 XP",1,true),
 "at level 60 a stale positive reward appears as earnable on the real ready quest row")
assert(not heldRow.record.estimatedXP and not heldRow.detail:GetText():find("Est. ",1,true),
 "at level 60 a missing live amount was shown as a positive estimate")
click(ready)
assert(w.selectedQuest==5206 and ready:IsShown() and C_Map.GetUserWaypoint()==pin and writes==0)
assert(C_Map.GetUserWaypoint()==pin and C_SuperTrack.GetSuperTrackedQuestID()==8366 and writes==0)
print("PASS Best Areas level band and actionable verified-only projection: native progress updates, near-cap boundary, incomplete/unmatched/restricted thresholds, estimated and waiting excluded, zero routing writes")

-- No-work Journey offers a generic Browse zone button. If the player
-- crosses a map boundary before the next scan, the button should use the
-- live zone, not the zone its text has never named.
AT.ToggleLevelGuide();AT.char={}
map,level,held,offers=1446,50,{},{}
AT.ToggleLevelGuide();click(w.batchTab)
assert(f.browseCurrent:IsShown())
assert(w.result.currentMap==1446)
map=1423
click(f.browseCurrent)
assert(w.mode=="zones" and w.renderedPlaceID=="zone:1423" and w.heroName:GetText()=="Eastern Plaguelands",
 "Browse zone used the departed Tanaris census instead of the live Eastern Plaguelands")
click(w.batchTab);assert(f.browseCurrent:IsShown())
map=nil
click(f.browseCurrent)
assert(f:IsShown() and not f.browseCurrent:IsShown(),"unreadable current chart opened a stale zone")
assert(writes==0)
print("PASS live no-work Browse zone follows a verified chart change and fails closed on a cold chart")
-- Actual Best Areas click after travel, before the game dispatches its
-- outdoor boundary event. Both quest log rows remain independently held.
do
 AT.ToggleLevelGuide();AT.char={}
 map,level,held,offers=1446,55,{row(8366),row(6024)},{}
 rewards={[8366]=1700,[6024]=2050}
 C_QuestLog.IsQuestTrivial=function()return false end
 C_QuestLog.ReadyForTurnIn=function()return false end
 AT.ToggleLevelGuide();click(w.batchTab)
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
 AT.ToggleLevelGuide();click(w.batchTab);click(f.bestAreas)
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