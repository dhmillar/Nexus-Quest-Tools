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
function UnitGUID(unit)if unit=="player" then return guid end end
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

-- Actual Forever 71139 actor/quest relationships and packaged native phase
-- hooks. No coordinate is supplied unless that very recipient is observed.
local LETTER=106
local SONG,OLD=1469,86615
local readyIds,enabled={},true
local questMaps={}
local function open()AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);j=w.batchView;flush()end
local function action()
 for _,font in ipairs(fonts)do
  if font.parent==j and font.point and font.point[1]=="TOPLEFT" and font.point[3]==-79 then return font:GetText() end
 end
 error("missing actual Next Action objective label")
end
maps[1425]={name="The Hinterlands",mapType=3}
maps[1453]={name="Stormwind City",mapType=3}
maps[1432]={name="Loch Modan",mapType=3}
function GetLocale()return "enUS" end
C_QuestLog.GetQuestUiMapID=function(q)return questMaps[q] or 1429 end
C_QuestLog.GetNextWaypointForMap=nil
C_QuestLog.ReadyForTurnIn=function(q)return readyIds[q]==true end
C_QuestLog.GetLogIndexForQuestID=function(q)
 for i,r in ipairs(held)do if r.questID==q then return i end end
end
for _,m in ipairs({"ForeverTownPins","ForeverVerifiedEndpoints","Quests"})do assert(loadfile("NQT/"..m..".lua"))("NQT",AT)end
local calls=0
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual,"hud" end
AT.FocusQuestFromWorldMap=function()calls=calls+1;return true end
C_QuestLog.IsQuestFlaggedCompleted=function(q)
 return q~=A and q~=B and q~=LETTER and q~=SONG and q~=OLD
end
C_QuestLog.IsQuestDisabledForSession=function(q)return not enabled and (q==B or q==SONG) end
local activeOffer,activeNPC,dialog=true,nil,nil
GossipFrame={IsShown=function()return activeOffer==true end}
C_GossipInfo={GetAvailableQuests=function()
 if activeOffer and activeNPC then
    local d=AT.ForeverLevelGuideQuests[activeNPC]
    return {{questID=activeNPC,title=d[9],questLevel=d[2],isIgnored=false,isTrivial=false}}
 end
 return {}
end}
UnitName=function(token)if token=="npc" and activeOffer then return dialog end end
local function checkPlan(plan,waypoint)
 assert(saved()==plan and pin==waypoint and calls==0 and writes==0 and native==manual)
end
local function readOnlyMap(dest)
 openToMap=nil;requests=false
 local count=mapQueries
 button(j.mapNext)
 assert(openToMap==dest and mapQueries-count==49,"Map must inspect the verified ready chart on exactly one explicit refresh")
 openToMap=nil;requests=false
