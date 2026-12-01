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
local OUT,SECOND,ZF=8366,8365,2768
local function knownRow(i,v)
 local d=assert(AT.ForeverLevelGuideQuests[i])
 return {questID=i,title=d[9],level=d[2],isComplete=v}
end
local function knownOffer(id)
 local giver=assert(AT.LevelGuideQuestGivers[id][1]);assert(giver[1]==1446)
 return {questID=id,isQuestStart=true,startMapID=giver[1],x=giver[2],y=giver[3],questGiverName=giver[6]}
end
local w,f,area
local function bind()
 w=assert(env.NQTLevelGuide); f=assert(w.batchView);area=assert(f.areaPicker)
end
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"missing visible button")
 b.scripts.OnClick(b,"LeftButton")
end
local function row(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info.id==q then return r end end
end
local function region(id)
 for _,r in ipairs(area.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
end
local function areaBack()
 for _,widget in ipairs(frames) do
  if widget.parent==area and widget.caption and widget.caption:GetText()=="Journey" then click(widget);return end
 end
 error("no Journey back button")
end
local function event(e,i)w.scripts.OnEvent(w,e,i);flush()end
local function reload()
 AT.ToggleLevelGuide()
 assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
 AT.ToggleLevelGuide();bind()
end
local manual=0
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual,"hud" end
AT.FocusQuestFromWorldMap=function(q)manual,native=q,q;return true end
AT.GetNativeQuestRoutePointForMap=function(id,m)if id==OUT and m==1446 then return .74,.45 end end
held={knownRow(OUT,false)}
offers[1446]={knownOffer(SECOND),knownOffer(ZF)}
objectives[OUT]={{type="monster",npcID=7855,numRequired=10,numFulfilled=9,text="Southsea Pirate slain: 9/10",finished=false}}
rewards[OUT]=assert(AT.NQTDB.GuideMeasuredQuestXP[OUT][50])
rewards[ZF]=6400 -- a native XP API simulation, not an observed game payout
available=1
AT.ToggleLevelGuide();bind()
assert(w.result.currentMap==1446 and f:IsShown() and f.dungeon.caption:GetText()=="Dungeons: off")
assert(not AT.char.levelGuideBatchPilotRecords and f.nextQuest==OUT and manual==0 and writes==0)
assert(row(OUT).info.status=="objectives" and row(SECOND).info.status=="waiting_for_space" and not row(ZF))
click(f.bestAreas);assert(not region("dungeon:zul'farrak"));areaBack()
click(f.dungeon)
assert(f.dungeon.caption:GetText()=="Dungeons: on" and row(ZF).info.status=="waiting_for_space")
click(f.bestAreas)
local zr=assert(region("dungeon:zul'farrak"))
assert(zr.item.verified==0 and zr.item.confirmed==1 and #zr.item.blocked==1)
click(zr.preview)
assert(region(ZF).detail:GetText():find("Starts in Tanaris",1,true) and region(ZF).detail:GetText():find("Waiting for quest-log space",1,true))
assert(not AT.char.levelGuideBatchPilotRecords and manual==0 and writes==0 and not requests)
areaBack()
click(f.start)
local function saved() return assert(AT.char.levelGuideBatchPilotRecords[guid]) end
assert(saved().dungeons and #saved().ids==3)
click(row(SECOND).skip)
assert(saved().skipped[SECOND] and row(SECOND).info.status=="skipped")
click(f.trackNext)
assert(manual==OUT and native==OUT and writes==0 and f.trackNext.caption:GetText()=="Focused")
pin={uiMapID=1446,position={GetXY=function()return .61,.61 end}}
event("USER_WAYPOINT_UPDATED")
assert(not f.trackNext:IsShown() and f.mapNext:IsShown())
click(f.mapNext)
assert(openToMap==1446 and manual==OUT and native==OUT and pin and writes==0)
local built=saved().batch
local function assertUnchangedPlan()
 assert(saved().batch==built and saved().map==1446 and #saved().ids==3 and saved().skipped[SECOND])
 assert(manual==OUT and native==OUT and pin and writes==0)
end
reload();assert(f.resume:IsShown() and not f.nextQuest and f.dungeon.caption:GetText()=="Dungeons: on")
local before=mapQueries
click(f.dungeon)
assert(f.dungeon.caption:GetText()=="Dungeons: off" and f.resume:IsShown() and not f.nextQuest and row(ZF).info.status=="dungeon_opt_in")
assertUnchangedPlan()
assert(mapQueries==before,"a choice redrawn from known live evidence should not rescan the world")
assert(saved().dungeons==false,"explicit dungeon opt-out was not saved and silently reverts on login")
reload();assert(f.resume:IsShown() and not f.nextQuest and f.dungeon.caption:GetText()=="Dungeons: off")
click(f.resume)
assert(f.nextQuest==OUT and row(ZF).info.status=="dungeon_opt_in" and not f.trackNext:IsShown())
click(f.dungeon)
assert(saved().dungeons==true and row(ZF).info.status=="waiting_for_space" and f.nextQuest==OUT)
assertUnchangedPlan()
reload();assert(f.resume:IsShown() and f.dungeon.caption:GetText()=="Dungeons: on" and not f.nextQuest)
click(f.resume);assert(f.nextQuest==OUT and row(ZF).info.status=="waiting_for_space")
assertUnchangedPlan()
-- An old saved plan built with dungeons off has no dungeon IDs. Enabling only
-- changes the preference; new tasks must wait for an explicit local rebuild.
local previous=assert(AT.GuidedBatchModel.Create(guid,"outdoor-only",1446,{OUT,SECOND},false,"quick"))
AT.char.levelGuideBatchPilotRecords[guid]=assert(AT.GuidedBatchModel.Save(previous))
reload()
assert(f.resume:IsShown() and f.dungeon.caption:GetText()=="Dungeons: off" and not row(ZF))
click(f.dungeon)
assert(saved().dungeons and #saved().ids==2 and not row(ZF) and saved().strategy=="quick" and f.resume:IsShown())
click(f.resume);assert(not row(ZF))
click(f.start);assert(#saved().ids==3 and row(ZF) and saved().dungeons and saved().strategy=="quick")
assert(writes==0 and manual==OUT and native==OUT and pin)
-- Exercise actual guide-owned navigation on a saved reloaded plan with
-- room to acquire Divino-matic Rod. Existing direct/manual focus is still
-- covered above; here the stale route belongs to the opt-in Journey.
pin,manual,native=nil,0,0;available=12
reload();assert(f.resume:IsShown() and saved().dungeons)
click(f.resume)
local chosen=saved()
local function expectSameMembership()
 local active=saved()
 assert(active.batch==chosen.batch and active.map==chosen.map and active.strategy==chosen.strategy
  and #active.ids==#chosen.ids)
 for i,id in ipairs(chosen.ids)do assert(active.ids[i]==id)end
end
assert(f.nextQuest==OUT and row(ZF).info.status=="pick_up")
local function size(i)
 click(w.partyChoice);click(w.group[i]);flush()
 assert(w.result.size==i and AT.char.levelGuidePartySize==i and f.nextQuest==OUT)
 expectSameMembership()
 return row(OUT).record.work
end
local solo,duo,trio=size(1),size(2),size(3)
assert(solo>duo and duo>trio,"the actual remaining objective effort must change with the saved party size")
reload();assert(f.resume:IsShown() and not f.nextQuest and saved().dungeons and w.result.size==3)
click(f.resume);assert(f.nextQuest==OUT and row(ZF).info.status=="pick_up");expectSameMembership()
local mini,world,miniCalls,worldCalls=nil,nil,0,0
AT.RefreshQuestRoute=function()mini=AT.GetLevelGuideRoutePoint();miniCalls=miniCalls+1 end
AT.RefreshWorldRoute=function()world=AT.GetLevelGuideRoutePoint();worldCalls=worldCalls+1 end
assert(AT.LevelGuideQuestGivers[ZF][1][5]==7407)
click(row(ZF).track)
assert(AT.GetLevelGuideRoutePoint()==ZF and mini==ZF and world==ZF and row(ZF).track.caption:GetText()=="Focused")
click(row(SECOND).skip)
assert(AT.GetLevelGuideRoutePoint()==ZF,"skipping another step cannot remove the active pickup route")
click(row(SECOND).skip)
local otherPin={uiMapID=1446,position={GetXY=function()return .41,.52 end}}
pin=otherPin;event("USER_WAYPOINT_UPDATED")
local skipMini,skipWorld=miniCalls,worldCalls
click(row(ZF).skip)
assert(row(ZF).info.status=="skipped" and not AT.GetLevelGuideRoutePoint() and not mini and not world,
 "both maps still route to the quest explicitly skipped in Journey")
assert(miniCalls==skipMini+1 and worldCalls==skipWorld+1 and pin==otherPin and writes==0)
click(row(ZF).skip)
assert(row(ZF).info.status=="pick_up" and not AT.GetLevelGuideRoutePoint(),"undo skip must not automatically start routing")
pin=nil;event("USER_WAYPOINT_UPDATED")
click(row(ZF).track)
-- A session-disabled pickup cannot remain the active Journey destination,
-- even if the Guide window is currently closed and a separate pin is set.
local temporarilyDisabled=false
C_QuestLog.IsQuestDisabledForSession=function(q)return q==ZF and temporarilyDisabled end
local unrelatedPin={uiMapID=1446,position={GetXY=function()return .55,.45 end}}
pin=unrelatedPin;event("USER_WAYPOINT_UPDATED")
AT.ToggleLevelGuide()
assert(not w:IsShown() and AT.GetLevelGuideRoutePoint()==ZF)
local retiredMini,retiredWorld=miniCalls,worldCalls
temporarilyDisabled=true;event("QUEST_LOG_UPDATE")
assert(not AT.GetLevelGuideRoutePoint() and not mini and not world,
 "disabled Journey pickup kept its route on the world map and minimap")
assert(pin==unrelatedPin and writes==0 and miniCalls==retiredMini+1 and worldCalls==retiredWorld+1)
temporarilyDisabled=false;event("QUEST_LOG_UPDATE")
assert(not AT.GetLevelGuideRoutePoint(),"restoring eligibility cannot automatically restart a pickup route")
pin=nil;AT.ToggleLevelGuide();flush()
click(row(ZF).track)
-- Native log evidence can show the acquired quest before this Guide gets
-- QUEST_ACCEPTED. Only the same exact quest, not a stale index, retires it.
local wasOn=C_QuestLog.IsOnQuest
local wasIndex=C_QuestLog.GetLogIndexForQuestID
C_QuestLog.IsOnQuest=function(q)if q==ZF then return false end;return wasOn(q) end
C_QuestLog.GetLogIndexForQuestID=function(q)if q==ZF then return #held end end
event("QUEST_LOG_UPDATE")
assert(AT.GetLevelGuideRoutePoint()==ZF,"an index into another exact quest proves nothing")
held[#held+1]=knownRow(ZF,false)
held[#held].isHidden=true;event("QUEST_LOG_UPDATE")
assert(AT.GetLevelGuideRoutePoint()==ZF,"hidden log evidence must not replace an explicit pickup")
held[#held].isHidden=nil
local acquiredPin={uiMapID=1446,position={GetXY=function()return .47,.55 end}}
pin=acquiredPin;event("USER_WAYPOINT_UPDATED")
local acquiredMini,acquiredWorld=miniCalls,worldCalls
event("QUEST_LOG_UPDATE")
assert(not AT.GetLevelGuideRoutePoint() and not mini and not world,
 "Guide kept routing to the starter after its exact native log row appeared")
assert(pin==acquiredPin and writes==0 and miniCalls==acquiredMini+1 and worldCalls==acquiredWorld+1)
held[#held]=nil
C_QuestLog.IsOnQuest,C_QuestLog.GetLogIndexForQuestID=wasOn,wasIndex
pin=nil;event("QUEST_LOG_UPDATE")
assert(not AT.GetLevelGuideRoutePoint())
click(row(ZF).track)
C_QuestLog.IsOnQuest=function(q)return q==ZF or wasOn(q) end
event("QUEST_LOG_UPDATE")
assert(not AT.GetLevelGuideRoutePoint(),"positive native held state should retire without an index or acceptance event")
C_QuestLog.IsOnQuest=wasOn;event("QUEST_LOG_UPDATE")
click(row(ZF).track)
size(2)
assert(AT.GetLevelGuideRoutePoint()==ZF and mini==ZF and world==ZF,
 "party scaling is not a tracking or eligibility toggle")
held[1].isComplete=1;event("QUEST_LOG_UPDATE")
assert(f.nextQuest==OUT and f.nextStatus=="turn_in" and AT.GetLevelGuideRoutePoint()==ZF)
local restoredPin={uiMapID=1446,position={GetXY=function()return .51,.42 end}}
pin=restoredPin;event("USER_WAYPOINT_UPDATED")
local queries,mc,wc=mapQueries,miniCalls,worldCalls
click(f.dungeon);flush()
assert(not saved().dungeons and row(ZF).info.status=="dungeon_opt_in" and f.nextQuest==OUT)
assert(not AT.GetLevelGuideRoutePoint() and not mini and not world,
 "opting out must retire the active Journey-owned dungeon pickup from both maps, not just hide its button")
assert(miniCalls==mc+1 and worldCalls==wc+1 and mapQueries==queries and pin==restoredPin and writes==0)
expectSameMembership()
pin=nil;event("USER_WAYPOINT_UPDATED")
assert(not AT.GetLevelGuideRoutePoint(),"clearing an independent map pin cannot resurrect the hidden Guide route")
click(f.dungeon);assert(saved().dungeons and row(ZF).info.status=="pick_up" and not AT.GetLevelGuideRoutePoint())
-- Neither an outdoor Journey pickup nor an explicitly requested Browse
-- waypoint is owned by a dungeon preference transition.
click(row(SECOND).track);assert(AT.GetLevelGuideRoutePoint()==SECOND)
mc,wc=miniCalls,worldCalls
click(f.dungeon);assert(not saved().dungeons and AT.GetLevelGuideRoutePoint()==SECOND and miniCalls==mc and worldCalls==wc)
click(f.dungeon)
UiMapPoint={CreateFromCoordinates=function(m,x,y)return {uiMapID=m,position={GetXY=function()return x,y end}}end}
C_Map.SetUserWaypoint=function(p)pin=p;writes=writes+1 end
assert(AT.TrackLevelGuideGiver(row(ZF).record))
local browsePin=assert(pin)
assert(AT.IsLevelGuideNativeWaypoint(browsePin) and writes==1)
temporarilyDisabled=true;event("QUEST_LOG_UPDATE")
assert(pin==browsePin and writes==1 and AT.GetLevelGuideRoutePoint()==ZF,
 "an unrelated explicit Browse destination cannot be invalidated by Journey state")
temporarilyDisabled=false;event("QUEST_LOG_UPDATE")
click(row(ZF).skip)
assert(pin==browsePin and writes==1 and AT.GetLevelGuideRoutePoint()==ZF,
 "skipping a Journey row cannot clear an intentional Browse route to the same quest")
click(row(ZF).skip)
click(f.dungeon)
assert(pin==browsePin and writes==1 and AT.IsLevelGuideNativeWaypoint(browsePin) and AT.GetLevelGuideRoutePoint()==ZF,
 "explicit Browse pin remains independent even if it names the same dungeon quest")
expectSameMembership()
reload();assert(f.resume:IsShown() and f.dungeon.caption:GetText()=="Dungeons: off" and w.result.size==2 and not f.nextQuest)
click(f.resume);assert(f.nextQuest==OUT and f.nextStatus=="turn_in" and not AT.GetLevelGuideRoutePoint() and pin==browsePin and writes==1)
print("PASS persisted Solo/Duo/Trio ranking, ready held step, dungeon opt-out cleanup on both route consumers, manual and explicit Browse pin protection, reload and no world re-scan")

-- End affects the saved itinerary and its own route, not a deliberate
-- destination created in ordinary Browse (even with the same quest ID).
click(f.finish)
assert(not AT.char.levelGuideBatchPilotRecords[guid] and pin==browsePin and writes==1)
AT.UntrackLevelGuideWaypoint();pin=nil;event("USER_WAYPOINT_UPDATED")
click(f.dungeon);click(f.start)
assert(saved().dungeons and row(ZF).info.status=="pick_up")
assert(AT.TrackLevelGuideGiver(row(ZF).record))
local deliberate=assert(pin)
local oldWrites=writes
click(f.finish)
assert(pin==deliberate and AT.IsLevelGuideNativeWaypoint(deliberate) and AT.GetLevelGuideRoutePoint()==ZF
 and writes==oldWrites,"ending a plan may not clear an identical quest selected through Browse")
AT.UntrackLevelGuideWaypoint();pin=nil;event("USER_WAYPOINT_UPDATED")
click(f.start)
click(row(ZF).track)
assert(AT.GetLevelGuideRoutePoint()==ZF and mini==ZF and world==ZF)
local retained={uiMapID=1446,position={GetXY=function()return .53,.51 end}}
pin=retained;event("USER_WAYPOINT_UPDATED")
local endingMini,endingWorld=miniCalls,worldCalls
click(f.finish)
assert(not AT.char.levelGuideBatchPilotRecords[guid] and pin==retained and writes==oldWrites)
assert(not AT.GetLevelGuideRoutePoint() and not mini and not world,
 "ending the Journey left its owned pickup route active on both maps")
assert(miniCalls==endingMini+1 and worldCalls==endingWorld+1)
print("PASS End Journey retires its transient route and preserves explicit Browse/native pins")
do
 local incoming=retained
 local previousOffers=offers[1446]
 pin=nil;event("USER_WAYPOINT_UPDATED")
 click(f.start)
 click(row(ZF).track)
 assert(AT.GetLevelGuideRoutePoint()==ZF and mini==ZF and world==ZF)
 local oldPlan=saved()
 click(f.start)
 assert(saved()~=oldPlan and row(ZF) and AT.GetLevelGuideRoutePoint()==ZF,
  "rebuilding a retained exact pickup must not interrupt its active route")
 pin=incoming;event("USER_WAYPOINT_UPDATED")
 offers[1446]={knownOffer(SECOND)}
 oldPlan=saved()
 local beforeMini,beforeWorld,beforeWrites=miniCalls,worldCalls,writes
 local beforeManual,beforeNative=manual,native
 local saveModel=AT.GuidedBatchModel.Save
 AT.GuidedBatchModel.Save=function()return nil end
 click(f.start)
 AT.GuidedBatchModel.Save=saveModel
 assert(saved()==oldPlan and AT.GetLevelGuideRoutePoint()==ZF and mini==ZF and world==ZF,
  "a failed plan commit must not retire an active Journey pickup")
 assert(miniCalls==beforeMini and worldCalls==beforeWorld and writes==beforeWrites and pin==incoming)
 click(f.start)
 assert(saved()~=oldPlan and row(OUT) and row(SECOND) and not row(ZF),
  "native withdrawal must drop the pickup from the rebuilt plan")
 assert(not AT.GetLevelGuideRoutePoint() and not mini and not world,
  "Rebuild discarded a Journey pickup but kept its old navigation on both route consumers")
 assert(miniCalls==beforeMini+1 and worldCalls==beforeWorld+1 and pin==incoming and writes==beforeWrites)
 assert(manual==beforeManual and native==beforeNative,"Rebuild cannot change manual/native quest selection")
 offers[1446]=previousOffers;event("QUEST_LOG_UPDATE")
 pin=nil;event("USER_WAYPOINT_UPDATED")
 click(f.start)
 assert(AT.TrackLevelGuideGiver(row(ZF).record))
 local browse=assert(pin)
 beforeWrites=writes
 offers[1446]={knownOffer(SECOND)}
 click(f.start)
 assert(not row(ZF) and pin==browse and AT.IsLevelGuideNativeWaypoint(browse) and writes==beforeWrites,
  "Rebuild cannot clear an independently selected Browse pin even if its quest was dropped")
 offers[1446]=previousOffers
 print("PASS rebuilt Journey retires only its discarded pickup, not retained routes or independent Browse/native pins")
end


-- Standalone preview preference is not a saved plan. Recreating the window
-- is the same path we use above for real addon reloads.
do
 local priorPin,priorWrites=pin,writes
 guid="Player-123-7451";AT.char={}
 reload()
 assert(f.dungeon.caption:GetText()=="Dungeons: off")
 click(f.dungeon)
 assert(f.dungeon.caption:GetText()=="Dungeons: on" and not AT.char.levelGuideBatchPilotRecords)
 reload()
 assert(f.dungeon.caption:GetText()=="Dungeons: on" and not AT.char.levelGuideBatchPilotRecords,
  "an explicit standalone Dungeons preference silently reset before the first Build")
 local original=AT.char
 guid="Player-123-7452";reload()
 assert(f.dungeon.caption:GetText()=="Dungeons: off" and not AT.char.levelGuideBatchPilotRecords)
 local legacy=assert(AT.GuidedBatchModel.Create(guid,"legacy-dungeon",1446,{ZF},true,"balanced"))
 AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(legacy))}
 reload()
 assert(f.dungeon.caption:GetText()=="Dungeons: on" and f.resume:IsShown() and not f.nextQuest)
 assert(saved().batch=="legacy-dungeon" and saved().dungeons)
 click(f.finish);reload()
 assert(f.dungeon.caption:GetText()=="Dungeons: on" and not AT.char.levelGuideBatchPilotRecords[guid])
 guid="Player-123-7451";AT.char=original;reload()
 assert(f.dungeon.caption:GetText()=="Dungeons: on")
 click(f.dungeon);reload()
 assert(f.dungeon.caption:GetText()=="Dungeons: off" and not AT.char.levelGuideBatchPilotRecords[guid])
 local active=assert(AT.GuidedBatchModel.Create(guid,"restored-precedence",1446,{ZF},true,"balanced"))
 AT.char.levelGuideBatchPilotRecords[guid]=assert(AT.GuidedBatchModel.Save(active))
 reload()
 assert(f.dungeon.caption:GetText()=="Dungeons: on" and f.resume:IsShown() and not f.nextQuest,
  "the standalone destination preference overwrote a saved Journey")
 assert(saved().batch=="restored-precedence" and saved().dungeons)
 assert(pin==priorPin and writes==priorWrites)
end

print("PASS standalone Dungeon choice persists across reload with alt isolation, legacy and restored plan precedence, no navigation writes")