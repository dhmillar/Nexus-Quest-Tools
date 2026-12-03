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
 function obj:GetPoint() return unpack(self.point or {}) end
 function obj:ClearAllPoints() self.point=nil end
 function obj:SetScale(v) self.scale=v end
 function obj:GetScale() return self.scale or 1 end
 function obj:SetResizeBounds(a,b,c,d) self.bounds={a,b,c,d} end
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
 function obj:CreateFontString() local f=object();f.parent=self;fonts[#fonts+1]=f;return f end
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
local A,B,SKIP,REMOTE=91758,91772,91752,8366
map,level=1429,4
maps[1429]={name="Elwynn Forest",mapType=3}
maps[1436]={name="Westfall",mapType=3}
C_Map.GetQuestUiMapID=function()return 1429 end
C_QuestLog.GetQuestUiMapID=function(q)return q==REMOTE and 1446 or 1429 end
local clock=25000
function GetServerTime()clock=clock+1;return clock end
local manual=224
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual,"hud" end
C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=A and id~=B and id~=SKIP and id~=REMOTE end
local function real(id,completed)
 local d=assert(AT.ForeverLevelGuideQuests[id])
 return {questID=id,title=d[9],level=d[2],isComplete=completed}
end
local function offer(id)
 local g=assert(AT.LevelGuideQuestGivers[id][1]);assert(g[1]==1429)
 return {questID=id,isQuestStart=true,startMapID=g[1],x=g[2],y=g[3],questGiverName=g[6]}
end
local w,j
local function getLine()
 for _,font in ipairs(fonts)do
  if font.parent==j and font.point and font.point[1]=="TOPLEFT" and font.point[3]==-61 then return font:GetText() end
 end
 error("no actual Next Action label in Journey frame")
end
local function button(b)
 assert(b and b:IsShown() and b.scripts.OnClick)
 b.scripts.OnClick(b,"LeftButton")
end
local function row(id)
 for _,r in ipairs(j.rows)do if r:IsShown() and r.info.id==id then return r end end
end
local function event(e,id)
 assert(w.events[e],"window has no live event listener for "..e)
 w.scripts.OnEvent(w,e,id);flush()
end
local function saved()return assert(AT.char.levelGuideBatchPilotRecords[guid]) end
local function open()
 AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);j=w.batchView
end
local function noWrites()
 assert(writes==0 and pin and native==224 and manual==224 and not requests)
end
pin={uiMapID=1429,position={GetXY=function()return .26,.44 end}};native=224
held={real(A,1)};offers[1429]={offer(SKIP)}
open()
assert(j.nextQuest==A and row(A).info.status=="turn_in" and getLine():find("Follow That Kobold!",1,true))
button(j.start);assert(#saved().ids==2 and saved().ids[1]==A)
button(row(SKIP).skip);assert(saved().skipped[SKIP])
local batch=saved().batch
-- Hold the independent user pin/manual focus; closing & reopening the plan
-- remains a paused restore, not a silent reacquisition of either.
AT.ToggleLevelGuide()
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
open();assert(j.resume:IsShown() and not j.nextQuest and getLine():find("Resume",1,true))
button(j.resume);assert(j.nextQuest==A and row(SKIP).info.status=="skipped")
held={};event("QUEST_TURNED_IN",A)
assert(not j.nextQuest and row(A).info.status=="turned_in" and row(SKIP).info.status=="skipped" and not row(B))
assert(not getLine():find("New local",1,true),"a previously skipped candidate is not new work")
noWrites()
held={real(REMOTE,false)};available=1 -- a real held remote quest fills the single-slot test cap
offers[1429][2]=offer(B)
event("QUEST_POI_UPDATE")
assert(not j.nextQuest and not row(B))
assert(getLine():find("Free a quest-log slot",1,true),"a new pickup with no slot must not be presented as ready: "..getLine())
available=nil;event("QUEST_LOG_UPDATE")
assert(getLine():find("Check your quest-log space",1,true),"it must not claim unreadable capacity permits a pickup")
available=25;event("QUEST_LOG_UPDATE")
assert(j.start:IsShown() and j.start.caption:GetText()=="Rebuild journey")
assert(getLine():find("New local quests found",1,true) and getLine():find("Rebuild journey",1,true),
 "the final saved hand-in hides the confirmed new Tordrin offer behind stale wording: "..getLine())
assert(not j.trackNext:IsShown() and not j.mapNext:IsShown())
assert(saved().batch==batch and #saved().ids==2 and saved().skipped[SKIP] and not row(B))

-- Real same-hub continuation: Tordrin completes Follow That Kobold!
-- and can explicitly offer the follow-up before any map POI appears.
-- Merely standing in the same zone with an old offer must not qualify.
offers[1429][2]=nil
local atTordrin=true
GossipFrame={IsShown=function()return atTordrin end}
UnitName=function(unit)if atTordrin and unit=="npc" then return "Tordrin Sternblade" end end
C_GossipInfo={GetAvailableQuests=function()
 return atTordrin and {{questID=B,title="Shhh! We're Hunting Kobolds",questLevel=4,isIgnored=false,isTrivial=false}} or {}
end}
local currentPlan=saved()
do
button(w.tabs.zones)
local priorCensus=w.result
w.scripts.OnEvent(w,"GOSSIP_SHOW")
assert(w.result==priorCensus,"fixture must still have the queued update")
button(w.batchTab)
assert(j.nextQuest==B and w.result~=priorCensus,
 "Journey re-entry did not surface a confirmed Tordrin successor while the gossip update was queued")
local refreshed=w.result
flush()
assert(w.result==refreshed,"queued callback must not repeat the re-entry census")
end
assert(j.nextQuest==B and j.nextStatus=="pick_up" and getLine():find("Here now:",1,true)
 and getLine():find("Shhh! We're Hunting Kobolds",1,true),
 "a verified same-hub follow-up is unavailable in the current Journey until the player rebuilds")
assert(j.mapNext:IsShown() and not j.trackNext:IsShown()
 and saved()==currentPlan and saved().skipped[SKIP] and not row(B),
 "preview must not activate tracking or change the batch before explicit Rebuild")
openToMap=nil
button(j.mapNext)
assert(openToMap==1429 and saved()==currentPlan and not row(B) and writes==0 and native==224 and manual==224)
requests=false
local retainedRemote=held[1]
local originalPin=pin
AT.ToggleLevelGuide()
assert(not w:IsShown())
atTordrin=false;w.scripts.OnEvent(w,"GOSSIP_CLOSED")
held={retainedRemote,real(B,false)}
event("QUEST_ACCEPTED",B)
open();flush()
assert(j.nextQuest==B and j.nextStatus=="objectives" and getLine():find("Here now:",1,true),
 "closed Guide forgot the explicitly previewed exact Tordrin follow-up")
assert(saved()==currentPlan and not row(B) and saved().skipped[SKIP] and #saved().ids==2 and pin==originalPin)
noWrites()
held={retainedRemote};event("QUEST_REMOVED",B)
atTordrin=true;event("GOSSIP_SHOW")
assert(j.nextQuest==B and j.nextStatus=="pick_up" and j.mapNext:IsShown())
-- After removal the original map authorization is consumed. A hidden
-- acceptance of the same exact quest without a new View Map cannot re-mint it.
AT.ToggleLevelGuide();atTordrin=false;w.scripts.OnEvent(w,"GOSSIP_CLOSED")
held={retainedRemote,real(B,false)};event("QUEST_ACCEPTED",B)
open();flush()
assert(j.nextQuest~=B and saved()==currentPlan and pin==originalPin and writes==0,
 "mere prior visibility incorrectly authorized a hidden continuation")
held={retainedRemote};event("QUEST_REMOVED",B)
atTordrin=true;event("GOSSIP_SHOW")
openToMap=nil;requests=false
available=1;event("QUEST_LOG_UPDATE")
assert(not j.nextQuest and not j.mapNext:IsShown() and getLine():find("Free a quest-log slot",1,true))
available=nil;event("QUEST_LOG_UPDATE")
assert(not j.nextQuest and not j.mapNext:IsShown() and getLine():find("Check your quest-log space",1,true))
available=25;event("QUEST_LOG_UPDATE");assert(j.nextQuest==B and j.mapNext:IsShown())
atTordrin=false
w.scripts.OnEvent(w,"GOSSIP_CLOSED")
button(j.mapNext);flush()
assert(not openToMap and not j.nextQuest and not j.mapNext:IsShown()
 and saved()==currentPlan and saved().skipped[SKIP] and writes==0 and pin)
GossipFrame,C_GossipInfo,UnitName=nil,nil,nil
offers[1429][2]=offer(B)
event("QUEST_POI_UPDATE")
assert(not j.nextQuest and getLine():find("New local quests found",1,true),
 "a map-only marker still requires explicit Rebuild and cannot impersonate direct NPC proof")
print("PASS direct same-hub Tordrin continuation, stale Map guard and preserved plan/navigation")
local before=mapQueries
event("SUPER_TRACKING_CHANGED");assert(mapQueries==before and not j.nextQuest)
offers[1429]={offer(B)} -- skipped offer briefly unavailable on the same chart
event("QUEST_POI_UPDATE")
button(j.start)
assert(saved().batch~=batch and saved().skipped[SKIP],"same-chart Rebuild forgot an explicit skip when its offer disappeared")
assert(row(A) and row(A).info.status=="turned_in" and #saved().ids==3,
 "same-zone Rebuild forgot the previously verified turn-in when adding Tordrin's follow-up")
assert(j.nextQuest==B and row(B).info.status=="pick_up" and row(SKIP).info.status=="skipped")
assert(getLine():find("Shhh! We're Hunting Kobolds",1,true) and row(B).record.giver.name=="Tordrin Sternblade")
assert(not j.trackNext:IsShown() and j.mapNext:IsShown())
noWrites()
offers[1429]={offer(B),offer(SKIP)}
event("QUEST_POI_UPDATE")
assert(row(SKIP).info.status=="skipped" and saved().skipped[SKIP] and j.nextQuest==B)
button(row(SKIP).skip)
assert(not saved().skipped[SKIP] and row(SKIP).info.status=="pick_up")
noWrites()
print("PASS a returning same-chart offer stays skipped through Rebuild until an explicit Undo skip")

-- A player often opens Journey midway through an authored hub itinerary,
-- not at its first quest. The completed predecessor won't be in the current
-- recommendation rows at all; its ordinary server history is still fact.
local FAR,INITIAL,NEXT,AFTER=2548,95603,95613,95615
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5450",FAR,38
maps[FAR]={name="Riverglades",mapType=3}
C_Map.GetAreaInfo=function(id)if id==16591 then return "Riverglades" end end
C_QuestLog.GetQuestUiMapID=function()return FAR end
C_QuestLog.GetAllCompletedQuestIDs=function()return {INITIAL} end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
function GetLocale()return "enUS"end
local function rowlandOffer(q)
 local g=assert(AT.LevelGuideQuestGivers[q][1])
 assert(g[1]==FAR and g[5]==262031 and g[6]=="Sister Rowland")
 return {questID=q,isQuestStart=true,startMapID=FAR,x=g[2],y=g[3],questGiverName=g[6]}
end
assert(AT.NQTDB.RecordedStartPrerequisites[NEXT][1]==INITIAL and AT.NQTDB.RecordedStartPrerequisites[AFTER][1]==NEXT)
held,offers,objectives={},{},{}
offers[FAR]={rowlandOffer(NEXT)}
pin={uiMapID=FAR,position={GetXY=function()return .62,.81 end}}
local foreign=pin
open();flush()
assert(j.nextQuest==NEXT and row(NEXT).info.status=="pick_up" and not row(INITIAL))
button(j.start)
local context=saved()
assert(#context.ids==2 and context.ids[1]==NEXT and context.ids[2]==AFTER and row(AFTER) and not row(AFTER).info.actionable,
 "opening midway through a verified hub chain must retain its honest authored follow-up preview")
assert(not row(AFTER).track:IsShown() and not row(AFTER).map:IsShown())
AT.ToggleLevelGuide();assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT);open();flush()
assert(j.resume:IsShown() and not j.nextQuest and not row(AFTER).info.actionable)
button(j.resume)
assert(j.nextQuest==NEXT and saved().batch==context.batch and #saved().ids==2)
-- A wrong/stale native map pin for the follow-up cannot bypass the exact
-- recorded predecessor, merely because the step was in the saved plan.
offers[FAR][2]=rowlandOffer(AFTER);event("QUEST_POI_UPDATE")
assert(not row(AFTER).info.actionable and not row(AFTER).track:IsShown())
held={real(NEXT,false)};offers[FAR]={}
objectives[NEXT]={{type="item",itemID=17028,numFulfilled=2,numRequired=5,text="Candle: 2/5",finished=false}}
event("QUEST_ACCEPTED",NEXT)
assert(j.nextQuest==NEXT and j.nextStatus=="objectives" and not row(AFTER).info.actionable)
held[1].isComplete=1;event("QUEST_LOG_UPDATE")
assert(j.nextQuest==NEXT and j.nextStatus=="turn_in")

;(function()
 local original=C_QuestLog.IsQuestFlaggedCompleted
 local originalIndex=C_QuestLog.GetLogIndexForQuestID
 C_QuestLog.GetLogIndexForQuestID=function(q)for i,r in ipairs(held)do if r.questID==q then return i end end end
 held={};offers[FAR]={rowlandOffer(AFTER)}
 local function hasFollowup()
  for _,r in ipairs(j.areaPicker.rows)do
   if r:IsShown() and r.item and r.item.id=="zone:"..FAR then
    for _,step in ipairs(r.item.rows or {})do
     if step.id==AFTER and step.action=="pick_up" and step.actionable then return true end
    end
   end
  end
  return false
 end
 local before=mapQueries
 C_QuestLog.IsQuestFlaggedCompleted=function()return nil end
 button(j.bestAreas)
 assert(not hasFollowup() and mapQueries==before,"cold absence is not a turn-in or permission for a follow-up")
 j:ShowJourney()
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 button(j.bestAreas)
 assert(not hasFollowup() and mapQueries==before,"lost row without completed native history cannot unlock a follow-up")
 j:ShowJourney()
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==NEXT end
 local onQuest,isRepeat= C_QuestLog.IsOnQuest,C_QuestLog.IsRepeatableQuest
 C_QuestLog.IsOnQuest=function(q)if q==NEXT then return true end return onQuest(q) end
 button(j.bestAreas)
 assert(not hasFollowup() and mapQueries==before,"still-held native identity cannot count as fresh turn-in")
 j:ShowJourney()
 C_QuestLog.IsOnQuest=onQuest
 C_QuestLog.IsRepeatableQuest=function(q)if q==NEXT then return true end return isRepeat and isRepeat(q) end
 button(j.bestAreas)
 assert(not hasFollowup() and mapQueries==before,"historical completion of a repeatable must not trigger a census")
 j:ShowJourney()
 C_QuestLog.IsRepeatableQuest=isRepeat
 local prior=w.result.completed[NEXT];w.result.completed[NEXT]=true
 button(j.bestAreas)
 assert(not hasFollowup() and mapQueries==before,"already-known history is not a new turn-in")
 j:ShowJourney()
 w.result.completed[NEXT]=prior
 button(j.bestAreas)
 assert(hasFollowup() and mapQueries==before+49,
  "Best Areas lost the freshly unlocked exact Farholde follow-up after its predecessor's native turn-in")
 assert(saved()==context or saved().batch==context.batch);noWrites()
 j:ShowJourney();button(j.bestAreas)
 assert(hasFollowup() and mapQueries==before+49,"stable follow-up must not repeatedly requery map census")
 print("PASS exact Farholde native turn-in unlocks live follow-up in Best Areas before delayed quest event")
 j:ShowJourney()
 C_QuestLog.IsQuestFlaggedCompleted,C_QuestLog.GetLogIndexForQuestID=original,originalIndex
 offers[FAR]={}
end)()

held={};event("QUEST_TURNED_IN",NEXT)
assert(not j.nextQuest and row(NEXT).info.status=="turned_in" and not row(AFTER).info.actionable,
 "recorded follow-up without a genuine current offer must still not be an actionable pickup")
offers[FAR]={rowlandOffer(AFTER)}
local same=saved();event("QUEST_POI_UPDATE")
assert(j.nextQuest==AFTER and j.nextStatus=="pick_up" and row(AFTER).info.actionable and saved()==same,
 "after the exact predecessor turns in, a real freshly offered follow-up should become Next Action without Rebuild")
assert(not j.trackNext:IsShown() and j.mapNext:IsShown() and pin==foreign)
noWrites()
;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7961",FAR,38
 local previousPin=pin
 local nav={uiMapID=FAR,position={GetXY=function()return .62,.81 end}}
 pin=nav;held={real(NEXT,1)};offers[FAR]={rowlandOffer(AFTER)}
 local completed,wasHeld,repeats=false,nil,false
 local oldCompleted,oldHeld,oldRepeat,oldIndex=C_QuestLog.IsQuestFlaggedCompleted,C_QuestLog.IsOnQuest,C_QuestLog.IsRepeatableQuest,C_QuestLog.GetLogIndexForQuestID
 C_QuestLog.IsQuestFlaggedCompleted=function(q)
  if q==NEXT then return completed end
  return q==INITIAL
 end
 C_QuestLog.IsOnQuest=function(q)
  if q==NEXT and wasHeld~=nil then return wasHeld end
  return oldHeld(q)
 end
 C_QuestLog.IsRepeatableQuest=function(q)if q==NEXT then return repeats end return oldRepeat and oldRepeat(q) end
 C_QuestLog.GetLogIndexForQuestID=function(q)
  for i,r in ipairs(held)do if r.questID==q then return i end end
 end
 local model=assert(AT.GuidedBatchModel.Create(guid,"Farholde redemption",FAR,{NEXT,AFTER},false,"balanced"))
 AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(model))}
 open();flush();button(j.resume)
 local existing=saved()
 local index=C_QuestLog.GetLogIndexForQuestID
 local function arm()
  completed,wasHeld,repeats=false,nil,false
  C_QuestLog.GetLogIndexForQuestID=index
  held={real(NEXT,1)}
  event("QUEST_LOG_UPDATE")
  assert(j.nextQuest==NEXT and j.nextStatus=="turn_in" and not row(AFTER).info.actionable)
  button(w.tabs.zones) -- retain exact shown phase while the player hands it in
 end
 local function noRenew(reason)
  local reads=mapQueries;button(w.batchTab)
  assert(not row(AFTER).info.actionable and mapQueries==reads and saved()==existing,reason)
  noWrites()
 end
 arm();held={};completed=false
 noRenew("abandonment/absent exact completion cannot renew the Farholde chain")
 arm();held={};completed=nil
 noRenew("unknown native completion cannot renew the chain")
 arm();held={};completed=true;repeats=true
 noRenew("repeatable history cannot prove new redemption")
 arm();held={};completed=true;wasHeld=true
 noRenew("a contradictory still-held result cannot prove redemption")
 arm();held={};completed=true
 local knownHeld=C_QuestLog.IsOnQuest
 C_QuestLog.IsOnQuest=function(q)if q==NEXT then return nil end return knownHeld(q) end
 noRenew("unknown native held status cannot prove redemption")
 C_QuestLog.IsOnQuest=knownHeld
 arm();held={real(B,false)};completed=true
 C_QuestLog.GetLogIndexForQuestID=function(q)if q==NEXT then return 1 end return index(q) end
 noRenew("contradictory native index cannot prove that the previous step was redeemed")
 arm();held={};completed=true
 local before=mapQueries;button(w.batchTab)
 assert(j.nextQuest==AFTER and j.nextStatus=="pick_up" and row(AFTER).info.actionable,
  "Journey lost the exact Farholde follow-up after native hand-in before the queued event")
 assert(row(NEXT).info.status=="turned_in" and mapQueries==before+49 and saved()==existing and pin==nav)
 button(w.tabs.zones);button(w.batchTab)
 assert(j.nextQuest==AFTER and mapQueries==before+49 and saved()==existing)
 noWrites()
 C_QuestLog.IsQuestFlaggedCompleted,C_QuestLog.IsOnQuest,C_QuestLog.IsRepeatableQuest,C_QuestLog.GetLogIndexForQuestID=oldCompleted,oldHeld,oldRepeat,oldIndex
 pin=previousPin
 print("PASS exact native Farholde redemption unlocks the verified saved follow-up before the queued event")
end)()
-- Two unrelated first opens cannot borrow the previous character's plan
-- or turn-ins, even if a map exposes stale pins for both exact chain IDs.
AT.ToggleLevelGuide();AT.char={};guid="Player-123-5451"
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
offers[FAR]={rowlandOffer(NEXT),rowlandOffer(AFTER)}
open();flush()
assert(not j.nextQuest and not j.start:IsShown() and not AT.char.levelGuideBatchPilotRecords,
 "unknown completion on a cold first open must not create an active or speculative plan")
