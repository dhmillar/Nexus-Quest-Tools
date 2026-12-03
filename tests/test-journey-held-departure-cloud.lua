local AT={char={}}
local held, completed, turned, offered=false,false,false,false
UnitLevel=function()return 40 end
UnitRace=function()return "Human","Human",1 end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return "Alliance"end
C_Map={GetBestMapForUnit=function()return 1436 end,GetMapInfo=function(i)if i==1436 then return {name="Westfall",mapType=3} end end}
C_QuestLog={
 IsQuestFlaggedCompleted=function()return turned end,
 IsQuestTrivial=function()return true end,
 IsOnQuest=function()return held end,
 GetNumQuestLogEntries=function()return held and 1 or 0 end,
 GetInfo=function()return {questID=501,title="Report home",isComplete=completed and 1 or nil} end,
 GetQuestObjectives=function()return {{type="monster",finished=false,text="Boars slain: 1/4"}}end,
 GetQuestsOnMap=function()return offered and {{questID=501,isQuestStart=true}} or {} end,
}
AT.ForeverLevelGuideQuests={[501]={1,15,40,0,"ffffffffffffffff",5,1,0,"Report home",{{1,502,4}}}}
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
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
 function obj:CreateTexture() local o=object();o.parent=self;return o end
 function obj:CreateFontString() local o=object();o.parent=self;return o end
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




AT.db={enabled=true,questHUDEnabled=true}
local native=0
C_SuperTrack={GetSuperTrackedQuestID=function()return native end,SetSuperTrackedQuestID=function(id)native=id end}
local function load(f) assert(loadfile("NQT/"..f..".lua"))("NQT",AT) end
for _,f in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","NQTDB","GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","Quests","Walking","LevelGuide"}) do load(f) end
local realBuild=AT.BuildLevelGuide


local q,auto,offer=86616,2877,95770
local region,level,faction,race,guid=40199,48,"Alliance",1,"Player-123-1010"
local log,done,watches={}, {}, {}
local mapOpened
local storePin,waypointWrites,acceptCalls=nil,0,0
local cap,activeOffer,dialog,allowed=25,false,nil,true
local currentMap=1425
local reroutePosition={}
UnitLevel=function()return level end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return faction end
UnitRace=function()return "Human","Human",race end
UnitGUID=function()return guid end
IsInInstance=function()return false end
IsIndoors=function()return false end
C_Map.GetBestMapForUnit=function()return region end
C_Map.GetMapInfo=function(m)
 if m==40199 then return {mapType=5,name="Aerie Peak",parentMapID=1425} end
 if m==1425 then return {mapType=3,name="The Hinterlands"} end
 if m==1434 then return {mapType=3,name="Stranglethorn Vale"} end
 if m==1415 then return {mapType=2,name="Eastern Kingdoms"} end
end
C_Map.GetMapArtLayers=function(map)
 if map==1425 or map==1434 then return {{layerWidth=568,layerHeight=380,tileWidth=284,tileHeight=190}} end
