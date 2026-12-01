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




local map,level,guid=1446,50,"Player-123-5190"
local held,offers,rewards,objectives={}, {}, {}, {}
local available, writes, native, pin, mapQueries, artRenders=25,0,0,nil,0,0
local pending={}
C_Timer={After=function(delay,fn)pending[#pending+1]={delay,fn}end}
local function flush()
 local cycles=0
 while #pending>0 do
  local now=pending;pending={}
  for _,v in ipairs(now)do v[2]() end
  cycles=cycles+1;assert(cycles<10,"unexpected timer recursion")
 end
end
function UnitLevel()return level end
function UnitRace()return "Dwarf","Dwarf",3 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitFactionGroup()return "Alliance" end
function UnitGUID()return guid end
function IsInInstance()return false end
function IsIndoors()return false end
function UnitXP()return 126000 end
function UnitXPMax()return 147500 end
function GetBuildInfo()return "1.60.1","71139" end
local SIM_ZF_MAP=50001 -- stand-in discovered by the simulated native map API; not a claimed real chart ID
local maps={[1446]={name="Tanaris",mapType=3},[1449]={name="Un'Goro Crater",mapType=3},
 [SIM_ZF_MAP]={name="Zul'Farrak",mapType=4,parentMapID=1446}}
C_Map.GetBestMapForUnit=function()return map end
C_Map.GetMapInfo=function(i)return maps[i] end
C_Map.GetMapChildrenInfo=function(i,kind)
 if i==1414 and kind==4 then return {{name="Zul'Farrak",mapID=SIM_ZF_MAP}} end
 return {}
end
C_Map.GetMapArtLayers=function(m)return {{layerWidth=512,layerHeight=256,tileWidth=256,tileHeight=256,minScale=1,maxScale=1}} end
C_Map.GetMapArtLayerTextures=function(m)return {m*10,m*10+1} end
C_Map.GetMapWorldSize=function()return 3500,3000 end
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return native end,SetSuperTrackedQuestID=function()writes=writes+1 end}
AcceptQuest=function()writes=writes+1 end
C_QuestLog={
 IsQuestFlaggedCompleted=function()return false end, -- deliberately stale after native turn-in event
 IsOnQuest=function(id)for _,r in ipairs(held)do if r.questID==id then return true end end;return false end,
 GetNumQuestLogEntries=function()return #held,#held end,
 GetMaxNumQuestsCanAccept=function()return available end,
 GetInfo=function(i)return held[i] end,
 GetQuestRewardXP=function(q)return rewards[q] end,
 GetQuestUiMapID=function()return 1446 end,
 GetQuestsOnMap=function(m)mapQueries=mapQueries+1;return offers[m] or {} end,
 GetNextWaypointForMap=function(id,m)if C_QuestLog.IsOnQuest(id) and m==1446 then return .74,.45 end end,
 GetQuestObjectives=function(id)return objectives[id] end,
 AddQuestWatch=function()writes=writes+1 end,
}
AT.db={enabled=true,questHUDEnabled=true}
AT.HasPriorityWaypoint=function()return pin~=nil end
AT.GetQuestHUDManualFocus=function()return 0 end
AT.GetWalkingNavigationID=function()return native,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1 end
for _,s in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","LevelGuide"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local LEAD,NEXT,HELD,OLD=95748,95770,604,213
map,level=1434,40
maps[1434]={name="Stranglethorn Vale",mapType=3}
function UnitRace()return "Orc","Orc",2 end
function UnitFactionGroup()return "Horde" end
C_QuestLog.GetQuestUiMapID=function()return 1434 end
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==HELD and m==1434 then return .3,.83 end end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end -- stale native history controlled by actual turn-in event
local pinBefore={uiMapID=1434,position={GetXY=function()return .33,.45 end}}
pin=pinBefore;native=HELD
AT.GetQuestHUDManualFocus=function()return HELD end
AT.GetWalkingNavigationID=function()return -1,"waypoint" end
assert(AT.NQTDB.RecordedStartPrerequisites[NEXT][1]==LEAD)
local function entry(id,complete)
 local d=assert(AT.ForeverLevelGuideQuests[id])
 return {questID=id,title=d[9],level=d[2],isComplete=complete}
end
local function offer(id)
 local g=assert(AT.LevelGuideQuestGivers[id][1]);assert(g[1]==1434)
 return {questID=id,isQuestStart=true,startMapID=g[1],x=g[2],y=g[3],questGiverName=g[6]}
end
local atGiver=false
GossipFrame={IsShown=function()return atGiver end}
function UnitName(u)if u=="npc" and atGiver then return "Kin'weelay" end end
C_GossipInfo={GetAvailableQuests=function()
 return {{questID=NEXT,title="Locating the Lost City",questLevel=40}}
end}
local function progress(n)
 objectives[HELD]={
  {type="monster",npcID=1563,numRequired=10,numFulfilled=n,finished=false,text=("Bloodsail Swashbuckler slain: %d/10"):format(n)},
  {type="item",itemID=3920,numRequired=1,numFulfilled=0,finished=false,text="Bloodsail Charts: 0/1"},
  {type="item",itemID=3921,numRequired=1,numFulfilled=0,finished=false,text="Bloodsail Orders: 0/1"}}
end
local w,f,area
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"expected a visible Journey button")
 b.scripts.OnClick(b,"LeftButton")