AT.ToggleLevelGuide();AT.char={};guid="Player-123-5452"
function UnitFactionGroup()return "Horde"end
function UnitRace()return "Orc","Orc",2 end
C_QuestLog.GetAllCompletedQuestIDs=function()return {INITIAL} end
open();flush()
assert(not j.nextQuest and not j.start:IsShown() and not AT.char.levelGuideBatchPilotRecords,
 "verified history does not make a wrong-faction map offer eligible")
noWrites()
print("PASS actual Farholde 95603→95613→95615 midway first-open, saved preview, resume, strict early-offer rejection, authentic no-Rebuild follow-up, cold and faction guards")
-- A cold map can have no start POI. Selecting a real NPC's offered quest
-- replaces Greeting/Gossip with native Accept detail before any acceptance.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5504",1429,4
held,offers,objectives={},{},{}
rewards[A]=35
function UnitFactionGroup()return "Alliance"end
function UnitRace()return "Human","Human",1 end
local detailVisible,acceptVisible,npcPresent,fromPlayer,gossipShown=false,false,false,false,false
local detailID,detailActor=A,"Marshal McBride"
local detailReads=0
QuestFrameDetailPanel={IsVisible=function()return detailVisible end}
QuestFrameAcceptButton={IsVisible=function()return acceptVisible end,IsEnabled=function()return false end}
function GetQuestID()detailReads=detailReads+1;return detailID end
function GetTitleText()return AT.ForeverLevelGuideQuests[A][9]end
function UnitExists(unit)return unit=="questnpc" and npcPresent end
function UnitIsPlayer(unit)if unit=="questnpc" then return fromPlayer end end
function UnitName(unit)
 if unit=="questnpc" and npcPresent or unit=="npc" and gossipShown then return detailActor end
end
GossipFrame={IsShown=function()return gossipShown end}
C_GossipInfo={GetAvailableQuests=function()
 return {{questID=A,questLevel=4,title=AT.ForeverLevelGuideQuests[A][9],isIgnored=false,isTrivial=false}}
end}
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=A end
local disabled
C_QuestLog.IsQuestDisabledForSession=function(q)return q==A and disabled==true end
local function currentInfo(id)
 for _,p in ipairs(w.result.places) do
  if p.id=="zone:1429" then
   for _,q in ipairs(p.quests) do if q.id==id then return q end end
  end
 end
end
local function notAnOffer()
 local q=currentInfo(A)
 assert(not q or q.status~="Pick up","stale, accepted, shared, hidden or blocked detail cannot promote a new offer")
end
open();flush()
assert(not j.nextQuest and not j.start:IsShown() and detailReads==0)
notAnOffer()
gossipShown=true;event("GOSSIP_SHOW")
assert(j.nextQuest==A and row(A).info.status=="pick_up",
 "existing real NPC gossip should already be an actionable offer")
gossipShown=false
detailVisible,acceptVisible,npcPresent=true,true,true
-- Blizzard's explicit Accept button can be temporarily disabled simply
-- during the description fade. Visibility with a live quest NPC is evidence.
local scansBefore=mapQueries
w.scripts.OnEvent(w,"QUEST_DETAIL",A)
w.scripts.OnEvent(w,"GOSSIP_CLOSED")
flush()
assert(row(A) and row(A).info.status=="pick_up" and j.nextQuest==A,
 "visible native Accept detail lost a genuine local quest after closing gossip: "..getLine())
assert(j.start:IsShown() and j.mapNext:IsShown() and not j.trackNext:IsShown())
assert(mapQueries-scansBefore>0 and mapQueries-scansBefore<60 and detailReads==1,
 "coalesced native details and gossip closure should still do one bounded guide census")
local shown=assert(currentInfo(A))
assert(shown.journeyOffers["zone:1429"]=="detail" and shown.giver.name=="Marshal McBride"
 and shown.journeyOfferMap==1429 and not shown.giver.map and not shown.giver.x,
 "the native NPC name and local chart must not create exact position/route proof")
local picker=j.areaPicker
button(j.bestAreas)
local areaReward
for _,r in ipairs(picker.rows) do
 if r:IsShown() and r.item and r.item.id=="zone:1429" then areaReward=r.item end
end
assert(areaReward and areaReward.verified==35 and areaReward.counts.pick_up==1,
 "genuine native detail must contribute its measured current reward once")
for _,b in ipairs(frames) do
 if b.parent==picker and b.caption and b.caption:GetText()=="Journey" and b:IsShown() then button(b);break end
end
-- Contradictory cached coordinates from a different actor on this very map
-- must not replace the person whose native detail is currently open.
offers[1429]={{questID=A,isQuestStart=true,startMapID=1429,x=.18,y=.28,questGiverName="Other Actor"}}
event("QUEST_POI_UPDATE")
shown=assert(currentInfo(A))
assert(shown.giver.name=="Marshal McBride" and not shown.giver.x and shown.journeyOfferMap==1429)
offers[1429]={offer(A)}
event("QUEST_POI_UPDATE")
shown=assert(currentInfo(A))
assert(shown.giver.name=="Marshal McBride" and shown.giver.nativeStart and shown.giver.map==1429 and shown.giver.x,
 "a separately verified current native POI for the same actor should stay available")
