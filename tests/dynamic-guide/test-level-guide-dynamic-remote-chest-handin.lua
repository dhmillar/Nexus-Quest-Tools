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




local here,objectiveMap,side,ready=1449,1449,"Horde",true
local held,combat,indoors={},false,false
local native,manual,pin,writes=0,0,nil,0
local mapOpen,mapChanges,mapReads=0,0,0
local pending={}
C_Timer={After=function(_,fn) pending[#pending+1]=fn end}
local function flush()
 local callbacks=pending;pending={}
 for _,f in ipairs(callbacks) do f() end
 assert(#pending==0)
end
function UnitLevel()return 46 end
function UnitRace()return "Orc","Orc",2 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitFactionGroup()return side end
function UnitGUID()return "Player-123-5210" end
function GetLocale()return "enUS" end
function IsInInstance()return false end
function IsIndoors()return indoors end
function InCombatLockdown()return combat end
function AcceptQuest()writes=writes+1 end
C_Map.GetBestMapForUnit=function()return here end
C_Map.GetMapInfo=function(m)
 local n={[1449]="Un'Goro Crater",[1446]="Tanaris",[1434]="Stranglethorn Vale"}
 if n[m] then return {name=n[m],mapType=3} end
end
C_Map.GetMapWorldSize=function()return 4000,3500 end
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()writes=writes+1 end
C_Map.ClearUserWaypoint=function()writes=writes+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return native end,SetSuperTrackedQuestID=function()writes=writes+1 end}
C_QuestLog={
 IsQuestFlaggedCompleted=function()return false end,
 IsOnQuest=function(q)return held[q]~=nil end,
 ReadyForTurnIn=function(q)return held[q]~=nil and ready end,
 GetQuestUiMapID=function()return objectiveMap end,
 GetLogIndexForQuestID=function(q)if held[q] then return 1 end end,
 GetNumQuestLogEntries=function()local n=next(held) and 1 or 0;return n,n end,
 GetInfo=function()local _,v=next(held);return v end,
 GetMaxNumQuests=function()return 25 end,
 GetQuestRewardXP=function()return 4000 end,
 GetQuestsOnMap=function()mapReads=mapReads+1;return {} end,
 GetNextWaypointForMap=function(q,m)if q==8366 and not ready and m==1446 then return .71,.46 end end,
 AddQuestWatch=function()writes=writes+1 end,
}
WorldMapFrame.SetMapID=function(_,m)mapOpen,mapChanges=m,mapChanges+1 end
WorldMapFrame.GetMapID=function()return mapOpen end
AT.db={enabled=true,questHUDEnabled=true}
for _,f in ipairs({"ForeverVerifiedEndpoints","DungeonCatalog","LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","ForeverQuestFacts","NQTDB",
 "GuidedBatch","JourneyRecommendations","GuidedSequence","LevelGuideBatchView","Quests","LevelGuide"})do
 assert(loadfile("NQT/"..f..".lua"))("NQT",AT)
end
AT.HasPriorityWaypoint=function()return pin~=nil end
AT.GetQuestHUDManualFocus=function()return manual end
AT.GetWalkingNavigationID=function()return manual>0 and manual or native,"hud" end
AT.FocusQuestFromWorldMap=function()writes=writes+1;return true end
-- Simulate the Rank Quest adapter supplying the previous rendered objective
-- zone for a held quest, which is not evidence of its hand-in location.
AT.GetLevelGuideQuestLog=function()
 local projected={}
 for id,v in pairs(held) do projected[id]={title=v.title,level=v.level,destination=objectiveMap,complete=ready} end
 return projected
end
local function row(q)local d=AT.ForeverLevelGuideQuests[q];return {questID=q,title=d[9],level=d[2]}end
local function click(o)assert(o and o:IsShown() and o.scripts.OnClick);o.scripts.OnClick(o,"LeftButton")end
local q=2882
held[q]=row(q)
local area,recipient,clickable=AT.GetReadyQuestTurnInArea(q)
assert(area=="Land's End Beach, Tanaris" and recipient=="Pirate's Treasure!" and clickable==false)
local actualTurnIn=AT.GetReadyQuestTurnInPoint
local chart,_,_,person,canTarget,approx=actualTurnIn(q,1449)
assert(AT.NQTDB.TurnIns[q][1][1]==1446 and chart==1446 and person==recipient and canTarget==false and approx==true,
 "actual provider projects multiple possible chests as display-only")
AT.ToggleLevelGuide()
local w=assert(env.NQTLevelGuide);local f=assert(w.batchView)
local function event(e,id)w.scripts.OnEvent(w,e,id)end
local function rowFor(id)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info and r.info.id==id then return r end end
end
assert(f.nextQuest==q and f.nextStatus=="turn_in" and f.nextRecord.journeyMap==1449)
local conflated=f.trackNext:IsShown()
assert(not f.start and not AT.char.levelGuideBatchPilotRecords)
-- Simulate the current ready provider losing its point; display-area proof
-- remains independent of it and must not fall back to the objective zone.
AT.GetReadyQuestTurnInPoint=function(id,...)
 if id~=q then return actualTurnIn(id,...) end
end
f:Update()
assert(not f.trackNext:IsShown() and f.mapNext:IsShown(),"initial no-point preview: "..tostring(f.nextQuest)..":"..tostring(f.mapNext:IsShown())..":"..tostring(f.trackNext:IsShown()))
local before=mapReads
click(f.mapNext)
local opened=mapOpen
assert(mapReads==before,"explicit Map inspection must not rebuild the map/quest census")
-- Same stale manual focus as the previous area, but a matching selected quest
-- does not prove a route. A user-placed pin wins even in this state.
manual,native=q,q
here=1434
event("ZONE_CHANGED_NEW_AREA");flush()
local inactiveTrack=f.trackNext:IsShown()
local inactiveState=AT.GetLevelGuideJourneyTrackState(f.nextRecord,"turn_in")
local old={map=f.mapNext}
pin={uiMapID=1434,position={GetXY=function()return .53,.62 end}}
event("USER_WAYPOINT_UPDATED");flush()
assert(AT.GetLevelGuideJourneyTrackState(f.nextRecord,"turn_in")=="waypoint")
click(old.map)
local pinMap=mapOpen
local point=pin
-- Both matching recipient and unique faction-compatible chart are required
-- for the area-only fallback. This is a local negative control, not data.
local stock=AT.NQTDB.TurnIns[q]
local changedBefore=mapChanges
AT.NQTDB.TurnIns[q]={stock[1],{1434,.2,.2,2,142194,0,recipient}}
local ambiguousBlocked=not AT.ViewLevelGuideJourneyStep(f.nextRecord,"turn_in") and mapChanges==changedBefore
AT.NQTDB.TurnIns[q]={{1446,.2,.2,2,142194,1,recipient}}
local foreignBlocked=not AT.ViewLevelGuideJourneyStep(f.nextRecord,"turn_in") and mapChanges==changedBefore
AT.NQTDB.TurnIns[q]=stock
-- A completed/removed quest can still be drawn before the refresh timer.
-- Clicking that exact old Map control cannot open a stale objective zone.
local stale=old.map.scripts.OnClick
local beforeMap=mapChanges
held={}
event("QUEST_TURNED_IN",q)
stale(old.map,"LeftButton")
local staleWrites=mapChanges-beforeMap
flush()
assert(not f.trackNext:IsShown() and not f.mapNext:IsShown() and not f.nextQuest)
assert(pin==point and native==q and manual==q and writes==0)
print(("MEASURE .521 held Map: initial display-only falsely shown as Track %s; real remote intended 1446 opened %s; old active control %s/%s; foreign pin contents map %s; stale clicks changed map %s"):
 format(tostring(conflated),tostring(opened),tostring(inactiveTrack),tostring(inactiveState),tostring(pinMap),tostring(staleWrites)))
assert(not conflated,"real estimated chest location must never show Track")
assert(opened==1446 and pinMap==1446,"ready Map must open trusted hand-in area, never obsolete objective zone")
assert(not inactiveTrack and inactiveState=="unverified","same manual focus must not be advertised as a verified route after zoning")
assert(staleWrites==0,"turn-in ledger must block stale Map click before render")
assert(ambiguousBlocked and foreignBlocked,"area-only map must fail closed on ambiguous or opposite-faction records")
-- Named exact local objective stays available and protected. Combat/pin
-- disable Track only, and Map can inspect the objective zone without writes.
assert(not f.finish and not AT.char.levelGuideBatchPilotRecords)
here,objectiveMap,manual,native,pin,ready=1446,1446,0,0,nil,false
held[8366]=row(8366)
event("QUEST_LOG_UPDATE");flush()
assert(f.nextQuest==8366 and f.nextStatus=="objectives" and f.trackNext:IsShown())
combat=true;event("SUPER_TRACKING_CHANGED");flush()
assert(not f.trackNext:IsShown() and f.mapNext:IsShown())
click(f.mapNext);assert(mapOpen==1446 and writes==0)
local setMap=WorldMapFrame.SetMapID
WorldMapFrame.SetMapID=function()return false end
assert(not AT.ViewLevelGuideJourneyStep(f.nextRecord,"objectives"),"Map cannot claim success when native map refuses")
WorldMapFrame.SetMapID=setMap
combat=false
-- An already selected quest with an exact current point is Focused, not a
-- promise that a walking graph exists; the call does not restart routing.
manual,native=8366,8366
event("SUPER_TRACKING_CHANGED");flush()
assert(f.trackNext:IsShown() and f.trackNext.caption:GetText()=="Focused")
click(f.trackNext);assert(writes==0)
-- Ready work with unknown turn-in area must not fall back to an old
-- objective chart, and opening a valid map never needs a waypoint.
ready=true;event("QUEST_LOG_UPDATE")
local stalePhase=f.nextRecord
beforeMap=mapChanges
assert(not AT.ViewLevelGuideJourneyStep(stalePhase,"objectives") and mapChanges==beforeMap,
 "same held entry became ready before the UI timer; do not open its obsolete objective map")
flush()
local current=f.nextRecord
assert(not AT.GetReadyQuestTurnInPoint(8366) and current.journeyMap==1446)
beforeMap=mapChanges;assert(not f.mapNext:IsShown());f.mapNext.scripts.OnClick(f.mapNext,"LeftButton");assert(mapChanges==beforeMap and writes==0)
print("PASS actual held Journey Map/Track: verified area-only remote map, old focus and provider decline, stale completion, cold hand-in refusal, and native priority")
