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




local level,loc,guid=50,1446,"Player-123-5151"
local stamp=1796011000
GetServerTime=function()stamp=stamp+1;return stamp end
local held,completed,rewards,objectives={}, {}, {}, {}
local pin,native,manual,writes=nil,0,0,0
UnitLevel=function()return level end
UnitRace=function()return "Orc","Orc",2 end
UnitClass=function()return "Hunter","HUNTER",3 end
UnitFactionGroup=function()return "Horde" end
UnitGUID=function()return guid end
GetQuestGreenRange=function()return 9 end
IsInInstance=function()return false end
IsIndoors=function()return false end
C_Map.GetBestMapForUnit=function()return loc end
C_Map.GetMapInfo=function(m)if m==1446 then return {name="Tanaris",mapType=3} elseif m==1449 then return {name="Un'Goro Crater",mapType=3} end end
C_Map.GetMapWorldSize=function()return 4000,3500 end
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return native end,SetSuperTrackedQuestID=function()writes=writes+1 end}
AcceptQuest=function()writes=writes+1 end
C_QuestLog={
  IsQuestFlaggedCompleted=function(id)return completed[id]==true end,
  IsOnQuest=function(id)for _,q in ipairs(held)do if q.questID==id then return true end end;return false end,
  GetNumQuestLogEntries=function()return #held,#held end,GetInfo=function(i)return held[i] end,
  GetMaxNumQuests=function()return 25 end,
  GetQuestRewardXP=function(id)return rewards[id] end,
  GetQuestObjectives=function(id)return objectives[id] end,
  GetQuestsOnMap=function()return {} end,
  GetQuestUiMapID=function()return 1446 end,
  GetNextWaypointForMap=function(id,m)if C_QuestLog.IsOnQuest(id) and m==1446 then return .58,.55 end end,
  AddQuestWatch=function()writes=writes+1 end,
}
AT.db={enabled=true,questHUDEnabled=true}
AT.HasPriorityWaypoint=function()return pin~=nil end
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual>0 and manual or native,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1 end
AT.SetLevelGuideWaypoint=function()writes=writes+1 end
for _,name in ipairs({"DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","EverlootDrops","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","LevelGuide"})do
 assert(loadfile("NQT/"..name..".lua"))("NQT",AT)