offers={}
-- Declining or hiding the pane invalidates its offer immediately, even if the
-- native detail ID remains readable. Invisible buttons, no NPC, and a party
-- sharer's player UnitToken are not a current observed local NPC offer.
detailVisible=false;event("QUEST_FINISHED");notAnOffer();assert(not j.nextQuest)
detailVisible=true;acceptVisible=false;event("QUEST_DETAIL");notAnOffer()
acceptVisible=true;npcPresent=false;event("QUEST_DETAIL");notAnOffer()
npcPresent=true;fromPlayer=true;event("QUEST_DETAIL");notAnOffer()
fromPlayer=false;detailID=A+.5;event("QUEST_DETAIL");notAnOffer()
detailID=A;disabled=true;event("QUEST_DETAIL");notAnOffer()
disabled=false;event("QUEST_DETAIL")
shown=assert(currentInfo(A));assert(shown.status=="Pick up")
-- Accept races ahead of the eventual native held row. The stale detail
-- cannot recreate an offer until authoritative abandonment or a new quest.
event("QUEST_ACCEPTED",A);notAnOffer()
held={real(A,false)};event("QUEST_LOG_UPDATE")
assert(currentInfo(A).status=="In log" and row(A).info.status=="objectives")
held={};event("QUEST_TURNED_IN",A);notAnOffer()
assert(pin==foreign and native==224 and manual==224 and writes==0 and not requests)
assert(not AT.char.levelGuideBatchPilotRecords,"passive dialog review must not save an itinerary")
print("PASS real Northshire Accept detail: cold open, read-only XP, closure/share/stale phases, chart-only proof and pin integrity")
-- A different active plan branch: a saved Loch Modan objective is still
-- valid, but the travelling character is now speaking to a verified local
-- NPC in Darkshore. Preview his real next offer without replacing the plan.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5551",1432,16
maps[1432]={name="Loch Modan",mapType=3}
maps[1439]={name="Darkshore",mapType=3}
local OLD_LOCH,LOCAL_DARK,OTHER_DARK=217,2118,984
held={real(OLD_LOCH,false)};offers={};available=25
pin={uiMapID=1432,position={GetXY=function()return .33,.71 end}}
local oldPin=pin
native,manual,requests=OLD_LOCH,OLD_LOCH,false
QuestFrameDetailPanel=nil;QuestFrameAcceptButton=nil
local talking=false
local npcOffer=LOCAL_DARK
local npcActor="Tharnariun Treetender"
local disabledOffer
GossipFrame={IsShown=function()return talking end}
C_GossipInfo={GetAvailableQuests=function()
 return {{questID=npcOffer,title=AT.ForeverLevelGuideQuests[npcOffer][9],questLevel=14,isIgnored=false,isTrivial=false}}
end}
function UnitName(unit)if talking and unit=="npc" then return npcActor end end
function UnitRace()return "Dwarf","Dwarf",3 end
function UnitFactionGroup()return "Alliance"end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=OLD_LOCH and q~=LOCAL_DARK and q~=OTHER_DARK end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
C_QuestLog.IsQuestDisabledForSession=function(q)return q==disabledOffer end
C_QuestLog.GetQuestUiMapID=function(q)return q==OLD_LOCH and 1432 or 1439 end
rewards[OLD_LOCH],rewards[LOCAL_DARK]=1600,975
open();flush()
assert(j.nextQuest==OLD_LOCH and row(OLD_LOCH).info.status=="objectives")
button(j.start)
local lochPlan=saved()
assert(lochPlan.map==1432 and #lochPlan.ids==1 and lochPlan.ids[1]==OLD_LOCH)
map=1439;event("ZONE_CHANGED_NEW_AREA")
assert(j.nextQuest==OLD_LOCH and saved()==lochPlan and not row(LOCAL_DARK))
-- A map-only marker remains useful in normal Browse, but must not automatically
-- replace the active header as though the player was speaking to the giver.
offers[1439]={{questID=LOCAL_DARK,isQuestStart=true,startMapID=1439,x=.388,y=.434,questGiverName=npcActor}}
event("QUEST_POI_UPDATE")
assert(j.nextQuest==OLD_LOCH)
offers={}
local startReads=mapQueries
event("QUEST_LOG_UPDATE")
local normalReads=mapQueries-startReads
talking=true
startReads=mapQueries;event("GOSSIP_SHOW")
assert(j.nextQuest==LOCAL_DARK and j.nextStatus=="pick_up" and getLine():find("Plagued Lands",1,true),
 "a real new Darkshore NPC offer is being hidden behind the old off-zone objective: "..getLine())
assert(mapQueries-startReads==normalReads and normalReads<60 and j.mapNext:IsShown() and not j.trackNext:IsShown())
assert(row(OLD_LOCH) and row(OLD_LOCH).info.status=="objectives" and not row(LOCAL_DARK))
assert(saved()==lochPlan and #saved().ids==1 and pin==oldPin and native==OLD_LOCH and writes==0)
assert(j.start:IsShown() and j.start.caption:GetText()=="Rebuild journey")
openToMap=nil;button(j.mapNext)
assert(openToMap==1439 and saved()==lochPlan and pin==oldPin and writes==0)
-- If the NPC closes or the offer is disabled while the existing UI is still
-- up, a stale header click must not open the false preview or touch the pin.
talking=false;openToMap=nil
w.scripts.OnEvent(w,"GOSSIP_CLOSED")
button(j.mapNext);flush()
assert(openToMap==nil and j.nextQuest==OLD_LOCH and saved()==lochPlan and pin==oldPin and writes==0)
talking=true;disabledOffer=LOCAL_DARK
event("GOSSIP_SHOW")
assert(j.nextQuest==OLD_LOCH)
disabledOffer=nil;available=1;event("QUEST_LOG_UPDATE")
assert(j.nextQuest==OLD_LOCH,"a full log cannot promote an unaccepted new branch")
available=nil;event("QUEST_LOG_UPDATE")
assert(j.nextQuest==OLD_LOCH,"an unreadable quest cap is not permission to recommend a pickup")
available=25;event("QUEST_LOG_UPDATE")
assert(j.nextQuest==LOCAL_DARK)
-- A prior or deferred Track click may not operate on a preview-only row.
j.trackNext.scripts.OnClick(j.trackNext,"LeftButton")
assert(writes==0 and pin==oldPin and native==OLD_LOCH and saved()==lochPlan)
button(j.start)
assert(j.nextQuest==LOCAL_DARK and row(LOCAL_DARK).info.status=="pick_up"
 and saved()~=lochPlan and saved().map==1439 and saved().ids[1]==LOCAL_DARK and not row(OLD_LOCH))
-- The new local saved objective genuinely ready to proceed must still win
-- over a different NPC's outside-plan branch in the same area.
held={real(OLD_LOCH,false),real(LOCAL_DARK,false)}
npcOffer,npcActor=OTHER_DARK,"Terenthis"
event("QUEST_ACCEPTED",LOCAL_DARK)
event("GOSSIP_SHOW")
assert(j.nextQuest==LOCAL_DARK and row(LOCAL_DARK).info.status=="objectives" and not row(OTHER_DARK))
assert(writes==0 and pin==oldPin and native==OLD_LOCH and manual==OLD_LOCH)
print("PASS actual Loch Modan #217 -> local Darkshore #2118 branch, passive Map revalidation, capacity, saved plan and pin protection")
-- Accepting a genuine delivery can satisfy its item right away, before
-- the client publishes the enumerable row. Both native exact-ID phase
-- oracles, not the item/objective or the event by itself, must prove readiness.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5571",1429,6
local LETTER,BANDANAS=106,83
local exactHeld,exactReady,exactDone,reportedCount=false,false,false,0
held,objectives={},{}
available=1;requests=false
offers={[1429]={{questID=LETTER,isQuestStart=true,startMapID=1429,x=.432,y=.897,questGiverName="Maybell Maclure"}}}
rewards[LETTER],rewards[BANDANAS]=140,775
GossipFrame=nil;QuestFrameDetailPanel=nil;QuestFrameRewardPanel=nil
C_QuestLog.IsOnQuest=function(q)return q==LETTER and exactHeld or false end
C_QuestLog.ReadyForTurnIn=function(q)if q==LETTER then return exactReady end end
C_QuestLog.GetNumQuestLogEntries=function()return #held,reportedCount end
C_QuestLog.GetQuestUiMapID=function()return 1429 end
C_QuestLog.IsQuestFlaggedCompleted=function(q)
 if q==LETTER then return exactDone end
 return q~=BANDANAS
end
local rejectedLetter=false
C_QuestLog.IsQuestDisabledForSession=function(q)return q==LETTER and rejectedLetter end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
C_Item={GetItemCount=function(item)return item==1208 and 1 or 0 end}
CompleteQuest=function()writes=writes+1 end
GetQuestReward=function()writes=writes+1 end
local preservedPin={uiMapID=1429,position={GetXY=function()return .23,.80 end}}
pin,native,manual=preservedPin,OLD_LOCH,OLD_LOCH
local function letterInfo()
 for _,p in ipairs(w.result.places) do
  for _,q in ipairs(p.quests) do if q.id==LETTER then return q end end
 end
end
local function forecast(zone)
 for _,r in ipairs(j.areaPicker.rows) do
  if r:IsShown() and r.item and r.item.id==zone then return r.item end
 end
end
local function showJourney()
 for _,b in ipairs(frames) do
  if b.parent==j.areaPicker and b.caption and b.caption:GetText()=="Journey" and b:IsShown() then button(b);return end
 end
 error("missing Journey callback")
end
open();flush()
assert(j.nextQuest==LETTER and row(LETTER).info.status=="pick_up")
button(j.start)
local savedLetter=saved()
assert(savedLetter.map==1429 and #savedLetter.ids==1 and savedLetter.ids[1]==LETTER)
objectives[LETTER]={{type="item",itemID=1208,numRequired=1,numFulfilled=1,text="Maybell's Love Letter: 1/1",finished=true}}
-- One exact readiness oracle without exact ownership and a positive bag
-- objective is not yet authoritative held readiness.
exactReady=true
event("QUEST_ACCEPTED",LETTER)
assert(not letterInfo() and j.nextQuest~=LETTER)
exactHeld,exactReady=true,false
event("QUEST_LOG_UPDATE")
assert(not letterInfo() and row(LETTER).info.status~="turn_in","an accepted item and native held signal alone must not infer the ready phase")
-- Report that the last standard quest slot is now consumed, but simulate
-- the independent log-row iterator still waiting to refresh. A concurrent
-- native offer from Remy must still be blocked by the actual capacity.
reportedCount,exactReady=1,true
offers[1429][2]={questID=BANDANAS,isQuestStart=true,startMapID=1429,x=.795,y=.687,questGiverName="Sara Timberlain"}
rejectedLetter=true;event("QUEST_LOG_UPDATE")
assert(not letterInfo() and not j.mapNext:IsShown(),"session-rejected quest cannot become an interim candidate")
rejectedLetter=false
local oldReads=mapQueries
event("QUEST_LOG_UPDATE")
local known=letterInfo()
assert(known and known.held and known.status=="Turn in" and j.nextQuest==LETTER and row(LETTER).info.status=="turn_in",
 "the native exact accepted-and-ready delivery lost its census row with stale log: "..getLine()..
 "; Map usable: "..tostring(j.mapNext:IsShown()))
assert(known.exactXP==140 and saved()==savedLetter and j.mapNext:IsShown() and not j.trackNext:IsShown())
assert(mapQueries-oldReads>0 and mapQueries-oldReads<60,"ready transition should not add another map census")
button(j.bestAreas)
local region=assert(forecast("zone:1429"))
assert(region.counts.turn_in==1 and region.counts.pick_up==0 and region.verified==140 and #region.blocked==1
 and region.blocked[1].id==BANDANAS and region.blocked[1].blockedReason=="log_full")
available=nil;event("QUEST_LOG_UPDATE");region=assert(forecast("zone:1429"))
assert(region.counts.turn_in==1 and region.verified==140 and region.blocked[1].blockedReason=="capacity_unknown")
available=1;showJourney()
-- Some players rebuild before the native row finishes loading. The interim
-- held entry belongs to the new plan once, not once plus a pending duplicate.
button(j.start)
local rebuiltLetter=saved()
local copies=0
for _,qid in ipairs(rebuiltLetter.ids) do if qid==LETTER then copies=copies+1 end end
assert(rebuiltLetter~=savedLetter and rebuiltLetter.map==1429 and copies==1 and row(LETTER).info.status=="turn_in")
savedLetter=rebuiltLetter
-- The removal event wins even while the two individual native getters
-- are momentarily stale. Old row handlers cannot reactivate or reward it.
local staleRecord=j.nextRecord
openToMap=nil
w.scripts.OnEvent(w,"QUEST_REMOVED",LETTER)
button(j.mapNext);flush()
assert(openToMap==nil and not letterInfo() and row(LETTER).info.status~="turn_in")
assert(pin==preservedPin and native==OLD_LOCH and manual==OLD_LOCH and writes==0)
assert(not AT.ViewLevelGuideJourneyStep(staleRecord,"turn_in"),"explicit abandon must beat a stale positive held getter")
-- Native unheld+no row returns the ordinary unsaved offering path.
exactHeld,exactReady,reportedCount=false,false,0
event("QUEST_LOG_UPDATE")
assert(letterInfo() and letterInfo().status=="Pick up" and row(LETTER).info.status~="turn_in")
exactHeld,exactReady,reportedCount=true,true,1
event("QUEST_ACCEPTED",LETTER)
assert(letterInfo() and letterInfo().status=="Turn in")
-- The delayed genuine row takes over; it is not a second candidate/XP
-- entry, and is strong enough even when the dedicated readiness API lags.
held={real(LETTER,1)}
exactReady=false
event("QUEST_LOG_UPDATE")
assert(letterInfo().status=="Turn in" and j.nextQuest==LETTER and saved()==savedLetter)
button(j.bestAreas);region=assert(forecast("zone:1429"))
assert(region.verified==140 and region.counts.turn_in==1 and #region.rows==1)
showJourney()
-- Native positive completion/turn-in retires the exact ID even if a stale
-- map still advertises it and the previous readiness reader is positive.
held={};exactReady,exactDone=true,true
event("QUEST_TURNED_IN",LETTER)
assert(not letterInfo() and row(LETTER).info.status=="turned_in" and j.nextQuest~=LETTER)
assert(pin==preservedPin and native==OLD_LOCH and manual==OLD_LOCH and writes==0)
print("PASS Young Lovers #106: exact both-oracle interim ready XP, full/unknown slot controls, explicit abandonment, delayed real row and turn-in without writes")

-- Exact Forever #91772 has six object credits after accepting Tordrin's
-- quest, not an instant ready hand-in. Here the last free log slot is
-- consumed before either native aggregate or enumerable count updates.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5591",1429,6
local KOBOLDS,RED_LINEN=91772,83
local acceptedByClient,reported=false,0
local revoked=false
available=1;held,objectives={},{}
offers={[1429]={offer(KOBOLDS),
 {questID=RED_LINEN,isQuestStart=true,startMapID=1429,x=.795,y=.687,questGiverName="Sara Timberlain"}}}
rewards[KOBOLDS],rewards[RED_LINEN]=360,775
C_QuestLog.IsOnQuest=function(q)return q==KOBOLDS and acceptedByClient or false end
C_QuestLog.ReadyForTurnIn=function(q)if q==KOBOLDS then return false end end
C_QuestLog.GetNumQuestLogEntries=function()return #held,reported end
C_QuestLog.GetQuestUiMapID=function()return 1429 end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=KOBOLDS and q~=RED_LINEN end
C_QuestLog.IsQuestDisabledForSession=function(q)return q==KOBOLDS and revoked end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
pin,native,manual=preservedPin,OLD_LOCH,OLD_LOCH
open();flush();button(j.start)
local koboldPlan=saved()
assert(#koboldPlan.ids==2 and row(KOBOLDS) and row(RED_LINEN))
assert((row(KOBOLDS).info.actionable and not row(RED_LINEN).info.actionable)
 or (row(RED_LINEN).info.actionable and not row(KOBOLDS).info.actionable))
event("QUEST_ACCEPTED",KOBOLDS)
assert(row(RED_LINEN).info.status=="pick_up",
 "an acceptance event without an exact native hold cannot block a real free slot")
acceptedByClient,revoked=true,true
event("QUEST_LOG_UPDATE")
assert(row(RED_LINEN).info.status=="pick_up",
 "an explicitly rejected phase cannot reserve a slot from stale hold evidence")
revoked=false
local rerenderBefore=mapQueries
event("QUEST_ACCEPTED",KOBOLDS)
assert(row(KOBOLDS).info.status~="turn_in" and not row(KOBOLDS).info.actionable,
 "acceptance under an unreadable log is not ready or a fabricated objective row")
assert(saved()==koboldPlan and row(RED_LINEN).info.status=="waiting_for_space" and not j.nextQuest,
 "the already accepted Kobold Tracking Kit quest consumes the last slot even when native totals still say zero")
assert(mapQueries-rerenderBefore==49,"a pending slot must not cause a second map census")
button(j.bestAreas)
local blockedByAccepted=assert(forecast("zone:1429"))
assert(blockedByAccepted.verified==0 and #blockedByAccepted.rows==0
 and #blockedByAccepted.blocked==1 and blockedByAccepted.blocked[1].id==RED_LINEN
 and blockedByAccepted.blocked[1].blockedReason=="log_full",
 "Best Areas must not budget a second pickup or XP for an already consumed slot")
-- After the exact accepted ID gains real partial credit, native progress
-- can arrive while the visible log still hasn't listed the quest.
showJourney()
objectives[KOBOLDS]={{type="object",objectiveID=463417,text="Followed Kobold Tracks: 2/6",
 numFulfilled=2,numRequired=6,finished=false}}
event("QUEST_LOG_UPDATE")
assert(row(KOBOLDS).info.status=="objectives" and j.nextQuest==KOBOLDS
 and row(RED_LINEN).info.status=="waiting_for_space",
 "verified partial credits did not surface until the eventually consistent log row")
assert(row(KOBOLDS).record and row(KOBOLDS).record.exactXP==360)
assert(saved()==koboldPlan and pin==preservedPin and writes==0)
-- Losing authoritative evidence restores the conservative reserve-only mode.
C_QuestLog.GetQuestUiMapID=function()return 1436 end
event("QUEST_LOG_UPDATE")
assert(not row(KOBOLDS).info.actionable and row(RED_LINEN).info.status=="waiting_for_space")
C_QuestLog.GetQuestUiMapID=function()return 1429 end
objectives[KOBOLDS][1].numFulfilled=6
objectives[KOBOLDS][1].finished=true
event("QUEST_LOG_UPDATE")
assert(not row(KOBOLDS).info.actionable,"complete counters alone must not invent a ready hand-in")
objectives[KOBOLDS]=nil;event("QUEST_LOG_UPDATE")
assert(not row(KOBOLDS).info.actionable)
button(j.bestAreas)
reported=1
event("QUEST_LOG_UPDATE")
assert(forecast("zone:1429").blocked[1].blockedReason=="log_full")
available=2
event("QUEST_LOG_UPDATE")
assert(forecast("zone:1429").blocked[1].blockedReason=="capacity_unknown",
 "an aggregate that may already include the pending ID cannot be safely incremented or considered exact")
available=3
event("QUEST_LOG_UPDATE")
assert(forecast("zone:1429").counts.pick_up==1,
 "verified safe spare capacity remains usable despite unknown overlap")
available=2
showJourney()
held={real(KOBOLDS,false)};held[1].isHidden=true
event("QUEST_LOG_UPDATE")
assert(row(RED_LINEN).info.status=="pick_up" and not row(KOBOLDS).info.actionable,
 "an independently enumerated hidden exact ID is counted once and never exposes a ghost objective")
held[1].isHidden=nil
objectives[KOBOLDS]={
 {type="object",objectiveID=463417,text="Followed Kobold Tracks: 0/6",numFulfilled=0,numRequired=6,finished=false}}
event("QUEST_LOG_UPDATE")
assert(row(KOBOLDS).info.status=="objectives" and row(RED_LINEN).info.status=="pick_up",
 "once the exact native log row arrives, release the interim accounting without double-counting")
assert(saved()==koboldPlan and pin==preservedPin and native==OLD_LOCH and manual==OLD_LOCH and writes==0)
AT.ToggleLevelGuide();assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT);open();flush()
assert(j.resume:IsShown() and not j.nextQuest and saved()==koboldPlan)
button(j.resume)
assert(not j.resume:IsShown() and #saved().ids==2 and saved().batch==koboldPlan.batch
 and row(KOBOLDS).info.status=="objectives" and row(RED_LINEN).info.status=="pick_up",
 "after actual capacity settles, Resume retains both exact saved members and their current different phases")
-- A real removal before row settlement wins over a stale IsOnQuest read.
held={};available=1;reported=0
event("QUEST_ACCEPTED",KOBOLDS)
assert(row(RED_LINEN).info.status=="waiting_for_space")
event("QUEST_REMOVED",KOBOLDS)
assert(row(RED_LINEN).info.status=="pick_up" and not row(KOBOLDS).info.actionable,
 "the stale positive hold cannot keep reserving after an exact explicit removal")
acceptedByClient=false;event("QUEST_LOG_UPDATE")
assert(#saved().ids==2 and saved().batch==koboldPlan.batch)
assert(pin==preservedPin and native==OLD_LOCH and manual==OLD_LOCH and writes==0)
-- Native partial credits can arrive before the log row; the old row can
-- finally appear just as the player explicitly abandons the quest.
acceptedByClient=true
objectives[KOBOLDS]={{type="object",objectiveID=463417,text="Followed Kobold Tracks: 2/6",
 numFulfilled=2,numRequired=6,finished=false}}
event("QUEST_ACCEPTED",KOBOLDS)
assert(row(KOBOLDS).info.status=="objectives")
held={real(KOBOLDS,false)}
event("QUEST_REMOVED",KOBOLDS)
assert(not row(KOBOLDS).info.actionable and j.nextQuest~=KOBOLDS,
 "an explicitly abandoned interim objective was resurrected by the late log row")
event("QUEST_LOG_UPDATE")
assert(not row(KOBOLDS).info.actionable,"old live credits cannot outrank explicit removal")
-- Only a new distinct positive acceptance restores the native row.
event("QUEST_ACCEPTED",KOBOLDS)
assert(row(KOBOLDS).info.status=="objectives")
held,objectives,acceptedByClient={},{},false
event("QUEST_REMOVED",KOBOLDS);event("QUEST_LOG_UPDATE")
assert(row(RED_LINEN).info.status=="pick_up" and #saved().ids==2 and saved().batch==koboldPlan.batch)
assert(pin==preservedPin and native==OLD_LOCH and manual==OLD_LOCH and writes==0)
print("PASS explicit removal beats late interim row until reacceptance or actual native release")
print("PASS #91772 accepted race: actual slots before counters catch up, hidden exact ID, removal, and preserved ready-to-resume membership/navigation")

-- Actual starter item already in the player's bags. No NPC, quest line,
-- map offer or historic drop position can substitute for the carried item.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5601",2548,45
local HAMMER,WARMAUL,KIT=94926,266889,247970
local starts=assert(AT.NQTDB.ItemStarterWitnesses[HAMMER])
assert(starts[1]==WARMAUL and AT.LevelGuideItemStarts[HAMMER][1]==WARMAUL)
local playerSide,playerRace="Alliance",1
local isHeld,isDone,isDisabled=false,false,false
local localSlots,info={},{}
local bagScans,slotReads,metaReads=0,0,0
function UnitFactionGroup()return playerSide end
function UnitRace()return "Player race","PlayerRace",playerRace end
local nativeLog=0
held,offers,objectives={},{},{}
available=25;rewards[HAMMER]=4850
C_QuestLog.GetNumQuestLogEntries=function()return #held,nativeLog end
C_QuestLog.IsOnQuest=function(q)if q==HAMMER then return isHeld end return false end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=HAMMER or isDone end
C_QuestLog.IsQuestDisabledForSession=function(q)if q==HAMMER then return isDisabled end return false end
C_QuestLog.ReadyForTurnIn=function(q)return q==HAMMER and isHeld==true end
C_QuestLog.GetQuestUiMapID=function()return 2548 end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
local MEMENTO,NECKLACE=92070,249698
C_Item={
 GetItemNameByID=function(i)
  if i==WARMAUL then return "Komuk's Warmaul" elseif i==NECKLACE then return "Feathered Charm Necklace" end
 end,
 GetItemCount=function(item,bank,uses,reagentBank,accountBank)
  assert(bank==false and uses==false and reagentBank==false and accountBank==false,
   "item-start evidence cannot include bank stock or item charges")
  local n=0
  for _,value in pairs(localSlots) do if value==item then n=n+1 end end
  return n
 end,
}
C_Container={
 GetContainerNumSlots=function(b)
  assert(b>=0 and b<=4,"World Guide must never read bank/other inventory contexts")
  bagScans=bagScans+1
  return b==0 and 4 or 0
 end,
 GetContainerItemID=function(b,s)slotReads=slotReads+1;return b==0 and localSlots[s] or nil end,
 GetContainerItemQuestInfo=function(b,s)metaReads=metaReads+1;return b==0 and info[s] or nil end,
 UseContainerItem=function() writes=writes+1 end,
}
GossipFrame=nil;QuestFrameProgressPanel=nil;QuestFrameRewardPanel=nil;QuestFrameDetailPanel=nil
local navMarker={uiMapID=2548,position={GetXY=function()return .58,.72 end}}
pin,native,manual=navMarker,OLD_LOCH,OLD_LOCH
openToMap=nil
assert(loadfile("NQT/QuestStartAlert.lua"))("NQT",AT)
local function hammerInfo()
 for _,p in ipairs(w.result.places) do
  for _,q in ipairs(p.quests) do if q.id==HAMMER then return q,p end end
 end
end
local function noHammer()
 local q=hammerInfo()
 assert(not q or q.status~="Pick up","an ambiguous, absent, blocked or used item cannot act like a current offer")
 assert(j.nextQuest~=HAMMER)
end
local function guideAction()
 for _,font in ipairs(fonts) do
  if font.parent==j and font.point and font.point[1]=="TOPLEFT" and font.point[3]==-79 then return font:GetText() end
 end
 error("no actual Journey action content")
end
-- Cold open, no starter. Even a supplied quest-use item should not trigger
-- bag metadata reads or become a confirmed offer.
localSlots[1]=KIT
info[1]={isQuestItem=true,questID=91772,isActive=false}
open();flush();noHammer()
assert(not j.start:IsShown())
assert(bagScans==0 and metaReads==0,"when carried counts are zero, do not scan inventory")
-- Genuine native item metadata for a carried starter; no quest world APIs
-- provide an offer. The user's questing flow should not require a map pin.
localSlots[2],localSlots[3]=WARMAUL,WARMAUL
info[2]={isQuestItem=true,questID=HAMMER,isActive=false}
info[3]={isQuestItem=true,questID=HAMMER,isActive=false}
event("BAG_UPDATE_DELAYED")
local candidate,category=hammerInfo()
assert(candidate and candidate.status=="Pick up" and category.map==2548 and j.nextQuest==HAMMER,
 "carrying the exact currently available Warmaul quest leaves stock Journey with no actionable path")
assert(candidate.journeyCarriedStartItem==WARMAUL and candidate.exactXP==4850)
assert(guideAction():find("Use Komuk's Warmaul from your bags",1,true) and
 not j.mapNext:IsShown() and not j.trackNext:IsShown() and not row(HAMMER).map:IsShown() and not row(HAMMER).track:IsShown())
local readsAtMap=mapQueries
local slotsAtMap=bagScans
event("USER_WAYPOINT_UPDATED");event("SUPER_TRACKING_CHANGED")
assert(mapQueries==readsAtMap and bagScans==slotsAtMap,"navigation redraw must not scan bags or offers")
event("BAG_UPDATE_DELAYED")
assert(mapQueries==readsAtMap,"ordinary inventory churn without an offer change must not recensus the world")
button(j.bestAreas)
local areaSummary=assert(forecast("zone:2548"))
assert(areaSummary.verified==4850 and #areaSummary.rows==1 and areaSummary.rows[1].id==HAMMER)
for _,r in ipairs(j.areaPicker.rows)do if r:IsShown() and r.item==areaSummary then button(r.preview);break end end
assert(j.areaPicker.planHere:IsShown(),
 "confirmed bag starter alone did not allow explicitly building the local plan")
localSlots[2],localSlots[3]=nil,nil
button(j.areaPicker.planHere)
assert(j.areaPicker:IsShown() and not AT.char.levelGuideBatchPilotRecords,"lost bag item authorized a stale plan")
localSlots[2],localSlots[3]=WARMAUL,WARMAUL;event("BAG_UPDATE_DELAYED")
button(j.areaPicker.planHere)
assert(not j.areaPicker:IsShown() and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
 "inventory action must remain manual with no fake map route")
local committed=saved()
assert(#committed.ids==1 and committed.ids[1]==HAMMER)
-- Independent eligibility guards must still apply to the very same item.
level=37;event("PLAYER_LEVEL_UP");noHammer()
level=45;playerSide,playerRace="Horde",1;event("UNIT_FACTION","player");noHammer()
playerSide,playerRace="Alliance",2;event("UNIT_FACTION","player");noHammer()
playerRace=1;isDisabled=true;event("QUEST_LOG_UPDATE");noHammer()
isDisabled=nil;event("QUEST_LOG_UPDATE");noHammer()
isDisabled=false;isHeld=nil;event("QUEST_LOG_UPDATE");noHammer()
isHeld=false;isDone=nil;event("QUEST_LOG_UPDATE");noHammer()
isDone=false
local nativeMetadata=C_Container.GetContainerItemQuestInfo
C_Container.GetContainerItemQuestInfo=nil;event("QUEST_LOG_UPDATE");noHammer()
C_Container.GetContainerItemQuestInfo=nativeMetadata
info[2].questID=HAMMER+1;info[3].isActive=true;event("QUEST_LOG_UPDATE");noHammer()
local opaque={}
function issecretvalue(value)return value==opaque end
info[3].isActive=opaque;event("QUEST_LOG_UPDATE");noHammer()
info[3].isActive=false;event("QUEST_LOG_UPDATE")
assert(j.nextQuest==HAMMER and row(HAMMER).info.status=="pick_up")
available=nil;event("QUEST_LOG_UPDATE")
assert(row(HAMMER).info.status=="capacity_unknown" and not j.nextQuest)
available=25;event("QUEST_LOG_UPDATE");assert(j.nextQuest==HAMMER)
-- Losing one stack leaves the second. Losing or selling the last stack
-- retires its offer without dropping the member from the saved batch.
localSlots[2]=nil;event("BAG_UPDATE_DELAYED")
assert(j.nextQuest==HAMMER and saved()==committed)
localSlots[3]=nil;event("BAG_UPDATE_DELAYED");noHammer()
assert(row(HAMMER) and not row(HAMMER).info.actionable and saved()==committed)
-- First open with an existing item also works, even with the separate
-- HUD popup disabled. Reopen must perform a bounded fresh inventory read.
AT.ToggleLevelGuide()
AT.db.questStartItemAlert=false
localSlots[4]=WARMAUL;info[4]={isQuestItem=true,questID=HAMMER,isActive=false}
open();flush();assert(j.nextQuest==HAMMER and saved()==committed)
-- An event can arrive before the bag consumes the starter or sets isActive.
event("QUEST_ACCEPTED",HAMMER);noHammer()
assert(not row(HAMMER).info.actionable and saved()==committed)
isHeld=true;nativeLog,held=1,{real(HAMMER,1)}
event("QUEST_LOG_UPDATE")
assert(row(HAMMER).info.status=="turn_in" and row(HAMMER).info.actionable)
isHeld,isDone=false,true;nativeLog,held=0,{}
event("QUEST_TURNED_IN",HAMMER);noHammer()
assert(row(HAMMER).info.status=="turned_in" and saved()==committed)
assert(pin==navMarker and native==OLD_LOCH and manual==OLD_LOCH and writes==0 and not openToMap)
assert(bagScans<=45 and metaReads<100,"bounded inventory evidence only; never scan bags every frame")
print("PASS #94926 actual carried starter, strict native eligibility, duplicate and lost/accepted/finished transitions, no routes/gameplay writes")

-- Carried dungeon starter, presently in another zone. A route to the
-- historical drop would be misleading; the ranked category is still real.
AT.ToggleLevelGuide();AT.char={}
guid,level="Player-123-5602",56
maps[1447]={name="Azshara",mapType=3}
assert(AT.NQTDB.ItemStarterWitnesses[MEMENTO][1]==NECKLACE)
C_QuestLog.IsOnQuest=function()return false end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=MEMENTO end
C_QuestLog.IsQuestDisabledForSession=function()return false end
C_QuestLog.ReadyForTurnIn=function()return false end
localSlots,info={[4]=NECKLACE},{[4]={isQuestItem=true,questID=MEMENTO,isActive=false}}
rewards[MEMENTO]=3000
open();flush()
assert(not j.nextQuest and not j.start:IsShown(),"a carried dungeon quest is still opt-in")
button(j.dungeon)
assert(j.nextQuest==MEMENTO and row(MEMENTO).info.status=="pick_up"
 and guideAction():find("Use Feathered Charm Necklace from your bags",1,true)
 and not j.mapNext:IsShown() and not j.trackNext:IsShown())
button(j.bestAreas)
for _,b in ipairs(frames)do if b.parent==j.areaPicker and b.caption and b.caption:GetText()=="All areas" and b:IsShown() then button(b);break end end
local dungeon=assert(forecast("dungeon:blackmaw hold"))
assert(dungeon.counts.pick_up==1 and dungeon.verified==3000 and dungeon.rows[1].id==MEMENTO
 and not dungeon.rows[1].offerPlaceName,"keep the objective dungeon, not the player's current zone as a fake starter")
for _,r in ipairs(j.areaPicker.rows) do
 if r:IsShown() and r.item==dungeon then button(r.preview);break end
end
local itemRow
for _,r in ipairs(j.areaPicker.rows) do
 if r:IsShown() and r.item and r.item.id==MEMENTO then itemRow=r;break end
end
assert(itemRow and itemRow.detail:GetText():find("Starts from your bags",1,true) and not itemRow.map:IsShown())
showJourney();button(j.dungeon)
assert(not j.nextQuest and not j.start:IsShown() and pin==navMarker and writes==0 and not openToMap)
print("PASS #92070 actual Blackmaw Hold starter found in bags outside the dungeon, Dungeon opt-in and rank category preserved, no phantom pickup map")
;(function()
 AT.ToggleLevelGuide();AT.char={}
 local DAMP,NOTE=6564,16790
 guid,map,level="Player-123-5606",1440,25
 maps[1440]={name="Ashenvale",mapType=3}
 local oldSide,oldRace=playerSide,playerRace
 playerSide,playerRace="Horde",2
 held,offers={},{}
 local oldItemName=C_Item.GetItemNameByID
 C_Item.GetItemNameByID=function(i) if i==NOTE then return "Damp Note" end return oldItemName(i) end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=DAMP end
 localSlots,info={},{}
 local unavailable,done=false,false
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 C_QuestLog.IsQuestDisabledForSession=function(q)if q==DAMP then return unavailable end return previousDisabled(q) end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=DAMP or done end
 rewards[DAMP]=nil
 open();flush()
 assert(not j.nextQuest and not j.start:IsShown(), "dungeon option stays off until chosen")
 button(j.dungeon)
 assert(not j.nextQuest, "catalog and recorded drop alone are not an actionable pickup")
 localSlots[1]=NOTE;event("BAG_UPDATE_DELAYED")
 assert(not j.nextQuest, "unreadable native starter metadata cannot grant pickup")
 info[1]={isQuestItem=true,questID=6565,isActive=false};event("BAG_UPDATE_DELAYED")
 assert(not j.nextQuest, "same item with different quest identity cannot grant pickup")
 info[1]={isQuestItem=true,questID=DAMP,isActive=false};event("BAG_UPDATE_DELAYED")
 assert(j.nextQuest==DAMP and guideAction():find("Use Damp Note from your bags",1,true)
  and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
  "carried exact Damp Note in Blackfathom Deeps plan was missing an actionable bag pickup")
 assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 unavailable=true;event("UNIT_FACTION")
 assert(not j.nextQuest, "native session restriction must win over bag identity")
 unavailable=false;playerSide=nil;event("UNIT_FACTION")
 assert(not j.nextQuest, "unknown faction must stay unconfirmed")
 playerSide="Horde";done=true;event("QUEST_LOG_UPDATE")
 assert(not j.nextQuest, "completed quest must not resurface from a leftover item")
 C_Item.GetItemNameByID=oldItemName
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 playerSide,playerRace=oldSide,oldRace
 print("PASS exact Damp Note starter in BFD Journey, reject absent/unknown/contradictory/restricted/completed evidence, no XP or navigation invented")
end)()


;(function()
 local previousItem=C_Item.GetItemNameByID
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 local previousSide,previousRace=playerSide,playerRace
 maps[1426]={name="Dun Morogh",mapType=3}
 for _,v in ipairs({
  {373,2874,"Letter to the City Architect",1436,21,"Player-123-7731"},
  {2945,9326,"Grime-Encrusted Ring",1426,33,"Player-123-7732"},
 }) do
  AT.ToggleLevelGuide();AT.char={}
  local q,item,name=v[1],v[2],v[3]
  guid,map,level=v[6],v[4],v[5]
  playerSide,playerRace="Alliance",1
  held,offers,localSlots,info={},{},{},{}
  rewards[q]=nil
  C_Item.GetItemNameByID=function(id)if id==item then return name end return previousItem(id) end
  local disabled,done=false,false
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or done end
  C_QuestLog.IsQuestDisabledForSession=function(id)if id==q then return disabled end return previousDisabled(id) end
  open();flush()
  button(j.dungeon)
  assert(not j.nextQuest,"recorded dungeon item is not an actual player offer")
  localSlots[1]=item;event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"missing exact item metadata")
  info[1]={isQuestItem=true,questID=q+1,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"contradictory exact item metadata")
  info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(j.nextQuest==q and guideAction():find("Use "..name.." from your bags",1,true)
   and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
   "missing current verified dungeon starter #"..q)
  disabled=true;event("UNIT_FACTION")
  assert(not j.nextQuest,"disabled native quest")
  disabled,done=false,true;event("QUEST_LOG_UPDATE")
  assert(not j.nextQuest,"completed native quest")
  assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 local witnesses=AT.NQTDB.ItemStarterWitnesses
 for q,proof in pairs(witnesses) do assert(proof[1]~=16782,"ambiguous Strange Water Globe cannot be an exact witness: "..q) end
 for _,q in ipairs({909,6922}) do
  AT.ToggleLevelGuide();AT.char={}
  guid,map,level="Player-123-773"..q,1440,30
  playerSide,playerRace="Horde",2
  held,offers,localSlots,info={},{},{[1]=16782},{[1]={isQuestItem=true,questID=q,isActive=false}}
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q end
  C_QuestLog.IsQuestDisabledForSession=previousDisabled
  open();flush();button(j.dungeon)
  assert(not w.result.carriedStarts[q] and j.nextQuest~=q and pin==navMarker and writes==0,
   "database alias must not become actionable from the shared globe")
 end
 print("PASS exact carried #373/#2945, including cold/wrong/restricted/completed metadata and shared Globe stays unconfirmed")
 playerSide,playerRace=previousSide,previousRace
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 C_QuestLog.IsQuestFlaggedCompleted=previousCompleted
 C_Item.GetItemNameByID=previousItem
end)()

;(function()
 local previousItem=C_Item.GetItemNameByID
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 local previousSide,previousRace=playerSide,playerRace
 maps[1420]={name="Tirisfal Glades",mapType=3}
 maps[1418]={name="Badlands",mapType=3}
 for _,v in ipairs({
  {97288,280438,"Abominable Head",1420,18,"Player-123-7741","Horde",2},
  {2198,7666,"Shattered Necklace",1418,42,"Player-123-7742","Alliance",1},
 }) do
  AT.ToggleLevelGuide();AT.char={}
  local q,item,name=v[1],v[2],v[3]
  guid,map,level=v[6],v[4],v[5]
  playerSide,playerRace=v[7],v[8]
  held,offers,localSlots,info={},{},{},{}
  rewards[q]=nil
  C_Item.GetItemNameByID=function(id)if id==item then return name end return previousItem(id) end
  local disabled,done=false,false
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or done end
  C_QuestLog.IsQuestDisabledForSession=function(id)if id==q then return disabled end return previousDisabled(id) end
  open();flush()
  button(j.dungeon)
  assert(not j.nextQuest,"recorded dungeon item is not an actual player offer")
  localSlots[1]=item;event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"missing exact item metadata")
  info[1]={isQuestItem=true,questID=q+1,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"contradictory exact item metadata")
  info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(j.nextQuest==q and guideAction():find("Use "..name.." from your bags",1,true)
   and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
   "missing current verified dungeon starter #"..q)
  disabled=true;event("UNIT_FACTION")
  assert(not j.nextQuest,"disabled native quest")
  disabled=false
  playerSide,playerRace=v[7]=="Horde" and "Alliance" or "Horde",v[8]==1 and 2 or 1
  event("UNIT_FACTION");assert(not j.nextQuest,"opposite faction quest is not available")
  playerSide,playerRace=v[7],v[8]
  done=true;event("QUEST_LOG_UPDATE")
  assert(not j.nextQuest,"completed native quest")
  assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 print("PASS exact carried #97288/#2198 in Ruins of Lordaeron/Uldaman; no phantom map, tracking, or XP")
 playerSide,playerRace=previousSide,previousRace
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 C_QuestLog.IsQuestFlaggedCompleted=previousCompleted
 C_Item.GetItemNameByID=previousItem
end)()
;(function()
 local previousItem=C_Item.GetItemNameByID
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 local previousSide,previousRace=playerSide,playerRace
 maps[1435]={name="Swamp of Sorrows",mapType=3}
 maps[1423]={name="Eastern Plaguelands",mapType=3}
 for _,v in ipairs({
  {3373,10454,"Essence of Eranikus",1435,54,"Player-123-7751","Horde",2},
  {5262,13250,"Head of Balnazzar",1423,58,"Player-123-7752","Alliance",1},
 }) do
  AT.ToggleLevelGuide();AT.char={}
  local q,item,name=v[1],v[2],v[3]
  guid,map,level=v[6],v[4],v[5]
  playerSide,playerRace=v[7],v[8]
  held,offers,localSlots,info={},{},{},{}
  rewards[q]=nil
  C_Item.GetItemNameByID=function(id)if id==item then return name end return previousItem(id) end
  local disabled,done=false,false
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or done end
  C_QuestLog.IsQuestDisabledForSession=function(id)if id==q then return disabled end return previousDisabled(id) end
  open();flush()
  button(j.dungeon)
  assert(not j.nextQuest,"recorded dungeon item is not an actual player offer")
  localSlots[1]=item;event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"missing exact item metadata")
  info[1]={isQuestItem=true,questID=q+1,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"contradictory exact item metadata")
  info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(j.nextQuest==q and guideAction():find("Use "..name.." from your bags",1,true)
   and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
   "missing current verified dungeon starter #"..q)
  disabled=true;event("UNIT_FACTION")
  assert(not j.nextQuest,"disabled native quest")
  disabled,done=false,true;event("QUEST_LOG_UPDATE")
  assert(not j.nextQuest,"completed native quest")
  assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 playerSide,playerRace=previousSide,previousRace
 print("PASS exact carried #3373/#5262 in Sunken Temple/Stratholme with cold/contradictory/restricted/completed controls and no map, XP or navigation writes")
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 C_QuestLog.IsQuestFlaggedCompleted=previousCompleted
 C_Item.GetItemNameByID=previousItem
end)()

;(function()
 local previousItem=C_Item.GetItemNameByID
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 local previousSide,previousRace=playerSide,playerRace
 maps[1413]={name="The Barrens",mapType=3}
 maps[1428]={name="Burning Steppes",mapType=3}
 for _,v in ipairs({
  {6522,17008,"Small Scroll",1413,35,"Player-123-7761","Horde",2},
  {5089,12780,"General Drakkisath's Command",1428,57,"Player-123-7762","Alliance",1},
 }) do
  AT.ToggleLevelGuide();AT.char={}
  local q,item,name=v[1],v[2],v[3]
  guid,map,level=v[6],v[4],v[5]
  playerSide,playerRace=v[7],v[8]
  held,offers,localSlots,info={},{},{},{}
  rewards[q]=nil
  C_Item.GetItemNameByID=function(id)if id==item then return name end return previousItem(id) end
  local disabled,done=false,false
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or done end
  C_QuestLog.IsQuestDisabledForSession=function(id)if id==q then return disabled end return previousDisabled(id) end
  open();flush()
  button(j.dungeon)
  assert(not j.nextQuest,"recorded dungeon item is not an actual player offer")
  localSlots[1]=item;event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"missing exact item metadata")
  info[1]={isQuestItem=true,questID=q+1,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"contradictory exact item metadata")
  info[1]={isQuestItem=true,questID=q,isActive=true};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"active quest item is not a new starter")
  info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(j.nextQuest==q and guideAction():find("Use "..name.." from your bags",1,true)
   and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
   "missing current verified dungeon starter #"..q)
  disabled=true;event("UNIT_FACTION")
  assert(not j.nextQuest,"disabled native quest")
  disabled=false
  playerSide,playerRace=nil,0;event("UNIT_FACTION")
  assert(not j.nextQuest,"unreadable faction/race must not confirm an offer")
  if q==5089 then
   playerSide,playerRace="Horde",2;event("UNIT_FACTION")
   assert(not j.nextQuest,"verified Alliance-only Command must not rank for Horde")
  end
  playerSide,playerRace=v[7],v[8]
  done=true;event("QUEST_LOG_UPDATE")
  assert(not j.nextQuest,"completed native quest")
  assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 playerSide,playerRace=previousSide,previousRace
 print("PASS exact carried #6522/#5089 with active/race/faction/restriction/completion guards; no map, XP or navigation writes")
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 C_QuestLog.IsQuestFlaggedCompleted=previousCompleted
 C_Item.GetItemNameByID=previousItem
end)()

;(function()
 local previousItem=C_Item.GetItemNameByID
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 local previousSide,previousRace=playerSide,playerRace
 maps[1420]={name="Tirisfal Glades",mapType=3}
 maps[1444]={name="Feralas",mapType=3}
 for _,v in ipairs({
  {95189,268579,"Crest of Lordaeron",1420,18,"Player-123-7771","Alliance",1},
  {98830,284660,"Tortheldrin's Broken Glaive",1444,58,"Player-123-7772","Horde",2},
 }) do
  AT.ToggleLevelGuide();AT.char={}
  local q,item,name=v[1],v[2],v[3]
  guid,map,level=v[6],v[4],v[5]
  playerSide,playerRace=v[7],v[8]
  held,offers,localSlots,info={},{},{},{}
  rewards[q]=nil
  C_Item.GetItemNameByID=function(id)if id==item then return name end return previousItem(id) end
  local disabled,done=false,false
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or done end
  C_QuestLog.IsQuestDisabledForSession=function(id)if id==q then return disabled end return previousDisabled(id) end
  open();flush()
  button(j.dungeon)
  assert(not j.nextQuest,"recorded dungeon item is not an actual player offer")
  localSlots[1]=item;event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"missing exact item metadata")
  info[1]={isQuestItem=true,questID=q+1,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"contradictory exact item metadata")
  if q==95189 then
   assert(AT.LevelGuideItemStarts[95204][1]==275521)
   localSlots[1]=275521;info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
   assert(not j.nextQuest,"the other faction's same-named item cannot start the Alliance quest")
   localSlots[1]=item
  end
  info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(j.nextQuest==q and guideAction():find("Use "..name.." from your bags",1,true)
   and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
   "missing current verified dungeon starter #"..q)
  disabled=true;event("UNIT_FACTION")
  assert(not j.nextQuest,"disabled native quest")
  disabled,done=false,true;event("QUEST_LOG_UPDATE")
  assert(not j.nextQuest,"completed native quest")
  assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 playerSide,playerRace=previousSide,previousRace
 print("PASS exact carried #95189/#98830 with faction-item separation and no map, XP or navigation writes")
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 C_QuestLog.IsQuestFlaggedCompleted=previousCompleted
 C_Item.GetItemNameByID=previousItem
end)()

;(function()
 local previousItem=C_Item.GetItemNameByID
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 local previousSide,previousRace=playerSide,playerRace
 maps[1420]={name="Tirisfal Glades",mapType=3}
 maps[1428]={name="Burning Steppes",mapType=3}
 for _,v in ipairs({
  {95204,275521,"Crest of Lordaeron",1420,18,"Player-123-7781","Horde",2},
  {4264,11446,"A Crumpled Up Note",1428,56,"Player-123-7782","Alliance",1},
 }) do
  AT.ToggleLevelGuide();AT.char={}
  local q,item,name=v[1],v[2],v[3]
  guid,map,level=v[6],v[4],v[5]
  playerSide,playerRace=v[7],v[8]
  held,offers,localSlots,info={},{},{},{}
  rewards[q]=nil
  C_Item.GetItemNameByID=function(id)if id==item then return name end return previousItem(id) end
  local disabled,done=false,false
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or done end
  C_QuestLog.IsQuestDisabledForSession=function(id)if id==q then return disabled end return previousDisabled(id) end
  open();flush()
  button(j.dungeon)
  assert(not j.nextQuest,"recorded dungeon item is not an actual player offer")
  localSlots[1]=item;event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"missing exact item metadata")
  info[1]={isQuestItem=true,questID=q+1,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"contradictory exact item metadata")
  if q==95204 then
   assert(AT.LevelGuideItemStarts[95189][1]==268579 and AT.NQTDB.ItemStarterWitnesses[95189][1]==268579)
   localSlots[1]=268579;info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
   assert(not j.nextQuest,"same-named Alliance crest cannot start the Horde quest")
   localSlots[1]=item
  end
  info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(j.nextQuest==q and guideAction():find("Use "..name.." from your bags",1,true)
   and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
   "missing current verified dungeon starter #"..q)
  disabled=true;event("UNIT_FACTION")
  assert(not j.nextQuest,"disabled native quest")
  disabled,done=false,true;event("QUEST_LOG_UPDATE")
  assert(not j.nextQuest,"completed native quest")
  assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 playerSide,playerRace=previousSide,previousRace
 print("PASS exact carried #95204/#4264, reciprocal faction crest separation and no map, XP or navigation writes")
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 C_QuestLog.IsQuestFlaggedCompleted=previousCompleted
 C_Item.GetItemNameByID=previousItem
end)()

;(function()
 local previousItem=C_Item.GetItemNameByID
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 local previousSide,previousRace=playerSide,playerRace
 maps[1420]={name="Tirisfal Glades",mapType=3}
 maps[1454]={name="Orgrimmar",mapType=3}
 for _,v in ipairs({
  {95195,268540,"Bloodied Insignia",1420,18,"Player-123-7791","Alliance",1},
  {5724,14381,"Grimtotem Satchel",1454,15,"Player-123-7792","Horde",2},
 }) do
  AT.ToggleLevelGuide();AT.char={}
  local q,item,name=v[1],v[2],v[3]
  guid,map,level=v[6],v[4],v[5]
  playerSide,playerRace=v[7],v[8]
  held,offers,localSlots,info={},{},{},{}
  rewards[q]=nil
  local objective=assert(AT.ForeverLevelGuideQuests[q][10][1])
  assert(objective[2]==item and objective[3]==(q==95195 and 10 or 1),
   "the starter must not replace the quest's actual objective quantity")
  C_Item.GetItemNameByID=function(id)if id==item then return name end return previousItem(id) end
  local disabled,done=false,false
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or done end
  C_QuestLog.IsQuestDisabledForSession=function(id)if id==q then return disabled end return previousDisabled(id) end
  open();flush()
  button(j.dungeon)
  assert(not j.nextQuest,"recorded dungeon item is not an actual player offer")
  localSlots[1]=item;event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"missing exact item metadata")
  info[1]={isQuestItem=true,questID=q+1,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"contradictory exact item metadata")
  info[1]={isQuestItem=true,questID=q,isActive=true};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"active quest item is not a new starter")
  info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(j.nextQuest==q and guideAction():find("Use "..name.." from your bags",1,true)
   and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
   "missing current verified dungeon starter #"..q)
  disabled=true;event("UNIT_FACTION")
  assert(not j.nextQuest,"disabled native quest")
  disabled,done=false,true;event("QUEST_LOG_UPDATE")
  assert(not j.nextQuest,"completed native quest")
  assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 playerSide,playerRace=previousSide,previousRace
 print("PASS exact carried #95195/#5724 preserves ten Insignia objective and native guards; no map, XP or writes")
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 C_QuestLog.IsQuestFlaggedCompleted=previousCompleted
 C_Item.GetItemNameByID=previousItem
