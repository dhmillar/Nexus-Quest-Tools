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
-- An objective can belong to one zone and pay out in a different verified chart.
local missingPayouts={}
for i,case in ipairs({
 {293,1437,"Wetlands",1453,"Stormwind City",1284,"Archbishop Benedictus",{2944}},
 {5245,1452,"Winterspring",1423,"Eastern Plaguelands",10304,"Aurora Skycaller",{12896,12897,12898,12899}},
}) do
 if w then AT.ToggleLevelGuide() end;AT.char={}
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
  for _,o in ipairs(objectives[QID])do o.numFulfilled,o.finished=0,false end
  openToMap=nil
  click(exact.map)
  assert(not openToMap,"a stale reward-map click cannot follow the old hand-in")
  event("QUEST_LOG_UPDATE",QID)
  assert(not bestArea(QID) and pin==originalPin and not plan() and nativeWrites==0 and waypointWrites==0)
 end
end
assert(#missingPayouts==0,table.concat(missingPayouts,","))
print("PASS live moved payout #293/#5245: XP counted once at verified recipient, retraction and passive map, no navigation writes")
