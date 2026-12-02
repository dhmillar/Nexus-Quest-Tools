local AT={char={}}
C_Map={}
local env,fonts={},{}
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
 function obj:CreateFontString()
  local font=object()
  font.parent=self
  fonts[#fonts+1]=font
  return font
 end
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
local A,OLD=1469,86615
map,level=1425,42
maps[1425]={name="The Hinterlands",mapType=3}
maps[1453]={name="Stormwind City",mapType=3}
function GetLocale()return "enUS"end
C_Map.GetAreaInfo=function(id)if id==47 or id==348 then return "The Hinterlands" end end
C_QuestLog.GetQuestUiMapID=function()return 1425 end -- native may still expose the old objective chart
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==A and m==1425 then return .21,.54 end end
C_QuestLog.GetLogIndexForQuestID=function(q)for i,r in ipairs(held)do if r.questID==q then return i end end end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
local disabled=false
C_QuestLog.IsQuestDisabledForSession=function(q)return q==OLD and disabled end
local nativeWrites,waypointWrites=0,0
C_SuperTrack.SetSuperTrackedQuestID=function(q)native=q;nativeWrites=nativeWrites+1 end
C_Map.SetUserWaypoint=function()waypointWrites=waypointWrites+1 end
C_Map.ClearUserWaypoint=function()waypointWrites=waypointWrites+1 end
for _,s in ipairs({"ForeverVerifiedEndpoints","Quests","Walking"})do assert(loadfile("NQT/"..s..".lua"))("NQT",AT)end
local finish=assert(AT.ForeverSupplementalTurnInReferences[A][1])
assert(finish[1]==1453 and finish[5]==5384 and finish[6]==1 and finish[7]=="Brohann Caskbelly")
local function rowInfo(q,v)
 local d=assert(AT.ForeverLevelGuideQuests[q])
 return {questID=q,title=d[9],level=d[2],isComplete=v}
end
local w,f
local function open()
 AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView
end
local function row(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info.id==q then return r end end
end
local function plan()
 return AT.char.levelGuideBatchPilotRecords and AT.char.levelGuideBatchPilotRecords[guid]
end
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"missing visible button")
 b.scripts.OnClick(b,"LeftButton")
end
local function event(e,a)
 assert(w.events[e]);w.scripts.OnEvent(w,e,a);flush()
end
local function buildCensus()
 local previous=mapQueries
 local result=AT.BuildLevelGuide()
 return result,mapQueries-previous
end
local function find(result,q)
 for _,p in ipairs(result.places) do
  for _,v in ipairs(p.quests)do if v.id==q then return v,p end end
 end
end
held={rowInfo(A,false)}
rewards[A]=4550 -- simulated native payout, not a claim about the real award
objectives[A]={{type="item",itemID=6287,numFulfilled=0,numRequired=1,text="Atal'ai Tablet Fragment: 0/1",finished=false}}
offers[1425]={{questID=OLD,isQuestStart=true,startMapID=1425,x=.119,y=.468,questGiverName="Tove Redstone"}}
open();assert(w.result.currentMap==1425 and f.nextQuest==A and row(OLD).info.status=="pick_up")
click(f.start);assert(plan().map==1425 and #plan().ids==2)
local original=plan()
local _,queries=buildCensus()
assert(queries>40)
-- Movement and levelup preserve the original plan until an explicit rebuild.
-- In Stormwind a real held quest reaches its ready phase, and the old
-- unaccepted starter cannot be offered to this session now.
map,level,disabled=1453,49,true
held[1].isComplete=1
objectives[A][1].numFulfilled,objectives[A][1].finished=1,true
offers[1453]={{questID=A,isQuestStart=false,inProgress=false,uiMapID=1453,x=finish[2],y=finish[3]}}
event("ZONE_CHANGED_NEW_AREA");event("PLAYER_LEVEL_UP",49);event("QUEST_LOG_UPDATE")
assert(w.result.currentMap==1453 and w.result.level==49 and f.nextQuest==A and f.nextStatus=="turn_in")
assert(row(OLD) and not row(OLD).info.actionable and plan()==original,"newly unavailable old offer cannot hijack the saved plan")
local m,x,y,name,_,approx=AT.GetReadyQuestTurnInPoint(A,1453)
assert(m==1453 and x==finish[2] and y==finish[3] and name==finish[7] and not approx)
local function bestArea(id)
 for _,v in ipairs(f.areaPicker.rows)do if v:IsShown() and v.item and v.item.id==id then return v end end
end
local function areaControl(caption)
 for _,widget in ipairs(frames)do
  if widget.parent==f.areaPicker and widget.caption and widget.caption:GetText()==caption and widget:IsShown() then return widget end
 end
end
local beforeAreas=mapQueries
click(f.bestAreas)
local whereReady=bestArea("zone:1453")
assert(whereReady and whereReady.item.counts.turn_in==1 and whereReady.item.verified==4550
 and whereReady.item.confirmed==1 and whereReady.item.rows[1].id==A,
 "Best Areas must give the currently verified Stormwind hand-in its ready count and XP, not its old objective area")
local priorArea=bestArea("zone:1425")
assert(not priorArea or priorArea.item.verified==0,"known hand-in XP must not count twice")
click(whereReady.preview)
assert(bestArea(A).item.action=="turn_in" and bestArea(A).item.xpConfidence=="verified")
click(areaControl("All areas"))
assert(mapQueries==beforeAreas and nativeWrites==0 and waypointWrites==0)
local beforeParty=mapQueries
click(w.partyChoice);click(w.group[2]);flush()
assert(w.result.size==2 and bestArea("zone:1453").item.verified==4550 and mapQueries-beforeParty==queries,
 "party pace recomputes one ordinary census and cannot move or erase known local hand-in XP")
rewards[A]=nil;event("QUEST_DATA_LOAD_RESULT",A)
local estimate=bestArea("zone:1453").item
assert(estimate.counts.turn_in==1 and estimate.verified==0 and (estimate.estimated>0 or estimate.unknownXP==1),
 "unavailable native reward stays estimated or unknown; geography must not invent verified XP")
rewards[A]=4550;event("QUEST_DATA_LOAD_RESULT",A)
click(areaControl("Journey"))
local result,now=buildCensus();local real,category=find(result,A)
assert(category.map==1425 and real.journeyMap==1425 and real.status=="Turn in" and now==queries)
local userPin={uiMapID=1453,position={GetXY=function()return .36,.63 end}};pin=userPin
event("USER_WAYPOINT_UPDATED");assert(not f.trackNext:IsShown() and f.mapNext:IsShown() and nativeWrites==0)
click(f.mapNext);assert(openToMap==1453 and pin==userPin and waypointWrites==0)
assert(f.start:IsShown(),"a proven present-area hand-in cannot be rebuilt locally after moving from its objective zone")
-- Contradictory native coordinate can give only an approximate map
-- reference; that is not enough to enroll a new local step.
offers[1453][1].x,offers[1453][1].y=.2,.2
event("QUEST_POI_UPDATE");assert(not f.start:IsShown() and plan()==original)
assert(select(6,AT.GetReadyQuestTurnInPoint(A,1453))==true)
local beforeApprox=mapQueries
click(f.bestAreas)
local notExact=bestArea("zone:1453")
assert(not notExact or notExact.item.counts.turn_in==0,
 "an approximate conflicting turn-in must not claim actionable XP at a new location")
assert(mapQueries==beforeApprox and pin==userPin and nativeWrites==0 and waypointWrites==0)
click(areaControl("Journey"))
offers[1453][1].x,offers[1453][1].y=finish[2],finish[3]
event("QUEST_POI_UPDATE");assert(f.start:IsShown() and plan()==original)
click(f.start)
assert(plan().map==1453 and #plan().ids==1 and plan().ids[1]==A and f.nextQuest==A)
assert(f.nextRecord.journeyMap==1425 and f.nextRecord.journeyTurnInMap==1453 and not row(OLD))
-- Retain the underlying browse category; no synthetic Stormwind catalog row.
w.ShowJourneyAreaInBrowser(category)
assert(not f:IsShown() and w.mode=="zones" and w.renderedPlaceID==category.id)
-- Opening a new Journey in Stormwind also discovers the exact held hand-in.
AT.ToggleLevelGuide()
AT.char.levelGuideBatchPilotRecords[guid]=nil
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT);open()
assert(f.nextQuest==A and f.nextStatus=="turn_in" and f.start:IsShown() and not plan())
click(f.start);assert(plan().map==1453 and plan().ids[1]==A)
-- Original plan also retires a quest genuinely turned in away from its
-- anchor without moving that anchor or promoting a stale old offer.
AT.ToggleLevelGuide()
AT.char.levelGuideBatchPilotRecords[guid]=original
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT);open();assert(f.resume:IsShown())
click(f.resume)
local resumed=plan()
assert(f.nextQuest==A and resumed.batch==original.batch and resumed.map==1425 and #resumed.ids==2)
held={};offers[1453]={};event("QUEST_TURNED_IN",A);event("QUEST_LOG_UPDATE")
assert(row(A).info.status=="turned_in" and not f.nextQuest and not f.start:IsShown() and plan()==resumed)
assert(AT.char.levelGuideTurnIns[A] and pin==userPin and nativeWrites==0 and waypointWrites==0 and native==0)
-- A different character opening its own journey does not inherit completion,
-- old plan/anchor, or previous location. Represents independent character data.
local priorCharacter=AT.char
AT.ToggleLevelGuide()
AT.char={}
guid,level,map,pin="Player-123-5301",50,1446,nil
held={rowInfo(8366,false)};offers={}
C_QuestLog.GetQuestUiMapID=function()return 1446 end
open();assert(f.nextQuest==8366 and f.nextStatus=="objectives" and not plan())
assert(not AT.char.levelGuideTurnIns and priorCharacter.levelGuideTurnIns[A] and nativeWrites==0 and waypointWrites==0)
-- A saved plan with multiple held objectives must not advise an old-zone
-- objective ahead of a proven hand-in after moving. Confirm both active and
-- cold-resume behavior using the exact second Hinterlands quest and NPC row.
local B=86616 -- Repurposed Totems, Farseer Maret Firetend, The Hinterlands
local finishB=assert(AT.ForeverSupplementalTurnInReferences[B][1])
assert(finishB[1]==1425 and finishB[5]==270263 and finishB[6]==1 and finishB[7]=="Farseer Maret Firetend")
AT.ToggleLevelGuide()
AT.char={}
guid,level,map,pin="Player-123-5360",48,1425,nil
C_QuestLog.GetQuestUiMapID=function()return 1425 end
C_QuestLog.GetNextWaypointForMap=function(q,m)
 if (q==A or q==B) and m==1425 then return .21,.54 end
end
rewards[A],rewards[B]=1000,8500 -- illustrative native XP readings, not fixed quest payouts
objectives[A]={{type="item",itemID=6287,numFulfilled=0,numRequired=1,text="Atal'ai Tablet Fragment: 0/1",finished=false}}
objectives[B]={{type="item",itemID=279225,numFulfilled=11,numRequired=12,text="Repurposed Totem: 11/12",finished=false}}
held={rowInfo(B,false),rowInfo(A,false)}
offers={}
open()
assert(f.nextQuest==B and f.nextStatus=="objectives")
click(f.start)
local travelPlan=assert(plan())
assert(travelPlan.map==1425 and travelPlan.ids[1]==B and travelPlan.ids[2]==A)
local outboundPin={uiMapID=1453, position={GetXY=function()return .36,.63 end}}
map,pin=1453,outboundPin
event("ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==B and f.nextStatus=="objectives" and plan()==travelPlan,
 "when no local action is proven, retain the existing held plan order")
-- The first saved quest is still in progress in the Hinterlands. The other
-- quest completes and the Stormwind hand-in now has independent exact proof.
held[2].isComplete=1
objectives[A][1].numFulfilled,objectives[A][1].finished=1,true
offers[1453]={{questID=A,isQuestStart=false,inProgress=false,uiMapID=1453,x=.20,y=.20}}
event("QUEST_LOG_UPDATE")
assert(f.nextQuest==B and f.nextStatus=="objectives" and plan()==travelPlan and row(A).info.status=="turn_in",
 "contradictory local points do not promote a ready but unverified turn-in")
offers[1453][1].x,offers[1453][1].y=finish[2],finish[3]
event("QUEST_POI_UPDATE")
assert(f.nextQuest==A and f.nextStatus=="turn_in" and f.rows[1].info.id==A and plan()==travelPlan,
 "proven local Stormwind hand-in must outrank the still-held remote Hinterlands objective")
assert(f.mapNext:IsShown() and not f.trackNext:IsShown())
click(f.mapNext);assert(openToMap==1453 and pin==outboundPin and nativeWrites==0 and waypointWrites==0)
local savedReady,savedHUDReady=C_QuestLog.ReadyForTurnIn,AT.IsQuestReadyForTurnIn
local nowReady=false
C_QuestLog.ReadyForTurnIn=function(q)if q==A then return nowReady end;if savedReady then return savedReady(q) end end
AT.IsQuestReadyForTurnIn=function(q)if q==A then return true end;if savedHUDReady then return savedHUDReady(q) end end
objectives[A][1].numFulfilled,objectives[A][1].finished=0,false
objectives[A][1].text="Atal'ai Tablet Fragment: 0/1"
openToMap=nil
assert(held[2].isComplete==1 and row(A).info.status=="turn_in","expected stale rendered and native markers")
click(f.mapNext)
assert(not openToMap and plan()==travelPlan and pin==outboundPin and nativeWrites==0 and waypointWrites==0,
 "stale Map action opened the hand-in despite explicit native not-ready and live incomplete item")
assert(row(A).info.status=="objectives" and f.nextQuest==B and plan()==travelPlan,
 "the refreshed Journey still recommends a false Brohann hand-in from stale native and HUD bits")
objectives[A][1].itemID=279225;event("QUEST_LOG_UPDATE",A)
assert(f.nextQuest==A and f.nextStatus=="turn_in","a coherent but wrong typed item is not rollback proof")
objectives[A][1].itemID=6287
objectives[A][1].numRequired=nil;event("QUEST_LOG_UPDATE",A)
assert(f.nextQuest==A and f.nextStatus=="turn_in","an unreadable objective is not a native rollback proof")
objectives[A][1].numRequired=1
nowReady=nil;openToMap=nil
event("QUEST_LOG_UPDATE",A)
assert(f.nextQuest==A and f.nextStatus=="turn_in")
click(f.mapNext)
assert(openToMap==1453,"nil native readiness is not an explicit veto of held-ready fallback")
nowReady=true;openToMap=nil
event("QUEST_LOG_UPDATE",A)
assert(f.nextQuest==A and f.nextStatus=="turn_in","a positive native Ready answer must beat the old counter")
objectives[A][1].numFulfilled,objectives[A][1].finished=1,true
objectives[A][1].text="Atal'ai Tablet Fragment: 1/1"
click(f.mapNext)
assert(openToMap==1453 and pin==outboundPin and nativeWrites==0 and waypointWrites==0)
C_QuestLog.ReadyForTurnIn,AT.IsQuestReadyForTurnIn=savedReady,savedHUDReady
AT.ToggleLevelGuide();assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT);open();flush()
assert(f.resume:IsShown() and not f.nextQuest);click(f.resume)
assert(f.nextQuest==A and f.nextStatus=="turn_in" and plan().map==1425 and plan().ids[1]==B and plan().ids[2]==A,
 "resume must reuse the real present-area priority without reshuffling persisted IDs")
local resumedTravel=plan()
held={rowInfo(B,false)};offers={}
event("QUEST_TURNED_IN",A)
assert(f.nextQuest==B and f.nextStatus=="objectives" and row(A).info.status=="turned_in" and plan()==resumedTravel,
 "after the local hand-in, the remaining held objective must become next")
assert(pin==outboundPin and nativeWrites==0 and waypointWrites==0 and native==0)

-- Explicitly selecting Rhapsody's Tale in the Browse layout should
-- preview its current objective and then its authentic turn-in, without
-- changing the assigned Hinterlands category or the user's tracking.
AT.ToggleLevelGuide()
AT.char={}
guid,level,map,pin="Player-123-5400",48,1425,nil
held={rowInfo(A,false)};offers={}
objectives[A]={{type="item",itemID=6287,numFulfilled=0,numRequired=1,text="Atal'ai Tablet Fragment: 0/1",finished=false}}
local hasNativeObjective,objectiveX=true,.212
C_QuestLog.GetNextWaypointForMap=function(q,m)
 if q==A and m==1425 and hasNativeObjective then return objectiveX,.541 end
end
open();flush()
local _,browseCategory=find(w.result,A)
assert(browseCategory.map==1425)
w.ShowJourneyAreaInBrowser(browseCategory)
w.inQuestLog:SetChecked(false);click(w.inQuestLog)
local function browseRow(id)
 for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
click(browseRow(A))
assert(w.art.destination and w.art.destination.map==1425 and w.art.destination.x==.212
 and w.art.destination.y==.541 and w.art.pin:IsShown(),
 "selected held quest with a native objective must show its exact objective on the internal map")
assert(w.objectives.start:GetText():find("Objective",1,true) and w.mapButton.map==1425)
click(w.mapButton);assert(openToMap==1425)
local function hidden()
 assert(not w.selectedQuest and not w.art.destination and not w.art.pin:IsShown()
  and not w.mapButton.quest and not w.objectives.start:IsShown(),
  "filtered quest must expose no active detail, pin or direct Map action")
end
local function restored()
 assert(w.selectedQuest==A and w.renderedPlaceID==browseCategory.id and w.objectives.title:GetText()=="Rhapsody's Tale"
  and w.art.destination and w.art.destination.map==1425 and w.art.pin:IsShown(),
  "clearing a temporary Browse filter must restore the same still-valid quest and verified objective")
end
assert(browseRow(A).record.kind=="collect")
click(w.badges[1]);hidden() -- Kill temporarily hides this collection objective.
click(w.badges[1]);restored()
w.inQuestLog:SetChecked(true);click(w.inQuestLog);hidden()
objectiveX=.219;event("QUEST_LOG_UPDATE");hidden()
w.inQuestLog:SetChecked(false);click(w.inQuestLog);restored()
assert(w.art.destination.x==.219,"unhiding must use fresh native evidence, not the old selected coordinates")
w.search:SetText("Westfall");hidden()
w.search:SetText("");restored()
click(w.partyChoice);click(w.group[3]);flush()
assert(w.result.size==3);restored()
-- An explicit different area overrides the old remembered quest, unlike
-- entering and clearing a temporary filter or changing the same party pace.
w.search:SetText("Westfall")
local otherArea
for _,v in ipairs(w.areas)do if v:IsShown() and v.place and v.place.map==1436 then otherArea=v;break end end
click(otherArea);w.search:SetText("");hidden()
w.ShowJourneyAreaInBrowser(browseCategory);click(browseRow(A));restored()
hasNativeObjective=false;event("QUEST_LOG_UPDATE")
assert(w.selectedQuest==A and not w.art.destination and not w.art.pin:IsShown(),
 "native objective withdrawal must clear the old exact preview")
pin=outboundPin
map=1453;event("ZONE_CHANGED_NEW_AREA")
held[1].isComplete=1;objectives[A][1].numFulfilled,objectives[A][1].finished=1,true
offers[1453]={{questID=A,isQuestStart=false,inProgress=false,uiMapID=1453,x=finish[2],y=finish[3]}}
w.scripts.OnEvent(w,"QUEST_LOG_UPDATE") -- rendering is intentionally still queued
assert(w.mapButton.map==1425 and w.selectedQuest==A)
click(w.mapButton);assert(openToMap==1453,"held Map click must revalidate readiness even before the queued redraw")
offers[1453][1].x,offers[1453][1].y=.20,.20
flush()
assert(w.selectedQuest==A and not w.art.destination and not w.art.pin:IsShown(),
 "conflicting / approximate hand-in is chart-only, not an exact selected pin")
assert(w.mapButton.map==1453 and w.objectives.start:GetText():find("Turn in",1,true))
offers[1453][1].x,offers[1453][1].y=finish[2],finish[3]
event("QUEST_POI_UPDATE")
assert(w.selectedQuest==A and w.renderedPlaceID==browseCategory.id and w.mode=="zones")
assert(w.art.destination and w.art.destination.map==1453 and w.art.destination.x==finish[2]
 and w.art.destination.y==finish[3] and w.art.pin:IsShown(),
 "readiness and later matching native proof must move the marker to the actual Stormwind turn-in")
assert(w.objectives.start:GetText():find("Brohann Caskbelly",1,true) and w.mapButton.map==1453)
assert(w.art.pin.marker.texture=="Interface\\GossipFrame\\ActiveQuestIcon")
local phaseNavQueries=mapQueries
event("USER_WAYPOINT_UPDATED");event("SUPER_TRACKING_CHANGED")
assert(mapQueries==phaseNavQueries and w.art.destination.map==1453,
 "cached held preview should not rescan POIs on navigation-only redraws")
click(w.mapButton);assert(openToMap==1453 and pin==outboundPin)
w.inQuestLog:SetChecked(true);click(w.inQuestLog);hidden()
held={};offers={};event("QUEST_TURNED_IN",A)
w.inQuestLog:SetChecked(false);click(w.inQuestLog)
assert(not w.selectedQuest and not w.art.destination and not w.art.pin:IsShown(),
 "the selected marker retires when the quest is truly turned in")
assert(pin==outboundPin and nativeWrites==0 and waypointWrites==0 and native==0)

print(("MEASURE: %d native map queries per new census, before and after cross-zone discovery"):format(queries))
print("PASS actual 1469 moved/reloaded hand-in, native pin safety, temporary Browse filters and party pace, fresh objective/map restoration, and genuine retirement")
-- Live native Continue/Reward can prove a real held turn-in before the cached
-- objective state (and ReadyForTurnIn) updates. Test a carried quest whose
-- genuine recipient is now local but whose objective chart is still remote.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5521",1425,48
held={rowInfo(A,false)};offers={};pin=outboundPin;rewards[A]=4550
objectives[A]={{type="item",itemID=6287,numFulfilled=1,numRequired=1,text="Atal'ai Tablet Fragment: 1/1",finished=true}}
C_QuestLog.ReadyForTurnIn=function()return false end
C_QuestLog.IsComplete=function()return false end
local progressPanel,rewardPanel,canFinish,npcPresent,fromPlayer=false,false,false,false,false
local progressControl,rewardControl=true,true
local dialogID,dialogActor=A,"Brohann Caskbelly"
local dialogReads=0
QuestFrameProgressPanel={IsVisible=function()return progressPanel end}
QuestFrameCompleteButton={IsVisible=function()return progressControl end}
QuestFrameRewardPanel={IsVisible=function()return rewardPanel end}
QuestFrameCompleteQuestButton={IsVisible=function()return rewardControl end}
function UnitExists(unit)return unit=="questnpc" and npcPresent end
function UnitIsPlayer(unit)if unit=="questnpc" then return fromPlayer end end
function UnitName(unit)if unit=="questnpc" and npcPresent then return dialogActor end end
function GetQuestID()dialogReads=dialogReads+1;return dialogID end
function IsQuestCompletable()return canFinish end
local function notReady()
 local q=assert(find(w.result,A))
 assert(q.status=="In log" and q.journeyTurnInMap==nil)
end
open();flush();notReady()
click(f.start)
local unchanged=plan()
map=1453;event("ZONE_CHANGED_NEW_AREA");notReady()
assert(dialogReads==0)
progressPanel,npcPresent=true,true
event("QUEST_PROGRESS");notReady()
canFinish=true
local queryBase=mapQueries
w.scripts.OnEvent(w,"QUEST_LOG_UPDATE")
w.scripts.OnEvent(w,"QUEST_PROGRESS",A)
flush()
local readyNow,category=find(w.result,A)
assert(readyNow and readyNow.status=="Turn in" and readyNow.journeyTurnInMap==1453 and category.map==1425,
 "authoritative NPC continuation is ready now; stale objective chart/row must not hide local hand-in")
assert(readyNow.journeyDialogActor=="Brohann Caskbelly" and f.nextQuest==A and row(A).info.status=="turn_in"
 and AT.GetLevelGuideActionText(readyNow)=="Turn in to Brohann Caskbelly." and plan()==unchanged)
assert(mapQueries-queryBase==queries and dialogReads==1,"one coalesced census and no open-dialog queries in background")
assert(not AT.GetReadyQuestTurnInPoint(A,1453),"dialog does not grant the walking/route resolver any coordinates")
assert(f.mapNext:IsShown() and not f.trackNext:IsShown(),"phase exposes a passive current chart but no remote waypoint")
openToMap=nil
click(f.mapNext)
assert(openToMap==1453 and nativeWrites==0 and waypointWrites==0 and pin==outboundPin)
click(w.tabs.zones)
w.inQuestLog:SetChecked(true);click(w.inQuestLog)
click(w.batchTab);click(f.bestAreas)
local current=assert(bestArea("zone:1453")).item
local previous=bestArea("zone:1425")
assert(current.counts.turn_in==1 and current.verified==4550 and current.rows[1].id==A)
assert(not previous or previous.item.verified==0,"observed local dialogue cannot credit both charts")

-- Best Areas must let the player inspect the exact ranked hand-in, without
-- sending them to the separate Browse area that follows the original category.
-- The ordinary Browse preference still hides held quests by default.
local beforeBrowse=w.selection
assert(w.inQuestLog:GetChecked() and not w.selectedQuest)
local area=assert(bestArea("zone:1453"))
click(area.preview)
local function ranked(mapQ)
 for _,r in ipairs(f.areaPicker.rows) do
  if r:IsShown() and r.item and r.item.id==mapQ then return r end
 end
end
local rankedReady=assert(ranked(A))
assert(rankedReady.item.action=="turn_in" and rankedReady.map and rankedReady.map:IsShown(),
 "Best Areas confirms #1469 in Stormwind but has no Map control on the exact recommendation")
local visitBefore=mapQueries
openToMap=nil
click(rankedReady.map)
assert(openToMap==1453 and mapQueries-visitBefore==queries,
 "passive ranked hand-in opens the actual recipient chart after one fresh census")
assert(f.areaPicker:IsShown() and w.selection==beforeBrowse and not w.selectedQuest and w.inQuestLog:GetChecked()
 and plan()==unchanged and pin==outboundPin and nativeWrites==0 and waypointWrites==0 and native==0,
 "ranked chart preview must not change held filters, Browse, saved membership, or navigation")
local noScan=mapQueries
event("USER_WAYPOINT_UPDATED");event("SUPER_TRACKING_CHANGED")
assert(mapQueries==noScan,"ranked chart preview cannot add recurring map scans")
-- The displayed action loses its verified phase before the coalesced pass.
-- The old button must not reinterpret it as an objective or the starter.
progressPanel,canFinish=false,false
w.scripts.OnEvent(w,"QUEST_FINISHED",A)
openToMap=nil
click(rankedReady.map)
assert(not openToMap and not ranked(A),
 "an expired ready action cannot open the old hand-in chart or be rebound to the current objective")
flush();assert(not ranked(A))
progressPanel,canFinish=true,true
event("QUEST_PROGRESS",A)
assert(ranked(A) and ranked(A).map:IsShown())
print("PASS ranked #1469 passive actual hand-in chart, stale-phase refusal, same Browse filter and native pin")
click(areaControl("Journey"))
-- Progress closes when Continue leads to the reward panel. There is still
-- authoritative process evidence while generic quest readiness lags.
progressPanel,canFinish,rewardPanel=false,false,true
event("QUEST_COMPLETE",A)
assert(row(A).info.status=="turn_in")
readyNow,category=find(w.result,A)
w.ShowJourneyAreaInBrowser(category)
w.inQuestLog:SetChecked(false);click(w.inQuestLog);click(browseRow(A))
assert(w.selectedQuest==A and w.mapButton.map==1453 and not w.art.destination and not w.art.pin:IsShown(),
 "the verified chart is useful in Browse but cannot produce an exact spot by itself")
assert(w.objectives.start:GetText():find("Turn in",1,true))
click(w.batchTab)
-- A stale getter alone, hidden/disabled contexts, shared-player token, or a
-- different active quest ID must not promote this exact held objective.
rewardControl=false;event("QUEST_COMPLETE");notReady()
rewardControl=true;fromPlayer=true;event("QUEST_COMPLETE");notReady()
fromPlayer=false;npcPresent=false;event("QUEST_COMPLETE");notReady()
npcPresent=true;dialogID=A+.5;event("QUEST_COMPLETE");notReady()
dialogID=OLD;event("QUEST_COMPLETE");notReady()
dialogID=A;rewardPanel=false;event("QUEST_FINISHED");notReady()
rewardPanel=true;event("QUEST_COMPLETE")
assert(row(A).info.status=="turn_in")
held={};event("QUEST_TURNED_IN",A)
assert(row(A).info.status=="turned_in" and not f.nextQuest and not find(w.result,A) and plan()==unchanged)
assert(nativeWrites==0 and waypointWrites==0 and pin==outboundPin)
print("PASS genuine #1469 native progress/reward promotion across charts, planned ready XP once, standalone route/pin unchanged and stale proof expires")

-- This real delivery starts at the Tanaris gravestone and goes to Linken
-- in Un'Goro. The user can open Journey for the first time while still in
-- Tanaris. No local NPC or map offer is needed for this actually held work.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5631",1446,52
local SWORD,LOCAL,OTHER_FINISH=3914,8366,5150
local turnDone={}
QuestFrameProgressPanel,QuestFrameRewardPanel=nil,nil
UnitExists=function()return false end
C_QuestLog.GetQuestUiMapID=function(q)return (q==SWORD or q==OTHER_FINISH) and 1449 or 1446 end
C_QuestLog.IsQuestFlaggedCompleted=function(q)
 return turnDone[q]==true or q~=SWORD and q~=LOCAL and q~=OTHER_FINISH
end
C_QuestLog.ReadyForTurnIn=function(q)
 for _,r in ipairs(held) do if r.questID==q then return r.isComplete==1 end end
 return false
end
C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
offers,objectives={},{}
native=0
pin={uiMapID=1446,position={GetXY=function()return .51,.34 end}}
local myTanarisPin=pin
local expected=assert(AT.ForeverVerifiedEndpointReferences[SWORD][1])
assert(expected[1]==1449 and expected[5]==8737 and expected[7]=="Linken")
rewards[SWORD]=4750
held={rowInfo(SWORD,1)}
available=1 -- a held turn-in requires no new log slot
open();flush()
local outside,previousPlace=find(w.result,SWORD)
assert(outside and outside.held and outside.status=="Turn in" and previousPlace.map==1449)
local m,x,y=AT.GetReadyQuestTurnInPoint(SWORD,1446)
assert(m==1449 and x==expected[2] and y==expected[3],"real standalone destination must be available")
assert(f.nextQuest==SWORD and f.nextStatus=="turn_in" and f.mapNext:IsShown() and not f.trackNext:IsShown(),
 "cold Tanaris Journey has no next action for this exact held Un'Goro delivery despite a verified destination")
local function guideLine(offset)
 for _,font in ipairs(fonts) do
  if font.parent==f and font.point and font.point[1]=="TOPLEFT" and font.point[3]==offset then return font:GetText() end
 end
 error("expected live Journey text")
end
assert(guideLine(-61):find("Next area:",1,true)
 and guideLine(-79):find("Turn in to Linken in Un'Goro Crater.",1,true))
openToMap=nil
local reads=mapQueries
click(f.mapNext)
assert(openToMap==1449 and mapQueries-reads==queries and not plan()
 and pin==myTanarisPin and nativeWrites==0 and waypointWrites==0,
 "the handoff opens only the verified adjoining chart, without a save, track or pin")
reads=mapQueries
event("USER_WAYPOINT_UPDATED");event("SUPER_TRACKING_CHANGED")
assert(mapQueries==reads,"handoff renderer must not scan quest maps on navigation-only refreshes")
local nativeTurnIn=AT.GetReadyQuestTurnInPoint
AT.GetReadyQuestTurnInPoint=function(q,...)
 if q==SWORD then return 1446,.51,.34,"Linken",true,true end
 return nativeTurnIn(q,...)
end
event("QUEST_LOG_UPDATE")
assert(not f.nextQuest and not f.mapNext:IsShown(),"a matching name on a conflicting chart is not a proven hand-in")
AT.GetReadyQuestTurnInPoint=nativeTurnIn
local outdoors=IsInInstance
function IsInInstance()return true,"party" end
event("PLAYER_ENTERING_WORLD")
assert(not f.nextQuest and not f.mapNext:IsShown(),"no suggested outdoor transfer when instance state forbids it")
IsInInstance=outdoors
event("PLAYER_ENTERING_WORLD")
assert(f.nextQuest==SWORD)
held[1].isComplete=false
w.scripts.OnEvent(w,"QUEST_LOG_UPDATE")
openToMap=nil
click(f.mapNext);flush()
assert(not openToMap and not f.nextQuest and not f.mapNext:IsShown(),
 "a previously ready row cannot open a different phase after the authoritative log changes")
held={rowInfo(SWORD,1),rowInfo(OTHER_FINISH,1)}
event("QUEST_LOG_UPDATE")
assert(AT.GetReadyQuestTurnInPoint(OTHER_FINISH,1446)==1449)
assert(not f.nextQuest and not f.mapNext:IsShown(),"two independent unfinished hand-ins cannot be chosen arbitrarily")
-- The same journey can perform genuine local work first, then show the
-- held adjacent destination without enrolling it into the saved local plan.
available=25
held={rowInfo(LOCAL,1),rowInfo(SWORD,1)}
event("QUEST_LOG_UPDATE")
assert(f.nextQuest==LOCAL and f.nextStatus=="turn_in")
click(f.start)
local tanarisBatch=assert(plan())
assert(tanarisBatch.map==1446 and tanarisBatch.ids[1]==LOCAL and not row(SWORD))
held={rowInfo(SWORD,1)};turnDone[LOCAL]=true
event("QUEST_TURNED_IN",LOCAL)
assert(f.nextQuest==SWORD and f.nextStatus=="turn_in" and row(LOCAL).info.status=="turned_in"
 and not row(SWORD) and plan()==tanarisBatch and f.mapNext:IsShown() and not f.trackNext:IsShown())
map=1449;event("ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==SWORD and f.nextStatus=="turn_in" and not row(SWORD) and plan()==tanarisBatch
 and f.mapNext:IsShown() and not f.trackNext:IsShown(),
 "arrival must retain the same verified hand-in without auto-enrolling it")
QuestFrameProgressPanel={IsVisible=function()return true end}
QuestFrameCompleteButton={IsVisible=function()return true end}
UnitExists=function(unit)return unit=="questnpc"end
UnitIsPlayer=function(unit)return false end
UnitName=function(unit)if unit=="questnpc" then return "Linken" end end
GetQuestID=function()return SWORD end
IsQuestCompletable=function()return true end
event("QUEST_PROGRESS",SWORD)
assert(f.nextQuest==SWORD and f.heldHandoff.actor=="Linken" and plan()==tanarisBatch and guideLine(-61):find("Here now:",1,true))
openToMap=nil;click(f.mapNext)
assert(openToMap==1449 and pin==myTanarisPin and nativeWrites==0 and waypointWrites==0)
held={};turnDone[SWORD]=true
event("QUEST_TURNED_IN",SWORD)
assert(not f.nextQuest and not f.mapNext:IsShown() and plan()==tanarisBatch
 and pin==myTanarisPin and nativeWrites==0 and waypointWrites==0)
print("PASS exact Linken handoff Tanaris to Un'Goro: cold/full log, stale and competing guards, local priority, arrival and genuine turn-in without ownership changes")

-- This exact ready delivery is catalogued in Hinterlands but can only pay
-- out in Stormwind. Keep the real local Totems objective ahead of it.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5821",1425,48
local REMOTE,LOCALWORK=1469,86616
QuestFrameProgressPanel,QuestFrameRewardPanel,QuestFrameCompleteButton=nil,nil,nil
UnitExists=function()return false end
C_QuestLog.GetQuestUiMapID=function(q)if q==REMOTE or q==LOCALWORK then return 1425 end end
C_QuestLog.GetNextWaypointForMap=nil
local retired={}
C_QuestLog.IsQuestFlaggedCompleted=function(q)
 return retired[q]==true or q~=REMOTE and q~=LOCALWORK
end
C_QuestLog.IsQuestDisabledForSession=function()return false end
local outdoorPin={uiMapID=1425,position={GetXY=function()return .26,.47 end}}
pin,native=outdoorPin,0
held={rowInfo(REMOTE,1),rowInfo(LOCALWORK,false)}
offers,objectives={},{}
rewards[REMOTE],rewards[LOCALWORK]=3850,4225 -- simulated exact client responses
objectives[REMOTE]={{type="item",itemID=6287,numRequired=1,numFulfilled=1,finished=true}}
objectives[LOCALWORK]={{type="item",itemID=279225,numRequired=12,numFulfilled=11,finished=false}}
local remoteFinish=assert(AT.ForeverSupplementalTurnInReferences[REMOTE][1])
local localFinish=assert(AT.ForeverSupplementalTurnInReferences[LOCALWORK][1])
assert(remoteFinish[1]==1453 and remoteFinish[5]==5384 and remoteFinish[7]=="Brohann Caskbelly")
assert(localFinish[1]==1425 and localFinish[5]==270263 and localFinish[7]=="Farseer Maret Firetend")
open();flush()
local remoteQuest,catalog=find(w.result,REMOTE)
assert(catalog.map==1425 and remoteQuest.journeyMap==1425 and remoteQuest.status=="Turn in")
local target,actor=AT.GetLevelGuideReadyHandoff(remoteQuest,1425,w.result)
assert(target==1453 and actor=="Brohann Caskbelly","fixture requires independently confirmed remote ready recipient")
assert(f.nextQuest==LOCALWORK and f.nextStatus=="objectives",
 "an already-ready Stormwind delivery displaced real Hinterlands work in a fresh Journey")
do
 local o=objectives[LOCALWORK][1]
 local function liveRow()
  local data,live=AT.GetLevelGuideObjectiveRows(LOCALWORK)
  return data[1],live
 end
 local first,live=liveRow()
 assert(live and first.text=="Vilebranch Totem: 11/12" and first.item==279225,"real held progress replaced by blank/zero")
 assert(guideLine(-79):find("Vilebranch Totem: 11/12",1,true) and f.detailBody:GetText():find("11/12",1,true))
 o.numFulfilled=9;event("QUEST_LOG_UPDATE",LOCALWORK)
 assert(guideLine(-79):find("9/12",1,true) and f.detailBody:GetText():find("9/12",1,true))
 o.text="Localized client wording";event("QUEST_LOG_UPDATE",LOCALWORK)
 assert(f.detailBody:GetText():find(o.text,1,true) and not f.detailBody:GetText():find("9/12",1,true))
 o.text=nil
 o.objectID,o.itemID=o.itemID,nil
 event("QUEST_LOG_UPDATE",LOCALWORK)
 first,live=liveRow()
 assert(live and first.text=="Vilebranch Totem: 9/12" and first.item==279225
  and first.kind=="collect" and f.detailBody:GetText():find("9/12",1,true),
  "exact live collectible object identity lost the native held progress in Journey and details")
 o.objectId=279225
 first,live=liveRow();assert(live and first.item==279225 and first.text=="Vilebranch Totem: 9/12")
 o.itemId=279225
 first,live=liveRow();assert(live and first.item==279225)
 for _,case in ipairs({{"objectID",555},{"objectId",555},{"itemId",555},{"itemID",555},{"numRequired",11},
  {"numFulfilled",13},{"numFulfilled",1.5},{"finished",true},{"type","monster"}}) do
  local key,val=unpack(case);local old=o[key];o[key]=val
  assert(not select(2,liveRow()),"contradictory or incoherent native objective: "..key)
  o[key]=old
 end
 o.itemId=nil
 o.numFulfilled=12
 assert(not select(2,liveRow()),"a full counter with false completed bit must not claim live credit")
 o.finished=true
 first,live=liveRow();assert(live and first.done and first.text=="Vilebranch Totem: 12/12")
 o.numFulfilled,o.finished=9,false
 o.text="Literal native objective"
 first,live=liveRow()
 assert(live and first.text==o.text,"native objective wording remains authoritative")
 o.text=nil
 local oldLocale,oldItem,oldItemInfo=GetLocale,C_Item,GetItemInfo
 GetLocale=function()return "deDE" end
 C_Item,GetItemInfo={},nil
 assert(not select(2,liveRow()),"a known item identity cannot manufacture a name in an unknown locale")
 GetLocale,C_Item,GetItemInfo=oldLocale,oldItem,oldItemInfo
 local index=C_QuestLog.GetLogIndexForQuestID
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==LOCALWORK then return 1 end return index(q) end
 assert(not select(2,liveRow()),"another indexed row cannot authorize the new display fallback")
 C_QuestLog.GetLogIndexForQuestID=index
 held[2].isHidden=true
 assert(not select(2,liveRow()),"hidden held rows cannot authorize the new display fallback")
 held[2].isHidden=false
 o.itemID,o.objectID,o.objectId=o.objectID,nil,nil
 assert(nativeWrites==0 and waypointWrites==0 and not plan() and pin==outdoorPin)
 print("PASS exact native object-only collectible preserves live count and label without expanding ready or navigation authority")
 for _,case in ipairs({{"objectID",555},{"itemID",555},{"numRequired",11},{"numFulfilled",-1},{"numFulfilled",1.5},{"finished",true}}) do
  local key,val=unpack(case);local old=o[key];o[key]=val
  assert(not select(2,liveRow()),"invalid counter or mismatched ID was promoted to live progress: "..key)
  o[key]=old
 end
 o.numFulfilled=11;event("QUEST_LOG_UPDATE",LOCALWORK)
 assert(nativeWrites==0 and waypointWrites==0 and not plan())
end
print("PASS live textless item progress, exact ID/goal/phase gates, native wording priority and passive recount")
local ordinaryCensus=mapQueries
event("QUEST_LOG_UPDATE",REMOTE)
assert(mapQueries-ordinaryCensus==queries,"remote eligibility must reuse the normal map census")
local noExtra=mapQueries
event("USER_WAYPOINT_UPDATED");event("SUPER_TRACKING_CHANGED")
assert(mapQueries==noExtra and f.nextQuest==LOCALWORK)
-- No deferral from a same-name actor on a conflicting chart or an
-- uncorroborated remote name. These are not alternative valid payouts.
local readRecipient=AT.GetReadyQuestTurnInPoint
for _,mismatch in ipairs({{1453,"Unknown Recipient"},{1425,"Brohann Caskbelly"}}) do
 AT.GetReadyQuestTurnInPoint=function(q,...)
  if q==REMOTE then return mismatch[1],.69,.4,mismatch[2],true,true end
  return readRecipient(q,...)
 end
 event("QUEST_LOG_UPDATE",REMOTE)
 assert(not find(w.result,REMOTE).journeyReadyElsewhere)
end
AT.GetReadyQuestTurnInPoint=readRecipient
event("QUEST_LOG_UPDATE",REMOTE)
assert(f.nextQuest==LOCALWORK)
-- The player loses the item after the last observed ready phase, before the
-- queued quest event. Open Best Areas now, using the newer exact native row.
held[1].isComplete=false
objectives[REMOTE][1].finished,objectives[REMOTE][1].numFulfilled=false,0
C_QuestLog.GetLogIndexForQuestID=function(id)
 for i,r in ipairs(held) do if r.questID==id then return i end end
end
local beforeOpen=mapQueries
click(f.bestAreas)
local premature=bestArea("zone:1453")
assert((not premature or premature.item.counts.turn_in==0) and mapQueries-beforeOpen==queries,
 "Best Areas exposed an obsolete ready payout before the queued quest-log update")
click(assert(areaControl("Journey")))
local readyAPI,indexAPI=C_QuestLog.ReadyForTurnIn,C_QuestLog.GetLogIndexForQuestID
local function readySignal(value)
 C_QuestLog.ReadyForTurnIn=function(q)if q==REMOTE then return value end return readyAPI and readyAPI(q) end
end
local function mustNotRefresh()
 local before=mapQueries
 click(f.bestAreas)
 local ranked=bestArea("zone:1453")
 assert((not ranked or not ranked.item.counts.turn_in or ranked.item.counts.turn_in==0) and mapQueries==before,
  "cold, false, or unrelated readiness cannot claim a payout or recensus")
 click(assert(areaControl("Journey")))
end
readySignal(false);mustNotRefresh()
readySignal(nil);mustNotRefresh()
readySignal(0);mustNotRefresh()
readySignal(1)
C_QuestLog.GetLogIndexForQuestID=function(q)if q==REMOTE then return 2 end return indexAPI(q) end
mustNotRefresh()
C_QuestLog.GetLogIndexForQuestID=indexAPI
objectives[REMOTE][1].finished,objectives[REMOTE][1].numFulfilled=true,1 -- log row deliberately stale
local beforeReadyOpen=mapQueries
click(f.bestAreas)
local freshNative=bestArea("zone:1453")
assert(freshNative and freshNative.item.counts.turn_in==1 and mapQueries-beforeReadyOpen==queries,
 "Best Areas discarded affirmative native readiness while the same exact held row was stale")
local settled=mapQueries
click(assert(areaControl("Journey")));click(f.bestAreas)
assert(mapQueries==settled and bestArea("zone:1453").item.counts.turn_in==1,
 "stable native readiness should not cause another census")
assert(not plan() and pin==outdoorPin and writes==0)
click(assert(areaControl("Journey")))
C_QuestLog.ReadyForTurnIn=readyAPI
print("PASS exact #1469 late affirmative native readiness refreshes Best Areas once, keeps no idle census or native writes")

held[1].isComplete=1
objectives[REMOTE][1].finished,objectives[REMOTE][1].numFulfilled=true,1
event("QUEST_LOG_UPDATE",REMOTE)
assert(f.nextQuest==LOCALWORK and not plan() and pin==outdoorPin)
local beforeRank=mapQueries
click(f.bestAreas)
local allRanked=areaControl("All areas")
if allRanked then click(allRanked) end
local sourceCard=assert(bestArea("zone:1425"))
local targetCard=assert(bestArea("zone:1453"),"known Stormwind payout is still in the Hinterlands")
assert(targetCard.item.verified==3850 and targetCard.item.counts.turn_in==1 and targetCard.item.rows[1].id==REMOTE)
assert(sourceCard.item.verified==4225 and sourceCard.item.counts.objective==1 and sourceCard.item.counts.turn_in==0)
assert(mapQueries==beforeRank)
click(targetCard.preview)
local payout=assert(bestArea(REMOTE))
assert(payout.item.action=="turn_in" and payout.chart==1453 and payout.map:IsShown())
openToMap=nil;click(payout.map)
assert(openToMap==1453 and not plan() and pin==outdoorPin and nativeWrites==0 and waypointWrites==0)
local priorHandler=payout.map.scripts.OnClick
held[1].isComplete=false
objectives[REMOTE][1].finished,objectives[REMOTE][1].numFulfilled=false,0
openToMap=nil
priorHandler(payout.map,"LeftButton");flush()
assert(not openToMap and not bestArea(REMOTE))
held[1].isComplete=1
objectives[REMOTE][1].finished,objectives[REMOTE][1].numFulfilled=true,1
event("QUEST_LOG_UPDATE",REMOTE)
assert(bestArea(REMOTE) and bestArea(REMOTE).item.xp==3850)
maps[1432]={name="Loch Modan",mapType=3}
map=1432;event("ZONE_CHANGED_NEW_AREA")
assert(bestArea(REMOTE) and bestArea(REMOTE).chart==1453 and bestArea(REMOTE).item.xp==3850)
rewards[REMOTE]=nil;event("QUEST_DATA_LOAD_RESULT",REMOTE)
local withoutXP=assert(bestArea(REMOTE))
assert(withoutXP.chart==1453 and withoutXP.item.xpConfidence~="verified")
rewards[REMOTE]=3850;event("QUEST_DATA_LOAD_RESULT",REMOTE)
AT.GetReadyQuestTurnInPoint=function(q,...)
 if q==REMOTE then return 1453,.69,.4,"Different Recipient",true,true end
 return readRecipient(q,...)
end
event("QUEST_LOG_UPDATE",REMOTE)
assert(not bestArea(REMOTE))
AT.GetReadyQuestTurnInPoint=readRecipient
map=1453
offers[1453]={{questID=REMOTE,isQuestStart=false,inProgress=false,uiMapID=1453,x=remoteFinish[2],y=remoteFinish[3]}}
event("ZONE_CHANGED_NEW_AREA")
assert(bestArea(REMOTE) and bestArea(REMOTE).chart==1453 and bestArea(REMOTE).item.xp==3850)
click(areaControl("All areas"))
assert(bestArea("zone:1453").item.verified==3850 and bestArea("zone:1425").item.verified==4225)
offers[1453]={}
map=1425;event("ZONE_CHANGED_NEW_AREA")
click(areaControl("Journey"))
local durable,originalCatalog=find(w.result,REMOTE)
assert(originalCatalog.map==1425 and durable.status=="Turn in" and not plan())
print("PASS verified early Stormwind XP attribution: once, passive map and ready rollback, original quest category preserved")
click(f.start)
local localPlan=assert(plan())
assert(localPlan.map==1425 and #localPlan.ids==1 and localPlan.ids[1]==LOCALWORK)
assert(not row(REMOTE),"remote ready work is not freshly enrolled as local")
held[2].isComplete=1
objectives[LOCALWORK][1].numFulfilled,objectives[LOCALWORK][1].finished=12,true
offers[1425]={{questID=LOCALWORK,isQuestStart=false,inProgress=false,uiMapID=1425,x=localFinish[2],y=localFinish[3]}}
event("QUEST_LOG_UPDATE")
assert(f.nextQuest==LOCALWORK and f.nextStatus=="turn_in" and plan()==localPlan)
held={rowInfo(REMOTE,1)};retired[LOCALWORK]=true
event("QUEST_TURNED_IN",LOCALWORK)
assert(f.nextQuest==REMOTE and f.heldHandoff and f.heldHandoff.map==1453
 and guideLine(-61):find("Next area:",1,true) and not row(REMOTE))
openToMap=nil;click(f.mapNext)
assert(openToMap==1453 and plan()==localPlan and nativeWrites==0 and waypointWrites==0 and pin==outdoorPin)

-- An older saved plan could have enrolled both IDs. Preserve that
-- membership and its order, but give fresh local work first on Resume.
AT.ToggleLevelGuide();AT.char={}
guid,map="Player-123-5822",1425
held={rowInfo(REMOTE,1),rowInfo(LOCALWORK,false)}
retired,offers={},{}
objectives[LOCALWORK][1].numFulfilled,objectives[LOCALWORK][1].finished=11,false
local legacy=assert(AT.GuidedBatchModel.Create(guid,"journey-582-old",1425,{REMOTE,LOCALWORK},false,"balanced"))
AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(legacy))}
open();flush()
assert(not f.nextQuest and f.resume:IsShown())
click(f.resume)
local resumed=assert(plan())
assert(f.nextQuest==LOCALWORK and f.nextStatus=="objectives" and row(REMOTE).info.status=="turn_in")
assert(row(REMOTE).status:GetText()=="Turn in: Stormwind City")
assert(resumed.map==1425 and resumed.ids[1]==REMOTE and resumed.ids[2]==LOCALWORK and #resumed.ids==2)
-- The remote row keeps its explicit passive chart before the user leaves.
local remoteMap=row(REMOTE).map
openToMap=nil;click(remoteMap)
assert(openToMap==1453 and plan()==resumed and pin==outdoorPin and nativeWrites==0 and waypointWrites==0)
-- Once the player actually reaches Brohann, it is a verified local action.
map=1453
offers[1453]={{questID=REMOTE,isQuestStart=false,inProgress=false,uiMapID=1453,x=remoteFinish[2],y=remoteFinish[3]}}
event("ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==REMOTE and f.nextStatus=="turn_in" and plan()==resumed)
assert(f.mapNext:IsShown() and not f.trackNext:IsShown())
openToMap=nil;click(f.mapNext);assert(openToMap==1453)
held={rowInfo(LOCALWORK,false)};retired[REMOTE]=true
event("QUEST_TURNED_IN",REMOTE)
assert(row(REMOTE).info.status=="turned_in" and not AT.GetLevelGuideRoutePoint()
 and nativeWrites==0 and waypointWrites==0 and pin==outdoorPin and native==0 and plan()==resumed)
print("PASS local Hinterlands work > remote ready Stormwind delivery, then real arrival/turn-in with preserved saved order and manual pin")

-- Two actual held quests with distinct verified recipients and no normal
-- action in the current zone must offer both destinations without guessing.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-6341",1446,48
retired={}
held={rowInfo(REMOTE,1),rowInfo(LOCALWORK,1)}
offers={}
objectives[LOCALWORK]={{type="item",itemID=279225,numRequired=12,numFulfilled=12,finished=true}}
open();flush()
assert(f.nextQuest==nil and f.readyChoices and #f.readyChoices==2,
 "Ambiguous verified turn-ins vanished from the fresh Journey")
local a,b=assert(row(REMOTE)),assert(row(LOCALWORK))
assert(a.status:GetText()=="Stormwind City" and b.status:GetText()=="The Hinterlands")
assert(not a.track:IsShown() and not b.skip:IsShown() and plan()==nil)
openToMap=nil;click(a.inspect)
assert(f.readyPreview.quest.id==REMOTE and f.chart.shownMap==1453 and openToMap==nil)
assert(f.detailBody:GetText():find("Brohann Caskbelly",1,true))
click(b.map);assert(openToMap==1425 and pin==outdoorPin and nativeWrites==0 and waypointWrites==0 and plan()==nil)
local stale=a.map
held={rowInfo(LOCALWORK,1)};retired[REMOTE]=true
openToMap=nil;click(stale)
assert(not f.readyChoices and f.nextQuest==LOCALWORK and openToMap==nil and f.readyPreview==nil,
 "A cached two-choice row must not open an obsolete or reassigned destination")
assert(pin==outdoorPin and nativeWrites==0 and waypointWrites==0 and plan()==nil)
print("PASS ambiguous verified turn-in choices, passive chart, stale-click protection, and untouched navigation")

-- Retain the finished Journey as history while giving real remote choices.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-6431",1446,48
retired={[OLD]=true}
held={rowInfo(REMOTE,1),rowInfo(LOCALWORK,1)}
local finished=assert(AT.GuidedBatchModel.Create(guid,"journey-finished",1446,{OLD},false,"balanced"))
AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(finished))}
open();flush();click(f.resume)
assert(f.readyChoices and #f.readyChoices==2 and not f.nextQuest,
 "finished saved Journey swallowed multiple verified hand-ins")
