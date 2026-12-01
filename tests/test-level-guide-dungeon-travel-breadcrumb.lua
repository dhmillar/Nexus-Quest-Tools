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
local Q,SKIP=2861,7068
map,level=1454,46
maps[1454]={name="Orgrimmar",mapType=3}
maps[1458]={name="Undercity",mapType=3}
maps[1445]={name="Dustwallow Marsh",mapType=3}
function UnitRace()return "Undead","Scourge",5 end
function UnitClass()return "Mage","MAGE",8 end
function UnitFactionGroup()return "Horde" end
function GetLocale()return "enUS" end
function IsInGroup()return true end
function GetNumGroupMembers()return 3 end
C_QuestLog.IsQuestTrivial=function()return false end -- fixture reflects a server-confirmed live offer's XP eligibility
C_QuestLog.GetQuestUiMapID=function()return 1445 end
C_QuestLog.GetAllCompletedQuestIDs=function()return {} end
local locationBlock=false
C_QuestLog.IsQuestDisabledForSession=function(q)return q==Q and locationBlock end
local candidates=assert(AT.LevelGuideQuestGivers[Q])
local org,uc=candidates[1],candidates[2]
assert(org[1]==1454 and org[5]==5885 and org[6]=="Deino")
assert(uc[1]==1458 and uc[5]==4568 and uc[6]=="Anastasia Hartwell")
local function give(id,g)
 g=g or assert(AT.LevelGuideQuestGivers[id][1])
 return {questID=id,isQuestStart=true,startMapID=g[1],x=g[2],y=g[3],questGiverName=g[6]}
end
offers[1454]={give(Q,org),give(SKIP)}
local oldPin={uiMapID=1454,position={GetXY=function()return .62,.53 end}}
pin=oldPin
AT.GetQuestHUDManualFocus=function()return 3514 end
AT.GetWalkingNavigationID=function()return -1,"waypoint" end
local w,f
local function click(b)
 assert(b and b:IsShown() and b.scripts.OnClick,"missing visible button")
 b.scripts.OnClick(b,"LeftButton")
end
local function event(e,q)
 assert(w.events[e])
 w.scripts.OnEvent(w,e,q);flush()
end
local function row(id)
 for _,r in ipairs(f.rows)do if r:IsShown() and r.info.id==id then return r end end
end
local function saved()return assert(AT.char.levelGuideBatchPilotRecords[guid])end
local function noWrites()
 assert(pin==oldPin and writes==0 and native==0 and AT.GetQuestHUDManualFocus()==3514)