end
local FAST,XP,SNOOZE=8366,5863,8365
local function add(id)
 local q=AT.ForeverLevelGuideQuests[id]
 held[#held+1]={questID=id,title=q[9],level=q[2]}
end
local function ob(type,id,total,fulfilled)
 return {type=type,itemID=type=="item" and id or nil,npcID=type=="monster" and id or nil,
  numRequired=total,numFulfilled=fulfilled,finished=total==fulfilled}
end
add(FAST);add(XP);add(SNOOZE)
objectives[FAST]={ob("monster",7855,10,9),ob("monster",7856,10,10),ob("monster",7857,10,10),ob("monster",7858,10,10)}
objectives[XP]={ob("monster",5474,10,6),ob("monster",5472,10,10),ob("monster",12046,1,1)}
objectives[SNOOZE]={ob("item",20519,20,0)}
for _,q in ipairs({FAST,XP,SNOOZE})do rewards[q]=assert(AT.NQTDB.GuideMeasuredQuestXP[q][50]) end
local function newPlan(expected)
 local r=AT.BuildLevelGuide()
 for _,p in ipairs(r.places)do
  if p.id=="zone:1446" then
   local b=AT.BuildJourneyRecommendations({places={p}}, {zoneID=1446,freeSlots=22,strategy=expected})
   return b.next and b.next.id
  end
 end
end
assert(newPlan("balanced")==FAST and newPlan("quick")==FAST and newPlan("experience")==XP,
 "use real contrasting remaining work and recorded XP before exercising Journey")
local function click(o)
 assert(o and o:IsShown() and o.scripts.OnClick,"missing action")
 o.scripts.OnClick(o,"LeftButton")
end
local w,f
local function bind()
 w=assert(env.NQTLevelGuide);f=assert(w.batchView)
end
local function row(q)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==q then return r end end
end
local function saved()return AT.char.levelGuideBatchPilotRecords[guid] end
AT.ToggleLevelGuide();bind()
assert(f.nextQuest==FAST and f.strategy.caption:GetText()=="Plan: Balanced")
click(f.start)
assert(saved() and saved().ids[1]==FAST and #saved().ids==3)
click(row(SNOOZE).skip)
assert(saved().skipped[SNOOZE] and row(SNOOZE).info.status=="skipped")
-- Selection does not touch the player's already-active map pin/native/manual
-- quest state, whether or not the newly suggested quest can be tracked.
pin={uiMapID=1446,position={GetXY=function()return .66,.4 end}}
local originalPin=pin
native,manual=FAST,FAST
f:Update()
local choices=saved().batch
click(f.strategy)
assert(f.nextQuest==FAST and f.strategy.caption:GetText()=="Plan: Quick")
click(f.strategy)
assert(f.nextQuest==XP and f.rows[1].info.id==XP and f.strategy.caption:GetText()=="Plan: XP",
 "saved Journey must immediately apply the new ranking without rebuilding")
assert(saved().strategy=="experience" and saved().batch==choices and saved().skipped[SNOOZE] and #saved().ids==3)
assert(row(SNOOZE).info.status=="skipped" and not f.trackNext:IsShown())
assert(pin==originalPin and native==FAST and manual==FAST and writes==0)
loc=1449;w.scripts.OnEvent(w,"ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==FAST and saved().strategy=="experience" and #saved().ids==3,
 "a different zone cannot use its local scoring evidence to reorder the saved Tanaris plan")
loc=1446;w.scripts.OnEvent(w,"ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==XP and saved().skipped[SNOOZE],"returning to the plan's map reapplies its strategy")
-- Reopening an actual freshly loaded view stays paused and restores the
-- strategy, membership, and skip; resuming uses the latest verified facts.
AT.ToggleLevelGuide()
assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)
AT.ToggleLevelGuide();bind()
assert(f.resume:IsShown() and f.nextQuest==nil and f.strategy.caption:GetText()=="Plan: XP")
assert(row(SNOOZE).info.status=="skipped")
for _,strategy in ipairs({"balanced","quick","experience"}) do
 click(f.strategy)
 assert(saved().strategy==strategy and f.resume:IsShown() and f.nextQuest==nil and row(SNOOZE).info.status=="skipped")
end
click(f.resume);assert(f.nextQuest==XP and saved().strategy=="experience")
-- Rebuild intentionally refreshes membership; a skip repeated in the new
-- membership is not undone. A competing ready quest still comes first.
click(f.start)
assert(f.nextQuest==XP and saved().batch~=choices and saved().strategy=="experience" and saved().skipped[SNOOZE])
held[1].isComplete=1;w.scripts.OnEvent(w,"QUEST_LOG_UPDATE")
assert(f.nextQuest==FAST and row(FAST).info.status=="turn_in")
-- A newly held quest cannot appear in the saved plan until intentional rebuild.
local NEW=2873
add(NEW);held[#held].isComplete=1
w.scripts.OnEvent(w,"QUEST_LOG_UPDATE")
assert(not row(NEW) and #saved().ids==3)
click(f.start)
assert(row(NEW) and #saved().ids==4 and saved().skipped[SNOOZE])
assert(pin==originalPin and native==FAST and manual==FAST and writes==0)
-- Model is backward compatible with v1 records and only reorders known IDs.
local m=AT.GuidedBatchModel
local legacy={version=1,character=guid,batch="legacy",map=1446,dungeons=false,ids={FAST,XP},skipped={}}
local session=assert(m.Restore(guid,legacy))
assert(session.record.strategy=="balanced" and not session.active)
local controlled=assert(m.SetStrategy(session,"experience"))
assert(controlled.record.strategy=="experience" and not controlled.active and session.record.strategy=="balanced")
assert(not m.SetStrategy(session,"not-a-profile"))
local safe=assert(m.Reconcile({record=controlled.record,active=true},{[FAST]={held=true,ready=false},[XP]={held=true,ready=false}},
 {order={XP,12345,XP,FAST}}))
assert(#safe.rows==2 and safe.nextQuest==XP and safe.rows[2].id==FAST)
print("PASS actual saved Journey Plan switch: real Tanaris work/rewards rerank, skipped rows and rebuilt plan retained, paused restore, live turn-in priority, nil navigation writes")