local kept=plan()
click(assert(row(REMOTE)).inspect)
assert(f.readyPreview and f.readyPreview.quest.id==REMOTE and plan()==kept)
level=49;event("PLAYER_LEVEL_UP")
assert(f.readyChoices and #f.readyChoices==2 and f.readyPreview.quest.id==REMOTE and plan()==kept)
map=1425;event("ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==LOCALWORK and not f.readyPreview and plan()==kept)
assert(pin==outdoorPin and nativeWrites==0 and waypointWrites==0)

-- A deliberate skip is not a completion, but it still leaves no local action.
do
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7371",1446,48
 retired={}
 local LOCAL=8366
 local done=C_QuestLog.IsQuestFlaggedCompleted
 C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==LOCAL then return false end;return done(q) end
 held={rowInfo(LOCAL,false),rowInfo(REMOTE,1),rowInfo(LOCALWORK,1)}
 local session=assert(AT.GuidedBatchModel.Create(guid,"journey-skipped",1446,{LOCAL},false,"balanced"))
 AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(session))}
 open();flush();click(f.resume)
 click(assert(row(LOCAL)).skip)
 local kept=plan()
 assert(kept and kept.skipped[LOCAL] and not f.nextQuest)
 assert(f.readyChoices and #f.readyChoices==2,
  "all-skipped saved Journey withheld two confirmed remote hand-ins")
 click(assert(row(REMOTE)).inspect)
 assert(f.readyPreview.quest.id==REMOTE and f.chart.shownMap==1453 and plan()==kept)
 openToMap=nil;click(assert(row(LOCALWORK)).map)
 assert(openToMap==1425 and plan()==kept and pin==outdoorPin and nativeWrites==0 and waypointWrites==0)
 click(assert(row(LOCAL)).skip)
 assert(not plan().skipped[LOCAL] and f.nextQuest==LOCAL and not f.readyChoices)
 openToMap=nil
 C_QuestLog.IsQuestFlaggedCompleted=done