end
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView
assert(w.result.currentMap==1454 and f.dungeon.caption:GetText()=="Dungeons: off")
assert(not row(Q) and not row(SKIP) and not f.nextQuest)
click(w.partyChoice);click(w.group[3]);event("GROUP_ROSTER_UPDATE")
assert(w.result.size==3 and w.partyChoice.caption:GetText()=="3 players")
click(f.dungeon);assert(row(Q).info.status=="pick_up" and row(SKIP).info.status=="pick_up")
assert(row(Q).record.giver.map==1454 and row(Q).record.giver.name=="Deino")
click(f.start);assert(saved().dungeons and saved().map==1454 and #saved().ids==2)
click(row(SKIP).skip)
assert(row(SKIP).info.status=="skipped" and f.nextQuest==Q and saved().skipped[SKIP])
local plan=saved()
-- The visible plan still names Deino when the player switches to the city
-- offering the same quest from Anastasia before the map click is delivered.
assert(f.mapNext:IsShown())
openToMap=nil;map=1458;offers[1458]={give(Q,uc)}
click(f.mapNext)
assert(openToMap==nil and saved()==plan and writes==0,
 "stale Journey map replaced Deino's destination with a different pickup")
assert(row(Q).record.giver.map==1458 and f.mapNext:IsShown())
click(f.mapNext)
assert(openToMap==1458 and saved()==plan and writes==0,"fresh verified alternate pickup did not open")
map=1454;offers[1458]={};event("ZONE_CHANGED_NEW_AREA")
openToMap=nil
-- The active Track controls must not reinterpret the same stale UI intent.
local manualReader,navReader=AT.GetQuestHUDManualFocus,AT.GetWalkingNavigationID
AT.GetQuestHUDManualFocus=function()return 0 end
AT.GetWalkingNavigationID=function()return 0,"hud" end
pin,native=nil,0
event("USER_WAYPOINT_UPDATED")
event("QUEST_POI_UPDATE")
assert(f.trackNext:IsShown() and row(Q).track:IsShown(),"verified Deino pickup did not expose Track")
map=1458;offers[1458]={give(Q,uc)}
click(f.trackNext)
assert(not AT.GetLevelGuideRoutePoint() and writes==0 and saved()==plan,
 "stale next Track focused another pickup")
assert(f.trackNext:IsShown())
click(f.trackNext)
local routed,chart,x,y,giver=AT.GetLevelGuideRoutePoint()
assert(routed==Q and chart==1458 and x==uc[2] and y==uc[3] and giver=="Anastasia Hartwell" and writes==0)
AT.UntrackLevelGuideWaypoint()
map=1454;offers[1458]={};event("ZONE_CHANGED_NEW_AREA")
assert(row(Q).track:IsShown())
map=1458;offers[1458]={give(Q,uc)}
click(row(Q).track)
assert(not AT.GetLevelGuideRoutePoint() and writes==0 and saved()==plan,
 "stale row Track focused another pickup")
assert(row(Q).track:IsShown())
pin=oldPin -- game receives an external pin before the next click, not yet rendered
click(row(Q).track)
assert(pin==oldPin and not AT.GetLevelGuideRoutePoint() and writes==0)
map=1454;offers[1458]={}
AT.GetQuestHUDManualFocus,AT.GetWalkingNavigationID=manualReader,navReader
event("ZONE_CHANGED_NEW_AREA")
assert(saved()==plan and pin==oldPin and writes==0)
-- Ordinary Dungeon Browse has its own explicit Track control. It must
-- defend the exact live giver the player saw, not the departed city.
do
 local catalog
 for _,place in ipairs(w.result.places) do
  if place.kind=="dungeon" then
   for _,q in ipairs(place.quests or {}) do if q.id==Q then catalog=place;break end end
  end
  if catalog then break end
 end
 assert(catalog)
 click(w.tabs.dungeons);w.search:SetText(catalog.name);flush()
 for _,area in ipairs(w.areas) do
  if area:IsShown() and area.place and area.place.id==catalog.id then click(area);break end
 end
 local function card()
  for _,r in ipairs(w.quests) do
   if r:IsShown() and r.record and r.record.id==Q then return r end
  end
 end
 local old=assert(card())
 assert(old.record.giver and old.record.giver.name=="Deino" and old.waypoint:IsShown())
 pin=nil
 local canPin=C_Map.CanSetUserWaypointOnMap
 C_Map.CanSetUserWaypointOnMap=function()return false end
 local scans=mapQueries
 locationBlock=true;click(old.waypoint)
 assert(mapQueries==scans and not AT.GetLevelGuideRoutePoint() and writes==0 and old:IsShown(),
  "a rejected session-disabled click must not rebuild or route")
 locationBlock=false
 map=1458;offers[1458]={give(Q,uc)}
 click(old.waypoint)
 assert(not AT.GetLevelGuideRoutePoint() and writes==0 and saved()==plan,
  "stale Dungeon Browse Track focused the departed Deino rather than refreshing the live actor")
 local current=assert(card())
 assert(current.record.giver.name=="Anastasia Hartwell" and current.waypoint:IsShown())
 pin=oldPin;click(current.waypoint)
 assert(pin==oldPin and not AT.GetLevelGuideRoutePoint() and writes==0)
 pin=nil;click(assert(card()).waypoint)
 local id,chart,x,y,giver=AT.GetLevelGuideRoutePoint()
 assert(id==Q and chart==1458 and x==uc[2] and y==uc[3] and giver=="Anastasia Hartwell" and writes==0)
 AT.UntrackLevelGuideWaypoint()
 C_Map.CanSetUserWaypointOnMap=canPin
 pin,map=oldPin,1454;offers[1458]={}
 w.search:SetText("");flush()
 click(w.batchTab);event("ZONE_CHANGED_NEW_AREA")
 assert(pin==oldPin and saved()==plan and writes==0)
end
-- Move without a current local offer; the old city can still expose its own
-- native POI in the world-map census, so that cached rival cannot be treated as local.
map=1458;event("ZONE_CHANGED_NEW_AREA")
assert(w.result.currentMap==1458 and not f.nextQuest and row(SKIP).info.status=="skipped" and saved()==plan)
assert(row(Q).info.status~="pick_up" and not row(Q).track:IsShown())
-- A known wrong-class/session-disabled offer must not revive even if a map
-- erroneously exposes it. The real proof test follows when eligible.
offers[1458]={give(Q,uc)};locationBlock=true
event("QUEST_POI_UPDATE")
assert(not f.nextQuest and row(Q).info.status~="pick_up" and saved()==plan)
locationBlock=false
offers[1458]={} -- native in-person offer, local map POI not loaded
local talking=true
local actor="Anastasia Hartwell"
GossipFrame={IsShown=function()return talking end}
function UnitName(u)if u=="npc" and talking then return actor end end
C_GossipInfo={GetAvailableQuests=function()return {{questID=Q,title="Tabetha's Task",questLevel=46}} end}
event("GOSSIP_SHOW")
assert(row(Q).record.journeyOffers[w.result.currentPlaceID],"runtime captured the real alternate local offer")
assert(f.nextQuest==Q and f.nextStatus=="pick_up" and row(SKIP).info.status=="skipped" and saved()==plan,
 "known alternate city's native breadcrumb was withheld merely because the saved anchor differs")
assert(row(Q).record.giver.map==1458 and row(Q).record.giver.name=="Anastasia Hartwell",
 "native current city's alternate giver must override any competing remote offer")
assert(not f.trackNext:IsShown() and f.mapNext:IsShown());click(f.mapNext);assert(openToMap==1458)
noWrites()
-- A visible quest with an uncorroborated actor is still a live offer,
-- but does not get another actor's exact location.
actor="Unverified fixture actor";event("GOSSIP_SHOW")
local shown=row(Q).record
assert(f.nextQuest==Q and shown.giver.name==actor and not shown.giver.map and not shown.giver.x and not shown.giver.y)
assert(not AT.TrackLevelGuideGiver(shown,true))
openToMap=nil;click(f.mapNext);assert(openToMap==1458,"chart-only dialogue supports Map inspection without supplying a route anchor")
actor="Anastasia Hartwell";offers[1458]={give(Q,uc)}
-- When two valid POIs are loaded, the caller's current exact starter must
-- win in both places rather than choosing an arbitrary table iteration.
talking=false;map=1454;event("ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==Q and row(Q).record.giver.map==1454 and row(Q).record.giver.name=="Deino",
 "old native table order must not direct to Undercity while actually in Orgrimmar")
click(f.mapNext);assert(openToMap==1454)
map=1458;event("ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==Q and row(Q).record.giver.map==1458 and row(Q).record.giver.name=="Anastasia Hartwell")
-- Pure saved-plan reconciliation agrees with the UI: it cannot force a new
-- member, revive a skipped old step or bypass dungeon opt-in.
local model=AT.GuidedBatchModel
local restored=assert(model.Restore(guid,saved()))
local live={[Q]={dungeon=true,eligible=true,prerequisite=true,turnedIn=false,held=false},
 [SKIP]={dungeon=true,eligible=true,prerequisite=true,turnedIn=false,held=false}}
local _,snap=model.Resume(restored,live,{dungeons=true,freeSlots=1})
assert(snap.nextQuest==Q and snap.counts.pick_up==1 and snap.counts.skipped==1)
local _,off=model.Resume(restored,live,{dungeons=false,freeSlots=1})
assert(not off.nextQuest and off.counts.dungeon_opt_in==1 and off.counts.skipped==1)
click(f.dungeon);assert(not f.nextQuest and row(Q).info.status=="dungeon_opt_in" and row(SKIP).info.status=="skipped")
click(f.dungeon);assert(f.nextQuest==Q and row(Q).info.status=="pick_up" and saved().map==1454)
talking=false;offers[1458]={};event("GOSSIP_CLOSED")
assert(not f.nextQuest and row(Q).info.status~="pick_up" and not row(Q).track:IsShown())
-- Native exact current starter again (no Gossip); then actual held and
-- completed phases transition without changing the old journey anchor.
offers[1458]={give(Q,uc)};event("QUEST_POI_UPDATE");assert(f.nextQuest==Q)
held={{questID=Q,title="Tabetha's Task",level=46,isComplete=1}}
offers[1454]={};offers[1458]={};event("QUEST_ACCEPTED",Q)
assert(f.nextQuest==Q and f.nextStatus=="turn_in")
map=1445;event("ZONE_CHANGED_NEW_AREA")
held={};event("QUEST_TURNED_IN",Q)
assert(row(Q).info.status=="turned_in" and not f.nextQuest and saved().map==1454 and saved().skipped[SKIP])
noWrites()
print("PASS 3-player Dungeon opt-in, exact newly local alternate native breadcrumb after travel, old ignored step, explicit read-only Map, and genuine held/turn-in phases")

-- Actual Zul'Farrak work turns in to Thadius Grimshade in the Blasted
-- Lands, not in Tanaris or within the instance. Run the accept/inside/
-- outside/Continue flow with the old dungeon log still not ready.
AT.ToggleLevelGuide();AT.char={}
local MEDALLION=2991
local LIVE_ITEM=9471
guid,map,level="Player-123-5641",1419,47
maps[1419]={name="Blasted Lands",mapType=3}
function UnitFactionGroup()return "Alliance" end
function UnitRace()return "Dwarf","Dwarf",3 end
function UnitClass()return "Hunter","HUNTER",3 end
local inside,acceptedMed,finishedMed,genericReady=false,false,false,false
function IsInInstance()return inside,inside and "party" or "none" end
C_QuestLog.GetQuestUiMapID=function(q)
 if q==MEDALLION then return SIM_ZF_MAP end -- stale objective chart
end
C_QuestLog.IsOnQuest=function(q)return q==MEDALLION and acceptedMed end
C_QuestLog.IsQuestFlaggedCompleted=function(q)return q~=MEDALLION or finishedMed end
C_QuestLog.IsQuestDisabledForSession=function()return false end
C_QuestLog.ReadyForTurnIn=function(q)return q==MEDALLION and genericReady end
C_QuestLog.IsComplete=C_QuestLog.ReadyForTurnIn
C_GossipInfo.GetAvailableQuests=function()
 if talking then return {{questID=MEDALLION,title="Nekrum's Medallion",questLevel=47}} end
 return {}
end
offers,held,objectives={},{},{}
rewards[MEDALLION]=4550 -- illustrative value returned by the native test reader
local nativeProgress,continue,haveActor,fromPlayer=false,false,false,false
local currentID=MEDALLION
QuestFrameProgressPanel={IsVisible=function()return nativeProgress end}
QuestFrameCompleteButton={IsVisible=function()return nativeProgress end}
QuestFrameRewardPanel=nil
UnitExists=function(unit)return unit=="questnpc" and haveActor end
UnitIsPlayer=function(unit)if unit=="questnpc" then return fromPlayer end end
UnitName=function(unit)
 if unit=="npc" and talking or unit=="questnpc" and haveActor then return "Thadius Grimshade" end
end
GetQuestID=function()return currentID end
IsQuestCompletable=function()return continue end
for _,module in ipairs({"ForeverVerifiedEndpoints","Quests"}) do
 assert(loadfile("NQT/"..module..".lua"))("NQT",AT)
end
AT.GetQuestHUDManualFocus=function()return 3514 end
AT.GetWalkingNavigationID=function()return -1,"waypoint" end
AT.FocusQuestFromWorldMap=function()writes=writes+1 end
local medic=assert(AT.ForeverSupplementalTurnInReferences[MEDALLION][1])
assert(medic[1]==1419 and medic[5]==8022 and medic[6]==1 and medic[7]=="Thadius Grimshade")
local ZF="dungeon:zul'farrak"
local function phase()
 local found
 for _,p in ipairs(w.result.places) do
  for _,q in ipairs(p.quests) do
   if q.id==MEDALLION then
    assert(p.id==ZF and not found,"the quest must remain exactly once in its actual dungeon")
    found=q
   end
  end
 end
 return found
end
talking=true
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;flush()
assert(w.result.currentMap==1419 and not f.nextQuest and f.dungeon.caption:GetText()=="Dungeons: off")
click(w.tabs.zones)
w.search:SetText("Blasted Lands");w.low:SetText("1");w.high:SetText("10");flush()
click(w.tabs.dungeons)
assert(w.search:GetText()=="" and w.low:GetText()=="" and w.high:GetText()=="",
 "Outdoor search and ranges must not zero the Dungeon tab")
w.search:SetText("Zul'Farrak");w.low:SetText("44");w.high:SetText("54");flush()
click(w.tabs.zones)
assert(w.search:GetText()=="Blasted Lands" and w.low:GetText()=="1" and w.high:GetText()=="10",
 "Outdoor filters must survive Dungeon browsing")
click(w.tabs.dungeons)
assert(w.search:GetText()=="Zul'Farrak" and w.low:GetText()=="44" and w.high:GetText()=="54",
 "Dungeon filters must survive outdoor browsing")
click(w.tabs.dungeons)
w.search:SetText("Zul'Farrak");flush()
for _,area in ipairs(w.areas) do
 if area:IsShown() and area.place and area.place.id==ZF then click(area);break end
end
local offer
for _,quest in ipairs(w.quests) do
 if quest:IsShown() and quest.record and quest.record.id==MEDALLION then offer=quest;click(quest);break end
end
assert(offer,"Nekrum's Medallion must be selectable in the Dungeon guide")
local dungeonRow
for _,area in ipairs(w.areas) do
 if area:IsShown() and area.place and area.place.id==ZF then dungeonRow=area;break end
end
assert(dungeonRow and dungeonRow.place.catalogCount>0)
assert(dungeonRow.total:GetText():match("^[1-9]%d* listed$"),"A visible dungeon quest should count as listed")
assert(dungeonRow.chain:GetText()==dungeonRow.place.catalogCount.." known","Catalog count must not masquerade as zero chain starts")
-- Cold completion history and no current NPC offer: catalog is still known.
talking=false;local completionFlag,completionList=C_QuestLog.IsQuestFlaggedCompleted,C_QuestLog.GetAllCompletedQuestIDs
C_QuestLog.GetAllCompletedQuestIDs=nil
C_QuestLog.IsQuestFlaggedCompleted=function() return nil end
event("GOSSIP_CLOSED")
for _,area in ipairs(w.areas) do
 if area:IsShown() and area.place and area.place.id==ZF then dungeonRow=area;break end
end
assert(dungeonRow.total:GetText()=="0 listed" and dungeonRow.chain:GetText():match("^[1-9]%d* known$"),
 "Cold history must not erase known dungeon totals or invent available pickups")
C_QuestLog.IsQuestFlaggedCompleted,C_QuestLog.GetAllCompletedQuestIDs=completionFlag,completionList;talking=true;event("GOSSIP_SHOW")
local handoff
for _,line in ipairs(w.objectives.rows) do
 if line:IsShown() and line.text:GetText():find("After the objectives are complete, return to Thadius Grimshade in Blasted Lands",1,true) then handoff=true end
end
assert(handoff,"The pickup walkthrough omits the verified post-dungeon handoff")
-- Inspect the same unaccepted quest without modifying the live event/session.
local q=offer.record
local selectedDungeon
for _,entry in ipairs(w.result.places) do if entry.id==ZF then selectedDungeon=entry;break end end
assert(selectedDungeon)
local function hasRecipient()
 for _,step in ipairs(AT.GetDungeonGuideWalkthrough(q,selectedDungeon)) do
  if step.text:find("After the objectives are complete, return to",1,true) then return true end
 end
 return false
end
assert(hasRecipient())
local originalFaction=UnitFactionGroup
UnitFactionGroup=function() return "Horde" end
assert(not hasRecipient(),"An Alliance-only handoff leaked to Horde")
UnitFactionGroup=originalFaction
local verified=AT.ForeverVerifiedEndpointReferences[MEDALLION]
AT.ForeverVerifiedEndpointReferences[MEDALLION]={{1419,.670,.195,1,98765,1,"Conflicting same-faction NPC"}}
assert(not hasRecipient(),"Two compatible distinct recipient identities must suppress the handoff")
AT.ForeverVerifiedEndpointReferences[MEDALLION]=verified
assert(hasRecipient(),"The original evidence must still render after controls are restored")
noWrites()
w.search:SetText("");click(w.batchTab)
click(f.dungeon)
assert(f.nextQuest==MEDALLION and f.nextStatus=="pick_up")
click(f.start)
local medJourney=saved()
assert(medJourney.dungeons and medJourney.ids[1]==MEDALLION and medJourney.map==1419)
talking=false;acceptedMed=true
local medEntry=assert(AT.ForeverLevelGuideQuests[MEDALLION])
held={{questID=MEDALLION,title=medEntry[9],level=medEntry[2],isComplete=false}}
objectives[MEDALLION]={{type="item",itemID=LIVE_ITEM,finished=false,numFulfilled=0,numRequired=1,text="Nekrum's Medallion: 0/1"}}
event("QUEST_ACCEPTED",MEDALLION)
assert(f.nextQuest==MEDALLION and row(MEDALLION).info.status=="objectives")
click(w.tabs.dungeons)
local function visibleDungeon()
 for _,area in ipairs(w.areas) do
  if area:IsShown() and area.place and area.place.id==ZF then return area end
 end
end
local initial=assert(visibleDungeon())
local checked=w.inQuestLog:GetChecked()
local function counts()
 local entry=assert(visibleDungeon())
 return tonumber(entry.total:GetText():match("^%d+")),entry.chain:GetText()
end
local original,known=counts()
w.inQuestLog:SetChecked(not checked);click(w.inQuestLog)
local changed,sameKnown=counts()
assert(changed==original+(checked and 1 or -1) and sameKnown==known,
 "Held quest toggle adjusts listed counts only")
w.inQuestLog:SetChecked(checked);click(w.inQuestLog)
assert(counts()==original)
click(w.batchTab)
-- The same verified handoff remains useful while the quest is held. Reopen
-- the actual Dungeon tab and inspect both rendered walkthrough steps.
click(w.tabs.dungeons)
w.search:SetText("Zul'Farrak");flush()
w.inQuestLog:SetChecked(false);click(w.inQuestLog)
for _,area in ipairs(w.areas) do
 if area:IsShown() and area.place and area.place.id==ZF then click(area);break end
end
local heldRow
for _,quest in ipairs(w.quests) do
 if quest:IsShown() and quest.record and quest.record.id==MEDALLION then heldRow=quest;click(quest);break end
end
assert(heldRow and phase().status=="In log")
local activeObjective,passiveHandoff=false,false
for _,line in ipairs(w.objectives.rows) do
 if line:IsShown() then
  local label=line.text:GetText()
  activeObjective=activeObjective or label:find("Next objective: Nekrum's Medallion: 0/1",1,true)
  passiveHandoff=passiveHandoff or label:find("Once your quest log says it is ready, return to Thadius Grimshade in Blasted Lands",1,true)
 end
end
assert(activeObjective and passiveHandoff,
 "The Dungeon guide removes the next handoff from its walkthrough while the player is still doing objectives")
local place={kind="dungeon",name="Zul'Farrak"}
local active=assert(phase())
local function hasPassive(q)
 for _,line in ipairs(AT.GetDungeonGuideWalkthrough(q,place)) do
  if line.text:find("Once your quest log says it is ready",1,true) then return true end
 end
 return false
end
local playerFaction=UnitFactionGroup
UnitFactionGroup=function()return "Horde" end
assert(not hasPassive(active),"wrong faction recipient leaked into the held walkthrough")
UnitFactionGroup=playerFaction
local verified=AT.ForeverVerifiedEndpointReferences
local original=verified[MEDALLION]
verified[MEDALLION]={{1446,.1,.2,1,8023,1,"Different Recipient"}}
assert(not hasPassive(active),"competing recipient leaked into the held walkthrough")
verified[MEDALLION]=original
active.journeyFailed=true
assert(not hasPassive(active),"failed quest still advertised its eventual handoff")
active.journeyFailed=nil
active.journeyUnavailable=true
assert(not hasPassive(active),"unavailable quest still advertised its eventual handoff")
active.journeyUnavailable=nil
active.status="Turn in"
assert(not hasPassive(active),"ready quest showed a duplicate deferred handoff")
active.status="In log"
assert(hasPassive(active) and not AT.GetLevelGuideRoutePoint())
noWrites()
click(w.batchTab)
map,inside=SIM_ZF_MAP,true;event("PLAYER_ENTERING_WORLD")
assert(f.nextQuest==MEDALLION and row(MEDALLION).info.status=="objectives" and not f.trackNext:IsShown())
objectives[MEDALLION][1].finished,objectives[MEDALLION][1].numFulfilled=true,1
event("QUEST_LOG_UPDATE")
map,inside=1419,false;event("PLAYER_ENTERING_WORLD")
assert(phase().status=="In log" and row(MEDALLION).info.status=="objectives",
 "bag/objective data alone must never authorize a hand-in")
local baseline=mapQueries
event("QUEST_LOG_UPDATE")
local ordinary=mapQueries-baseline
nativeProgress,haveActor=true,true
event("QUEST_PROGRESS",MEDALLION)
assert(phase().status=="In log","disabled Continue cannot prove readiness")
continue,fromPlayer=true,true
event("QUEST_PROGRESS",MEDALLION)
assert(phase().status=="In log","a player panel is not a native quest recipient")
fromPlayer=false
currentID=Q;event("QUEST_PROGRESS",Q)
assert(phase().status=="In log","another quest's authentic pane cannot advance this log row")
currentID=MEDALLION
baseline=mapQueries
event("QUEST_PROGRESS",MEDALLION)
local verified=assert(phase())
assert(verified.status=="Turn in" and verified.journeyTurnInMap==1419
 and verified.journeyDialogActor=="Thadius Grimshade" and f.nextStatus=="turn_in",
 "an authentic outdoor hand-in for a held dungeon quest is incorrectly left on the dungeon objective phase")
assert(row(MEDALLION).info.actionable and f.nextQuest==MEDALLION and saved()==medJourney and mapQueries-baseline==ordinary)
assert(not f.trackNext:IsShown() and f.mapNext:IsShown())
openToMap=nil;click(f.mapNext)
assert(openToMap==1419 and not AT.GetLevelGuideRoutePoint())
noWrites()
click(f.bestAreas)
local dungeonCard
for _,r in ipairs(f.areaPicker.rows) do
 if r:IsShown() and r.item then
  assert(r.item.id~="zone:1419" or r.item.verified==0,"the outdoor turn-in must not double-credit zone XP")
  if r.item.id==ZF then dungeonCard=r.item end
 end
end
assert(dungeonCard and dungeonCard.verified==4550 and dungeonCard.counts.turn_in==1)
for _,b in ipairs(frames) do
 if b.parent==f.areaPicker and b:IsShown() and b.caption and b.caption:GetText()=="Journey" then click(b);break end
end
nativeProgress=false;event("QUEST_FINISHED")
assert(phase().status=="In log" and f.nextStatus=="objectives","the expired pane must not be remembered as a ready phase")
-- When the plain native readiness catches up, the signed standalone
-- Thadius chart can remain relevant without keeping any dialog open.
genericReady=true;event("QUEST_LOG_UPDATE")
assert(phase().status=="Turn in" and phase().journeyTurnInMap==1419 and f.nextStatus=="turn_in"
 and AT.GetLevelGuideActionText(phase())=="Turn in to Thadius Grimshade.")
click(f.dungeon)
assert(not f.nextQuest and row(MEDALLION).info.status=="dungeon_opt_in")
click(f.dungeon)
assert(f.nextQuest==MEDALLION and f.nextStatus=="turn_in" and saved().map==medJourney.map)
local beforeTurn=saved()
held,acceptedMed,genericReady,finishedMed={},false,false,true
event("QUEST_TURNED_IN",MEDALLION)
assert(row(MEDALLION).info.status=="turned_in" and not f.nextQuest and not phase() and saved()==beforeTurn)
noWrites()
print("PASS actual outdoor #2991 dungeon hand-in: accept → dungeon → native NPC → map/XP → turn-in, opt-in and manual navigation intact")

-- First opening the Guide with a previously held ready dungeon quest
-- should likewise find the verified hand-in only in the actual zone.
AT.ToggleLevelGuide();AT.char={}
guid,map="Player-123-5642",1446
nativeProgress,talking,finishedMed=false,false,false
acceptedMed,genericReady=true,true
held={{questID=MEDALLION,title=medEntry[9],level=medEntry[2],isComplete=1}}
AT.ToggleLevelGuide();w=assert(env.NQTLevelGuide);f=w.batchView;flush()
assert(not f.nextQuest and not AT.char.levelGuideBatchPilotRecords)
click(f.dungeon)
assert(not f.nextQuest and phase().status=="Turn in" and not phase().journeyTurnInMap,
 "the outdoor dungeon entrance zone is not evidence of the hand-in")
map=1419;event("ZONE_CHANGED_NEW_AREA")
assert(f.nextQuest==MEDALLION and f.nextStatus=="turn_in" and f.mapNext:IsShown()
 and not f.trackNext:IsShown() and phase().journeyTurnInMap==1419 and not AT.char.levelGuideBatchPilotRecords,
 "plain native ready and a certified local outdoor chart must give a useful first-open without a saved Journey")
openToMap=nil;click(f.mapNext)
assert(openToMap==1419 and not AT.char.levelGuideBatchPilotRecords)
noWrites()
print("PASS ready dungeon quest first-open: verified Blasted Lands only, not Tanaris or an invented route")
