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
local chartCount
;(function()
 AT.char={}
 guid,map,level="Player-123-7981",1446,48
 held,offers,available={}, {[1446]={offered(ZF)}},25
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=ZF and q~=B end
 C_QuestLog.ReadyForTurnIn=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==ZF and #held>0 then return 1 end end
 local userPin={uiMapID=1446,position={GetXY=function()return .44,.45 end}}
 pin,openToMap=userPin,nil
 AT.ToggleLevelGuide();bind();flush();chartCount=chartCount or mapQueries
 local zf,uld
 for _,p in ipairs(w.result.places) do
  if p.id=="dungeon:zul'farrak" then zf=p elseif p.id=="dungeon:uldaman" then uld=p end
 end
 assert(zf and uld)
 local function reopen()
  assert(w.tabs.dungeons and not w.tabs.zones);click(w.tabs.dungeons)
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
 assert(w.tabs.dungeons and not w.tabs.zones)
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
 assert(w.tabs.dungeons and not w.tabs.zones);reads=mapQueries;level=49
 held={row(ZF)};held[1].isComplete=false
 event("PLAYER_LEVEL_UP",49);event("QUEST_LOG_UPDATE",ZF)
 click(w.tabs.dungeons);flush()
 assert(w.result.level==49 and contains("1 in log") and mapQueries==reads+chartCount,
  "overlapping exact acceptance and native level-up must use one census")
 assert(pin==userPin and writes==0 and not openToMap and w.renderedPlaceID==zf.id)
 click(w.batchTab)
 assert(w.batchView:IsShown() and pin==userPin and writes==0)
 click(w.tabs.dungeons)
 assert(w.renderedPlaceID==zf.id and contains("1 in log") and pin==userPin and writes==0)
 print("PASS selected Dungeons refreshes exact newly held #2768 once, without changing other tiles, selection, plan or pin")
end)()