end)()

;(function()
 local previousItem=C_Item.GetItemNameByID
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousDisabled=C_QuestLog.IsQuestDisabledForSession
 local previousSide,previousRace=playerSide,playerRace
 local previousClass=UnitClass
 maps[1444]={name="Feralas",mapType=3}
 for _,v in ipairs({
  {84549,228693,"The Arcanist's Cookbook",1444,58,"Player-123-7801","Alliance",1,7500,18358,"Mage","MAGE",8},
  {84550,228692,"Codex of Defense",1444,58,"Player-123-7802","Horde",2,7499,18357,"Warrior","WARRIOR",1},
  {7498,18356,"Garona: A Study on Stealth and Treachery",1444,58,"Player-123-7811","Alliance",1,7499,18357,"Rogue","ROGUE",4},
  {7501,18359,"The Light and How To Swing It",1444,58,"Player-123-7821","Alliance",1,84551,228690,"Paladin","PALADIN",2},
  {7500,18358,"The Arcanist's Cookbook",1444,58,"Player-123-7822","Alliance",1,84549,228693,"Mage","MAGE",8},
 }) do
  AT.ToggleLevelGuide();AT.char={}
  local q,item,name=v[1],v[2],v[3]
  guid,map,level=v[6],v[4],v[5]
  playerSide,playerRace=v[7],v[8]
  UnitClass=function()return v[11],v[12],v[13] end
  held,offers,localSlots,info={},{},{},{}
  rewards[q]=nil
  C_Item.GetItemNameByID=function(id)if id==item then return name end return previousItem(id) end
  local disabled,done=false,false
  C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or done end
  C_QuestLog.IsQuestDisabledForSession=function(id)if id==q then return disabled end return previousDisabled(id) end
  open();flush()
  button(j.dungeon)
  assert(not j.nextQuest,"recorded dungeon item is not an actual player offer")
  localSlots[1]=item;event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"missing exact item metadata")
  info[1]={isQuestItem=true,questID=q+1,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"contradictory exact item metadata")
  assert(item~=v[10])
  localSlots[1]=v[10];info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"different tome cannot start the current exact quest")
  localSlots[1]=item
  info[1]={isQuestItem=true,questID=q,isActive=true};event("BAG_UPDATE_DELAYED")
  assert(not j.nextQuest,"active quest tome is not a new starter")
  info[1]={isQuestItem=true,questID=q,isActive=false};event("BAG_UPDATE_DELAYED")
  assert(j.nextQuest==q and guideAction():find("Use "..name.." from your bags",1,true)
   and not j.mapNext:IsShown() and not j.trackNext:IsShown(),
   "missing current verified dungeon starter #"..q)
  disabled=true;event("UNIT_FACTION")
  assert(not j.nextQuest,"disabled native quest")
  disabled=false
  UnitClass=function()return nil end;event("UNIT_FACTION")
  assert(not j.nextQuest,"unreadable character class cannot confirm a tome")
  UnitClass=function()return v[11],v[12],v[13] end
  done=true;event("QUEST_LOG_UPDATE")
  assert(not j.nextQuest,"completed native quest")
  assert(pin==navMarker and writes==0 and not openToMap and not AT.char.levelGuideBatchPilotRecords)
 end
 playerSide,playerRace=previousSide,previousRace
 print("PASS exact carried Dire Maul #84549/#84550/#7498 and separate older tomes #7501/#7500, never import legacy alias or issue navigation/action writes")
 C_QuestLog.IsQuestDisabledForSession=previousDisabled
 C_QuestLog.IsQuestFlaggedCompleted=previousCompleted
 UnitClass=previousClass
 C_Item.GetItemNameByID=previousItem
