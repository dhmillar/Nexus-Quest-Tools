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
 assert(loadfile(s=="LevelGuide" and os.getenv("NQT_GUIDE_UNDER_TEST") or "NQT/"..s..".lua"))("NQT",AT)
end

-- Real dungeon quests and named outdoor hand-ins. The native XP amounts
-- below are fixture values for different character levels, not DB samples.
local ZUL,DEF=2991,166
local MESH=50002 -- native fixture dungeon-map token, not a claimed in-game ID
local OPENED=224
maps[MESH]={name="The Deadmines",mapType=4,parentMapID=1436}
maps[1419]={name="Blasted Lands",mapType=3}
maps[1436]={name="Westfall",mapType=3}
maps[1432]={name="Loch Modan",mapType=3}
C_Map.GetMapChildrenInfo=function(i,kind)
 if kind==4 and i==1414 then return {{name="Zul'Farrak",mapID=SIM_ZF_MAP}} end
 if kind==4 and i==1415 then return {{name="The Deadmines",mapID=MESH}} end
 return {}
end
function GetLocale()return "enUS"end
local flags,blocked,trivial={},{},{}
C_QuestLog.IsQuestFlaggedCompleted=function(q)return flags[q]==true end
C_QuestLog.IsQuestDisabledForSession=function(q)return blocked[q]==true end
C_QuestLog.IsQuestTrivial=function(q)return trivial[q] end
C_QuestLog.GetQuestUiMapID=function(q)
 if q==ZUL or q==3527 or q==2768 then return SIM_ZF_MAP end
 if q==DEF then return MESH end
end
C_QuestLog.GetNextWaypointForMap=nil
C_QuestLog.GetLogIndexForQuestID=function(q)
 for i,r in ipairs(held)do if r.questID==q then return i end end
end
C_QuestLog.ReadyForTurnIn=function(q)
 for _,r in ipairs(held)do if r.questID==q then return r.isComplete==1 end end
 return false
end
C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
for _,s in ipairs({"ForeverTownPins","ForeverVerifiedEndpoints","Quests"})do
 assert(loadfile(s=="LevelGuide" and os.getenv("NQT_GUIDE_UNDER_TEST") or "NQT/"..s..".lua"))("NQT",AT)
end
AT.GetQuestHUDManualFocus=function()return OPENED end
AT.GetWalkingNavigationID=function()return OPENED,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1;return true end
WorldMapFrame.GetMapID=function()return openToMap end
local function entry(q,b)
 local d=assert(AT.ForeverLevelGuideQuests[q])
 return {questID=q,title=d[9],level=d[2],isComplete=b and 1 or false}
end
local function case(data)
 local q,from,to,home,dungeon,recipient,questXP=data[1],data[2],data[3],data[4],data[5],data[6],data[7]
 level,map=from,home
 guid="Player-123-572"..tostring(q)
 held={entry(q,true)};offers,objectives,rewards,flags,trivial={},{},{},{},{}
 rewards[q]=questXP+120;trivial[q]=false
 local item=assert(AT.ForeverLevelGuideQuests[q][10][1][2])
 assert(item==(q==ZUL and 9471 or 3637))
 objectives[q]={{type="item",itemID=item,numRequired=1,numFulfilled=1,finished=true,text="Complete: 1/1"}}
 assert(recipient[1]==home and recipient[4]==1 and recipient[7]~="")
 local pinRow={questID=q,mapID=home,x=recipient[2],y=recipient[3],isQuestStart=false,inProgress=false}
 offers[home]={pinRow}
 if q==ZUL then
  local PENDING,OFFER=3527,2768
  held[2]=entry(PENDING,false)
  objectives[PENDING]={{type="item",itemID=10660,numRequired=1,numFulfilled=0,finished=false},
   {type="item",itemID=10661,numRequired=1,numFulfilled=0,finished=false}}
  rewards[PENDING],rewards[OFFER]=2600,1850
  trivial[PENDING],trivial[OFFER]=false,false
  local g=assert(AT.LevelGuideQuestGivers[OFFER][1])
  assert(g[1]==1446 and g[6]=="Chief Engineer Bilgewhizzle")
  offers[g[1]]={{questID=OFFER,mapID=g[1],startMapID=g[1],x=g[2],y=g[3],isQuestStart=true,questGiverName=g[6]}}
 end
 local userPin={uiMapID=home,position={GetXY=function()return .53,.55 end}}
 pin,native=userPin,OPENED
 openToMap=nil;requests=false
 AT.ToggleLevelGuide();flush()
 local w=assert(env.NQTLevelGuide)
 local f=w.batchView
 local function event(e,a)
  assert(w.events[e]);w.scripts.OnEvent(w,e,a);flush()
 end
 local function click(b)
  assert(b and b:IsShown() and b.scripts.OnClick,"missing visible control")
  b.scripts.OnClick(b,"LeftButton")
 end
 local function go(name)
  for _,s in ipairs(frames)do
   if s.parent==f.areaPicker and s.caption and s.caption:GetText()==name and s:IsShown() then return click(s)end
  end
  error("missing forecast control "..name)
 end
 local function area()
  for _,s in ipairs(f.areaPicker.rows)do
   if s:IsShown() and s.item and s.item.kind=="dungeon" and s.item.name==dungeon then return s end
  end
 end
 local function ranked(qid)
  for _,s in ipairs(f.areaPicker.rows)do
   if s:IsShown() and s.item and s.item.id==qid then return s end
  end
 end
 local function actualRecord()
  for _,p in ipairs(w.result.places)do
   if p.kind=="dungeon" and p.name==dungeon then
    for _,quest in ipairs(p.quests)do if quest.id==q then return quest,p end end
   end
  end
  error("native held dungeon record missing")
 end
 local function assertNoWrites()
  assert(pin==userPin and native==OPENED and writes==0 and AT.char.levelGuideBatchPilotRecords==nil)
 end
 click(f.dungeon);click(f.bestAreas)
 local original,place=actualRecord()
 assert(place.hi==from and original.fits and original.status=="Turn in")
 local start=assert(area())
 assert(start.item.counts.turn_in==1,"fixture did not have a real in-range ready quest")
 if q==ZUL then assert(start.item.counts.objective==1 and start.item.counts.pick_up==1,
  "the normal in-band comparator must actually include legitimate unfinished and offered work") end
 click(start.preview)
 assert(ranked(q) and ranked(q).map:IsShown() and ranked(q).chart==home)
 local baseline=mapQueries
 event("QUEST_LOG_UPDATE")
 local ordinaryScan=mapQueries-baseline
 local scanned=mapQueries
 rewards[q],level=questXP,to
 event("PLAYER_LEVEL_UP",to)
 assert(ordinaryScan>0 and ordinaryScan<60 and mapQueries-scanned==ordinaryScan,
  "crossing the recommendation band must cause one ordinary coalesced scan")
 local ready,actual=actualRecord()
 assert(not ready.fits and actual.hi==from and ready.status=="Turn in" and ready.exactXP==questXP
  and ready.journeyTurnInMap==home and ready.journeyTurnInActor==recipient[7])
 local kept=assert(ranked(q),"over-band ready hand-in is lost although the current native client verifies location, XP and readiness")
 assert(kept.item.action=="turn_in" and kept.item.xp==questXP and kept.item.xpConfidence=="verified"
  and kept.map:IsShown() and kept.chart==home)
 if q==ZUL then assert(not ranked(3527) and not ranked(2768),
  "above-band unfinished dungeon work or a new offer must not ride the hand-in exception") end
 assertNoWrites()
 click(kept.map)
 assert(openToMap==home)
 openToMap=nil;requests=false
 go("All areas")
 local after=assert(area()).item
 assert(after.verified==questXP and after.counts.turn_in==1 and after.counts.objective==0 and after.counts.pick_up==0)
 for _,s in ipairs(f.areaPicker.rows)do
  if s:IsShown() and s.item and s.item.kind=="zone" then
   for _,r in ipairs(s.item.rows or {})do assert(r.id~=q,"the outdoor area may not double-count that dungeon XP") end
  end
 end
 click(assert(area()).preview)
 -- A missing native nontrivial answer must not be silently supplied by
 -- a heuristic. Neither an estimate nor a cached native XP admits it.
 trivial[q]=nil;event("QUEST_LOG_UPDATE");assert(not ranked(q))
 trivial[q]=true;event("QUEST_LOG_UPDATE");assert(not ranked(q))
 trivial[q]=false;rewards[q]=0;event("QUEST_LOG_UPDATE");assert(not ranked(q))
 rewards[q]=questXP;event("QUEST_LOG_UPDATE");assert(ranked(q))
 blocked[q]=true;event("QUEST_LOG_UPDATE");assert(not ranked(q))
 blocked[q]=nil;event("QUEST_LOG_UPDATE");assert(ranked(q))
 map=1432;event("ZONE_CHANGED_NEW_AREA");assert(not ranked(q))
 map=home;event("ZONE_CHANGED_NEW_AREA");assert(ranked(q))
 go("Journey");click(f.dungeon);click(f.bestAreas)
 assert(not ranked(q) and not area(),"out-of-band hand-ins must not defeat explicit dungeon opt-out")
 go("Journey");click(f.dungeon);click(f.bestAreas)
 assert(ranked(q) or area())
 held={};flags[q]=true;event("QUEST_TURNED_IN",q)
 assert(not ranked(q) and not area(),"completed work cannot reappear after the real turn-in")
 assertNoWrites()
 AT.ToggleLevelGuide();AT.char={}
 assert(loadfile(os.getenv("NQT_GUIDE_UNDER_TEST") or "NQT/LevelGuide.lua"))("NQT",AT)
 print("PASS "..dungeon.." "..from.."→"..to..": current native-ready hand-in remains counted once, with negative guards and unchanged pin")
end
if os.getenv("NQT_DUNGEON_READY_BAND")~="deadmines" then
 case({ZUL,54,55,1419,"Zul'Farrak",AT.ForeverSupplementalTurnInReferences[ZUL][1],1850})
end
case({DEF,26,27,1436,"Deadmines",AT.ObservedQuestTurnIns[DEF][1],940})

-- "Speak with Shoni" is a documented breadcrumb, not an established
-- hard prerequisite. Keep Shoni's exact native offer in the actual
-- Deadmines pane while character completion history is cold.
local SHONI,BREADCRUMB=2040,2041
guid,map,level="Player-123-6527",1453,20
maps[1453]={name="Stormwind City",mapType=3}
held,offers,blocked,trivial,rewards={},{},{},{},{[SHONI]=3700}
C_QuestLog.GetAllCompletedQuestIDs=function()return nil end
local prior=nil
C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==BREADCRUMB then return prior end end
C_QuestLog.GetQuestUiMapID=function(q)if q==SHONI then return MESH end end
local g=assert(AT.LevelGuideQuestGivers[SHONI][1])
assert(g[1]==1453 and g[6]=="Shoni the Shilent" and AT.NQTDB.GuideChainPredecessors[SHONI][1]==BREADCRUMB
 and not AT.NQTDB.RecordedStartPrerequisites[SHONI])
