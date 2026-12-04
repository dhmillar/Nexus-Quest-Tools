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

-- Shared dungeon rewards: one current quest ID, not separate programs.
-- Both character classes and actor identities are the actual Forever rows.
local ORB,TEST=1740,1654
local ASF,ABFD,ADM=51001,51002,51003 -- native fixture dungeon-chart tokens, not claims about WoW IDs
maps[ASF]={name="Shadowfang Keep",mapType=4,parentMapID=1421}
maps[ABFD]={name="Blackfathom Deeps",mapType=4,parentMapID=1440}
maps[ADM]={name="The Deadmines",mapType=4,parentMapID=1436}
maps[1413]={name="The Barrens",mapType=3}
maps[1455]={name="Ironforge",mapType=3}
maps[1432]={name="Loch Modan",mapType=3}
C_Map.GetMapChildrenInfo=function(i,kind)
 if kind~=4 then return {} end
 if i==1415 then return {{name="Shadowfang Keep",mapID=ASF},{name="The Deadmines",mapID=ADM}} end
 if i==1414 then return {{name="Blackfathom Deeps",mapID=ABFD}} end
 return {}
end
local race,side,class,classID="Orc","Horde","Warlock",9
function UnitFactionGroup()return side end
function UnitRace()return race,race,side=="Horde" and 2 or 3 end
function UnitClass()return class,class:upper(),classID end
function GetLocale()return "enUS"end
local dialogQuest,dialogActor
QuestFrameProgressPanel={IsVisible=function()return dialogQuest~=nil end}
QuestFrameCompleteButton={IsVisible=function()return dialogQuest~=nil end}
function IsQuestCompletable()return dialogQuest~=nil end
function UnitExists(token)return token=="questnpc" and dialogQuest~=nil end
function UnitIsPlayer(token)return false end
function UnitName(token)if UnitExists(token) then return dialogActor end end
function GetQuestID()return dialogQuest end
local flags,blocked,gray={},{},{}
C_QuestLog.IsQuestDisabledForSession=function(q)return blocked[q]==true end
C_QuestLog.IsQuestTrivial=function(q)return gray[q] end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return flags[q]==true end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
C_QuestLog.GetQuestUiMapID=function(q)return q==ORB and ASF or ADM end
C_QuestLog.GetNextWaypointForMap=nil
C_QuestLog.GetLogIndexForQuestID=function(q)
 for i,r in ipairs(held)do if r.questID==q then return i end end
end
C_QuestLog.ReadyForTurnIn=function(q)
 for _,r in ipairs(held) do if r.questID==q then return r.isComplete==1 end end
 return false