end)()

-- The item can arrive during a same-zone Journey. Do not override the
-- still-current local hand-in; after it ends, surface the verified bag
-- action without turning it into a saved step or treating it as a route.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5623",2548,45
local BELFRY=95603
local belfryDone=false
C_QuestLog.IsOnQuest=function(q)return q==BELFRY and not belfryDone end
C_QuestLog.IsQuestFlaggedCompleted=function(q)
 if q==BELFRY then return belfryDone end
 return q~=HAMMER
end
C_QuestLog.ReadyForTurnIn=function(q)return q==BELFRY and not belfryDone end
localSlots,info={},{}
held,nativeLog={real(BELFRY,1)},1
available=25
openToMap=nil
open();flush()
assert(j.nextQuest==BELFRY and j.nextStatus=="turn_in")
button(j.start)
local riverJourney=saved()
assert(riverJourney.map==2548 and row(BELFRY).info.actionable and not row(HAMMER))
localSlots[1]=WARMAUL;info[1]={isQuestItem=true,questID=HAMMER,isActive=false}
event("BAG_UPDATE_DELAYED")
assert(j.nextQuest==BELFRY and j.nextStatus=="turn_in" and not j.localOfferPreview,
 "a valid locally actionable saved step must outrank a new off-plan bag starter")
held,nativeLog,belfryDone={},0,true
event("QUEST_TURNED_IN",BELFRY)
assert(j.nextQuest==HAMMER and j.nextStatus=="pick_up"
 and getLine():find("Here now:",1,true) and guideAction():find("Use Komuk's Warmaul from your bags",1,true),
 "a genuine current carried quest should be visible in the existing same-zone Journey after the local hand-in")
assert(saved()==riverJourney and row(BELFRY).info.status=="turned_in" and not row(HAMMER)
 and not j.trackNext:IsShown() and not j.mapNext:IsShown())
j.trackNext.scripts.OnClick(j.trackNext,"LeftButton")
j.mapNext.scripts.OnClick(j.mapNext,"LeftButton")
assert(pin==navMarker and writes==0 and not openToMap and AT.GetLevelGuideRoutePoint()==nil)
localSlots[1]=nil
event("BAG_UPDATE_DELAYED")
assert(not j.nextQuest and not j.localOfferPreview and row(BELFRY).info.status=="turned_in" and saved()==riverJourney)
do
local bagQuestHeld=false
C_QuestLog.IsOnQuest=function(q)return q==HAMMER and bagQuestHeld end
C_QuestLog.GetQuestUiMapID=function(q)if q==HAMMER then return 2548 end end
localSlots[1]=WARMAUL;info[1]={isQuestItem=true,questID=HAMMER,isActive=false}
event("BAG_UPDATE_DELAYED")
assert(j.nextQuest==HAMMER and j.localOfferKind=="bag" and not j.mapNext:IsShown())
AT.ToggleLevelGuide()
assert(not w:IsShown())
localSlots[1],info[1]=nil,nil
bagQuestHeld=true;held,nativeLog={real(HAMMER,false)},1
local beforeClick=mapQueries
event("QUEST_ACCEPTED",HAMMER)
assert(mapQueries==beforeClick,"closing and real acceptance must not rescan maps while Guide is hidden")
open();flush()
assert(j.nextQuest==HAMMER and j.nextStatus=="objectives" and j.localHeldPreview
 and not row(HAMMER) and saved()==riverJourney and pin==navMarker and writes==0 and not openToMap,
 "closing Guide to use the verified carried item lost the exact new off-plan quest, or altered the saved plan")
bagQuestHeld=false;held,nativeLog={},0
event("QUEST_REMOVED",HAMMER)
assert(not j.nextQuest and not row(HAMMER) and saved()==riverJourney)
print("PASS Riverglades same-zone carried pickup continuation, including genuine acceptance with Guide closed")
end

-- Journey remains saved after its last local turn-in. From another zone,
-- open a strictly verified next-area preview without taking over the pin.
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=NEXT end
held,nativeLog={real(NEXT,false)},1
C_QuestLog.IsOnQuest=function(q)return q==NEXT and #held>0 end
C_QuestLog.GetQuestUiMapID=function()return FAR end
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==NEXT and m==FAR then return .62,.84 end end
map,level=1432,40;event("ZONE_CHANGED_NEW_AREA")
-- One held local quest is outside the finished plan; explicitly disabled
-- work must not suppress the independently verified next area.
local blockedLocal=true
C_QuestLog.IsQuestDisabledForSession=function(q)return q==OLD_LOCH and blockedLocal end
C_QuestLog.GetQuestUiMapID=function(q)return q==OLD_LOCH and 1432 or FAR end
C_QuestLog.IsOnQuest=function(q)for _,entry in ipairs(held)do if entry.questID==q then return true end end;return false end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=NEXT and q~=OLD_LOCH end
held[2]=real(OLD_LOCH,false);nativeLog=2;event("QUEST_LOG_UPDATE")
assert(j.previewNextArea:IsShown(),"disabled off-plan local quest blocked the verified next-area preview")
assert(not row(OLD_LOCH) and saved()==riverJourney and pin==navMarker and writes==0)
blockedLocal=false;event("QUEST_LOG_UPDATE")
assert(not j.previewNextArea:IsShown() and getLine():find("New local quests found",1,true),
 "an enabled local quest again takes precedence over the remote preview")
held[2]=nil;nativeLog=1;event("QUEST_LOG_UPDATE")
button(j.bestAreas)
for _,b in ipairs(frames)do if b.parent==j.areaPicker and b.caption and b.caption:GetText()=="All areas" and b:IsShown() then button(b);break end end
local remote=assert(forecast("zone:2548"),"native remote candidate should be in Best Areas")
assert(remote.counts.objective==1 and remote.rows[1].id==NEXT)
showJourney()
assert(j.previewNextArea and j.previewNextArea:IsShown(),"completed Journey did not surface the verified next area")
button(j.previewNextArea)
assert(j.areaPicker:IsShown() and j.areaPicker.areaProgress:IsShown())
assert(saved()==riverJourney and pin==navMarker and writes==0 and not openToMap)
showJourney();assert(j.previewNextArea:IsShown())
-- A different already-held native objective needs no slot. A real local
-- offer cannot outrank it when the one remaining log slot is occupied.
local LOCAL_PICKUP=8366
local tanarisGiver=assert(AT.LevelGuideQuestGivers[LOCAL_PICKUP][1])
assert(tanarisGiver[1]==1446)
local oldComplete=C_QuestLog.IsQuestFlaggedCompleted
C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==LOCAL_PICKUP then return false end;return oldComplete(q) end
offers[1446]={{questID=LOCAL_PICKUP,isQuestStart=true,startMapID=1446,
 x=tanarisGiver[2],y=tanarisGiver[3],questGiverName=tanarisGiver[6]}}
available,map=1,1446;event("ZONE_CHANGED_NEW_AREA")
local waiting
for _,p in ipairs(w.result.places)do
 if p.id=="zone:1446" then for _,q in ipairs(p.quests)do if q.id==LOCAL_PICKUP then waiting=q end end end
end
assert(waiting and waiting.status=="Pick up" and waiting.waitingForSpace=="full")
assert(j.previewNextArea:IsShown() and getLine():find("Next area: Riverglades",1,true),
 "a genuinely full-log local offer hid independently actionable held work in Riverglades")
available=nil;event("QUEST_LOG_UPDATE")
assert(j.previewNextArea:IsShown() and getLine():find("Check your quest-log space",1,true))
button(j.previewNextArea)
assert(j.areaPicker:IsShown() and saved()==riverJourney and pin==navMarker and writes==0 and not openToMap)
showJourney()
available=2;button(j.previewNextArea)
assert(not j.areaPicker:IsShown(),"stale remote preview cannot override newly possible local work")
assert(not j.previewNextArea:IsShown() and getLine():find("New local quests found",1,true),
 "the genuine local pickup should take precedence again once there is room")
available,map=25,1432;offers[1446]=nil;C_QuestLog.IsQuestFlaggedCompleted=oldComplete
event("ZONE_CHANGED_NEW_AREA");assert(j.previewNextArea:IsShown())
-- The visible Preview refers to Riverglades. If the exact remaining
-- objective changes to another valid chart before the click, do not
-- open a different recommendation under that old button.
local previousChart=C_QuestLog.GetQuestUiMapID
local previousPoint=C_QuestLog.GetNextWaypointForMap
C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==LOCAL_PICKUP then return false end;return oldComplete(q) end
C_QuestLog.GetQuestUiMapID=function(q)if q==LOCAL_PICKUP then return 1446 end;return previousChart(q) end
C_QuestLog.GetNextWaypointForMap=function(q,m)
 if q==LOCAL_PICKUP and m==1446 then return .53,.28 end
 return previousPoint(q,m)
end
held={real(LOCAL_PICKUP,false)}
assert(j.nextAreaCandidate and j.nextAreaCandidate.map==FAR)
button(j.previewNextArea)
assert(not j.areaPicker:IsShown() and j.nextAreaCandidate and j.nextAreaCandidate.map==1446,
 "stale Riverglades Preview silently opened a different newly recommended area")
assert(getLine():find("Next area: Tanaris",1,true))
button(j.previewNextArea)
assert(j.areaPicker:IsShown() and saved()==riverJourney and pin==navMarker and writes==0 and not openToMap)
local alternate
for _,r in ipairs(j.areaPicker.rows)do if r:IsShown() and r.item and r.item.id==LOCAL_PICKUP then alternate=r.item end end
assert(alternate and alternate.action=="objective")
showJourney()
map=1436;button(j.previewNextArea)
assert(not j.areaPicker:IsShown() and j.nextAreaCandidate and j.nextAreaCandidate.map==1446,
 "travel must refresh the button even when the area recommendation is unchanged")
map=1432
held={real(NEXT,false)}
C_QuestLog.IsQuestFlaggedCompleted=oldComplete
C_QuestLog.GetQuestUiMapID=previousChart;C_QuestLog.GetNextWaypointForMap=previousPoint
event("QUEST_LOG_UPDATE");assert(j.previewNextArea:IsShown())
held,nativeLog={},0;button(j.previewNextArea)
assert(not j.areaPicker:IsShown(),"stale preview clicked before redraw must not open")
assert(not j.previewNextArea:IsShown(),"withdrawn remote objective should remove the handoff")
print("PASS exhausted Journey offers a verified remote batch preview, never starts it or replaces tracking")

-- A skipped local step remains unfinished, but must not dead-end a batch
-- that contains a real turn-in. A skipped-only batch is not completion but can preview known held remote work.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5624",FAR,40
AT.GuidedSequence=nil -- exercise the generic batch without a preseeded chapter
offers={}
local paid=false
C_QuestLog.IsQuestFlaggedCompleted=function(q)
 if q==INITIAL then return paid end
 return q~=AFTER and q~=NEXT