end
C_Map.GetMapArtLayerTextures=function(map) if map==1425 or map==1434 then return {101,102,103,104} end end
C_Map.GetMapWorldSize=function()return 3000,2000 end
C_Map.GetPlayerMapPosition=function(map)if map==currentMap then return {GetXY=function()return .51,.53 end} end end
C_Map.HasUserWaypoint=function()return storePin~=nil end
C_Map.GetUserWaypoint=function()return storePin end
C_Map.SetUserWaypoint=function()waypointWrites=waypointWrites+1 end
C_Map.ClearUserWaypoint=function()waypointWrites=waypointWrites+1 end
C_Map.CanSetUserWaypointOnMap=function()return true end
C_QuestLog.IsOnQuest=function(id)for _,entry in ipairs(log) do if entry.questID==id then return true end end;return false end
C_QuestLog.IsQuestFlaggedCompleted=function(id)return done[id]==true end
C_QuestLog.IsQuestTrivial=function()return false end
C_QuestLog.IsQuestDisabledForSession=function(id)return id==offer and not allowed end
C_QuestLog.GetNumQuestLogEntries=function()return #log end -- first return only; heading included
C_QuestLog.GetMaxNumQuests=function()return cap end -- no GetMaxNumQuestsCanAccept in this fixture
C_QuestLog.GetInfo=function(i)return log[i] end
C_QuestLog.GetLogIndexForQuestID=function(id)for i,entry in ipairs(log) do if entry.questID==id then return i end end end
C_QuestLog.GetQuestsOnMap=function()return {} end -- no quest POI/available map offers
C_QuestLog.GetQuestUiMapID=function(id)if C_QuestLog.IsOnQuest(id) then return currentMap end end
C_QuestLog.GetDistanceSqToQuest=function(id)if id==auto then return 25*25,true elseif id==q then return 200*200,true end end
C_QuestLog.GetNextWaypointForMap=function(id,map)if C_QuestLog.IsOnQuest(id) and map==currentMap then return .58,.55 end end
C_QuestLog.GetNumQuestWatches=function()return 0 end
C_QuestLog.AddQuestWatch=function(id)watches[id]=1;return true end
C_QuestLog.GetQuestWatchType=function(id)return watches[id] end
C_QuestLog.RemoveQuestWatch=function(id)watches[id]=nil end
C_QuestLog.GetQuestRewardXP=function(id)return (id==q or id==offer) and 4550 or nil end
C_QuestLog.GetQuestObjectives=function(id)if C_QuestLog.IsOnQuest(id) then
 return {{type="item",numFulfilled=8,numRequired=12,finished=false,text="Objective progress: 8/12"}}
 end end
QuestFrameGreetingPanel={IsVisible=function() return dialog=="greeting" and activeOffer end}
GossipFrame={IsShown=function()return dialog=="gossip" and activeOffer end}
UnitName=function(u)if u=="questnpc" or u=="npc" then return "Kin'weelay" end end
GetNumAvailableQuests=function()return 1 end
GetAvailableQuestInfo=function()return false,0,false,false,offer end
GetAvailableTitle=function()return "Locating the Lost City" end
C_GossipInfo={GetAvailableQuests=function()return {{questID=offer,title="Locating the Lost City",questLevel=40}} end}
function WorldMapFrame:SetMapID(id) mapOpened=id end
AcceptQuest=function()acceptCalls=acceptCalls+1 end
C_QuestLog.SetSelectedQuest=function()acceptCalls=acceptCalls+1 end
local heldRow=function(id,title,lv,complete)
 return {questID=id,title=title,level=lv,isComplete=complete,isHeader=false}
end
local function button(obj)
 assert(obj and obj:IsShown() and obj.scripts.OnClick,"expected an actionable button")
 obj.scripts.OnClick(obj,"LeftButton")
end
local w,f
local function row(id)
 for _,r in ipairs(f.rows) do if r:IsShown() and r.info and r.info.id==id then return r end end
end
local function event(e,id) w.scripts.OnEvent(w,e,id) end
AT.db.autoFocus=true
log={heldRow(auto,"Skulk Rock Clean-up",48,false),heldRow(q,"Repurposed Totems",48,false)}
AT.RefreshQuests()
local owned,reason=AT.GetWalkingNavigationID()
assert(owned==auto and reason=="nearby" and native==auto,"fixture must start with real Rank Quest auto navigation: "..tostring(owned).."/"..tostring(reason).."/"..tostring(native))
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=assert(w.batchView)
assert(w.result.currentMap==1425 and row(q) and row(auto),"default Journey hid held objectives on Aerie Peak")
assert(w.inQuestLog:GetChecked() and not w.inQuestLog:IsShown(),"Browse setting stays saved and no longer blanks Journey")
assert(native==auto and waypointWrites==0 and acceptCalls==0,"opening never takes over active navigation")
-- Inspect a held quest in the separate Journey map. This selects the
-- embedded map/details only, not the route or native quest selection.
assert(f.chart and f.chart~=w.art and f.chart.baseArt and #f.chart.tiles==4,
 "Journey needs its own native chart tiles above the tab, not a hidden Browse reference")
assert(f.chart:GetWidth()>=180 and f.chart:GetHeight()>=180,
 "map and quest details need a useful visual footprint")
