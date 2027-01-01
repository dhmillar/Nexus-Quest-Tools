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
GetBuildInfo=function()return "1.60.1","71619" end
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
move(false,false,true);assert(#timers==2);step();assert(#timers==1 and not w.openCensus);step();assert(w.openCensus and #timers==1)
move(true,false,true);assert(not w.openCensus and w.guideOutdoorPaused)
local pending=totalTimers;local reads0=count();drain();assert(builds==0 and count()==reads0 and totalTimers==pending);print("stale cold drain extra reads",count()-reads0,"pre-block genuine outdoor reads",reads0)
for _=1,20 do event("QUEST_LOG_UPDATE");event("ZONE_CHANGED_NEW_AREA");event("PLAYER_LEVEL_UP",29)end
assert(totalTimers==pending and builds==0)
move(false,false,true);assert(#timers==2)
local n=drain();assert(builds==1 and w.result and w.batchView:IsShown() and w.batchView.areaMode=="leveling" and not w.openCensus)
print("one outdoor build after interrupted cold census",n,builds,count())
local prior=w.result;w.rankTab.scripts.OnClick(w.rankTab,"LeftButton")
assert(w.openCensus);step();assert(#timers>=1 and builds==2)
local pre=count();move(true,false,true);assert(w.result==prior and w.guideOutdoorPaused and not w.censusCover:IsShown())
pending=totalTimers;drain();assert(count()==pre and totalTimers==pending and w.result==prior and not w.openCensus)
move(false,false,true);drain();assert(builds==3 and not w.guideOutdoorPaused)
print("warm interrupted census retained and resumed once")
w.searchTab.scripts.OnClick(w.searchTab,"LeftButton");drain()
assert(w.mode=="questSearch" and w.questSearchPanel:IsShown())
local panel=w.questSearchPanel
print("Search cached",panel.resultTotal,panel.cachedResults and panel.cachedResults.data.total)
assert(panel.cachedResults and panel.cachedResults.data.total>0)
local snap=w.result;pre=count();local cache=panel.cachedResults
move(true,false,true)
assert(w.result==snap and panel.cachedResults==cache and not w.censusCover:IsShown())
pending=totalTimers
for _=1,20 do event("QUEST_LOG_UPDATE");event("QUEST_POI_UPDATE");event("PLAYER_XP_UPDATE","player");panel.scripts.OnUpdate(panel,1.3)end
assert(count()==pre and totalTimers==pending and panel.cachedResults==cache and w.result==snap)
move(false,false,true);drain();assert(not w.guideOutdoorPaused and w.mode=="questSearch")
print("async actual Search retained cache and paused native work",count(),builds)
if arg[3] then
 local function blocked(label,i,t,o,other)
  move(i,t,o,other)
  local n,count0,timers0,prior,native0=builds,count(),totalTimers,w.result,nativeReads
  assert(w.guideOutdoorPaused,label)
  for _=1,5 do event("QUEST_LOG_UPDATE");event("PLAYER_XP_UPDATE","player");panel.scripts.OnUpdate(panel,1.3)end
  drain();assert(builds==n and count()==count0 and totalTimers==timers0 and w.result==prior and nativeReads==native0,label)
  print("actual central blocked",label)
  move(false,false,true);drain();assert(builds==n+1,label.." resume")
 end
 blocked("party",true,false,true)
 blocked("taxi",false,true,true)
 blocked("unknown instance",false,false,false)
 blocked("disagree native instance type",false,false,true,"party")
 blocked("unknown instance type",false,false,true,"")
 blocked("raid type",true,false,true,"raid")
 blocked("pvp type",true,false,true,"pvp")
 blocked("scenario type",true,false,true,"scenario")
 local n0,c0,t0,prior=builds,count(),totalTimers,w.result
 now=now+1;emit("LOADING_SCREEN_ENABLED")
 assert(w.guideOutdoorPaused and w.result==prior)
 for _=1,5 do event("QUEST_LOG_UPDATE");event("PLAYER_XP_UPDATE","player")end
 drain();assert(builds==n0 and count()==c0 and totalTimers==t0)
 now=now+1;emit("LOADING_SCREEN_DISABLED");drain()
 assert(not w.guideOutdoorPaused and builds==n0+1)
 print("actual central loading latch blocked and one resume")
 -- Same-frame map event is sufficient, even if Guide executes before
 -- the loader observer. No fresh outdoor ranking on an ordinary map event.
 assert(AT.IsTerrainWorkAllowed())
 local snap,n,native0,reads0,t0=w.result,builds,nativeReads,count(),totalTimers
 instance=true
 event("PLAYER_MAP_CHANGED",1436,225)
 assert(w.guideOutdoorPaused and w.result==snap and count()==reads0 and totalTimers==t0)
 emit("PLAYER_MAP_CHANGED",1436,225)
 for _=1,10 do event("QUEST_LOG_UPDATE");panel.scripts.OnUpdate(panel,1.3) end
 drain();assert(builds==n and count()==reads0 and totalTimers==t0)
 instance=false
 emit("PLAYER_MAP_CHANGED",225,1436)
 drain();assert(builds==n+1 and not w.guideOutdoorPaused)
 snap,n,reads0,t0=w.result,builds,count(),totalTimers
 emit("PLAYER_MAP_CHANGED",1436,1436);emit("PLAYER_CONTROL_LOST");emit("PLAYER_CONTROL_GAINED")
 drain();assert(w.result==snap and builds==n and count()==reads0 and totalTimers==t0)
 print("actual same-frame native map only immediate pause, one exit, unrelated outdoor control/map events zero work")
end

-- Explicit pending filter and independent native Dungeon receipt controls.
local oldBuild=builds
panel.search:SetText("Stockade")
assert(panel.filterJob and #timers>=1)
local before=count()
move(true,false,true)
assert(not panel.filterJob and w.guideOutdoorPaused)
local m=totalTimers;drain();assert(count()==before and totalTimers==m and builds==oldBuild)
local calls,report=0,0
AT.CheckLevelingWalkApproaches({},function()calls=calls+1;return true end,function()report=report+1 end)
assert(calls==0 and report==0)
assert(next(AT.GetLevelingZoneOpportunityStats(w.result))==nil and next(AT.GetLevelingTop10ZoneTotals(w.result))==nil and count()==before)
local activeID=391;local ready=false
C_QuestLog.GetLogIndexForQuestID=function(id)return id==activeID and 1 or nil end
C_QuestLog.GetInfo=function(i)if i==1 then return {questID=activeID,title="The Stockade Riots",level=29,isHeader=false,isHidden=false,isComplete=ready and 1 or 0}end end
C_QuestLog.IsOnQuest=function(id)return id==activeID end
C_QuestLog.ReadyForTurnIn=function(id)return id==activeID and ready or false end
local held,done=AT.GetDungeonGuideNativeLogEvidence(activeID,true);assert(held==true and done==false)
ready=true;held,done=AT.GetDungeonGuideNativeLogEvidence(activeID,true);assert(held==true and done==true and builds==oldBuild)
activeID=nil;held,done=AT.GetDungeonGuideNativeLogEvidence(391,true);assert(held==false and done==nil)
move(false,false,true);drain();assert(builds==oldBuild+1 and panel.search:GetText()=="Stockade" and panel.cachedResults and panel.cachedResults.data.total>0)
print("actual pending Search filter stopped, direct terrain/rank zero, independent native held/Ready and re-entry filter preserved",panel.cachedResults.data.total)

-- Exact late positive native context without another zone event. Only an
-- already-existing shared gate consumer observes the ordinary recovery.
local old=builds
move(false,false,false)
assert(w.guideOutdoorPaused and #timers==0)
ordinary=true;now=now+1
assert(AT.IsTerrainWorkAllowed(true)==true and #timers==1)
drain();assert(not w.guideOutdoorPaused and builds==old+1)
print("late native context independently positive: one shared callback plus one Guide census")
-- Taxi WorkAllowed false->true is distinct from worldState false->true.
old=builds;taxi=true;now=now+1;emit("PLAYER_CONTROL_LOST")
assert(w.guideOutdoorPaused)
emit("PLAYER_CONTROL_GAINED");assert(w.guideOutdoorPaused and #timers==0)
taxi=false;now=now+1;assert(AT.IsTerrainWorkAllowed(true)==true)
drain()
print("late taxi positive after control event",tostring(w.guideOutdoorPaused),builds-old,#timers)
assert(not w.guideOutdoorPaused and builds==old+1,"late ordinary taxi permission must resume same Guide once")

-- Hidden Guide retains no background census on a late taxi success.
local n0=builds;local c0=count();AT.ToggleLevelGuide()
assert(not w:IsShown())
taxi=true;now=now+1;emit("PLAYER_CONTROL_LOST");emit("PLAYER_CONTROL_GAINED")
assert(w.guideOutdoorPaused and #timers==0 and count()==c0)
taxi=false;now=now+1;assert(AT.IsTerrainWorkAllowed(true))
assert(#timers==1);drain();assert(builds==n0 and not w:IsShown() and not w.guideOutdoorPaused and count()==c0)
AT.ToggleLevelGuide();drain();assert(builds==n0+1 and w:IsShown())
print("hidden late positive taxi shared callback only; explicit reopen one Build")
-- Native provider refusal or opaque type is not outdoor authorization.
local normalInfo=GetInstanceInfo
local function refused(label,provider)
 local n,old,c0,t0=builds,w.result,count(),totalTimers
 GetInstanceInfo=provider
 event("PLAYER_MAP_CHANGED",1436,1436);emit("PLAYER_MAP_CHANGED",1436,1436)
 assert(w.guideOutdoorPaused and w.result==old and count()==c0 and totalTimers==t0,label)
 for _=1,10 do event("QUEST_LOG_UPDATE");w.questSearchPanel.scripts.OnUpdate(w.questSearchPanel,1.3)end
 drain();assert(builds==n and count()==c0,label)
 GetInstanceInfo=normalInfo;now=now+1;assert(AT.IsTerrainWorkAllowed(true));drain()
 assert(builds==n+1 and not w.guideOutdoorPaused,label)
 print("actual native provider refused context",label)
end
refused("throw",function()error("native unavailable")end)
local opaque={};issecretvalue=function(v)return v==opaque end
refused("opaque type",function()return "Unknown",opaque end)