end
C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
for _,s in ipairs({"ForeverTownPins","ForeverVerifiedEndpoints","Quests"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
AT.GetQuestHUDManualFocus=function()return 224 end
AT.GetWalkingNavigationID=function()return 224,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1;return true end
WorldMapFrame.GetMapID=function()return openToMap end
local function case(q,fixtureLevel,recipientMap,bucketCount,who,xp,useDialog)
 guid="Player-123-574"..tostring(q)
 if q==TEST then side,race,class,classID="Alliance","Dwarf","Paladin",2 end
 level,map=fixtureLevel,recipientMap
 local d=assert(AT.ForeverLevelGuideQuests[q])
 assert(#AT.ForeverDungeonsForQuest(q)==bucketCount)
 held={{questID=q,title=d[9],level=d[2],isComplete=false}}
 offers,objectives,rewards,flags,blocked,gray={},{},{},{},{},{}
 rewards[q],gray[q]=xp,false
 objectives[q]={}
 for _,r in ipairs(d[10])do
  objectives[q][#objectives[q]+1]={type="item",itemID=r[2],numRequired=r[3],numFulfilled=0,finished=false}
 end
 local own={uiMapID=recipientMap,position={GetXY=function()return .42,.52 end}}
 pin,native=own,224
 openToMap=nil;requests=false
 AT.ToggleLevelGuide();flush()
 local w=assert(env.NQTLevelGuide)
 local f=w.batchView
 local function event(e,u)
  assert(w.events[e]);w.scripts.OnEvent(w,e,u);flush()
 end
 local function click(b)
  assert(b and b:IsShown() and b.scripts.OnClick,debug.traceback("missing visible control"))
  b.scripts.OnClick(b,"LeftButton")
 end
 local function go(labelText)
  for _,s in ipairs(frames)do
   if s.parent==f.areaPicker and s.caption and s.caption:GetText()==labelText and s:IsShown() then
    return click(s)
   end
  end
  error("missing control "..labelText)
 end
 local function goTopZones()
  if not f.areaPicker:IsShown() then click(f.bestAreas) end
  if not f:IsTopZonesShown() then click(f.areaScope) end
 end
 local function buckets()
  local ready,counted,countXP,objectives,localAward=0,0,0,0,nil
  for _,a in ipairs(f.areaPicker.rows)do
   if a:IsShown() and a.item and a.item.rows then
    for _,r in ipairs(a.item.rows)do
     if r.id==q then
      counted=counted+1
      if r.action=="turn_in" then
       ready=ready+1
       countXP=countXP+r.xp
       if a.item.map==recipientMap and a.item.kind=="zone" then localAward=a end
      elseif r.action=="objective" then objectives=objectives+1 end
     end
    end
   end
  end
  return ready,counted,countXP,objectives,localAward
 end
 local function ranked()
  for _,a in ipairs(f.areaPicker.rows)do
   if a:IsShown() and a.item and a.item.id==q then return a end
  end
 end
 click(f.dungeon);click(f.bestAreas)
 local r,counted,total,incomplete=buckets()
 assert(r==0 and counted==bucketCount and incomplete==bucketCount,"actual alternate dungeon objective paths missing before readiness")
 if q==TEST then
  local deferred=0
  for _,a in ipairs(f.areaPicker.rows) do
   if a:IsShown() and a.item and a.item.rows then
    for _,step in ipairs(a.item.rows) do
     if step.id==q and step.action=="objective" then
      assert(not step.xp or step.xp==0,
       "a single dungeon forecast credited the multi-area Test of Righteousness reward before readiness")
      assert(step.dungeonXP=="mixed" and a.item.deferredDungeonXP==1 and a.item.verified==0)
      deferred=deferred+1
     end
    end
   end
  end
  assert(deferred==bucketCount and pin==own and writes==0)
  click(assert(w.tabs.dungeons and w.tabs.dungeons:IsShown() and w.tabs.dungeons,"Dungeons tab hidden"))
  if w.inQuestLog:GetChecked() then w.inQuestLog:SetChecked(false);click(w.inQuestLog) end
  local function dungeonCard(name)
   w.search:SetText(name)
   local tile
   for _,a in ipairs(w.areas) do if a:IsShown() and a.place and a.place.name==name then tile=a;break end end
   click(assert(tile,"missing actual Dungeon Browse area: "..name))
   for _,b in ipairs(w.quests) do if b:IsShown() and b.record and b.record.id==q then click(b);return b end end
   error("missing held Paladin quest in "..name)
  end
  local lumber,hammer
  for _,o in ipairs(objectives[q]) do
   if o.itemID==6994 then lumber=o elseif o.itemID==6895 then hammer=o end
  end
  assert(lumber and hammer and lumber.numRequired==1 and hammer.numRequired==1)
  local card=dungeonCard("Deadmines")
  assert(w.rewardSummary.availableXP==0 and w.rewardSummary.deferredDungeonXP==1
   and w.heroXP:GetText():find("reward deferred",1,true),
   "Deadmines Browse forecast incorrectly pays the whole Test of Righteousness")
  assert(card.detail:GetText():find("XP requires work outside this dungeon",1,true) and not card.detail:GetText():find(tostring(xp).." XP",1,true))
  assert(w.mapButton:IsShown() and w.mapButton.map==ADM)
  local oldMap=w.mapButton.scripts.OnClick
  lumber.numFulfilled,lumber.finished=1,true
  oldMap(w.mapButton,"LeftButton")
  assert(not openToMap,"stale Deadmines map opened after the exact lumber objective was complete")
  event("QUEST_LOG_UPDATE",q)
  assert(w.selectedQuest==q and not w.mapButton:IsShown()
      and w.heroAction:GetText():find("Lumber collected",1,true))
  local census=w.heroFact:GetText()
  assert(census:find("0 confirmed",1,true) and census:find("1 leg done",1,true) and not census:find("Recommended",1,true),
   "Dungeons recommends a trip for the already completed Whitestone Oak Lumber leg: "..census)
  dungeonCard("Shadowfang Keep")
  assert(w.heroFact:GetText():find("1 confirmed",1,true) and not w.heroFact:GetText():find("leg done",1,true),
   "the distinct unfinished Shadowfang leg must remain confirmed")
  assert(w.rewardSummary.availableXP==0 and w.rewardSummary.deferredDungeonXP==1
   and w.heroXP:GetText():find("reward deferred",1,true))
  assert(w.mapButton:IsShown() and w.mapButton.map==ASF)
  click(w.mapButton);assert(openToMap==ASF)
  openToMap=nil;requests=false
  hammer.finished=nil;event("QUEST_LOG_UPDATE",q)
  assert(not w.mapButton:IsShown(),"unreadable hammer progress cannot authorize a chart")
  hammer.finished=false
  w.search:SetText("");click(w.batchTab)
  assert(f.areaPicker:IsShown() and pin==own and native==224 and writes==0)
  event("QUEST_LOG_UPDATE",q)
  click(f.bestAreas)
  local _,remaining,_,objectivesLeft=buckets()
  assert(remaining==bucketCount-1 and objectivesLeft==bucketCount-1,
    "Best Areas still recommends a Deadmines trip after Whitestone Oak Lumber was collected")
  local function shadowArea()
   for _,a in ipairs(f.areaPicker.rows) do
    if a:IsShown() and a.item and a.item.kind=="dungeon" and a.item.name=="Shadowfang Keep" then return a end
   end
  end
  click(assert(shadowArea()).preview)
  local pending=assert(ranked())
  assert(pending.map:IsShown() and pending.chart==ASF and pending.item.dungeonXP=="mixed")
  hammer.finished=nil;event("QUEST_LOG_UPDATE",q)
  assert(ranked() and not ranked().map:IsShown(),"unreadable progress must not imply the exact Shadowfang chart")
  hammer.finished=false;event("QUEST_LOG_UPDATE",q)
  assert(ranked() and ranked().map:IsShown() and pin==own and writes==0)
  click(f.bestAreas)
 end
 held[1].isComplete=1
 for _,o in ipairs(objectives[q])do o.numFulfilled=o.numRequired;o.finished=true end
 if useDialog then
  dialogQuest,dialogActor=q,who
 else
  local actor=assert(AT.ForeverSupplementalTurnInReferences[q][1])
  assert(actor[1]==recipientMap and actor[4]==1 and actor[5]==6247 and actor[7]==who)
  offers[recipientMap]={{questID=q,isQuestStart=false,inProgress=false,mapID=recipientMap,x=actor[2],y=actor[3]}}
 end
 local before=mapQueries
 event(useDialog and "QUEST_PROGRESS" or "QUEST_LOG_UPDATE",q)
 assert(mapQueries-before>0 and mapQueries-before<60)
 local confirmedCopies=0
 for _,p in ipairs(w.result.places)do
  if p.kind=="dungeon" then for _,a in ipairs(p.quests)do
   if a.id==q and a.fits and a.held and a.status=="Turn in" and a.journeyTurnInMap==recipientMap
    and (a.journeyTurnInActor==who or a.journeyDialogActor==who) then
     confirmedCopies=confirmedCopies+1
   end
  end end
 end
 assert(confirmedCopies==bucketCount,"exact current receiver must have been proven independently from dungeon copying")
 if q==ORB then
  for _,over in ipairs({31,33}) do
   level=over;event("PLAYER_LEVEL_UP",level)
   local ready,numberSeen,credit,_,recipient=buckets()
   assert(ready==1 and numberSeen==1 and credit==xp and recipient,
    "verified #1740 one-time exterior cash-in missed at level "..over)
   click(recipient.preview);click(assert(ranked()).browse)
   assert(w.selectedQuest==q and w.rewardSummary.availableXP==xp and w.rewardSummary.verifiedXP==xp
    and w.heroXP:GetText():find(tostring(xp).." XP",1,true),
    "outdoor Browse forecast omitted the exact Best Areas award at level "..over)
   local shownRow
   for _,row in ipairs(w.quests) do
    if row:IsShown() and row.record and row.record.id==q then shownRow=row;break end
   end
   assert(shownRow and shownRow.detail:GetText():find(tostring(xp).." XP",1,true)
    and not shownRow.detail:GetText():find("Outside leveling band",1,true))
   if over==33 then
    rewards[q]=nil;event("QUEST_LOG_UPDATE",q)
    assert(w.selectedQuest==q and w.rewardSummary.verifiedXP==0 and w.mapButton:IsShown())
    rewards[q]=xp;event("QUEST_LOG_UPDATE",q)
    assert(w.selectedQuest==q and w.rewardSummary.verifiedXP==xp and w.mapButton:IsShown())
    level=60;gray[q]=true;event("PLAYER_LEVEL_UP",level)
    assert(w.selectedQuest==q and w.rewardSummary.availableXP==0 and w.mapButton:IsShown()
     and not w.heroXP:GetText():find(tostring(xp).." XP",1,true),
     "capped exact hand-in must stay browseable but never project the prior award")
    level=over;gray[q]=false;event("PLAYER_LEVEL_UP",level)
   end
   click(w.batchTab);go("All areas")
  end
  rewards[q]=nil;event("QUEST_LOG_UPDATE",q)
  assert(not select(5,buckets()),"missing native award cannot create above-band estimated XP")
  rewards[q]=xp;gray[q]=nil;event("QUEST_LOG_UPDATE",q)
  assert(not select(5,buckets()),"unknown native nontrivial status cannot create above-band credit")
  gray[q]=true;event("QUEST_LOG_UPDATE",q)
  assert(not select(5,buckets()),"native gray must not recommend the exterior payout for leveling")
  gray[q]=false
  local nativeOffer=offers[recipientMap]
  map=1432;offers[recipientMap]=nil;event("ZONE_CHANGED_NEW_AREA")
  assert(not select(5,buckets()),"without recipient-chart proof no above-band credit")
  offers[recipientMap]=nativeOffer;map=recipientMap;level=fixtureLevel;event("PLAYER_LEVEL_UP",level)
  assert(pin==own and writes==0 and native==224 and not AT.char.levelGuideBatchPilotRecords)
 end
 local pay,shown,verified,_,award=buckets()
 assert(pay==1 and shown==1 and verified==xp and award,
   ("one ready %s payout became %d rows in Best Areas (%d XP credited)"):format(d[9],pay,verified))
 assert(award.item.verified==xp and award.item.counts.turn_in==1)
 goTopZones()
 assert(f:IsTopZonesShown())
 local localReady,rankedCount,rankedXP,rankedWork,zoneAward=buckets()
 assert(localReady==1 and rankedCount==1 and rankedXP==xp and rankedWork==0 and zoneAward,
  "Top Zones omitted the already-earned exact outdoor reward while Dungeon planning is enabled")
 for _,r in ipairs(f.areaPicker.rows)do
  if r:IsShown() and r.item then assert(r.item.kind=="zone","Top Zones must not recommend dungeon work") end
 end
 assert(pin==own and native==224 and writes==0 and not AT.char.levelGuideBatchPilotRecords)
 gray[q]=true;event("QUEST_LOG_UPDATE",q)
 assert(select(2,buckets())==0,"gray ready reward cannot affect Top Zones")
 gray[q]=false;event("QUEST_LOG_UPDATE",q)
 assert(select(2,buckets())==1)
 blocked[q]=true;event("QUEST_LOG_UPDATE",q)
 assert(select(2,buckets())==0,"a disabled native row cannot retain outdoor XP in Top Zones")
 blocked[q]=nil;event("QUEST_LOG_UPDATE",q)
 assert(select(2,buckets())==1)
 level=60;event("PLAYER_LEVEL_UP",level)
 assert(select(2,buckets())==0 and not f.areaPicker.areaProgress:IsShown())
 level=fixtureLevel;event("PLAYER_LEVEL_UP",level)
 assert(select(2,buckets())==1 and pin==own and writes==0 and native==224)
 go("Level Guide");click(f.dungeon)
 goTopZones();assert(f:IsTopZonesShown() and select(2,buckets())==0,"Top Zones must honor explicit Dungeon opt-out")
 go("Level Guide");click(f.dungeon);click(f.bestAreas)
 award=assert(select(5,buckets()))
 click(award.preview)
 local target=assert(ranked())
 assert(target.chart==recipientMap and target.map:IsShown())
 click(target.map)
 assert(openToMap==recipientMap and pin==own and native==224 and writes==0
    and AT.char.levelGuideBatchPilotRecords==nil)
 openToMap=nil;requests=false
 click(target.browse)
 assert(w.mode=="zones" and w.renderedPlaceID=="zone:"..recipientMap and w.selectedQuest==q,
    "verified post-dungeon turn-in Browse missed explicit recipient detail #"..q)
 assert(w.heroAction:GetText():find(who,1,true) and pin==own and writes==0)
 if q==ORB then
  level=31;event("PLAYER_LEVEL_UP",level)
  assert(C_QuestLog.ReadyForTurnIn(q) and held[1].questID==q)
  assert(w.selectedQuest==q and w.mapButton:IsShown() and w.mapButton.map==recipientMap,
    "crossing the native dungeon recommendation band dropped the already-open verified exterior reward")
  level=34;gray[q]=true;event("PLAYER_LEVEL_UP",level)
  assert(C_QuestLog.ReadyForTurnIn(q) and C_QuestLog.IsQuestTrivial(q) and held[1].questID==q)
  assert(w.selectedQuest==q and w.rewardSummary.availableXP==0 and w.mapButton:IsShown(),
    "gray but still held ready quest vanished from its verified recipient detail")
  openToMap=nil;click(w.mapButton)
  assert(openToMap==recipientMap and writes==0 and pin==own and native==224)
  openToMap=nil;requests=false
  level=fixtureLevel;gray[q]=false;event("PLAYER_LEVEL_UP",level)
 end
 click(w.mapButton);assert(openToMap==recipientMap)
 openToMap=nil;requests=false
 blocked[q]=true;click(w.mapButton)
 assert(not openToMap and not w.selectedQuest,"disabled shared reward cannot reuse stale Browse map")
 blocked[q]=nil;event("QUEST_LOG_UPDATE",q)
 click(w.batchTab)
 assert(f.areaPicker:IsShown() and ranked() and ranked().map:IsShown())
 -- XP accounting must not remove either actual dungeon membership from
 -- the ordinary Dungeons view. It is still the same exact held quest.
 click(w.tabs.dungeons)
 w.inQuestLog:SetChecked(false);click(w.inQuestLog)
 for _,dungeon in ipairs(AT.ForeverDungeonsForQuest(q))do
  w.search:SetText(dungeon)
  local chosen
  for _,a in ipairs(w.areas)do
   if a:IsShown() and a.place and a.place.name==dungeon then chosen=a;break end
  end
  click(chosen)
  local visible
  for _,b in ipairs(w.quests)do if b:IsShown() and b.record and b.record.id==q then visible=b;break end end
  assert(visible and visible.record.held and visible.record.status=="Turn in","native held dungeon membership was removed from Browse")
  assert(w.rewardSummary.availableXP==xp and (w.rewardSummary.deferredDungeonXP or 0)==0
   and visible.detail:GetText():find(tostring(xp).." XP",1,true),"ready rewards must retain verified native XP")
 end
 w.search:SetText("");click(w.batchTab)
 assert(f.areaPicker:IsShown() and ranked() and ranked().map:IsShown())
 target=ranked()
 local stale=target.map.scripts.OnClick
 blocked[q]=true;w.scripts.OnEvent(w,"QUEST_LOG_UPDATE",q)
 stale(target.map,"LeftButton");flush()
 assert(not openToMap and not ranked())
 blocked[q]=nil;event("QUEST_LOG_UPDATE",q);assert(ranked())
 go("All areas")
 map=1432;dialogQuest=nil;event("ZONE_CHANGED_NEW_AREA")
 local _,_,_,_,wrong=buckets();assert(not wrong)
 map=recipientMap;if useDialog then dialogQuest=q end
 event("ZONE_CHANGED_NEW_AREA")
 assert(select(5,buckets()))
 go("Level Guide");click(f.dungeon)
 if not useDialog then
  assert(f.dungeon.caption:GetText()=="Dungeons: off" and f.heldHandoff and f.heldHandoff.quest.id==q
      and f.mapNext:IsShown() and not f.trackNext:IsShown(),
   "a verified outdoor Doan hand-in vanished while dungeon work was opted out")
  click(f.mapNext)
  assert(openToMap==recipientMap and pin==own and native==224 and writes==0
      and AT.char.levelGuideBatchPilotRecords==nil)
  openToMap=nil;requests=false
  map=1432;event("ZONE_CHANGED_NEW_AREA")
  assert(not f.heldHandoff,"dungeon opt-out should not show a remote hand-in detour")
  map=recipientMap;event("ZONE_CHANGED_NEW_AREA")
  assert(f.heldHandoff and f.heldHandoff.quest.id==q)
 end
 click(f.bestAreas)
 assert(select(2,buckets())==0,"credit cannot bypass explicit Dungeon opt-out")
 go("Level Guide");click(f.dungeon)
 if not useDialog then
  map=1432;event("ZONE_CHANGED_NEW_AREA")
  assert(f.dungeon.caption:GetText()=="Dungeons: on" and f.heldHandoff
      and f.heldHandoff.quest.id==q and f.heldHandoff.map==recipientMap
      and f.mapNext:IsShown() and not f.trackNext:IsShown(),
   "verified outdoor Doan return is missing before arrival even with dungeon planning on")
  click(f.mapNext)
  assert(openToMap==recipientMap and pin==own and native==224 and writes==0
      and AT.char.levelGuideBatchPilotRecords==nil)
  openToMap=nil;requests=false
  offers[recipientMap]=nil;event("QUEST_LOG_UPDATE",q)
  assert(not f.heldHandoff,"an uncorroborated transfer may not produce a remote dungeon payout")
  local source=assert(AT.ForeverSupplementalTurnInReferences[q][1])
  offers[recipientMap]={{questID=q,isQuestStart=false,inProgress=false,mapID=recipientMap,x=source[2],y=source[3]}}
  map=recipientMap;event("ZONE_CHANGED_NEW_AREA")
 end
 click(f.bestAreas)
 assert(select(2,buckets())==1)
 if q==ORB then
  click(assert(select(5,buckets())).preview);click(assert(ranked()).browse)
  assert(w.selectedQuest==q)
  level=34;gray[q]=true;event("PLAYER_LEVEL_UP",level)
  assert(w.selectedQuest==q and w.rewardSummary.availableXP==0)
 end
 held={};flags[q]=true;dialogQuest=nil;event("QUEST_TURNED_IN",q)
 if q==ORB then assert(not w.selectedQuest and not w.mapButton.quest) end
 assert(select(2,buckets())==0 and pin==own and native==224 and writes==0)
 AT.ToggleLevelGuide();AT.char={}
 assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
 print("PASS exact "..q..": "..bucketCount.." true dungeon objective entries; 1 current outdoor ready payout, native opt-in and pin safeguards")
end
if os.getenv("NQT_SHARED_DUNGEON_READY")~="paladin" then
 case(ORB,30,1413,2,"Doan Karhan",1800,false)
end
case(TEST,24,1455,3,"Jordan Stilwell",3850,true)

-- A native Accept pane proves Doan Karhan's name, not GPS. Every Orb
-- dungeon card must keep the same source strength; a copied alternate
-- cannot replace it with a point from historical records.
AT.char={}
guid,map,level="Player-123-6534",1413,25
race,side,class,classID="Orc","Horde","Warlock",9
held,offers,flags={}, {},{}
dialogQuest,dialogActor=ORB,"Doan Karhan"
QuestFrameProgressPanel.IsVisible=function()return false end
QuestFrameCompleteButton.IsVisible=function()return false end
QuestFrameDetailPanel={IsVisible=function()return dialogQuest~=nil end}
QuestFrameAcceptButton={IsVisible=function()return dialogQuest~=nil end}
AT.ToggleLevelGuide()
local wnd=assert(env.NQTLevelGuide)
local function click(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
click(wnd.tabs.dungeons)
for _,dungeon in ipairs(AT.ForeverDungeonsForQuest(ORB)) do
 wnd.search:SetText(dungeon)
 local chosen
 for _,a in ipairs(wnd.areas)do if a:IsShown() and a.place and a.place.name==dungeon then chosen=a;break end end
 click(chosen)
 local visible
 for _,b in ipairs(wnd.quests)do if b:IsShown() and b.record and b.record.id==ORB then visible=b;break end end
 assert(visible and visible.record.status=="Pick up")
 local q=visible.record
 assert(q.giver and q.giver.name=="Doan Karhan" and not q.giver.map and not visible.waypoint:IsShown(),
  "Dungeon copy incorrectly invents a verified route from an Accept pane without a point: "..dungeon)
 assert(AT.GetDungeonGuideWalkthrough(q,chosen.place)[1].text:find("Doan Karhan",1,true))
end
assert(writes==0)
-- The dialog may close while the guide is open; neither copy stays confirmed
-- without fresh client proof. A fresh exact map observation restores them.
local function redraw(kind)
 assert(wnd.events[kind]);wnd.scripts.OnEvent(wnd,kind);flush()
end
local function copies(wantLive,wantPosition)
 local count=0
 for _,place in ipairs(wnd.result.places) do
  if place.kind=="dungeon" then
   for _,q in ipairs(place.quests) do
    if q.id==ORB and q.status=="Pick up" and q.confirmed then
     count=count+1
     assert(not wantPosition or q.giver.map==1413 and q.giver.x==.493 and q.giver.y==.572)
    end
   end
  end
 end
 assert(count==(wantLive and 2 or 0))
end
dialogQuest=nil;redraw("QUEST_FINISHED");copies(false)
offers[1413]={{questID=ORB,isQuestStart=true,startMapID=1413,x=.493,y=.572,questGiverName="Doan Karhan"}}
redraw("QUEST_POI_UPDATE");copies(true,true)
assert(writes==0)
print("PASS both Orb of Soran'ruk dungeon cards preserve the native pickup evidence strength, never invent GPS, and update on dialog closure and fresh POI")

-- Preserve an explicit Dungeon walkthrough selection while the native
-- client confirms acceptance but hasn't populated its quest-log row.
if wnd.inQuestLog:GetChecked() then wnd.inQuestLog:SetChecked(false);click(wnd.inQuestLog) end
local selected
for _,r in ipairs(wnd.quests) do if r:IsShown() and r.record and r.record.id==ORB then selected=r;break end end
click(selected)
assert(wnd.selectedQuest==ORB and wnd.browseQuest.id==ORB)
local accepted=false
local oldOnQuest=C_QuestLog.IsOnQuest
C_QuestLog.IsOnQuest=function(q)return q==ORB and accepted or oldOnQuest(q) end
accepted=true
offers[1413]={}
wnd.scripts.OnEvent(wnd,"QUEST_ACCEPTED",nil,ORB);flush()
assert(wnd.browseQuest and wnd.browseQuest.id==ORB and wnd.selectedQuest==nil,
 "finishing the pickup lost the player's explicit Dungeon walkthrough before the quest row arrived")
assert(not wnd.mapButton.quest and not wnd.nextDungeonMap:IsShown() and not wnd.objectives.scroll:IsShown())
assert(wnd.heroAction:GetText():find("Waiting for the quest log",1,true))
held={{questID=ORB,title=AT.ForeverLevelGuideQuests[ORB][9],level=25,isComplete=false}}
redraw("QUEST_LOG_UPDATE")
assert(wnd.selectedQuest==ORB and wnd.browseQuest.held and wnd.objectives.scroll:IsShown())
held={};flags[ORB]=true -- leave native IsOnQuest briefly stale after completed turn-in
wnd.scripts.OnEvent(wnd,"QUEST_TURNED_IN",ORB);flush()
assert(not wnd.browseQuest and not wnd.selectedQuest and not wnd.nextDungeonMap:IsShown() and writes==0)
print("PASS Dungeon Browse retains the accepted selection through pending log data, restores it on the exact native row, and clears it after turn-in")