end
local function event(e,a,b)
 assert(w.events[e]);w.scripts.OnEvent(w,e,a,b);flush()
end
local function row(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info.id==q then return r end end
end
local function saved()return assert(AT.char.levelGuideBatchPilotRecords[guid])end
local function noWrites()
 assert(writes==0 and pin==pinBefore and native==HELD)
end
available=2 -- unchanged cap across progression; old ready item and held work occupy both at start
held={entry(LEAD,1),entry(HELD,false)};offers[1434]={offer(OLD)}
progress(0)
rewards[LEAD],rewards[HELD],rewards[OLD],rewards[NEXT]=4400,7200,3600,6500 -- simulated native reward API, not published awards
local normalQuestCount=C_QuestLog.GetNumQuestLogEntries
C_QuestLog.GetNumQuestLogEntries=function()return #held,1 end -- cold login, no accepted ledger
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;area=f.areaPicker
assert(f.nextQuest==LEAD and row(OLD).info.status=="waiting_for_space" and not row(NEXT))
assert(row(HELD).record.kills==10 and row(HELD).record.exactXP==7200)
C_QuestLog.GetNumQuestLogEntries=normalQuestCount
click(f.start);local initial=saved()
assert(#initial.ids==3)
held={entry(HELD,false)};event("QUEST_TURNED_IN",LEAD)
assert(row(LEAD).info.status=="turned_in" and f.nextQuest==HELD and row(OLD).info.status=="pick_up")
-- Scroll row still advertises a pickup when its last live offer disappears.
local staleOld=row(OLD)
assert(staleOld.map:IsShown() and staleOld.info.status=="pick_up")
offers[1434]={};requests=false;openToMap=nil
click(staleOld.map)
assert(not openToMap and not requests,"a stale ordinary pickup Map opened an unverified giver")
offers[1434]={offer(OLD)};event("QUEST_LOG_UPDATE")
click(row(OLD).map)
assert(openToMap==1434,"returning exact native offer restores the Map action")
requests=false;openToMap=nil
level=41;progress(9);rewards[HELD]=6900;event("PLAYER_LEVEL_UP",41);event("QUEST_LOG_UPDATE")
assert(w.result.level==41 and row(HELD).record.kills==1 and row(HELD).record.exactXP==6900)
assert(not row(NEXT) and saved()==initial)
atGiver=true;event("GOSSIP_SHOW")
assert(not row(NEXT) and f.nextQuest==HELD and saved()==initial,
 "a newly eligible chain starter must not automatically rewrite the saved plan")
click(f.strategy);click(f.strategy);assert(f.strategy.caption:GetText()=="Plan: XP")
click(f.start);assert(f.nextQuest==HELD and #saved().ids==4 and row(NEXT) and row(OLD))
assert(row(LEAD).info.status=="turned_in" and not row(LEAD).info.actionable,"same-zone Rebuild preserves the completed step without re-ranking it")
-- Existing Best Areas has the same source rows and correctly schedules just
-- one pickup. Journey must not pass through the second as ready.
click(f.bestAreas)
local z
for _,r in ipairs(area.rows)do if r:IsShown() and r.item and r.item.map==1434 then z=r.item end end
assert(z)
local pickups,scheduled=0
for _,q in ipairs(z.rows)do if q.action=="pick_up" then pickups=pickups+1;scheduled=q end end
assert(pickups==1 and scheduled.id==NEXT and scheduled.xp==6500 and scheduled.xpConfidence=="verified")
for _,o in ipairs(frames)do
 if o.parent==area and o.caption and o.caption:GetText()=="Journey" then click(o);break end
end
assert(not area:IsShown())
assert(row(NEXT).info.status=="pick_up" and row(NEXT).info.actionable)
local old=row(OLD)
assert(old.info.status=="waiting_for_space" and not old.info.actionable,
 "known remaining slot is double booked: Journey retains a second pickup despite the ranker blocking it ("..old.info.status..")")
assert(not old.track:IsShown() and old.map:IsShown())
-- The player can still choose another known pickup by skipping the current
-- reservation; this is planning, not a restriction on WoW's own quest log.
click(row(NEXT).skip)
assert(row(NEXT).info.status=="skipped" and row(OLD).info.status=="pick_up")
click(row(NEXT).skip)
assert(row(NEXT).info.status=="pick_up" and row(OLD).info.status=="waiting_for_space")
local before=mapQueries
event("SUPER_TRACKING_CHANGED")
assert(mapQueries==before and f.nextQuest==HELD)
held={entry(HELD,false),entry(NEXT,false)};atGiver=false;event("QUEST_ACCEPTED",2,NEXT)
assert(row(NEXT).info.status=="objectives" and row(OLD).info.status=="waiting_for_space")
noWrites()
print("PASS actual Stranglethorn chain and lvl40→41 held progress/XP: one slot schedules one ranked ready pickup; separate held, skip, read-only, accepted phases")

-- The exact visible quest rows have caught up, but the aggregate can lag
-- behind the rows. These already occupied slots must not be offered twice.
local nativeCount=C_QuestLog.GetNumQuestLogEntries
C_QuestLog.GetNumQuestLogEntries=function()return #held,1 end
event("QUEST_LOG_UPDATE")
assert(row(OLD).info.status=="waiting_for_space" and not row(OLD).track:IsShown(),
 "stale native aggregate reopened an occupied slot despite two exact log rows")
held={entry(HELD,false)};event("QUEST_LOG_UPDATE")
assert(row(OLD).info.status=="pick_up","a genuinely freed slot must permit the existing pickup")
C_QuestLog.GetNumQuestLogEntries=nativeCount
held={entry(HELD,false),entry(NEXT,false)};event("QUEST_LOG_UPDATE")
noWrites()
print("PASS exact logged occupants override stale aggregate without preventing genuinely freed slots")
-- The live client can disable an already held quest without removing it
-- from the log. Preserve the saved row, never suggest or track it.
local disabled
C_QuestLog.IsQuestDisabledForSession=function(q)return q==disabled end
disabled=HELD;event("QUEST_LOG_UPDATE")
assert(row(HELD) and row(HELD).info.status=="ineligible" and not row(HELD).track:IsShown()
 and f.nextQuest~=HELD,"disabled held quest remained actionable in saved Journey")
disabled=nil;event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="objectives","clearing the session block should restore the saved objective")
noWrites()
print("PASS session-disabled held Journey quest pauses and resumes on native refresh")
held={entry(HELD,1),entry(NEXT,false)};disabled=HELD;event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="ineligible" and f.nextQuest~=HELD and not row(HELD).track:IsShown(),
 "ready-for-turn-in must not override an explicit session block")
disabled=nil;event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="turn_in")
noWrites()

