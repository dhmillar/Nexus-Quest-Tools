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




local map,level,side=1411,1,"Horde"
local offers,held,done,rewards,objectives={}, {}, {}, {}, {}
local writes,mapReads=0,0
function UnitLevel()return level end
function UnitRace()return "Orc","Orc",2 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitFactionGroup()return side end
function UnitGUID()return "Player-51-5220" end
function GetBuildInfo()return "1.60.1","71139" end
function UnitXPMax()local t=AT.NQTDB.GuideLevelXP;return t[level] end
function UnitXP()return level==9 and UnitXPMax()-900 or 0 end
function IsInInstance()return false end
function IsIndoors()return false end
function AcceptQuest()writes=writes+1 end
C_Map.GetBestMapForUnit=function()return map end
C_Map.GetMapInfo=function(m)
 if m==1411 then return {mapType=3,name="Durotar"} end
 if m==1413 then return {mapType=3,name="The Barrens"} end
end
C_Map.GetMapWorldSize=function()return 4500,4500 end
C_Map.HasUserWaypoint=function()return false end
C_Map.GetUserWaypoint=function()return nil end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return 0 end,SetSuperTrackedQuestID=function()writes=writes+1 end}
C_QuestLog={
 IsQuestFlaggedCompleted=function(q)return done[q]==true end,
 IsOnQuest=function(id)for _,q in ipairs(held)do if q.questID==id then return true end end;return false end,
 GetNumQuestLogEntries=function()return #held,#held end,
 GetMaxNumQuests=function()return 25 end,
 GetInfo=function(i)return held[i] end,
 GetQuestsOnMap=function(m)mapReads=mapReads+1;return offers[m] or {} end,
 GetQuestObjectives=function(q)return objectives[q] end,
 GetQuestRewardXP=function(q)return rewards[q] end,
 AddQuestWatch=function()writes=writes+1 end,
}
AT.db={enabled=true,questHUDEnabled=true}
AT.HasPriorityWaypoint=function()return false end
AT.GetQuestHUDManualFocus=function()return 0 end
AT.GetWalkingNavigationID=function()return 0 end
AT.FocusQuestFromWorldMap=function()writes=writes+1 end
for _,s in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","LevelGuide"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local KILL,LOOT,LOCK=788,789,6394
local R1,R2,R3=869,871,844
local function offer(q,m)
 local ref=assert(AT.LevelGuideQuestGivers[q][1])
 assert(ref[1]==m and ref[4]==2)
 return {questID=q,isQuestStart=true,startMapID=m,x=ref[2],y=ref[3],questGiverName=ref[6]}
