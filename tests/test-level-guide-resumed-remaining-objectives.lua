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





-- Published Forever 71139 chart projections and the already-certified
-- runtime fixtures from test-q1-crosszone-objectives and test-arugal-423.
-- No coordinates are inferred from UI text or changed in the candidate.
local ARUGAL,SPAN=423,633
local here,qmap,level,side=1421,1421,14,"Horde"
local x,y=549.5,1592.6
local charts={
 [1421]={"Silverpine Forest",0,-1133.3332519531,-750,1666.6666259766,3449.9997558594},
 [1417]={"Arathi Highlands",0,-2533.3332519531,-4466.6665039062,-133.33332824707,-866.66662597656},
 [1437]={"Wetlands",0,-4904.1665039062,-4525,-2147.9165039062,-389.58331298828},
}
local function vec(u,v)return {GetXY=function()return u,v end}end
CreateVector2D=vec
local held,live,ready,done,pin,native,crossWorld,exports=nil,{},false,false,nil,0,false,true
local mapReads,mapOpen,pinWrites,focusWrites,protectedWrites,now=0,nil,0,0,0,1
local pending={}
C_Timer={After=function(_,fn)pending[#pending+1]=fn end}
local function flush()
 local callbacks=0
 while #pending>0 do
  callbacks=callbacks+1;assert(callbacks<2500,"route/event callback bound")
  table.remove(pending,1)()
 end
end
function UnitLevel()return level end
function UnitRace()return side=="Horde" and "Orc" or "Dwarf",side=="Horde" and "Orc" or "Dwarf",side=="Horde" and 2 or 3 end
function UnitClass()return "Hunter","HUNTER",3 end
function UnitFactionGroup()return side end
function UnitGUID()return "Player-123-"..(side=="Horde" and "321" or "123") end
function GetLocale()return "enUS"end
function GetBuildInfo()return "1.60.1","71139" end
function GetTime()return now end
function UnitPosition()return x,y,0,0 end
function IsInInstance()return false,"none" end
function IsIndoors()return false end
function InCombatLockdown()return false end
function AcceptQuest()protectedWrites=protectedWrites+1 end
function GetQuestReward()protectedWrites=protectedWrites+1 end
local function norm(i,X,Y)
 local c=charts[i];if c then return (c[6]-Y)/(c[6]-c[4]),(c[5]-X)/(c[5]-c[3]) end
end
local function pos(i,X,Y)
 local a,b=norm(i,X,Y)
 if a and a>=0 and a<=1 and b>=0 and b<=1 then return vec(a,b) end
end
C_Map.GetBestMapForUnit=function()return here end
C_Map.GetMapInfo=function(i)
 local c=charts[i];if c then return {name=c[1],mapType=3,parentMapID=1415} end
end
C_Map.GetMapWorldSize=function(i)
 local c=charts[i];if c then return c[6]-c[4],c[5]-c[3] end
end
C_Map.GetPlayerMapPosition=function(i)return pos(i,x,y)end
C_Map.GetMapPosFromWorldPos=function(w,p,i)
 local X,Y=p:GetXY()
 if i then
  local c=charts[i];if c and c[2]==w then return i,pos(i,X,Y)end
  return
 end
 local best;for k,c in pairs(charts)do if c[2]==w and pos(k,X,Y) and (not best or k<best)then best=k end end
 if best then return best,pos(best,X,Y)end
end
C_Map.GetWorldPosFromMapPos=function(i,p)
 local c=charts[i];if not exports or not c then return end
 local a,b=p:GetXY()
 return crossWorld and i==1417 and 1 or c[2],vec(c[5]-(c[5]-c[3])*b,c[6]-(c[6]-c[4])*a)
end
C_Map.GetMapArtLayers=function()
 return {{layerWidth=512,layerHeight=256,tileWidth=256,tileHeight=256,minScale=1,maxScale=1}}
end
C_Map.GetMapArtLayerTextures=function(m)return {m*10,m*10+1}end
C_Map.HasUserWaypoint=function()return pin~=nil end
C_Map.GetUserWaypoint=function()return pin end
C_Map.SetUserWaypoint=function()pinWrites=pinWrites+1 end
C_Map.ClearUserWaypoint=function()pinWrites=pinWrites+1 end
C_SuperTrack={GetSuperTrackedQuestID=function()return native end,
 IsSuperTrackingQuest=function()return native>0 end,
 SetSuperTrackedQuestID=function(q)native=q or 0;focusWrites=focusWrites+1 end}
WorldMapFrame.SetMapID=function(_,m)mapOpen=m end
WorldMapFrame.GetMapID=function()return mapOpen end
local function known(q)return held and held.questID==q end
local watch={}
C_QuestLog={
 IsQuestFlaggedCompleted=function()return done end,
 IsOnQuest=function(q)return known(q)==true end,
 ReadyForTurnIn=function(q)return known(q) and ready end,
 GetQuestUiMapID=function(q)if known(q) then return qmap end end,
 GetLogIndexForQuestID=function(q)if known(q) then return 1 end end,
 GetNumQuestLogEntries=function()local n=held and 1 or 0;return n,n end,
 GetInfo=function(i)if i==1 then return held end end,
 GetMaxNumQuestsCanAccept=function()return 25 end,
 GetQuestRewardXP=function()return 1400 end,
 GetQuestObjectives=function(q)if known(q)then return live end end,
 GetQuestsOnMap=function()mapReads=mapReads+1;return {} end,
 GetNextWaypointForMap=function(q,m)if known(q) and q==ARUGAL and m==1421 and not ready then return .4429,.3165 end end,
 GetQuestWatchType=function(q)return watch[q] end,GetNumQuestWatches=function()return 0 end,
 AddQuestWatch=function(q)watch[q]=1;return true end,RemoveQuestWatch=function(q)watch[q]=nil;return true end,
}
AT.db={enabled=true,questHUDEnabled=true,autoFocus=false}
AT.HasPriorityWaypoint=function()return pin~=nil end
for _,s in ipairs({"Quests","Walking","ForeverQuestFacts","ForeverTownPins","ForeverVerifiedEndpoints","DungeonCatalog",
 "LevelGuideData","LevelGuideZoneRanges","LevelGuideGivers","NQTDB","NQTDBRouteTiles","NQTDBRouteWorld0","NQTDBRouteWorld1",
 "NQTDBDryComponents","NQTDBDryLandmarks","NQTDBWalking","GuidedBatch","JourneyRecommendations","GuidedSequence",
 "LevelGuideBatchView","LevelGuide"})do
 assert(loadfile("NQT/"..s..".lua"))("NQT",AT)
end
local function modGuide()assert(loadfile("NQT/LevelGuide.lua"))("NQT",AT)end
local function row(q)local d=AT.ForeverLevelGuideQuests[q];return {questID=q,title=d[9],level=d[2]}end
local function click(o)assert(o and o:IsShown() and o.scripts.OnClick,"actual control unavailable");o.scripts.OnClick(o,"LeftButton")end
local w,f
local function open()AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=assert(w.batchView);flush()end
local function reload()AT.ToggleLevelGuide();modGuide();open()end
local function event(e,q)w.scripts.OnEvent(w,e,q);flush()end
local function close(a,b)return math.abs(a-b)<1e-9 end
local function showBrowse(qid)
 click(w.tabs.zones)
 w.inQuestLog:SetChecked(false);click(w.inQuestLog)
 w.search:SetText(charts[here][1])
 -- Pick the current chart using its actual row and then select the held quest.
 for _,a in ipairs(w.areas) do
  if a:IsShown() and a.place and a.place.map==here then click(a);break end
 end
 for _,r in ipairs(w.quests) do
  if r:IsShown() and r.record and r.record.id==qid then click(r);return end
 end
 error("visible held Browse row missing")
end
local function route(q)
 local u,v=norm(here,x,y);local width,height=C_Map.GetMapWorldSize(here)
 local p={map=here,x=u,y=v}
 AT.GetFocusedQuestWalkingPath(q,p,width,height);flush()
 return AT.GetFocusedQuestWalkingPath(q,p,width,height)
end
if os.getenv("NQT_JOURNEY_OBJECTIVE_CASE")~="span" then
held=row(ARUGAL)
local glutton={type="item",itemID=3156,numRequired=6,numFulfilled=0,finished=false,text="Glutton Shackle: 0/6"}
local dark={type="item",itemID=3157,numRequired=3,numFulfilled=0,finished=false,text="Darksoul Shackle: 0/3"}
live={glutton,dark}
open()
assert(f.nextQuest==ARUGAL and f.nextStatus=="objectives" and f.trackNext:IsShown())
click(f.start)
reload()
assert(f.resume:IsShown());click(f.resume)
assert(f.nextQuest==ARUGAL and f.trackNext:IsShown() and native==0)
showBrowse(ARUGAL)
local first=assert(w.art.destination)
assert(first.phase=="objectives" and close(first.x,.4429) and close(first.y,.3165))
dark.numFulfilled,dark.finished=3,true
event("QUEST_LOG_UPDATE",ARUGAL)
local remaining=assert(w.art.destination)
assert(remaining.phase=="objectives" and close(remaining.x,.4409) and close(remaining.y,.3173),
 "resolved Darksoul native pin did not give way to the witnessed remaining Glutton objective")
assert(pinWrites==0 and focusWrites==0 and protectedWrites==0)
-- If this same source loses all independently usable observations, it must
-- not revive the exact known-finished pin to keep Track or map marker alive.
local rows=AT.NQTDB.ObjectiveSpots[ARUGAL]
AT.NQTDB.ObjectiveSpots[ARUGAL]=nil
event("QUEST_LOG_UPDATE",ARUGAL)
assert(not w.art.destination and w.mapButton.map==1421 and not w.art.pin:IsShown(),"stale exact native point reappeared without remaining proof")
assert(AT.GetLevelGuideJourneyTrackState({id=ARUGAL,held=true,status="In log",journeyMap=1421},"objectives")=="unverified")
AT.NQTDB.ObjectiveSpots[ARUGAL]=rows
event("QUEST_LOG_UPDATE",ARUGAL)
click(w.batchTab)
assert(f.nextQuest==ARUGAL and f.trackNext:IsShown())
click(f.trackNext)
assert(AT.GetQuestHUDManualFocus()==ARUGAL and native==ARUGAL and pinWrites==0)
local r,p,status=route(ARUGAL)
assert(r and p and status=="routed" and p.map==1421 and math.abs(r.yards-795.32)<.04,
 "manual tracking must reach the remaining Glutton corpse, not the now-completed Darksoul pin")
local expectedX,expectedY=norm(1421,885.74666002201,1539.8398668945)
assert(close(p.x,expectedX) and close(p.y,expectedY),"route selects the independently witnessed remaining alternative")
-- New character fixture, same persistent account data (no copied plan).
held=nil;done=true;event("QUEST_TURNED_IN",ARUGAL)
native,focusWrites,done=0,0,false -- begin a new character/session
AT.ToggleLevelGuide();modGuide()
end
here,qmap,level,side=1437,1437,31,"Alliance"
x,y=-2652.8615039062,-2452.742698138427
held=row(SPAN)
local credit={type="object",objectiveID=380407,numRequired=1,numFulfilled=0,finished=false,text="Cache of Explosives Destroyed: 0/1"}
live={credit}
open()
assert(f.nextQuest==SPAN and f.nextStatus=="objectives")
click(f.start);reload()
assert(f.resume:IsShown());click(f.resume)
assert(f.nextQuest==SPAN and f.nextStatus=="objectives" and f.trackNext:IsShown(),
 "saved Journey hides Track despite exact remaining Arathi cache and a certified real same-world route")
assert(f.trackNext.caption:GetText()=="Track next" and not AT.GetQuestHUDManualFocus())
do
 local oldX,oldY=x,y
 local oldPlan=AT.char.levelGuideBatchPilotRecords[UnitGUID("player")]
 local point=AT.NQTDB.ExactDuplicateApproaches[SPAN][1][4][1]
 local c=charts[1417]
 here=1417;x,y=c[5]-(c[5]-c[3])*point[3]+5,c[6]-(c[6]-c[4])*point[2]+5
 event("ZONE_CHANGED_NEW_AREA")
 assert(f.nextQuest==SPAN and f.nextRecord.journeyLocalObjectiveMap==1417,
  "fixture needs live verified exact Arathi continuation while the native catalog map remains Wetlands")
 click(f.bestAreas)
 local localCard,oldCard
 for _,r in ipairs(f.areaPicker.rows)do
  if r:IsShown() and r.item then
   for _,q in ipairs(r.item.rows) do
    if q.id==SPAN then
     if r.item.map==1417 then localCard=r elseif r.item.map==1437 then oldCard=r end
    end
   end
  end
 end
 assert(localCard and not oldCard,"Best Areas ranks the Wetlands catalog region for a currently verified Arathi-only objective")
 assert(localCard.item.counts.objective==1 and localCard.item.verified==0 and localCard.item.estimated==0
  and localCard.item.deferredOutdoorXP==1,"verified Arathi work must not guess a local payment")
 click(localCard.preview)
 local moved
 for _,r in ipairs(f.areaPicker.rows)do if r:IsShown() and r.item and r.item.id==SPAN then moved=r end end
 assert(moved and moved.chart==1417 and moved.map:IsShown()
  and moved.detail:GetText():find("Reward not attributed here",1,true))
 mapOpen=nil;click(moved.map);assert(mapOpen==1417)
 credit.objectiveID=380408;mapOpen=nil
 click(moved.map);assert(not mapOpen,"an old Arathi ranking cannot open a lost exact objective")
 for _,r in ipairs(frames) do
  if r.parent==f.areaPicker and r.caption and r.caption:GetText()=="All areas" then click(r);break end
 end
 local fallback
 for _,r in ipairs(f.areaPicker.rows) do
  if r:IsShown() and r.item and r.item.rows then
   for _,q in ipairs(r.item.rows) do
    if q.id==SPAN then
     assert(r.item.map==1437 and r.item.verified==1400,"unproved Arathi action must not replace the original regional forecast")
     fallback=true
    end
   end
  end
 end
 assert(fallback,"original Wetlands forecast should remain available after losing live Arathi proof")
 credit.objectiveID=380407;event("QUEST_LOG_UPDATE")
 for _,r in ipairs(f.areaPicker.rows)do
  if r:IsShown() and r.item and r.item.rows and r.item.map==1417 then click(r.preview);break end
 end
 moved=nil
 for _,r in ipairs(f.areaPicker.rows)do if r:IsShown() and r.item and r.item.id==SPAN then moved=r end end
 assert(moved and moved.browse:IsShown())
 click(moved.browse)
 assert(w.renderedPlaceID=="zone:1437" and w.selectedQuest==SPAN and w.mapButton.map==1417,
  "ranked Browse must retain the original exact Wetlands quest detail and live Arathi objective")
 click(w.batchTab)
 assert(AT.char.levelGuideBatchPilotRecords[UnitGUID("player")]==oldPlan and pinWrites==0 and focusWrites==0 and protectedWrites==0)
 here,x,y=1437,oldX,oldY;event("ZONE_CHANGED_NEW_AREA")
 for _,r in ipairs(frames)do
  if r.parent==f.areaPicker and r.caption and r.caption:GetText()=="Journey" then click(r);break end
 end
 mapOpen=nil
 print("PASS current verified Arathi cache belongs to local ranking once without relocating Browse, navigation or the saved Journey")
end
pin={uiMapID=1437,position=vec(.5,.5)}
local goodPin=pin
event("USER_WAYPOINT_UPDATED")
assert(not f.trackNext:IsShown() and f.mapNext:IsShown())
local reads=mapReads
click(f.mapNext)
assert(mapOpen==1417 and mapReads==reads and pin==goodPin and not AT.GetQuestHUDManualFocus(),
 "passive objective Map must show Arathi, not Wetlands catalog region or change the player's pin")
assert(pinWrites==0 and focusWrites==0 and protectedWrites==0)
pin=nil
event("USER_WAYPOINT_UPDATED")
assert(f.trackNext:IsShown())
click(f.trackNext)
local nav,reason=AT.GetWalkingNavigationID()
assert(nav==SPAN and reason=="hud" and AT.GetQuestHUDManualFocus()==SPAN,"explicit Track must use ordinary manual Rank Quest")
assert(native==SPAN and not AT.GetLevelGuideRoutePoint() and pinWrites==0 and protectedWrites==0)
local path,target,status=route(SPAN)
assert(path and target and target.map==1417 and status=="routed" and not path.nearbyApproach
 and math.abs(path.yards-538.04)<.1,"real solver must deliver the same exact cross-chart objective")
-- Exact record/type, readable same-world projection, and bounded range
-- are all required for new cross-zone qualification.
local exact=credit.objectiveID
local function unverified()
 local result=AT.GetLevelGuideJourneyTrackState(f.nextRecord,"objectives")
 assert(result=="unverified","unproved cross-chart target must not look active; "..tostring(result))
end
credit.objectiveID=10000001;unverified()
credit.objectiveID=nil;credit.text="Different objective";unverified()
credit.objectiveID=exact;credit.text="Cache of Explosives Destroyed: 0/1"
crossWorld=true;unverified();crossWorld=false
exports=false;unverified();exports=true
local signed=AT.NQTDB.ExactDuplicateApproaches[SPAN][1][4]
signed[2]={1417,signed[1][2]+.001,signed[1][3]}
unverified();signed[2]=nil -- competing exact source points cannot be represented as one Guide pin
local origin=C_Map.GetPlayerMapPosition
C_Map.GetPlayerMapPosition=function(m)if m==1437 then return vec(0,1) end return origin(m) end
local projection=C_Map.GetWorldPosFromMapPos
C_Map.GetWorldPosFromMapPos=function(m,p)if m==1437 then return 0,vec(-15000,-15000)end return projection(m,p)end
unverified();C_Map.GetPlayerMapPosition=origin;C_Map.GetWorldPosFromMapPos=projection
credit.finished,credit.numFulfilled,ready=true,1,true
event("QUEST_LOG_UPDATE",SPAN)
assert(f.nextStatus=="turn_in" or not f.nextQuest,"completed cache must stop advertising objective")
local m,v=AT.GetFocusedQuestRouteTargets(here)
assert(not v or #v==0 or v[1].map~=1417,"completed cache is not a hand-in fallback")
held=nil;done=true
event("QUEST_TURNED_IN",SPAN)
assert(not f.nextQuest and pinWrites==0 and protectedWrites==0 and focusWrites>0)
print("PASS held Journey after save/resume: #423 finished NPC loot yields remaining verified point; #633 passive Arathi Map and explicit existing 538.04 yd path; phase, type, projection, range, native pin controls")