button(row(q).inspect)
assert(f.chart.questID==q and f.chart.journeyMarker and f.chart.pin:IsShown())
assert(f.detailTitle:GetText()=="Repurposed Totems" and f.detailBody:GetText():find("8/12",1,true))
assert(native==auto and waypointWrites==0 and acceptCalls==0 and not mapOpened)
button(row(q).inspect)
-- Building once makes this a real existing saved plan. Inspect the other
-- held quest so a reset cannot masquerade as the same default detail.
button(f.start)
local readID=f.nextQuest==q and auto or q
assert(readID~=f.nextQuest)
button(row(readID).inspect)
assert(f.chart.questID==readID)
local original=AT.char.levelGuideBatchPilotRecords[guid]
do
 local target=f.nextQuest
 assert(target and row(target) and row(target).info.status=="objectives")
 local priorSecret,priorFailed=issecretvalue,C_QuestLog.IsFailed
 local opaque={}
 issecretvalue=function(v)return v==opaque or (priorSecret and priorSecret(v))end
 local outcome=opaque
 C_QuestLog.IsFailed=function(id) if id==target then
  if outcome=="error" then error("temporary native quest-state failure") end
  return outcome
 end return priorFailed and priorFailed(id) or false end
 local function reopen() button(w.tabs.zones);button(w.batchTab) end
 reopen()
 assert(f.nextQuest==target and row(target).info.status=="objectives","opaque failure result must not expire held objective")
 outcome="error";reopen()
 assert(f.nextQuest==target and row(target).info.status=="objectives","unavailable failure result must not expire held objective")
 outcome=true;reopen()
 assert(row(target) and row(target).info.status=="failed","Journey still recommends an exact failed quest: "..target)
 assert(f.nextQuest and f.nextQuest~=target and not row(target).map:IsShown() and not row(target).track:IsShown(),
  "failed quest must lose actions while the neighboring quest takes over")
 assert(waypointWrites==0 and native==auto and AT.char.levelGuideBatchPilotRecords[guid]==original)
 outcome=false;reopen()
 assert(row(target) and row(target).info.status=="objectives","live failure withdrawal restores a still-held objective")
 issecretvalue,C_QuestLog.IsFailed=priorSecret,priorFailed
end