end

-- Exact partial item progress can arrive between acceptance and a readable
-- quest-log row. The item getter is narrower than relying on title or bag count.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-6402",1425,48
held,offers,retired={}, {}, {}
C_QuestLog.GetQuestUiMapID=function(id) if id==LOCALWORK then return 1425 end end
local freshHold,revoked,readiness=true,false,false
C_QuestLog.IsOnQuest=function(id)return id==LOCALWORK and freshHold or false end
C_QuestLog.ReadyForTurnIn=function(id)if id==LOCALWORK then return readiness end end
C_QuestLog.IsQuestDisabledForSession=function(id)return id==LOCALWORK and revoked end
local itemProgress={type="item",itemID=279225,numFulfilled=11,numRequired=12,finished=false}
objectives={[LOCALWORK]={itemProgress}}
pin,native=outdoorPin,0
open();flush()
assert(not f.nextQuest and not find(w.result,LOCALWORK),"Native progress without an acceptance/log row promoted an unknown quest")
event("QUEST_ACCEPTED",LOCALWORK)
assert(f.nextQuest==LOCALWORK and f.nextStatus=="objectives"
 and guideLine(-79):find("Vilebranch Totem: 11/12",1,true),
 "Native item-only partial progress is missing before its exact accepted log row settles")
assert(not plan() and pin==outdoorPin and nativeWrites==0 and waypointWrites==0)
itemProgress.itemID=6287;event("QUEST_LOG_UPDATE")
assert(not f.nextQuest,"An unrelated typed item ID must not create held work")
itemProgress.itemID=279225;itemProgress.numRequired=13;event("QUEST_LOG_UPDATE")
assert(not f.nextQuest,"A mismatched native goal must not create held work")
itemProgress.numRequired=12;itemProgress.itemId=6287;event("QUEST_LOG_UPDATE")
assert(not f.nextQuest,"Conflicting typed item aliases must not create held work")
itemProgress.itemId=nil;itemProgress.numFulfilled=0;event("QUEST_LOG_UPDATE")
assert(not f.nextQuest,"A zero counter must not prove interim local work")
itemProgress.numFulfilled=11;freshHold=false;event("QUEST_LOG_UPDATE")
assert(not f.nextQuest,"An old acceptance cannot replace fresh held evidence")
freshHold=true;revoked=true;event("QUEST_LOG_UPDATE")
assert(not f.nextQuest,"An unavailable quest must not be revived by live item progress")
revoked=false;readiness=nil;event("QUEST_LOG_UPDATE")
assert(not f.nextQuest,"Unreadable readiness must not infer a phase")
readiness=false;event("QUEST_LOG_UPDATE")
assert(f.nextQuest==LOCALWORK and f.nextStatus=="objectives")
event("QUEST_REMOVED",LOCALWORK)
assert(not f.nextQuest,"A stale exact item counter cannot revive explicitly removed work")
assert(not plan() and pin==outdoorPin and nativeWrites==0 and waypointWrites==0)
print("PASS #86616 typed item progress beats log latency, never stale/unknown/removed status")
do
 AT.ToggleLevelGuide();AT.char={}
 local MORGAN,OTHER,RED,ELW=249,19,1433,1429
 guid,map,level="Player-123-5822",RED,27
 maps[RED]={name="Redridge Mountains",mapType=3}
 maps[ELW]={name="Elwynn Forest",mapType=3}
 local ref=assert(AT.ForeverSupplementalTurnInReferences[MORGAN][1])
 assert(ref[1]==ELW and ref[5]==313 and ref[7]=="Theocritus")
 local kept={uiMapID=RED,position={GetXY=function()return .37,.45 end}}
 pin,native=kept,0
 held={rowInfo(MORGAN,false),rowInfo(OTHER,false)}
 offers,objectives={},{}
 objectives[MORGAN]={{type="item",itemID=3617,numRequired=1,numFulfilled=0,finished=false}}
 objectives[OTHER]={{type="item",itemID=1260,numRequired=1,numFulfilled=0,finished=false}}
 rewards[MORGAN],rewards[OTHER]=2500,1500
 C_QuestLog.IsOnQuest=function(q)for _,r in ipairs(held)do if r.questID==q then return true end end;return false end
 C_QuestLog.ReadyForTurnIn=function(q)return q==MORGAN and held[1] and held[1].isComplete==1 or false end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=MORGAN and q~=OTHER end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.GetQuestUiMapID=function(q)if q==MORGAN or q==OTHER then return RED end end
 C_QuestLog.GetNextWaypointForMap=function(q,m)
  if m==RED and (q==OTHER or q==MORGAN and not C_QuestLog.ReadyForTurnIn(q)) then return .68,.67 end
 end
 offers[ELW]={{questID=MORGAN,isQuestStart=false,inProgress=false,mapID=ELW,x=ref[2],y=ref[3]}}
 open();flush()
 assert(find(w.result,MORGAN).status=="In log" and not find(w.result,MORGAN).journeyReadyElsewhere)
 click(f.start);local savedPlan=assert(plan())
 assert(row(MORGAN) and row(OTHER))
 objectives[MORGAN][1].numFulfilled,objectives[MORGAN][1].finished=1,true
 held[1].isComplete=1;event("QUEST_LOG_UPDATE",MORGAN)
 local readyRow=assert(find(w.result,MORGAN))
 assert(readyRow.journeyReadyElsewhere==ELW and readyRow.journeyRankedReadyMap==ELW
     and f.nextQuest==OTHER and plan()==savedPlan,
  "verified Morganth payout was misassigned to Redridge and displaced a real local objective")
 click(f.bestAreas)
 local root=areaControl("All areas");if root then click(root) end
 local home,to=assert(bestArea("zone:1433")),assert(bestArea("zone:1429"))
 assert(home.item.verified==1500 and home.item.counts.turn_in==0
    and to.item.verified==2500 and to.item.counts.turn_in==1)
 click(to.preview)
 local current=assert(bestArea(MORGAN))
 assert(current.chart==ELW and current.map:IsShown())
 openToMap=nil;click(current.map)
 assert(openToMap==ELW and plan()==savedPlan and pin==kept and nativeWrites==0 and waypointWrites==0)
 offers[ELW]={};openToMap=nil;event("QUEST_LOG_UPDATE",MORGAN)
 assert(not find(w.result,MORGAN).journeyReadyElsewhere and not bestArea(MORGAN)
    and not openToMap and plan()==savedPlan and pin==kept)
 print("PASS verified Morganth cross-chart award, exact local priority, no plan/route mutation")
