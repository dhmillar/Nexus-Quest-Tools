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
local LEAD,NEXT,HELD,OLD=95748,95770,604,213
map,level=1434,40
maps[1434]={name="Stranglethorn Vale",mapType=3}
function UnitRace()return "Orc","Orc",2 end
function UnitFactionGroup()return "Horde" end
C_QuestLog.GetQuestUiMapID=function()return 1434 end
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==HELD and m==1434 then return .3,.83 end end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end -- stale native history controlled by actual turn-in event
local pinBefore={uiMapID=1434,position={GetXY=function()return .33,.45 end}}
pin=pinBefore;native=HELD
AT.GetQuestHUDManualFocus=function()return HELD end
AT.GetWalkingNavigationID=function()return -1,"waypoint" end
assert(AT.NQTDB.RecordedStartPrerequisites[NEXT][1]==LEAD)
local function entry(id,complete)
 local d=assert(AT.ForeverLevelGuideQuests[id])
 return {questID=id,title=d[9],level=d[2],isComplete=complete}
end
local function offer(id)
 local g=assert(AT.LevelGuideQuestGivers[id][1]);assert(g[1]==1434)
 return {questID=id,isQuestStart=true,startMapID=g[1],x=g[2],y=g[3],questGiverName=g[6]}
end
local atGiver=false
GossipFrame={IsShown=function()return atGiver end}
function UnitName(u)if u=="npc" and atGiver then return "Kin'weelay" end end
C_GossipInfo={GetAvailableQuests=function()
 return {{questID=NEXT,title="Locating the Lost City",questLevel=40}}
end}
local function progress(n)
 objectives[HELD]={
  {type="monster",npcID=1563,numRequired=10,numFulfilled=n,finished=false,text=("Bloodsail Swashbuckler slain: %d/10"):format(n)},
  {type="item",itemID=3920,numRequired=1,numFulfilled=0,finished=false,text="Bloodsail Charts: 0/1"},
  {type="item",itemID=3921,numRequired=1,numFulfilled=0,finished=false,text="Bloodsail Orders: 0/1"}}
end
local w,f,area
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"expected a visible Journey button")
 b.scripts.OnClick(b,"LeftButton")
end
local function event(e,a,b)
 assert(w.events[e]);w.scripts.OnEvent(w,e,a,b);flush()
end
local function row(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info.id==q then return r end end
end
local function saved()return assert(AT.char.levelGuideBatchPilotRecords[guid])end
local function noWrites()
 assert(writes==0 and pin==pinBefore and native==HELD)
end

available=25;progress(2)
held={entry(HELD,false)}
local ready,disabled=1,nil
C_QuestLog.IsQuestDisabledForSession=function(q)return q==disabled end
C_QuestLog.ReadyForTurnIn=function(q) if q==HELD then return ready end end
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView
local function expect(phase)
 local r=row(HELD)
 assert(r and r.info.status==phase, "expected "..phase.." got "..tostring(r and r.info.status))
 assert(writes==0 and pin==pinBefore and native==HELD and not AT.char.levelGuideBatchPilotRecords)
end
held[1].isComplete=nil
event("QUEST_LOG_UPDATE");expect("turn_in")
ready=0;event("QUEST_LOG_UPDATE");expect("objectives")
ready=1;disabled=HELD;event("QUEST_LOG_UPDATE");assert(not row(HELD) or row(HELD).info.status=="ineligible");assert(f.nextQuest~=HELD)
disabled=nil
AT.GetLevelGuideQuestLog=function()return {[HELD]={title="cached",complete=true}} end
held[1].isComplete=false;ready=false
AT.IsQuestReadyForTurnIn=function(q)if q==HELD then return false end end
event("QUEST_LOG_UPDATE");expect("objectives")
held[1].isComplete=1;event("QUEST_LOG_UPDATE");expect("turn_in")
held[1].isComplete=nil;event("QUEST_LOG_UPDATE");expect("turn_in")
held[1].isComplete=0;ready=true;event("QUEST_LOG_UPDATE");expect("turn_in")
ready=0;event("QUEST_LOG_UPDATE");expect("objectives")
held[1].isComplete=1;held[1].isHidden=true;event("QUEST_LOG_UPDATE")
assert(not row(HELD) or not row(HELD).info.actionable)
assert(f.nextQuest~=HELD)
held[1].isHidden=false;event("QUEST_LOG_UPDATE");expect("turn_in")
local stale=assert(row(HELD)).map.scripts.OnClick
held[1].isHidden=true;event("QUEST_TURNED_IN",HELD)
stale(row(HELD) and row(HELD).map or f.mapNext,"LeftButton")
assert(not row(HELD) or (row(HELD).info.status=="turned_in" and not row(HELD).info.actionable))
assert(f.nextQuest~=HELD and not openToMap and writes==0 and pin==pinBefore and not AT.char.levelGuideBatchPilotRecords)
print("PASS native numeric readiness, stale HUD overrides, hidden row and no writes")