-- Signed local held objectives; the native removal event is still queued.
do
 local target=f.nextQuest
 assert(target and row(target) and row(target).info.status=="objectives")
 local nativeOn,nativeIndex=C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
 C_QuestLog.IsOnQuest=function(id)if id==target then return false end;return nativeOn(id)end
 local cached=w.result
 local function stableReentry()
  button(w.tabs.zones);button(w.batchTab)
  assert(w.result==cached and f.nextQuest==target and row(target).info.status=="objectives",
    "an unknown or contradictory native response must not dismiss the exact objective or trigger a quest scan")
 end
 stableReentry() -- exact visible row contradicts native false
 C_QuestLog.GetLogIndexForQuestID=function(id)
  if id==target then error("temporary native query failure") end
  return nativeIndex(id)
 end
 stableReentry()
 C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=nativeOn,nativeIndex
 local oldLog=log
 log={}
 for _,entry in ipairs(oldLog) do if entry.questID~=target then log[#log+1]=entry end end
 assert(C_QuestLog.IsOnQuest(target)==false and C_QuestLog.GetLogIndexForQuestID(target)==nil)
 button(w.tabs.zones);button(w.batchTab)
 assert(f.nextQuest~=target,"Journey still recommends exact abandoned held objective "..target)
 assert(waypointWrites==0 and native==auto and AT.char.levelGuideBatchPilotRecords[guid]==original)
 log=oldLog
 event("QUEST_LOG_UPDATE",target)
end
-- The area ranking must independently retire an exact abandoned quest,
-- even if it was not the main Journey action and no log event arrived.
do
 local target=q
 local function sees()
  for _,card in ipairs(f.areaPicker.rows) do
   local item=card.item
   if card:IsShown() and item and item.map==1425 then
    for _,step in ipairs(item.rows or {}) do if step.id==target then return true end end
   end
  end
 end
 local function closeAreas()
  for _,widget in ipairs(frames) do
   if widget.parent==f.areaPicker and widget.caption and widget.caption:GetText()=="Journey" then button(widget);break end
  end
  assert(not f.areaPicker:IsShown())
 end
 button(f.bestAreas);assert(sees(),"fixture needs the real held recommendation in Best Areas");closeAreas()
 local cached,oldLog=w.result,log
 local oldOn,oldIndex=C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID
 C_QuestLog.IsOnQuest=function(id)if id==target then return false end return oldOn(id) end
 button(f.bestAreas);assert(sees() and w.result==cached,"contradictory exact hold must remain ranked");closeAreas()
 log={}
 for _,entry in ipairs(oldLog) do if entry.questID~=target then log[#log+1]=entry end end
 C_QuestLog.GetLogIndexForQuestID=function(id)if id==target then error("client busy") end return oldIndex(id) end
 button(f.bestAreas);assert(sees() and w.result==cached,"failed native read must not clear the recommendation");closeAreas()
 C_QuestLog.GetLogIndexForQuestID=oldIndex
 button(f.bestAreas)
 assert(not sees() and w.result~=cached,"Best Areas still ranks a positively abandoned held quest before the queued event")
 assert(AT.char.levelGuideBatchPilotRecords[guid]==original and waypointWrites==0 and native==auto)
 closeAreas()
 log=oldLog;C_QuestLog.IsOnQuest=oldOn
 event("QUEST_LOG_UPDATE",target)
 if f.chart.questID~=readID then button(row(readID).inspect) end
end
local refresh=w.RefreshJourneyEvidence
w.RefreshJourneyEvidence=function()return false end
button(f.start)
assert(f.chart.questID==readID and AT.char.levelGuideBatchPilotRecords[guid]==original,
 "rejected Rebuild discarded the exact quest being inspected")
w.RefreshJourneyEvidence=refresh
button(f.start)
assert(f.chart.questID==readID and AT.char.levelGuideBatchPilotRecords[guid]~=original,
 "same-chart Rebuild lost an inspected quest that remained in the plan")
button(f.finish)
assert(f.chart.questID~=readID and not AT.char.levelGuideBatchPilotRecords[guid] and native==auto and waypointWrites==0)
for _,size in ipairs({{750,526,160},{870,642,100},{1340,880,70}}) do
 w:SetSize(size[1],size[2]);w.scalePercent=size[3];w.layout();f:Update()
 local fullW,fullH=w.canvas:GetWidth()-30,w.canvas:GetHeight()-105
 local map=f.chart
 local rowX=f.rows[1].point[2]
 local mapX,mapY=map.point[4],map.point[5]
 local detailY=f.detailBody.point[3]
 assert(type(rowX)=="number" and rowX+f.rows[1]:GetWidth()+8<mapX,
    "quest row controls must stay inside the left rail")
 assert(mapX+map:GetWidth()+13<fullW and -mapY+map:GetHeight() < -detailY,
    "map must not draw over its detail section or outside Journey")
 assert(-detailY+f.detailBody:GetHeight()<=fullH,
    "map details must remain in bounds")
 assert(f.rows[1].text:GetWidth()>=95 and f.rows[1].inspect:GetWidth()<f.rows[1]:GetWidth(),
    "quest text and local preview hitbox must fit without covering Map/Track")
end
button(row(q).track)
assert(AT.GetQuestHUDManualFocus()==q and AT.GetWalkingNavigationID()==q,"explicit Journey Track did not take over same owned auto watch")
assert(not row(auto).track:IsShown(),"independent manual focus wins")
button(row(auto).map);assert(mapOpened==1425 and AT.GetQuestHUDManualFocus()==q and waypointWrites==0,"map inspection must not change navigation")
AT.ResumeNearestQuestTracking();assert(native==auto)
storePin={uiMapID=1425,position={GetXY=function()return .51,.7 end}}
event("USER_WAYPOINT_UPDATED")
assert(not row(q).track:IsShown() and AT.GetWalkingNavigationID()==-1 and waypointWrites==0)
storePin=nil;event("USER_WAYPOINT_UPDATED")
-- A cold/missing character read does not erase progress or prior records.
guid=nil;event("PLAYER_ENTERING_WORLD")
assert(row(q) and not f.start:IsShown(),"show temporary preview but don't save for an unreadable character")
guid="Player-123-1010";event("PLAYER_ENTERING_WORLD")
assert(row(q) and f.start:IsShown())
-- Positive bulk history wins over a stale per-quest flag.
C_QuestLog.GetAllCompletedQuestIDs=function()return {q} end
log={heldRow(auto,"Skulk Rock Clean-up",48,false)}
event("QUEST_QUERY_COMPLETE");assert(not row(q))
C_QuestLog.GetAllCompletedQuestIDs=nil
-- Cross-character login; no old state. In-person offer uses actual shipped strict-chain quest.
guid="Player-123-2020";region,currentMap,level,faction,race=1434,1434,40,"Horde",2
log={{isHeader=true,title="Stranglethorn Vale"}};watches={};native=0;AT.db.autoFocus=false
AT.ResumeNearestQuestTracking();AT.db.autoFocus=false;AT.RefreshQuests()
activeOffer,dialog=true,"greeting";event("PLAYER_ENTERING_WORLD")
assert(row(offer) and row(offer).info.status=="pick_up","direct Forever greeting + single-result log + fallback cap did not produce pickup")
assert(f.start:IsShown() and waypointWrites==0)
button(f.bestAreas)
assert(not f.chart:IsShown(),"Best Areas owns the surface, not the Journey map controls beneath it")
local seen
for _,area in ipairs(f.areaPicker.rows) do if area.area and area.area.map==1434 and area.area.confirmed>=1 then seen=true end end
assert(seen,"Best areas dropped the same verified live availability")
for _,widget in ipairs(frames) do
 if widget.parent==f.areaPicker and widget.caption and widget.caption:GetText()=="Journey" then button(widget);break end
end
assert(not f.areaPicker:IsShown())
local function visible(o)
 while o do
  if not o:IsShown() then return false end
  o=o.parent
 end
 return true
end
-- Smallest supported window and largest saved scale. Preserve a real
-- Zones filter across Build and check the visible geometry, not just clicks.
w:SetSize(750,526)
w.scalePercent=160
w.layout()
button(w.tabs.zones)
w.search:SetText("Stranglethorn")
assert(visible(w.areaPanel) and visible(w.art) and visible(w.questPanel),
    "Browse area, map and quest panels must be visible outside Journey")
button(w.batchTab)
button(f.start)
assert(not visible(w.areaPanel) and not visible(w.art) and not visible(w.questPanel),
    "Build Journey must hide underlying Browse instead of covering only its in-bounds pixels")
assert(visible(w.batchTab) and visible(w.partyChoice) and visible(row(offer)),
    "the active tab, header controls, and the real built step must remain visible")
assert(f.buildFeedback and visible(f.buildFeedback)
    and f.buildFeedback:GetText():find("Journey built: 1 step",1,true)
    and f.buildFeedback.point[1]=="TOPLEFT",
    "confirm a one-step plan beside the next action, not below the viewport")
local feedback,heading=f.buildFeedback,f.rows[1].point
local feedbackY=feedback.point[3]
local rowY=heading[#heading]
assert(type(feedbackY)=="number" and feedbackY<0,
    "mock must provide numeric top-relative geometry")
assert(feedbackY>rowY and -rowY+f.rows[1]:GetHeight()<w.canvas:GetHeight()-105,
    "feedback and first built row must fit inside Journey at maximum scale")
assert(feedback:GetWidth()<=w.canvas:GetWidth()-50
    and feedback:GetUnboundedStringWidth()<feedback:GetWidth(),
    "the one-step confirmation must fit its own line")
button(w.tabs.zones)
assert(visible(w.areaPanel) and visible(w.art) and not visible(f), "returning to Browse restores the panels")
assert(w.search:GetText()=="Stranglethorn", "returning to Browse keeps the active search text")
button(w.batchTab)
assert(visible(row(offer)) and not visible(w.art), "reopening Journey does not expose Browse widgets")
local records=AT.char.levelGuideBatchPilotRecords
assert(records[guid] and records[guid].ids[1]==offer,"explicit Build must save the confirmed local sequence")
AT.ToggleLevelGuide();load("LevelGuide");AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=assert(w.batchView)
assert(f.resume:IsShown() and not f.nextQuest,"a restored plan must stay paused until the player resumes it")
button(f.resume);assert(f.nextQuest==offer)
-- Lose the dialog between snapshot and action; the click must recheck it.
local last=row(offer);activeOffer=false
local stale=last.track
assert(stale)
if stale:IsShown() then stale.scripts.OnClick(stale,"LeftButton") end
event("QUEST_FINISHED")
assert(row(offer) and row(offer).info.status=="unknown" and waypointWrites==0)
-- Same offer through the second supported real entry source.
activeOffer,dialog=true,"gossip";event("GOSSIP_SHOW")
assert(row(offer).info.status=="pick_up")
assert(row(offer).map:IsShown(),"an exact eligible pickup must offer Map")
allowed=false
button(w.tabs.zones);button(w.batchTab)
assert(row(offer) and row(offer).info.status=="ineligible","live disabled quest must stay visible as unavailable")
assert(not row(offer).map:IsShown() and not row(offer).track:IsShown(),"explicitly ineligible saved pickup still offers a dead Map button")
button(row(offer).inspect)
assert(f.detailBody:GetText():find("Not eligible in this session",1,true),"inspection still recommends an ineligible pickup")
assert(not f.chart.journeyMarker and not f.chart.pin:IsShown(),"ineligible pickup must not depict an actionable marker")
allowed=true
button(w.tabs.zones);button(w.batchTab)
assert(row(offer).info.status=="pick_up" and row(offer).map:IsShown(),"restoring eligibility must restore Map")
assert(f.chart.journeyMarker and f.chart.pin:IsShown(),"restoring eligibility must restore the verified marker")
local opaque={};issecretvalue=function(v)return v==opaque end
C_QuestLog.GetQuestsOnMap=function(map)if map==1434 then return {{questID=offer,isQuestStart=true,isHidden=opaque}} end return {} end
event("QUEST_POI_UPDATE")
assert(row(offer).info.status=="unknown","unreadable offer flag must not become an actionable pickup")
C_QuestLog.GetQuestsOnMap=function()return {} end;issecretvalue=nil
event("QUEST_POI_UPDATE");assert(row(offer).info.status=="pick_up")
cap=1;log={{isHeader=true},heldRow(auto,"Skulk Rock Clean-up",48,false)};event("QUEST_LOG_UPDATE")
assert(row(offer).info.status=="waiting_for_space","one real log row fills a one-slot log; headings cannot")
cap=nil;event("QUEST_LOG_UPDATE")
assert(row(offer).info.status=="capacity_unknown" and not row(offer).track:IsShown())
do
 local stale=w.result
 local function reopen() button(w.tabs.zones);button(w.batchTab) end
 reopen()
 assert(w.result==stale and row(offer).info.status=="capacity_unknown")
 cap=1;reopen()
 assert(w.result==stale,"a full log must not become available")
 cap=25;reopen()
 assert(w.result~=stale and row(offer).info.status=="pick_up",
  "Journey stayed empty after native capacity became readable, with no departure or quest update")
 local refreshed=w.result;reopen()
 assert(w.result==refreshed and waypointWrites==0 and acceptCalls==0)
end
cap=25;log={heldRow(offer,"Locating the Lost City",40,false)};activeOffer=false
event("QUEST_ACCEPTED",offer);assert(row(offer).info.status=="objectives")
log[1].isComplete=1;event("QUEST_LOG_UPDATE");assert(row(offer).info.status=="turn_in")
do
 local stale=w.result
 assert(f.nextQuest==offer and f.nextStatus=="turn_in")
 local ready,oldReady=nil,C_QuestLog.ReadyForTurnIn
 C_QuestLog.ReadyForTurnIn=function(id)if id==offer then return ready end return oldReady and oldReady(id) end
 log[1].isComplete=0
 local function reopen() button(w.tabs.zones);button(w.batchTab) end
 reopen()
 assert(w.result==stale and row(offer).info.status=="turn_in","an unknown readiness answer must not become a new census")
 ready=0;reopen()
 assert(w.result~=stale and row(offer).info.status=="objectives" and f.nextStatus=="objectives",
  "explicit numeric negative and exact held log row must retire stale Turn in before quest event")
 assert(waypointWrites==0 and acceptCalls==0)
 ready=1;reopen()
 assert(row(offer).info.status=="turn_in" and f.nextStatus=="turn_in","explicit positive still restores Turn in")
 C_QuestLog.ReadyForTurnIn=oldReady
end
log={};event("QUEST_TURNED_IN",offer)
assert(row(offer).info.status=="turned_in" and not f.nextQuest,"turn-in event must win over stale native completion")
assert(waypointWrites==0 and acceptCalls==0,"Journey must not accept quests or alter native pins")
print("PASS actual .511 Journey: normalized location, held steps, owned Rank Quest auto, manual/pin priority, map preview, greeting/Gossip, capacity, fresh clicks, character, Best areas and complete lifecycle")