local pinBefore={uiMapID=1453,position={GetXY=function()return .53,.55 end}}
pin,native=pinBefore,OPENED
local exact={questID=SHONI,isQuestStart=true,startMapID=1453,x=g[2],y=g[3],questGiverName=g[6]}
offers[1453]={exact}
AT.ToggleLevelGuide();flush()
local wnd=assert(env.NQTLevelGuide)
local function click(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function redraw(e) assert(wnd.events[e]);wnd.scripts.OnEvent(wnd,e);flush() end
click(wnd.tabs.dungeons)
wnd.search:SetText("Deadmines")
local card
for _,r in ipairs(wnd.areas)do if r:IsShown() and r.place and r.place.name=="Deadmines" then card=r;break end end
click(card)
local function current()
 for _,r in ipairs(wnd.quests)do
  if r:IsShown() and r.record and r.record.id==SHONI and r.record.status=="Pick up" then return r end
 end
end
local r=assert(current(),"Deadmines hides Shoni's exact live offer while advisory history is pending")
click(r)
assert(wnd.selectedQuest==SHONI and wnd.objectives.scroll:IsShown())
offers[1453]={};redraw("QUEST_POI_UPDATE")
assert(not current() and not wnd.selectedQuest)
offers[1453]={{questID=SHONI,isQuestStart=true}};redraw("QUEST_POI_UPDATE")
assert(not current(),"bare POI cannot bypass pending advisory history")
offers[1453]={exact};redraw("QUEST_POI_UPDATE")
assert(current())
blocked[SHONI]=true;redraw("QUEST_LOG_UPDATE")
assert(not current() and not wnd.selectedQuest)
assert(pin==pinBefore and native==OPENED and writes==0)
do
 local observed=C_QuestLog.IsQuestFlaggedCompleted
 C_QuestLog.IsQuestFlaggedCompleted=function(q)if q==SHONI then return false end;return observed(q)end
 blocked[SHONI]=nil;offers[1453]={exact};redraw("QUEST_POI_UPDATE")
 click(wnd.batchTab)
 local guide=wnd.batchView
 if guide.dungeon.caption:GetText()=="Dungeons: off" then click(guide.dungeon) end
 click(guide.bestAreas)
 local function area()
  for _,row in ipairs(guide.areaPicker.rows) do
   if row:IsShown() and row.item and row.item.kind=="dungeon" and row.item.name=="Deadmines" then return row end
  end
 end
 local function withPickup()
  local row=area()
  for _,q in ipairs(row and row.item.rows or {}) do if q.id==SHONI and q.action=="pick_up" then return q end end
 end
 assert(withPickup(),"confirmed Shoni local offer must reach Best Areas")
 offers[1453]={{questID=SHONI,isQuestStart=true}};redraw("QUEST_POI_UPDATE")
 assert(not withPickup(),"Best Areas recommends bare Shoni POI despite unresolved advisory predecessor")
 prior=true;redraw("QUEST_QUERY_COMPLETE")
 assert(withPickup(),"a completed advisory predecessor must allow the live bare offer")
 prior=nil;offers[1453]={exact};redraw("QUEST_QUERY_COMPLETE")
 assert(withPickup(),"named local offer must remain eligible when advisory history is incomplete")
 offers[1453]={};redraw("QUEST_POI_UPDATE")
 assert(not withPickup(),"withdrawn native offer must not become actionable")
 assert(pin==pinBefore and native==OPENED and writes==0)
 C_QuestLog.IsQuestFlaggedCompleted=observed
end
print("PASS exact Stormwind offer survives cold advisory history; bare, withdrawn and disabled offers do not")

-- 71139 exposes two titles with different item IDs. Only a native-held
-- exact 84551 belongs in the documented Dire Maul walkthrough; do not
-- guess that the historical #7501 starter means the variant is offered.
AT.ToggleLevelGuide();AT.char={}
local VARIANT,CLASSIC,DIRE=84551,7501,51029 -- test chart token, not official map ID
guid,map,level="Player-123-6625",1444,58
maps[1444]={name="Feralas",mapType=3}
maps[DIRE]={name="Dire Maul",mapType=4,parentMapID=1444}
C_Map.GetMapChildrenInfo=function(m,kind)if m==1414 and kind==4 then return {{name="Dire Maul",mapID=DIRE}} end end
function UnitClass()return "Paladin","PALADIN",2 end
C_QuestLog.GetQuestTagInfo=function(q)if q==VARIANT then return {tagID=81} end end
C_QuestLog.GetQuestUiMapID=function()return nil end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==CLASSIC end
held,offers,blocked,trivial,rewards={},{},{},{},{}
local actualPin={uiMapID=map,position={GetXY=function()return .53,.55 end}}
pin,native=actualPin,OPENED
AT.ToggleLevelGuide();flush()
local wnd=assert(env.NQTLevelGuide)
local function click(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function redraw(e,q) assert(wnd.events[e]);wnd.scripts.OnEvent(wnd,e,q);flush() end
click(wnd.tabs.dungeons)
if wnd.inQuestLog:GetChecked() then wnd.inQuestLog:SetChecked(false);click(wnd.inQuestLog) end
wnd.search:SetText("Dire Maul")
local area
for _,r in ipairs(wnd.areas)do if r:IsShown() and r.place and r.place.name=="Dire Maul" then area=r;break end end
click(area)
local function exact()
 for _,r in ipairs(wnd.quests)do if r:IsShown() and r.record and r.record.id==VARIANT then return r end end
end
assert(not exact(),"cold metadata must not create an offer")
held={{questID=VARIANT,title="The Light and How To Swing It",level=60,isComplete=false}}
objectives[VARIANT]={{type="item",itemID=228690,numRequired=1,numFulfilled=0,finished=false,text="The Light and How to Swing It: 0/1"}}
redraw("QUEST_LOG_UPDATE")
local r=assert(exact(),"native-held 84551 has no Dire Maul walkthrough with the optional map API missing")
click(r)
assert(wnd.objectives.rows[1].text:GetText():find("Next objective:",1,true) and wnd.mapButton.map==DIRE and wnd.mapButton:IsShown())
do
 local beforeTitle,language=C_QuestLog.GetTitleForQuestID,GetLocale
 local english="The Light and How To Swing It"
 local nativeCaption="Das Licht und wie man es schwingt" -- fixture: wording comes from the exact native ID, not our translation
 local cold=held[1]
 cold.title=nil
 GetLocale=function()return "deDE" end
 C_QuestLog.GetTitleForQuestID=function(q)
  if q==VARIANT then return nativeCaption end
  if q==CLASSIC then return "An unrelated classic variant title" end
 end
 redraw("QUEST_DATA_LOAD_RESULT",VARIANT)
 assert(exact() and wnd.selectedQuest==VARIANT and wnd.objectives.title:GetText()==nativeCaption,
  "the exact held Dire Maul title stays bundled English when its same-ID native title loads")
 assert(wnd.mapButton:IsShown() and wnd.mapButton.map==DIRE)
 nativeCaption=nil
 redraw("QUEST_DATA_LOAD_RESULT",VARIANT)
 assert(wnd.selectedQuest==VARIANT and wnd.objectives.title:GetText()==english,
  "a cold or unrelated native title must retain the real bundled English label")
 nativeCaption="<NYI> An internal placeholder"
 redraw("QUEST_DATA_LOAD_RESULT",VARIANT)
 assert(wnd.selectedQuest==VARIANT and wnd.objectives.title:GetText()==english,
  "placeholder native title cannot displace the known bundled held quest")
 cold.title="The native quest-log title"
 nativeCaption="A secondary lookup title"
 redraw("QUEST_DATA_LOAD_RESULT",VARIANT)
 assert(wnd.selectedQuest==VARIANT and wnd.objectives.title:GetText()==cold.title,
  "literal exact held row title stays authoritative")
 cold.title=english
 C_QuestLog.GetTitleForQuestID,GetLocale=beforeTitle,language
 redraw("QUEST_LOG_UPDATE")
 assert(wnd.selectedQuest==VARIANT and wnd.mapButton.map==DIRE and pin==actualPin and native==OPENED and writes==0)
 print("PASS exact held #84551 native title hydrates in place without borrowing #7501, changing phase, selection or navigation")
end
assert(pin==actualPin and native==OPENED and writes==0)
local retained=held
local oldHold=C_QuestLog.IsOnQuest
C_QuestLog.IsOnQuest=function(q)if q==VARIANT then return true end end
held={};redraw("QUEST_LOG_UPDATE")
assert(wnd.browseQuest and wnd.browseQuest.id==VARIANT and wnd.browseQuest.pending,
 "native-held quest lost its selected walkthrough when one log row dropped out")
assert(not exact() and not wnd.selectedQuest and not wnd.mapButton:IsShown()
 and wnd.heroAction:GetText():find("Waiting for the quest log",1,true))
held=retained;redraw("QUEST_LOG_UPDATE")
assert(exact() and wnd.selectedQuest==VARIANT and wnd.mapButton.map==DIRE and wnd.mapButton:IsShown())
held={};redraw("QUEST_LOG_UPDATE")
assert(wnd.browseQuest and wnd.browseQuest.pending)
redraw("QUEST_REMOVED",VARIANT)
assert(not exact() and not wnd.selectedQuest and not wnd.browseQuest and pin==actualPin and writes==0)
C_QuestLog.IsOnQuest=oldHold
print("PASS exact native-held #84551 Dire Maul walkthrough, no cold copy of #7501 and no navigation changes")

-- The loaded quest identifies the exact machine-reward step, not the
-- similarly titled #2951 or its repeatable #2953 follow-up.
AT.ToggleLevelGuide();AT.char={}
local SPARK,GNOMER=2952,51090 -- fixture map token; build does not expose numeric ID here
guid,map,level="Player-123-6641",1426,31
maps[1426]={name="Dun Morogh",mapType=3}
maps[GNOMER]={name="Gnomeregan",mapType=4,parentMapID=1426}
C_Map.GetMapChildrenInfo=function(m,k)if m==1415 and k==4 then return {{name="Gnomeregan",mapID=GNOMER}} end end
C_QuestLog.GetQuestUiMapID=function()return nil end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==2951 end
local d=assert(AT.ForeverLevelGuideQuests[SPARK])
held,offers={},{}
local keep={uiMapID=1426,position={GetXY=function()return .53,.55 end}}
pin,native=keep,OPENED
AT.ToggleLevelGuide();flush()
local game=assert(env.NQTLevelGuide)
local function press(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function update(event,q) assert(game.events[event]);game.scripts.OnEvent(game,event,q);flush() end
press(game.tabs.dungeons)
if game.inQuestLog:GetChecked() then game.inQuestLog:SetChecked(false);press(game.inQuestLog) end
game.search:SetText("Gnomeregan")
local a
for _,r in ipairs(game.areas)do if r:IsShown() and r.place and r.place.name=="Gnomeregan" then a=r;break end end
press(a)
local function found()
 for _,r in ipairs(game.quests)do if r:IsShown() and r.record and r.record.id==SPARK then return r end end
end
assert(not found(),"stock data must not synthesize a current machine offer")
held={{questID=SPARK,title=d[9],level=d[2],isComplete=false}}
update("QUEST_LOG_UPDATE")
local active=assert(found());press(active)
assert(active.record.status=="In log")
local preview=false
for _,row in ipairs(game.objectives.rows) do
 if row:IsShown() and (row.text:GetText() or ""):find("Sparklematic 5200",1,true) then preview=true end
end
assert(preview,"active exact #2952 lost verified Sparklematic handoff")
assert(pin==keep and native==OPENED and writes==0)
held[1].isComplete=1
update("QUEST_LOG_UPDATE")
local r=assert(found(),"exact held Sparklematic #2952 missing from Gnomeregan's walkthrough")
press(r)
assert(r.record.status=="Turn in" and game.objectives.rows[1].text:GetText():find("Sparklematic 5200",1,true))
assert(pin==keep and native==OPENED and writes==0 and not game.art.destination)
held={};update("QUEST_TURNED_IN",SPARK)
assert(not found() and not game.selectedQuest and pin==keep and writes==0)
print("PASS exact native-ready #2952 in Gnomeregan names the verified machine without offer, route or pin mutation")

-- This Alliance ring is a Gnomeregan chain step; on native ready its
-- verified turn-in is Talvash in Ironforge, not the dungeon machine.
AT.ToggleLevelGuide();AT.char={}
local RING,GNOME_MAP=2947,51090 -- synthetic native chart token for this fixture
guid,map,level="Player-123-6651",1455,34
maps[1455]={name="Ironforge",mapType=3}
maps[GNOME_MAP]={name="Gnomeregan",mapType=4,parentMapID=1426}
C_Map.GetMapChildrenInfo=function(i,k)if i==1415 and k==4 then return {{name="Gnomeregan",mapID=GNOME_MAP}} end end
C_QuestLog.GetQuestUiMapID=function()return nil end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q==2945 end
local verified=assert(AT.ForeverSupplementalTurnInReferences[RING][1])
assert(verified[1]==1455 and verified[5]==6826 and verified[6]==1 and verified[7]=="Talvash del Kissel")
held={{questID=RING,title="Return of the Ring",level=34,isComplete=1}}
objectives[RING]={{type="item",itemID=9362,numRequired=1,numFulfilled=1,finished=true,text="Brilliant Gold Ring: 1/1"}}
offers={[1455]={{questID=RING,mapID=1455,x=verified[2],y=verified[3],isQuestStart=false,inProgress=false}}}
local currentPin={uiMapID=1455,position={GetXY=function()return .53,.55 end}}
pin,native=currentPin,OPENED
AT.ToggleLevelGuide();flush()
local ringWindow=assert(env.NQTLevelGuide)
local function press(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function update(e,q) assert(ringWindow.events[e]);ringWindow.scripts.OnEvent(ringWindow,e,q);flush() end
press(ringWindow.tabs.dungeons)
if ringWindow.inQuestLog:GetChecked() then ringWindow.inQuestLog:SetChecked(false);press(ringWindow.inQuestLog) end
ringWindow.search:SetText("Gnomeregan")
local gnome
for _,r in ipairs(ringWindow.areas) do if r:IsShown() and r.place and r.place.name=="Gnomeregan" then gnome=r;break end end
press(gnome)
local function findRing()
 for _,r in ipairs(ringWindow.quests)do if r:IsShown() and r.record and r.record.id==RING then return r end end
end
local r=assert(findRing(),"the exact native-ready Alliance ring has no Gnomeregan walkthrough")
press(r)
assert(r.record.status=="Turn in" and ringWindow.objectives.rows[1].text:GetText():find("Talvash del Kissel in Ironforge",1,true),"ready ring walkthrough omitted the verified city")
assert(ringWindow.mapButton:IsShown() and ringWindow.mapButton.map==1455)
press(ringWindow.mapButton)
assert(openToMap==1455 and pin==currentPin and native==OPENED and writes==0)
local oldExists,oldIsPlayer,oldName,oldID=UnitExists,UnitIsPlayer,UnitName,GetQuestID
local oldPanel,oldButton=QuestFrameRewardPanel,QuestFrameCompleteQuestButton
local showing=true
QuestFrameRewardPanel={IsVisible=function()return showing end}
QuestFrameCompleteQuestButton={IsVisible=function()return showing end}
UnitExists=function(u)if u=="questnpc" then return true end;if oldExists then return oldExists(u)end end
UnitIsPlayer=function(u)if u=="questnpc" then return false end;if oldIsPlayer then return oldIsPlayer(u)end end
UnitName=function(u)if u=="questnpc" then return "Talvash del Kissel" end;if oldName then return oldName(u)end end
GetQuestID=function()return RING end
offers={};held[1].isComplete=false
update("QUEST_COMPLETE",RING)
local dialog=assert(findRing());press(dialog)
assert(dialog.record.status=="Turn in" and dialog.record.journeyDialogActor=="Talvash del Kissel")
assert(ringWindow.objectives.rows[1].text:GetText():find("Talvash del Kissel in Ironforge",1,true),
 "native dungeon reward dialog lost its established handoff city")
assert(pin==currentPin and native==OPENED and writes==0)
showing=false;update("QUEST_FINISHED",RING)
local closed=assert(findRing())
assert(closed.record.status=="In log" and not closed.record.journeyDialogActor,"closed dialog kept stale readiness")
UnitExists,UnitIsPlayer,UnitName,GetQuestID=oldExists,oldIsPlayer,oldName,oldID
QuestFrameRewardPanel,QuestFrameCompleteQuestButton=oldPanel,oldButton
held={};update("QUEST_TURNED_IN",RING)
assert(not findRing() and not ringWindow.selectedQuest and pin==currentPin and writes==0)
print("PASS exact Alliance Gnomeregan ring card points to Talvash in Ironforge, native completion retires it, no pin or tracking changes")

-- Forever #5306 requires the exact snakestone from Lower Blackrock Spire.
AT.ToggleLevelGuide();AT.char={}
local SNAKE,SPIRE=5306,51091 -- test-only native instance chart token
guid,map,level="Player-123-6661",1452,60
maps[1452]={name="Winterspring",mapType=3}
maps[SPIRE]={name="Lower Blackrock Spire",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k)if i==1415 and k==4 then return {{name="Lower Blackrock Spire",mapID=SPIRE}} end end
C_QuestLog.GetQuestUiMapID=function()return nil end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
held,offers={},{}
local priorPin={uiMapID=1452,position={GetXY=function()return .53,.55 end}}
pin,native=priorPin,OPENED
AT.ToggleLevelGuide();flush()
local guide=assert(env.NQTLevelGuide)
local function press(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function update(e,q) assert(guide.events[e]);guide.scripts.OnEvent(guide,e,q);flush() end
press(guide.tabs.dungeons)
if guide.inQuestLog:GetChecked() then guide.inQuestLog:SetChecked(false);press(guide.inQuestLog) end
guide.search:SetText("Blackrock Spire")
local spire
for _,r in ipairs(guide.areas) do if r:IsShown() and r.place and r.place.name=="Blackrock Spire" then spire=r;break end end
press(spire)
local function findSnake()
 for _,r in ipairs(guide.quests)do if r:IsShown() and r.record and r.record.id==SNAKE then return r end end
end
assert(not findSnake(),"dungeon membership must not imply a currently available profession offer")
held={{questID=SNAKE,title="Snakestone of the Shadow Huntress",level=60,isComplete=false}}
objectives[SNAKE]={{type="item",itemID=13352,numRequired=1,numFulfilled=0,finished=false,text="Vosh'gajin's Snakestone: 0/1"}}
update("QUEST_LOG_UPDATE")
local r=assert(findSnake(),"exact native-held #5306 missing from Blackrock Spire walkthrough")
press(r)
assert(guide.objectives.rows[1].text:GetText():find("Vosh'gajin",1,true))
assert(guide.mapButton:IsShown() and guide.mapButton.map==SPIRE)
press(guide.mapButton)
assert(openToMap==SPIRE and pin==priorPin and native==OPENED and writes==0)
held={};update("QUEST_REMOVED",SNAKE)
assert(not findSnake() and not guide.selectedQuest and pin==priorPin and writes==0)
print("PASS exact native-held #5306 opens the live Lower Blackrock Spire chart, without inferring profession offer or replacing navigation")

-- The two exact profession steps are held walks, not cold offers inferred from an instance tag.
AT.ToggleLevelGuide();AT.char={}
local STRAT=51092 -- test-only native instance chart token
guid,map,level="Player-123-6681",1452,60
maps[1452]={name="Winterspring",mapType=3}
maps[STRAT]={name="Stratholme",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k) if i==1415 and k==4 then return {{name="Stratholme",mapID=STRAT}} end end
C_QuestLog.GetQuestUiMapID=function() return nil end
C_QuestLog.IsQuestFlaggedCompleted=function() return false end
held,offers={},{}
local heldPin={uiMapID=1452,position={GetXY=function() return .53,.55 end}}
pin,native=heldPin,OPENED
AT.ToggleLevelGuide();flush()
local guide=assert(env.NQTLevelGuide)
local function press(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function update(e,q) assert(guide.events[e]);guide.scripts.OnEvent(guide,e,q);flush() end
press(guide.tabs.dungeons)
if guide.inQuestLog:GetChecked() then guide.inQuestLog:SetChecked(false);press(guide.inQuestLog) end
guide.search:SetText("Stratholme")
local area
for _,r in ipairs(guide.areas) do if r:IsShown() and r.place and r.place.name=="Stratholme" then area=r;break end end
press(area)
local function findQuest(id)
 for _,r in ipairs(guide.quests) do if r:IsShown() and r.record and r.record.id==id then return r end end
end
for _,rec in ipairs({{5305,13351,"Sweet Serenity","Crimson Hammersmith's Apron"},{5307,13350,"Corruption","Black Guard Swordsmith's Insignia"}}) do
 local id,item,title,caption=unpack(rec)
 assert(not findQuest(id),"profession quest must not be inferred available from cold history")
 held={{questID=id,title=title,level=60,isComplete=false}}
 objectives[id]={{type="item",itemID=item,numRequired=1,numFulfilled=0,finished=false,text=caption..": 0/1"}}
 update("QUEST_LOG_UPDATE")
 local row=assert(findQuest(id),"exact native-held "..id.." missing from Stratholme walkthrough")
 press(row)
 assert(guide.objectives.rows[1].text:GetText():find(caption,1,true))
 assert(guide.mapButton:IsShown() and guide.mapButton.map==STRAT)
 press(guide.mapButton)
 assert(openToMap==STRAT and pin==heldPin and native==OPENED and writes==0)
 held={};update("QUEST_REMOVED",id)
 assert(not findQuest(id) and not guide.selectedQuest and pin==heldPin and writes==0)
end
print("PASS exact held Stratholme profession quests show distinct objectives and never imply a cold offer or change navigation")
do
 local LIVING,UNDEAD=51108,51109
 local livingName,undeadName="Stratholme (Main Gate)","Stratholme (Service Gate)"
 held={
   {questID=5305,title="Sweet Serenity",level=60,isComplete=false},
   {questID=5307,title="Corruption",level=60,isComplete=false},
 }
 objectives[5305]={{type="item",itemID=13351,numRequired=1,numFulfilled=0,finished=false}}
 objectives[5307]={{type="item",itemID=13350,numRequired=1,numFulfilled=0,finished=false}}
 local showUndead=true
 C_Map.GetMapChildrenInfo=function(i,k)
  if i~=1415 or k~=4 then return end
  local result={{name=livingName,mapID=LIVING}}
  if showUndead then result[#result+1]={name=undeadName,mapID=UNDEAD} end
  return result
 end
 local function supplyMaps()
  maps[LIVING]={name=livingName,mapType=4,parentMapID=1423}
  maps[UNDEAD]={name=undeadName,mapType=4,parentMapID=1423}
  update("QUEST_LOG_UPDATE")
 end
 local function expect(id,chart)
  local selected=assert(findQuest(id))
  press(selected)
  assert(guide.selectedQuest==id and guide.mapButton:IsShown()==(chart~=nil),
    "named Stratholme wing menu did not resolve the exact held quest")
  if chart then
   assert(guide.mapButton.map==chart,"Stratholme profession map opened the wrong wing")
   openToMap=nil;press(guide.mapButton);assert(openToMap==chart)
  end
 end
 supplyMaps();expect(5305,LIVING);expect(5307,UNDEAD)
 LIVING,UNDEAD=UNDEAD,LIVING;supplyMaps();expect(5305,LIVING);expect(5307,UNDEAD)
 showUndead=false;supplyMaps();expect(5307,nil)
 held={};update("QUEST_LOG_UPDATE")
 assert(pin==heldPin and native==OPENED and writes==0)
 print("PASS explicit Main/Service wing maps for actual Stratholme profession objectives, independent of map ID ordering")
end


-- Exact held/class quest and attunement objective; do not infer a cold pickup.
AT.ToggleLevelGuide();AT.char={}
local SCHOLO,BRD=51093,51094
guid,map,level="Player-123-6691",1454,60
maps[1454]={name="Orgrimmar",mapType=3}
maps[SCHOLO]={name="Scholomance",mapType=4}
maps[BRD]={name="Blackrock Depths",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k)
 if (i==1415 or i==1414) and k==4 then return {{name="Scholomance",mapID=SCHOLO},{name="Blackrock Depths",mapID=BRD}} end
end
C_QuestLog.GetQuestUiMapID=function() return nil end
C_QuestLog.IsQuestFlaggedCompleted=function() return false end
held,offers={},{}
local routePin={uiMapID=1454,position={GetXY=function() return .53,.55 end}}
pin,native=routePin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function press(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function update(e,id) assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush() end
press(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);press(ui.inQuestLog) end
local function find(id)
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
for _,rec in ipairs({{7668,18880,"The Darkreaver Menace","Darkreaver's Head","Scholomance",SCHOLO},{7487,18412,"Attunement to the Core","Core Fragment","Blackrock Depths",BRD}}) do
 local id,item,title,caption,dungeon,dest=unpack(rec)
 ui.search:SetText(dungeon)
 local area
 for _,r in ipairs(ui.areas) do if r:IsShown() and r.place and r.place.name==dungeon then area=r;break end end
 press(area)
 assert(not find(id),"dungeon membership must not imply a cold offer")
 held={{questID=id,title=title,level=60,isComplete=false}}
 objectives[id]={{type="item",itemID=item,numRequired=1,numFulfilled=0,finished=false,text=caption..": 0/1"}}
 update("QUEST_LOG_UPDATE")
 local row=assert(find(id),"exact native-held "..id.." missing from "..dungeon)
 press(row)
 assert(ui.objectives.rows[1].text:GetText():find(caption,1,true))
 assert(ui.mapButton:IsShown() and ui.mapButton.map==dest)
 press(ui.mapButton)
 assert(openToMap==dest and pin==routePin and native==OPENED and writes==0)
 held={};update("QUEST_REMOVED",id)
 assert(not find(id) and not ui.selectedQuest and pin==routePin and writes==0)
end
print("PASS the exact class and attunement quest work maps show Scholomance and Blackrock Depths without changing navigation")


-- Dire Maul objective versus separately verified outdoor hand-in.
AT.ToggleLevelGuide();AT.char={}
local PRISON,DM,BLASTED=7581,51095,1419
guid,map,level="Player-123-6701",BLASTED,60
maps[BLASTED]={name="Blasted Lands",mapType=3}
maps[DM]={name="Dire Maul",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k)
 if (i==1415 or i==1414) and k==4 then return {{name="Dire Maul",mapID=DM}} end
end
C_QuestLog.GetQuestUiMapID=function() return nil end
C_QuestLog.IsQuestFlaggedCompleted=function() return false end
held,offers={},{}
local routePin={uiMapID=BLASTED,position={GetXY=function() return .53,.55 end}}
pin,native=routePin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function press(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function update(e,id) assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush() end
press(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);press(ui.inQuestLog) end
ui.search:SetText("Dire Maul")
local area
for _,r in ipairs(ui.areas) do if r:IsShown() and r.place and r.place.name=="Dire Maul" then area=r;break end end
press(area)
local function findPrison()
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==PRISON then return r end end
end
assert(not findPrison(),"dungeon membership must not imply a cold Warlock offer")
held={{questID=PRISON,title="The Prison's Bindings",level=60,isComplete=false}}
objectives[PRISON]={{type="item",itemID=18603,numRequired=15,numFulfilled=14,finished=false,text="Satyr Blood: 14/15"}}
update("QUEST_LOG_UPDATE")
local row=assert(findPrison(),"exact native-held #7581 missing from Dire Maul")
press(row)
assert(ui.objectives.rows[1].text:GetText():find("Satyr Blood",1,true))
assert(ui.mapButton:IsShown() and ui.mapButton.map==DM)
press(ui.mapButton)
assert(openToMap==DM and pin==routePin and native==OPENED and writes==0)
local endref=assert(AT.ForeverSupplementalTurnInReferences[PRISON][1])
assert(endref[1]==BLASTED and endref[5]==14463)
held[1].isComplete=1
objectives[PRISON][1].numFulfilled=15;objectives[PRISON][1].finished=true;objectives[PRISON][1].text="Satyr Blood: 15/15"
offers={[BLASTED]={{questID=PRISON,mapID=BLASTED,x=endref[2],y=endref[3],isQuestStart=false,inProgress=false}}}
update("QUEST_LOG_UPDATE")
row=assert(findPrison());press(row)
assert(row.record.status=="Turn in" and ui.objectives.rows[1].text:GetText():find("Daio",1,true))
assert(ui.mapButton:IsShown() and ui.mapButton.map==BLASTED)
press(ui.mapButton)
assert(openToMap==BLASTED and pin==routePin and native==OPENED and writes==0)
held={};update("QUEST_TURNED_IN",PRISON)
assert(not findPrison() and not ui.selectedQuest and pin==routePin and writes==0)
print("PASS exact Prison's Bindings uses Dire Maul objective then native-verified Daio in Blasted Lands without changing navigation")


-- An object-start dungeon quest can be native-ready for an outdoor recipient.
AT.ToggleLevelGuide();AT.char={}
local FIERY,SPIRE,WINTER=5103,51096,1452
guid,map,level="Player-123-6711",WINTER,60
maps[WINTER]={name="Winterspring",mapType=3}
maps[SPIRE]={name="Blackrock Spire",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k)
 if (i==1415 or i==1414) and k==4 then return {{name="Blackrock Spire",mapID=SPIRE}} end
end
C_QuestLog.GetQuestUiMapID=function() return nil end
C_QuestLog.IsQuestFlaggedCompleted=function() return false end
held,offers={},{}
local routePin={uiMapID=WINTER,position={GetXY=function() return .53,.55 end}}
pin,native=routePin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function press(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function update(e,id) assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush() end
press(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);press(ui.inQuestLog) end
ui.search:SetText("Blackrock Spire")
local area
for _,r in ipairs(ui.areas) do if r:IsShown() and r.place and r.place.name=="Blackrock Spire" then area=r;break end end
press(area)
local function findFiery(id)
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
assert(not findFiery(FIERY),"dungeon membership must not imply a cold object offer")
local endref=assert(AT.ForeverVerifiedEndpointReferences[FIERY][1])
assert(endref[1]==WINTER and endref[5]==10637)
held={{questID=FIERY,title="Hot Fiery Death",level=60,isComplete=1}}
objectives[FIERY]={}
offers={[WINTER]={{questID=FIERY,mapID=WINTER,x=endref[2],y=endref[3],isQuestStart=false,inProgress=false}}}
update("QUEST_LOG_UPDATE")
local row=assert(findFiery(FIERY),"exact native-ready #5103 missing from Blackrock Spire")
press(row)
assert(row.record.status=="Turn in" and ui.objectives.rows[1].text:GetText():find("Malyfous",1,true))
assert(not findFiery(5124) and ui.mapButton:IsShown() and ui.mapButton.map==WINTER)
press(ui.mapButton)
assert(openToMap==WINTER and pin==routePin and native==OPENED and writes==0)
held={};update("QUEST_TURNED_IN",FIERY)
assert(not findFiery(FIERY) and not ui.selectedQuest and pin==routePin and writes==0)
print("PASS exact Hot Fiery Death stays separate from #5124 and maps ready hand-in to Winterspring")


-- An item-start dungeon quest can be native-ready for an outdoor recipient.
AT.ToggleLevelGuide();AT.char={}
local NECK,ULD,IRON=2198,51097,1455
guid,map,level="Player-123-6721",IRON,60
maps[IRON]={name="Ironforge",mapType=3}
maps[ULD]={name="Uldaman",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k)
 if (i==1415 or i==1414) and k==4 then return {{name="Uldaman",mapID=ULD}} end
end
C_QuestLog.GetQuestUiMapID=function() return nil end
C_QuestLog.IsQuestFlaggedCompleted=function() return false end
held,offers={},{}
local routePin={uiMapID=IRON,position={GetXY=function() return .53,.55 end}}
pin,native=routePin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function press(b) assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush() end
local function update(e,id) assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush() end
press(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);press(ui.inQuestLog) end
ui.search:SetText("Uldaman")
local area
for _,r in ipairs(ui.areas) do if r:IsShown() and r.place and r.place.name=="Uldaman" then area=r;break end end
press(area)
local function findNeck(id)
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
assert(not findNeck(NECK),"dungeon membership must not imply a cold item offer")
local endref=assert(AT.ForeverSupplementalTurnInReferences[NECK][1])
assert(endref[1]==IRON and endref[5]==6826)
held={{questID=NECK,title="The Shattered Necklace",level=60,isComplete=1}}
objectives[NECK]={{type="item",itemID=7666,numRequired=1,numFulfilled=1,finished=true,text="Shattered Necklace: 1/1"}}
offers={[IRON]={{questID=NECK,mapID=IRON,x=endref[2],y=endref[3],isQuestStart=false,inProgress=false}}}
update("QUEST_LOG_UPDATE")
local row=assert(findNeck(NECK),"exact native-ready #2198 missing from Uldaman")
press(row)
assert(row.record.status=="Turn in" and ui.objectives.rows[1].text:GetText():find("Talvash",1,true))
assert(not findNeck(2199) and ui.mapButton:IsShown() and ui.mapButton.map==IRON)
press(ui.mapButton)
assert(openToMap==IRON and pin==routePin and native==OPENED and writes==0)
held={};update("QUEST_TURNED_IN",NECK)
assert(not findNeck(NECK) and not ui.selectedQuest and pin==routePin and writes==0)
print("PASS exact Shattered Necklace stays separate from #2199 and maps ready hand-in to Ironforge")


-- Two exact book quests share the named Athenaeum recipient, never a synthetic point.
AT.ToggleLevelGuide();AT.char={}
local DM=51098
guid,map,level="Player-123-6731",1419,60
maps[1419]={name="Blasted Lands",mapType=3}
maps[DM]={name="Dire Maul",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k)
 if (i==1415 or i==1414) and k==4 then return {{name="Dire Maul",mapID=DM}} end
end
C_QuestLog.GetQuestUiMapID=function()return nil end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
held,offers={},{}
local routePin={uiMapID=1419,position={GetXY=function()return .53,.55 end}}
pin,native=routePin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function press(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
local function update(e,id)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush()end
press(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);press(ui.inQuestLog) end
ui.search:SetText("Dire Maul")
local area
for _,r in ipairs(ui.areas)do if r:IsShown() and r.place and r.place.name=="Dire Maul" then area=r;break end end
press(area)
local function findBook(id)
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
assert(not findBook(7650) and not findBook(7651),"dungeon membership is not a cold offer")
for _,q in ipairs({{7650,18770,"II"},{7651,18771,"III"}}) do
 local title="Enchanted Thorium Platemail: Volume "..q[3]
 held[#held+1]={questID=q[1],title=title,level=60,isComplete=false}
 objectives[q[1]]={{type="item",itemID=q[2],numRequired=1,numFulfilled=0,finished=false,text=title..": 0/1"}}
end
update("QUEST_LOG_UPDATE")
for i,id in ipairs({7650,7651}) do
 local row=assert(findBook(id));press(row)
 assert(row.record.status=="In log")
 local found=false
 for _,r in ipairs(ui.objectives.rows) do
  if r:IsShown() and (r.text:GetText() or ""):find("When the quest is ready, look for Lorekeeper Lydros in Dire Maul.",1,true) then found=true end
 end
 assert(found,"active held volume lacks its verified Lydros preview: "..id)
 for _,r in ipairs(AT.GetDungeonGuideWalkthrough(row.record,{kind="dungeon",name="Scholomance"})) do
  assert(not r.text:find("Lorekeeper Lydros",1,true),"preview escaped its verified dungeon")
 end
 assert(pin==routePin and native==OPENED and writes==0)
 held[i].isComplete=1
 local o=objectives[id][1];o.numFulfilled,o.finished,o.text=1,true,held[i].title..": 1/1"
end
update("QUEST_LOG_UPDATE")
for _,id in ipairs({7650,7651})do
 local row=assert(findBook(id),"exact native-ready book missing from Dire Maul: "..id)
 press(row)
 assert(row.record.status=="Turn in" and ui.objectives.rows[1].text:GetText():find("Lorekeeper Lydros in Dire Maul",1,true))
 assert(pin==routePin and native==OPENED and writes==0)
end
held={held[2]};update("QUEST_TURNED_IN",7650)
assert(not findBook(7650) and findBook(7651) and not findBook(7649) and pin==routePin and writes==0)
print("PASS exact Volumes II and III name Lorekeeper Lydros, retire independently, and leave map pins unchanged")


-- A witnessed Horde dungeon hand-in is informative without fabricating geometry.
AT.ToggleLevelGuide();AT.char={}
local DM,ID=51099,97182
guid,map,level="Player-123-6741",1419,60
maps[1419]={name="Blasted Lands",mapType=3};maps[DM]={name="Dire Maul",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k) if (i==1415 or i==1414) and k==4 then return {{name="Dire Maul",mapID=DM}} end end
C_QuestLog.GetQuestUiMapID=function()return nil end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
UnitFactionGroup=function()return "Horde" end
held,offers={},{}
local routePin={uiMapID=1419,position={GetXY=function()return .53,.55 end}}
pin,native=routePin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function press(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
local function update(e,id)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush()end
press(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);press(ui.inQuestLog) end
ui.search:SetText("Dire Maul")
local area
for _,r in ipairs(ui.areas)do if r:IsShown() and r.place and r.place.name=="Dire Maul" then area=r;break end end
press(area)
local function find(id)
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
assert(not find(ID),"a catalog association must not imply a cold Horde Paladin offer")
held={{questID=ID,title="An Offering of Vengeance",level=60,isComplete=false}}
objectives[ID]={{type="item",itemID=18753,numRequired=1,numFulfilled=1,finished=true,text="Quest item: 1/1"},{type="item",itemID=18775,numRequired=1,numFulfilled=0,finished=false,text="Quest item: 0/1"}}
update("QUEST_LOG_UPDATE")
local row=assert(find(ID),"exact native-held #97182 missing from Dire Maul")
press(row)
assert(row.record.status~="Turn in" and pin==routePin and writes==0)
held[1].isComplete=1
objectives[ID][2].numFulfilled=1;objectives[ID][2].finished=true;objectives[ID][2].text="Quest item: 1/1"
update("QUEST_LOG_UPDATE")
row=assert(find(ID));press(row)
assert(row.record.status=="Turn in" and ui.objectives.rows[1].text:GetText():find("Ancient Equine Spirit in Dire Maul",1,true))
assert(not find(7643) and pin==routePin and native==OPENED and writes==0)
held={};update("QUEST_TURNED_IN",ID)
assert(not find(ID) and not ui.selectedQuest and pin==routePin and writes==0)
UnitFactionGroup=function()return "Alliance" end
print("PASS exact Horde #97182 names the Dire Maul Spirit only when ready and leaves navigation unchanged")




-- The exact Stratholme pickup and Eastern Plaguelands return stay separate.
AT.ToggleLevelGuide();AT.char={}
local ID,STRAT,EPL=84330,51101,1423
guid,map,level="Player-123-6751",EPL,59
maps[EPL]={name="Eastern Plaguelands",mapType=3}
maps[STRAT]={name="Stratholme",mapType=4} -- synthetic fixture token, not release data
C_Map.GetMapChildrenInfo=function(i,k) if i==1415 and k==4 then return {{name="Stratholme",mapID=STRAT}} end end
C_QuestLog.GetQuestUiMapID=function()return nil end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
held,offers={},{}
local keptPin={uiMapID=EPL,position={GetXY=function()return .53,.55 end}}
pin,native=keptPin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
local function event(e,id)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush()end
click(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
ui.search:SetText("Stratholme")
local area
for _,r in ipairs(ui.areas)do if r:IsShown() and r.place and r.place.name=="Stratholme" then area=r;break end end
click(area)
local function find()
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==ID then return r end end
end
assert(not find(),"no cold offer without live evidence")
held={{questID=ID,title="A Wee Bit O' Necromancy",level=60,isComplete=false}}
objectives[ID]={{type="item",itemID=227690,numRequired=1,numFulfilled=0,finished=false,text="Necrotic Runestone: 0/1"},{type="item",itemID=227687,numRequired=1,numFulfilled=0,finished=false,text="Orthas' Favorite Gold Tooth: 0/1"}}
event("QUEST_LOG_UPDATE")
local row=assert(find(),"exact held #84330 missing from Stratholme")
click(row)
assert(row.record.status~="Turn in" and ui.objectives.rows[1].text:GetText():find("Necrotic Runestone",1,true))
assert(ui.mapButton:IsShown() and ui.mapButton.map==STRAT)
click(ui.mapButton)
assert(openToMap==STRAT and pin==keptPin and native==OPENED and writes==0)
local ref=assert(AT.ForeverSupplementalTurnInReferences[ID][1])
assert(ref[1]==EPL and ref[5]==229018)
objectives[ID][1].numFulfilled,objectives[ID][1].finished,objectives[ID][1].text=1,true,"Necrotic Runestone: 1/1"
event("BAG_UPDATE_DELAYED")
assert(ui.selectedQuest==ID and ui.mapButton:IsShown() and ui.mapButton.map==EPL,
 "visible Necromancy Browse route did not follow exact native Runestone progress on the bag event")
do
 local afterBag,priorMap=mapQueries,openToMap
 event("BAG_UPDATE_DELAYED")
 assert(mapQueries==afterBag and openToMap==priorMap and ui.mapButton.map==EPL and pin==keptPin and writes==0)
end
objectives[ID][1].numFulfilled,objectives[ID][1].finished,objectives[ID][1].text=0,false,"Necrotic Runestone: 0/1"
event("QUEST_LOG_UPDATE")
assert(ui.mapButton:IsShown() and ui.mapButton.map==STRAT)
objectives[ID][1].numFulfilled,objectives[ID][1].finished,objectives[ID][1].text=1,true,"Necrotic Runestone: 1/1"
openToMap=nil
click(ui.mapButton)
assert(openToMap==nil,"stale rendered Stratholme button must not open a changed phase")
event("QUEST_LOG_UPDATE")
row=assert(find());click(row)
assert(row.record.status=="In log" and ui.mapButton:IsShown() and ui.mapButton.map==EPL and not row.waypoint:IsShown())
assert(ui.objectives.rows[1].text:GetText():find("Take the runestone to the Undercroft",1,true))
assert(not AT.ViewLevelGuideJourneyStep(row.record,"objectives",STRAT,true))
row.record.confirmed=true
assert(AT.GetLevelGuideRankedStepMap(row.record,"objectives",nil,nil,"dungeon")==EPL)
click(ui.batchTab)
assert(ui.batchView.nextQuest==ID and ui.batchView.nextStatus=="objectives" and ui.batchView.mapNext:IsShown()
 and not ui.batchView.trackNext:IsShown() and ui.batchView.dungeon.caption:GetText()=="Dungeons: off",
 "verified outdoor Undercroft leg missing in Journey while dungeon work is off")
click(ui.batchView.dungeon)
assert(ui.batchView.dungeon.caption:GetText()=="Dungeons: on" and ui.batchView.nextQuest==ID
 and ui.batchView.nextStatus=="objectives" and ui.batchView.mapNext:IsShown() and not ui.batchView.trackNext:IsShown(),
 "enabling dungeon recommendations hid the verified outdoor Undercroft objective")
openToMap=nil;click(ui.batchView.mapNext);assert(openToMap==EPL and pin==keptPin and writes==0)
;(function()
 local previous,priorHold=held,C_QuestLog.IsOnQuest
 click(ui.tabs.zones)
 held={}
 C_QuestLog.IsOnQuest=function(q)if q==ID then return false end;return priorHold(q)end
 -- Objective counters may lag behind the exact departure of the held row.
 click(ui.batchTab)
 assert(ui.batchView.nextQuest~=ID and not ui.batchView.outdoorDungeonProof,
   "Journey proposed the abandoned Undercroft objective before the queued removal event")
 assert(pin==keptPin and writes==0)
 held,C_QuestLog.IsOnQuest=previous,priorHold
 event("QUEST_LOG_UPDATE")
 assert(ui.batchView.nextQuest==ID and ui.batchView.mapNext:IsShown())
end)()
openToMap=nil
objectives[ID][1].numFulfilled,objectives[ID][1].finished,objectives[ID][1].text=0,false,"Necrotic Runestone: 0/1"
click(ui.batchView.mapNext)
assert(not openToMap and ui.batchView.nextQuest~=ID,
 "Dungeons on cannot turn a stale outdoor action into an interior map")
objectives[ID][1].numFulfilled,objectives[ID][1].finished,objectives[ID][1].text=1,true,"Necrotic Runestone: 1/1"
event("QUEST_LOG_UPDATE")
assert(ui.batchView.nextQuest==ID)
click(ui.batchView.dungeon)
assert(ui.batchView.dungeon.caption:GetText()=="Dungeons: off" and ui.batchView.nextQuest==ID
 and ui.batchView.mapNext:IsShown() and not ui.batchView.trackNext:IsShown())
openToMap=nil;click(ui.batchView.mapNext);assert(openToMap==EPL)
openToMap=nil
objectives[ID][1].numFulfilled,objectives[ID][1].finished,objectives[ID][1].text=0,false,"Necrotic Runestone: 0/1"
click(ui.batchView.mapNext)
assert(not openToMap and ui.batchView.nextQuest~=ID,"old local action opened another leg")
objectives[ID][1].numFulfilled,objectives[ID][1].finished,objectives[ID][1].text=1,true,"Necrotic Runestone: 1/1"
event("QUEST_LOG_UPDATE")
assert(ui.batchView.nextQuest==ID)
map=1432;event("ZONE_CHANGED_NEW_AREA")
assert(ui.batchView.nextQuest~=ID)
map=EPL;event("ZONE_CHANGED_NEW_AREA")
assert(ui.batchView.nextQuest==ID and pin==keptPin and writes==0 and not AT.char.levelGuideBatchPilotRecords)
click(ui.tabs.dungeons)
click(ui.mapButton);assert(openToMap==EPL and pin==keptPin and native==OPENED and writes==0)
objectives[ID][3]={type="item",itemID=227690,numRequired=1,numFulfilled=0,finished=false,text="Necrotic Runestone: 0/1"}
event("QUEST_LOG_UPDATE")
assert(not ui.mapButton:IsShown(),"conflicting runestone rows may not imply a chart")
objectives[ID][3]=nil
objectives[ID][2].numFulfilled,objectives[ID][2].finished,objectives[ID][2].text=1,true,"Orthas' Favorite Gold Tooth: 1/1"
event("QUEST_LOG_UPDATE")
row=assert(find())
assert(row.record.status=="In log" and not ui.mapButton:IsShown(),"item counts alone never imply a ready hand-in")
held[1].isComplete=1
for _,o in ipairs(objectives[ID])do o.numFulfilled=1;o.finished=true;o.text=o.text:gsub("0/1","1/1")end
offers[EPL]={{questID=ID,mapID=EPL,x=ref[2],y=ref[3],isQuestStart=false,inProgress=false}}
event("QUEST_LOG_UPDATE")
row=assert(find());click(row)
assert(row.record.status=="Turn in" and ui.objectives.rows[1].text:GetText():find("Rotting Dwarf Corpse",1,true))
assert(ui.mapButton:IsShown() and ui.mapButton.map==EPL);click(ui.mapButton)
assert(openToMap==EPL and pin==keptPin and native==OPENED and writes==0)
held={};event("QUEST_TURNED_IN",ID)
assert(not find() and not ui.selectedQuest and pin==keptPin and writes==0)
print("PASS exact #84330 moves from Stratholme to the verified Eastern Plaguelands turn-in without changing navigation")


do
-- Native progress for one dungeon ingredient does not stand in for all materials.
AT.ToggleLevelGuide();AT.char={}
local ID,STRAT,HILL=97179,51102,1424
guid,map,level="Player-123-6761",HILL,60
maps[HILL]={name="Hillsbrad Foothills",mapType=3}
maps[STRAT]={name="Stratholme",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k) if i==1415 and k==4 then return {{name="Stratholme",mapID=STRAT}} end end
C_QuestLog.GetQuestUiMapID=function() return nil end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
UnitFactionGroup=function()return "Horde" end
held,offers={},{}
local keptPin={uiMapID=HILL,position={GetXY=function()return .53,.55 end}}
pin,native=keptPin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
local function event(e,id)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush()end
click(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
ui.search:SetText("Stratholme")
local area
for _,r in ipairs(ui.areas)do if r:IsShown() and r.place and r.place.name=="Stratholme" then area=r;break end end
click(area)
local function find(id)
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
local function obj(id,n,need,text) return {type="item",itemID=id,numRequired=need,numFulfilled=n,finished=n==need,text=text} end
assert(not find(ID) and not find(7642),"no cold or Alliance substituting offer")
local SERENITY=8869
assert(not find(SERENITY),"a profession specialization must not be offered from the catalog alone")
held={{questID=SERENITY,title="Sweet Serenity",level=60,isComplete=false}}
objectives[SERENITY]={{type="item",itemID=13351,text="Recover the Crimson Hammersmith's Apron",finished=false}}
event("QUEST_LOG_UPDATE")
local serenity=assert(find(SERENITY),"held Sweet Serenity missing from Stratholme")
click(serenity)
assert(ui.selectedQuest==SERENITY and ui.heroFact:GetText():find("1 in log",1,true))
assert(ui.objectives.rows[1].text:GetText():find("Crimson Hammersmith's Apron",1,true))
assert(pin==keptPin and native==OPENED and writes==0)
held={};event("QUEST_REMOVED",SERENITY)
assert(not find(SERENITY) and not ui.selectedQuest,"removal must not turn a profession record into an offer")
print("PASS exact held Sweet Serenity counted in Stratholme without a speculative profession offer")
held={{questID=ID,title="Collection of Goods",level=60,isComplete=false}}
local oldLocale,oldItems=GetLocale,C_Item
local waterLabel="Eau sacrée de Stratholme"
GetLocale=function() return "frFR" end
C_Item=setmetatable({GetItemNameByID=function(id) if id==13180 then return waterLabel end end},{__index=oldItems})
local water=obj(nil,4,5,waterLabel..": 4/5") -- real API row shape without addon IDs
local cloth=obj(14047,39,40,"Étoffe runique: 39/40")
objectives[ID]={water,cloth}
event("QUEST_LOG_UPDATE")
local row=assert(find(ID),"exact held #97179 missing from Stratholme")
click(row)
assert(ui.mapButton:IsShown() and ui.mapButton.map==STRAT and not row.waypoint:IsShown())
assert(ui.objectives.rows[1].text:GetText():find("Collect Stratholme Holy Water",1,true))
click(ui.mapButton);assert(openToMap==STRAT and pin==keptPin and native==OPENED and writes==0)
openToMap=nil
local journey=ui.batchView
map=STRAT;event("ZONE_CHANGED_NEW_AREA");click(ui.batchTab)
if journey.dungeon.caption:GetText()=="Dungeons: off" then click(journey.dungeon) end
click(journey.start)
local plan=assert(AT.char.levelGuideBatchPilotRecords[guid])
local function planRow()
 for _,r in ipairs(journey.rows) do if r:IsShown() and r.info and r.info.id==ID then return r end end
end
assert(journey.nextQuest==ID and journey.mapNext:IsShown())
water.numFulfilled,water.finished,water.text=5,true,waterLabel..": 5/5"
event("QUEST_LOG_UPDATE")
local activeStep=assert(planRow())
assert(journey.nextQuest==ID and activeStep.info.status=="objectives"
    and not journey.mapNext:IsShown() and not activeStep.map:IsShown()
    and AT.char.levelGuideBatchPilotRecords[guid]==plan,
 "Journey offers a dead map after the only verified dungeon objective is complete")
water.numFulfilled,water.finished,water.text=4,false,waterLabel..": 4/5"
event("QUEST_LOG_UPDATE")
assert(journey.mapNext:IsShown() and AT.char.levelGuideBatchPilotRecords[guid]==plan)
map=HILL;event("ZONE_CHANGED_NEW_AREA");click(ui.tabs.dungeons)
assert(ui.selectedQuest==ID and ui.mapButton:IsShown())
water.numFulfilled,water.finished,water.text=5,true,waterLabel..": 5/5"
openToMap=nil
click(ui.mapButton);assert(openToMap==nil,"stale shown button incorrectly reopened Stratholme")
event("QUEST_LOG_UPDATE")
row=assert(find(ID));assert(not ui.mapButton:IsShown() and not row.waypoint:IsShown() and ui.art.artKey~=(tostring(STRAT)..":true"))
assert(ui.objectives.rows[1].text:GetText():find("Gather any remaining materials",1,true))
objectives[ID][3]=obj(13180,4,5,waterLabel..": 4/5")
event("QUEST_LOG_UPDATE")
assert(not ui.mapButton:IsShown() and ui.objectives.rows[1].text:GetText():find("Check holy water progress",1,true))
objectives[ID]={obj(nil,4,5,waterLabel..": 5/5"),cloth}
event("QUEST_LOG_UPDATE")
assert(not ui.mapButton:IsShown() and ui.objectives.rows[1].text:GetText():find("Check holy water progress",1,true))
objectives[ID]={obj(13180,4,5,waterLabel..": 4/5"),cloth}
event("QUEST_LOG_UPDATE")
assert(ui.mapButton:IsShown() and ui.mapButton.map==STRAT,"typed ID remains supported")
objectives[ID]={cloth}
event("QUEST_LOG_UPDATE")
assert(not ui.mapButton:IsShown() and ui.objectives.rows[1].text:GetText():find("Check holy water progress",1,true))
GetLocale,C_Item=oldLocale,oldItems
objectives[ID]={water,obj(14047,40,40,"Runecloth: 40/40")}
local ref=assert(AT.ForeverSupplementalTurnInReferences[ID][1])
assert(ref[1]==HILL and ref[5]==3539)
held[1].isComplete=1
offers[HILL]={{questID=ID,mapID=HILL,x=ref[2],y=ref[3],isQuestStart=false,inProgress=false}}
event("QUEST_LOG_UPDATE")
row=assert(find(ID));click(row)
assert(row.record.status=="Turn in" and ui.objectives.rows[1].text:GetText():find("Ott",1,true))
assert(ui.mapButton:IsShown() and ui.mapButton.map==HILL);click(ui.mapButton)
assert(openToMap==HILL and pin==keptPin and native==OPENED and writes==0)
openToMap=nil;click(ui.batchTab)
assert(journey.nextQuest==ID and journey.nextStatus=="turn_in" and journey.mapNext:IsShown())
click(journey.mapNext);assert(openToMap==HILL and AT.char.levelGuideBatchPilotRecords[guid]==plan)
click(ui.tabs.dungeons)
held={};event("QUEST_TURNED_IN",ID)
assert(not find(ID) and not ui.selectedQuest and pin==keptPin and writes==0)
UnitFactionGroup=function()return "Alliance" end
GetLocale,C_Item=oldLocale,oldItems
assert(not AT.ForeverDungeonsForQuest(7642),"Alliance counterpart not established")
print("PASS exact #97179 requires independently verified unfinished holy water for Stratholme; stale/missing/duplicate blocked; ready to Ott in Hillsbrad")


end

-- Exact Horde Scholomance return: the spawned recipient is not the outdoor starter.
AT.ToggleLevelGuide();AT.char={}
local ID,SCHOLO=97185,51103
guid,map,level="Player-123-6771",1420,60
maps[1420]={name="Tirisfal Glades",mapType=3}
maps[SCHOLO]={name="Scholomance",mapType=4}
C_Map.GetMapChildrenInfo=function(i,k) if i==1415 and k==4 then return {{name="Scholomance",mapID=SCHOLO}} end end
C_QuestLog.GetQuestUiMapID=function()return nil end
C_QuestLog.IsQuestFlaggedCompleted=function()return false end
UnitFactionGroup=function()return "Horde" end
held,offers={},{}
local keptPin={uiMapID=1420,position={GetXY=function()return .53,.55 end}}
pin,native=keptPin,OPENED
AT.ToggleLevelGuide();flush()
local ui=assert(env.NQTLevelGuide)
local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
local function event(e,id)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush()end
click(ui.tabs.dungeons)
if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
ui.search:SetText("Scholomance")
local area
for _,r in ipairs(ui.areas)do if r:IsShown() and r.place and r.place.name=="Scholomance" then area=r;break end end
click(area)
local function find(id)
 for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
end
assert(not find(ID),"no cold class offer")
held={{questID=ID,title="Justice and Retribution",level=60,isComplete=1}}
objectives[ID]={{type="item",itemID=276783,numRequired=1,numFulfilled=1,finished=true,text="Quest material: 1/1"},{type="item",itemID=18792,numRequired=1,numFulfilled=1,finished=true,text="Quest material: 1/1"}}
event("QUEST_LOG_UPDATE")
local row=assert(find(ID),"exact held #97185 missing from Scholomance")
click(row)
assert(row.record.status=="Turn in" and ui.objectives.rows[1].text:GetText():find("Darkreaver's Fallen Charger in Scholomance",1,true))
assert(not ui.mapButton:IsShown() and pin==keptPin and native==OPENED and writes==0)
held={};event("QUEST_TURNED_IN",ID)
assert(not find(ID) and not ui.selectedQuest and pin==keptPin and writes==0)
UnitFactionGroup=function()return "Alliance" end
print("PASS exact Horde #97185 names the spawned Scholomance hand-in without an outdoor pickup map or guessed location")


-- A real Stratholme objective is not a separately earned full reward.
do
 AT.ToggleLevelGuide();AT.char={}
 local ID,COMP,STRAT,EPL=84330,5305,51104,1423
 guid,map,level="Player-123-6861",EPL,59
 maps[EPL]={name="Eastern Plaguelands",mapType=3}
 maps[STRAT]={name="Stratholme",mapType=4}
 C_Map.GetMapChildrenInfo=function(i,k) if i==1415 and k==4 then return {{name="Stratholme",mapID=STRAT}} end end
 C_QuestLog.GetQuestUiMapID=function()return nil end
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 rewards[ID],rewards[COMP],trivial[ID],trivial[COMP]=6900,3200,false,false
 held={{questID=ID,title="A Wee Bit O' Necromancy",level=60,isComplete=false},
       {questID=COMP,title="Sweet Serenity",level=60,isComplete=false}}
 local function ob(item,n,name) return {type="item",itemID=item,numRequired=1,numFulfilled=n,finished=n==1,text=name..": "..n.."/1"} end
 objectives[ID]={ob(227690,0,"Necrotic Runestone"),ob(227687,0,"Orthas' Favorite Gold Tooth")}
 objectives[COMP]={ob(13351,0,"Crimson Hammersmith's Apron")}
 offers={}
 local kept={uiMapID=EPL,position={GetXY=function()return .53,.55 end}}
 pin,native=kept,OPENED
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local f=ui.batchView
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 local function event(e,id)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush()end
 click(ui.batchTab)
 if f.dungeon.caption:GetText()=="Dungeons: off" then click(f.dungeon) end
 click(f.bestAreas)
 local function dungeon()
  for _,r in ipairs(f.areaPicker.rows)do if r:IsShown() and r.item and r.item.kind=="dungeon" and r.item.name=="Stratholme" then return r end end
 end
 local function tab(name)
  for _,r in ipairs(frames)do if r.parent==f.areaPicker and r.caption and r.caption:GetText()==name and r:IsShown() then click(r);return end end
  error("missing forecast control "..name)
 end
 local function ranked(id)
  for _,r in ipairs(f.areaPicker.rows)do if r:IsShown() and r.item and r.item.id==id then return r end end
 end
 local function amount(x,n,d)
  assert(x and x.item.verified==n and x.item.deferredDungeonXP==d,("Stratholme amount: expected %s/%s observed %s/%s"):format(n,d,tostring(x and x.item.verified),tostring(x and x.item.deferredDungeonXP)))
 end
 local area=dungeon();amount(area,3200,1)
 click(area.preview)
 assert(ranked(ID) and ranked(ID).chart==STRAT and ranked(ID).item.dungeonXP=="mixed")
 objectives[ID][1]=ob(227690,1,"Necrotic Runestone")
 event("QUEST_LOG_UPDATE")
 assert(ranked(ID) and ranked(ID).chart==EPL and ranked(ID).item.dungeonXP=="mixed")
 tab("All areas");amount(dungeon(),3200,1)
 objectives[ID][2]=ob(227687,1,"Orthas' Favorite Gold Tooth")
 local ref=assert(AT.ForeverSupplementalTurnInReferences[ID][1])
 offers[EPL]={{questID=ID,mapID=EPL,x=ref[2],y=ref[3],isQuestStart=false,inProgress=false}}
 held[1].isComplete=1
 event("QUEST_LOG_UPDATE")
 area=dungeon();amount(area,10100,0)
 click(area.preview)
 assert(ranked(ID) and ranked(ID).chart==EPL and ranked(ID).item.action=="turn_in")
 held={held[2]};event("QUEST_TURNED_IN",ID)
 assert(not ranked(ID) and pin==kept and native==OPENED and writes==0)
 tab("All areas");amount(dungeon(),3200,0)
 print("PASS mixed Stratholme objective does not credit outside XP prematurely and the native ready payout stays actionable")
end
-- Real Razorfen Kraul escort: a failed active row is a retry notice,
-- never a recommended action or another grant of the quest reward.
do
 AT.ToggleLevelGuide();AT.char={}
 local WILLIX,RFK,BARRENS=1144,51105,1413
 guid,map,level="Player-123-6862",BARRENS,30
 maps[BARRENS]={name="The Barrens",mapType=3}
 maps[RFK]={name="Razorfen Kraul",mapType=4,parentMapID=BARRENS}
 C_Map.GetMapChildrenInfo=function(i,k) if i==1414 and k==4 then return {{name="Razorfen Kraul",mapID=RFK}} end end
 C_QuestLog.GetQuestUiMapID=function(q) if q==WILLIX then return RFK end end
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 local failed=false
 C_QuestLog.IsFailed=function(q)return q==WILLIX and failed end
 rewards[WILLIX],trivial[WILLIX]=2700,false
 local function alive()return {questID=WILLIX,title="Willix the Importer",level=30,isComplete=false} end
 held={alive()}
 objectives[WILLIX]={{type="event",text="Escort Willix the Importer",finished=false}}
 offers={}
 local kept={uiMapID=BARRENS,position={GetXY=function()return .44,.28 end}}
 pin,native=kept,OPENED
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 local function event(e,id)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush()end
 local function row()
  for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==WILLIX then return r end end
 end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 ui.search:SetText("Razorfen Kraul")
 local area
 for _,r in ipairs(ui.areas)do
  if r:IsShown() and r.place and r.place.name=="Razorfen Kraul" then area=r;break end
 end
 click(area);click(assert(row(),"real held Willix missing in active dungeon"))
 assert(ui.selectedQuest==WILLIX and ui.mapButton:IsShown(),"active escort has its dungeon map")
 failed=true; event("QUEST_LOG_UPDATE")
 local failedRow=assert(row(),"the failed active Razorfen Kraul escort disappeared instead of showing its retry hint")
 assert(failedRow.record.journeyFailed and ui.selectedQuest==WILLIX
     and ui.heroAction:GetText():find("Quest failed",1,true)
     and not ui.mapButton:IsShown() and not ui.nextDungeonMap:IsShown())
 local s=AT.SummarizeLevelGuideArea(area.place,{failedRow.record},"dungeons")
 assert(s.confirmed==0 and s.availableXP==0 and pin==kept and writes==0)
 ;(function()
 local oldDisabled=C_QuestLog.IsQuestDisabledForSession
 local disabled
 C_QuestLog.IsQuestDisabledForSession=function(q)if q==WILLIX then return disabled end end
 local function reopen()click(ui.tabs.zones);click(ui.tabs.dungeons)end
 local stale=ui.result
 failed=nil;reopen()
 assert(ui.result==stale and row().record.journeyFailed,"unknown native state cannot recover the escort")
 failed=false;disabled=true;reopen()
 assert(not row() or row().record.journeyFailed or row().record.journeyUnavailable,"an explicitly disabled escort cannot recover")
 local beforeRecovery=ui.result
 disabled=false;reopen()
 assert(ui.result~=beforeRecovery and row() and not row().record.journeyFailed,"Dungeons must reflect exact escort recovery before its quest event")
 click(assert(row()));assert(ui.mapButton:IsShown() and pin==kept and writes==0)
 C_QuestLog.IsQuestDisabledForSession=oldDisabled
 failed=true;event("QUEST_LOG_UPDATE")
 end)()
 held={};event("QUEST_REMOVED",WILLIX)
 assert(not row() and not ui.selectedQuest)
 failed=false;held={alive()};event("QUEST_ACCEPTED",WILLIX)
 click(assert(row(),"reaccepted Willix did not recover its walkthrough"))
 assert(not row().record.journeyFailed and ui.selectedQuest==WILLIX and ui.mapButton:IsShown())
 assert(pin==kept and native==OPENED and writes==0)
 print("PASS failed held Willix stays readable with no actionable XP/Map, and fresh reaccept recovers")
 local sideBefore=UnitFactionGroup
 for _,case in ipairs({{96264,"Alliance"},{79360,"Horde"}}) do
  local id,side=unpack(case)
  UnitFactionGroup=function()return side end
  held={{questID=id,title="Elemental Aid",level=33,isComplete=false}}
  objectives[id]={{type="item",itemID=274463,text="Recover the quilboar's plans",finished=false}}
  event("QUEST_LOG_UPDATE")
  local function elemental()
   for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then return r end end
  end
  click(assert(elemental(),"held Elemental Aid missing from Razorfen Kraul #"..id))
  assert(ui.selectedQuest==id and ui.heroFact:GetText():find("1 in log",1,true),"dungeon count must include exact held quest")
  assert(pin==kept and native==OPENED and writes==0)
 end
 UnitFactionGroup=sideBefore
 print("PASS both faction Elemental Aid IDs appear/count in Razorfen Kraul from native objectives")

end
do
 AT.ToggleLevelGuide();AT.char={}
 local QID,BRD,MARA,FEL=81790,51106,51107,1448
 guid,map,level="Player-123-6863",FEL,53
 UnitClass=function() return "Paladin","PALADIN",2 end
 maps[FEL]={name="Felwood",mapType=3}
 maps[BRD]={name="Blackrock Depths",mapType=4,parentMapID=1428}
 maps[MARA]={name="Maraudon",mapType=4,parentMapID=1443}
 C_Map.GetMapChildrenInfo=function(i,k)
  if k~=4 then return end
  if i==1415 then return {{name="Blackrock Depths",mapID=BRD}} end
  if i==1414 then return {{name="Maraudon",mapID=MARA}} end
 end
 C_QuestLog.GetQuestUiMapID=function(q)if q==QID then return BRD end end
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 C_QuestLog.IsFailed=function()return false end
 local d=assert(AT.ForeverLevelGuideQuests[QID])
 assert(d[10][1][2]==220166 and d[10][2][2]==220167 and d[10][3][2]==220168 and d[10][4][2]==220169)
 held={{questID=QID,title=d[9],level=d[2],isComplete=false}}
 offers={}
 local function objective(id,name,n,need)
  return {itemID=id,type="item",numFulfilled=n,numRequired=need,finished=n==need,text=name..": "..n.."/"..need}
 end
 local core=objective(220166,"Fiery Infernal Core",2,3)
 local dust=objective(220167,"Shimmering Grave Dust",0,1)
 local lager=objective(220168,"Triple-Brewed Molten Lager",0,1)
 local symbol=objective(220169,"Symbol of Faith",0,1)
 objectives[QID]={core,dust,lager,symbol}
 local kept={uiMapID=FEL,position={GetXY=function()return .52,.55 end}}
 pin,native=kept,OPENED;openToMap=nil
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 local function event(e,id)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,id);flush()end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 local function browse(name)
  ui.search:SetText(name)
  for _,a in ipairs(ui.areas) do if a:IsShown() and a.place and a.place.name==name then click(a);break end end
  for _,r in ipairs(ui.quests) do
   if r:IsShown() and r.record and r.record.id==QID then click(r);return r end
  end
  error("missing held Materials of Significance in "..name)
 end
 local function finish(o)
  o.numFulfilled,o.finished=o.numRequired,true
  o.text=o.text:gsub(": %d+/%d+$",": "..o.numRequired.."/"..o.numRequired)
 end
 browse("Blackrock Depths")
 assert(ui.mapButton:IsShown() and ui.mapButton.map==BRD)
 finish(lager)
 ui.mapButton.scripts.OnClick(ui.mapButton,"LeftButton")
 assert(not openToMap,"after lager purchase the stale map opened Blackrock Depths")
 event("QUEST_LOG_UPDATE",QID)
 assert(ui.selectedQuest==QID and not ui.mapButton:IsShown())
 browse("Maraudon")
 assert(ui.mapButton:IsShown() and ui.mapButton.map==MARA)
 finish(dust);event("QUEST_LOG_UPDATE",QID)
 assert(ui.selectedQuest==QID and not ui.mapButton:IsShown()
    and ui.heroAction:GetText():find("remaining",1,true))
 finish(core);finish(symbol);held[1].isComplete=1
 local ref=assert(AT.ForeverSupplementalTurnInReferences[QID][1])
 assert(ref[1]==FEL and ref[5]==221636 and ref[7]=="Gregory")
 offers[FEL]={{questID=QID,mapID=FEL,x=ref[2],y=ref[3],isQuestStart=false,inProgress=false}}
 event("QUEST_LOG_UPDATE",QID)
 browse("Maraudon")
 assert(ui.mapButton:IsShown() and ui.mapButton.map==FEL)
 click(ui.mapButton)
 assert(openToMap==FEL and pin==kept and native==OPENED and writes==0)
 print("PASS exact dungeon ingredients and outdoor Materials of Significance hand-in, no obsolete or guessed chart")
end

;(function()
 AT.ToggleLevelGuide();AT.char={}
 local QID,ULD=2398,51183 -- fixture-discovered map, no production chart claim
 guid,map,level="Player-123-7831",1418,40
 maps[1418]={name="Badlands",mapType=3}
 maps[ULD]={name="Uldaman",mapType=4,parentMapID=1418}
 C_Map.GetMapChildrenInfo=function(i,k)if i==1415 and k==4 then return {{name="Uldaman",mapID=ULD}} end end
 C_QuestLog.GetQuestUiMapID=function()return nil end
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 C_QuestLog.IsFailed=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 UnitFactionGroup=function()return "Alliance" end
 local d=assert(AT.ForeverLevelGuideQuests[QID])
 local ref=assert(AT.ForeverTurnInAreaReferences[QID])
 assert(ref[1]=="Dig Two, Uldaman" and ref[2]=="Baelog")
 held={{questID=QID,title=d[9],level=d[2],isComplete=true}}
 offers={}
 local kept={uiMapID=1418,position={GetXY=function()return .52,.55 end}}
 pin,native=kept,OPENED;openToMap=nil
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 ui.search:SetText("Uldaman")
 for _,a in ipairs(ui.areas) do if a:IsShown() and a.place and a.place.name=="Uldaman" then click(a);break end end
 local function find()
  for _,r in ipairs(ui.quests) do if r:IsShown() and r.record and r.record.id==QID then return r end end
 end
 local row=assert(find());click(row)
 assert(row.record.status=="Turn in")
 local action=ui.objectives.rows[1].text:GetText()
 assert(action:find("Baelog",1,true) and action:find("Dig Two, Uldaman",1,true),
  "live ready Uldaman quest hides exact named Dig Two receiver ("..action..")")
 local unrelated=AT.GetDungeonGuideWalkthrough(row.record,{kind="dungeon",name="Maraudon"})
 assert(not unrelated[1].text:find("Dig Two",1,true),"the verified note belongs only to Uldaman")
 UnitFactionGroup=function()return "Horde" end
 local opposite=AT.GetDungeonGuideWalkthrough(row.record,{kind="dungeon",name="Uldaman"})
 assert(not opposite[1].text:find("Dig Two",1,true),"the Alliance reference must not leak to Horde")
 UnitFactionGroup=function()return "Alliance" end
 held={};ui.scripts.OnEvent(ui,"QUEST_TURNED_IN",QID);flush()
 assert(not find() and not ui.selectedQuest, "a turned-in quest cannot keep displaying the ready hint")
 assert(pin==kept and native==OPENED and writes==0 and not openToMap)
 print("PASS exact ready Uldaman Baelog Dig Two reference, never a floor/pin claim")
end)()

;(function()
 AT.ToggleLevelGuide();AT.char={}
 local QID,DM,FER=7463,51184,1444 -- DM chart token in fixture only
 guid,map,level="Player-123-7841",FER,60
 maps[FER]={name="Feralas",mapType=3}
 maps[DM]={name="Dire Maul",mapType=4,parentMapID=FER}
 C_Map.GetMapChildrenInfo=function(i,k)if i==1414 and k==4 then return {{name="Dire Maul",mapID=DM}} end end
 C_QuestLog.GetQuestUiMapID=function()return nil end
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 C_QuestLog.IsFailed=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 UnitFactionGroup=function()return "Alliance" end
 UnitClass=function()return "Mage","MAGE",8 end
 local d=assert(AT.ForeverLevelGuideQuests[QID])
 local ref=assert(AT.ForeverTurnInAreaReferences[QID])
 assert(ref[1]=="Dire Maul, the Athenaeum" and ref[2]=="Lorekeeper Lydros" and d[10][1][2]==18299)
 held={{questID=QID,title=d[9],level=d[2],isComplete=false}}
 local hyd={itemID=18299,type="item",numRequired=1,numFulfilled=0,finished=false,text="Hydrospawn Essence: 0/1"}
 objectives[QID]={hyd}
 offers={}
 local kept={uiMapID=FER,position={GetXY=function()return .52,.55 end}}
 pin,native=kept,OPENED;openToMap=nil
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 local function update(e)assert(ui.events[e]);ui.scripts.OnEvent(ui,e,QID);flush()end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 ui.search:SetText("Dire Maul")
 for _,a in ipairs(ui.areas) do if a:IsShown() and a.place and a.place.name=="Dire Maul" then click(a);break end end
 local function find()
  for _,r in ipairs(ui.quests) do if r:IsShown() and r.record and r.record.id==QID then return r end end
 end
 local row=assert(find());click(row)
 assert(row.record.status=="In log" and not ui.objectives.rows[1].text:GetText():find("Turn in at Lorekeeper",1,true))
 local preview=false
 for _,r in ipairs(ui.objectives.rows) do
  local line=r.text:GetText() or ""
  if r:IsShown() and line:find("Lorekeeper Lydros",1,true) and line:find("Dire Maul, the Athenaeum",1,true) then preview=true end
 end
 assert(preview,"active Arcane Refreshment missing exact future turn-in preview")
 held[1].isComplete=true;hyd.numFulfilled,hyd.finished,hyd.text=1,true,"Hydrospawn Essence: 1/1"
 update("QUEST_LOG_UPDATE")
 row=assert(find());click(row)
 assert(row.record.status=="Turn in")
 local action=ui.objectives.rows[1].text:GetText()
 assert(action:find("Lorekeeper Lydros",1,true) and action:find("Dire Maul, the Athenaeum",1,true),
  "live ready Arcane Refreshment hides exact Athenaeum recipient ("..action..")")
 local unrelated=AT.GetDungeonGuideWalkthrough(row.record,{kind="dungeon",name="Scholomance"})
 assert(not unrelated[1].text:find("the Athenaeum",1,true),"ready subarea is scoped to its named dungeon")
 held={};update("QUEST_TURNED_IN")
 assert(not find() and not ui.selectedQuest and pin==kept and native==OPENED and writes==0 and not openToMap)
 print("PASS held Arcane Refreshment becomes ready for exact Lorekeeper Lydros at the Athenaeum, no floor or route derived")
end)()

;(function()
 AT.ToggleLevelGuide();AT.char={}
 local ID=1098
 guid,map,level="Player-123-7831",1421,23
 maps[1421]={name="Silverpine Forest",mapType=3}
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.ReadyForTurnIn=function()return false end
 UnitFactionGroup=function()return "Horde" end
 local d=assert(AT.ForeverLevelGuideQuests[ID])
 local ref=assert(AT.ForeverTurnInAreaReferences[ID])
 assert(ref[1]=="Shadowfang Keep" and ref[2]=="Deathstalker Vincent" and ref[4]==2)
 held={{questID=ID,title=d[9],level=d[2],isComplete=false,isHeader=false}}
 offers={}
 local kept={uiMapID=1421,position={GetXY=function()return .52,.55 end}}
 local priorWrites=writes
 pin,native=kept,OPENED;openToMap=nil
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 ui.search:SetText("Shadowfang")
 for _,a in ipairs(ui.areas) do if a:IsShown() and a.place and a.place.name=="Shadowfang Keep" then click(a);break end end
 local found
 for _,r in ipairs(ui.quests) do if r:IsShown() and r.record and r.record.id==ID then found=r;break end end
 assert(found and found.record.status=="In log","expected native held Deathstalkers in Shadowfang")
 click(found)
 assert(ui.selectedQuest==ID and ui.objectives.scroll:IsShown())
 local function visibleHandoff()
  for _,r in ipairs(ui.objectives.rows) do
   if r:IsShown() and r.text:GetText():find("When the quest is ready, look for Deathstalker Vincent in Shadowfang Keep.",1,true) then return true end
  end
 end
 assert(visibleHandoff(),"Shadowfang walkthrough fails to show the verified next recipient while the quest is still active")
 local function note(p)
  for _,r in ipairs(AT.GetDungeonGuideWalkthrough(found.record,{kind="dungeon",name=p})) do
   if r.text:find("Deathstalker Vincent",1,true) then return true end
  end
 end
 assert(not note("Maraudon"))
 UnitFactionGroup=function()return "Alliance" end
 assert(not note("Shadowfang Keep"))
 assert(pin==kept and native==OPENED and writes==priorWrites and not openToMap,"passive walkthrough must not create a route")
 print("PASS exact #1098 Shadowfang active progression, correct faction/instance and no waypoint")
end)()
;(function()
 AT.ToggleLevelGuide();AT.char={}
 local ID=5722
 guid,map,level="Player-123-7837",1454,15
 maps[1454]={name="Orgrimmar",mapType=3}
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 local ready=false
 C_QuestLog.ReadyForTurnIn=function(q)return q==ID and ready end
 UnitFactionGroup=function()return "Horde" end
 assert(loadfile("NQT/LevelGuideObjectiveText.lua"))("NQT",AT)
 local d=assert(AT.ForeverLevelGuideQuests[ID])
 local goal=assert(AT.LevelGuideObjectiveSummaries[ID])
 assert(goal:find("Maur Grimtotem's corpse",1,true) and AT.ForeverDungeonsForQuest(ID)[1]=="Ragefire Chasm")
 held={{questID=ID,title=d[9],level=d[2],isComplete=false,isHeader=false}}
 objectives[ID]=nil;offers={}
 local kept={uiMapID=1454,position={GetXY=function()return .52,.55 end}}
 local priorWrites=writes
 pin,native=kept,OPENED;openToMap=nil
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 local function update()ui.scripts.OnEvent(ui,"QUEST_LOG_UPDATE");flush()end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 ui.search:SetText("Ragefire")
 for _,a in ipairs(ui.areas) do if a:IsShown() and a.place and a.place.name=="Ragefire Chasm" then click(a);break end end
 local found
 for _,r in ipairs(ui.quests) do if r:IsShown() and r.record and r.record.id==ID then found=r;break end end
 assert(found and found.record.status=="In log","expected native held Searching for the Lost Satchel")
 click(found)
 local function top()return ui.objectives.rows[1].text:GetText()end
 assert(top():find(goal,1,true),"missing exact Ragefire objective in the top guided action when native objective rows are cold")
 objectives[ID]={{type="object",finished=false,text="Search Maur Grimtotem"}}
 update()
 assert(top():find("Next objective: Search Maur Grimtotem",1,true),"live objective must beat the static summary")
 objectives[ID]={{type="object",finished=true,text="Maur Grimtotem found"}}
 update()
 assert(not top():find(goal,1,true),"completed native objectives must not reset to the static summary")
 ready=true;held[1].isComplete=true;update()
 assert(top():find("Turn in at Maur Grimtotem in Ragefire Chasm",1,true),"native readiness must replace the objective with the exact recipient")
 assert(pin==kept and native==OPENED and writes==priorWrites and not openToMap,"passive walkthrough must not create a route")
 print("PASS #5722 Ragefire objective fallback, live progress and ready handoff without navigation")
end)()
;(function()
 AT.ToggleLevelGuide();AT.char={}
 local ID=7046
 guid,map,level="Player-123-8346",1443,49
 maps[1443]={name="Desolace",mapType=3}
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 local ready,failed=false,false
 C_QuestLog.ReadyForTurnIn=function(q)return q==ID and ready end
 C_QuestLog.IsFailed=function(q)return q==ID and failed end
 UnitFactionGroup=function()return "Alliance" end
 local d=assert(AT.ForeverLevelGuideQuests[ID])
 local goal=assert(AT.LevelGuideObjectiveSummaries[ID])
 assert(goal:find("when the ritual is complete",1,true)
  and AT.ForeverDungeonsForQuest(ID)[1]=="Maraudon")
 held={{questID=ID,title=d[9],level=d[2],isComplete=false,isHeader=false}}
 objectives[ID]={};offers={}
 local kept={uiMapID=1443,position={GetXY=function()return .52,.55 end}}
 local priorWrites=writes
 pin,native=kept,OPENED;openToMap=nil
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 local function update()ui.scripts.OnEvent(ui,"QUEST_LOG_UPDATE");flush()end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 ui.search:SetText("Maraudon")
 for _,a in ipairs(ui.areas) do if a:IsShown() and a.place and a.place.name=="Maraudon" then click(a);break end end
 local found
 for _,r in ipairs(ui.quests) do if r:IsShown() and r.record and r.record.id==ID then found=r;break end end
 assert(found and found.record.status=="In log","expected native held The Scepter of Celebras")
 click(found)
 local function top()return ui.objectives.rows[1].text:GetText()end
 assert(top():find(goal,1,true),"Maraudon top step does not explain the scripted ritual when native objective rows are empty")
 objectives[ID]={{type="object",finished=false,text="Complete the ritual"}}
 update()
 assert(top():find("Next objective: Complete the ritual",1,true),"live ritual progress should override the recorded goal")
 failed=true;objectives[ID]={};update()
 assert(top():find("Quest failed",1,true) and not top():find(goal,1,true),"recorded ritual must not cover a native failure")
 failed=false;ready=true;held[1].isComplete=true;update()
 assert(top():find("Turn in at Celebras the Redeemed in Maraudon",1,true),"verified ready handoff should replace ritual guidance")
 assert(pin==kept and native==OPENED and writes==priorWrites and not openToMap,"passive walkthrough must not create a route")
 print("PASS exact #7046 Maraudon ritual goal with native progress, failure and ready precedence")
end)()
;(function()
local sunkenCases={
 {9053,22444,"Unlock the secrets of the altar at the bottom of Sunken Temple, then recover a Putrid Vine from the guardian."},
 {3446,10466,"Bring Marvon's token to the Altar of Hakkar"},

 {3528,10662,"Obtain the Filled Egg of Hakkar in Sunken Temple"},
 {1446,6212,"Obtain the Head of Jammal'an in Sunken Temple"},
 {4143,11318,"Collect 5 samples of Atal'ai Haze in Sunken Temple"},
 {4146,11318,"Collect 5 samples of Atal'ai Haze in Sunken Temple and keep the Unloaded Zapper for Larion"},
 {3447,false,"Start at the main altar and use its lights as clues to the six serpent statues"},
}
for _,c in ipairs(sunkenCases) do
 local ID,item,caption=unpack(c)
 if ID==3528 or not os.getenv("NQT_SUNKEN_CASE") or tonumber(os.getenv("NQT_SUNKEN_CASE"))==ID then
 AT.ToggleLevelGuide();AT.char={}
 guid,map,level="Player-123-"..ID,1446,53
 UnitFactionGroup=function()return "Alliance"end
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 local ready=false
 C_QuestLog.ReadyForTurnIn=function(q)return ready and q==ID end
 C_QuestLog.IsFailed=function()return false end
 local d=assert(AT.ForeverLevelGuideQuests[ID])
 assert(AT.ForeverDungeonsForQuest(ID)[1]=="Sunken Temple")
 if item then assert(d[10][ID==4146 and 2 or 1][2]==item) end
 if ID==4146 then assert(d[10][1][2]==11319 and d[10][2][3]==5) end
 held={{questID=ID,title=d[9],level=d[2],isComplete=false,isHeader=false}}
 objectives[ID]=nil;offers={}
 local kept={uiMapID=1446,position={GetXY=function()return .55,.55 end}}
 local priorWrites=writes
 pin,native=kept,OPENED;openToMap=nil
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 local function update()ui.scripts.OnEvent(ui,"QUEST_LOG_UPDATE");flush()end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 ui.search:SetText("Sunken Temple")
 local area
 for _,a in ipairs(ui.areas) do if a:IsShown() and a.place and a.place.name=="Sunken Temple" then area=a;break end end
 click(area)
 local found
 for _,r in ipairs(ui.quests) do if r:IsShown() and r.record and r.record.id==ID then found=r;break end end
 click(found)
 local function top()return ui.objectives.rows[1].text:GetText()end
 assert(top():find(caption,1,true),"cold data must show the objective, not the outdoor hand-in")
 if ID==3528 then
  local action=top()
  local trigger=action:find("Use the Egg of Hakkar in the Sanctum of the Fallen God",1,true)
  local flames=action:find("extinguish the eternal flames with Hakkari blood",1,true)
  local avatar=action:find("defeat the Avatar of Hakkar",1,true)
  assert(trigger and flames and avatar and trigger<flames and flames<avatar,
   "The God Hakkar walkthrough left out the native ritual needed to obtain the Filled Egg")
 end
 objectives[ID]={{type=item and "item" or "event",itemID=item or nil,finished=false,text="Live item objective: 0/1"}}
 update()
 assert(top():find("Next objective: Live item objective: 0/1",1,true),"live objective overrides the cold guidance")
 objectives[ID]={{type=item and "item" or "event",itemID=item or nil,finished=true,text="Live item objective: 1/1"}}
 update()
 assert(not top():find(caption,1,true),"finished native objective must not return to cold guidance")
 if ID==9053 then
  assert(not top():find("Torwa Pathfinder",1,true),"finished objective alone does not authorize handoff")
  local before=IsInInstance
  IsInInstance=function()return true,"party" end
  ready=true;update()
  assert(top()=="1. Bring the Putrid Vine to Torwa Pathfinder.","missing native Putrid Vine handoff: "..top())
  IsInInstance=before
 end
 if ID==4143 or ID==4146 then
  local expected=ID==4143 and "Bring 5 samples of Atal'ai Haze to Muigin in Un'Goro Crater." or "Bring the Unloaded Zapper and 5 samples of Atal'ai Haze to Larion in Marshal's Refuge."
  assert(top()~="1. "..expected,"finished item alone is not quest readiness")
  local before=IsInInstance
  IsInInstance=function()return true,"party" end
  ready=true;update()
  assert(top()=="1. "..expected,"missing exact native handoff #"..ID..": "..top())
  IsInInstance=before
 end
 if ID==1446 then
  assert(not top():find("Atal'ai Exile",1,true),"objective completion alone cannot authorize handoff")
  local before=IsInInstance
  IsInInstance=function()return true,"party" end
  ready=true;update()
  assert(top()=="1. Bring the Head of Jammal'an to the Atal'ai Exile in The Hinterlands.","missing Jammal'an native handoff: "..top())
  IsInInstance=before
 end
 if ID==3528 then
  assert(not top():find("Yeh'kinya",1,true),"finished objective alone cannot unlock the verified handoff")
  local outdoorState=IsInInstance
  IsInInstance=function()return true,"party" end
  ready=true;update()
  assert(top()=="1. Turn in the Filled Egg of Hakkar to Yeh'kinya in Tanaris.",
   "Sunken Temple Dungeons lacks the verified outdoor handoff after native readiness: "..top())
  local scoped={id=ID,status="Turn in",held=true,confirmed=true}
  local function step(quest,area)return AT.GetDungeonGuideWalkthrough(quest,{kind="dungeon",name=area})[1].text end
  assert(not step(scoped,"Zul'Farrak"):find("Yeh'kinya",1,true),"another dungeon must not inherit the exact handoff")
  scoped.journeyDialogActor="Observed receiver"
  assert(step(scoped,"Sunken Temple")=="1. Turn in to Observed receiver.","native recipient takes precedence")
  scoped.journeyDialogActor=nil;scoped.journeyUnavailable=true
  assert(not step(scoped,"Sunken Temple"):find("Yeh'kinya",1,true),"unavailable quest cannot offer a handoff")
  IsInInstance=outdoorState
 end
 assert(pin==kept and native==OPENED and writes==priorWrites and not openToMap,"passive walkthrough must not change navigation")
 print("PASS exact Sunken Temple Level Guide cold objective, live progress, existing waypoint",ID)
 end
end
end)()

;(function()
 AT.ToggleLevelGuide();AT.char={}
 local id,DM,BRS=8949,51199,51200
 guid,map,level="Player-123-8949",1444,60
 maps[DM]={name="Dire Maul",mapType=4,parentMapID=1444}
 maps[BRS]={name="Blackrock Spire",mapType=4,parentMapID=1428}
 C_Map.GetMapChildrenInfo=function(i,k)
  if k==4 and i==1414 then return {{name="Dire Maul",mapID=DM}} end
  if k==4 and i==1415 then return {{name="Blackrock Spire",mapID=BRS}} end
 end
 C_QuestLog.GetQuestUiMapID=function() end
 C_QuestLog.IsQuestFlaggedCompleted=function()return false end
 C_QuestLog.IsQuestDisabledForSession=function()return false end
 C_QuestLog.IsFailed=function()return false end
 local ready=false
 C_QuestLog.ReadyForTurnIn=function(q)return q==id and ready end
 local oldInstance=IsInInstance
 IsInInstance=function()return true,"party" end
 local log={questID=id,title="Falrin's Vendetta",level=60,isComplete=false}
 local obj={itemID=21982,type="item",numRequired=25,numFulfilled=21,finished=false,text="Ogre Warbeads: 21/25"}
 held,offers={log},{}
 objectives[id]={obj}
 local kept={uiMapID=1444,position={GetXY=function()return .52,.55 end}}
 local before=writes
 pin,native=kept,OPENED;openToMap=nil
 AT.ToggleLevelGuide();flush()
 local ui=assert(env.NQTLevelGuide)
 local function click(b)assert(b and b:IsShown());b.scripts.OnClick(b,"LeftButton");flush()end
 click(ui.tabs.dungeons)
 if ui.inQuestLog:GetChecked() then ui.inQuestLog:SetChecked(false);click(ui.inQuestLog) end
 local function visit(name,expect)
  ui.search:SetText(name)
  for _,a in ipairs(ui.areas) do if a:IsShown() and a.place and a.place.name==name then click(a);break end end
  local row
  for _,r in ipairs(ui.quests)do if r:IsShown() and r.record and r.record.id==id then row=r;break end end
  if not expect then assert(not row,"catalog is not an offer");return end
  click(assert(row,"held Falrin's Vendetta missing in "..name))
  assert(ui.heroFact:GetText():find("1 in log",1,true))
  return ui.objectives.rows[1].text:GetText(),row.record
 end
 visit("Dire Maul",true)
 local action,row=visit("Blackrock Spire",true)
 assert(row.status=="In log" and action:find("21/25",1,true))
 assert(AT.ForeverDungeonForQuest(id)=="Dire Maul","preserve default classification")
 ready=true;obj.numFulfilled=25;obj.finished=true;obj.text="Ogre Warbeads: 25/25"
 ui.scripts.OnEvent(ui,"QUEST_LOG_UPDATE");flush()
 for _,name in ipairs({"Blackrock Spire","Dire Maul"}) do
  local text,record=visit(name,true)
  assert(record.status=="Turn in" and text:find("Falrin Treeshaper in the Athenaeum in Dire Maul",1,true))
  assert(not ui.mapButton:IsShown() or ui.mapButton.map~=BRS,"Blackrock objective chart cannot become the hand-in chart")
 end
 held={};ui.scripts.OnEvent(ui,"QUEST_REMOVED",id);flush()
 visit("Blackrock Spire",false);visit("Dire Maul",false)
 assert(pin==kept and native==OPENED and writes==before and not openToMap)
 IsInInstance=oldInstance
 print("PASS Falrin's Vendetta appears in both objective dungeons, while Dire Maul is the sole hand-in")
end)()
