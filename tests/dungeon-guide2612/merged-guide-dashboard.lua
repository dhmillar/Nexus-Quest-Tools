local AT={char={},db={enabled=true}}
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
 function obj:Hide() self.shown=false;if self.scripts.OnHide then self.scripts.OnHide(self) end end
 function obj:IsShown() return self.shown end
 function obj:SetShown(v) self.shown=v end
 function obj:SetTexture(t) self.texture=t end
 function obj:CreateTexture() local o=object();o.parent=self;return o end
 function obj:CreateFontString() local o=object();o.parent=self;return o end
 function obj:SetText(t) self.text=t;if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
 function obj:GetText() return self.text or "" end
 function obj:SetScript(k,fn) self.scripts[k]=fn end
 function obj:RegisterEvent(e) self.events[e]=true end
 function obj:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
 function obj:GetParent() return self.parent end
 function obj:SetParent(p) self.parent=p end
 function obj:GetEffectiveScale() return 1 end
 function obj:GetScale() return 1 end
 function obj:GetLeft() return 0 end
 function obj:GetTop() return self:GetHeight() end
 function obj:GetRight() return self:GetWidth() end
 function obj:GetBottom() return 0 end
 function obj:GetStringHeight() return 20 end
 function obj:GetStringWidth() return #(self.text or "")*7 end
 function obj:GetAlpha() return self.alpha or 1 end
 function obj:Enable() self.enabled=true end
 function obj:Disable() self.enabled=false end
 function obj:IsEnabled() return self.enabled~=false end
 function obj:HasFocus() return false end
 function obj:UnregisterEvent(e) self.events[e]=nil end
 function obj:IsEventRegistered(e) return self.events[e]==true end
 function obj:RegisterUnitEvent(e) self.events[e]=true;return true end
 return setmetatable(obj,{__index=function(t,k) if k:match("^Set") or k:match("^Enable") or k:match("^Register") or k:match("^Clear") or k=="Raise" or k=="Lower" then return function() end end end})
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