end

do
 AT.ToggleLevelGuide();AT.char={}
 local KOR,DARK,ASH,BFD=1442,1439,1440,50002
 map,level,guid=DARK,22,"Player-123-6310"
 local side,class="Alliance",2
 UnitClass=function()return class==2 and "Paladin" or "Hunter",class==2 and "PALADIN" or "HUNTER",class end
 UnitFactionGroup=function()return side end
 maps[DARK]={name="Darkshore",mapType=3}
 maps[ASH]={name="Ashenvale",mapType=3}
 maps[BFD]={name="Blackfathom Deeps",mapType=4,parentMapID=ASH}
 C_Map.GetMapChildrenInfo=function(m,kind)if m==1414 and kind==4 then return {{name="Blackfathom Deeps",mapID=BFD}} end;return {} end
 C_QuestLog.GetQuestUiMapID=function()return nil end
 C_QuestLog.GetNextWaypointForMap=function()return nil end
 C_QuestLog.IsOnQuest=function(q)return q==KOR and held[1]~=nil end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=KOR end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.ReadyForTurnIn=function(q)return q==KOR and held[1] and held[1].isComplete==1 or false end
 C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
 C_QuestLog.GetQuestTagInfo=function(q)if q==KOR then return {tagID=81} end end
 objectives={[KOR]={{type="item",itemID=6995,numRequired=1,numFulfilled=0,finished=false,
  text="Corrupted Kor Gem: 0/1"}}}
 offers,held={}, {rowInfo(KOR,false)}
 rewards[KOR]=440
 local npcVisible,actor=false,"Thundris Windweaver"
 QuestFrameProgressPanel={IsVisible=function()return npcVisible end}
 QuestFrameCompleteButton={IsVisible=function()return true end}
 QuestFrameRewardPanel={IsVisible=function()return false end}
 IsQuestCompletable=function()return npcVisible end
 UnitExists=function(unit)return unit=="questnpc" and npcVisible end
 UnitIsPlayer=function(unit)if unit=="questnpc" then return false end end
 UnitName=function(unit)if unit=="questnpc" and npcVisible then return actor end end
 GetQuestID=function()return npcVisible and KOR end
 local userPin={uiMapID=DARK,position={GetXY=function()return .36,.57 end}}
 pin,native=userPin,0
 open();flush()
 local q,p=find(w.result,KOR)
 assert(q and p and p.kind=="dungeon" and p.name=="Blackfathom Deeps",
  "exact held Kor Gem vanished despite an existing dungeon-tagged live quest and typed 6995 objective")
 w.ShowJourneyAreaInBrowser(p)
 local function selected()
  for _,r in ipairs(w.quests) do if r:IsShown() and r.record and r.record.id==KOR then return r end end
 end
 click(assert(selected(),"actual below-band Dungeon Browse must show the exact held quest"))
 local steps=AT.GetDungeonGuideWalkthrough(q,p)
 assert(w.selectedQuest==KOR and w.objectives.title:GetText()=="Seeking the Kor Gem"
  and #steps>0 and steps[1].text:find("northwest Ashenvale",1,true)
  and not w.mapButton:IsShown() and not w.art.pin:IsShown(),
  "the outdoor approach is useful advice, not a fake instance pin or Map")
 assert(AT.GetLevelGuideRankedStepMap(q,"objectives",nil,w.result,p.kind)==nil
  and AT.GetLevelGuideJourneyTrackState(q,"objectives")~="available")
 actor="Unrelated Dungeon NPC";npcVisible=true;event("QUEST_PROGRESS",KOR)
 assert(find(w.result,KOR).status=="In log" and not w.mapButton:IsShown(),"wrong actor must never flip the live phase")
 actor,npcVisible="Thundris Windweaver",false
 C_QuestLog.GetQuestUiMapID=function(id)if id==KOR then return DARK end end
 event("QUEST_POI_UPDATE")
 assert(not w.mapButton:IsShown(),"native giver chart was not the exact dungeon objective chart")
 C_QuestLog.GetQuestUiMapID=function(id)if id==KOR then return BFD end end
 event("QUEST_POI_UPDATE")
 assert(w.mapButton:IsShown() and w.mapButton.map==BFD and not w.art.pin:IsShown(),"live exact chart may be viewed without making a pin")
 openToMap=nil;click(w.mapButton);assert(openToMap==BFD and pin==userPin)
 C_QuestLog.GetQuestUiMapID=function()return nil end
 held[1].isComplete=1
 objectives[KOR][1].numFulfilled,objectives[KOR][1].finished,objectives[KOR][1].text=1,true,"Corrupted Kor Gem: 1/1"
 npcVisible=true
 event("QUEST_PROGRESS",KOR)
 q,p=find(w.result,KOR)
 assert(q and q.status=="Turn in" and q.journeyTurnInMap==DARK and q.journeyDialogActor=="Thundris Windweaver")
 assert(w.mapButton:IsShown() and w.mapButton.map==DARK)
 openToMap=nil;click(w.mapButton);assert(openToMap==DARK and pin==userPin and nativeWrites==0 and waypointWrites==0)
 npcVisible=false;held={};event("QUEST_REMOVED",KOR)
 assert(not find(w.result,KOR),"static note is not a cold quest offer")
 side,class="Horde",3;held={rowInfo(KOR,false)}
 AT.ToggleLevelGuide();AT.char={};open();flush()
 assert(not find(w.result,KOR),"do not introduce unsupported faction or class fallback")
 print("PASS exact held Kor Gem walkthrough below normal dungeon band, chart-only maps, exact ready hand-in and no cold or unsupported fallback")