end
local function record(q)local d=AT.ForeverLevelGuideQuests[q];return {questID=q,title=d[9],level=d[2]}end
local function click(o)assert(o and o:IsShown() and o.scripts.OnClick,"missing enabled control");o.scripts.OnClick(o,"LeftButton")end
offers[1411]={offer(KILL,1411),offer(LOCK,1411)}
offers[1413]={offer(R1,1413),offer(R2,1413),offer(R3,1413)}
rewards={[KILL]=180,[LOOT]=260,[LOCK]=300,[R1]=680,[R3]=720} -- simulated native payouts, not claims of live XP
AT.ToggleLevelGuide()
local w=assert(env.NQTLevelGuide);local f=assert(w.batchView);local p=assert(f.areaPicker)
local function event(e,id)w.scripts.OnEvent(w,e,id)end
local function row(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==q then return r end end
end
local function area(id)
 for _,r in ipairs(p.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
local function go(label)
 for _,o in ipairs(frames)do
  if o.parent==p and o:IsShown() and o.caption and o.caption:GetText()==label then click(o);return end
 end
end
local function actionable(p,id)
 for _,q in ipairs(p.rows or {})do if q.id==id and q.actionable then return q end end
end
local NEAR,STARTER="zone:1413","zone:1411"
-- Actual first-open level-one starter. The real map POI and required level
-- win; profile narration is a lead, not a newly offered quest.
assert(f.nextQuest==KILL and row(KILL).info.status=="pick_up" and not row(LOCK))
assert(row(LOOT) and row(LOOT).info.status=="unknown" and not row(LOOT).track:IsShown())
click(f.bestAreas);local a=assert(area(STARTER))
assert(a.item.verified==180 and #a.item.rows==1 and a.detail:GetText():find("180 XP",1,true))
local nearby=area(NEAR)
assert(not nearby or not actionable(nearby.item,R1),"nearby zone's documented minimum level applies")
click(a.preview);assert(p.areaProgress:GetText():find("Levels 1-10",1,true))
go("All areas");go("Journey")
-- Both actual authored steps are currently held, not hard prerequisites.
-- One player has almost finished the second while still at zero on the first.
level=4;offers[1411]={}
held={record(KILL),record(LOOT)}
objectives[KILL]={{type="monster",npcID=3098,numRequired=10,numFulfilled=0,finished=false}}
objectives[LOOT]={{type="item",itemID=4862,numRequired=10,numFulfilled=9,finished=false}}
event("QUEST_LOG_UPDATE")
assert(f.nextQuest==KILL and f.strategy.caption:GetText()=="Plan: Balanced")
assert(row(LOOT).record.work<row(KILL).record.work and row(LOOT).record.exactXP>row(KILL).record.exactXP)

-- The standalone course must resume the chosen real next action without
-- creating a Journey or taking ownership of navigation.
do
 local function reloadPreview()
  AT.ToggleLevelGuide()
  assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
  AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;p=f.areaPicker
 end
 local owner=UnitGUID
 local player=owner("player")
 local untouched=writes
 click(f.dungeon)
 click(f.strategy)
 assert(f.strategy.caption:GetText()=="Plan: Quick" and f.nextQuest==LOOT and not AT.char.levelGuideBatchPilotRecords)
 reloadPreview()
 assert(f.strategy.caption:GetText()=="Plan: Quick" and f.nextQuest==LOOT and not AT.char.levelGuideBatchPilotRecords,
  "explicit preview strategy reset after reload and switched the real Durotar next action")
 assert(f.dungeon.caption:GetText()=="Dungeons: on")
 click(f.strategy);reloadPreview()
 assert(f.strategy.caption:GetText()=="Plan: XP" and f.nextQuest==LOOT and not AT.char.levelGuideBatchPilotRecords)
 UnitGUID=function()return "Player-51-7462" end
 reloadPreview()
 assert(f.strategy.caption:GetText()=="Plan: Balanced" and f.nextQuest==KILL and f.dungeon.caption:GetText()=="Dungeons: off")
 UnitGUID=owner
 reloadPreview()
 assert(f.strategy.caption:GetText()=="Plan: XP" and f.nextQuest==LOOT and f.dungeon.caption:GetText()=="Dungeons: on")
 local old=assert(AT.GuidedBatchModel.Create(player,"legacy-course",1411,{KILL,LOOT},false,"balanced"))
 AT.char.levelGuideBatchPilotRecords={[player]=assert(AT.GuidedBatchModel.Save(old))}
 reloadPreview()
 assert(f.strategy.caption:GetText()=="Plan: Balanced" and f.resume:IsShown() and not f.nextQuest
  and f.dungeon.caption:GetText()=="Dungeons: off","a new preview preference must not override a saved course")
 assert(AT.char.levelGuideBatchPilotRecords[player].strategy=="balanced")
 click(f.finish);reloadPreview()
 assert(f.strategy.caption:GetText()=="Plan: XP" and f.nextQuest==LOOT
  and not AT.char.levelGuideBatchPilotRecords[player] and not AT.GetLevelGuideRoutePoint() and writes==untouched)
 click(f.strategy);click(f.dungeon);reloadPreview()
 assert(f.strategy.caption:GetText()=="Plan: Balanced" and f.nextQuest==KILL and f.dungeon.caption:GetText()=="Dungeons: off")
end

click(f.start)
click(f.strategy);local quick=f.nextQuest
click(f.strategy);local xp=f.nextQuest
assert(f.strategy.caption:GetText()=="Plan: XP")
held[1].isComplete=1;event("QUEST_LOG_UPDATE")
assert(f.nextQuest==KILL and row(KILL).info.status=="turn_in","a real turn-in still wins across effort choices")
-- Move near the end of the starter band. Gold-colored XP and estimated XP
-- are distinct and only verified ready XP drives the level projection.
held={};done[KILL],done[LOOT]=true,true
event("QUEST_TURNED_IN",KILL);event("QUEST_TURNED_IN",LOOT)
level=8;event("PLAYER_LEVEL_UP")
click(f.bestAreas);nearby=area(NEAR)
assert(not nearby or not actionable(nearby.item,R1))
level=9;event("PLAYER_LEVEL_UP")
nearby=assert(area(NEAR))
assert(nearby.item.verified==680 and nearby.item.estimated>0
 and actionable(nearby.item,R1) and actionable(nearby.item,R2) and not actionable(nearby.item,R3))
local before=mapReads;event("SUPER_TRACKING_CHANGED");assert(mapReads==before)
click(nearby.preview)
local note=p.areaProgress:GetText()
assert(note:find("Levels 10-25",1,true) and note:find("680 verified ready XP",1,true)
 and not note:find("(level 10)",1,true),"nearby band isn't the same as access; estimated XP cannot complete the level")
assert(area(R1).detail:GetText():find("680 XP",1,true) and area(R2).detail:GetText():find("estimated XP",1,true))
click(area(R1).browse)
assert(w.renderedPlaceID==NEAR and w.result.currentMap==1411 and w.mode=="zones" and writes==0)
local oldKind
for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==R1 then oldKind=r.record.kind end end
assert(oldKind,"fixture requires the actual recommended Barrens quest")
local staleKind
for _,badge in ipairs(w.badges)do
 if badge:IsShown() and badge.key~=oldKind then click(badge);staleKind=badge.key;break end
end
assert(staleKind and w.questKind==staleKind)
-- The player's own change of location leaves the old plan by design until
-- they choose to rebuild. At level ten one more exact offer becomes eligible.
map=1413;level=10;event("ZONE_CHANGED_NEW_AREA")
AT.ToggleLevelGuide();AT.ToggleLevelGuide()
assert(w.result.currentMap==1413 and f:IsShown() and f.nextQuest==nil and f.start:IsShown())
click(f.start)
assert(f.nextQuest and row(R1) and row(R2) and row(R3))
assert(AT.char.levelGuideBatchPilotRecords["Player-51-5220"].map==1413 and writes==0)
print(("MEASURE Durotar authored profile: Balanced=%d Quick=%s XP=%s, expected effort/XP winner %d"):
 format(KILL,tostring(quick),tostring(xp),LOOT))
assert(quick==LOOT and xp==LOOT,"explicit Quick/XP strategy must outrank authored preview order among verified same-phase steps")
print("PASS actual starter 1-10, min-level gated nearby Barrens, honest verified/estimated XP, no map/pin writes, and explicit strategy in authored profile")

-- Browse track control stays visible until the coalesced quest redraw.
-- An exact native completion must not route the player back to the starter.
click(f.bestAreas)
if not area(R1) then
 local _,current=next(p.rows)
 for _,o in ipairs(frames)do
  if o.parent==p and o.caption and o.caption:GetText()=="All areas" and o:IsShown() then click(o);break end
 end
 click(assert(area(NEAR)).preview)
end
go("Browse area")
local function browseQuest(id)
 for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
local visible=assert(browseQuest(R1),"recommendation lost its exact quest to a prior objective filter");assert(visible.waypoint:IsShown() and w.questKind==nil)
assert(not AT.GetLevelGuideRoutePoint())
done[R1]=true
click(visible.waypoint)
assert(not AT.GetLevelGuideRoutePoint() and writes==0,
 "stale Browse Track sent the player to the starter of an already completed quest")
done[R1]=nil;event("QUEST_LOG_UPDATE")
visible=assert(browseQuest(R1))
local blocked
C_QuestLog.IsQuestDisabledForSession=function(q)return q==R1 and blocked==true end
blocked=true;click(visible.waypoint)
assert(not AT.GetLevelGuideRoutePoint() and writes==0,"now-disabled offer still had an active starter route")
blocked=false;event("QUEST_LOG_UPDATE")
AT.char.levelGuideTurnIns=AT.char.levelGuideTurnIns or {}
AT.char.levelGuideTurnIns[R1]=true
click(assert(browseQuest(R1)).waypoint)
assert(not AT.GetLevelGuideRoutePoint(),"a witnessed turn-in must block a lagging native false")
AT.char.levelGuideTurnIns[R1]=nil
InCombatLockdown=function()return true end
click(assert(browseQuest(R1)).waypoint)
assert(not AT.GetLevelGuideRoutePoint() and writes==0)
InCombatLockdown=function()return false end
click(assert(browseQuest(R1)).waypoint)
assert(AT.GetLevelGuideRoutePoint()==R1,"valid starter still allows explicit Browse tracking")
print("PASS stale Browse Track refuses completed/disabled starters and still permits the explicit eligible route")

-- A quest may be visible only on the player's current outdoor microchart,
-- with no duplicate record in parent-zone POIs. Use familiar Barrens
-- quest/giver data; fixture's microchart ID stands in for client map art.
-- A native log row is exact evidence even if QUEST_ACCEPTED was not
-- delivered to this session. Do not retire the route for another ID.
do
 local savedHeld=held
 held={record(R2)};event("QUEST_LOG_UPDATE")
 assert(AT.GetLevelGuideRoutePoint()==R1 and writes==0)
 local getPin,hasPin=C_Map.GetUserWaypoint,C_Map.HasUserWaypoint
 local foreign={uiMapID=1413,position={GetXY=function()return .27,.36 end}}
 C_Map.GetUserWaypoint=function()return foreign end
 C_Map.HasUserWaypoint=function()return true end
 AT.ToggleLevelGuide();assert(not w:IsShown())
 held={record(R1),record(R2)};event("QUEST_LOG_UPDATE")
 assert(not AT.GetLevelGuideRoutePoint() and C_Map.GetUserWaypoint()==foreign and writes==0,
  "a now-held Barrens starter still owns the old nonnative Browse pickup route")
 C_Map.GetUserWaypoint,C_Map.HasUserWaypoint=getPin,hasPin
 held=savedHeld;event("QUEST_LOG_UPDATE")
 AT.ToggleLevelGuide();assert(w:IsShown())
end
AT.ToggleLevelGuide();AT.char={}
function UnitGUID()return "Player-51-5221" end
local CHILD=50077
local mapInfo=C_Map.GetMapInfo
C_Map.GetMapInfo=function(m)
 if m==CHILD then return {mapType=5,parentMapID=1413,name="Barrens microchart"} end
 return mapInfo(m)
end
map,level,side=CHILD,10,"Horde"
offers[1413]={};offers[CHILD]={{questID=R1,isQuestStart=true,startMapID=CHILD,x=.02,y=.98}}
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;p=f.areaPicker
assert(w.result.currentMap==1413 and f.nextQuest==R1 and row(R1).info.status=="pick_up",
 "live starter on a child chart was omitted from its parent zone and Journey")
assert(row(R1).record.giver.map==1413 and row(R1).record.giver.x~=.02,
 "child-chart coordinates must never be reinterpreted on the parent map")
click(f.bestAreas);if not area(NEAR) then go("All areas") end
local childArea=assert(area(NEAR))
assert(childArea.item.counts.pick_up==1 and childArea.item.verified==680)
go("Journey")
level=8;event("PLAYER_LEVEL_UP");assert(not f.nextQuest)
level=10;event("PLAYER_LEVEL_UP");assert(f.nextQuest==R1)
C_QuestLog.IsQuestDisabledForSession=function(q)return q==R1 and side=="Alliance" end
side="Alliance";event("UNIT_FACTION","player");assert(not f.nextQuest)
side="Horde";done[R1]=true;event("QUEST_LOG_UPDATE");assert(not f.nextQuest)
done[R1]=nil;event("QUEST_LOG_UPDATE");assert(f.nextQuest==R1)
offers[CHILD][1].startMapID=1411;event("QUEST_POI_UPDATE");assert(not f.nextQuest)
assert(not AT.GetLevelGuideRoutePoint() and writes==0)
print("PASS exact current microchart starter counts in the parent zone without leaking faction, completion or child coordinates")

-- A character's completed higher-XP quest and its genuine lower-XP
-- neighbor can both linger on today's native offer map. Cold completion
-- channels may briefly disagree without undoing exact nonrepeatable history.
AT.ToggleLevelGuide();AT.char={}
local player="Player-51-5222"
function UnitGUID()return player end
map,level,side=1413,10,"Horde"
offers[CHILD]={}
offers[1413]={offer(R1,1413),offer(R2,1413)}
rewards[R1],rewards[R2]=4800,400
local nativeComplete={R1}
C_QuestLog.GetAllCompletedQuestIDs=function()return nativeComplete end
C_QuestLog.IsRepeatableQuest=function(q)if q==R1 then return false end end
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;p=f.areaPicker
assert(f.nextQuest==R2 and not row(R1))
GossipFrame={IsShown=function()return true end}
local giver=AT.LevelGuideQuestGivers[R1][1][6]
UnitName=function(unit)if unit=="npc" then return giver end end
C_GossipInfo={GetAvailableQuests=function()
 local d=AT.ForeverLevelGuideQuests[R1]
 return {{questID=R1,title=d[9],questLevel=d[2],isIgnored=false,isTrivial=false}}
end}
event("GOSSIP_SHOW")
assert(f.nextQuest==R2 and not row(R1),"a live positive completion beats even a new dialog")
nativeComplete={}
event("QUEST_LOG_UPDATE")
assert(f.nextQuest==R2 and not row(R1),
 "stale brighter offer resurrected a completed nonrepeatable quest and displaced the real pickup")
GossipFrame=nil;event("GOSSIP_CLOSED")
assert(f.nextQuest==R2 and not row(R1),"closing stale gossip must not erase the completion witness")
local availableForYou
for _,a in ipairs(AT.FilterLevelGuide(w.result,"forYou","",1,60))do if a.id==NEAR then availableForYou=a end end
assert(availableForYou and availableForYou.available==1 and availableForYou.exactXP==400)
GossipFrame={IsShown=function()return true end};event("GOSSIP_SHOW")
assert(f.nextQuest==R1 and row(R1),"a newly opened exact NPC list must override an older session witness")
GossipFrame=nil;event("GOSSIP_CLOSED")
assert(f.nextQuest==R1,"fresh contradictory evidence must retire the old witness after closing")
player="Player-51-5223";event("QUEST_LOG_UPDATE")
assert(row(R1) and f.nextQuest==R1,"a genuinely uncompleted new character inherited someone else's history")
assert(not AT.GetLevelGuideRoutePoint() and writes==0)
print("PASS a stale high-XP Barrens offer cannot resurrect completed nonrepeatable work or crowd out a live pickup")

-- The signed quest race mask can be neutral despite this exact witnessed
-- Barrens giver being Horde-only. A lingering map pin is not strong
-- enough to recommend the known wrong-faction NPC.
AT.ToggleLevelGuide();AT.char={}
function UnitGUID()return "Player-51-5224" end
function UnitRace()return "Human","Human",1 end
side,map,level="Alliance",1413,10
C_QuestLog.IsQuestDisabledForSession=function()return false end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
offers[1413]={offer(R1,1413)}
assert(AT.ForeverLevelGuideQuests[R1][5]=="ffffffffffffffff" and AT.LevelGuideQuestGivers[R1][1][4]==2)
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;p=f.areaPicker
assert(not f.nextQuest and not row(R1),
 "an exact opposing-faction giver still drove a recommended pickup on a neutral quest mask")
-- A real directly visible NPC offer is stronger than an old cached point.
GossipFrame={IsShown=function()return true end}
local directName=AT.LevelGuideQuestGivers[R1][1][6]
UnitName=function(unit)if unit=="npc" then return directName end end
C_GossipInfo={GetAvailableQuests=function()
 local d=AT.ForeverLevelGuideQuests[R1]
 return {{questID=R1,title=d[9],questLevel=d[2],isIgnored=false,isTrivial=false}}
end}
event("GOSSIP_SHOW")
assert(f.nextQuest==R1 and row(R1).info.status=="pick_up")
GossipFrame=nil;event("GOSSIP_CLOSED");assert(not f.nextQuest)
function UnitRace()return "Orc","Orc",2 end
side="Horde";event("UNIT_FACTION","player")
assert(f.nextQuest==R1 and row(R1).info.status=="pick_up")
assert(not AT.GetLevelGuideRoutePoint() and writes==0)
print("PASS exact wrong-faction map giver remains unranked; fresh direct and correct-side offers still work")