end
local function setReady(q,map,recipient)
 assert(recipient[1]==map and recipient[4]==1)
 readyIds[q]=true
 local rows=offers[map] or {};offers[map]=rows
 rows[#rows+1]={questID=q,mapID=map,x=recipient[2],y=recipient[3],isQuestStart=false,inProgress=false}
 for _,e in ipairs(held)do if e.questID==q then e.isComplete=1 end end
end
local function verifyCandidate(q,map,name)
 for _,p in ipairs(w.result.places)do
  for _,s in ipairs(p.quests)do
   if s.id==q and s.held and s.status=="Turn in" then
    local m,n=AT.GetLevelGuideReadyHandoff(s,w.result.currentMap,w.result)
    if m==map and n==name then return end
   end
  end
 end
 error("known exact phase/recipient was not qualified in the fixture: "..q.." "..name)
end

if os.getenv("NQT_HERE_NOW_HANDIN")~="stormwind" then
 -- Actual Tordrin lesson accepted as Here now while a finished ordinary
 -- saved plan remains active. Another verified ready quest is deliberately
 -- present at the completion event; it must not introduce false ambiguity
 -- about the player's in-session chosen branch.
 map,level=1429,6
 local preserved={uiMapID=1429,position={GetXY=function()return .26,.44 end}}
 pin,native=preserved,manual
 held={real(A,1)}
 open();button(j.start)
 local plan=saved()
 assert(#plan.ids==1 and plan.ids[1]==A)
 held={};event("QUEST_TURNED_IN",A)
 activeNPC,dialog=B,"Tordrin Sternblade"
 event("GOSSIP_SHOW")
 assert(j.nextQuest==B and j.nextStatus=="pick_up" and not row(B))
 held={real(B,false)}
 local tracks={type="object",numRequired=6,numFulfilled=2,finished=false,text="Followed Kobold Tracks: 2/6"}
 objectives={[B]={tracks}}
 activeOffer=false;event("QUEST_ACCEPTED",B)
 assert(j.nextQuest==B and j.nextStatus=="objectives" and action():find("2/6",1,true))
 local finish=assert(AT.ObservedQuestTurnIns[B][1])
 local letter=assert(AT.ObservedQuestTurnIns[LETTER][1])
 assert(finish[5]==240 and finish[7]=="Marshal Dughan" and letter[5]==252 and letter[7]=="Tommy Joe Stonefield")
 tracks.numFulfilled,tracks.finished,tracks.text=6,true,"Followed Kobold Tracks: 6/6"
 event("QUEST_LOG_UPDATE",B)
 assert(j.nextStatus~="turn_in","objective count alone is not authoritative ready-to-turn-in")
 held[2]=real(LETTER,1)
 setReady(B,1429,finish);setReady(LETTER,1429,letter)
 event("QUEST_LOG_UPDATE",B)
 verifyCandidate(B,1429,"Marshal Dughan");verifyCandidate(LETTER,1429,"Tommy Joe Stonefield")
 assert(j.nextQuest==B and j.nextStatus=="turn_in" and action():find("Marshal Dughan",1,true)
     and not action():find("Tordrin",1,true) and getLine():find("Here now:",1,true),
  "the verified accepted #91772 branch disappeared on readiness when #106 was also ready")
 assert(j.mapNext:IsShown() and not j.trackNext:IsShown() and not row(B))
 checkPlan(plan,preserved);readOnlyMap(1429);checkPlan(plan,preserved)
 local stale=j.mapNext.scripts.OnClick
 readyIds[B]=false;held[1].isComplete=false
 stale(j.mapNext,"LeftButton");flush()
 assert(not openToMap and (j.nextQuest~=B or j.nextStatus~="turn_in"))
 setReady(B,1429,finish);event("QUEST_LOG_UPDATE",B)
 assert(j.nextQuest==B and j.nextStatus=="turn_in")
 w.scripts.OnEvent(w,"QUEST_REMOVED",B)
 stale(j.mapNext,"LeftButton");flush()
 -- After a real lagging remove event, the old callback cannot continue
 -- the no-longer-accepted branch, even if the native quest row lingers.
 assert(not openToMap and not (j.heldHandoff and j.heldHandoff.localAccepted))
 held={};readyIds={};offers={};objectives={}
 event("QUEST_LOG_UPDATE")
 AT.ToggleLevelGuide();AT.char={}
 assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
 print("PASS #91772 tracking credits → Marshal Dughan despite another ready quest, authority rollback/removal and pin safety")
end

-- Rhapsody hands out the fragment as a delivery. The test deliberately
-- separates actual local acceptance from the later exact ready signal:
-- neither a basket item nor the original Hinterlands offer proves completion.
guid,map,level="Player-123-5702",1425,44
questMaps[OLD],questMaps[SONG]=1425,1425
local ownPin={uiMapID=1425,position={GetXY=function()return .27,.45 end}}
pin,native=ownPin,manual
activeOffer,activeNPC,dialog=false,nil,nil
held={real(OLD,1)}
open();button(j.start)
local distantPlan=saved()
assert(#distantPlan.ids==1 and distantPlan.ids[1]==OLD)
held={};event("QUEST_TURNED_IN",OLD)
activeOffer,activeNPC,dialog=true,SONG,"Rhapsody Shindigger"
event("GOSSIP_SHOW")
assert(j.nextQuest==SONG and j.nextStatus=="pick_up" and not row(SONG))
held={real(SONG,false)}
local fragment={type="item",itemID=6287,numRequired=1,numFulfilled=0,finished=false,text="Atal'ai Tablet Fragment: 0/1"}
objectives={[SONG]={fragment}}
activeOffer=false;event("QUEST_ACCEPTED",SONG)
assert(j.nextQuest==SONG and j.nextStatus=="objectives")
checkPlan(distantPlan,ownPin)
local recipient=assert(AT.ForeverSupplementalTurnInReferences[SONG][1])
assert(recipient[5]==5384 and recipient[7]=="Brohann Caskbelly")
fragment.numFulfilled,fragment.finished=1,true
questMaps[SONG]=1453
held[2]=real(LETTER,1)
setReady(SONG,1453,recipient);setReady(LETTER,1429,AT.ObservedQuestTurnIns[LETTER][1])
event("QUEST_LOG_UPDATE",SONG)
verifyCandidate(SONG,1453,"Brohann Caskbelly");verifyCandidate(LETTER,1429,"Tommy Joe Stonefield")
assert(j.nextQuest==SONG and j.nextStatus=="turn_in" and getLine():find("Next area:",1,true)
 and action():find("Brohann Caskbelly in Stormwind City",1,true) and not row(SONG),
 "the accepted Hinterlands delivery loses its independently verified Stormwind hand-in")
readOnlyMap(1453);checkPlan(distantPlan,ownPin)
map=1432;event("ZONE_CHANGED_NEW_AREA")
assert(j.nextQuest~=SONG and not (j.heldHandoff and j.heldHandoff.localAccepted),
 "unrelated intermediate chart should not advertise this hand-in as the active local step")
map=1453;event("ZONE_CHANGED_NEW_AREA")
assert(j.nextQuest==SONG and j.nextStatus=="turn_in" and getLine():find("Here now:",1,true))
readOnlyMap(1453);checkPlan(distantPlan,ownPin)
-- Now the final chart alone cannot keep the actual finish information valid
-- without real authority: disable the exact quest before a refresher.
enabled=false;local stale=j.mapNext.scripts.OnClick
stale(j.mapNext,"LeftButton");flush()
assert(not openToMap and not (j.heldHandoff and j.heldHandoff.localAccepted))
enabled=true;event("QUEST_LOG_UPDATE",SONG)
assert(j.nextQuest==SONG and j.nextStatus=="turn_in")
held={};event("QUEST_TURNED_IN",SONG)
assert(j.nextQuest~=SONG and not (j.heldHandoff and j.heldHandoff.localAccepted))
checkPlan(distantPlan,ownPin)
print("PASS #1469 verified Hinterlands→Stormwind door-to-door passive hand-in, transit scope, stale refusal and complete retirement")

-- A finished ordinary plan can discover independently held deliveries.
-- Two remote destinations are ambiguous. Entering one destination makes
-- precisely one hand-in local; no refresh should acquire native tracking.
AT.ToggleLevelGuide();AT.char={}
guid,map,level="Player-123-5703",1425,44
activeOffer,activeNPC,dialog=false,nil,nil
held={real(OLD,1)}
open();button(j.start)
local secondPlan=saved()
held={};event("QUEST_TURNED_IN",OLD)
held={real(SONG,1),real(LETTER,1)}
questMaps[SONG],questMaps[LETTER]=1453,1429
map=1432;event("ZONE_CHANGED_NEW_AREA")
assert(not j.heldHandoff,"unrelated chart must not pick one of two distant hand-ins")
map=1453;event("ZONE_CHANGED_NEW_AREA")
assert(j.heldHandoff and j.heldHandoff.quest.id==SONG and j.heldHandoff.map==1453,
 "a distant ready delivery must not suppress the only verified local hand-in")
checkPlan(secondPlan,ownPin)
print("PASS Journey recommends sole local hand-in ahead of remote deliveries without changing native tracking")

-- Two independent recipients on the same chart: no tie is broken by
-- hashtable order, and a third verified remote hand-in cannot override them.
held[#held+1]=real(B,1);questMaps[B]=1429
setReady(B,1429,AT.ObservedQuestTurnIns[B][1])
map=1429;event("ZONE_CHANGED_NEW_AREA")
verifyCandidate(B,1429,"Marshal Dughan");verifyCandidate(LETTER,1429,"Tommy Joe Stonefield")
assert(not j.heldHandoff,"equally local candidates must not receive an arbitrary winner")
assert(j.readyChoices and #j.readyChoices==2 and row(B) and row(LETTER) and row(B).map:IsShown(),
 "two verified local ready quests require a chooser, not a forced rebuild of the completed saved Journey")
assert(getLine():find("choose a quest",1,true))
for _,choice in ipairs({B,LETTER}) do
 openToMap=nil;requests=false
 button(assert(row(choice)).map)
 assert(openToMap==1429 and saved()==secondPlan and j.readyChoices and #j.readyChoices==2)
 checkPlan(secondPlan,ownPin)
end
openToMap=nil;requests=false
checkPlan(secondPlan,ownPin)
do
 local localWork=60 -- Kobold Candles, genuinely held Elwynn objective
 local previous=C_QuestLog.IsQuestFlaggedCompleted
 C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==localWork then return false end;return previous(q) end
 held[#held+1]=real(localWork,false);questMaps[localWork]=1429
 event("QUEST_LOG_UPDATE",localWork)
 assert(not j.readyChoices and j.start:IsShown() and getLine():find("New local quests found",1,true),
  "an independently held unfinished objective must keep its normal Rebuild path")
 held[#held]=nil;event("QUEST_LOG_UPDATE",localWork)
 C_QuestLog.IsQuestFlaggedCompleted=previous
 assert(j.readyChoices and #j.readyChoices==2 and saved()==secondPlan and writes==0)
end
local dughan=AT.ObservedQuestTurnIns[B][1]
local tommy=AT.ObservedQuestTurnIns[LETTER][1]
local px,py=dughan[2],dughan[3]
C_Map.GetPlayerMapPosition=function(m)if m==1429 then return {GetXY=function()return px,py end} end end
event("QUEST_LOG_UPDATE")
assert(j.heldHandoff and j.heldHandoff.quest.id==B,
 "two verified local hand-ins hid the nearest known recipient")
-- Walking in the same subzone emits no quest or zone event. The existing
-- exact endpoint census stays intact while the recommendation follows XY.
local tick=assert(j.scripts.OnUpdate,"Journey has no live nearest hand-in update within one subzone")
local beforeMotion=mapQueries
px,py=tommy[2],tommy[3]
tick(j,.3)
assert(j.heldHandoff.quest.id==B and mapQueries==beforeMotion)
tick(j,.8)
assert(j.heldHandoff and j.heldHandoff.quest.id==LETTER and mapQueries==beforeMotion,
 "walking left the old hand-in or rebuilt the quest census")
checkPlan(secondPlan,ownPin)
px,py=(dughan[2]+tommy[2])/2,(dughan[3]+tommy[3])/2
tick(j,1)
assert(not j.heldHandoff and mapQueries==beforeMotion,"same-chart tie must never select an arbitrary winner")
px,py=dughan[2],dughan[3]
tick(j,1)
assert(j.heldHandoff and j.heldHandoff.quest.id==B and mapQueries==beforeMotion)
w:Hide()
px,py=tommy[2],tommy[3]
tick(j,1)
assert(j.heldHandoff.quest.id==B and mapQueries==beforeMotion,"hidden Journey updates its hand-in")
w:Show()
px,py=dughan[2],dughan[3]
-- Crossing Goldshire's subzone boundary does not change the Elwynn
-- chart or quest log; the recommendation must still follow the player.
px,py=tommy[2],tommy[3];event("ZONE_CHANGED")
assert(j.heldHandoff and j.heldHandoff.quest.id==LETTER,
 "same-zone travel left Journey recommending its old nearest recipient")
px,py=dughan[2],dughan[3];event("ZONE_CHANGED_INDOORS")
assert(j.heldHandoff and j.heldHandoff.quest.id==B,
 "entering a building left Journey recommending its old nearest recipient")
checkPlan(secondPlan,ownPin)
checkPlan(secondPlan,ownPin)
px,py=tommy[2],tommy[3]
button(j.mapNext)
assert(not openToMap and not requests and j.heldHandoff.quest.id==LETTER,
 "clicking stale nearest recipient should refresh, not open its old map")
readOnlyMap(1429);checkPlan(secondPlan,ownPin)
px,py=(dughan[2]+tommy[2])/2,(dughan[3]+tommy[3])/2
event("QUEST_LOG_UPDATE")
assert(not j.heldHandoff,"indistinguishable distances must not be broken arbitrarily")
local originalReadyHandoff=AT.GetLevelGuideReadyHandoff
AT.GetLevelGuideReadyHandoff=function(q,map,snapshot)
 local m,n,x,y=originalReadyHandoff(q,map,snapshot)
 if q.id==LETTER then return m,n end -- verified chart without verified XY
 return m,n,x,y
end
px,py=dughan[2],dughan[3];event("QUEST_LOG_UPDATE")
assert(not j.heldHandoff,"a known recipient cannot beat another with unknown distance")
AT.GetLevelGuideReadyHandoff=originalReadyHandoff
C_Map.GetPlayerMapPosition=nil
print("PASS nearest fully mapped local hand-in selected without changing tracking or arbitrarily breaking ties")
-- Once only the remote delivery remains, preserve the previous ability to
-- direct the player to its destination chart even with no nearby hand-in.
map=1432;held={real(SONG,1)}
event("ZONE_CHANGED_NEW_AREA")
assert(j.heldHandoff and j.heldHandoff.quest.id==SONG and j.heldHandoff.map==1453,
 "a sole verified remote hand-in remains useful when no local delivery exists")
checkPlan(secondPlan,ownPin)
print("PASS Journey rejects ambiguous same-chart deliveries and keeps a sole verified remote delivery")

-- A passive distant ready hand-in should not crowd out newly discovered
-- live work on the player's current chart. A pre-event click is stale.
local LOCAL_LOCH=217
local completion=C_QuestLog.IsQuestFlaggedCompleted
C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==LOCAL_LOCH then return false end;return completion(q) end
questMaps[LOCAL_LOCH]=1432
C_QuestLog.GetNextWaypointForMap=function(q,m)if q==LOCAL_LOCH and m==1432 then return .34,.49 end end
held[2]=real(LOCAL_LOCH,false)
openToMap=nil;requests=false
button(j.mapNext)
assert(not openToMap and not requests and not j.heldHandoff,
 "verified local work was crowded out by a stale distant hand-in")
assert(getLine():find("New local quests found",1,true) and j.start:IsShown())
checkPlan(secondPlan,ownPin)
held[2]=nil;event("QUEST_LOG_UPDATE")
assert(j.heldHandoff and j.heldHandoff.quest.id==SONG and j.heldHandoff.map==1453)
checkPlan(secondPlan,ownPin)
print("PASS ready remote hand-in yields to new verified local work and resumes when local work disappears")

-- A captured ordinary Journey map click can arrive before the next redraw.
held={real(B,1)};questMaps[B]=1429;map=1429
event("ZONE_CHANGED_NEW_AREA")
local b
for _,p in ipairs(w.result.places)do
 for _,q in ipairs(p.quests)do if q.id==B and q.held then b=q end end
end
assert(b and AT.ViewLevelGuideJourneyStep(b,"turn_in")==true)
openToMap=nil;requests=false
enabled=false -- native session block changes before the normal redraw
assert(AT.ViewLevelGuideJourneyStep(b,"turn_in")~=true and not openToMap,
 "a stale Journey Map action opened a now session-disabled quest")
enabled=true
assert(AT.ViewLevelGuideJourneyStep(b,"turn_in")==true and openToMap==1429)
openToMap=nil;requests=false;checkPlan(secondPlan,ownPin)
print("PASS stale Journey Map refuses a disabled quest until the client unblocks it")


-- Best Areas uses direct endpoint distance as a ranking hint only.
do
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-6871",1429,26
 held={real(B,1),real(LETTER,1)}
 questMaps[B],questMaps[LETTER]=1429,1429
 rewards[B],rewards[LETTER]=2500,2500
 C_QuestLog.IsQuestTrivial=function() return false end
 C_QuestLog.IsQuestFlaggedCompleted=function() return false end
 C_QuestLog.GetNextWaypointForMap=nil
 C_Map.GetPlayerMapPosition=function(m) if m==1429 then return {GetXY=function()return px,py end} end end
 px,py=tommy[2],tommy[3]
 local kept=pin
 open();flush()
 button(j.strategy);button(j.bestAreas)
 local function area()
  for _,a in ipairs(j.areaPicker.rows)do
   if a:IsShown() and a.item and a.item.id=="zone:1429" then return a end
  end
 end
 local function top()
  for _,a in ipairs(j.areaPicker.rows)do
   if a:IsShown() and a.item and (a.item.id==B or a.item.id==LETTER) then return a.item end
  end
 end
 local a=assert(area())
 assert(a.item.verified==5000 and a.item.counts.turn_in==2)
 button(a.preview)
 assert(top() and top().id==LETTER and not top().route,"equal XP ready steps ignore the nearer verified Tommy Joe hand-in")
 px,py=dughan[2],dughan[3]
 event("QUEST_LOG_UPDATE")
 assert(top() and top().id==B and not top().route and not AT.char.levelGuideBatchPilotRecords,
  "updated current evidence fails to prefer the exact nearer Marshal Dughan or wrote a plan")
 assert(pin==kept and writes==0)
 print("PASS local turn-in proximity breaks equal XP order without fabricating a route or changing the verified reward")
end
-- Native quest history may still be loading at login. This is a genuinely
-- held non-repeatable, verified ready quest, not an inferred past completion.
do
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-6872",1453,44
 activeOffer,activeNPC,dialog=false,nil,nil
 C_QuestLog.GetAllCompletedQuestIDs=function()end
 GetQuestsCompleted=nil
 IsQuestFlaggedCompleted=nil
 C_QuestLog.IsQuestFlaggedCompleted=function()end
 C_QuestLog.IsRepeatableQuest=function(q)if q==SONG then return false end end
 held={real(SONG,1)}
 local handIn=assert(AT.ForeverSupplementalTurnInReferences[SONG][1])
 setReady(SONG,1453,handIn);questMaps[SONG]=1453
 local previous=assert(AT.GuidedBatchModel.Create(guid,"Stormwind",map,{OLD},false,"balanced"))
 AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(previous))}
 local kept=pin
 open();flush();button(j.resume)
 local plan=saved()
 verifyCandidate(SONG,1453,"Brohann Caskbelly")
 assert(not w.result.historyLoaded and w.result.completed[SONG]==nil)
 assert(j.heldHandoff and j.heldHandoff.quest.id==SONG and j.mapNext:IsShown(),
  "cold completion history hid the exact native ready Stormwind hand-in from the saved Journey")
 readOnlyMap(1453);checkPlan(plan,kept)
 C_QuestLog.IsRepeatableQuest=function()return true end;event("QUEST_LOG_UPDATE")
 assert(not j.heldHandoff,"unknown history must not shortcut repeatable hand-ins")
 C_QuestLog.IsRepeatableQuest=function()return false end
 readyIds[SONG]=false;event("QUEST_LOG_UPDATE")
 assert(not j.heldHandoff,"an old row marker cannot replace positive native readiness during cold history")
 readyIds[SONG]=true;event("QUEST_LOG_UPDATE")
 assert(j.heldHandoff and j.heldHandoff.quest.id==SONG)
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end;event("QUEST_LOG_UPDATE")
 assert(j.heldHandoff and j.heldHandoff.quest.id==SONG)
 -- The explicit event wins even if the native ready row has not cleared.
 event("QUEST_TURNED_IN",SONG)
 assert(not j.heldHandoff and not j.mapNext:IsShown())
 checkPlan(plan,kept)
 print("PASS verified Stormwind hand-in survives cold history, not repeatable/stale ready or confirmed turn-in")
end

-- #2937's accepted chart and its actual outdoor objective chart differ.
for _,scenario in ipairs({"open","closed","departed","localized","wrong-native-id","wrong-guid-type","no-localized-guid"}) do
 AT.ToggleLevelGuide();AT.char={}
 local SHADRA,PRIOR,DUROTAR,HINTERLANDS=2937,790,1411,1425
 guid,map,level="Player-123-7211",DUROTAR,53
 maps[DUROTAR]={name="Durotar",mapType=3};maps[1424]={name="Hillsbrad Foothills",mapType=3}
 UnitFactionGroup=function()return "Horde" end
 UnitRace=function()return "Troll","Troll",8 end
 UnitClass=function()return "Hunter","HUNTER",3 end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=SHADRA end
 C_QuestLog.GetAllCompletedQuestIDs=function()return {PRIOR} end
 local hasPoint=false
 C_QuestLog.GetQuestUiMapID=function(q)if q==SHADRA then return HINTERLANDS end end
 C_QuestLog.GetNextWaypointForMap=function(q,m)
  if q==SHADRA and m==HINTERLANDS and hasPoint then return .37,.72 end
 end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.ReadyForTurnIn=function()return false end
 local originalPin={uiMapID=DUROTAR,position={GetXY=function()return .27,.45 end}}
 pin,native=originalPin,manual;held,offers,objectives={},{},{}
 local s=assert(AT.GuidedBatchModel.Create(guid,"shadra-saved",DUROTAR,{PRIOR},false,"balanced"))
 AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(s))}
 activeOffer,activeNPC,dialog=false,nil,nil
 open()
 if j.resume:IsShown() then button(j.resume) end
 local plan=saved()
 local previousLocale,previousGUID=GetLocale,UnitGUID
 if scenario=="localized" or scenario=="wrong-native-id" or scenario=="wrong-guid-type" then
  local npcID=scenario=="localized" and 3188 or 3142 -- Gadrin vs ordinary Orgnil entity
  UnitGUID=function(unit)
   if unit=="npc" then
    return scenario=="wrong-guid-type" and "Player-123-FFFF" or "Creature-0-1-0-0-"..npcID.."-000001"
   end
   return previousGUID(unit)
  end
 end
 local localized=scenario=="localized" or scenario=="no-localized-guid"
 if localized then GetLocale=function()return "deDE" end end
 local name=localized and "Lokalisierter Gadrin" or "Master Gadrin"
 activeOffer,activeNPC,dialog=true,SHADRA,name;event("GOSSIP_SHOW")
 assert(j.nextQuest==SHADRA and j.nextStatus=="pick_up","verified Master Gadrin continuation is missing")
 if scenario=="closed" or scenario=="departed" then
  assert(j.mapNext:IsShown())
  openToMap=nil;button(j.mapNext)
  assert(openToMap==DUROTAR,"Map must really open verified Gadrin pickup before the Guide is closed")
  AT.ToggleLevelGuide()
  assert(not w:IsShown())
  openToMap=nil;requests=false
  if scenario=="departed" then
   map=1432;event("ZONE_CHANGED_NEW_AREA")
   map=DUROTAR;event("ZONE_CHANGED_NEW_AREA")
  end
 end
 held={real(SHADRA,false)}
 objectives[SHADRA]={{type="item",itemID=9324,numRequired=1,numFulfilled=0,finished=false,text="Shadra's Venom: 0/1"}}
 activeOffer=false;event("QUEST_ACCEPTED",SHADRA)
 if scenario=="closed" or scenario=="departed" then
  assert(not openToMap and not requests,"native acceptance cannot open a map")
  open()
 end
 map=1432;event("ZONE_CHANGED_NEW_AREA")
 assert(not j.localHeldPreview,"unrelated intermediate chart must not adopt Shadra")
 map=HINTERLANDS;event("ZONE_CHANGED_NEW_AREA")
 assert(not j.localHeldPreview,"an authored zone without fresh local objective proof must not adopt Shadra")
 hasPoint=true;objectives[SHADRA][1].itemID=6287;event("QUEST_LOG_UPDATE")
 assert(not j.localHeldPreview,"only the exact venom objective can restore this action")
 objectives[SHADRA][1].itemID=9324;event("QUEST_LOG_UPDATE")
 if scenario=="departed" or scenario=="wrong-native-id" or scenario=="wrong-guid-type" or scenario=="no-localized-guid" then
  assert(not j.localHeldPreview and not openToMap,"leaving the pickup chart or presenting a different native actor must not authorize cross-chart proof")
 else
 assert(j.localHeldPreview and j.nextQuest==SHADRA and j.nextStatus=="objectives","verified accepted Shadra did not resume at her live Hinterlands objective")
 assert(action():find("Shadra's Venom",1,true))
 assert(j.mapNext:IsShown() and not j.trackNext:IsShown())
 openToMap=nil;button(j.mapNext)
 assert(openToMap==HINTERLANDS)
 hasPoint=false;openToMap=nil;button(j.mapNext)
 assert(not openToMap and not j.localHeldPreview)
 end
 checkPlan(plan,originalPin)
 held={};event("QUEST_REMOVED",SHADRA);assert(not j.localHeldPreview)
 checkPlan(plan,originalPin)
 GetLocale,UnitGUID=previousLocale,previousGUID
 print("PASS exact Gadrin acceptance case: "..scenario.."; only proven incomplete Shadra objective, saved plan and waypoint retained")
end

-- #91548 Vek'zol requires the Heart in the Blasted Lands, not where Zevrost offers the quest.
do
 AT.ToggleLevelGuide();AT.char={}
 local VEKZOL,PRIOR,ORGRIMMAR,BLASTED=91548,91547,1454,1419
 guid,map,level="Player-123-7221",ORGRIMMAR,50
 maps[ORGRIMMAR]={name="Orgrimmar",mapType=3};maps[BLASTED]={name="Blasted Lands",mapType=3}
 UnitFactionGroup=function()return "Horde" end
 UnitRace=function()return "Scourge","Scourge",5 end
 UnitClass=function()return "Warlock","WARLOCK",9 end
 local done=false
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=VEKZOL and (q~=PRIOR or done) end
 C_QuestLog.GetAllCompletedQuestIDs=function()return done and {PRIOR} or {} end
 local point=false
 C_QuestLog.GetQuestUiMapID=function(q)if q==VEKZOL then return BLASTED elseif q==PRIOR then return ORGRIMMAR end end
 C_QuestLog.GetNextWaypointForMap=function(q,m)
  if q==VEKZOL and m==BLASTED and point then return .395,.338 end
 end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.ReadyForTurnIn=function(q)return q==PRIOR and not done end
 local keep={uiMapID=ORGRIMMAR,position={GetXY=function()return .31,.55 end}}
 pin,native=keep,manual;held,offers,objectives={real(PRIOR,1)},{},{}
 local existing=assert(AT.GuidedBatchModel.Create(guid,"vekzol-saved",ORGRIMMAR,{PRIOR},false,"balanced"))
 AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(existing))}
 activeOffer,activeNPC,dialog=false,nil,nil
 open()
 if j.resume:IsShown() then button(j.resume) end
 local plan=saved()
 held={};done=true;event("QUEST_TURNED_IN",PRIOR)
 local earlierGUID,earlierLocale=UnitGUID,GetLocale
 UnitGUID=function(unit)
  if unit=="npc" then return "Creature-0-1-0-0-3326-000002" end
  return earlierGUID(unit)
 end
 GetLocale=function()return "deDE" end
 local localizedActor="Lokalisierter Zevrost" -- simulated UI text; actor proof is native creature ID
 activeOffer,activeNPC,dialog=true,VEKZOL,localizedActor;event("GOSSIP_SHOW")
 assert(j.nextQuest==VEKZOL and j.nextStatus=="pick_up" and j.nextRecord.journeyLiveOfferActor==localizedActor,
  "verified Zevrost offer is missing")
 held={real(VEKZOL,false)}
 objectives[VEKZOL]={{type="item",itemID=246780,numRequired=1,numFulfilled=0,finished=false,text="Heart of Vek'zol: 0/1"}}
 activeOffer=false;event("QUEST_ACCEPTED",VEKZOL)
 map=1432;event("ZONE_CHANGED_NEW_AREA")
 assert(not j.localHeldPreview,"unrelated transit chart must not adopt Vek'zol")
 map=BLASTED;event("ZONE_CHANGED_NEW_AREA")
 assert(not j.localHeldPreview,"the named zone alone does not prove the Vek'zol objective")
 point=true;objectives[VEKZOL][1].itemID=246770;event("QUEST_LOG_UPDATE")
 assert(not j.localHeldPreview,"the precursor Tome is not the required Heart")
 objectives[VEKZOL][1].itemID=246780;event("QUEST_LOG_UPDATE")
 assert(j.localHeldPreview and j.nextQuest==VEKZOL and j.nextStatus=="objectives","verified accepted Vek'zol did not resume at the live Heart objective")
 assert(action():find("Heart of Vek'zol",1,true) and j.mapNext:IsShown() and not j.trackNext:IsShown())
 openToMap=nil;button(j.mapNext);assert(openToMap==BLASTED)
 checkPlan(plan,keep)
 local priorGUID=guid;guid="Player-123-7222";event("PLAYER_ENTERING_WORLD")
 assert(not j.localHeldPreview,"a different character inherited the off-plan Vek'zol continuation")
 guid=priorGUID;event("PLAYER_ENTERING_WORLD")
 assert(not j.localHeldPreview and saved()==plan and pin==keep and writes==0)
 UnitGUID,GetLocale=earlierGUID,earlierLocale
 print("PASS exact Zevrost acceptance follows only the verified incomplete Heart objective and never another character")
end



-- Two independently witnessed Master Gadrin offers for Echo Isles. A live
-- session disable can precede the next quest-log census.
do
 AT.ToggleLevelGuide();AT.char={}
 local FIRST,SECOND,PRIOR,DUROTAR=808,826,790,1411
 guid,map,level="Player-123-7531",DUROTAR,10
 maps[DUROTAR]={name="Durotar",mapType=3}
 UnitFactionGroup=function()return "Horde" end
 UnitRace=function()return "Troll","Troll",8 end
 UnitClass=function()return "Hunter","HUNTER",3 end
 C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=FIRST and q~=SECOND end
 C_QuestLog.GetAllCompletedQuestIDs=function()return {PRIOR} end
 C_QuestLog.GetQuestUiMapID=function()return DUROTAR end
 C_QuestLog.ReadyForTurnIn=function()return false end
 local disabled={}
 C_QuestLog.IsQuestDisabledForSession=function(q)return disabled[q]==true end
 local ownPin={uiMapID=DUROTAR,position={GetXY=function()return .27,.45 end}}
 pin,native=ownPin,manual;held,offers,objectives={},{},{}
 local s=assert(AT.GuidedBatchModel.Create(guid,"gadrin-choices",DUROTAR,{PRIOR},false,"balanced"))
 AT.char.levelGuideBatchPilotRecords={[guid]=assert(AT.GuidedBatchModel.Save(s))}
 activeOffer,activeNPC,dialog=false,nil,nil
 open()
 if j.resume:IsShown() then button(j.resume) end
 local plan=saved()
 activeOffer,dialog=true,"Master Gadrin"
 C_GossipInfo.GetAvailableQuests=function()
  local rows={}
  if activeOffer then
   for _,q in ipairs({FIRST,SECOND}) do
    local d=assert(AT.ForeverLevelGuideQuests[q])
    rows[#rows+1]={questID=q,title=d[9],questLevel=d[2],isIgnored=false,isTrivial=false}
   end
  end
  return rows
 end
 event("GOSSIP_SHOW")
 local initial=j.nextQuest
 assert((initial==FIRST or initial==SECOND) and j.localOfferKind=="npc" and j.mapNext:IsShown(),
  "two real Gadrin offers must establish an initial Journey recommendation")
 local alternate=initial==FIRST and SECOND or FIRST
 local seen={}
 for _,p in ipairs(w.result.places) do
  for _,q in ipairs(p.quests) do
   if q.journeyLiveOfferActor=="Master Gadrin" and q.status=="Pick up" then seen[q.id]=true end
  end
 end
 assert(seen[FIRST] and seen[SECOND],"fixture must independently prove both live NPC offers")
 local scans=mapQueries
 disabled[initial]=true
 event("SUPER_TRACKING_CHANGED")
 assert(mapQueries==scans,"the fallback must use exact current eligibility without rescanning the entire atlas")
 assert(j.nextQuest==alternate and j.nextStatus=="pick_up" and j.mapNext:IsShown(),
  "first local offer becoming disabled stranded another independently verified Gadrin pickup")
 openToMap=nil;requests=false
 button(j.mapNext)
 assert(openToMap==DUROTAR,"only the explicitly clicked alternate should open its verified map")
 openToMap=nil;requests=false
 disabled[alternate]=true;event("SUPER_TRACKING_CHANGED")
 assert(not j.nextQuest and not j.mapNext:IsShown(),"disabled choices cannot remain actionable")
 disabled[initial]=nil;event("QUEST_LOG_UPDATE")
 assert(j.nextQuest==initial and j.mapNext:IsShown(),"a freshly restored real offer must regain the action")
 checkPlan(plan,ownPin)
 print("PASS alternate exact Master Gadrin pickups survive session eligibility changes without an extra atlas scan, with no automatic tracking")
end
