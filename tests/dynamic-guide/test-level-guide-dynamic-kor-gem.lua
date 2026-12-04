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
function GetLocale()return "enUS" end
C_QuestLog.GetLogIndexForQuestID=function(q) for i,r in ipairs(held)do if r.questID==q then return i end end end
local nativeWrites,waypointWrites=0,0
C_SuperTrack.SetSuperTrackedQuestID=function(q)native=q;nativeWrites=nativeWrites+1 end
C_Map.SetUserWaypoint=function()waypointWrites=waypointWrites+1 end
C_Map.ClearUserWaypoint=function()waypointWrites=waypointWrites+1 end
for _,s in ipairs({"ForeverVerifiedEndpoints","Quests","Walking"})do assert(loadfile("NQT/"..s..".lua"))("NQT",AT)end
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

local function bestArea(id)
 for _,v in ipairs(f.areaPicker.rows)do if v:IsShown() and v.item and v.item.id==id then return v end end
end
local function areaControl(caption)
 for _,widget in ipairs(frames)do
  if widget.parent==f.areaPicker and widget.caption and widget.caption:GetText()==caption and widget:IsShown() then return widget end
 end
end
do
 if w then AT.ToggleLevelGuide() end;AT.char={}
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
 click(w.tabs.dungeons);flush()
 if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
 w.search:SetText("Blackfathom")
 local tile
 for _,a in ipairs(w.areas) do if a:IsShown() and a.place and a.place.name=="Blackfathom Deeps" then tile=a;break end end
 click(assert(tile,"Blackfathom tile is not visible"))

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