end
C_QuestLog.IsOnQuest=function(q)for _,v in ipairs(held)do if v.questID==q then return true end end;return false end
C_QuestLog.ReadyForTurnIn=function(q)return q==INITIAL and not paid end
held,nativeLog={real(INITIAL,1),real(AFTER,false)},2
open();flush();button(j.start)
assert(row(INITIAL) and row(AFTER))
button(row(INITIAL).skip);button(row(AFTER).skip)
held[3]=real(NEXT,false);nativeLog=3
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==NEXT and m==FAR then return .62,.84 end end
map=1432;event("ZONE_CHANGED_NEW_AREA")
assert(j.previewNextArea:IsShown() and j.nextAreaCandidate.map==FAR,
 "all-skipped saved Journey hides verified held remote work")
assert(getLine():find("No unskipped local work",1,true) and not getLine():find("Journey complete",1,true))
local allSkippedPlan=saved()
assert(allSkippedPlan.skipped[INITIAL] and allSkippedPlan.skipped[AFTER] and allSkippedPlan.map==FAR)
held,nativeLog={real(INITIAL,1),real(AFTER,false)},2
button(j.previewNextArea)
assert(not j.areaPicker:IsShown() and not j.previewNextArea:IsShown(),"withdrawn objective used stale preview")
held[3]=real(NEXT,false);nativeLog=3
event("QUEST_LOG_UPDATE")
assert(j.previewNextArea:IsShown())
button(j.previewNextArea)
assert(j.areaPicker:IsShown() and not j.areaPicker.planHere:IsShown() and saved()==allSkippedPlan)
assert(pin==navMarker and writes==0 and saved().skipped[INITIAL] and saved().skipped[AFTER])
showJourney()
button(row(AFTER).skip)
assert(not j.previewNextArea:IsShown(),"unfinished non-skipped work must not qualify")
button(row(INITIAL).skip)
held,nativeLog,paid={real(AFTER,false),real(NEXT,false)},2,true
event("QUEST_TURNED_IN",INITIAL)
assert(not j.previewNextArea:IsShown(),"real turn-in plus unskipped work must not qualify")
button(row(AFTER).skip)
local finishedWithSkip=saved()
assert(row(AFTER).info.status=="skipped" and row(INITIAL).info.status=="turned_in")
assert(j.previewNextArea:IsShown(),"verified turn-in plus intentionally skipped remainder should offer next area")
button(j.previewNextArea)
assert(j.areaPicker:IsShown() and saved()==finishedWithSkip and saved().skipped[AFTER])
local independent,skipped
for _,r in ipairs(j.areaPicker.rows) do
 if r:IsShown() and r.item then
  if r.item.id==NEXT then independent=r elseif r.item.id==AFTER then skipped=r end
 end
end
assert(independent and not skipped,"next-area checklist reintroduced the expressly skipped objective")
assert(pin==navMarker and writes==0 and not openToMap)
print("PASS verified next area after a partly skipped batch, never after only skips or while saved work remains")
showJourney();button(j.bestAreas)
local ordinaryArea
for _,r in ipairs(j.areaPicker.rows) do
 if r:IsShown() and r.item and r.item.map==FAR and r.item.kind=="zone" then ordinaryArea=r;break end
end
assert(ordinaryArea,"Best Areas comparison must show the independent remote chart")
button(ordinaryArea.preview)
local manualSkipped
for _,r in ipairs(j.areaPicker.rows) do
 if r:IsShown() and r.item and r.item.id==AFTER then manualSkipped=r end
end
assert(manualSkipped,"ordinary Best Areas must still show the held quest independently of Journey skips")
assert(not j.areaPicker.planHere:IsShown(),"ordinary Best Areas must not overwrite an existing journey")
showJourney()
held,nativeLog={real(AFTER,false)},1
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==AFTER and m==FAR then return .62,.84 end end
button(j.previewNextArea)
assert(not j.areaPicker:IsShown() and not j.previewNextArea:IsShown(),
 "a stale independent objective cannot fall back to the only remaining, skipped objective")
assert(saved()==finishedWithSkip and saved().skipped[AFTER] and pin==navMarker and writes==0)

-- Explicit arrival handoff should rebuild only after arriving, not in transit.
held,nativeLog={real(NEXT,false)},1
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==NEXT and m==FAR then return .62,.84 end end
event("QUEST_LOG_UPDATE");button(j.previewNextArea)
local arrival=assert(j.areaPicker.planHere,"next-area checklist lacks a direct, explicit arrival handoff")
assert(not arrival:IsShown(),"must not start the remote plan while en route")
map=FAR;event("ZONE_CHANGED_NEW_AREA")
assert(arrival:IsShown() and saved()==finishedWithSkip,"arrival must present the choice without rebuilding")
map=1432;button(arrival)
assert(saved()==finishedWithSkip and j.areaPicker:IsShown(),"stale arrival button cannot build in a different zone")
map=FAR;event("ZONE_CHANGED_NEW_AREA")
-- Freshwater Fiends is real same-zone work, but was not in the
-- preview that authorized this button. Replacing an active plan need
-- not silently switch to it when the displayed original drops out.
do
 local OTHER=94614
 local previousCompleted=C_QuestLog.IsQuestFlaggedCompleted
 local previousWaypoint=C_QuestLog.GetNextWaypointForMap
 C_QuestLog.IsQuestFlaggedCompleted=function(q)
  if q==OTHER then return false end
  return previousCompleted(q)
 end
 C_QuestLog.GetNextWaypointForMap=function(q,m)
  if q==OTHER and m==FAR then return .62,.84 end
  return previousWaypoint(q,m)
 end
 held,nativeLog={real(OTHER,false)},1
 button(arrival)
 assert(saved()==finishedWithSkip and j.areaPicker:IsShown() and not arrival:IsShown(),
  "a different same-zone quest silently replaced the verified preview and active plan")
 C_QuestLog.IsQuestFlaggedCompleted, C_QuestLog.GetNextWaypointForMap=previousCompleted,previousWaypoint
end
held,nativeLog={real(NEXT,false)},1;event("QUEST_LOG_UPDATE")
assert(arrival:IsShown() and saved()==finishedWithSkip)
held,nativeLog={},0
button(arrival)
assert(saved()==finishedWithSkip and j.areaPicker:IsShown(),"arrival with no verified work must not rebuild")
-- The exact originally previewed quest progresses while the player is
-- traveling. A now verified local hand-in is still that same journey step.
assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",AT)
local arrivalActor=assert(AT.ObservedQuestTurnIns[NEXT][1])
assert(arrivalActor[5]==262031 and arrivalActor[7]=="Sister Rowland")
local arrivalChart=arrivalActor[1]
AT.GetReadyQuestTurnInPoint=function(q)
 if q==NEXT then return arrivalChart,arrivalActor[2],arrivalActor[3],arrivalActor[7],nil,false end
end
held,nativeLog={real(NEXT,1),real(AFTER,false)},2
event("QUEST_LOG_UPDATE")
assert(arrival:IsShown(),"verified previewed objective stopped offering Plan here after becoming a local hand-in")
arrivalChart=1432;button(arrival)
assert(saved()==finishedWithSkip and j.areaPicker:IsShown(),"a newly remote recipient cannot authorize a local plan")
arrivalChart=FAR;event("QUEST_LOG_UPDATE")
button(arrival)
assert(not j.areaPicker:IsShown() and saved()~=finishedWithSkip and saved().map==FAR
 and j.nextQuest==NEXT and j.nextStatus=="turn_in")
assert(not row(AFTER),"Plan here reintroduced a still-held quest explicitly skipped in the prior Journey")
assert(pin==navMarker and writes==0 and not openToMap)
print("PASS explicit arrival opens a freshly verified local Journey, never while remote or automatically")

-- New characters can start from a verified area checklist, with no
-- itinerary inherited and no separate trip back to the Journey screen.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5625",FAR,40
held,nativeLog={real(NEXT,false)},1
open();flush();button(j.bestAreas)
for _,b in ipairs(frames)do if b.parent==j.areaPicker and b.caption and b.caption:GetText()=="All areas" and b:IsShown() then button(b);break end end
local firstArea=assert(forecast("zone:2548"))
for _,r in ipairs(j.areaPicker.rows)do if r:IsShown() and r.item==firstArea then button(r.preview);break end end
assert(j.areaPicker.planHere:IsShown(),"new character cannot start a Journey from a verified local checklist")
assert(not AT.char.levelGuideBatchPilotRecords)
guid="Player-123-5626"
button(j.areaPicker.planHere)
assert(not AT.char.levelGuideBatchPilotRecords and j.areaPicker:IsShown(),
 "the first plan click must not cross character identity")
guid="Player-123-5625";event("QUEST_LOG_UPDATE")
button(j.areaPicker.planHere)
assert(not j.areaPicker:IsShown() and saved().map==FAR and row(NEXT) and j.nextQuest==NEXT)
assert(pin==navMarker and writes==0 and not openToMap)
print("PASS fresh character can explicitly launch verified local Journey from Best Areas without navigation mutation")

-- The zone can be exhausted even if its last log row is failed/disabled.
-- A native positive XP amount must not make it a recommendation again.
local nativeFailure,nativeDisabled=false,false
C_QuestLog.IsFailed=function(q)return q==NEXT and nativeFailure end
C_QuestLog.IsQuestDisabledForSession=function(q)return q==NEXT and nativeDisabled end
rewards[NEXT]=3000
local function checkZone(blocked)
 local zone
 for _,p in ipairs(w.result.places)do if p.id=="zone:2548" then zone=p;break end end
 assert(zone)
 local summary=AT.SummarizeLevelGuideArea(zone,zone.quests,"zones")
 assert((zone.total>0)==not blocked and (summary.availableXP>0)==not blocked and (summary.confirmed>0)==not blocked,
  "an unavailable held quest inflated area counts or XP")
 local visible
 for _,p in ipairs(AT.FilterLevelGuide(w.result,"forYou","",1,60))do if p==zone then visible=true end end
 assert((visible==true)==not blocked,"an exhausted zone was surfaced as a leveling recommendation")
end
event("QUEST_LOG_UPDATE");checkZone(false)
nativeFailure=true;event("QUEST_LOG_UPDATE");checkZone(true)
assert(row(NEXT).info.status=="failed")
nativeFailure,nativeDisabled=false,true;event("QUEST_LOG_UPDATE");checkZone(true)
assert(row(NEXT).info.status=="ineligible")
nativeDisabled=false;event("QUEST_LOG_UPDATE");checkZone(false)
assert(row(NEXT).info.status=="objectives" and pin==navMarker and not openToMap and writes==0)
print("PASS exhausted zone ignores failed and session-disabled held work; Journey can recover both")

-- A new guide user can already have a real local quest waiting for hand-in.
-- It is a useful first plan even if no new pickup or objective is available.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5627",1429,6
held,nativeLog={real(LETTER,1)},1
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=LETTER end
C_QuestLog.IsOnQuest=function(q)return q==LETTER end
C_QuestLog.ReadyForTurnIn=function(q)return q==LETTER end
C_QuestLog.GetQuestUiMapID=function()return 1429 end
rewards[LETTER]=140
assert(loadfile("NQT/ForeverTownPins.lua"))("NQT",AT)
local actor=assert(AT.ObservedQuestTurnIns[LETTER][1])
assert(actor[5]==252 and actor[7]=="Tommy Joe Stonefield")
offers={[1429]={{questID=LETTER,mapID=1429,x=actor[2],y=actor[3],isQuestStart=false,inProgress=false}}}
AT.GetReadyQuestTurnInPoint=function(q)
 if q==LETTER then return actor[1],actor[2],actor[3],actor[7],nil,false end
end
open();flush();button(j.bestAreas)
for _,b in ipairs(frames)do if b.parent==j.areaPicker and b.caption and b.caption:GetText()=="All areas" and b:IsShown() then button(b);break end end
local readyArea=assert(forecast("zone:1429"))
assert(readyArea.counts.turn_in==1 and readyArea.counts.objective==0 and readyArea.counts.pick_up==0)
for _,r in ipairs(j.areaPicker.rows)do if r:IsShown() and r.item==readyArea then button(r.preview);break end end
assert(j.areaPicker.planHere:IsShown(),"verified local hand-in cannot start the first Journey")
held,nativeLog={},0
C_QuestLog.IsOnQuest=function(q)return q==LETTER and #held>0 end
button(j.areaPicker.planHere)
assert(j.areaPicker:IsShown() and not AT.char.levelGuideBatchPilotRecords,
 "the stale ready checklist must not start after its only quest disappears")
held,nativeLog={real(LETTER,1)},1;event("QUEST_LOG_UPDATE")
button(j.areaPicker.planHere)
assert(saved().map==1429 and j.nextQuest==LETTER and j.nextStatus=="turn_in")
assert(pin==navMarker and writes==0 and not openToMap)
print("PASS an entirely ready local checklist offers a first Journey for the verified recipient")

-- Both maps have real held quests. A click on a still-rendered
-- Rebuild Journey belongs to the shown chart, not the new zone.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5628",FAR,40
held,nativeLog={real(NEXT,false),real(OLD_LOCH,false)},2
offers={}
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=NEXT and q~=OLD_LOCH end
C_QuestLog.IsOnQuest=function(q)return q==NEXT or q==OLD_LOCH end
C_QuestLog.ReadyForTurnIn=function()return false end
C_QuestLog.GetQuestUiMapID=function(q)return q==OLD_LOCH and 1432 or FAR end
C_QuestLog.GetNextWaypointForMap=function(q,m)if C_QuestLog.GetQuestUiMapID(q)==m then return .62,.84 end end
open();flush();button(j.start)
local farOriginal=saved()
assert(farOriginal.map==FAR and row(NEXT) and not row(OLD_LOCH))
map=1432;button(j.start)
assert(saved()==farOriginal and row(NEXT) and not row(OLD_LOCH),
 "stale Riverglades Rebuild silently replaced the plan in Loch Modan")
assert(j.start:IsShown())
button(j.start)
assert(saved()~=farOriginal and saved().map==1432 and row(OLD_LOCH) and not row(NEXT))
assert(pin==navMarker and writes==0 and not openToMap)
print("PASS moving into a new zone requires a fresh Rebuild click; verified local work and navigation are preserved")
guid="Player-123-5629"
button(j.start)
assert(AT.char.levelGuideBatchPilotRecords[guid]==nil,"stale header must not create a plan for a different character")
assert(j.start:IsShown())
button(j.start)
assert(saved().character==guid and saved().map==1432 and pin==navMarker and writes==0)

-- The retained header can outlive a GUID change. Ending the displayed
-- Journey must not delete whichever other character resolve() finds.
local plans=AT.char.levelGuideBatchPilotRecords
local oldA,oldB=assert(plans["Player-123-5628"]),assert(plans["Player-123-5629"])
guid="Player-123-5628"
button(j.finish)
assert(plans["Player-123-5628"]==oldA and plans["Player-123-5629"]==oldB,
 "stale End Journey deleted the other character's saved plan")
assert(j.finish:IsShown())
map=FAR -- same owner and plan, so movement alone is not a reason to block ending
button(j.finish)
assert(plans["Player-123-5628"]==nil and plans["Player-123-5629"]==oldB)
assert(not j.finish:IsShown() and pin==navMarker and writes==0 and not openToMap)
print("PASS End Journey affects only the displayed saved plan and leaves navigation untouched")
;(function()
 local planA=assert(AT.GuidedBatchModel.Create("Player-123-5628","Riverglades",FAR,{NEXT},false,"balanced"))
 plans["Player-123-5628"]=assert(AT.GuidedBatchModel.Save(planA))
 guid="Player-123-5629";j:Update()
 guid="Player-123-5628";j:Update()
 assert(j.resume:IsShown() and row(NEXT))
 guid="Player-123-5629";map=1432
 button(j.resume)
 assert(plans["Player-123-5629"]==oldB and j.resume:IsShown(),
  "stale Resume control activated a different character's saved Journey")
 map=FAR -- same saved record, movement alone must never block explicit Resume
 button(j.resume)
 assert(plans["Player-123-5629"]~=oldB and not j.resume:IsShown() and row(OLD_LOCH))
 guid="Player-123-5628";j:Update()
 assert(j.resume:IsShown() and row(NEXT))
 local replacement=assert(AT.GuidedBatchModel.Create(guid,"Earlier Loch circuit",1432,{OLD_LOCH},false,"balanced"))
 local replacementRecord=assert(AT.GuidedBatchModel.Save(replacement))
 plans[guid]=replacementRecord
 button(j.resume)
 assert(plans[guid]==replacementRecord and j.resume:IsShown() and row(OLD_LOCH),
  "stale Resume control overwrote a replacement for the same character")
 local originalRefresh=w.RefreshJourneyEvidence
 local midRefreshRecord=assert(AT.GuidedBatchModel.Save(planA))
 w.RefreshJourneyEvidence=function(self)
  local ok=originalRefresh(self)
  plans[guid]=midRefreshRecord
  return ok
 end
 button(j.resume)
 w.RefreshJourneyEvidence=originalRefresh
 assert(plans[guid]==midRefreshRecord and j.resume:IsShown() and row(NEXT),
  "Resume overwrote a same-character replacement made during the live census")
 button(j.resume)
 assert(plans[guid]~=midRefreshRecord and plans[guid].map==FAR and not j.resume:IsShown())
 assert(pin==navMarker and writes==0 and not openToMap)
 print("PASS stale Resume refreshes rather than activating or overwriting another saved record; a fresh click after movement works")
end)()



-- Fresh Journey opened halfway through leveling, in a zone that has no
-- local work. The existing quest log has one verified remote objective.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5630",1432,40
held,nativeLog={real(NEXT,false)},1
offers={}
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=NEXT and q~=OLD_LOCH end
C_QuestLog.IsOnQuest=function(q)for _,v in ipairs(held)do if v.questID==q then return true end end;return false end
C_QuestLog.ReadyForTurnIn=function()return false end
C_QuestLog.GetQuestUiMapID=function(q)return q==OLD_LOCH and 1432 or FAR end
C_QuestLog.GetNextWaypointForMap=function(q,m)if C_QuestLog.GetQuestUiMapID(q)==m then return .62,.84 end end
open();flush()
assert(not AT.char.levelGuideBatchPilotRecords and not j.start:IsShown())
assert(j.previewNextArea:IsShown() and j.nextAreaCandidate.map==FAR and getLine():find("Next area: Riverglades",1,true),
 "new Journey must give a mid-level character a verified next area when their current area is empty")
held,nativeLog={},0
button(j.previewNextArea)
assert(not j.areaPicker:IsShown() and not j.previewNextArea:IsShown(),
 "a withdrawn quest must not keep a stale Next area preview available")
held,nativeLog={real(NEXT,false)},1;event("QUEST_LOG_UPDATE")
assert(j.previewNextArea:IsShown());button(j.previewNextArea)
assert(j.areaPicker:IsShown() and not j.areaPicker.planHere:IsShown()
 and not AT.char.levelGuideBatchPilotRecords and pin==navMarker and writes==0)
map=FAR;event("ZONE_CHANGED_NEW_AREA")
assert(j.areaPicker.planHere:IsShown() and not AT.char.levelGuideBatchPilotRecords,
 "after confirmed arrival offer Plan here without writing or changing tracking")