local src="nqt-release2612-dungeon-guide-v6-hold/source/"
local overlay=nil
local instance=true; local taxi=false;local ordinary=nil;local epoch=0;local now=2;local kindOverride=nil;local screen=false;local nativeReads=0
local gateReads=0; local level=28
UnitLevel=function()return level end
UnitRace=function()return "Human","Human",1 end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return "Alliance" end
UnitGUID=function()return "Player-1-ABC" end
GetLocale=function()return "enUS" end
GetBuildInfo=function()return "1.60.1","71619","date",16001 end
local gearRequests=0
GetInventorySlotInfo=function(slot) if slot=="HeadSlot" then return 1 end end
GetInventoryItemID=function(_,slot)if slot==1 then return 123 end end
GetInventoryItemLink=function(_,slot)if slot==1 then return "|Hitem:123:0:0:0|h[Mock equipped head]|h" end end
GetInventoryItemTexture=function(_,slot)if slot==1 then return 12345 end end
C_Item={IsItemDataCachedByID=function()return false end,RequestLoadItemDataByID=function()gearRequests=gearRequests+1 end}
IsInInstance=function()nativeReads=nativeReads+1;if ordinary==false then return nil,nil end;return instance,instance and "party" or "none" end
GetInstanceInfo=function()nativeReads=nativeReads+1;return "Stockades",kindOverride or (instance and "party" or "none") end
UnitOnTaxi=function()nativeReads=nativeReads+1;return taxi end
InCombatLockdown=function()return false end
GetTime=function()return now end
AT.IsTerrainWorkAllowed=function()gateReads=gateReads+1;return not instance and not taxi and ordinary~=false end
AT.GetTerrainWorkEpoch=function()return epoch end
local timers,totalTimers={},0
C_Timer={After=function(delay,fn) assert(type(fn)=="function");totalTimers=totalTimers+1;timers[#timers+1]={delay=delay,fn=fn} end}
debugprofilestop=function()return 0 end
local by={}
local function tally(k,v) return function(...) by[k]=(by[k] or 0)+1;return v end end
local function count() local n=0;for _,v in pairs(by) do n=n+v end;return n end
C_Map={GetBestMapForUnit=function()return instance and 225 or 1436 end,GetMapInfo=function(i)return {name=i==225 and "The Stockade" or "zone"..i,mapType=i==225 and 4 or 3}end}
C_QuestLog={GetAllCompletedQuestIDs=tally("bulk",{}),GetNumQuestLogEntries=tally("log",0),GetQuestsOnMap=tally("poi",{}),IsQuestFlaggedCompleted=tally("paid",false),IsOnQuest=tally("held",false),IsQuestDisabledForSession=tally("disabled",false),IsRepeatableQuest=function()return false end}
for _,f in ipairs({"NQT_Database/LevelGuideData.lua","NQT_Database/LevelGuideGivers.lua","NQT_Database/LevelGuideZoneRanges.lua","NQT_Database/NQTDB.lua"}) do assert(loadfile(src..f))("NQT",AT) end
if arg[3] then
 AT.IsTerrainWorkAllowed,AT.GetTerrainWorkEpoch=nil,nil
 assert(loadfile(arg[3]))("NQT",AT)
 local gate=assert(AT.IsTerrainWorkAllowed)
 AT.IsTerrainWorkAllowed=function(...)gateReads=gateReads+1;return gate(...)end
end
local active=false
for f in io.lines(src.."NQT/NQT.toc") do
 if f=="DungeonCatalog.lua" then active=true end
 if active and f:match("%.lua$") then
  local file=overlay and io.open(overlay..f);if file then file:close()end
  assert(loadfile(file and overlay..f or src.."NQT/"..f))("NQT",AT)
 end
 if f=="LevelGuide.lua" then break end
end
if arg[2]=="direct" then
 local n=0;for _ in pairs(AT.ForeverLevelGuideQuests) do n=n+1 end
 local result=AT.BuildLevelGuide()
 print("actual Build",n,result~=nil,count()); for k,v in pairs(by)do print(k,v)end
 if arg[1]~="baseline" then
 assert(not result and count()==0)
 assert(not AT.GetLevelGuideQuestSearchSnapshot());assert(not AT.QueryLevelGuideQuestSearch("","all",0,20));assert(not AT.GetLevelGuideQuestSearchChain(391));assert(not AT.GetLevelGuideQuestSearchPath(391));assert(count()==0)
 ordinary=false;instance=false;assert(not AT.BuildLevelGuide());assert(count()==0)
 ordinary=true;taxi=true;assert(not AT.BuildLevelGuide());assert(count()==0)
 taxi=false;assert(AT.BuildLevelGuide());assert(count()>0)
 print("direct native guards and outdoor resume PASS")
 end
 return
end

local builds=0;local real=AT.BuildLevelGuide
AT.BuildLevelGuide=function(...)builds=builds+1;return real(...)end
local function emit(e,...)
 for _,f in ipairs(frames)do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f,e,...)end end
end
local function move(i,t,o,other)
 instance,taxi,ordinary,kindOverride=i,t,o,other;epoch=epoch+1;now=now+1
 if arg[3] then emit("PLAYER_ENTERING_WORLD") else AT.RefreshLevelGuideTerrainLifecycle()end
end
local function step()local t=table.remove(timers,1);if t then now=now+math.max(t.delay,.001);t.fn() end end
local function drain() local i=0;while #timers>0 do step();i=i+1;assert(i<10000)end;return i end
AT.ToggleLevelGuide();local w=assert(env.NQTLevelGuide)
local function event(e,id,second)w.scripts.OnEvent(w,e,id,second)end
assert(w.guideOutdoorPaused and not w.result and builds==0 and count()==0 and #timers==0)
if arg[4]~="prior" then
 assert(w.censusCover:IsShown() and w.censusCover.alpha==1 and w.censusCover.note.text:find("paused"))
 local cold=assert(w.batchView.areaPicker.suggestedDashboard)
 local before=gearRequests
 cold.scripts.OnEvent(cold,"PLAYER_EQUIPMENT_CHANGED")
 cold:Show();cold.scripts.OnShow(cold)
 assert(cold.outdoorPaused and not cold.rewardQueued and gearRequests==before and count()==0 and #timers==0)
 cold:Hide()
 print("cold dirty Suggested native show remains paused; no loading loop")
end
move(false,false,true);assert(#timers==2);step();assert(#timers==1 and not w.openCensus);step();assert(w.openCensus and #timers==1)
move(true,false,true);assert(not w.openCensus and w.guideOutdoorPaused)
local pending=totalTimers;local reads0=count();drain();assert(builds==0 and count()==reads0 and totalTimers==pending);print("stale cold drain extra reads",count()-reads0,"pre-block genuine outdoor reads",reads0)
for _=1,20 do event("QUEST_LOG_UPDATE");event("ZONE_CHANGED_NEW_AREA");event("PLAYER_LEVEL_UP",29)end
assert(totalTimers==pending and builds==0)
move(false,false,true);assert(#timers==2)
local n=drain();assert(builds==1 and w.result and w.batchView:IsShown() and w.batchView.areaMode=="leveling" and not w.openCensus)
print("one outdoor build after interrupted cold census",n,builds,count())

local d=assert(w.batchView.areaPicker.suggestedDashboard);assert(d:IsVisible() and d.area)
print("actual cold item",d.rewardCoverageData.status,d.rewardCoverageData.itemEventIDs[123],gearRequests)
assert(d.rewardCoverageData.itemEventIDs[123]==true)
local providerCalls,statsCalls,xpCalls,writes,terrainCalls=0,0,0,0,0
local real=AT.GetLevelGuideRewardUpgradeRows;AT.GetLevelGuideRewardUpgradeRows=function(...)providerCalls=providerCalls+1;return real(...)end
local realstats=AT.GetLevelingZoneOpportunityStats;AT.GetLevelingZoneOpportunityStats=function(...)statsCalls=statsCalls+1;return realstats(...)end
local realxp=AT.ReadCurrentLevelingXPContext;AT.ReadCurrentLevelingXPContext=function(...)xpCalls=xpCalls+1;return realxp(...)end
local realTerrain=AT.EnsureTerrainLoaded;AT.EnsureTerrainLoaded=function(...)terrainCalls=terrainCalls+1;return realTerrain(...)end
C_Map.SetUserWaypoint=function()writes=writes+1 end;C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return 0 end,SetSuperTrackedQuestID=function()writes=writes+1 end}
C_QuestLog.AddQuestWatch=function()writes=writes+1 end;C_QuestLog.RemoveQuestWatch=function()writes=writes+1 end
d.scripts.OnEvent(d,"GET_ITEM_INFO_RECEIVED",123,true)
assert(d.rewardQueued and #timers>=1)
event("QUEST_LOG_UPDATE")
local prior=w.result;local rewards,coverage,xptext=d.rewards,d.rewardCoverageData,d.metrics[5].value:GetText()
move(true,false,true);assert(w.guideOutdoorPaused and w.result==prior)
if arg[4]=="prior" then
 local before,items0=providerCalls,gearRequests
 drain()
 local late=providerCalls-before
 for _,e in ipairs({"PLAYER_EQUIPMENT_CHANGED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"})do d.scripts.OnEvent(d,e)end
 print("exact prior red",late,providerCalls-before,gearRequests-items0,"warm shown",w.censusCover:IsShown(),w.censusCover.mouseEnabled)
 assert(late==0 and providerCalls==before and gearRequests==items0 and not w.censusCover:IsShown(),"blocked dashboard item/gear/regen must remain passive")
 return
end
assert(d.outdoorPaused and not d.rewardQueued and not d.events.GET_ITEM_INFO_RECEIVED and not w.censusCover:IsShown())
local before,items0,stats0,xp0,build0,read0,t0,terrain0=providerCalls,gearRequests,statsCalls,xpCalls,builds,count(),totalTimers,terrainCalls
drain()
for _,e in ipairs({"GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT","PLAYER_EQUIPMENT_CHANGED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_SPECIALIZATION_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"})do d.scripts.OnEvent(d,e,123,true)end
d:RefreshXPProjection();w.batchView:UpdateAreaProgress()
if d.steps and d.steps:IsShown() and d.steps.scripts.OnClick then d.steps.scripts.OnClick(d.steps,"LeftButton")end
-- An already dirty hidden Suggested pane reopening while still blocked
-- does not subscribe, query, or discard the same-owner cached display.
d:Hide();d.scripts.OnEvent(d,"PLAYER_EQUIPMENT_CHANGED");d:Show();d.scripts.OnShow(d)
assert(d.outdoorPaused and not d.rewardQueued and not d.events.GET_ITEM_INFO_RECEIVED)
assert(providerCalls==before and gearRequests==items0 and statsCalls==stats0 and xpCalls==xp0 and builds==build0 and writes==0 and count()==read0 and totalTimers==t0 and terrainCalls==terrain0)
assert(d.rewards==rewards and d.rewardCoverageData==coverage and d.metrics[5].value:GetText()==xptext and d:IsVisible() and w.result==prior)
local _,blocked=real(w.result,d.area.map,1000);assert(blocked.status=="Outdoor reward comparison paused" and count()==read0)
print("actual blocked dashboard zero delayed/gear/spec/combat/XP/action work, warm shield released and dirty reopen passive")
-- The stock visible native quest dialog remains its own explicit read-only
-- reminder; never conflate it with broad Guide catalog reward work.
local playerGUID=UnitGUID
UnitGUID=function(unit)if unit=="questnpc" then return "Creature-0-0-0-0-1719-000000ABC" end;return playerGUID(unit)end
UnitExists=function(unit)return unit=="questnpc" or unit=="player" end
UnitIsPlayer=function(unit)return unit=="player" end
QuestFrame=object();QuestInfoRewardsFrame=object();QuestFrameDetailPanel=object();QuestFrameAcceptButton=object()
QuestFrameRewardPanel=object();QuestFrameRewardPanel:Hide();QuestFrameCompleteQuestButton=object();QuestFrameCompleteQuestButton:Hide()
QuestInfoFrame={rewardsFrame=QuestInfoRewardsFrame,acceptButton=QuestFrameAcceptButton,questLog=false,mapView=false}
GetQuestID=function()return 391 end;GetTitleText=function()return "The Stockade Riots"end
C_QuestLog.ShouldShowQuestRewards=function(id)return id==391 end
local nativeDialogCalls=0
GetNumQuestRewards=function()nativeDialogCalls=nativeDialogCalls+1;return 0 end
GetNumQuestChoices=function()nativeDialogCalls=nativeDialogCalls+1;return 0 end
local _,dialog=AT.GetLevelGuideOpenRewardReminder()
assert(dialog.questID==391 and dialog.questStage=="Offer" and nativeDialogCalls==2,"independent native explicit reminder receipt")
local events=assert(AT.LevelGuideUpgradeReminderEvents)
events.scripts.OnEvent(events,"QUEST_DETAIL")
assert(nativeDialogCalls==4 and providerCalls==before and statsCalls==stats0 and xpCalls==xp0 and builds==build0 and writes==0 and terrainCalls==terrain0)
events.scripts.OnEvent(events,"QUEST_FINISHED")
print("current native visible QuestFrame reminder remains independent; no Guide ranking or routing")
move(false,false,true);drain()
assert(builds==build0+1 and not w.guideOutdoorPaused and not d.outdoorPaused and d.snapshot==w.result and d.events.GET_ITEM_INFO_RECEIVED==true)
print("actual outside reward recomputes",providerCalls-before,"Guide builds",builds-build0)
assert(providerCalls==before+1)
-- Top10 cached row remains clickable for its existing detail, but no preview calculation.
w.rankTab.scripts.OnClick(w.rankTab,"LeftButton");drain()
assert(w.batchView:IsTopZonesShown())
local row
for _,x in ipairs(w.batchView.areaPicker.rows) do if x.zoneCard and x.zoneCard.hit:IsVisible() and x.zoneCard.view then row=x;break end end
assert(row,"real warm Top10 card")
prior=w.result
event("QUEST_LOG_UPDATE");move(true,false,true)
assert(w.result==prior and not w.censusCover:IsShown())
before,stats0,xp0,build0,read0,t0,terrain0=providerCalls,statsCalls,xpCalls,builds,count(),totalTimers,terrainCalls
row.zoneCard.hit.scripts.OnClick(row.zoneCard.hit,"LeftButton")
local detail=assert(env.NQTTop10ZoneDetails);assert(detail:IsVisible() and detail.receipt and detail.receipt.snapshot==prior)
detail.preview.scripts.OnClick(detail.preview,"LeftButton")
drain()
assert(providerCalls==before and statsCalls==stats0 and xpCalls==xp0 and builds==build0 and count()==read0 and totalTimers==t0 and writes==0 and terrainCalls==terrain0 and w.result==prior and w.batchView:IsTopZonesShown())
print("actual retained Top10 detail clickable, preview cannot trigger new ranking or writes")
