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

-- Independently documented strict same-zone predecessors already bundled
-- in NQTDB. Runtime fixture intentionally keeps bulk and individual server
-- history cold after the actual native turn-in event.
local STRANGLE,RIVER=1434,2548
maps[STRANGLE]={name="Stranglethorn Vale",mapType=3}
maps[RIVER]={name="Riverglades",mapType=3}
maps[1432]={name="Loch Modan",mapType=3}
local race,side="Orc","Horde"
local floorMap
function UnitFactionGroup()return side end
function UnitRace()return race,race,side=="Alliance" and 3 or 2 end
function GetLocale()return "enUS"end
C_Map.GetAreaInfo=function(a)
 if a==33 then return "Stranglethorn Vale" end
 if a==16591 then return "Riverglades" end
end
C_QuestLog.GetQuestUiMapID=function()return floorMap end
C_QuestLog.GetNextWaypointForMap=nil
C_QuestLog.GetLogIndexForQuestID=function(q)
 for i,r in ipairs(held)do if r.questID==q then return i end end
end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
C_QuestLog.GetAllCompletedQuestIDs=function()return nil end
C_QuestLog.ReadyForTurnIn=function(q)
 for _,r in ipairs(held)do if r.questID==q then return r.isComplete==1 end end
 return false
end
C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
local blocked={}
C_QuestLog.IsQuestDisabledForSession=function(q)return blocked[q]==true end
GossipFrame={IsShown=function()return false end}
local forcedQuestLine
C_QuestLine={GetAvailableQuestLines=function(m)return m==floorMap and forcedQuestLine or nil end}
local openMapRequests=0
WorldMapFrame.GetMapID=function()return openToMap end
WorldMapFrame.SetMapID=function(_,i)openToMap=i;openMapRequests=openMapRequests+1 end
AT.GetQuestHUDManualFocus=function()return native end
AT.GetWalkingNavigationID=function()return native,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1;return true end
local function entry(q,complete)
 local d=assert(AT.ForeverLevelGuideQuests[q])
 return {questID=q,title=d[9],level=d[2],isComplete=complete and 1 or false}
end
-- #143 sends the player from Lakeshire into Westfall before #144 can start.
-- A stale POI for the follow-up is not an offer while the one documented
-- predecessor is still in the log and verified not repeatable.
local prior,nextq=143,144
local playerPin={uiMapID=1436,position={GetXY=function()return .5,.4 end}}
side,race,level,map,guid="Alliance","Dwarf",20,1433,"Player-123-6533"
maps[1433]={name="Redridge Mountains",mapType=3}
maps[1436]={name="Westfall",mapType=3}
C_Map.GetAreaInfo=function(a) return a==44 and "Redridge Mountains" or a==40 and "Westfall" end
local function logRow(q)
 local d=assert(AT.ForeverLevelGuideQuests[q])
 return {questID=q,title=d[9],level=d[2],isComplete=1}
end
local g=assert(AT.LevelGuideQuestGivers[nextq][1])
assert(g[1]==1436 and AT.NQTDB.GuideChainPredecessors[nextq][1]==prior)
local nextStart={questID=nextq,isQuestStart=true,startMapID=g[1],x=g[2],y=g[3],questGiverName=g[6]}
held={logRow(prior)};offers={[1436]={nextStart}};rewards={[nextq]=200};pin=playerPin
C_QuestLog.IsQuestRepeatable=function(q)if q==prior then return false end end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
C_QuestLog.IsQuestTrivial=function()return false end
C_QuestLog.GetQuestUiMapID=function()return 1436 end
AT.ToggleLevelGuide()
local wnd=assert(env.NQTLevelGuide)
flush()
local journey=assert(wnd.batchView)
local function event(name,id) assert(wnd.events[name]);wnd.scripts.OnEvent(wnd,name,id);flush() end
local function pickup()
 for _,p in ipairs(wnd.result.places) do
  if p.map==1436 and p.kind=="zone" then
   for _,q in ipairs(p.quests)do if q.id==nextq then return q.status=="Pick up" end end
  end
 end
end
map=1436;event("ZONE_CHANGED_NEW_AREA")
assert(not pickup() and journey.nextQuest~=nextq,"cross-zone stale pickup appeared before its held predecessor was turned in")
held={};C_QuestLog.IsQuestFlaggedCompleted=function()return nil end;event("QUEST_LOG_UPDATE")
assert(not pickup() and journey.nextQuest~=nextq,"pending history was treated as a completed predecessor")
event("QUEST_TURNED_IN",prior)
assert(pickup() and journey.nextQuest==nextq and journey.nextStatus=="pick_up","verified exact Westfall offer did not unlock after the native turn-in while completion history was cold")
offers[1436]={};event("QUEST_POI_UPDATE")
assert(not pickup() and journey.nextQuest~=nextq,"completion alone must not promote a recorded lead")
assert(pin==playerPin and writes==0 and not AT.char.levelGuideBatchPilotRecords)
print("PASS Redridge to Westfall #143→#144: stale or pending prerequisite blocked, exact current offer only after real turn-in")


-- A first-time Guide can open after the genuine turn-in while native
-- completion history still has not published the character's quest.
do
 AT.ToggleLevelGuide()
 frames={}
 AT.char={}
 env.NQTLevelGuide=nil
 guid="Player-123-7481"
 held={};offers={[1436]={nextStart}}
 C_QuestLog.IsQuestFlaggedCompleted=function()return nil end
 assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
 local function dispatch(event,id)
  for _,frame in ipairs(frames) do
   if frame.events[event] and frame.scripts.OnEvent then frame.scripts.OnEvent(frame,event,id) end
  end
 end
 local scans=mapQueries
 dispatch("QUEST_TURNED_IN",prior)
 assert(not env.NQTLevelGuide and mapQueries==scans and not AT.char.levelGuideBatchPilotRecords)
 AT.ToggleLevelGuide();wnd=assert(env.NQTLevelGuide);flush();journey=wnd.batchView
 assert(pickup() and journey.nextQuest==nextq and journey.nextStatus=="pick_up",
  "a witnessed Redridge hand-in before the first Guide open did not unlock the verified Westfall offer")
 assert(pin==playerPin and writes==0)
 offers[1436]={};wnd.scripts.OnEvent(wnd,"QUEST_POI_UPDATE");flush()
 assert(not pickup() and journey.nextQuest~=nextq,"a witnessed hand-in cannot create a recorded-only offer")
 AT.ToggleLevelGuide()
 frames={};AT.char={};env.NQTLevelGuide=nil
 guid="Player-123-7482";offers={[1436]={nextStart}}
 assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
 AT.ToggleLevelGuide();wnd=assert(env.NQTLevelGuide);flush();journey=wnd.batchView
 assert(not pickup() and journey.nextQuest~=nextq and not AT.char.levelGuideTurnIns,
   "another character inherited the pre-open turn-in")
 assert(pin==playerPin and writes==0)
end
print("PASS pre-open native turn-in history retains the exact successor, requires the live offer, and stays character-local")