button(j.areaPicker.planHere)
assert(saved().map==FAR and row(NEXT) and pin==navMarker and writes==0)
print("PASS cold mid-level Journey finds verified already-held next area, checks stale offers, and waits for explicit arrival planning")
;(function()
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7520",FAR,40
 held,nativeLog={real(NEXT,false),real(OLD_LOCH,false)},2
 available=23
 open();flush()
 assert(j.nextQuest==NEXT, "starting chart should show held Riverglades objective")
 button(w.tabs.zones)
 map=1432
 button(w.batchTab)
 assert(j.nextQuest==OLD_LOCH, "returning to Journey from Browse used the departed chart before the native zone event")
 button(w.tabs.zones)
 local before=mapQueries
 button(w.batchTab)
 assert(j.nextQuest==OLD_LOCH and mapQueries==before, "same verified chart unnecessarily recensus on Journey tab")
 button(w.tabs.zones)
 local oldMap=C_Map.GetBestMapForUnit
 C_Map.GetBestMapForUnit=function() return nil end
 button(w.batchTab)
 assert(not j.nextQuest and not getLine():find("Here now:",1,true), "cold native map left a stale local Journey action")
 C_Map.GetBestMapForUnit=oldMap
 button(w.tabs.zones);button(w.batchTab)
 assert(j.nextQuest==OLD_LOCH)
 assert(pin==navMarker and writes==0 and not AT.char.levelGuideBatchPilotRecords)
end)()


;(function()
 AT.ToggleLevelGuide();AT.char={}
 local QID=83 -- exact Red Linen Goods, min level 4, Sara Timberlain in Elwynn
 guid,map,level="Player-123-7851",1429,3
 held,nativeLog,available={},0,25
 assert(AT.ForeverLevelGuideQuests[QID][1]==4)
 offers={[1429]={offer(QID)}}
 C_QuestLog.IsOnQuest=function()return false end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=QID end
 C_QuestLog.IsQuestTrivial=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 open();flush()
 assert(w.result.level==3 and not j.nextQuest and not j.start:IsShown(),"below minimum must not show a real offer")
 button(w.tabs.zones)
 level=4 -- native answer changes before the queued level-up notification
 button(w.batchTab)
 assert(w.result.level==4 and j.nextQuest==QID and j.nextStatus=="pick_up",
  "Journey reopened with stale level and hid newly eligible Elwynn pickup")
 button(w.tabs.zones);local scans=mapQueries;button(w.batchTab)
 assert(j.nextQuest==QID and mapQueries==scans,"same-level reopen should not rescan")
 button(w.tabs.zones);level=nil;button(w.batchTab)
 assert(w.result.level==4 and j.nextQuest==QID and mapQueries==scans,"unreadable level must not erase verified prior state")
 level=4
 print("PASS exact Sara Timberlain pickup appears at level four on same-chart Journey tab, no scans for stable or unknown")
 assert(pin==navMarker and writes==0 and not AT.char.levelGuideBatchPilotRecords)
end)()

-- A genuine offer in Elwynn cannot suppress a verified held objective
-- elsewhere if one full quest-log slot makes the offer unusable.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-6441",1429,10
held,nativeLog,available={real(NEXT,false)},1,1
offers={[1429]={offer(BANDANAS)}}
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=NEXT and q~=BANDANAS end
C_QuestLog.GetQuestUiMapID=function(q)return q==NEXT and FAR or 1429 end
open();flush()
assert(not j.nextQuest and j.previewNextArea:IsShown() and j.nextAreaCandidate.map==FAR,
 "blocked local pickup hid a verified held objective in the next zone")
available=nil;event("QUEST_LOG_UPDATE")
assert(not j.nextQuest and j.previewNextArea:IsShown() and j.nextAreaCandidate.map==FAR)
available=2;event("QUEST_LOG_UPDATE")
assert(not j.previewNextArea:IsShown() and j.nextQuest==BANDANAS)
assert(pin==navMarker and writes==0 and not AT.char.levelGuideBatchPilotRecords)