-- Real Journey button still shows an objective until the coalesced redraw.
-- Its click must not run the different turn-in action discovered on refresh.
local calls,last=0,nil
AT.GetLevelGuideJourneyTrackState=function()return "available" end
AT.TrackLevelGuideJourneyStep=function(q,stage)calls=calls+1;last=stage;return true end
held={entry(HELD,false),entry(NEXT,false)};event("QUEST_LOG_UPDATE")
local button=row(HELD).track
assert(button:IsShown() and row(HELD).info.status=="objectives")
held[1]=entry(HELD,1)
click(button)
assert(calls==0 and row(HELD).info.status=="turn_in",
 "stale objective Track performed the newly discovered turn-in action")
click(row(HELD).track)
assert(calls==1 and last=="turn_in","fresh explicit click must still track the turn-in")
noWrites()
print("PASS Journey Track requires a fresh click when the quest action changes")

-- Header Track has the same phase boundary in the inverse direction.
assert(f.nextQuest==HELD and f.trackNext:IsShown())
held[1]=entry(HELD,false)
click(f.trackNext)
assert(calls==1 and f.nextStatus=="objectives")
click(f.trackNext);assert(calls==2 and last=="objectives")
-- Map is passive, but old objective/turn-in buttons must not open a
-- different destination before the new quest action has been rendered.
local function staleMap(button,newComplete,expected)
 assert(button:IsShown())
 openToMap=nil;requests=false;held[1]=entry(HELD,newComplete)
 click(button)
 assert(not openToMap and not requests and row(HELD).info.status==expected,
  "a stale Journey Map opened a changed action")
