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
local A,B,ZF=8366,8365,2768
local function row(id)
 local d=AT.ForeverLevelGuideQuests[id]
 return {questID=id,title=d[9],level=d[2]}
end
local function offered(id)
 local d=assert(AT.LevelGuideQuestGivers[id][1])
 assert(d[1]==1446)
 return {questID=id,isQuestStart=true,startMapID=d[1],x=d[2],y=d[3],questGiverName=d[6]}
end
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"missing live button")
 b.scripts.OnClick(b,"LeftButton")
end
offers[1446]={offered(A),offered(B)}
rewards[A]=AT.NQTDB.GuideMeasuredQuestXP[A][50]
rewards[B]=AT.NQTDB.GuideMeasuredQuestXP[B][50]
rewards[ZF]=6400 -- simulated native reward, not an observed payout
local w,f,ap
local function bind()
 w=assert(env.NQTLevelGuide);f=assert(w.batchView);ap=assert(f.areaPicker)
end
local function event(e,id,second)w.scripts.OnEvent(w,e,id,second)end
local function rowView(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==q then return r end end
end
local function area(id)
 for _,r in ipairs(ap.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
AT.ToggleLevelGuide();bind()
local chartCount=mapQueries
assert(chartCount>40)
assert(f.nextQuest==A and rowView(B).info.status=="pick_up" and f.trackNext:IsShown())
click(f.start)
assert(AT.char.levelGuideBatchPilotRecords[guid].ids[1]==A and #AT.char.levelGuideBatchPilotRecords[guid].ids==2)
AT.ToggleLevelGuide()
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
AT.ToggleLevelGuide();bind()
assert(f.resume:IsShown() and f.nextQuest==nil)
click(f.resume)
assert(f.nextQuest==A and rowView(A).info.status=="pick_up")
-- Pending map pin and native focus events should refresh user controls
-- without another complete guide census (collect stats, assert at end).
local before=mapQueries
pin={uiMapID=1446,position={GetXY=function()return .63,.33 end}}
native=47
event("USER_WAYPOINT_UPDATED");event("SUPER_TRACKING_CHANGED");event("SUPER_TRACKING_CHANGED")
flush();assert(not f.trackNext:IsShown())
pin=nil;native=0
event("USER_WAYPOINT_UPDATED");event("SUPER_TRACKING_CHANGED")
flush();assert(f.trackNext:IsShown())
local navigationQueries=mapQueries-before
-- Native acceptance may precede its readable log row. While the native
-- map still returns the former pickup pin, the old physical button must
-- never recreate the giver route and Rebuild must retain the saved task.
local talking=true
GossipFrame={IsShown=function()return talking end}
C_GossipInfo={GetAvailableQuests=function()
 return {{questID=A,title="Southsea Shakedown",questLevel=45}}
end}
function UnitName(u)if talking and u=="npc" then return "Security Chief Bilgewhizzle" end end
event("GOSSIP_SHOW");flush()
assert(AT.LevelGuideQuestGivers[A][1][5]==7882 and rowView(A).record.giver.name=="Security Chief Bilgewhizzle")
local beforeAcceptance=rowView(A).record
local staleTrack=rowView(A).track
assert(staleTrack:IsShown());click(staleTrack)
assert(AT.GetLevelGuideRoutePoint()==A and writes==0,"explicit local Track must create only NQT's own route")
talking=false;event("GOSSIP_CLOSED");event("QUEST_ACCEPTED",A)
assert(AT.GetLevelGuideRoutePoint()==nil and #held==0,"event clears old route before enumeration catches up")
local synchronous=mapQueries
staleTrack.scripts.OnClick(staleTrack,"LeftButton")
assert(AT.GetLevelGuideRoutePoint()==nil,"a stale clickable pickup must not recreate the giver route after native acceptance")
assert(not AT.ViewLevelGuideJourneyStep(beforeAcceptance,"pick_up"),"stale Map cannot direct to the pre-acceptance giver")
flush()
assert(mapQueries-synchronous==chartCount,"click plus pending quest events must not scan the same map census twice")
assert(f.nextQuest==B and rowView(A).info.status=="unknown" and not rowView(A).track:IsShown())
local originalPin={uiMapID=1446,position={GetXY=function()return .54,.45 end}}
pin=originalPin;event("USER_WAYPOINT_UPDATED");event("QUEST_POI_UPDATE")
synchronous=mapQueries
click(f.start);flush()
local rebuilt=AT.char.levelGuideBatchPilotRecords[guid]
assert(#rebuilt.ids==2 and rebuilt.ids[1]==B and rebuilt.ids[2]==A and rebuilt.map==1446,
 "Rebuild must retain only the already-saved transitioning quest, not remove it or spend a pickup slot")
assert(rowView(A).info.status=="unknown" and not rowView(A).track:IsShown() and f.nextQuest==B)
assert(mapQueries-synchronous==chartCount and pin==originalPin and writes==0,
 "fresh Rebuild consumes coalesced evidence without changing user pins")
pin=nil;event("USER_WAYPOINT_UPDATED");flush()
-- The normal lifecycle after a saved reload, through coalesced real events.
held={row(A)};offers[1446]={offered(B)}
local function kills(n,done)
 return {{type="monster",npcID=7855,numRequired=10,numFulfilled=n,text=("Southsea Pirate slain: %d/10"):format(n),finished=done}}
end
objectives[A]=kills(0,false)
talking=true;event("GOSSIP_SHOW");event("QUEST_LOG_UPDATE");flush()
assert(f.nextQuest==A and rowView(A).info.status=="objectives" and not rowView(A).record.giver,
 "the real held row restores objectives; still-open stale gossip must not attach a historical giver")
assert(not AT.ViewLevelGuideJourneyStep(beforeAcceptance,"pick_up") and not AT.TrackLevelGuideGiver(beforeAcceptance,true),
 "archived pickup records cannot bypass current held identity after the accept witness retires")
talking=false;event("GOSSIP_CLOSED");flush()
-- Confirmed ordinary abandonment can precede both the log row and
-- IsOnQuest updating. The old row and old map controls must retire now.
local abandoned=rowView(A).record
offers[1446]={offered(A),offered(B)};event("QUEST_REMOVED",A);flush()
assert(rowView(A).info.status~="objectives" and not rowView(A).track:IsShown(),
 "an abandoned quest returned through its stale confirmed native log row")
assert(not AT.ViewLevelGuideJourneyStep(abandoned,"objectives") and AT.GetLevelGuideRoutePoint()==nil)
held={};event("QUEST_LOG_UPDATE",A);flush()
assert(rowView(A).info.status=="pick_up" and rowView(A).track:IsShown(),
 "real abandon makes the new native offer actionable again")
event("QUEST_ACCEPTED",1,A) -- older event form with log row index, then quest ID
assert(not AT.TrackLevelGuideGiver(beforeAcceptance,true),"legacy signal invalidates exactly its quest, not the log row index")
held={row(A)};offers[1446]={offered(B)}
objectives[A]=kills(9,false);event("QUEST_WATCH_UPDATE",A);flush()
assert(rowView(A).record.kills==1 and rowView(A).info.status=="objectives")
held[1].isComplete=1;objectives[A]=kills(10,true)
event("QUEST_LOG_UPDATE");flush()
assert(f.nextQuest==A and rowView(A).info.status=="turn_in")
held={};event("QUEST_TURNED_IN",A);event("QUEST_LOG_UPDATE");flush()
assert(rowView(A).info.status=="turned_in" and f.nextQuest==B and rowView(B).info.status=="pick_up")
assert(AT.char.levelGuideTurnIns[A]==true)
-- A navigation redraw queued first must be upgraded by stronger actual
-- quest data; the map offer is withdrawn during the same event burst.
before=mapQueries
event("SUPER_TRACKING_CHANGED")
offers[1446]={};event("QUEST_POI_UPDATE");flush()
local escalatedQueries=mapQueries-before
assert(f.nextQuest==nil and rowView(B).info.status=="unknown" and escalatedQueries==chartCount)
offers[1446]={offered(B)}
-- Force refresh (party size) replaces, not duplicates, an already scheduled
-- catalog scan while retaining the updated group-dependent work.
before=mapQueries
event("QUEST_LOG_UPDATE")
click(w.partyChoice);click(w.group[2]);flush()
local forcedQueries=mapQueries-before
assert(f.nextQuest==B and w.partyChoice.caption:GetText()=="2 players")
-- Another zone activates a genuine remote dungeon preview. Only the
-- outdoor Gadgetzan map offers it; the simulated dungeon chart stays cold.
map=1449;offers[1446][2]=offered(ZF)
event("ZONE_CHANGED_NEW_AREA");flush()
assert(w.result.currentMap==1449 and f.nextQuest==nil and rowView(B).info.status=="unknown")
click(f.dungeon);click(f.bestAreas)
local zr=assert(area("dungeon:zul'farrak"))
assert(zr.item.verified==6400 and zr.item.rows[1].offerPlaceName=="Tanaris")
click(zr.preview)
assert(assert(area(ZF)).detail:GetText():find("Starts in Tanaris",1,true))
assert(ap.areaProgress:GetText():find("Levels 44-54",1,true))
-- Manual browse paints the intended destination once, even with real
-- changed search and level fields triggering the edit-box hooks.
w.search:SetText("other");w.low:SetText("18");w.high:SetText("34")
local set=w.heroName.SetText
function w.heroName:SetText(v)artRenders=artRenders+1;set(self,v)end
local browse=assert(area(ZF)).browse
click(browse)
assert(w.mode=="dungeons" and w.renderedPlaceID=="dungeon:zul'farrak" and w.result.currentMap==1449)
assert(w.heroName:GetText():find("Zul'Farrak",1,true) and not f:IsShown())
assert(writes==0 and not pin and native==0 and AT.char.levelGuideBatchPilotRecords[guid].map==1446)
print(("MEASURE .519 cross-map fixture: %d native map reads per census; nav-only %d; escalated %d; forced %d; Browse paints %d"):
 format(chartCount,navigationQueries,escalatedQueries,forcedQueries,artRenders))
assert(navigationQueries==0,"pin/supertrack dirties route controls, not the entire map/quest census")
assert(forcedQueries==chartCount,"force refresh must replace rather than duplicate a pending census")
assert(artRenders==1,"one cross-map Browse click should paint once, not refresh per filter")
-- Preserve the native dungeon chart when a held quest has no exact outdoor
-- objective point; the entrance/default leveling region isn't its map pin.
C_QuestLog.GetNextWaypointForMap=function() end
held={row(ZF)};offers={}
event("QUEST_LOG_UPDATE");flush()
w.inQuestLog:SetChecked(false);click(w.inQuestLog)
local zfRow
for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==ZF then zfRow=r;break end end
click(zfRow)
assert(w.mapButton.map==SIM_ZF_MAP and not w.art.destination and not w.art.pin:IsShown())
click(w.mapButton);assert(openToMap==SIM_ZF_MAP and writes==0)
assert(zfRow.waypoint:IsShown() and zfRow.record.status=="In log" and zfRow.heldTrack=="available")
local ready=false
C_QuestLog.ReadyForTurnIn=function(q)return q==ZF and ready end
local focusCalls=0
AT.FocusQuestFromWorldMap=function(q)
 assert(q==ZF);focusCalls=focusCalls+1
 return true
end
ready=true;held[1].isComplete=1 -- before the queued native Quest Log update
click(zfRow.waypoint)
assert(focusCalls==0 and zfRow.record.status=="Turn in",
 "old held objective Track focused the newly ready dungeon quest before showing its turn-in phase")
assert(w.selectedQuest==ZF and not pin and native==0 and writes==0)
click(zfRow.waypoint)
assert(focusCalls==1,"explicit click on refreshed turn-in must still reach native focus")
ready=false;held[1].isComplete=false
click(zfRow.waypoint)
assert(focusCalls==1 and zfRow.record.status=="In log",
 "old turn-in Track focused the current objective before showing the phase reset")
click(zfRow.waypoint)
assert(focusCalls==2 and not pin and native==0 and writes==0)
print("PASS held Browse Track revalidates both native phase directions without implicitly focusing a changed action")
print("PASS multi-zone saved lifecycle, actual pickup/accept race, same-zone Rebuild, abandon/reoffer, native pin ownership, read-only dungeon preview and coalescing")

;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7861",1449,50
 held,offers,available={}, {[1446]={offered(ZF)}},25
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=ZF end
 C_QuestLog.IsQuestTrivial=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 local livePin={uiMapID=1449,position={GetXY=function()return .42,.43 end}}
 pin,openToMap=livePin,nil
 AT.ToggleLevelGuide();bind();flush()
 assert(not f.previewNextArea:IsShown(),"a remote dungeon pickup requires Dungeons opt-in")
 click(f.dungeon)
 assert(f.previewNextArea:IsShown() and f.nextAreaCandidate.id=="dungeon:zul'farrak",
  "remote verified Zul'Farrak pickup from Tanaris is missing in fresh Un'Goro Journey")
 assert(f.nextAreaCandidate.pickupMap==1446 and f.nextAreaCandidate.pickupName=="Tanaris",
  "the next step goes to Tanaris for pickup rather than into the dungeon")
 offers={};click(f.previewNextArea)
 assert(not f.previewNextArea:IsShown() and not ap:IsShown(),"withdrawn remote POI cannot open the old preview")
 offers={[1446]={offered(ZF)}};available=0;event("QUEST_LOG_UPDATE");flush()
 assert(not f.previewNextArea:IsShown(),"full log cannot recommend a dungeon pickup")
 available=nil;event("QUEST_LOG_UPDATE");flush()
 assert(not f.previewNextArea:IsShown(),"unknown space cannot recommend a dungeon pickup")
 available=25;event("QUEST_LOG_UPDATE");flush()
 click(f.dungeon);assert(not f.previewNextArea:IsShown(),"explicit dungeon opt-out must remove next-area recommendation")
 click(f.dungeon);assert(f.previewNextArea:IsShown())
 level=39;event("PLAYER_LEVEL_UP",39);flush()
 assert(not f.previewNextArea:IsShown(),"below exact level requirement cannot rank the offered dungeon quest")
 level=50;event("PLAYER_LEVEL_UP",50);flush()
 C_QuestLog.IsQuestDisabledForSession=function(q)return q==ZF end
 event("QUEST_LOG_UPDATE");flush()
 assert(not f.previewNextArea:IsShown(),"native restriction must still suppress remote eligibility")
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 event("QUEST_LOG_UPDATE");flush();click(f.previewNextArea)
 assert(ap:IsShown() and not ap.planHere:IsShown() and not openToMap)
 local p=assert(area(ZF))
 assert(p.detail:GetText():find("Starts in Tanaris",1,true) and p.map:IsShown() and p.chart==1446)
 click(p.map)
 assert(openToMap==1446,"an explicit Map click previews only the verified outdoor starter chart")
 openToMap=nil
 print("PASS fresh opt-in Journey surfaces verified remote Zul'Farrak starter in Tanaris, no auto navigation or saved plan")
 assert(pin==livePin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 map=1434;maps[1434]={name="Stranglethorn Vale",mapType=3}
 event("ZONE_CHANGED_NEW_AREA");flush()
 assert(ap:IsShown() and not ap.planHere:IsShown(),"a different outdoor chart cannot arm the plan")
 map=1446;event("ZONE_CHANGED_NEW_AREA");flush()
 assert(ap:IsShown() and ap.planHere:IsShown() and not AT.char.levelGuideBatchPilotRecords,
  "arrived at exact remote dungeon pickup but preview never offered Plan here")
 held={row(ZF)};click(ap.planHere)
 assert(not AT.char.levelGuideBatchPilotRecords and not ap.planHere:IsShown(),
  "an already accepted native objective cannot consume stale pickup consent")
 held={};event("QUEST_LOG_UPDATE");flush()
 assert(ap.planHere:IsShown())
 offers={};click(ap.planHere)
 assert(not AT.char.levelGuideBatchPilotRecords and not ap.planHere:IsShown(),
  "withdrawn starter cannot create a saved plan at arrival")
 offers={[1446]={offered(ZF),offered(A)}}
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=ZF and q~=A end
 event("QUEST_LOG_UPDATE");flush()
 assert(ap.planHere:IsShown())
 click(ap.planHere)
 local plan=assert(AT.char.levelGuideBatchPilotRecords[guid])
 assert(plan.map==1446 and plan.dungeons and #plan.ids==1 and plan.ids[1]==ZF,
  "explicit dungeon Plan here must keep only the proven previewed quest, not new unrelated local work")
 assert(pin==livePin and writes==0 and not openToMap)
 print("PASS exact arrived dungeon pickup Plan here uses only previewed action, rejects withdrawal and preserves navigation")

end)()

;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7881",1446,50
 held,offers,available={}, {[1446]={offered(A)}},25
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=A end
 C_QuestLog.IsQuestTrivial=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.GetLogIndexForQuestID=function(q)for i,r in ipairs(held) do if r.questID==q then return i end end end
 C_QuestLog.GetNextWaypointForMap=function(q,m)if q==A and m==1446 and C_QuestLog.IsOnQuest(q) then return .72,.45 end end
 C_QuestLog.ReadyForTurnIn=function()return false end
 local livePin={uiMapID=1446,position={GetXY=function()return .42,.43 end}}
 pin,openToMap=livePin,nil
 AT.ToggleLevelGuide();bind();flush()
 assert(f.nextQuest==A and f.nextStatus=="pick_up","the prior phase must be an actually offered pickup")
 local scans=mapQueries
 click(f.bestAreas)
 assert(area("zone:1446") and mapQueries==scans,"unchanged pickup must not cause a new map census")
 f:ShowJourney()
 local getIndex=C_QuestLog.GetLogIndexForQuestID
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==A then return 1 end return getIndex(q) end
 held={row(B)}
 click(f.bestAreas)
 assert(mapQueries==scans,"a contradictory indexed row cannot trigger a new census")
 f:ShowJourney()
 C_QuestLog.GetLogIndexForQuestID=getIndex
 held={};offers={}
 C_QuestLog.IsQuestDisabledForSession=function(q)return q==A end
 click(f.bestAreas)
 assert(not area("zone:1446") and mapQueries==scans,
  "withdrawn and native inactive pickup cannot become an objective or trigger a census")
 f:ShowJourney()
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 held={row(A)};held[1].isComplete=false
 click(f.bestAreas)
 local tanaris=area("zone:1446")
 assert(tanaris and tanaris.item.rows[1].id==A and tanaris.item.rows[1].action=="objective" and tanaris.item.rows[1].actionable,
  "new exact native held quest disappeared from Best Areas before QUEST_LOG_UPDATE")
 assert(mapQueries==scans+chartCount,"native acceptance should use one census")
 f:ShowJourney();click(f.bestAreas)
 assert(mapQueries==scans+chartCount,"settled held state must not cause a duplicate census")
 print("PASS Best Areas picks up newly held exact Tanaris objective without stale disappearance or idle census")
 do
  f:ShowJourney()
  held={};offers={};event("QUEST_LOG_UPDATE");flush()
  local prior=w.result
  event("USER_WAYPOINT_UPDATED")
  click(f.bestAreas)
  assert(w.result==prior,"navigation-only event cannot recensus Best Areas")
  flush();f:ShowJourney()
  offers={[1446]={offered(A)}}
  event("QUEST_POI_UPDATE")
  assert(w.result==prior,"fixture must retain the pending POI event")
  click(f.bestAreas)
  local card=area("zone:1446")
  assert(w.result~=prior and card and card.item.rows[1].id==A and card.item.rows[1].actionable,
   "Best Areas missed a confirmed Tanaris offer until after the pending map event")
  local resumed=w.result
  flush();assert(w.result==resumed,"Best Areas duplicated its coalesced census")
  assert(pin==livePin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 assert(pin==livePin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
end)()


;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7941",1446,50
 held,offers,available={}, {[1446]={offered(A)}},25
 local livePin={uiMapID=1446,position={GetXY=function()return .42,.43 end}}
 pin,openToMap=livePin,nil
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==A and #held>0 then return 1 end end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 objectives[A]={{text="Southsea Pirates slain: 0/10",type="monster",numFulfilled=0,numRequired=10,finished=false}}
 do
  local keepOffers=offers
  offers={}
  AT.ToggleLevelGuide();bind();flush()
  assert(not f.nextQuest,"fixture expects no old next action")
  click(w.tabs.zones)
  local prior=w.result
  held={row(A)};held[1].isComplete=false
  local old=C_QuestLog.IsOnQuest
  C_QuestLog.IsOnQuest=function()return nil end
  click(w.batchTab);assert(w.result==prior and not f.nextQuest,"unknown hold cannot unlock a quest")
  C_QuestLog.IsOnQuest=old
  local disabled,completed=C_QuestLog.IsQuestDisabledForSession,C_QuestLog.IsQuestFlaggedCompleted
  C_QuestLog.IsQuestDisabledForSession=function(q)return q==A end
  click(w.tabs.zones);click(w.batchTab);assert(w.result==prior and not f.nextQuest,"disabled hold cannot unlock a quest")
  C_QuestLog.IsQuestDisabledForSession=disabled
  C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==A or completed(q) end
  click(w.tabs.zones);click(w.batchTab);assert(w.result==prior and not f.nextQuest,"completed hold cannot unlock a quest")
  C_QuestLog.IsQuestFlaggedCompleted=completed
  held[1].isHidden=true
  click(w.tabs.zones);click(w.batchTab);assert(w.result==prior and not f.nextQuest,"hidden hold cannot unlock a quest")
  held[1].isHidden=false
  click(w.tabs.zones);click(w.batchTab)
  assert(w.result~=prior and f.nextQuest==A and f.nextStatus=="objectives",
   "Journey missed newly held local work before QUEST_ACCEPTED when no pickup had been displayed")
  local fresh=w.result
  click(w.tabs.zones);click(w.batchTab);assert(w.result==fresh)
  assert(pin==livePin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
  AT.ToggleLevelGuide();AT.char={}
  guid="Player-123-79AB";held={};offers=keepOffers
 end
 do
  -- An old remote hold leaves the log as a local quest enters. The
  -- total count stays the same, but the exact visible quest changes.
  local keepOffers,oldMap,oldCompleted=offers,C_QuestLog.GetQuestUiMapID,C_QuestLog.IsQuestFlaggedCompleted
  local REMOTE=83 -- Red Linen Goods, Elwynn (not a Tanaris objective)
  offers={};held={row(REMOTE)};held[1].isComplete=false
  C_QuestLog.GetQuestUiMapID=function(q)if q==REMOTE then return 1429 end return oldMap(q) end
  C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==REMOTE then return false end return oldCompleted(q) end
  AT.ToggleLevelGuide();bind();flush()
  assert(not f.nextQuest and w.result.listedQuestCount==1 and w.result.listedQuestIDs[REMOTE])
  click(w.tabs.zones)
  local prior=w.result
  held={row(A)};held[1].isComplete=false
  click(w.batchTab)
  assert(w.result~=prior and f.nextQuest==A and f.nextStatus=="objectives",
   "Journey ignored exact local Southsea Shakedown when the native log count stayed unchanged")
  local fresh=w.result
  click(w.tabs.zones);click(w.batchTab);assert(w.result==fresh)
  assert(pin==livePin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
  AT.ToggleLevelGuide();AT.char={}
  guid="Player-123-79AC";held={};offers=keepOffers
  C_QuestLog.GetQuestUiMapID,C_QuestLog.IsQuestFlaggedCompleted=oldMap,oldCompleted
 end
 AT.ToggleLevelGuide();bind();flush()
 assert(f.nextQuest==A and f.nextStatus=="pick_up")
 local function reopen()
  click(w.tabs.zones);click(w.batchTab)
 end
 local scans=mapQueries
 reopen()
 assert(mapQueries==scans,"stable displayed pickup cannot recensus")
 held={row(B)};held[1].isComplete=false
 reopen()
 assert(mapQueries==scans,"a wrong indexed native quest cannot resolve the displayed pickup")
 held={row(A)};held[1].isComplete=false;held[1].isHidden=true
 reopen()
 assert(mapQueries==scans,"a hidden row is not a visible new objective")
 held[1].isHidden=false
 C_QuestLog.IsQuestDisabledForSession=function(q)return q==A end
 reopen()
 assert(mapQueries==scans,"a native disabled row does not authorize a new objective")
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 held={};reopen()
 assert(f.nextStatus=="pick_up" and mapQueries==scans)
 held={row(A)};held[1].isComplete=false
 reopen()
 assert(f.nextQuest==A and f.nextStatus=="objectives" and f.detailBody:GetText():find("Southsea Pirates slain",1,true),
  "Journey shows the stale pickup explanation below its newly accepted exact objective")
 assert(mapQueries==scans+chartCount,"confirm the new detail with exactly one census")
 reopen()
 assert(mapQueries==scans+chartCount and f.detailBody:GetText():find("Southsea Pirates slain",1,true))
 assert(pin==livePin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 AT.ToggleLevelGuide();AT.char={}
 guid,level="Player-123-7942",50
 held={};AT.ToggleLevelGuide();bind();flush()
 assert(f.nextQuest==A and f.nextStatus=="pick_up")
 scans=mapQueries
 level=51;held={row(A)};held[1].isComplete=false
 reopen()
 assert(w.result.level==51 and f.nextStatus=="objectives" and mapQueries==scans+chartCount,
  "overlapping native acceptance and level changes must share one fresh census")
 assert(pin==livePin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 ;(function()
  assert(loadfile("NQT/QuestMobs.lua"))("NQT",AT)
  local oldCreature,oldLocale=C_CreatureInfo,GetLocale
  local name="Southsea Pirate"
  C_CreatureInfo={GetCreatureName=function(id)if id==7855 then return name end end}
  GetLocale=function()return "enUS" end
  local o={type="monster",npcID=7855,objectID=7855,objectiveID=383490,numRequired=10,numFulfilled=7,finished=false}
  objectives[A]={o}
  event("QUEST_LOG_UPDATE",A);flush()
  assert(f.nextQuest==A and f.detailBody:GetText():find("Southsea Pirate: 7/10",1,true),
   "exact native 7/10 was replaced by a generic check-the-log instruction")
  local rows,live=AT.GetLevelGuideObjectiveRows(A)
  assert(live and #rows==1 and rows[1].kind=="kill" and rows[1].npc==7855 and not rows[1].done and rows[1].text=="Southsea Pirate: 7/10")
  name="Pirate des mers du Sud";GetLocale=function()return "frFR" end
  event("QUEST_LOG_UPDATE",A);flush()
  assert(f.detailBody:GetText():find("Pirate des mers du Sud: 7/10",1,true),"use only the verified localized creature label")
  name=nil
  assert(not select(2,AT.GetLevelGuideObjectiveRows(A)),"do not invent a localized name when the native lookup is cold")
  name="Southsea Pirate";GetLocale=function()return "enUS" end
  o.text="Native objective wording"
  rows,live=AT.GetLevelGuideObjectiveRows(A)
  assert(live and rows[1].text==o.text)
  o.text=nil
  for _,bad in ipairs({{"npcID",7856},{"objectID",7856},{"numRequired",9},{"numFulfilled",11},{"numFulfilled",7.5},{"finished",true},{"type","event"}})do
   local k,v=unpack(bad);local original=o[k];o[k]=v
   assert(not select(2,AT.GetLevelGuideObjectiveRows(A)),"bad exact native combat witness: "..k)
   o[k]=original
  end
  local oldIndex=C_QuestLog.GetLogIndexForQuestID
  C_QuestLog.GetLogIndexForQuestID=function()return 2 end
  assert(not select(2,AT.GetLevelGuideObjectiveRows(A)),"wrong indexed held row must not claim live counts")
  C_QuestLog.GetLogIndexForQuestID=oldIndex
  held[1].isHidden=true
  assert(not select(2,AT.GetLevelGuideObjectiveRows(A)))
  held[1].isHidden=false
  local nativeRows=held
  local scriptID,credit=974,10541
  held={row(scriptID)};C_QuestLog.GetLogIndexForQuestID=function(id)if id==scriptID then return 1 end end
  C_CreatureInfo.GetCreatureName=function(id)if id==credit then return "Quest credit" end end
  objectives[scriptID]={{type="monster",npcID=credit,objectID=credit,objectiveID=380862,numRequired=1,numFulfilled=0,finished=false}}
  assert(AT.IsScriptedQuestObjective(scriptID,objectives[scriptID][1])==true)
  local discovery,discoveryLive=AT.GetLevelGuideObjectiveRows(scriptID)
  assert(not discoveryLive or discovery[1].kind=="other" and not discovery[1].npc,"Fire Plume Ridge discovery cannot become a fake kill")
  held=nativeRows;objectives[scriptID]=nil;C_QuestLog.GetLogIndexForQuestID=oldIndex
  C_CreatureInfo,GetLocale=oldCreature,oldLocale
  assert(pin==livePin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
  print("PASS typed textless Southsea Pirate live progress, locale, contradiction and scripted credit guards")
 end)()
 print("PASS same-chart Journey reconciles accepted #8366 details before the queued quest event")
end)()


;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7951",1446,51
 held={row(A)};held[1].isComplete=false;available=25
 local giver=assert(AT.LevelGuideQuestGivers[A][1]);assert(giver[5]==7882 and giver[6]=="Security Chief Bilgewhizzle")
 offers={[1446]={{questID=A,mapID=1446,x=giver[2],y=giver[3],isQuestStart=false,inProgress=false}}}
 local originalPin={uiMapID=1446,position={GetXY=function()return .42,.43 end}}
 pin,openToMap=originalPin,nil
 local signal=false
 C_QuestLog.ReadyForTurnIn=function(q)if q==A then return signal end end
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==A then return 1 end end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 local nativeWork={}
 for _,unit in ipairs({"Southsea Pirates","Southsea Freebooters","Southsea Dock Workers","Southsea Swashbucklers"}) do
  nativeWork[#nativeWork+1]={text=unit.." slain: 9/10",type="monster",numFulfilled=9,numRequired=10,finished=false}
 end
 objectives[A]=nativeWork
 AT.ToggleLevelGuide();bind();flush()
 assert(f.nextQuest==A and f.nextStatus=="objectives" and f.detailBody:GetText():find("9/10",1,true))
 local scans=mapQueries
 local function reopen()
  click(w.tabs.zones);click(w.batchTab)
 end
 local function noReady(reason)
  reopen()
  assert(f.nextStatus~="turn_in" and mapQueries==scans,reason)
 end
 noReady("native false cannot mark the objective ready")
 signal=0;noReady("native numeric false cannot mark the objective ready")
 signal=nil;noReady("native unknown cannot mark the objective ready")
 signal=1
 local index=C_QuestLog.GetLogIndexForQuestID
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==A then return 2 end end
 noReady("wrong native index cannot trigger a refresh")
 C_QuestLog.GetLogIndexForQuestID=index
 signal=false;reopen() -- restore the displayed incomplete quest
 held[1].isHidden=true;signal=1
 noReady("a hidden native row cannot be treated as a visible ready step")
 held[1].isHidden=false;signal=false;reopen()
 C_QuestLog.IsQuestDisabledForSession=function(q)return q==A end
 signal=1;noReady("a disabled ready signal is not an actionable turn-in")
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 signal=false;reopen()
 assert(f.nextQuest==A and f.nextStatus=="objectives" and mapQueries==scans)
 for _,o in ipairs(nativeWork) do o.numFulfilled,o.finished=10,true end
 signal=1;reopen()
 assert(f.nextQuest==A and f.nextStatus=="turn_in" and f.detailBody:GetText():find("Turn in",1,true),
  "Journey hides the newly ready hand-in until the queued quest event")
 assert(mapQueries==scans+chartCount,"native ready transition must share one ordinary census")
 reopen()
 assert(mapQueries==scans+chartCount and f.nextStatus=="turn_in","the settled held turn-in must not rescan")
 assert(pin==originalPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 assert(not f.heldHandoff and f.detailBody:GetText()=="Turn in this quest.",
  "readiness without verified recipient evidence cannot manufacture an exact handoff")
 do
  signal=false
  for _,o in ipairs(nativeWork) do o.numFulfilled,o.finished=9,false end
  event("QUEST_LOG_UPDATE",A);flush()
  local place
  for _,p in ipairs(w.result.places)do if p.id=="zone:1446" then place=p;break end end
  w.ShowJourneyAreaInBrowser(assert(place))
  local function zonePhase()
   for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==A then return r.record.status end end
  end
  local function zonesAgain()click(w.tabs.dungeons);click(w.tabs.zones)end
  local prior=w.result
  assert(zonePhase()=="In log")
  signal=nil;zonesAgain();assert(w.result==prior and zonePhase()=="In log")
  signal=1;held[1].isHidden=true;zonesAgain();assert(w.result==prior and zonePhase()=="In log")
  held[1].isHidden=false
  for _,o in ipairs(nativeWork) do o.numFulfilled,o.finished=10,true end
  zonesAgain()
  assert(w.result~=prior and zonePhase()=="Turn in",
    "Zones missed the exact Tanaris payout until the delayed quest event")
  local settled=w.result
  zonesAgain();assert(settled==w.result and zonePhase()=="Turn in")
  assert(pin==originalPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 map=1434;maps[1434]={name="Stranglethorn Vale",mapType=3}
 reopen()
 assert(w.result.currentMap==1434 and not f.heldHandoff and pin==originalPin and writes==0 and not openToMap,
  "the old Tanaris home chart cannot be treated as the player’s current hand-in location")
 print("PASS late exact native ready #8366 advances Journey without waiting for the queued event")
end)()


;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7971",1446,43
 held,offers,available={}, {[1446]={offered(ZF)}},25
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=ZF and q~=B end
 C_QuestLog.ReadyForTurnIn=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 local routePin={uiMapID=1446,position={GetXY=function()return .47,.45 end}}
 pin,openToMap=routePin,nil
 AT.ToggleLevelGuide();bind();flush()
 click(f.dungeon);assert(f.dungeon.caption:GetText()=="Dungeons: on")
 local zf="dungeon:zul'farrak"
 local selected
 for _,place in ipairs(w.result.places)do if place.id==zf then selected=place;break end end
 assert(selected and selected.lo==44 and selected.hi==54)
 w.ShowJourneyAreaInBrowser(selected)
 assert(w.renderedPlaceID==zf and w.heroFact:GetText():find("Outside level band",1,true))
 local function dungeons()
  click(w.tabs.dungeons)
  assert(w.renderedPlaceID==zf,"the manually selected dungeon must survive level and tab changes")
  return w.heroFact:GetText()
 end
 click(w.tabs.zones)
 local before=mapQueries
 level=44
 assert(dungeons():find("Recommended",1,true),
  "stale level hides the recommended Zul'Farrak run before the queued level event")
 assert(mapQueries==before+chartCount)
 before=mapQueries;click(w.tabs.zones)
 level=nil
 assert(dungeons():find("Recommended",1,true) and mapQueries==before,
  "unreadable native level must not discard real recommendation or trigger a census")
 level=44;click(w.tabs.zones);dungeons()
 assert(mapQueries==before,"same level must reuse the existing dungeon evidence")
 click(w.tabs.zones)
 level=45;available=1;held={row(B)};held[1].isComplete=false
 event("PLAYER_LEVEL_UP",45)
 assert(w.result.level==44,"overlap control requires an already queued older refresh")
 assert(not dungeons():find("Recommended",1,true),"full log cannot recommend a new dungeon pickup")
 assert(w.result.pickupCapacity=="full" and w.heroFact:GetText():find("waiting for space",1,true) and mapQueries==before+chartCount)
 flush()
 assert(mapQueries==before+chartCount,"Dungeons should consume the earlier queued level refresh")
 level=54;available=25;held={}
 event("PLAYER_LEVEL_UP",54);flush()
 assert(not w.heroFact:GetText():find("Outside level band",1,true))
 click(w.tabs.zones);before=mapQueries;level=55
 assert(dungeons():find("Outside level band",1,true) and mapQueries==before+chartCount,
  "leaving the live level band should retire recommendation but preserve the Dungeon tile")
 click(w.batchTab)
 assert(f.dungeon.caption:GetText()=="Dungeons: on" and pin==routePin and writes==0 and not openToMap
  and not AT.char.levelGuideBatchPilotRecords)
 print("PASS Dungeons uses live entry/exit levels around Zul'Farrak with no redundant refresh, plan or navigation change")
end)()


;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7981",1446,48
 held,offers,available={}, {[1446]={offered(ZF)}},25
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=ZF and q~=B end
 C_QuestLog.ReadyForTurnIn=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==ZF and #held>0 then return 1 end end
 local userPin={uiMapID=1446,position={GetXY=function()return .44,.45 end}}
 pin,openToMap=userPin,nil
 AT.ToggleLevelGuide();bind();flush()
 local zf,uld
 for _,p in ipairs(w.result.places) do
  if p.id=="dungeon:zul'farrak" then zf=p elseif p.id=="dungeon:uldaman" then uld=p end
 end
 assert(zf and uld)
 local function reopen()
  click(w.tabs.zones);click(w.tabs.dungeons)
 end
 local function contains(text)
  return w.heroFact:GetText():find(text,1,true)
 end
 w.ShowJourneyAreaInBrowser(uld)
 local reads=mapQueries
 held={row(ZF)};held[1].isComplete=false
 reopen()
 assert(w.renderedPlaceID==uld.id and mapQueries==reads and contains("0 in log"),
  "an accepted quest in an unrelated dungeon cannot refresh or steal the selected tile")
 held={};w.ShowJourneyAreaInBrowser(zf)
 assert(w.renderedPlaceID==zf.id and contains("0 in log") and contains("Recommended"))
 local function noRefresh(why)
  reopen()
  assert(w.renderedPlaceID==zf.id and mapQueries==reads and contains("0 in log"),why)
 end
 noRefresh("stable selected recommendation must not recensus")
 held={row(B)};held[1].isComplete=false
 noRefresh("a conflicting indexed row cannot prove the selected pickup accepted")
 held={row(ZF)};held[1].isComplete=false;held[1].isHeader=true
 noRefresh("a header cannot prove the selected pickup accepted")
 held[1].isHeader=false;held[1].isHidden=true
 noRefresh("a hidden row cannot prove visible dungeon work")
 held[1].isHidden=false
 C_QuestLog.IsQuestDisabledForSession=function(q)return q==ZF end
 noRefresh("disabled native eligibility cannot refresh the selected dungeon")
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 click(w.tabs.zones)
 local cached=w.result
 event("QUEST_LOG_UPDATE",ZF)
 assert(w.result==cached,"fixture requires the event to remain queued")
 click(w.tabs.dungeons)
 assert(w.renderedPlaceID==zf.id and contains("1 in log"),
  "actual newly accepted dungeon quest vanished from the selected tile's live in-log count")
 assert(mapQueries==reads+chartCount,"exact acceptance should cause one census")
 w.inQuestLog:SetChecked(false);click(w.inQuestLog)
 local found
 for _,r in ipairs(w.quests) do
  local q=r.record
  if r:IsShown() and q and q.id==ZF then found=q;break end
 end
 assert(found and found.held and found.status=="In log" and not w.selectedQuest,
  "the exact held Phase replaces the stale pickup without auto-selection")
 flush();reopen()
 assert(mapQueries==reads+chartCount and contains("1 in log"))
 assert(pin==userPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 held={};event("QUEST_LOG_UPDATE",ZF);flush()
 assert(contains("0 in log") and contains("Recommended"),"ordinary reoffer control must reset the selected pickup")
 click(w.tabs.zones);reads=mapQueries;level=49
 held={row(ZF)};held[1].isComplete=false
 event("PLAYER_LEVEL_UP",49);event("QUEST_LOG_UPDATE",ZF)
 click(w.tabs.dungeons);flush()
 assert(w.result.level==49 and contains("1 in log") and mapQueries==reads+chartCount,
  "overlapping exact acceptance and native level-up must use one census")
 assert(pin==userPin and writes==0 and not openToMap and w.renderedPlaceID==zf.id)
 print("PASS selected Dungeons refreshes exact newly held #2768 once, without changing other tiles, selection, plan or pin")
end)()


;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7991",1446,48
 held,offers,available={row(ZF)}, {},25
 held[1].isComplete=false
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=ZF and q~=B end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==ZF then return 1 end end
 local ready=false
 C_QuestLog.ReadyForTurnIn=function(q)if q==ZF then return ready end end
 local objective={text="Divino-matic Rod: 0/1",type="item",itemID=8548,numFulfilled=0,numRequired=1,finished=false}
 objectives[ZF]={objective}
 local heldPin={uiMapID=1446,position={GetXY=function()return .44,.45 end}}
 pin,openToMap=heldPin,nil
 AT.ToggleLevelGuide();bind();flush()
 local zf,other
 for _,p in ipairs(w.result.places)do
  if p.id=="dungeon:zul'farrak" then zf=p elseif p.id=="dungeon:uldaman" then other=p end
 end
 assert(zf and other)
 w.ShowJourneyAreaInBrowser(zf)
 if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
 local function phase()
  for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==ZF then return r.record.status end end
 end
 local function reopen()
  click(w.tabs.zones);click(w.tabs.dungeons)
 end
 assert(phase()=="In log")
 local scans=mapQueries
 local function hold(reason)
  reopen()
  assert(phase()=="In log" and w.renderedPlaceID==zf.id and mapQueries==scans,reason)
 end
 hold("false readiness cannot advance the held dungeon quest")
 ready=nil;hold("unknown readiness cannot advance the held dungeon quest")
 ready=0;hold("numeric false readiness cannot advance the held dungeon quest")
 objective.text,objective.numFulfilled,objective.finished="Divino-matic Rod: 1/1",1,true
 hold("a finished item alone cannot replace explicit native readiness")
 ready=1
 local index=C_QuestLog.GetLogIndexForQuestID
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==ZF then return 2 end end
 hold("wrong native index cannot fabricate a newly ready dungeon hand-in")
 C_QuestLog.GetLogIndexForQuestID=index
 held[1].isHidden=true;hold("hidden native identity cannot advance a visible dungeon row");held[1].isHidden=false
 C_QuestLog.IsQuestDisabledForSession=function(q)return q==ZF end
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==ZF then return 2 end end
 hold("disabled native quest with mismatched identity cannot advance to a hand-in")
 C_QuestLog.GetLogIndexForQuestID=index
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 w.ShowJourneyAreaInBrowser(other);reopen()
 assert(w.renderedPlaceID==other.id and mapQueries==scans and not phase(),
  "ready state in another dungeon cannot refresh or steal the chosen tile")
 w.ShowJourneyAreaInBrowser(zf)
 click(w.tabs.zones);event("QUEST_LOG_UPDATE",ZF)
 click(w.tabs.dungeons)
 assert(w.renderedPlaceID==zf.id and phase()=="Turn in",
  "the selected Dungeon still shows In log after native hand-in readiness")
 assert(mapQueries==scans+chartCount,"exact hand-in readiness should cause one census")
 flush();reopen()
 assert(mapQueries==scans+chartCount and phase()=="Turn in" and not w.browseQuest)
 assert(pin==heldPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 print("PASS selected Zul'Farrak refreshes verified Divino-matic Rod ready phase before queued repaint")
 -- Delayed native event: the rod was lost, and the client already
 -- says the held quest is incomplete. A missing signal is not a reversal.
 ready=nil;reopen();assert(phase()=="Turn in" and mapQueries==scans+chartCount)
 ready=false
 objective.text,objective.numFulfilled,objective.finished="Divino-matic Rod: 0/1",0,false
 reopen()
 assert(phase()=="In log" and mapQueries==scans+2*chartCount,
  "reopened Zul'Farrak still shows Turn in after exact native readiness was withdrawn")
 reopen();assert(phase()=="In log" and mapQueries==scans+2*chartCount)
 ready=1
 objective.text,objective.numFulfilled,objective.finished="Divino-matic Rod: 1/1",1,true
 reopen();assert(phase()=="Turn in" and mapQueries==scans+3*chartCount)
 assert(pin==heldPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 do
  local oldDisabled=C_QuestLog.IsQuestDisabledForSession
  local disabled
  C_QuestLog.IsQuestDisabledForSession=function(q)if q==ZF then return disabled end return oldDisabled(q) end
  local function record()
   for _,area in ipairs(w.result.places)do if area.id==zf.id then
    for _,q in ipairs(area.quests)do if q.id==ZF then return q end end
   end end
  end
  local before=w.result
  reopen();assert(w.result==before and phase()=="Turn in")
  disabled=true;reopen()
  assert(w.result~=before and record().journeyUnavailable and not record().fits,
   "Dungeons advertised a payout after the native client disabled the exact ready quest")
  local blocked=w.result
  disabled=nil;reopen();assert(w.result==blocked and record().journeyUnavailable)
  disabled=false;reopen()
  assert(w.result~=blocked and not record().journeyUnavailable and phase()=="Turn in",
   "Dungeons failed to restore the exact eligible native-ready payout")
  C_QuestLog.IsQuestDisabledForSession=oldDisabled
  assert(pin==heldPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 local completed,repeatable=false,false
 local oldHeld=C_QuestLog.IsOnQuest
 local heldOverride=false
 C_QuestLog.IsOnQuest=function(q)if q==ZF and heldOverride then return true end;return oldHeld(q) end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==ZF then return completed end;return q~=B end
 C_QuestLog.IsRepeatableQuest=function(q)return q==ZF and repeatable end
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==ZF and #held>0 then return 1 end end
 local before=mapQueries
 local function holds(reason)
  reopen()
  assert(w.renderedPlaceID==zf.id and phase()=="Turn in" and mapQueries==before,reason)
 end
 holds("still-held ready quest must reuse the current census")
 held={};completed=false;holds("unknown redemption after possible abandonment must not renew")
 completed=nil;holds("unknown current native completion cannot prove redemption")
 completed=true;repeatable=true;holds("active repeatable history cannot prove a new payment")
 repeatable=false;heldOverride=true;holds("positive still-held proof contradicts completed history")
 heldOverride=false;held={row(B)};holds("contradictory native index cannot count as redeemed")
 held={}
 w.ShowJourneyAreaInBrowser(other);reopen()
 assert(w.renderedPlaceID==other.id and mapQueries==before,"redemption in an unrelated dungeon cannot refresh or change the chosen tile")
 held={row(ZF)};held[1].isComplete=false;completed=false
 w.ShowJourneyAreaInBrowser(zf)
 local picked
 for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==ZF then picked=r;break end end
 click(assert(picked))
 assert(w.browseQuest and w.browseQuest.id==ZF,"fixture needs an explicitly inspected old ready quest")
 click(w.tabs.zones)
 held={};completed=true
 local cached=w.result
 event("QUEST_LOG_UPDATE",ZF)
 assert(w.result==cached)
 click(w.tabs.dungeons)
 assert(w.renderedPlaceID==zf.id and w.heroFact:GetText():find("0 in log",1,true) and phase()~="Turn in" and not w.browseQuest,
  "already redeemed dungeon quest still offers a stale turn-in or stale detail on tile re-entry")
 assert(mapQueries==before+chartCount and w.result.completed[ZF]==true)
 flush();reopen()
 assert(mapQueries==before+chartCount and w.renderedPlaceID==zf.id and phase()~="Turn in")
 assert(pin==heldPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 print("PASS selected Zul'Farrak retires exact verified native payment and stale inspected detail")
 -- On the same character, re-open while doing the next exact dungeon
 -- objective. Native departure can precede the queued QUEST_REMOVED.
 completed,ready=false,false
 held={row(ZF)};held[1].isComplete=false
 objective.text,objective.numFulfilled,objective.finished="Divino-matic Rod: 0/1",0,false
 event("QUEST_LOG_UPDATE",ZF);flush()
 assert(phase()=="In log","fixture must restore exact active dungeon objective")
 local oldDisabled=C_QuestLog.IsQuestDisabledForSession
 local disabled
 C_QuestLog.IsQuestDisabledForSession=function(q)if q==ZF then return disabled end return oldDisabled(q) end
 local function zfRecord()
  for _,area in ipairs(w.result.places)do if area.id==zf.id then
   for _,q in ipairs(area.quests)do if q.id==ZF then return q end end
  end end
 end
 local available=w.result
 reopen();assert(w.result==available)
 disabled=true;reopen()
 assert(w.result~=available and zfRecord().journeyUnavailable,
  "Dungeons still advertises a quest expressly disabled by the game")
 local unavailable=w.result
 disabled=nil;reopen();assert(w.result==unavailable and zfRecord().journeyUnavailable)
 disabled=false;reopen()
 assert(w.result~=unavailable and not zfRecord().journeyUnavailable and phase()=="In log",
  "Dungeons did not restore a positively eligible held quest")
 C_QuestLog.IsQuestDisabledForSession=oldDisabled
 local oldIndex=C_QuestLog.GetLogIndexForQuestID
 local oldIsOn=C_QuestLog.IsOnQuest
 local beforeDeparture=w.result
 held={}
 C_QuestLog.IsOnQuest=function(q)if q==ZF then return nil end return oldIsOn(q) end
 reopen();assert(w.result==beforeDeparture and phase()=="In log")
 C_QuestLog.IsOnQuest=oldIsOn
 C_QuestLog.GetLogIndexForQuestID=function()error("unavailable")end
 reopen();assert(w.result==beforeDeparture and phase()=="In log")
 C_QuestLog.GetLogIndexForQuestID=oldIndex
 reopen();assert(w.result~=beforeDeparture and phase()~="In log" and not w.result.completed[ZF],
  "Dungeons kept departed objective despite exact native no-index and not-held answers")
 assert(pin==heldPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)

end)()


;(function()
 AT.ToggleLevelGuide();AT.char={}
 local q=974
 guid,map,level="Player-123-8041",1449,55
 held,offers,available={row(q)}, {},25
 held[1].isComplete=false
 C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q end
 C_QuestLog.ReadyForTurnIn=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.GetLogIndexForQuestID=function(id)if id==q then return 1 end end
 C_QuestLog.GetQuestUiMapID=function(id)if id==q then return 1449 end end
 GetLocale=function()return "enUS" end
 local originalPin={uiMapID=1449,position={GetXY=function()return .44,.45 end}}
 pin,openToMap=originalPin,nil
 C_CreatureInfo={GetCreatureName=function(id)if id==10541 then return "Quest credit marker" end end}
 local discovery={type="monster",npcID=10541,objectID=10541,objectiveID=380862,numRequired=1,numFulfilled=0,finished=false}
 local tool={text="Krakle's Thermometer: 1/1",type="item",itemID=12472,numRequired=1,numFulfilled=1,finished=true}
 objectives[q]={discovery,tool}
 assert(AT.IsScriptedQuestObjective(q,discovery)==true)
 AT.ToggleLevelGuide();bind();flush()
 local caption="Find the hottest area of Fire Plume Ridge"
 assert(f.nextQuest==q and f.detailBody:GetText():find(caption..": 0/1",1,true),
  "the cold scripted native progress is absent from the active Journey detail")
 local function check(want,done)
  local records,live=AT.GetLevelGuideObjectiveRows(q)
  assert(live and #records==2 and records[1].text==want and records[1].done==done
   and records[1].kind=="other" and not records[1].npc and not records[1].mob
   and records[2].kind=="collect" and records[2].item==12472 and records[2].text==tool.text and records[2].done)
 end
 local function noDiscovery(reason)
  local records,live=AT.GetLevelGuideObjectiveRows(q)
  assert(live and #records==1 and records[1].kind=="collect" and records[1].item==12472 and records[1].text==tool.text,reason)
 end
 check(caption..": 0/1",false)
 discovery.numFulfilled,discovery.finished=1,true
 check(caption..": 1/1",true)
 event("QUEST_LOG_UPDATE",q);flush()
 assert(f.nextStatus=="objectives","completed scripted objective does not make the native quest ready")
 discovery.finished=false;noDiscovery("invalid completed count flag cannot claim credit")
 discovery.numFulfilled,discovery.finished=0,false
 discovery.text="Literal native thermometer hint"
 check(discovery.text,false)
 discovery.text=nil
 for _,bad in ipairs({{"objectiveID",380863},{"npcID",999},{"objectID",999},{"numRequired",2},{"numFulfilled",2}})do
  local field,value=unpack(bad);local original=discovery[field];discovery[field]=value
  noDiscovery("contradictory authored discovery witness: "..field);discovery[field]=original
 end
 discovery.objectiveID=nil;noDiscovery("credit ID without exact objective ID is insufficient")
 discovery.objectiveID=380862
 GetLocale=function()return "frFR" end
 noDiscovery("unverified localized scripted caption is not fabricated")
 GetLocale=function()return "enGB" end
 check(caption..": 0/1",false)
 held[1].isHidden=true;noDiscovery("a hidden quest cannot borrow exact visible scripted progress")
 held[1].isHidden=false
 assert(pin==originalPin and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 print("PASS native textless Fire Plume discovery and thermometer keep separate exact counters, no kill or route")
end)()