-- The Level Guide can reach a 500-unit content canvas at large scale.
-- An entire real saved Elwynn circuit must remain reachable without
-- letting lower Journey rows extend below the frame.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-6521",1429,10
local ids={7,21,33,47,54,60,BANDANAS,LETTER}
local journey=assert(AT.GuidedBatchModel.Create(guid,"Elwynn circuit",map,ids,false,"balanced"))
AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(journey))}
held,offers,nativeLog,available={}, {},0,25
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
open();flush()
local canvas=j.parent
canvas:SetHeight(500)
j:Update()
local shown={}
for _,r in ipairs(j.rows) do if r:IsShown() then shown[#shown+1]=r.info.id end end
assert(#shown==6 and j.nextPage:IsShown() and not j.prev:IsShown(),
 "a compact Journey renders extra rows outside its panel instead of paging them")
button(j.nextPage)
local tail={}
for _,r in ipairs(j.rows) do if r:IsShown() then tail[#tail+1]=r.info.id end end
assert(#tail==2 and tail[2]==LETTER and not j.nextPage:IsShown() and j.prev:IsShown(),
 "the last two saved steps need reachable Next/Prev controls")
assert(pin==navMarker and writes==0 and saved().ids[8]==LETTER)
canvas:SetHeight(620);j:Update()
local restored={}
for _,r in ipairs(j.rows) do if r:IsShown() then restored[#restored+1]=r.info.id end end
assert(#restored==8 and restored[1]==7 and restored[8]==LETTER and not j.prev:IsShown() and not j.nextPage:IsShown(),
 "restoring height must not strand the player on a compact-mode page")
assert(pin==navMarker and writes==0 and saved().ids[8]==LETTER)
print("PASS saved Elwynn Journey tail reachable at compact scale, then restored to full-height page")
-- Compact Best Areas Preview has a footer of its own. Its last visible
-- row must end before that footer, and the remainder needs a second page.
held={}
for _,id in ipairs(ids) do held[#held+1]=real(id,false);rewards[id]=500 end
nativeLog=#held
C_QuestLog.IsQuestTrivial=function()return false end
C_QuestLog.GetQuestUiMapID=function(q)return 1429 end
event("QUEST_LOG_UPDATE")
button(j.bestAreas)
local previewArea
for _,r in ipairs(j.areaPicker.rows) do if r:IsShown() and r.item.id=="zone:1429" then previewArea=r;break end end
assert(previewArea and #previewArea.item.rows==8)
button(previewArea.preview)
canvas:SetHeight(500);j:Update()
local function visibleAreaRows()
 local rows={}
 for _,r in ipairs(j.areaPicker.rows) do if r:IsShown() then rows[#rows+1]=r end end
 return rows
end
local nextAreaPage,prevAreaPage
for _,o in ipairs(frames) do
 if o.parent==j.areaPicker and o.caption and o.caption:GetText()=="Next" then nextAreaPage=o
 elseif o.parent==j.areaPicker and o.caption and o.caption:GetText()=="Prev" then prevAreaPage=o end
end
assert(#visibleAreaRows()==7 and nextAreaPage:IsShown() and not prevAreaPage:IsShown(),
 "compact Best Areas draws a row in the footer and does not offer Next")
button(nextAreaPage)
assert(#visibleAreaRows()==1 and not nextAreaPage:IsShown() and prevAreaPage:IsShown())
canvas:SetHeight(620);j:Update()
assert(#visibleAreaRows()==8 and not nextAreaPage:IsShown() and not prevAreaPage:IsShown())
assert(pin==navMarker and writes==0 and saved().ids[8]==LETTER)
-- Top Zones uses the same preview, but enters through a different tab.
j:ShowTopZones()
assert(j:IsTopZonesShown())
for _,r in ipairs(j.areaPicker.rows) do
 if r:IsShown() and r.item.id=="zone:1429" then previewArea=r;break end
end
assert(previewArea.item.kind=="zone")
button(previewArea.preview)
local rankedRows=visibleAreaRows()
local expected={}
for _,r in ipairs(rankedRows) do expected[r.item.id]=true end
canvas:SetHeight(500);j:Update()
local frameHeight=canvas:GetHeight()-86-19
local footerTop=frameHeight-nextAreaPage.point[#nextAreaPage.point]-nextAreaPage:GetHeight()
assert(#visibleAreaRows()==7)
for _,r in ipairs(visibleAreaRows()) do
 assert(expected[r.item.id]);expected[r.item.id]=nil
 assert(-r.point[#r.point]+r:GetHeight()<footerTop,"visible row overlaps footer")
end
button(nextAreaPage)
for _,r in ipairs(visibleAreaRows()) do assert(expected[r.item.id]);expected[r.item.id]=nil end
assert(not next(expected),"compact preview dropped a quest between pages")
assert(pin==navMarker and writes==0)
print("PASS compact Best Areas and Top Zones preview paginates all eight quests above the footer without touching navigation")

-- Usable without reaching down to the footer, including over a card action.
local function wheel(panel,delta)
 assert(panel.scripts.OnMouseWheel,"selected Best Areas/Top Zones preview has no scroll handler")
 panel.scripts.OnMouseWheel(panel,delta);flush()
end
local last=visibleAreaRows()[1].item.id
wheel(j.areaPicker,1)
assert(#visibleAreaRows()==7 and nextAreaPage:IsShown())
wheel(visibleAreaRows()[1].browse,-1)
assert(#visibleAreaRows()==1 and visibleAreaRows()[1].item.id==last)
wheel(j.areaPicker,-1)
assert(#visibleAreaRows()==1 and not nextAreaPage:IsShown())
assert(pin==navMarker and writes==0)
print("PASS compact area preview wheel works over the pane and Browse button; bounds and navigation preserved")
-- A saved Journey, not just a fresh preview, can be blocked by the
-- full quest log. Preserve the plan but surface the verified held work
-- in the next area without forcing the player to end their Journey.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-6532",1429,10
held,nativeLog,available={real(NEXT,false)},1,1
offers={[1429]={offer(BANDANAS)}}
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=NEXT and q~=BANDANAS end
C_QuestLog.GetQuestUiMapID=function(q)return q==NEXT and FAR or 1429 end
local paused=assert(AT.GuidedBatchModel.Create(guid,"Elwynn pickups",map,{BANDANAS},false,"balanced"))
AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(paused))}
open();flush();button(j.resume)
local retained=saved()
assert(row(BANDANAS).info.status=="waiting_for_space" and not j.nextQuest)
assert(j.previewNextArea:IsShown() and j.nextAreaCandidate.map==FAR,
 "saved Journey with a blocked local pickup hid a verified held objective in the next zone")
button(j.previewNextArea)
assert(j.areaPicker:IsShown() and not j.areaPicker.planHere:IsShown() and saved()==retained)
for _,b in ipairs(frames) do
 if b.parent==j.areaPicker and b.caption and b.caption:GetText()=="Journey" then button(b);break end
end
available=nil;event("QUEST_LOG_UPDATE")
assert(j.previewNextArea:IsShown() and row(BANDANAS).info.status=="capacity_unknown" and saved()==retained)
available=2;event("QUEST_LOG_UPDATE")
assert(not j.previewNextArea:IsShown() and j.nextQuest==BANDANAS and saved()==retained)
assert(pin==navMarker and writes==0)
print("PASS a saved Journey blocked by full/unknown capacity offers held remote work and recovers its local pickup without writes")
-- A full saved Journey may have two equally viable native Elwynn hand-ins.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-6533",1429,10
local recipients={[B]=assert(AT.ObservedQuestTurnIns[B][1]),[LETTER]=assert(AT.ObservedQuestTurnIns[LETTER][1])}
assert(recipients[B][5]==240 and recipients[LETTER][5]==252)
held,nativeLog,available={real(B,1),real(LETTER,1),real(217,false)},3,3
C_QuestLog.IsOnQuest=function(q)for _,r in ipairs(held) do if r.questID==q then return true end end;return false end
C_QuestLog.ReadyForTurnIn=function(q)return (q==B or q==LETTER) and C_QuestLog.IsOnQuest(q) end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=B and q~=LETTER and q~=BANDANAS and q~=217 end
C_QuestLog.GetQuestUiMapID=function()return 1429 end
C_Map.GetPlayerMapPosition=function()end -- no basis for ordering these two
offers={[1429]={offer(BANDANAS)}}
for q,r in pairs(recipients) do
 offers[1429][#offers[1429]+1]={questID=q,mapID=1429,x=r[2],y=r[3],isQuestStart=false,inProgress=false}
end

function GetLocale()return "enUS" end
C_QuestLog.GetNextWaypointForMap=nil
C_QuestLog.GetLogIndexForQuestID=function(q)
 for i,r in ipairs(held)do if r.questID==q then return i end end
end
for _,m in ipairs({"ForeverVerifiedEndpoints","Quests"})do assert(loadfile("NQT/"..m..".lua"))("NQT",AT)end
local full=assert(AT.GuidedBatchModel.Create(guid,"Elwynn pickups",map,{BANDANAS},false,"balanced"))
AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(full))}
open();flush();button(j.resume)
local frozen=saved()

assert(j.readyChoices and #j.readyChoices==2 and not j.nextQuest,
 "full saved Journey hides both verified turn-ins that could free a slot")
assert(getLine():find("quest-log space",1,true) and saved()==frozen and not j.readyPreview)
;(function()
 local pane=j.parent
 local previousHeight=pane:GetHeight()
 pane:SetHeight(350);j:Update()
 assert(j.readyChoices and #j.readyChoices==2 and j.nextPage:IsShown(),"fixture needs two verified turn-ins and one visible row")
 local first=j.rows[1].info.id
 local second=j.readyChoices[2].quest.id
 button(j.nextPage)
 assert(j.prev:IsShown() and j.rows[1].info.id==second,"Next resets to page one when the full log exposes more hand-ins than saved steps")
 assert(saved()==frozen and pin==navMarker and writes==0)
 button(j.prev)
 assert(j.rows[1].info.id==first)
 pane:SetHeight(previousHeight);j:Update()
 print("PASS compact Journey verified turn-ins can page beyond the saved-plan row count")
end)()

do
local handin=assert(row(B));assert(handin.readyChoice and handin.inspect:IsShown())
button(handin.inspect)
assert(j.readyPreview and j.readyPreview.quest.id==B and j.detailTitle:GetText()==AT.ForeverLevelGuideQuests[B][9])
local oldPosition=C_Map.GetPlayerMapPosition
C_Map.GetPlayerMapPosition=function(m)if m==1429 then return {GetXY=function()return recipients[LETTER][2],recipients[LETTER][3] end} end end
local worldSize=C_Map.GetMapWorldSize
C_Map.GetMapWorldSize=function(m)if m==1429 then return 3500,3000 end;return worldSize and worldSize(m) end
event("ZONE_CHANGED_INDOORS")
assert(j.readyPreview and j.readyPreview.quest.id==B and j.detailTitle:GetText()==AT.ForeverLevelGuideQuests[B][9],
 "a fresh nearest result overwrote the player's explicit verified recipient inspection")
handin=assert(row(B));openToMap=nil
button(handin.map)
assert(openToMap==1429 and j.readyPreview and j.readyPreview.quest.id==B)
openToMap=nil
local disabledForSession=C_QuestLog.IsQuestDisabledForSession
C_QuestLog.IsQuestDisabledForSession=function(q)if q==B then return true end;return disabledForSession and disabledForSession(q) end
button(handin.map)
assert(not openToMap and not j.readyPreview and j.heldHandoff and j.heldHandoff.quest.id==LETTER,
 "a disabled selected recipient must expire and cannot use stale Map")
C_QuestLog.IsQuestDisabledForSession=disabledForSession
C_Map.GetMapWorldSize=worldSize
C_Map.GetPlayerMapPosition=oldPosition
event("QUEST_LOG_UPDATE")
handin=assert(row(B));button(handin.inspect)
assert(j.readyPreview and j.readyPreview.quest.id==B)
map=1432;event("ZONE_CHANGED_NEW_AREA")
assert(not j.readyPreview and not openToMap and saved()==frozen and pin==navMarker and writes==0,
 "changing charts must retire the previous local recipient inspection")
map=1429;event("ZONE_CHANGED_NEW_AREA")
assert(not j.readyPreview and j.readyChoices and #j.readyChoices==2,
 "returning to the giver area cannot restore an expired inspection")
print("PASS exact turn-in inspection survives automatic distance updates but expires on lost native authority or a chart change")
end
;(function()
 local function reopen()
  button(w.tabs.zones);button(w.batchTab)
 end
 local function staysBlocked(reason)
  local reads=mapQueries
  reopen()
  assert(mapQueries==reads and j.readyChoices and not j.nextQuest and saved()==frozen,reason)
 end
 staysBlocked("same native count must not recensus the Journey")
 nativeLog=2
 staysBlocked("contradictory aggregate and exact listed rows cannot prove capacity")
 nativeLog=3;held={real(B,1),real(LETTER,1)}
 staysBlocked("a temporarily missing row with stable aggregate cannot prove capacity")
 nativeLog=2
 local isOn=C_QuestLog.IsOnQuest
 C_QuestLog.IsOnQuest=function(q)if q==217 then return true end;return isOn(q) end
 staysBlocked("a still-held or hidden quest cannot prove actual removal")
 C_QuestLog.IsOnQuest=function(q)if q==217 then return nil end;return isOn(q) end
 staysBlocked("unknown native held state cannot prove actual removal")
 C_QuestLog.IsOnQuest=isOn
 -- The Classic fallback can report entry count only, including headings.
 -- Actual ordered typed rows then prove the same occupied count.
 local entries,getInfo,index=C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.GetLogIndexForQuestID
 local legacy=GetNumQuestLogEntries
 C_QuestLog.GetNumQuestLogEntries=function()return nil end
 GetNumQuestLogEntries=function()return #held+1 end
 C_QuestLog.GetInfo=function(i)if i==1 then return {isHeader=true} end;return getInfo(i-1) end
 C_QuestLog.GetLogIndexForQuestID=function(q)local i=index(q);return i and i+1 end
 local beforeCapacity=w.result
 local reads=mapQueries
 reopen()
 assert(mapQueries>reads,"one recensus must substantiate capacity against new exact native rows")
 -- Restore the same pre-event census to exercise the independent Best
 -- Areas entry point, with the native quest log still genuinely smaller.
 local fresh=w.result
 w.result=beforeCapacity
 button(j.bestAreas)
 local appears
 for _,r in ipairs(j.areaPicker.rows) do
  local item=r.item
  if r:IsShown() and item and item.id=="zone:"..map then
   for _,step in ipairs(item.rows or {}) do
    if step.id==BANDANAS and step.action=="pick_up" and step.actionable then appears=true end
   end
  end
 end
 assert(appears and w.result~=beforeCapacity,"Best Areas must restore a verified pickup once native evidence proves a free slot")
 j:ShowJourney()
 assert(saved()==frozen and pin==navMarker and writes==0 and not openToMap)
 C_QuestLog.GetNumQuestLogEntries,C_QuestLog.GetInfo,C_QuestLog.GetLogIndexForQuestID,GetNumQuestLogEntries=entries,getInfo,index,legacy
end)()
assert(not j.readyChoices and j.nextQuest==BANDANAS and saved()==frozen,"before queued update, changing capacity must restore verified saved pickup when opening Journey")
do local same=mapQueries;button(w.tabs.zones);button(w.batchTab);assert(mapQueries==same) end
assert(pin==navMarker and writes==0 and not openToMap)
print("PASS no-event quest-log space recovery on Journey re-entry")
available=nil;event("QUEST_LOG_UPDATE")
assert(j.readyChoices and #j.readyChoices==2 and saved()==frozen)
available=2;held,nativeLog={real(LETTER,1)},1
event("QUEST_TURNED_IN",B)
assert(not j.readyChoices and j.nextQuest==BANDANAS and saved()==frozen,
 "an opened slot must restore the saved pickup without a rebuild")
assert(pin==navMarker and writes==0 and not openToMap)
print("PASS full or unreadable capacity shows verified hand-ins; freeing a slot restores the saved pickup")
do
 AT.ToggleLevelGuide();AT.char={}
 local WPL,EPL,HELD=1422,1423,6024
 guid,map,level="Player-123-6534",WPL,59
 maps[WPL]={name="Western Plaguelands",mapType=3}
 maps[EPL]={name="Eastern Plaguelands",mapType=3}
 held,nativeLog,available={real(HELD,false)},1,25
 offers={};rewards[HELD]=2050
 C_QuestLog.IsOnQuest=function(q)return q==HELD and #held>0 end
 C_QuestLog.ReadyForTurnIn=function()return false end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=HELD end
 C_QuestLog.IsQuestTrivial=function()return false end
 C_QuestLog.GetQuestUiMapID=function(q)if q==HELD then return EPL end end
 C_QuestLog.GetNextWaypointForMap=function(q,m)
  if q==HELD and m==EPL and #held>0 then return .65,.34 end
 end
 open();flush()
 assert(j.previewNextArea:IsShown() and j.nextAreaCandidate.map==EPL)
 button(j.previewNextArea)
 local function target()
  for _,r in ipairs(j.areaPicker.rows) do if r:IsShown() and r.item and r.item.id==HELD then return r end end
 end
 local before=assert(target());assert(before.map:IsShown() and before.chart==EPL)
 level=60;event("PLAYER_LEVEL_UP")
 local after=assert(target(),"level cap hid Hameya's Plea while its held remote objective remained verifiable")
 assert(after.map:IsShown() and after.chart==EPL
    and not after.detail:GetText():find("XP",1,true)
    and not j.areaPicker.planHere:IsShown() and not AT.char.levelGuideBatchPilotRecords)
 button(after.map)
 assert(openToMap==EPL and pin==navMarker and writes==0)
 openToMap=nil
 for _,r in ipairs(frames) do if r.parent==j.areaPicker and r.caption and r.caption:GetText()=="All areas" then button(r);break end end
 assert(not target() and not j.areaPicker.areaProgress:IsShown())
 j:ShowJourney()
 assert(j.previewNextArea:IsShown() and j.nextAreaCandidate.map==EPL and not j.start:IsShown())
 button(j.previewNextArea);assert(target())
 held={};event("QUEST_REMOVED",HELD)
 assert(not target() and pin==navMarker and writes==0 and not AT.char.levelGuideBatchPilotRecords)
 print("PASS capped Journey retains only exact held remote work, rankings remain capped, no route or write")
 j:ShowJourney()
 local PICKUP=6026
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=HELD and q~=PICKUP end
 local giver=assert(AT.LevelGuideMoreOffers[PICKUP][1]);assert(giver[1]==EPL)
 offers[EPL]={{questID=PICKUP,isQuestStart=true,startMapID=EPL,x=giver[2],y=giver[3],questGiverName=giver[6]}}
 held,nativeLog={real(HELD,false)},1;event("QUEST_ACCEPTED",HELD)
 assert(j.previewNextArea:IsShown())
 button(j.previewNextArea)
 map=EPL;event("ZONE_CHANGED_NEW_AREA")
 assert(j.areaPicker.planHere:IsShown() and not AT.char.levelGuideBatchPilotRecords)
 button(j.areaPicker.planHere)
 local plan=AT.char.levelGuideBatchPilotRecords and AT.char.levelGuideBatchPilotRecords[guid]
 assert(plan and plan.map==EPL and #plan.ids==1 and plan.ids[1]==HELD and j.nextQuest==HELD,
  "level-60 Plan here rejected visible verified held work or silently added a new pickup")
 assert(pin==navMarker and writes==0 and not openToMap)
 print("PASS arrival creates an explicit capped held-only Journey, with no added leveling pickup")

 ;(function()
 -- Open the original preview at 59, then ding 60 while traveling.
 -- The same displayed Plan here button must respect its now held-only mode.
 button(j.finish)
 map,level=WPL,59;event("PLAYER_LEVEL_UP")
 assert(j.previewNextArea:IsShown() and j.nextAreaCandidate.map==EPL and not j.nextAreaCandidate.heldOnly)
 button(j.previewNextArea);assert(target())
 level=60;event("PLAYER_LEVEL_UP")
 map=EPL;event("ZONE_CHANGED_NEW_AREA")
 assert(target() and not target().detail:GetText():find("XP",1,true)
  and not j.areaPicker.areaProgress:IsShown() and j.areaPicker.planHere:IsShown())
 local function unsaved()
  return not (AT.char.levelGuideBatchPilotRecords and AT.char.levelGuideBatchPilotRecords[guid])
 end
 assert(unsaved())
 map=WPL -- the chart changed before its event and old click
 button(j.areaPicker.planHere)
 assert(unsaved() and not j.areaPicker.planHere:IsShown() and not openToMap)
 map=EPL;event("ZONE_CHANGED_NEW_AREA")
 assert(j.areaPicker.planHere:IsShown())
 local proofChart,proofPoint=C_QuestLog.GetQuestUiMapID,C_QuestLog.GetNextWaypointForMap
 C_QuestLog.GetQuestUiMapID=function()end
 C_QuestLog.GetNextWaypointForMap=function()end
 button(j.areaPicker.planHere)
 assert(unsaved() and not j.areaPicker.planHere:IsShown() and not openToMap,
  "an old held-only preview must not commit after losing destination proof")
 C_QuestLog.GetQuestUiMapID,C_QuestLog.GetNextWaypointForMap=proofChart,proofPoint
 event("QUEST_LOG_UPDATE")
 assert(j.areaPicker.planHere:IsShown() and unsaved())
 button(j.areaPicker.planHere)
 local arrived=AT.char.levelGuideBatchPilotRecords and AT.char.levelGuideBatchPilotRecords[guid]
 assert(arrived and arrived.map==EPL and #arrived.ids==1 and arrived.ids[1]==HELD,
  "Plan here ignored the now held-only preview after leveling to cap while traveling")
 assert(j.nextQuest==HELD and not j.areaPicker:IsShown() and pin==navMarker and writes==0 and not openToMap)
 print("PASS mid-travel cap transition preserves explicit held-only Plan here and excludes unheld offers")
 end)()
end

-- Below the cap, exact held gray work is still a valid continuation; it is
-- never an XP recommendation or an invitation to take gray pickups.
do
 AT.ToggleLevelGuide();AT.char={}
 local LOCH,WETLANDS,QID=1432,1437,217
 guid,map,level="Player-123-7261",WETLANDS,45
 maps[LOCH]={name="Loch Modan",mapType=3};maps[WETLANDS]={name="Wetlands",mapType=3}
 held,nativeLog,available={real(QID,false)},1,25
 offers={};rewards={[QID]=0}
 objectives={[QID]={
  {type="monster",npcID=1205,numRequired=1,numFulfilled=1,finished=true,text="Grawmug slain: 1/1"},
  {type="monster",npcID=1206,numRequired=1,numFulfilled=0,finished=false,text="Gnasher slain: 0/1"},
  {type="monster",npcID=1207,numRequired=1,numFulfilled=0,finished=false,text="Brawler slain: 0/1"},
 }}
 C_QuestLog.IsOnQuest=function(q)return q==QID and #held>0 end
 C_QuestLog.ReadyForTurnIn=function()return false end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=QID end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.IsQuestTrivial=function(q)return q==QID end
 local point=false
 C_QuestLog.GetQuestUiMapID=function(q)if q==QID and point then return LOCH end end
 C_QuestLog.GetNextWaypointForMap=function(q,m)
  if q==QID and m==LOCH and point and #held>0 then return .55,.48 end
 end
 open();flush()
 assert(not j.previewNextArea:IsShown(),"catalog zone alone must not propose gray held work")
 point=true;event("QUEST_LOG_UPDATE",QID)
 assert(j.previewNextArea:IsShown() and j.nextAreaCandidate.map==LOCH and j.nextAreaCandidate.heldOnly,
        "below-cap Journey lost the exact held gray objective in Loch Modan")
 button(j.previewNextArea)
 local function target()
  for _,r in ipairs(j.areaPicker.rows) do if r:IsShown() and r.item and r.item.id==QID then return r end end
 end
 local r=assert(target())
 assert(r.map:IsShown() and r.chart==LOCH and not r.detail:GetText():find("XP",1,true)
        and not j.areaPicker.areaProgress:IsShown() and not j.areaPicker.planHere:IsShown())
 ;(function()
 local hide=w.hideHeld
 button(r.browse)
 assert(w.mode=="zones" and w.renderedPlaceID=="zone:"..LOCH and w.selectedQuest==QID,
        "ranked quest-row Browse discarded the specific quest and opened only the area")
 assert(w.hideHeld==hide and pin==navMarker and writes==0)
 for _,qrow in ipairs(w.quests) do
  if hide and qrow:IsShown() and qrow.record and qrow.record.held then assert(qrow.record.id==QID) end
 end
 end)()
 button(w.batchTab)
 r=assert(target())
 openToMap=nil;button(r.map);assert(openToMap==LOCH)
 openToMap=nil
 point=false;button(r.map)
 assert(not openToMap and (not target() or not target().map:IsShown()))
 point=true;event("QUEST_LOG_UPDATE",QID)
 j:ShowJourney();button(j.previewNextArea)
 map=LOCH;event("ZONE_CHANGED_NEW_AREA")
 assert(j.areaPicker.planHere:IsShown())
 button(j.areaPicker.planHere)
 local plan=AT.char.levelGuideBatchPilotRecords and AT.char.levelGuideBatchPilotRecords[guid]
 assert(plan and plan.map==LOCH and #plan.ids==1 and plan.ids[1]==QID and j.nextQuest==QID)
 button(j.bestAreas);assert(not target() and not j.areaPicker.areaProgress:IsShown())
 assert(pin==navMarker and writes==0 and not openToMap)
 print("PASS verified gray preview, direct exact quest detail with In Quest Log filter preserved, passive map, and explicit arrival only")
end


-- The local offer can become session-disabled before the next quest census.
do
 AT.ToggleLevelGuide();AT.char={}
 local NEXT,FAR=217,1432 -- Loch Modan, native pickup floor 10
 maps[FAR]={name="Loch Modan",mapType=3}
 guid,map,level="Player-123-7271",1429,10
 held,nativeLog,available={real(NEXT,false)},1,25
 offers={[1429]={offer(BANDANAS)}};rewards={}
 objectives={[NEXT]={
  {type="monster",npcID=1205,numRequired=1,numFulfilled=0,finished=false,text="Grawmug slain: 0/1"},
  {type="monster",npcID=1206,numRequired=1,numFulfilled=0,finished=false,text="Gnasher slain: 0/1"},
  {type="monster",npcID=1207,numRequired=1,numFulfilled=0,finished=false,text="Brawler slain: 0/1"},
 }}
 C_QuestLog.GetQuestUiMapID=function(q)return q==NEXT and FAR or 1429 end
 C_QuestLog.GetNextWaypointForMap=function(q,m)if q==NEXT and m==FAR then return .5,.5 end end
 C_QuestLog.IsOnQuest=function(q)return q==NEXT end
 C_QuestLog.IsQuestTrivial=function()return false end
 C_QuestLog.ReadyForTurnIn=function()return false end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=NEXT and q~=BANDANAS end
 local disabled=false
 C_QuestLog.IsQuestDisabledForSession=function(q)return q==BANDANAS and disabled end
 open();flush()
 assert(j.nextQuest==BANDANAS and not j.previewNextArea:IsShown(),"local Bandanas should initially take precedence")
 disabled=true;j:Update()
 assert(not j.nextQuest and row(BANDANAS).info.status=="ineligible","native ineligible result should outrank cached local offer")
 assert(j.previewNextArea:IsShown() and j.nextAreaCandidate.map==FAR,
        "a disabled cached local offer stranded verified remote held work at first open")
 disabled=false;j:Update()
 assert(j.nextQuest==BANDANAS and not j.previewNextArea:IsShown() and writes==0 and pin==navMarker)
 button(w.tabs.zones)
 w.search:SetText("Elwynn");flush()
 local chosen
 for _,area in ipairs(w.areas) do if area:IsShown() and area.place and area.place.id=="zone:1429" then chosen=area;break end end
 assert(chosen,"missing Elwynn zone")
 button(chosen)
 local picked
 for _,q in ipairs(w.quests) do if q:IsShown() and q.record and q.record.id==BANDANAS then picked=q;break end end
 assert(picked,"missing native Bandanas pickup in Zones")
 button(picked)
 assert(w.mapButton:IsShown())
 openToMap=nil;button(w.mapButton)
 assert(openToMap==1429,"a still-verified pickup should open Elwynn normally")
 disabled=true;openToMap=nil
 button(w.mapButton)
 assert(not openToMap,"Zones Map opened a session-disabled pickup")
 assert(writes==0 and pin==navMarker)
 print("PASS local offer disabled before census: first Journey previews only still-verifiable remote held work and restores local priority")
end

-- This exercises actual Guide layout logic with a changing simulated UIParent.
-- WoW's native clamp/render behavior still needs in-client confirmation.
do
 UIParent:SetSize(1920,1080)
 assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
 open();flush()
 w.scalePercent=125;w.layout()
 local standardW,standardH=w:GetWidth(),w:GetHeight()
 local previousMode=w.mode
 assert(w.events.DISPLAY_SIZE_CHANGED or w.events.UI_SCALE_CHANGED,"Guide never subscribes to viewport changes")
 local function viewport(event,ww,hh)
  UIParent:SetSize(ww,hh)
  assert(w.events[event],"missing "..event)
  w.scripts.OnEvent(w,event);flush()
  assert(w:GetWidth()*w:GetScale()<=ww and w:GetHeight()*w:GetScale()<=hh,"Guide window exceeds viewport")
  assert(w.canvas:GetWidth()*w.contentZoom<=w:GetWidth()+.001)
  assert(w.canvas:GetHeight()*w.contentZoom<=w:GetHeight()+.001)
  assert(w.scalePercent==125 and w.mode==previousMode,"viewport layout mutated explicit scale/selection")
 end
 viewport("DISPLAY_SIZE_CHANGED",720,480)
 viewport("UI_SCALE_CHANGED",640,400)
 viewport("DISPLAY_SIZE_CHANGED",1920,1080)
 assert(w:GetWidth()==standardW and w:GetHeight()==standardH,"large viewport did not restore normal dimensions")
 w.toggleMaximize()
 viewport("DISPLAY_SIZE_CHANGED",720,480)
 w.toggleMaximize()
 assert(w:GetWidth()*w:GetScale()<=720 and w:GetHeight()*w:GetScale()<=480,"restore reintroduced oversized geometry")
 local oldSetScale=w.SetScale
 local calls=0
 w.SetScale=function(self,value) calls=calls+1; oldSetScale(self,value) end
 UIParent:SetSize(1220,780)
 w.scripts.OnEvent(w,"DISPLAY_SIZE_CHANGED");flush()
 assert(calls==1,"new dimensions must fit immediately")
 w.scripts.OnEvent(w,"UI_SCALE_CHANGED");flush()
 w.scripts.OnEvent(w,"DISPLAY_SIZE_CHANGED");flush()
 assert(calls==1,"duplicate viewport events refit unchanged window")
 viewport("DISPLAY_SIZE_CHANGED",1440,860)
 assert(calls==2,"distinct dimensions must still refit")
 print("PASS Journey viewport events refit once per distinct UI size")
end
;(function()
 local q,item,provided=1100,5791,5790
 local previousItem=C_Item.GetItemNameByID
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-7990",1441,34
 maps[1441]={name="Thousand Needles",mapType=3}
 playerSide,playerRace="Alliance",1
 local disabled,complete=false,false
 held,offers,localSlots,info,nativeLog={},{},{},{},0
 C_QuestLog.IsOnQuest=function()return false end
 C_QuestLog.IsQuestFlaggedCompleted=function(id)return id~=q or complete end
 C_QuestLog.IsQuestDisabledForSession=function(id)return id==q and disabled end
 C_Item.GetItemNameByID=function(id)if id==item then return "Henrig Lonebrow's Journal" end return previousItem(id) end
 open();flush()
 assert(j.nextQuest~=q)
 localSlots[1]=provided
 info[1]={isQuestItem=true,questID=q,isActive=false}
 event("BAG_UPDATE_DELAYED")
 assert(j.nextQuest~=q,"provided #5790 cannot start Lonebrow")
 localSlots[1]=item
 info[1]={isQuestItem=true,questID=q,isActive=true}
 event("BAG_UPDATE_DELAYED")
 assert(j.nextQuest~=q,"active item is not a fresh offer")
 info[1]={isQuestItem=true,questID=q,isActive=false}
 event("BAG_UPDATE_DELAYED")
 assert(j.nextQuest==q and j.nextStatus=="pick_up" and guideAction():find("Use Henrig Lonebrow's Journal from your bags",1,true),"verified #5791 must surface in Journey")
 assert(not j.mapNext:IsShown() and not j.trackNext:IsShown(),"carried starter must not make a waypoint")
 disabled=true;event("UNIT_FACTION")
 assert(j.nextQuest~=q)
 disabled,complete=false,true;event("QUEST_LOG_UPDATE")
 assert(j.nextQuest~=q)
 assert(AT.ForeverLevelGuideQuests[q][10][1][2]==provided)
 assert(loadfile("NQT/ForeverVerifiedEndpoints.lua"))("NQT",AT)
 assert(AT.ForeverSupplementalTurnInReferences[q][1][7]=="Falfindel Waywarder")
 assert(pin==navMarker and writes==0 and not openToMap)
 print("PASS Lonebrow #1100 starter #5791 does not conflate #5790, no action writes or altered hand-in")
end)()