end
staleMap(row(HELD).map,1,"turn_in")
staleMap(row(HELD).map,false,"objectives")
AT.GetLevelGuideJourneyTrackState=function()return "other" end
event("QUEST_LOG_UPDATE")
click(row(NEXT).skip);click(row(OLD).skip)
assert(f.nextQuest==HELD);staleMap(f.mapNext,1,"turn_in")
staleMap(f.mapNext,false,"objectives")
noWrites()
print("PASS Journey row/header Map refuses both stale phase directions; header Track refreshes and stays explicit")
AT.GetLevelGuideJourneyTrackState=function()return "available" end
event("QUEST_LOG_UPDATE")
held[1]=entry(HELD,1);click(f.trackNext)
assert(calls==2 and f.nextStatus=="turn_in")
held[1]=entry(HELD,false);click(row(HELD).track)
assert(calls==2 and row(HELD).info.status=="objectives")
click(row(HELD).track)
assert(calls==3 and last=="objectives")
noWrites()
-- A native readiness answer in the numeric form used by the compatibility
-- path is sufficient even when the log row has no completion field yet.
held[1]=entry(HELD,nil)
local nativeReady=C_QuestLog.ReadyForTurnIn
local readiness=1
C_QuestLog.ReadyForTurnIn=function(q) if q==HELD then return readiness end end
event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="turn_in","numeric native readiness was ignored when ranking a held quest")
readiness=0;event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="objectives","numeric false cannot promote a held quest")
readiness=1;disabled=HELD;event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="ineligible","readiness must not override a disabled quest")
disabled=nil;C_QuestLog.ReadyForTurnIn=nativeReady
noWrites()
print("PASS held Journey moves to turn-in for a numeric native readiness result, without choosing an action")
-- A consumed/removed objective item can make a ready collection quest
-- incomplete while QuestHUD still exposes its previous completed row.
AT.GetLevelGuideQuestLog=function() return {[HELD]={title="cached",complete=true}} end
held[1]=entry(HELD,false)
C_QuestLog.ReadyForTurnIn=function(q) if q==HELD then return false end end
AT.IsQuestReadyForTurnIn=function(q) if q==HELD then return false end end
event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="objectives","a cached HUD completion overrides both current native negatives")
held[1]=entry(HELD,1);event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="turn_in","a current positive log row must restore turn-in")
noWrites()
print("PASS native row replaces stale cached HUD completion when a quest loses readiness")
held[1]=entry(HELD,nil);event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="turn_in","an unavailable log field is not evidence against cached readiness")
held[1]=entry(HELD,0)
C_QuestLog.ReadyForTurnIn=function(q) if q==HELD then return true end end
event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="turn_in","live native readiness can precede the log row")
C_QuestLog.ReadyForTurnIn=function(q) if q==HELD then return 0 end end
event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="objectives","numeric negative log state must retire stale cached readiness")
noWrites()
-- The native hidden bit is authoritative even while the HUD model lags.
held[1]=entry(HELD,1);held[1].isHidden=true
event("QUEST_LOG_UPDATE")
assert(not row(HELD) or row(HELD).info.status=="unavailable" or row(HELD).info.status=="ineligible",
 "a hidden native quest leaked back into Journey as active work via the cached HUD")
assert(f.nextQuest~=HELD,"a hidden quest must not be the active recommendation")
held[1].isHidden=false;event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="turn_in","a visible quest must return to its real phase")
noWrites()
local retainedHistory=saved()
held[1].isHidden=true
event("QUEST_TURNED_IN",HELD) -- client still exposes the old hidden row
assert(w.result.hiddenQuestIDs[HELD],"fixture did not preserve the stale native hidden row")
assert(row(HELD) and row(HELD).info.status=="turned_in" and not row(HELD).info.actionable,
 "the hidden native row overrode exact same-character turn-in")
assert(not row(HELD).track:IsShown() and not row(HELD).map:IsShown() and f.nextQuest~=HELD)
event("QUEST_LOG_UPDATE")
assert(row(HELD).info.status=="turned_in" and saved()==retainedHistory)
noWrites()
print("PASS verified turn-in beats stale hidden row without reviving active work or changing plan")
