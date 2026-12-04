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
-- This real delivery starts at the Tanaris gravestone and goes to Linken
-- in Un'Goro. The user can open Journey for the first time while still in
-- Tanaris. No local NPC or map offer is needed for this actually held work.
if w then AT.ToggleLevelGuide() end;AT.char={}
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
available=0 -- a held turn-in requires no new log slot
open();flush()
local outside,previousPlace=find(w.result,SWORD)
assert(outside and outside.held and outside.status=="Turn in" and previousPlace.map==1449)
local m,x,y=AT.GetReadyQuestTurnInPoint(SWORD,1446)
assert(m==1449 and x==expected[2] and y==expected[3],"real standalone destination must be available")
assert(f.nextQuest==SWORD and f.nextStatus=="turn_in" and f.mapNext:IsShown() and not f.trackNext:IsShown(),
 "cold Tanaris Journey has no next action for this exact held Un'Goro delivery despite a verified destination")
openToMap=nil
local reads=mapQueries
click(f.mapNext)
assert(openToMap==1449 and not plan()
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

print("PASS cold Tanaris #3914 to Linken: explicit remote chart, full quest log, ready rollback and pin isolation")