end

-- An objective can belong to one zone and pay out in a different verified chart.
local missingPayouts={}
for i,case in ipairs({
 {293,1437,"Wetlands",1453,"Stormwind City",1284,"Archbishop Benedictus",{2944}},
 {5245,1452,"Winterspring",1423,"Eastern Plaguelands",10304,"Aurora Skycaller",{12896,12897,12898,12899}},
}) do
 AT.ToggleLevelGuide();AT.char={}
 local QID,ORIGIN,ORIGIN_NAME,DEST,DEST_NAME,NPC,ACTOR,ITEMS=unpack(case)
 guid,map,level="Player-123-724"..i,ORIGIN,assert(AT.ForeverLevelGuideQuests[QID])[2]
 maps[ORIGIN]={name=ORIGIN_NAME,mapType=3};maps[DEST]={name=DEST_NAME,mapType=3}
 UnitFactionGroup=function()return "Alliance" end
 UnitRace=function()return "Dwarf","Dwarf",3 end
 UnitClass=function()return "Hunter","HUNTER",3 end
 local ref=assert(AT.ForeverSupplementalTurnInReferences[QID][1])
 assert(ref[1]==DEST and ref[5]==NPC and ref[6]==1 and ref[7]==ACTOR)
 local ready=false
 C_QuestLog.IsOnQuest=function(q)return q==QID and held[1] and held[1].questID==q or false end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=QID end
 C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
 C_QuestLog.GetQuestUiMapID=function(q)if q==QID then return ORIGIN end end -- native still shows where work happened
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.IsQuestTrivial=function(q)if q==QID then return false end end
 C_QuestLog.ReadyForTurnIn=function(q)if q==QID then return ready end end
 C_QuestLog.GetNextWaypointForMap=function(q,m)if q==QID and m==ORIGIN and not ready then return .55,.49 end end
 offers={};held={rowInfo(QID,false)};objectives={[QID]={}}
 local xp=1600+i -- controlled exact native API values, not data imports
 rewards={[QID]=xp}
 for _,item in ipairs(ITEMS) do
  objectives[QID][#objectives[QID]+1]={type="item",itemID=item,numRequired=1,numFulfilled=0,finished=false}
 end
 local originalPin={uiMapID=ORIGIN,position={GetXY=function()return .27,.45 end}}
 pin=originalPin
 open();flush()
 local function presentRanked()
  local origin=bestArea("zone:"..ORIGIN)
  local dest=bestArea("zone:"..DEST)
  return origin and origin.item,dest and dest.item
 end
 click(f.bestAreas)
 local origin,dest=presentRanked()
 assert(origin and origin.counts.objective==1 and origin.verified==xp
  and not (dest and dest.counts.turn_in>0),"must not move unfinished work to the payout chart")
 -- Native readiness and the recipient update can arrive before any
 -- user-facing event has redrawn this guide.
 ready=true;held[1].isComplete=1
 for _,o in ipairs(objectives[QID]) do o.numFulfilled,o.finished=1,true end
 offers[DEST]={{questID=QID,mapID=DEST,x=ref[2],y=ref[3],isQuestStart=false,inProgress=false}}
 click(f.bestAreas)
 origin,dest=presentRanked()
 assert(dest and dest.counts.turn_in==1 and dest.verified==xp
  and not (origin and origin.counts.turn_in>0),
  "Best Areas opened with old objective evidence after exact native completion #"..QID)
 local stableReads=mapQueries
 click(f.bestAreas)
 assert(mapQueries==stableReads,"stable native readiness must reuse the census")
 offers[DEST]=nil;ready=false;held[1].isComplete=false
 for _,o in ipairs(objectives[QID]) do o.numFulfilled,o.finished=0,false end
 event("QUEST_LOG_UPDATE",QID)
 ready=true;held[1].isComplete=1
 for _,o in ipairs(objectives[QID]) do o.numFulfilled,o.finished=1,true end
 event("QUEST_LOG_UPDATE",QID)
 origin,dest=presentRanked()
 assert(not (dest and dest.counts.turn_in>0),"static endpoint alone must not relocate the payout")
 offers[DEST]={{questID=QID,mapID=DEST,x=ref[2],y=ref[3],isQuestStart=false,inProgress=false}}
 event("QUEST_POI_UPDATE",QID)
 origin,dest=presentRanked()
 if not (dest and dest.counts.turn_in==1 and dest.verified==xp and dest.rows[1].id==QID
  and not (origin and origin.counts.turn_in>0)) then
  missingPayouts[#missingPayouts+1]=QID
 else
  click(assert(bestArea("zone:"..DEST)).preview)
  local exact=assert(bestArea(QID))
  assert(exact.map:IsShown() and exact.chart==DEST and exact.item.action=="turn_in")
  openToMap=nil;click(exact.map);assert(openToMap==DEST and pin==originalPin and nativeWrites==0 and waypointWrites==0)
  ready=false;held[1].isComplete=false
  objectives[QID][1].numFulfilled,objectives[QID][1].finished=0,false
  click(exact.browse)
  assert(f:IsShown() and f.areaPicker:IsShown() and not bestArea(QID),
   "stale ranked recipient Browse discarded the Journey to open an empty wrong zone #"..QID)
  ready=true;held[1].isComplete=1
  objectives[QID][1].numFulfilled,objectives[QID][1].finished=1,true
  event("QUEST_LOG_UPDATE",QID)
  exact=assert(bestArea(QID))
  click(exact.browse)
  assert(w.mode=="zones" and w.renderedPlaceID=="zone:"..DEST and w.selectedQuest==QID,
   "ranked verified remote recipient Browse missed the specific quest #"..QID)
  assert(pin==originalPin and nativeWrites==0 and waypointWrites==0)
  for _,listed in ipairs(w.quests) do
   if listed:IsShown() and listed.record and listed.record.id==QID then click(listed);break end
  end
  assert(w.selectedQuest==QID)
  openToMap=nil;click(w.mapButton);assert(openToMap==DEST)
  openToMap=nil
  ready=false;held[1].isComplete=false
  objectives[QID][1].numFulfilled,objectives[QID][1].finished=0,false
  click(w.mapButton)
  assert(not openToMap and not w.selectedQuest,"a stale recipient detail cannot open the map after reverting to objectives")
  click(w.batchTab)
  event("QUEST_LOG_UPDATE",QID)
  assert(not bestArea(QID),"recipient preview must retire after a new incomplete objective")
  assert(pin==originalPin and not plan() and nativeWrites==0 and waypointWrites==0)
  f:ShowJourney();ready=true;held[1].isComplete=1
  for _,o in ipairs(objectives[QID]) do o.numFulfilled,o.finished=1,true end
  event("QUEST_LOG_UPDATE",QID)
  assert(f.heldHandoff and f.heldHandoff.map==DEST and f.nextQuest==QID and f.nextStatus=="turn_in",
    "no Journey first-action for verified outdoor handoff #"..QID)
  assert(pin==originalPin and not plan() and nativeWrites==0 and waypointWrites==0)
  click(w.tabs.zones)
  ready=false;held[1].isComplete=false
  for _,o in ipairs(objectives[QID]) do o.numFulfilled,o.finished=0,false end
  click(w.batchTab)
  assert(f.nextQuest==QID and f.nextStatus=="objectives" and not f.heldHandoff,
    "Journey did not recover exact active objective after native ready state reverted #"..QID)
  assert(pin==originalPin and not plan() and nativeWrites==0 and waypointWrites==0)
  print("PASS #"..QID.." moves ready XP and passive map to the actual verified outdoor payee exactly once")
 end
end
assert(#missingPayouts==0,"verified outdoor payout stayed attributed to objective chart: #"..table.concat(missingPayouts,", #"))

-- These wording-confirmed courier steps are dungeon-tagged, but the
-- current quest is only a delivery to a real outdoor recipient.
local courierMissing={}
for j,case in ipairs({
 {2318,1418,"Badlands","Jarkal Mossmeld",6868},
 {2340,1454,"Orgrimmar","Dran Droffers",6986,7887},
}) do
 AT.ToggleLevelGuide();AT.char={}
 local QID,CHART,NAME,ACTOR,NPC,ITEM=unpack(case)
 map,level,guid=CHART,assert(AT.ForeverLevelGuideQuests[QID])[2],"Player-123-725"..j
 UnitFactionGroup=function()return "Horde" end
 UnitRace=function()return "Orc","Orc",2 end
 UnitClass=function()return "Hunter","HUNTER",3 end
 maps[CHART]={name=NAME,mapType=3}
 C_QuestLog.GetQuestUiMapID=function()return nil end
 C_QuestLog.GetNextWaypointForMap=function()return nil end
 C_QuestLog.IsOnQuest=function(q)return q==QID and held[1] and held[1].questID==q or false end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=QID end
 C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.IsQuestTrivial=function(q)if q==QID then return false end end
 C_QuestLog.ReadyForTurnIn=function(q)return q==QID and held[1] and held[1].isComplete==1 or false end
 C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
 C_QuestLog.GetQuestTagInfo=function(q)if q==QID then return {tagID=81} end end
 local refs=(AT.ForeverVerifiedEndpointReferences[QID] or AT.ForeverQuestNPCReferences[QID])
 local ref=assert(refs[1]);assert(ref[1]==CHART and ref[5]==NPC and ref[6]==2 and ref[7]==ACTOR)
 local visible=false
 local name="Unrelated NPC"
 QuestFrameProgressPanel={IsVisible=function()return visible end}
 QuestFrameCompleteButton={IsVisible=function()return true end}
 QuestFrameRewardPanel={IsVisible=function()return false end}
 IsQuestCompletable=function()return visible end
 UnitExists=function(unit)return unit=="questnpc" and visible end
 UnitIsPlayer=function(unit)if unit=="questnpc" then return false end end
 UnitName=function(unit)if unit=="questnpc" and visible then return name end end
 GetQuestID=function()return visible and QID end
 offers,held,objectives={},{},{}
 if ITEM then objectives[QID]={{type="item",itemID=ITEM,numRequired=1,numFulfilled=1,finished=true}} end
 local keep={uiMapID=CHART,position={GetXY=function()return .37,.55 end}}
 pin=keep;open();flush()
 assert(not find(w.result,QID),"recorded courier must not appear without native evidence")
 held={rowInfo(QID,1)};visible=true
 event("QUEST_PROGRESS",QID)
 assert(not find(w.result,QID),"unrelated actor must not prove this unnamed courier's chart")
 name=ACTOR
 event("QUEST_PROGRESS",QID)
 local q,p=find(w.result,QID)
 if not (q and p and p.kind=="zone" and p.map==CHART and q.status=="Turn in" and q.journeyDialogActor==ACTOR) then
  courierMissing[#courierMissing+1]=QID
 else
  assert(f.nextQuest==QID and f.nextStatus=="turn_in","verified outdoor delivery must remain actionable with Dungeons off")
  w.ShowJourneyAreaInBrowser(p)
  if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
  local exact
  for _,r in ipairs(w.quests)do if r:IsShown() and r.record and r.record.id==QID then exact=r;break end end
  click(assert(exact));assert(w.mapButton:IsShown() and w.mapButton.map==CHART)
  openToMap=nil;click(w.mapButton);assert(openToMap==CHART and pin==keep and nativeWrites==0 and waypointWrites==0)
  visible=false;held={};event("QUEST_REMOVED",QID)
  assert(not find(w.result,QID),"the removed delivery must retire")
  print("PASS exact outdoor courier #"..QID.." has a verified hand-in in Journey and Zones, not a dungeon assignment")
 end
end
assert(#courierMissing==0,"dungeon tag hid verified outdoor courier hand-ins: #"..table.concat(courierMissing,", #"))



-- Acquire a known quest with the Guide never opened. The per-ID held
-- evidence is live while the quest-log rows have not caught up.
do
 local QID=86616
 map,level,available=1425,48,25
 held,offers={},{}
 C_QuestLog.GetQuestUiMapID=function(q)if q==QID then return map end end
 C_QuestLog.IsOnQuest=function(q)return q==QID end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==QID then return false end;return true end
 C_QuestLog.ReadyForTurnIn=function(q)if q==QID then return false end end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.IsQuestTrivial=function()return false end
 objectives={[QID]={{type="item",itemID=279225,numFulfilled=11,numRequired=12,finished=false}}}
 local own={uiMapID=1425,position={GetXY=function()return .28,.46 end}}
 pin,native=own,0
 local function bootstrap(character)
  if w:IsShown() then AT.ToggleLevelGuide() end
  frames={};env.NQTLevelGuide=nil;AT.char={};guid=character
  assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
 end
 local function dispatch(event,a,b)
  for _,frame in ipairs(frames) do
   if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame,event,a,b) end
  end
 end
 bootstrap("Player-123-7491");open();flush()
 assert(not f.nextQuest,"a partial counter without an observed acceptance or readable row is not proof")
 bootstrap("Player-123-7492")
 local scans=mapQueries
 dispatch("QUEST_ACCEPTED",1,QID)
 assert(not env.NQTLevelGuide and mapQueries==scans)
 open();flush()
 assert(f.nextQuest==QID and f.nextStatus=="objectives",
  "native acceptance before first Guide open lost the exact interim Vilebranch work")
 assert(not plan() and pin==own and nativeWrites==0 and waypointWrites==0)
 objectives[QID][1].itemId=6287;event("QUEST_LOG_UPDATE",QID)
 assert(not f.nextQuest,"conflicting typed aliases are not an exact objective")
 objectives[QID][1].itemId=nil
 bootstrap("Player-123-7493")
 dispatch("QUEST_ACCEPTED",QID)
 dispatch("QUEST_REMOVED",QID)
 open();flush()
 assert(not f.nextQuest and not plan() and pin==own and nativeWrites==0 and waypointWrites==0,
   "the explicitly removed interim step returned from stale per-ID APIs")
end
print("PASS pre-open acceptance with exact native partial progress, removal race and no navigation writes")
